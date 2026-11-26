//
//  JSONRepetitionStorageTests.swift
//  RecallKit
//
//  Created by Діана Цісарук on 26.11.2026.
//
import Foundation
import Testing

@testable import RecallKit

@Suite
struct JSONRepetitionStorageTests {

    func makeTempFileURL() -> URL {
        let fileName = "test-\(UUID().uuidString).json"
        return FileManager.default.temporaryDirectory.appending(path: fileName)
    }

    @Test
    func saveAndGetRecord() async throws {
        let storage = JSONRepetitionStorage(fileURL: makeTempFileURL())
        let card = RecallRecord()

        try await storage.save(record: card)

        let savedCard = try await storage.record(id: card.id)
        #expect(savedCard == card)
    }

    @Test
    func recordsAreLoadedFromFile() async throws {
        let fileURL = makeTempFileURL()
        let card = RecallRecord()

        let storage = JSONRepetitionStorage(fileURL: fileURL)
        try await storage.save(record: card)

        let newStorage = JSONRepetitionStorage(fileURL: fileURL)
        let loadedCards = try await newStorage.allRecords()
        #expect(loadedCards == [card])
    }

    @Test
    func deleteIsSavedToFile() async throws {
        let fileURL = makeTempFileURL()
        let card = RecallRecord()

        let storage = JSONRepetitionStorage(fileURL: fileURL)
        try await storage.save(record: card)
        try await storage.delete(id: card.id)

        let newStorage = JSONRepetitionStorage(fileURL: fileURL)
        let loadedCards = try await newStorage.allRecords()
        #expect(loadedCards.isEmpty)
    }

    @Test
    func getOnlyDueRecords() async throws {
        let storage = JSONRepetitionStorage(fileURL: makeTempFileURL())
        let now = Date()
        let yesterday = now.addingTimeInterval(-24 * 60 * 60)
        let tomorrow = now.addingTimeInterval(24 * 60 * 60)

        let dueCard = RecallRecord(nextReviewDate: yesterday)
        let futureCard = RecallRecord(nextReviewDate: tomorrow)
        try await storage.save(record: dueCard)
        try await storage.save(record: futureCard)

        let dueCards = try await storage.getDue(at: now, limit: 10)
        #expect(dueCards == [dueCard])
    }

}
