# AGENTS.md

Instructions for agents working on the RecallKit framework itself. For how to *use* RecallKit in an app, see [README.md](README.md) and [skills/recallkit/SKILL.md](skills/recallkit/SKILL.md).

## Project

RecallKit is a Swift package for spaced repetition (SuperMemo SM-2). It stores only review progress (`RecallRecord`) keyed by a `String` ID; it never stores the user's content.

```
Sources/RecallKit/
  Scheduler/   RecallScheduler (public entry point), RecallSchedulerError
  Algorithms/  RecallAlgorithm (internal protocol), SM2Algorithm
  Models/      RecallRecord, EaseScore, RecallStatistics (RecallProgress, ReviewForecastDay)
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

- SwiftLint runs automatically as a build plugin (`SwiftLintBuildToolPlugin`, config in `.swiftlint.yml`). Lint violations appear as warnings in `swift build` output. A change is done only when it builds **without new warnings**.
- The plugin lints only the package targets. If you touched `Examples/`, lint the whole repository with the binary the plugin downloaded (`--strict` turns warnings into errors):

  ```bash
  "$(find .build/artifacts -name swiftlint -type f -perm +111 | head -1)" lint --strict
  ```
- Run a single suite or test: `swift test --filter SM2Tests` or `swift test --filter RecallSchedulerTests/scheduleKeepsExistingProgress`.
- If you touched public API, also build the demo app:

  ```bash
  xcodebuild -project Examples/RecallDemo/RecallDemo.xcodeproj -scheme RecallDemo -destination 'generic/platform=iOS Simulator' build
  ```

- If you touched `skills/recallkit/SKILL.md`, validate it (`pip install skills-ref` first):

  ```bash
  agentskills validate skills/recallkit
  ```

- If you touched DocC comments, build the documentation and fix every warning (broken symbol links show up here):

  ```bash
  xcodebuild docbuild -scheme RecallKit -destination 'platform=macOS' -skipPackagePluginValidation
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
3. `skills/recallkit/SKILL.md` (API tables, the "do not invent" list, rules, common mistakes) and run `agentskills validate skills/recallkit`.
4. `Examples/RecallDemo` if it uses the changed API.
5. Tests.

## Versioning and releases

Releases are git tags in semantic versioning, without a `v` prefix (`1.0.0`). SPM has no central registry: a release is just a tag pushed to GitHub.

- Before the first tag is pushed, renaming or removing API is allowed without deprecation shims.
- After that: PATCH for fixes, MINOR for new API, MAJOR for breaking changes. Renamed API keeps a `@available(*, deprecated, renamed:)` alias until the next major version.
- A published tag is never moved or deleted; publish a new version instead.

To release, after `swift build`, `swift test` and the checks above pass on `main`:

1. Set `metadata.version` in `skills/recallkit/SKILL.md` and the version in the README installation snippet.
2. `git tag <version>` and `git push origin <version>`.
3. Create a GitHub Release for the tag with the list of changes.

Only the maintainer pushes tags and creates releases; agents prepare the commit and stop.

## Commits

Short lowercase imperative messages, as in the existing history (`make reviews atomic and ignore early passing reviews`, `add DocC-comments`). One logical change per commit.
