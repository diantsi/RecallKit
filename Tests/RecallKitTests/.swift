import Foundation
import Testing

@testable import RecallKit

@Suite struct JSONRepetitionStorageTests {

    /// Every test gets its own new file, so tests don't affect each other.
    func makeTempFileURL() -> URL {
        let fileName = "test-\(UUID().uuidString).json"
        return FileManager.default.temporaryDirectory.appending(path: fileName)
    }

    @Test func saveAndGetRecord() async throws {
        let storage = JSONRepetitionStorage(fileURL: makeTempFileURL())
        let card = RecallRecord()

        try await storage.save(record: card)

        let savedCard = try await storage.record(id: card.id)
        #expect(savedCard == card)
    }

    @Test func savingSecondRecordKeepsFirstOne() async throws {
        let storage = JSONRepetitionStorage(fileURL: makeTempFileURL())
        let card1 = RecallRecord()
        let card2 = RecallRecord()

        try await storage.save(record: card1)
        try await storage.save(record: card2)

        let allCards = try await storage.allRecords()
        #expect(allCards.count == 2)
    }

    @Test func recordsAreLoadedFromFile() async throws {
        let fileURL = makeTempFileURL()
        let card = RecallRecord()

        let storage = JSONRepetitionStorage(fileURL: fileURL)
        try await storage.save(record: card)

        // A new storage has an empty cache, so it must read the file.
        let newStorage = JSONRepetitionStorage(fileURL: fileURL)
        let loadedCards = try await newStorage.allRecords()
        #expect(loadedCards == [card])
    }

    @Test func deleteIsSavedToFile() async throws {
        let fileURL = makeTempFileURL()
        let card = RecallRecord()

        let storage = JSONRepetitionStorage(fileURL: fileURL)
        try await storage.save(record: card)
        try await storage.delete(id: card.id)

        let newStorage = JSONRepetitionStorage(fileURL: fileURL)
        let loadedCards = try await newStorage.allRecords()
        #expect(loadedCards.isEmpty)
    }

    @Test func getDueReturnsOnlyDueRecords() async throws {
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

    @Test func brokenFileIsNotOverwritten() async throws {
        let fileURL = makeTempFileURL()
        let brokenData = Data("this is not json".utf8)
        try brokenData.write(to: fileURL)

        let storage = JSONRepetitionStorage(fileURL: fileURL)
        await #expect(throws: (any Error).self) {
            try await storage.save(record: RecallRecord())
        }

        let dataAfterSave = try Data(contentsOf: fileURL)
        #expect(dataAfterSave == brokenData)
    }
}
