//
//  RecallAlgorithm.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

public protocol RecallAlgorithm {
    func schedule(revord: RecallRecord) -> RecallRecord
}
