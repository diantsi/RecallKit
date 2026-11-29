//
//  RecallSchedulerTests.swift
//  RecallKit
//

import Foundation
import Testing

@testable import RecallKit

@Suite struct RecallSchedulerTests {

    let now = Date(timeIntervalSince1970: 1_700_000_000)

    func makeScheduler(_ storage: InMemoryRepetitionStorage = .init()) -> RecallScheduler {
        let now = now
        return RecallScheduler(storage: storage, currentDate: { now })
    }

    @Test func scheduleRegistersUnknownId() async throws {
        let scheduler = makeScheduler()

        let updated = try await scheduler.schedule(id: "apple", score: .good)

        #expect(updated.nRepetitions == 1)
        #expect(updated.lastReviewDate == now)
        #expect(try await scheduler.record(id: "apple") == updated)
    }

    @Test func scheduleKeepsExistingProgress() async throws {
        let storage = InMemoryRepetitionStorage()
        let first = try await makeScheduler(storage).schedule(id: "apple", score: .good)

        let dueDate = first.nextReviewDate
        let laterScheduler = RecallScheduler(storage: storage, currentDate: { dueDate })
        let second = try await laterScheduler.schedule(id: "apple", score: .good)

        #expect(second.nRepetitions == 2)
        #expect(second.interval == 6)
    }
}
