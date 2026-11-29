# RecallKit

A Swift package for spaced repetition. RecallKit tracks which items a learner should review and when, using the SuperMemo SM-2 algorithm. It stores only review progress, linked to your content by a string ID, so it works with any kind of item: flashcards, words, questions.

## Features

- **SM-2 scheduling.** Review intervals grow after successful recalls and reset after failed ones.
- **`RecallScheduler`.** One entry point to register items, fetch due items, record reviews, and reset or remove progress.
- **Statistics.** Progress by stage (new, learning, mature) and a forecast of how many items come due each day.
- **Built-in storage:**
  - `JSONRepetitionStorage` persists records to a JSON file (Application Support by default) Create one instance per file and share it.
  - `InMemoryRepetitionStorage` for tests and SwiftUI previews.
- **Custom storage.** Conform to `RepetitionStorage` to keep records in SwiftData, Core Data, a server, etc.
- **Swift Concurrency.** Async API, `Sendable` types, actor-based storages.

## Requirements

- iOS 16.0+ / macOS 13.0+
- Swift 6.2+ (Xcode 26 or later)

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies…** and enter:

```
https://github.com/diantsi/RecallKit.git
```

Or add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/diantsi/RecallKit.git", from: "1.0.0")
],
targets: [
    .target(name: "YourTarget", dependencies: ["RecallKit"])
]
```

## Usage

### 1. Create a scheduler

```swift
import RecallKit

let scheduler = RecallScheduler(storage: try JSONRepetitionStorage())
```

### 2. Register your items

Use stable IDs from your own content. Already registered IDs are skipped, so it's safe to call on every launch.

```swift
try await scheduler.register(ids: cards.map(\.id))
```

Registering is what puts new items into the review queue (`nextDueRecord`, `dueRecords`). If your app picks items to show on its own, you can skip it: `schedule` registers an unknown ID automatically and counts the call as its first review.

```swift
try await scheduler.schedule(id: "apple", score: .good) // works without register
```

### 3. Review due items

```swift
if let record = try await scheduler.nextDueRecord() {
    // Show the content for `record.id`, then rate the answer:
    let updated = try await scheduler.schedule(id: record.id, score: .good)
    print("Next review in \(updated.interval) day(s)")
}
```

`EaseScore` follows the SM-2 0–5 scale:

| Score | Value | When to use | Recall |
|---|---|---|---|
| `.blackout` | 0 | The learner didn't remember the item at all | Failed | 
| `.failure` | 1 | Wrong answer, but the correct one felt familiar once shown | Failed |
| `.difficult` | 2 | Wrong answer, but the correct one seemed easy once shown | Failed |
| `.hesitate` | 3 | Correct answer recalled with serious difficulty | Passed |
| `.good` | 4 | Correct answer after some hesitation | Passed |
| `.perfect` | 5 | Correct answer recalled instantly | Passed | 

## How the algorithm works

Each item keeps three values: the number of successful reviews in a row (`nRepetitions`), the current `interval` in days, and the `easeFactor` (starts at 2.5). After every review with score `q` (0–5):

1. **Interval.**
   - **Failed** (`q` < 3): the streak resets to 0 and the item comes back the next day.
   - **Passed** (`q` ≥ 3): 1 day after the first successful review, 6 days after the second, then the previous interval × ease factor (rounded up).
2. **Ease factor.** `EF' = EF + 0.1 − (5 − q) × (0.08 + (5 − q) × 0.02)`, never below 1.3. A perfect answer raises it by 0.1, `.hesitate` lowers it by 0.14, and a higher ease factor makes the interval grow faster.
3. **Next review date** = review date + interval.

**Reviewing before an item is due** with a passing score leaves its schedule unchanged. A failing score still resets the item.

## Scheduler methods

### `register(id:)`

Starts tracking a single new item, due immediately. Like `register(ids:)`, it skips an already registered ID and keeps its progress. Returns `true` if a new record was created, `false` otherwise; the result can be ignored.

```swift
try await scheduler.register(id: "apple")

let isNew = try await scheduler.register(id: "apple") // false
```

### `dueRecords(limit:)`

Returns the items due for review now, most overdue first. `limit` defaults to 20. Use it to build a review session.

```swift
let session = try await scheduler.dueRecords(limit: 10)
```

### `nextDueRecord()`

Returns the single most overdue item, or `nil` if nothing is due. Use it to show cards one by one.

