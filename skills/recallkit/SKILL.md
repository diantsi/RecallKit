---
name: recallkit
description: RecallKit is a Swift package (iOS 16+/macOS 13+) for spaced repetition with the SuperMemo SM-2 algorithm. It stores only review progress keyed by your content's string ID and tells you which items are due and when. Use it when building flashcards, vocabulary, quiz or any "review later" feature in a Swift/SwiftUI app, when code imports RecallKit or uses RecallScheduler, EaseScore, RecallRecord or RepetitionStorage, or when the user asks to schedule reviews, show due cards, persist learning progress, or show learning progress or a review forecast.
license: MIT
metadata:
  version: "1.0.0"
---

# RecallKit

RecallKit decides **when** each item should be reviewed. It does not store your content: every item is a `RecallRecord` linked to your data by a stable `String` ID. All work goes through one class, `RecallScheduler`.

The public API is only what this file lists: `RecallScheduler`, `EaseScore`, `RecallRecord`, `RecallSchedulerError`, `RecallProgress`, `ReviewForecastDay`, `RepetitionStorage`, `JSONRepetitionStorage` and `InMemoryRepetitionStorage`. Do not invent other APIs: there is no `RecallScheduler.shared` singleton, no `Card`/`Deck`/`Flashcard` type, no `review(_:)` or `answer(_:)` method (use `schedule(id:score:)`), no completion-handler or Combine variants, no way to choose another algorithm, no `statistics()` method (use `progress()` and `forecast(days:)`), and no review history, streak, accuracy or study-time tracking (keep those in your app if you need them).

## Installation

Swift Package Manager, Swift 6.2+ (Xcode 26+), iOS 16.0+ / macOS 13.0+:

```swift
dependencies: [
    .package(url: "https://github.com/diantsi/RecallKit.git", from: "1.0.0")
],
targets: [
    .target(name: "YourTarget", dependencies: ["RecallKit"])
]
```

In Xcode: **File → Add Package Dependencies…** → `https://github.com/diantsi/RecallKit.git`.

```swift
import RecallKit
```

## Quick start

```swift
// Create once (e.g. in your App) and share it.
let scheduler = RecallScheduler(storage: try JSONRepetitionStorage())

// Sync with your content on every launch: known IDs are skipped.
try await scheduler.register(ids: cards.map(\.id))

// Review loop
if let record = try await scheduler.nextDueRecord() {
    // show the content for record.id, then rate the answer
    let updated = try await scheduler.schedule(id: record.id, score: .good)
    print("Next review in \(updated.interval) day(s)")
}
```

## API

All methods are `async throws`. Storage errors are passed through unchanged.

### `RecallScheduler`

```swift
public final class RecallScheduler: Sendable
init(storage: any RepetitionStorage, currentDate: @escaping @Sendable () -> Date = { .now })
```

| Method | Returns | Behavior |
|---|---|---|
| `register(id:)` | `Bool` (discardable) | Tracks a new item, due now. `false` if already registered (progress is kept). |
| `register(ids:)` | `Void` | Batch register; skips known IDs and duplicates. Safe to call on every launch. |
| `schedule(id:score:)` | `RecallRecord` (discardable) | Records a review and plans the next one. Unknown ID is auto-registered and this counts as its first review. |
| `dueRecords(limit: = 20)` | `[RecallRecord]` | Items due now, most overdue first (ties by `id`). |
| `nextDueRecord()` | `RecallRecord?` | The most overdue item, or `nil`. |
| `dueCount()` | `Int` | Number of items due now (badges, labels). |
| `nextReviewDate()` | `Date?` | Earliest `nextReviewDate` of all items; in the past if something is already due. Use for reminders. |
| `record(id:)` | `RecallRecord` | Current progress. Throws `RecallSchedulerError.recordNotFound(id:)` if unknown. |
| `reset(id:)` | `RecallRecord` (discardable) | Clears progress, due now. Throws `recordNotFound` if unknown. |
| `remove(id:)` | `Void` | Deletes progress. No-op if unknown. Call when content is deleted. |
| `progress()` | `RecallProgress` | Counts of new / learning / mature / due items. |
| `forecast(days: = 7, calendar: = .current)` | `[ReviewForecastDay]` | Items due per day, starting with today (today includes overdue). `[]` if `days <= 0`. |

### Statistics types

Both are `Sendable, Hashable`, read-only, computed from the records only (there is no review history).

- `RecallProgress`: `totalCount`, `newCount` (never reviewed), `learningCount` (reviewed, `interval < 21`), `matureCount` (`interval >= 21`, see `RecallProgress.matureInterval`), `matureFraction` (`Double`, 0...1, 0 when empty), `dueCount`. `newCount + learningCount + matureCount == totalCount`.
- `ReviewForecastDay`: `date` (start of day), `dueCount`.

### `EaseScore` (SM-2 scale, `Int` raw value)

