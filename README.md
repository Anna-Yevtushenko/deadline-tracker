# Deadline Tracker

## Architecture

- `Deadline`: model and validation rules.
- `DeadlineStore`: `UserDefaults` persistence, demo data and migration.
- `DeadlineListViewModel`: create, update, delete, sorting and urgent-count business logic.
- `ContentView`, `DeadlineListView` and `DeadlineEditor`: SwiftUI presentation layer.
- `AppTheme` and `AppNavigation`: shared visual style and navigation.

## Implemented

- Deadline model with title, notes, date, time and identifier.
- Create, edit, delete, date validation and local persistence.
- Three demo deadlines on first launch and safe migration for existing data.
- Data-backed deadline list with a compact editor.

## Run

Open `DeadlineTracker/DeadlineTracker.xcodeproj` in Xcode, select **iPhone 17** and press `⌘R`.

## Tests

Run all tests with `⌘U`.

- `DeadlineValidatorTests`: blank titles, long titles, past and future dates and whitespace trimming.
- `DeadlineStoreTests`: first-launch demo data, persistence and one-time migration without duplicates.
- `DeadlineListViewModelTests`: creation and date sorting, edit while retaining identity, targeted deletion, 24-hour urgent counting and persistence after recreating the view model.

## Stage 2 — Cards and countdown

### Architecture

- `DeadlineUrgency` (Model): urgency level from due date and current time — overdue, urgent (≤ 24h), due soon (≤ 3 days), on track. Also `DeadlineStatusFilter` and `DeadlineSortOrder`.
- `DeadlineCountdown` (Model): splits the remaining or overdue time into days, hours, minutes and seconds.
- `DeadlineCardViewModel`: everything a card shows — title, notes, due date, urgency and countdown for a given moment.
- `DeadlineListViewModel`: `statusFilter`, `sortOrder`, `visibleDeadlines(at:)`, `count(for:at:)`, `deleteVisibleDeadlines(at:)` and the live clock `now`.
- `DeadlineCard` and `DeadlineFilterBar`: SwiftUI presentation layer. Urgency colors live in `AppTheme`.

### Implemented

- Deadline card with a live countdown that updates every second.
- Urgency colors: red — overdue, orange — urgent, yellow — due soon, green — on track (badge, countdown and side stripe).
- Status filter chips (All / Urgent / Upcoming / Overdue) with live counts.
- Sorting by date: soonest first or latest first.
- Empty state when a filter has no deadlines; swipe-to-delete works on the filtered list.

### Memory management and concurrency

- The countdown clock is a Combine `Timer.publish` stream owned by `DeadlineListViewModel` and stored in an `AnyCancellable`.
- The subscription captures `[weak self]`, so the timer never keeps the view model alive.
- The list starts the clock in `onAppear` and stops it in `onDisappear`: no ticking while another tab is open.
- The clock is injected (`ticker:`), so tests drive time with a `PassthroughSubject` instead of waiting.

### Tests

- `DeadlineUrgencyTests`: urgency boundaries (0, 24h, 3 days), ordering and filter matching.
- `DeadlineCountdownTests`: day/hour/minute/second split, formatting, rounding, overdue time, per-second ticking and the card view model.
- `DeadlineFilteringTests`: default sort, reversed sort, each status filter, filter + sort together, counts, a deadline becoming overdue over time and swipe-to-delete in a filtered list.
- `DeadlineTickerTests`: ticks update the time, stopping ignores further ticks, no double subscription, no retain cycle (the view model is deallocated while ticking) and the real timer fires about every second.
- `DeadlineCardsUITests` (UI tests): cards are shown, the countdown changes on screen, Urgent and Overdue filters, Latest first sorting and opening the editor from a card.

### UI tests

The `DeadlineTrackerUITests` target launches the app with `-ui-testing`, which starts from empty storage with the three demo deadlines. The folder is synchronized: new UI test files dropped into it are picked up automatically.
