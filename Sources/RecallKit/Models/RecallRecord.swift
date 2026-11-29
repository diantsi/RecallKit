//
//  RecallRecord.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

/// The spaced-repetition state of one item, linked to your content through ``id``.
///
/// The properties are read-only outside RecallKit and change only through ``RecallScheduler``.
public struct RecallRecord: Sendable, Codable, Hashable, Identifiable {
    
    /// The identifier that links this record to your own content.
    public let id: String
    
    /// The number of consecutive successful reviews.
    /// Increases by one for every review scored ``EaseScore/hesitate`` or higher, and
    /// resets to `0` after a failed recall.
    public internal(set) var nRepetitions: Int
    
    /// The number of days between ``lastReviewDate`` and ``nextReviewDate``.
    public internal(set) var interval: Int
    
    /// A multiplier that controls how fast the interval grows after successful reviews.
    /// Starts at `2.5`. The scheduler raises it after easy reviews, lowers it after
    /// hard ones, and never lets it drop below `1.3`.
    public internal(set) var easeFactor: Double
    
    /// The date of the most recent review, or `nil` if the item has never been reviewed.
    public internal(set) var lastReviewDate: Date?
    
    /// The date from which the item is due for review.
    public internal(set) var nextReviewDate: Date

    /// Creates a record, for example to import existing progress or seed a storage.
    ///
    /// The defaults describe a new item that is due immediately. To add items,
    /// prefer ``RecallScheduler/register(id:)``.
    ///
    /// - Parameters:
    ///   - id: The identifier of your content.
    ///   - nRepetitions: The number of consecutive successful reviews, `0` or higher.
    ///   - interval: The current interval, in days, `1` or higher.
    ///   - easeFactor: The interval growth multiplier, `1.3` or higher.
    ///   - lastReviewDate: The date of the last review, or `nil` if never reviewed.
    ///   - nextReviewDate: The date the item becomes due.
    public init(
        id: String = UUID().uuidString,
        nRepetitions: Int = 0,
        interval: Int = 1,
        easeFactor: Double = 2.5,
        lastReviewDate: Date? = nil,
        nextReviewDate: Date = .now
    ) {
        self.id = id
        self.nRepetitions = max(0, nRepetitions)
        self.interval = max(1, interval)
        self.easeFactor = easeFactor.isFinite ? max(1.3, easeFactor) : 2.5
        self.lastReviewDate = lastReviewDate
        self.nextReviewDate = nextReviewDate
    }
}

extension Collection where Element == RecallRecord {
    func sortedByDueDate() -> [RecallRecord] {
        sorted {
            if $0.nextReviewDate != $1.nextReviewDate {
                return $0.nextReviewDate < $1.nextReviewDate
            }
            return $0.id < $1.id
        }
    }

    func due(at date: Date, limit: Int) -> [RecallRecord] {
        guard limit > 0 else { return [] }
        return Array(
            filter { $0.nextReviewDate <= date }
                .sortedByDueDate()
                .prefix(limit)
        )
    }
}
