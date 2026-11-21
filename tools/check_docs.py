"""Check local links in project Markdown, excluding unmodified upstream notices."""

from pathlib import Path
import re
import subprocess
from urllib.parse import unquote, urlsplit


ROOT = Path(__file__).resolve().parents[1]
UPSTREAM = "docs/legal/third-party/exercises/workout-guide/"
LINK = re.compile(r"!?\[[^\]\n]*\]\(\s*(<[^>\n]+>|[^\s)]+)(?:\s+\"[^\"]*\")?\s*\)")


def prose(source):
    """Retain line numbers while excluding code samples."""
    fence = None
    for number, line in enumerate(source.splitlines(), 1):
        marker = re.match(r"^\s*(`{3,}|~{3,})", line)
        if marker:
            token = marker[1]
            if fence is None:
                fence = token
            elif token[0] == fence[0] and len(token) >= len(fence):
                fence = None
            continue
        if fence is None:
            yield number, line


def anchors(path):
    seen = {}
    result = set()
    for _, line in prose(path.read_text()):
        heading = re.match(r"^#{1,6}\s+(.+?)\s*#*\s*$", line)
        if not heading:
            continue
        slug = re.sub(r"[^\w\- ]", "", heading[1].lower()).replace(" ", "-")
        count = seen.get(slug, 0)
        seen[slug] = count + 1
        result.add(f"{slug}-{count}" if count else slug)
    return result


def main():
    names = subprocess.check_output(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z", "--", "*.md"],
        cwd=ROOT,
    ).decode().split("\0")
    errors = []
    documents = links = 0
    heading_cache = {}
    for name in sorted(set(names)):
        path = ROOT / name
        if not name or name.startswith(UPSTREAM) or not path.is_file():
            continue
        documents += 1
        for number, line in prose(path.read_text()):
            line = re.sub(r"(`+).*?\1", "", line)
            for match in LINK.finditer(line):
                url = urlsplit(match[1].strip("<>"))
                if url.scheme or url.netloc:
                    continue
                links += 1
                target = (path.parent / unquote(url.path)).resolve() if url.path else path
                if not target.exists():
                    errors.append(f"{name}:{number}: missing {match[1]}")
                elif target.suffix == ".md" and url.fragment:
                    if target not in heading_cache:
                        heading_cache[target] = anchors(target)
                    if unquote(url.fragment) not in heading_cache[target]:
                        errors.append(f"{name}:{number}: missing heading {match[1]}")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"docs: {documents} documents, {links} local links OK (upstream notices excluded)")


if __name__ == "__main__":
    main()
