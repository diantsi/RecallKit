//
//  RepetitionStorage.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

public protocol RepetitionStorage {
    
    func saveRecord(record: RecallRecord)
    func getDue(limit: Int) -> [RecallRecord]
    
}
