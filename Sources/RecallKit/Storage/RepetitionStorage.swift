//
//  RepetitionStorage.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

/// Storage for ``RecallRecord`` values, one per identifier.
///
/// RecallKit provides ``JSONRepetitionStorage`` and ``InMemoryRepetitionStorage``.
/// Conform to this protocol to store records elsewhere, such as SwiftData or a server.
public protocol RepetitionStorage: Sendable {
    /// Returns the record with the given identifier.
    ///
    /// - Parameter id: The identifier of the record.
    /// - Returns: The stored record, or `nil` if there is none.
    func record(id: String) async throws -> RecallRecord?

    /// Returns every stored record.
    ///
    /// - Returns: All records, in any order.
    func allRecords() async throws -> [RecallRecord]

    /// Inserts a record, or replaces the one with the same identifier.
    ///
    /// - Parameter record: The record to save.
    func save(record: RecallRecord) async throws

    /// Inserts or replaces several records.
    ///
    /// - Parameter records: The records to save.
    func save(records: [RecallRecord]) async throws

    /// Returns the records due for review at a given date.
    ///
    /// Records are ordered by ``RecallRecord/nextReviewDate``, earliest first, with ties
    /// broken by ``RecallRecord/id``.
    ///
    /// You don't have to implement this method: the default implementation filters and
    /// sorts ``allRecords()``, which is fast enough for a few thousand records. Implement it
    /// to query your database directly, keeping the same order.
    ///
    /// - Parameters:
    ///   - date: Records whose ``RecallRecord/nextReviewDate`` is on or before this date are due.
    ///   - limit: The maximum number of records to return.
    /// - Returns: Up to `limit` due records, or an empty array if `limit` is `0` or less.
    func getDue(at date: Date, limit: Int) async throws -> [RecallRecord]

    /// Deletes the record with the given identifier. Does nothing if there is none.
    ///
    /// - Parameter id: The identifier of the record to delete.
    func delete(id: String) async throws

    /// Deletes every stored record.
    func deleteAll() async throws

    /// Reads a record, transforms it, and saves the result as one step.
    ///
    /// - Parameters:
    ///   - id: The identifier of the record.
    ///   - transform: Receives the stored record, or `nil` if there is none, and returns
    ///     the record to save. The returned record must keep the same identifier.
    /// - Returns: The saved record.
    /// - Throws: Any error thrown by `transform`, or a storage error.
    func update(
        id: String,
        _ transform: @Sendable (RecallRecord?) throws -> RecallRecord
    ) async throws -> RecallRecord
}

public extension RepetitionStorage {
    /// Filters and sorts ``allRecords()``.
    ///
    /// - Parameters:
    ///   - date: Records whose ``RecallRecord/nextReviewDate`` is on or before this date are due.
    ///   - limit: The maximum number of records to return.
    /// - Returns: Up to `limit` due records, ordered by ``RecallRecord/nextReviewDate``, then ``RecallRecord/id``.
    func getDue(at date: Date, limit: Int) async throws -> [RecallRecord] {
        guard limit > 0 else { return [] }
        return try await allRecords().due(at: date, limit: limit)
    }

    /// Returns the records due now, using the system clock.
    ///
    /// - Parameter limit: The maximum number of records to return.
    /// - Returns: Up to `limit` due records, ordered as in ``getDue(at:limit:)``.
    func getDue(limit: Int) async throws -> [RecallRecord] {
        try await getDue(at: .now, limit: limit)
    }
}
