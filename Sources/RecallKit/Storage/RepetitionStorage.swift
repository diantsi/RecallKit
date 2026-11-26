//
//  RepetitionStorage.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

public protocol RepetitionStorage: Sendable {

    func record(id: String) async throws -> RecallRecord?
    func allRecords() async throws -> [RecallRecord]
    func save(record: RecallRecord) async throws
    func save(records: [RecallRecord]) async throws
    func getDue(at date: Date, limit: Int) async throws -> [RecallRecord]
    func delete(id: String) async throws
    func deleteAll() async throws
    
}

public extension RepetitionStorage {
    func getDue(limit: Int) async throws -> [RecallRecord] {
        try await getDue(at: .now, limit: limit)
    }
}



