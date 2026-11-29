# RecallKit

A Swift package for spaced repetition. RecallKit tracks which items a learner should review and when, using the SuperMemo SM-2 algorithm. It stores only review progress, linked to your content by a string ID, so it works with any kind of item: flashcards, words, questions.

## Features

- **SM-2 scheduling.** Review intervals grow after successful recalls and reset after failed ones.
- **`RecallScheduler`.** One entry point to register items, fetch due items, record reviews, and reset or remove progress.
- **Built-in storage:**
  - `JSONRepetitionStorage` persists records to a JSON file (Application Support by default).
  - `InMemoryRepetitionStorage` for tests and SwiftUI previews.
- **Custom storage.** Conform to `RepetitionStorage` to keep records in SwiftData, Core Data, a server, etc.
- **Swift Concurrency.** Async API, `Sendable` types, actor-based storages.
## Requirements

- iOS 16.0+ / macOS 13.0+
- Swift 6.4+ (Xcode with Swift 6.4 toolchain)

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

Registering is what puts new items into the review queue (`nextDueRecord`, `dueRecords`). If your app picks items to show on its own, you can skip it: `shedule` registers an unknown ID automatically and counts the call as its first review.

```swift
try await scheduler.shedule(id: "apple", score: .good) // works without register
```

### 3. Review due items

```swift
if let record = try await scheduler.nextDueRecord() {
    // Show the content for `record.id`, then rate the answer:
    let updated = try await scheduler.shedule(id: record.id, score: .good)
    print("Next review in \(updated.interval) day(s)")
}
```

`EaseScore` follows the SM-2 0–5 scale:

| Score | Value | Result |
|---|---|---|
| `.blackout` | 0 | Failed: streak resets, item returns the next day |
| `.failure` | 1 | Failed |
| `.dificult` | 2 | Failed |
| `.hesitate` | 3 | Passed: interval grows |
| `.good` | 4 | Passed |
| `.perfect` | 5 | Passed |

### Other scheduler methods

```swift
let due = try await scheduler.dueRecords(limit: 20)   // due items, most overdue first
let count = try await scheduler.dueCount()             // number of due items
let date = try await scheduler.nextReviewDate()        // earliest review date, e.g. for a reminder
let record = try await scheduler.record(id: "apple")   // current progress of an item
try await scheduler.reset(id: "apple")                 // clear progress, due immediately
try await scheduler.remove(id: "apple")                // stop tracking an item
```

`record`, `reset` and `register(id:)` throw `RecallSchedulerError.recordNotFound` / `.recordAlreadyExists` for unknown or duplicate IDs; storage errors are passed through.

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
    func getDue(at date: Date, limit: Int) async throws -> [RecallRecord] { ... }
    func delete(id: String) async throws { ... }
    func deleteAll() async throws { ... }
}
```

`getDue` must return records ordered by `nextReviewDate` (earliest first, ties broken by `id`).

## Examples

The `Examples` folder contains two SwiftUI apps:

- `RecallDemo` — a flashcard app built with RecallKit.
- `PlainDemo` — the same app without the framework, for comparison.
