//
//  SM2Algorithm.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//
import Foundation


struct SM2Algorithm: RecallAlgorithm, Sendable {

    init() {}

    func schedule(
        record: RecallRecord,
        easeScore: EaseScore,
        reviewDate: Date
    ) -> RecallRecord {
        let easeScore = easeScore.rawValue
        let easeInHundredths = Int((record.easeFactor * 100).rounded())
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
                newRecord.interval = (record.interval * easeInHundredths + 99) / 100
            }
            newRecord.nRepetitions += 1
        }

        let diff = 5 - easeScore
        let newEaseInHundredths = easeInHundredths + 10 - diff * (8 + diff * 2)
        newRecord.easeFactor = Double(max(130, newEaseInHundredths)) / 100

        newRecord.nextReviewDate =
            Calendar.current.date(
                byAdding: .day,
                value: newRecord.interval,
                to: reviewDate
            ) ?? reviewDate
        return newRecord
    }
}
