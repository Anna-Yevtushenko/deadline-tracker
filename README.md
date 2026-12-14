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

Open `DeadlineTracker/DeadlineTracker.xcodeproj` in a compatible version of Xcode, select an **iPhone 17** simulator running iOS 26.4 or later, and press `⌘R`. The shared project retains its original iOS 26.4 deployment target.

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
- `DeadlineCardsUITests` (UI tests): cards are shown, the countdown changes on screen, Urgent and Overdue filters, Latest first sorting and opening the deadline detail screen and its editor from a card.

### UI tests

The `DeadlineTrackerUITests` target launches the app with `-ui-testing`, which starts from empty storage with the three demo deadlines. The folder is synchronized: new UI test files dropped into it are picked up automatically.

## Stage 3 - Deadline details, subtasks and workload

**Contributor:** Viktoriia Semenko

### Architecture

- `Subtask` and `Deadline`: checklist data with a stable identifier, title, estimated hours and completion status. Existing deadlines without subtasks remain decodable.
- `SubtaskValidator`: validates titles and finite, positive hour estimates.
- `DeadlineWorkload` (Model): calculates completion progress, remaining work and required hours per day independently of the UI.
- `DeadlineDetailViewModel`: manages subtask CRUD operations and observes the selected deadline and clock from `DeadlineListViewModel`. Changes are saved through the existing `DeadlineStore`.
- `DeadlineDetailView` and `SubtaskEditor`: SwiftUI detail and editing screens using the existing `AppTheme`.
- `AnimatedProgressBar`: a UIKit view embedded in SwiftUI using `UIViewRepresentable`, with `CAShapeLayer` and `CABasicAnimation`.

### Implemented

- Tap a deadline card to open its detail screen, with the live countdown, urgency, progress and workload. The existing deadline editor remains accessible from the detail screen.
- Create, edit, complete, reopen and delete subtasks, with input validation and deletion confirmation.
- Update progress and workload automatically when subtasks or the deadline change. Progress is based on the number of completed subtasks, not their estimated hours.
- Calculate remaining work as the sum of estimated hours of unfinished subtasks. Required hours per day divides this total by the remaining time rounded up to whole 24-hour periods. Empty or completed checklists have zero remaining work; overdue deadlines with unfinished work have no daily estimate.
- Preserve subtasks when editing the parent deadline and across app relaunches using the existing Codable and UserDefaults persistence.
- Animate progress changes using Core Animation, respect Reduce Motion and expose progress and checklist status through accessibility labels.

### Memory management and concurrency

- `DeadlineDetailViewModel` is `@MainActor`-isolated. The existing list view model remains the shared source of truth rather than maintaining a separate persistent store.
- Combine subscriptions use `[weak self]` and are owned by the detail view model. SwiftUI manages its lifetime with `@StateObject`.
- The progress bar updates existing shape layers and does not restart its animation when the countdown ticks without a progress change.
- Baseline countdown tests and view-model/store deinitialisation were adjusted to resolve failures encountered during development.

### Tests

- `DeadlineWorkloadTests`: 12 tests covering empty and completed checklists, partial progress, fractional hours, remaining days and overdue deadlines.
- `DeadlineDetailViewModelTests`: 14 tests covering CRUD, validation, persistence, identity preservation, shared state, clock updates and deallocation.
- Existing model, store and list tests extend coverage to subtask persistence, backward compatibility and preservation during deadline edits.
- `DeadlineCardsUITests`: detail navigation, empty checklist, return to the list and synchronisation of UI assertions, including sorting.
- `SubtaskEditorUITests`: 2 UI tests for checklist operations, progress updates, validation and cancellation.
- `DeadlineIntegrationUITests`: 2 UI tests for persistence after deadline editing and app relaunch, and deletion from the detail screen.

### UI tests and persistence

The standard `-ui-testing` mode starts from clean test storage. Integration tests use a separate suite (`DEADLINE_UI_TEST_SUITE`) and `-ui-testing-preserve-data` on relaunch to check persistence without affecting normal user data.

### Verification

Final local run on 13 December 2026 (iPhone 17 Pro simulator, iOS 26.3.1):

| Metric | Result |
| --- | ---: |
| Unit tests passed | 68/68 |
| UI tests passed | 11/11 |
| Total tests passed | 79/79 |
| Failed / skipped | 0 / 0 |
| Application line coverage | 96.59% (2,239/2,318) |

