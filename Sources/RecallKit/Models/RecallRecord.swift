//
//  RecallRecord.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

public struct RecallRecord: Sendable, Codable, Hashable, Identifiable {
    public let id: String
    public var nRepetitions: Int
    public var interval: Int
    public var easeFactor: Double
    public var lastReviewDate: Date?
    public var nextReviewDate: Date

    public init(
        id: String = UUID().uuidString,
        nRepetitions: Int = 0,
        interval: Int = 1,
        easeFactor: Double = 2.5,
        lastReviewDate: Date? = nil,
        nextReviewDate: Date = .now
    ) {
        self.id = id
        self.nRepetitions = nRepetitions
        self.interval = interval
        self.easeFactor = easeFactor
        self.lastReviewDate = lastReviewDate
        self.nextReviewDate = nextReviewDate
    }

}


extension Collection where Element == RecallRecord {
    
    func sortedByDueDate() -> [RecallRecord] {
        sorted {
            if $0.nextReviewDate != $1.nextReviewDate {
                return $0.nextReviewDate < $1.nextReviewDate
            }
            return $0.id < $1.id
        }
    }

    func due(at date: Date, limit: Int) -> [RecallRecord] {
        guard limit > 0 else { return [] }
        return Array(
            filter { $0.nextReviewDate <= date }
                .sortedByDueDate()
                .prefix(limit)
        )
    }
}

