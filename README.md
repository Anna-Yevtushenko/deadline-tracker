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
