# Forma Design

Forma follows a calm "Soft Islands" visual language with generous touch targets, clear hierarchy, and a restrained eucalyptus accent. Exact palette tokens, dimensions, components, and durations live in [design_system](../apps/mobile/lib/design_system). Visual reference baselines live in the test suite. Functional behavior is documented in [Product](product.md).

## Foundation

- Theme defaults to the device system setting, with System, Dark, and Light modes selectable in Settings. Light and dark themes share structure and surface roles across onboarding and all tabs.
- Primary accent is `#5EA58C`, foreground on accent is `#17171B`, and contrast adjustments go through `FormaPalette.readableText`.
- Typography uses the bundled [Onest](../apps/mobile/assets/fonts/OFL.txt) font family (SIL Open Font License 1.1).
- Surfaces are separated by tone and spacing rather than heavy borders. Reuse shared tokens, inputs, segmented controls, date strips, dialogs, and `FormaActionGroup`. Action buttons stay equal-width in a row and reflow into a column when space is constrained.
- Icons render through `FormaIcon`. Only asset paths declared in [pubspec.yaml](../apps/mobile/pubspec.yaml) are bundled. Branding assets live in [assets/branding](../apps/mobile/assets/branding). Exercise media preserve aspect ratio with `contain` inside a dark frame in both themes.

## Layout

- The bottom dock displays visible labels for all four tabs (**Today**, **Workouts**, **Nutrition**, **Progress**) and hides when the keyboard is open. Content accounts for dock height and safe area insets. Holding and dragging the active capsule follows the pointer; releasing over a tab switches to it, and releasing outside snaps back. Profile opens from the header; active workouts run full screen without the dock.
- Each vertical screen has a single scroll owner. The final list item scrolls clear of pinned actions and the keyboard. `FormaScrollBehavior` fades exiting content while keeping fixed controls readable.
- The AI assistant works both as a sheet and full-screen view sharing one conversation thread, pinned input bar, editable action previews, and local conversation history with switching and deletion. Streaming/new replies reveal smoothly and support Markdown text selection. Photo and voice inputs show explicit status, cancel, error, and retry controls. When no provider is configured or the endpoint is unreachable, the entry point remains visible and links directly to `/settings/ai` or shows a retry state. During generation, a soft eucalyptus glow pulses around the input border while minimalist animated stage labels describe the current step (e.g., "Thinking...", "Analyzing photo...", "Searching the web...").
- Loading states block duplicate submissions. Errors preserve user input. Confirmation feedback appears only after writes succeed. Destructive actions require explicit confirmation.
- Calendars render complete 7-column weeks. Single weight entries render as dots; lines connect actual measurements without inventing intermediate points. The personal-record radar chart displays its grid even without data; at large text scales, values move out of the grid into an accessible list.

## Motion and accessibility

- Standard page transitions use a quick subtle Z-zoom fade (`240 ms` enter / `200 ms` exit) without lateral sliding; multi-step builders use `FormaDepthSwitcher` (`85 + 145 ms`) without overlapping screens. Main dock tabs use a directional horizontal slide with fade (`220 ms`). Background and dock remain stable. Exiting layers are excluded from pointer hit-testing and semantics. Interrupted transitions continue smoothly from their current position.
- Cold start holds the native splash screen (`#F7F7F8` with dark-eucalyptus mark in light mode, `#0B0B0C` with light-eucalyptus mark in dark mode) until local storage and theme state are ready, avoiding duplicate splash logos.
- After completing the local onboarding profile, onboarding fades out and the main diary and dock fade in together (`650 ms`).
- When **reduced motion** is enabled, status updates and direct capsule dragging remain intact while decorative and transition animations are disabled.
- Statuses are always conveyed through text or icons in addition to color. Icon-only actions carry accessibility labels for screen readers. Long text wraps gracefully. Calendar columns display compact numbers and weekday labels with full accessible descriptions. Missing and incomplete data are explicitly marked.

When modifying the UI, verify affected screens in both light and dark themes, on narrow viewports, at text scales up to 200%, with reduced motion enabled, and with the software keyboard open when input fields are involved.
