# Forma Product

Forma helps people log strength workouts, nutrition, water intake, body weight, and long-term training progress offline on their own device. Medical nutrition therapy, clinical rehabilitation, and specialized athletic coaching are outside the scope of the app.

## Local profile and diaries

- No sign-up, login, or remote account is required. On first launch, a user completes an optional local profile (parameters can be skipped) and can edit it later without repeating onboarding.
- Four main tabs organize the app: **Today**, **Workouts**, **Nutrition**, and **Progress**. Profile and Settings open from the header. **Today** always surfaces the current day's workout, nutrition summary, water intake, body weight, and assistant entry point.
- Every diary works completely offline and saves directly to local SQLite storage. Users can move or back up their diary using versioned JSON export and import. See [Architecture](architecture.md) for storage and backup details.

## Workouts

- Programs define exercise templates by day of the week. The manual editor keeps a shared draft while switching between program overview and individual days, committing changes in one save. Copying a day into a non-empty day requires confirmation.
- The bundled exercise catalog and custom user exercises are available offline with search, filters, favorites, and multi-select. See [Exercise catalog](../data/exercises/README.md).
- Logging a set saves the record before starting the rest timer. Sets can be undone; rest timers can be paused, adjusted, or skipped. Confirmed sets and active timer state survive app restarts.
- Active workout edits support explicit save and cancel actions. Workouts can be finished partially (keeping only completed sets), showing a summary and optional check-in notes before saving. Updating the future program template is separate from editing the current session.

## Nutrition and progress

- The nutrition diary uses a personal library of foods and recipes. Entries can be copied between meals and days, and daily macro/calorie targets are set manually. Updating a food, recipe, or target never rewrites historical logs. Unknown macro or calorie values remain empty (`null`), and incomplete totals are clearly flagged.
- Manual entry is always available. From the camera or food editor, users can optionally request an AI estimate of nutrition values from a photo, edit the suggested name and per-100g values, save the food to their library, and separately log a serving. If a photo is attached to a food item, it stays on-device. AI photo estimates are clearly marked as approximate.
- In assistant chat, food logging proposals require user review and confirmation. When a named packaged product is not in the personal library, the assistant can search the web client-side (DeepSeek Search when configured, falling back to Open Food Facts), clarify flavor, fat content, or serving weight when needed, and present an editable preview card before saving.
- Voice input uses device-local OS speech recognition and always populates an editable text field so the user reviews the transcript before sending.
- Before sending any diary text or photo to a configured AI provider, Forma asks for explicit consent and keeps that choice locally on the device. Assistant chat history and attached photos remain strictly local and are excluded from JSON backups.
- Water, body weight, and body measurements are optional. **Progress** summarizes completed workouts, tonnage, calories, weight trend, and logged muscle volume. The personal-record radar chart plots average percentage growth across six muscle groups, comparing each exercise's best first-day result against its all-time record across at least two distinct days. Weighted/rep sets use the Epley estimated 1RM formula; other comparable sets use reps or duration. Assisted movements and distance sets without pace are excluded. Missing comparisons display `—`.

## Open source and privacy

All features of Forma are free and open source under [GPL-3.0](../LICENSE). There are no locked features, subscriptions, ads, or developer-operated tracking services. Using the optional AI assistant requires configuring your own provider endpoint and API key (BYOK) in `/settings/ai`.
