//
//  RecallAlgorithm.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

import Foundation

public protocol RecallAlgorithm: Sendable {
    func schedule(
        record: RecallRecord,
        easeScore: EaseScore,
        reviewDate: Date
    ) -> RecallRecord
}
