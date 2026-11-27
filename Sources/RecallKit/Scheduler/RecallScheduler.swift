//
//  RecallScheduler.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

public final class RecallScheduler: Sendable {

    private let storage: any RepetitionStorage
    private let algorithm: any RecallAlgorithm
    private let currentDate: @Sendable () -> Date

    public init(
        storage: any RepetitionStorage,
        algorithm: any RecallAlgorithm = SM2Algorithm(),
        currentDate: @escaping @Sendable () -> Date = { .now }
    ) {
        self.storage = storage
        self.algorithm = algorithm
        self.currentDate = currentDate
    }

    public func register(id: String) async throws {
        guard try await storage.record(id: id) == nil else {
            throw RecallSchedulerError.recordAlreadyExists(id: id)
        }
        let record = RecallRecord(id: id, nextReviewDate: currentDate())
        try await storage.save(record: record)
    }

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
    

    public func remove(id: String) async throws {
        try await storage.delete(id: id)
    }

    public func record(id: String) async throws -> RecallRecord {
        guard let record = try await storage.record(id: id) else {
            throw RecallSchedulerError.recordNotFound(id: id)
        }
        return record
    }

    @discardableResult
    public func reset(id: String) async throws -> RecallRecord {
        _ = try await record(id: id)
        let resetRecord = RecallRecord(id: id, nextReviewDate: currentDate())
        try await storage.save(record: resetRecord)
        return resetRecord
    }

    public func dueRecords(limit: Int = 20) async throws -> [RecallRecord] {
        try await storage.getDue(at: currentDate(), limit: limit)
    }

    public func nextDueRecord() async throws -> RecallRecord? {
        try await dueRecords(limit: 1).first
    }

    public func dueCount() async throws -> Int {
        try await storage.getDue(at: currentDate(), limit: .max).count
    }

    public func nextReviewDate() async throws -> Date? {
        try await storage.allRecords().map(\.nextReviewDate).min()
    }

    
    @discardableResult
    public func shedule(id: String, score: EaseScore) async throws
        -> RecallRecord {
        let current = try await record(id: id)
        let updated = algorithm.schedule(
            record: current,
            easeScore: score,
            reviewDate: currentDate()
        )
        try await storage.save(record: updated)
        return updated
    }


}
