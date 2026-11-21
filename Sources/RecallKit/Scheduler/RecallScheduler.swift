//
//  RecallScheduler.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

public final class RecallScheduler {
    
    public let storage: RepetitionStorage
    public let algorithm: RecallAlgorithm
    
    public init(storage: RepetitionStorage, algorithm: RecallAlgorithm){
        self.storage = storage
        self.algorithm = algorithm
    }
    
}
