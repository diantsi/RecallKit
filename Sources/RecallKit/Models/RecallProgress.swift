//
//  RecallProgress.swift
//  RecallKit
//
//  Created by Діана Цісарук on 29.11.2026.
//

import Foundation

/// A snapshot of how far the learner has got through their items.
///
/// Returned by ``RecallScheduler/progress()``. Every item is exactly one of new, learning,
/// or mature.
public struct RecallProgress: Sendable, Hashable {
    /// The interval, in days, from which an item counts as mature.
    public static let matureInterval = 21

    /// The number of registered items.
    public let totalCount: Int

    /// Items that have never been reviewed.
    public let newCount: Int

    /// Items that have been reviewed but whose ``RecallRecord/interval`` is shorter than
    /// ``matureInterval`` days, including items reset by a failed recall.
    public let learningCount: Int

    /// Items whose ``RecallRecord/interval`` is at least ``matureInterval`` days:
    /// the learner remembers them well.
    public let matureCount: Int

    /// Items due for review now.
    public let dueCount: Int

    /// The share of mature items, from `0` to `1`, for example for a progress bar.
    ///
    /// `0` if there are no items.
    public var matureFraction: Double {
        totalCount > 0 ? Double(matureCount) / Double(totalCount) : 0
    }

    init(records: [RecallRecord], now: Date) {
        totalCount = records.count
        newCount = records.count { $0.lastReviewDate == nil }
        matureCount = records.count { $0.lastReviewDate != nil && $0.interval >= Self.matureInterval }
        learningCount = totalCount - newCount - matureCount
        dueCount = records.count { $0.nextReviewDate <= now }
    }
}