The final run used a temporary local deployment target of iOS 26.2 to accommodate the installed simulator. The shared project configuration was restored to iOS 26.4 before committing, retaining both new unit-test registrations. Running on iOS 26.4 or later with a compatible toolchain remains a peer-review verification step. These coverage results describe the project at Stage 3, before subsequent team changes.

## Stage 4 — What's burning (Focus tab)

**Contributor:** Yelyzaveta Zahorulko

### How to run

Open `DeadlineTracker/DeadlineTracker.xcodeproj`, select an iPhone simulator, press `⌘R` and open the **Focus** tab. Tests: `⌘U` (`BurningDeadlineTests`, `FocusUITests`).

### Architecture

- `BurningDeadline` (Model): picks the most critical deadline. A deadline is *active* if it has no subtasks yet or at least one unfinished subtask. The most critical one is the active deadline with the earliest due date, so overdue deadlines come first. No active deadlines → empty state.
- `FocusAdvice` (Model): the recommendation for that deadline — a headline by urgency and a "what to do now" message. It reuses `DeadlineUrgency` (stage 2) and `DeadlineWorkload.hoursPerDay` (stage 3).
- `BurningDeadline.upNext` and `BurningDeadline.burningCount`: the next active deadlines after the burning one, and the number of active deadlines that are overdue or due within 24 hours.
- `FocusViewModel` (ViewModel): everything the Focus screen needs — the burning deadline, up next, the advice and the "mark done" action. `DeadlineListViewModel` stays the single source of truth: `FocusViewModel` keeps a read-only copy of its deadlines through a Combine subscription and writes back only through `mutateSubtasks`.
- `FocusView` (View): SwiftUI screen on the Focus tab. It only displays `FocusViewModel` and calls its methods; it owns the view model with `@StateObject`.
- `BottomTabBar` (shared, `AppNavigation`): got an optional `focusBadgeCount`; `ContentView` recalculates it every second.

### Implemented

- The Focus tab shows only the most critical deadline as a live card (`TimelineView` redraws it every second; the list's own timer is not touched).
- Recommendation:
  - overdue → "The deadline has passed. Finish what is left or move the date."
  - has unfinished subtasks → start with the first unfinished subtask, plus hours per day from stage 3;
  - no subtasks → suggest splitting the deadline into subtasks.
- **Mark "…" done** completes the recommended subtask (saved through `mutateSubtasks`), and the advice moves on to the next subtask or to the next deadline.
- **Open deadline** opens the stage 3 detail screen.
- **Up next**: up to 3 next active deadlines under the main card, with a live countdown in the urgency color; tapping a row opens it.
- **Badge** on the Focus tab with the number of burning deadlines (overdue or due within 24 hours), visible from every tab. VoiceOver reads it as "Focus, 2 burning".
- Empty state "Nothing is burning" when there are no open deadlines.

### Memory management and concurrency

- `FocusViewModel` subscribes to `listViewModel.$deadlines` with `sink { [weak self] … }` and stores it in `Set<AnyCancellable>`. The weak capture prevents a retain cycle (list → subscription → focus view model), so the view model is freed when the Focus screen goes away; a unit test checks this.
- Everything is on the main actor (`@MainActor` view models, as in the rest of the project), so UI state is only changed on the main thread.
- The live countdown uses `TimelineView(.periodic(by: 1))` instead of a second timer, and the list's own Combine timer is not touched.

### Tests

- `FocusViewModelTests` (7 unit tests): burning deadline and up next from the shared list, empty list, following list changes through Combine (create / delete), "mark done" moves the advice and is persisted, the last subtask moves focus to the next deadline, no-op without subtasks, and deallocation while the list stays alive.
- `BurningDeadlineTests` (14 unit tests): nearest deadline wins, overdue before upcoming, finished deadlines are skipped, empty state, up-next order and limit, badge count (24-hour boundary, changes over time), advice for overdue / urgent / far-away deadlines, first unfinished subtask, hours text formatting.
- `FocusUITests` (5 UI tests): the most critical demo deadline with its advice; up-next order and opening a row; the badge value; **Open deadline** opens details; deleting all deadlines from Focus ends in the "Nothing is burning" empty state and removes the badge.
