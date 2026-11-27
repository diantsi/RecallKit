//
//  SM2Tests.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//
import Foundation
import Testing

@testable import RecallKit

@Suite
struct SM2Tests {

    let algorithm = SM2Algorithm()
    let baseDate = Date(timeIntervalSince1970: 1_700_000_000)

    @Test("test successful answears progresion")
    func testAlgorithm() throws {
        var record = RecallRecord(nextReviewDate: baseDate)

        record = algorithm.schedule(
            record: record,
            easeScore: .perfect,
            reviewDate: baseDate
        )
        #expect(record.nRepetitions == 1)
        #expect(record.interval == 1)
        #expect(record.lastReviewDate == baseDate)

        let day1 = try #require(
            Calendar.current.date(byAdding: .day, value: 1, to: baseDate)
        )
        record = algorithm.schedule(
            record: record,
            easeScore: .perfect,
            reviewDate: day1
        )
        #expect(record.nRepetitions == 2)
        #expect(record.interval == 6)

        let day7 = try #require(
            Calendar.current.date(byAdding: .day, value: 6, to: baseDate)
        )
        record = algorithm.schedule(
            record: record,
            easeScore: .perfect,
            reviewDate: day7
        )
        #expect(record.nRepetitions == 3)
        #expect(record.interval == 17)
    }

    @Test("new record is scheduled from review date")
    func newRecordIsScheduled() throws {
        let record = RecallRecord(nextReviewDate: baseDate)

        let updated = algorithm.schedule(
            record: record,
            easeScore: .good,
            reviewDate: baseDate
        )

        let expectedNext = try #require(
            Calendar.current.date(byAdding: .day, value: 1, to: baseDate)
        )
        #expect(updated.lastReviewDate == baseDate)
        #expect(updated.nextReviewDate == expectedNext)
    }

    @Test("reset on failure")
    func resetOnFailure() {
        let learnedRecord = RecallRecord(
            nRepetitions: 4,
            interval: 20,
            easeFactor: 2.5,
            lastReviewDate: baseDate
        )

        let updated = algorithm.schedule(
            record: learnedRecord,
            easeScore: .failure,
            reviewDate: baseDate
        )

        #expect(updated.nRepetitions == 0)
        #expect(updated.interval == 1)
        #expect(updated.easeFactor < 2.5)
    }
}
