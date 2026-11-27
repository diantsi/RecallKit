//
//  SM2Algorithm.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//
import Foundation

public struct SM2Algorithm: RecallAlgorithm, Sendable {
    public init() {}

    public func schedule(
        record: RecallRecord,
        easeScore: EaseScore,
        reviewDate: Date
    ) -> RecallRecord {
        let easeScore = easeScore.rawValue
        var newRecord = record
        newRecord.lastReviewDate = reviewDate

        if easeScore < 3 {
            newRecord.nRepetitions = 0
            newRecord.interval = 1
        } else {
            switch record.nRepetitions {
            case 0:
                newRecord.interval = 1
            case 1:
                newRecord.interval = 6
            default:
                newRecord.interval = Int(
                    ceil(Double(record.interval) * newRecord.easeFactor)
                )
            }
            newRecord.nRepetitions += 1
        }

        let diff = Double(5 - easeScore)
        let newEF = record.easeFactor + (0.1 - diff * (0.08 + diff * 0.02))
        newRecord.easeFactor = max(1.3, newEF)

        newRecord.nextReviewDate =
            Calendar.current.date(
                byAdding: .day,
                value: newRecord.interval,
                to: reviewDate
            ) ?? reviewDate
        return newRecord
    }
}
