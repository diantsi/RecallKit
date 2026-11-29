//
//  RecallScheduler.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

/// The main entry point of RecallKit: tracks which items the learner should review and when.
///
/// The scheduler keeps one ``RecallRecord`` per item in a ``RepetitionStorage`` and plans
/// reviews with the RecallAlgorithm. Storage errors are passed through unchanged.
///
/// ```swift
/// let scheduler = RecallScheduler(storage: try JSONRepetitionStorage())
/// try await scheduler.register(ids: deck.cards.map(\.id))
///
/// while let record = try await scheduler.nextDueRecord() {
///     try await scheduler.schedule(id: record.id, score: score)
/// }
/// ```
///
public final class RecallScheduler: Sendable {

    private let storage: any RepetitionStorage
    private let algorithm: any RecallAlgorithm
    private let currentDate: @Sendable () -> Date

    /// Creates a scheduler.
    ///
    /// - Parameters:
    ///   - storage: Where records are kept.
    ///   - currentDate: The clock used for new records, reviews, and due checks.
    public convenience init(
        storage: any RepetitionStorage,
        currentDate: @escaping @Sendable () -> Date = { .now }
    ) {
        self.init(storage: storage, algorithm: SM2Algorithm(), currentDate: currentDate)
    }

    init(
        storage: any RepetitionStorage,
        algorithm: any RecallAlgorithm,
        currentDate: @escaping @Sendable () -> Date
    ) {
        self.storage = storage
        self.algorithm = algorithm
        self.currentDate = currentDate
    }

    /// Starts tracking a new item, due immediately.
    ///
    /// If `id` is already registered, its progress is kept and nothing changes.
    ///
    /// - Parameter id: A stable identifier of your content.
    ///   You'll get it back in due records to find the content to present.
    /// - Returns: `true` if a new record was created, `false` if `id` was already registered.
    /// - Throws: Any error thrown by the storage.
    @discardableResult
    public func register(id: String) async throws -> Bool {
        guard try await storage.record(id: id) == nil else {
            return false
        }
        let record = RecallRecord(id: id, nextReviewDate: currentDate())
        try await storage.save(record: record)
        return true
    }

    /// Starts tracking new items, due immediately.
    ///
    /// Already registered identifiers and duplicates are skipped, so it's safe to call this
    /// on every launch to sync with your content.
    ///
    /// - Parameter ids: Stable identifiers of your content.
    /// - Throws: Any error thrown by the storage.
    public func register(ids: [String]) async throws {
        let knownRecords = try await storage.allRecords()
        var knownIds = Set(knownRecords.map(\.id))
        let now = currentDate()
        let newRecords = ids.compactMap { id -> RecallRecord? in
            guard knownIds.insert(id).inserted else { return nil }
            return RecallRecord(id: id, nextReviewDate: now)
        }
        guard !newRecords.isEmpty else { return }
        try await storage.save(records: newRecords)
    }
    
    /// Stops tracking an item and deletes its progress.
    ///
    /// Does nothing if `id` isn't registered. Call it when the content is deleted from your app.
    ///
    /// - Parameter id: The identifier of the item to remove.
    /// - Throws: Any error thrown by the storage.
    public func remove(id: String) async throws {
        try await storage.delete(id: id)
    }

    /// Returns an item's current record.
    ///
    /// - Parameter id: The identifier of the item.
    /// - Returns: The item's current progress.
    /// - Throws: ``RecallSchedulerError/recordNotFound(id:)`` if `id` isn't registered.
    public func record(id: String) async throws -> RecallRecord {
        guard let record = try await storage.record(id: id) else {
            throw RecallSchedulerError.recordNotFound(id: id)
        }
        return record
    }

    /// Clears an item's progress, as if it had just been registered.
    ///
    /// - Parameter id: The identifier of the item to reset.
    /// - Returns: The new record, due immediately.
    /// - Throws: ``RecallSchedulerError/recordNotFound(id:)`` if `id` isn't registered.
    @discardableResult
    public func reset(id: String) async throws -> RecallRecord {
        _ = try await record(id: id)
        let resetRecord = RecallRecord(id: id, nextReviewDate: currentDate())
        try await storage.save(record: resetRecord)
        return resetRecord
    }

