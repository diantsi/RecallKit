# AGENTS.md

Instructions for agents working on the RecallKit framework itself. For how to *use* RecallKit in an app, see [README.md](README.md) and [skills/recallkit/SKILL.md](skills/recallkit/SKILL.md).

## Project

RecallKit is a Swift package for spaced repetition (SuperMemo SM-2). It stores only review progress (`RecallRecord`) keyed by a `String` ID; it never stores the user's content.

```
Sources/RecallKit/
  Scheduler/   RecallScheduler (public entry point), RecallSchedulerError
  Algorithms/  RecallAlgorithm (internal protocol), SM2Algorithm
  Models/      RecallRecord, EaseScore
  Storage/     RepetitionStorage protocol, JSONRepetitionStorage, InMemoryRepetitionStorage
Tests/RecallKitTests/   Swift Testing suites, one file per type
Examples/RecallDemo/    SwiftUI app using RecallKit (local package, path ../..)
Examples/PlainDemo/     The same app without RecallKit, for comparison
skills/recallkit/       Agent Skill for framework users
```

Requirements: Swift 6.2+ toolchain (Xcode 26 or later), iOS 16+ / macOS 13+. No runtime dependencies; SwiftLint is only a build plugin.

## Build and test

```bash
swift build
swift test
```

- SwiftLint runs automatically as a build plugin (`SwiftLintBuildToolPlugin`, config in `.swiftlint.yml`). Lint violations appear as warnings in `swift build` output; there is no separate `swiftlint` command to run. A change is done only when it builds **without new warnings**.
- Run a single suite or test: `swift test --filter SM2Tests` or `swift test --filter RecallSchedulerTests/scheduleKeepsExistingProgress`.
- If you touched public API, also build the demo app:

  ```bash
  xcodebuild -project Examples/RecallDemo/RecallDemo.xcodeproj -scheme RecallDemo -destination 'generic/platform=iOS Simulator' build
  ```

- If you touched `skills/recallkit/SKILL.md`, validate it (`pip install skills-ref` first):

  ```bash
  agentskills validate skills/recallkit
  ```

## Code rules

- **Concurrency.** Swift 6 language mode with `ApproachableConcurrency`. All public types are `Sendable`; storages are `actor`s; every scheduler and storage method is `async throws`. Don't add `@unchecked Sendable`, `nonisolated(unsafe)` or locks to silence the compiler.
- **Atomic reviews.** `RecallScheduler.schedule(id:score:)` must go through `RepetitionStorage.update(id:_:)` so read-modify-write happens as one step. Never replace it with separate `record` + `save` calls. Storage implementations must not `await` between reading and writing inside `update`.
- **Algorithm is pure.** `SM2Algorithm.schedule(record:easeScore:reviewDate:)` takes the date as a parameter and has no side effects. Interval and ease-factor math uses integer hundredths (`easeInHundredths`) to avoid floating-point drift; keep it that way.
- **Errors.** Storage errors propagate unchanged. Scheduler-level errors go into `RecallSchedulerError`.
- **Access control.** Keep the public surface small. `RecallRecord` properties are `public internal(set)`; `RecallAlgorithm` and the scheduler's `init(storage:algorithm:currentDate:)` are internal. Don't make things public without a reason.
- **Docs.** SwiftLint's `missing_docs` is on: every `public` declaration needs a `///` DocC comment (summary, `- Parameters:`, `- Returns:`, `- Throws:` where relevant). Link symbols with ` ``Symbol`` ` syntax.
- **Style.** No force unwrapping (`force_unwrapping` rule). Prefer `isEmpty` over `count == 0`, `first(where:)` over `filter().first`, `contains` over `filter().count`. 4-space indentation. New files start with the standard Xcode header (`//  FileName.swift`, `//  RecallKit`).
- **Ordering contract.** Due records are always sorted by `nextReviewDate` ascending, ties broken by `id`. Any new query must keep that order.

## Tests

- Use **Swift Testing** (`import Testing`, `@Suite`, `@Test`, `#expect`), not XCTest. Import the module with `@testable import RecallKit`.
- Never depend on the real clock: build schedulers with a fixed date, e.g. `RecallScheduler(storage: InMemoryRepetitionStorage(), currentDate: { now })`.
- `JSONRepetitionStorage` tests write to a unique file in `FileManager.default.temporaryDirectory` (`test-<UUID>.json`), never to Application Support.

## When you change the public API

Update all of these in the same change:

1. DocC comments in `Sources/`.
2. `README.md` (usage, method list, algorithm section).
3. `skills/recallkit/SKILL.md` (API tables, rules, common mistakes) and run `agentskills validate skills/recallkit`.
4. `Examples/RecallDemo` if it uses the changed API.
5. Tests.

The package has no released version yet, so renaming or removing API is allowed without deprecation shims. Once a version tag is published, follow semantic versioning: breaking changes need a major version, and renamed API should keep a `@available(*, deprecated, renamed:)` alias until then.

## Commits

Short lowercase imperative messages, as in the existing history (`make reviews atomic and ignore early passing reviews`, `add DocC-comments`). One logical change per commit.
