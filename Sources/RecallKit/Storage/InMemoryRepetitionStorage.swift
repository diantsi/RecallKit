//
//  InMemoryRepetitionStorage.swift
//  RecallKit
//
//  Created by Діана Цісарук on 24.11.2026.
//

import Foundation

/// A ``RepetitionStorage`` that keeps records in memory, for tests and SwiftUI previews.
///
/// Records are lost when the instance is deallocated.
public actor InMemoryRepetitionStorage: RepetitionStorage {
    private var records: [String: RecallRecord]

    /// Creates a storage pre-filled with records. 
    public init(initialRecords: [RecallRecord] = []) {
        self.records = Dictionary(
            initialRecords.map { ($0.id, $0) },
            uniquingKeysWith: { _, last in last }
        )
    }

    public func record(id: String) async throws -> RecallRecord? {
        records[id]
    }

    public func allRecords() async throws -> [RecallRecord] {
        records.values.sortedByDueDate()
    }

    public func save(record: RecallRecord) async throws {
        records[record.id] = record
    }

    public func save(records newRecords: [RecallRecord]) async throws {
        for record in newRecords {
            records[record.id] = record
        }
    }

    public func getDue(at date: Date, limit: Int) async throws -> [RecallRecord] {
        records.values.due(at: date, limit: limit)
    }

    public func delete(id: String) async throws {
        records[id] = nil
    }

    public func deleteAll() async throws {
        records.removeAll()
    }

    public func update(
        id: String,
        _ transform: @Sendable (RecallRecord?) throws -> RecallRecord
    ) async throws -> RecallRecord {
        let updated = try transform(records[id])
        records[updated.id] = updated
        return updated
    }
}
