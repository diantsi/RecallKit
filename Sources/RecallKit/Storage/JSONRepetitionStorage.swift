//
//  JSONRepetitionStorage.swift
//  RecallKit
//
//  Created by Діана Цісарук on 24.11.2026.
//

import Foundation

/// A ``RepetitionStorage`` that persists records to a JSON file.
///
/// The file is read on first access and cached; every change rewrites it atomically.
/// Suits collections of up to a few thousand records.
///
/// - Important: Create one instance per file and share it across your app, for example
///   by creating the ``RecallScheduler`` once in your `App` and passing it to your views.
///   Each instance keeps its own cache, so two instances for the same file
///   overwrite each other's changes. Sharing a file with an app extension isn't supported.
public actor JSONRepetitionStorage: RepetitionStorage {
    /// The location of the JSON file.
    nonisolated public let fileURL: URL

    private var cache: [String: RecallRecord]?

    /// Creates a storage backed by `fileURL`. The file and its directories are created on first write.
    ///
    /// - Parameter fileURL: The JSON file location.
    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// Creates a storage backed by `Application Support/RecallKit/<fileName>`.
    ///
    /// - Parameter fileName: The JSON file name. 
    /// - Throws: An error if the Application Support directory can't be found or created.
    public init(fileName: String = "records.json") throws {
        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        self.init(
            fileURL:
                appSupport
                .appending(path: "RecallKit/\(fileName)")
        )
    }

    public func record(id: String) async throws -> RecallRecord? {
        let loadedRecords = try load()
        return loadedRecords[id]
    }

    public func allRecords() async throws -> [RecallRecord] {
        try load().values.sortedByDueDate()
    }

    public func save(record: RecallRecord) async throws {
        var records = try load()
        records[record.id] = record
        try update(records)
    }

    public func save(records newRecords: [RecallRecord]) async throws {
        var records = try load()
        for newRecord in newRecords {
            records[newRecord.id] = newRecord
        }
        try update(records)
    }

    public func getDue(at date: Date, limit: Int) async throws -> [RecallRecord] {
        try load().values.due(at: date, limit: limit)
    }

    public func delete(id: String) async throws {
        var records = try load()
        records[id] = nil
        try update(records)
    }

    public func deleteAll() async throws {
        var records = try load()
        records.removeAll()
        try update(records)
    }

    public func update(
        id: String,
        _ transform: @Sendable (RecallRecord?) throws -> RecallRecord
    ) async throws -> RecallRecord {
        var records = try load()
        let current = records[id]
        let updated = try transform(current)
        guard updated != current else { return updated }
        records[updated.id] = updated
        try update(records)
        return updated
    }

    private func load() throws -> [String: RecallRecord] {
        if let cache {
            return cache
        }
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch CocoaError.fileReadNoSuchFile {
            cache = [:]
            return [:]
        }
        let decoded = try JSONDecoder().decode([RecallRecord].self, from: data)
        let records = Dictionary(
            decoded.map { ($0.id, $0) },
            uniquingKeysWith: { _, last in last }
        )
        cache = records
        return records
    }

    private func update(_ records: [String: RecallRecord]) throws {
        try write(records)
        cache = records
    }

    private func write(_ records: [String: RecallRecord]) throws {
        let newRecords = records.values.sortedByDueDate()
        let encoder = JSONEncoder()
        let data = try encoder.encode(newRecords)

        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL, options: .atomic)
    }
}
