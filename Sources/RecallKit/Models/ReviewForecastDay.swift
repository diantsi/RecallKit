//
//  ReviewForecastDay.swift
//  RecallKit
//
//  Created by Діана Цісарук on 29.11.2026.
//

import Foundation

/// The number of items that become due on one day.
///
/// Returned by ``RecallScheduler/forecast(days:calendar:)``.
public struct ReviewForecastDay: Sendable, Hashable {
    /// The start of the day.
    public let date: Date

    /// The number of items due that day. For today, it also includes overdue items.
    public let dueCount: Int

    static func forecast(
        records: [RecallRecord],
        days: Int,
        now: Date,
        calendar: Calendar
    ) -> [Self] {
        guard days > 0 else { return [] }
        let today = calendar.startOfDay(for: now)
        var counts = Array(repeating: 0, count: days)
        for record in records {
            let dueDay = calendar.startOfDay(for: record.nextReviewDate)
            let offset = max(0, calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0)
            if offset < days {
                counts[offset] += 1
            }
        }
        return counts.enumerated().compactMap { offset, count in
            calendar.date(byAdding: .day, value: offset, to: today)
                .map { Self(date: $0, dueCount: count) }
        }
    }
}
