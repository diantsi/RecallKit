//
//  RecallStatisticsTests.swift
//  RecallKit
//
//  Created by Діана Цісарук on 29.11.2026.
//

import Foundation
import Testing

@testable import RecallKit

@Suite
struct RecallStatisticsTests {

    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv") ?? .gmt
        return calendar
    }()

    var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 15)) ?? .distantPast
    }

    func day(_ offset: Int, hour: Int = 12) -> Date {
        let day = calendar.date(byAdding: .day, value: offset, to: now) ?? now
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }

    func makeScheduler(_ records: [RecallRecord] = []) -> RecallScheduler {
        let now = now
        return RecallScheduler(
            storage: InMemoryRepetitionStorage(initialRecords: records),
            currentDate: { now }
        )
    }

    @Test
    func testProgressStatistic() async throws {
        let records = [
            RecallRecord(id: "new", nextReviewDate: now),
            RecallRecord(id: "learning", interval: 6, lastReviewDate: day(-6), nextReviewDate: now),
            RecallRecord(
                id: "mature",
                interval: RecallProgress.matureInterval,
                lastReviewDate: day(-1),
                nextReviewDate: day(20)
            )
        ]

        let progress = try await makeScheduler(records).progress()

        #expect(progress.totalCount == 3)
        #expect(progress.newCount == 1)
        #expect(progress.learningCount == 1)
        #expect(progress.matureCount == 1)
        #expect(progress.dueCount == 2)
        #expect(abs(progress.matureFraction - 1.0 / 3.0) < 0.000_1)
    }

    @Test
    func testForecast() async throws {
        let records = [
            RecallRecord(id: "overdue", nextReviewDate: day(-3)),
            RecallRecord(id: "today", nextReviewDate: day(0, hour: 22)),
            RecallRecord(id: "tomorrowMorning", nextReviewDate: day(1, hour: 1)),
            RecallRecord(id: "tomorrowNight", nextReviewDate: day(1, hour: 23)),
            RecallRecord(id: "inThreeDays", nextReviewDate: day(3)),
            RecallRecord(id: "later", nextReviewDate: day(30))
        ]

        let forecast = try await makeScheduler(records).forecast(days: 4, calendar: calendar)

        #expect(forecast.map(\.dueCount) == [2, 2, 0, 1])
    }
}
