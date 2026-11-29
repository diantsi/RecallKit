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
    /// Returns the record with the given identifier, or `nil` if there is none.
    func record(id: String) async throws -> RecallRecord?
    /// Returns every stored record.
    func allRecords() async throws -> [RecallRecord]
    /// Inserts a record, or replaces the one with the same identifier.
    func save(record: RecallRecord) async throws
    /// Inserts or replaces several records.
    func save(records: [RecallRecord]) async throws
    /// Returns up to `limit` records whose ``RecallRecord/nextReviewDate`` is on or before `date`.
    ///
    /// Records are ordered by ``RecallRecord/nextReviewDate``, earliest first, with ties
    /// broken by ``RecallRecord/id``. A `limit` of `0` or less returns an empty array.
    ///
    /// You don't have to implement this method: the default implementation filters and
    /// sorts ``allRecords()``, which is fast enough for a few thousand records. Implement it
    /// to query your database directly, keeping the same order.
    func getDue(at date: Date, limit: Int) async throws -> [RecallRecord]
    /// Deletes the record with the given identifier. Does nothing if there is none.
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
    func update(
        id: String,
        _ transform: @Sendable (RecallRecord?) throws -> RecallRecord
    ) async throws -> RecallRecord
}

public extension RepetitionStorage {
    /// Filters and sorts ``allRecords()``.
    func getDue(at date: Date, limit: Int) async throws -> [RecallRecord] {
        guard limit > 0 else { return [] }
        return try await allRecords().due(at: date, limit: limit)
    }

    /// Returns up to `limit` records due now, using the system clock.
    func getDue(limit: Int) async throws -> [RecallRecord] {
        try await getDue(at: .now, limit: limit)
    }
}
