//
//  InMemoryRepetitionStorageTests.swift
//  RecallKit
//
//  Created by Діана Цісарук on 26.11.2026.
//
import Foundation
import Testing

@testable import RecallKit

@Suite
struct InMemoryRepetitionStorageTests {

    @Test
    func saveAndGetRecord() async throws {
        let storage = InMemoryRepetitionStorage()
        let card = RecallRecord()

        try await storage.save(record: card)

        let savedCard = try await storage.record(id: card.id)
        #expect(savedCard == card)
    }

    @Test
    func saveReplacesRecordWithSameId() async throws {
        let storage = InMemoryRepetitionStorage()
        var card = RecallRecord()
        try await storage.save(record: card)

        card.interval = 10
        try await storage.save(record: card)

        let allCards = try await storage.allRecords()
        #expect(allCards.count == 1)
        #expect(allCards[0].interval == 10)
    }

    @Test
    func deleteRemovesRecord() async throws {
        let storage = InMemoryRepetitionStorage()
        let card1 = RecallRecord()
        let card2 = RecallRecord()
        try await storage.save(record: card1)
        try await storage.save(record: card2)

        try await storage.delete(id: card1.id)

        let allCards = try await storage.allRecords()
        #expect(allCards == [card2])
    }

    @Test
    func getOnlyDueRecords() async throws {
        let storage = InMemoryRepetitionStorage()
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