    /// Returns the items due for review now, most overdue first.
    ///
    /// Records are ordered by ``RecallRecord/nextReviewDate``, ties broken by ``RecallRecord/id``.
    ///
    /// - Parameter limit: The maximum number of records to return.
    /// - Returns: Up to `limit` due records, or an empty array if `limit` is `0` or less.
    /// - Throws: Any error thrown by the storage.
    public func dueRecords(limit: Int = 20) async throws -> [RecallRecord] {
        try await storage.getDue(at: currentDate(), limit: limit)
    }

    /// Returns the most overdue item.
    ///
    /// - Returns: The first record of ``dueRecords(limit:)``, or `nil` if nothing is due.
    /// - Throws: Any error thrown by the storage.
    public func nextDueRecord() async throws -> RecallRecord? {
        try await dueRecords(limit: 1).first
    }

    /// Returns the number of items due for review now.
    ///
    /// - Returns: The number of records whose ``RecallRecord/nextReviewDate`` has passed.
    /// - Throws: Any error thrown by the storage.
    public func dueCount() async throws -> Int {
        try await storage.getDue(at: currentDate(), limit: .max).count
    }

    /// Returns the earliest next review date among all items.
    ///
    /// Use it to schedule a reminder. If some items are already due, the date is in the past.
    ///
    /// - Returns: The earliest ``RecallRecord/nextReviewDate``, or `nil` if there are no items.
    /// - Throws: Any error thrown by the storage.
    public func nextReviewDate() async throws -> Date? {
        try await storage.allRecords().map(\.nextReviewDate).min()
    }

    /// Records a review result and schedules the item's next review.
    ///
    /// If `id` isn't registered yet, the item is registered and this review counts as its first one.
    ///
    /// If the item isn't due yet, a passing score (``EaseScore/hesitate`` or higher) leaves
    /// the record unchanged.
    /// A failing score still resets the item.
    ///
    /// The review is saved with ``RepetitionStorage/update(id:_:)``, so concurrent reviews
    /// of the same item don't overwrite each other.
    ///
    /// - Parameters:
    ///   - id: The identifier of the reviewed item.
    ///   - score: How well the learner recalled the item.
    /// - Returns: The updated record.
    /// - Throws: Any error thrown by the storage.
    @discardableResult
    public func schedule(id: String, score: EaseScore) async throws
        -> RecallRecord {
        let now = currentDate()
        let algorithm = algorithm
        return try await storage.update(id: id) { stored in
            let current = stored ?? RecallRecord(id: id, nextReviewDate: now)
            let isPassing = score.rawValue >= 3
            if isPassing && now < current.nextReviewDate {
                return current
            }
            return algorithm.schedule(
                record: current,
                easeScore: score,
                reviewDate: now
            )
        }
    }

    // MARK: - Statistics

    /// Returns how far the learner has got: new, learning and mature items, and items due now.
    ///
    /// - Returns: A snapshot of the current progress.
    /// - Throws: Any error thrown by the storage.
    public func progress() async throws -> RecallProgress {
        let allRecords = try await storage.allRecords()
        return RecallProgress(records: allRecords, now: currentDate())
    }

    /// Returns how many items become due on each of the next days.
    ///
    /// The first element is today and also counts overdue items. Reviewing an item moves it
    /// to a later day, so today's count goes down as the learner works through it.
    ///
    /// - Parameters:
    ///   - days: The number of days to forecast, starting with today.
    ///   - calendar: The calendar that splits due dates into days.
    /// - Returns: One element per day, in order, or an empty array if `days` is `0` or less.
    /// - Throws: Any error thrown by the storage.
    public func forecast(
        days: Int = 7,
        calendar: Calendar = .current
    ) async throws -> [ReviewForecastDay] {
        let allRecords = try await storage.allRecords()
        return ReviewForecastDay.forecast(
            records: allRecords,
            days: days,
            now: currentDate(),
            calendar: calendar
        )
    }
}