| Case | Value | Meaning | Result |
|---|---|---|---|
| `.blackout` | 0 | Didn't remember at all | Failed |
| `.failure` | 1 | Wrong, answer felt familiar | Failed |
| `.difficult` | 2 | Wrong, answer seemed easy once shown | Failed |
| `.hesitate` | 3 | Correct with serious difficulty | Passed |
| `.good` | 4 | Correct after some hesitation | Passed |
| `.perfect` | 5 | Correct instantly | Passed |

For a simple "Forgot / Hard / Good / Easy" UI, map to `.failure`, `.hesitate`, `.good`, `.perfect`.

### `RecallRecord`

`Sendable, Codable, Hashable, Identifiable`. Read-only from outside (`public internal(set)`):

- `id: String`
- `nRepetitions: Int` — successful reviews in a row
- `interval: Int` — days until the next review (≥ 1)
- `easeFactor: Double` — interval growth multiplier (starts at 2.5, ≥ 1.3)
- `lastReviewDate: Date?`
- `nextReviewDate: Date`

The public `init(id:nRepetitions:interval:easeFactor:lastReviewDate:nextReviewDate:)` exists for custom storages and tests; in app code use `register`.

### Storage

```swift
JSONRepetitionStorage()                          // Application Support/RecallKit/records.json, throws
JSONRepetitionStorage(fileName: "spanish.json")  // throws
JSONRepetitionStorage(fileURL: url)              // does not throw
InMemoryRepetitionStorage(initialRecords: [])    // tests, SwiftUI previews
```

Custom storage — conform to `RepetitionStorage` (prefer an `actor`):

```swift
actor MyStorage: RepetitionStorage {
    func record(id: String) async throws -> RecallRecord? { ... }
    func allRecords() async throws -> [RecallRecord] { ... }
    func save(record: RecallRecord) async throws { ... }
    func save(records: [RecallRecord]) async throws { ... }
    func delete(id: String) async throws { ... }
    func deleteAll() async throws { ... }
    func update(id: String,
                _ transform: @Sendable (RecallRecord?) throws -> RecallRecord) async throws -> RecallRecord { ... }
}
```

`getDue(at:limit:)` has a default implementation (filters and sorts `allRecords()`). Override it only to query a database directly, and keep the order: `nextReviewDate` ascending, ties by `id`; `limit <= 0` returns `[]`.

## Algorithm (SM-2)

After a review with score `q`:

- **Failed** (`q < 3`): `nRepetitions = 0`, `interval = 1`.
- **Passed** (`q >= 3`): interval is 1 day, then 6 days, then `ceil(interval × easeFactor)`; `nRepetitions += 1`.
- `easeFactor += 0.1 − (5 − q) × (0.08 + (5 − q) × 0.02)`, minimum 1.3 (applied on every review).
- `nextReviewDate = review date + interval` days.
- **Early review**: a passing score before `nextReviewDate` leaves the record unchanged; a failing score still resets it.

## Rules

- Create **one** `RecallScheduler` / `JSONRepetitionStorage` per file and share it (e.g. via the SwiftUI environment). Two instances for the same file overwrite each other's changes. Sharing the file with an app extension is not supported.
- Use **stable** IDs from your content (database ID, UUID stored with the card), never array indices or random UUIDs generated per launch.
- Call `register(ids:)` on launch to add new content to the queue; call `remove(id:)` when content is deleted so it stops appearing as due.
- Only registered items appear in `dueRecords`, `nextDueRecord`, `dueCount`. `schedule` alone registers an item, but it will not be in the queue before its first review.
- Make reviews through `schedule`; never build or save a modified `RecallRecord` yourself to "review" an item.
- In tests, inject a clock: `RecallScheduler(storage: InMemoryRepetitionStorage(), currentDate: { fixedDate })`.
- `forecast` splits days in the `calendar` you pass (default `.current`). In tests pass a calendar with a fixed `timeZone` together with a fixed `currentDate`.
- Custom `update(id:_:)` must read, transform and save as one atomic step (an actor method without `await` between read and write), otherwise concurrent reviews are lost. The returned record must keep the same `id`.

## Common mistakes

| Mistake | Fix |
|---|---|
| `RecallScheduler(storage: JSONRepetitionStorage())` without `try` | The default/`fileName:` initializers throw; use `try`, or `JSONRepetitionStorage(fileURL:)`. |
| Calling scheduler methods without `await`/`try` | Every method is `async throws`. |
| Creating `JSONRepetitionStorage()` inside a SwiftUI view body | Create it once at app level and inject it. |
| Expecting `record(id:)` to return `nil` for an unknown ID | It throws `RecallSchedulerError.recordNotFound(id:)`; use `register` first or catch the error. |
| Assigning `record.interval = …` or `record.nextReviewDate = …` | Properties are read-only outside the module; use `schedule`, `reset` or `remove`. |
| Expecting a passing score on a not-yet-due item to move it forward | Early passing reviews are ignored by design. |
| Building a streak or "reviewed today" from `RecallRecord.lastReviewDate` | A later review overwrites it; RecallKit keeps no history, so track study days in your app. |
| Reading `nextReviewDate()` as "the future" | It can be in the past when items are already due; check `dueCount()` first. |
