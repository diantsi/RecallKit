//
//  RecallRecord.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

public struct RecallRecord: Sendable {
    let id: UUID
    var nRepetitions: Int
    var interval: Int
    var easeFactor: Double
    var lastReviewDate: Date?
    var nextReviewDate: Date

    init(
        id: UUID,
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