```swift
if let record = try await scheduler.nextDueRecord() { ... }
```

### `dueCount()`

Returns how many items are due right now, e.g. for a badge or a "10 cards to review" label.

```swift
let count = try await scheduler.dueCount()
```

### `nextReviewDate()`

Returns the earliest review date among all items, or `nil` if there are none. Use it to schedule a reminder notification. If some items are already due, the date is in the past.

```swift
if let date = try await scheduler.nextReviewDate() {
    // schedule a local notification for `date`
}
```

### `record(id:)`

Returns an item's current progress: `nRepetitions`, `interval`, `easeFactor`, `lastReviewDate` and `nextReviewDate`. Throws `RecallSchedulerError.recordNotFound` if the ID isn't registered.

```swift
let record = try await scheduler.record(id: "apple")
print("Next review: \(record.nextReviewDate)")
```

### `reset(id:)`

Clears an item's progress, as if it had just been registered, and makes it due immediately. Returns the new record. Throws `RecallSchedulerError.recordNotFound` if the ID isn't registered.

```swift
try await scheduler.reset(id: "apple")
```

### `remove(id:)`

Stops tracking an item and deletes its progress. Does nothing if the ID isn't registered. Call it when the content is deleted from your app.

```swift
try await scheduler.remove(id: "apple")
```

Errors thrown by the storage (e.g. a file that can't be read or written) are passed through unchanged by all methods.

## Statistics

### `progress()`

Returns a `RecallProgress` snapshot:

| Property | Meaning |
|---|---|
| `totalCount` | All registered items |
| `newCount` | Never reviewed |
| `learningCount` | Reviewed, interval shorter than 21 days (`RecallProgress.matureInterval`) |
| `matureCount` | Interval of 21 days or more |
| `matureFraction` | `matureCount / totalCount`, from 0 to 1, for a progress bar |
| `dueCount` | Due right now |

```swift
let progress = try await scheduler.progress()
ProgressView(value: progress.matureFraction)
```

### `forecast(days:calendar:)`

Returns one `ReviewForecastDay` (`date`, `dueCount`) per day, starting with today. Today's count also includes overdue items. `days` defaults to 7; `calendar` (default `.current`) defines where each day starts.

```swift
for day in try await scheduler.forecast(days: 7) {
    print(day.date.formatted(.dateTime.weekday()), day.dueCount)
}
```

## Storage

### Storage options

```swift
// Custom JSON file location
let storage = JSONRepetitionStorage(fileURL: url)

// In memory, e.g. for previews and tests
let scheduler = RecallScheduler(storage: InMemoryRepetitionStorage())

// Fixed clock for tests
let scheduler = RecallScheduler(storage: storage, currentDate: { fixedDate })
```

### Custom storage

```swift
actor MyStorage: RepetitionStorage {
    func record(id: String) async throws -> RecallRecord? { ... }
    func allRecords() async throws -> [RecallRecord] { ... }
    func save(record: RecallRecord) async throws { ... }
    func save(records: [RecallRecord]) async throws { ... }
    func delete(id: String) async throws { ... }
    func deleteAll() async throws { ... }
    func update(id: String, _ transform: @Sendable (RecallRecord?) throws -> RecallRecord) async throws -> RecallRecord { ... }
}
```

`getDue(at:limit:)` is optional: by default RecallKit filters and sorts `allRecords()` itself, which is fast enough for a few thousand records. Implement it only to query your database directly; it must then return records ordered by `nextReviewDate` (earliest first, ties broken by `id`).

## Examples

The `Examples` folder contains two SwiftUI apps:

- `RecallDemo` — a flashcard app built with RecallKit.
- `PlainDemo` — the same app without the framework, for comparison.

## Documentation

Every public symbol has DocC documentation. In Xcode, Option-click a symbol for Quick Help, or choose **Product → Build Documentation** to open the full reference.

## For AI agents

RecallKit ships an [Agent Skill](https://agentskills.io) in `skills/recallkit/SKILL.md`, so coding agents use the real API instead of guessing. Install it into your project:

```bash
npx skills add https://github.com/diantsi/RecallKit --skill recallkit
```

Or copy `skills/recallkit` into your agent's skills folder, e.g. `.claude/skills/` for Claude Code or `.agents/skills/` for Codex.

## License

RecallKit is available under the MIT license. See [LICENSE](LICENSE).
