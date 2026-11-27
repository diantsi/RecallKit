//
//  RecallSchedulerError.swift
//  RecallKit
//
//  Created by Діана Цісарук on 27.11.2026.
//

public enum RecallSchedulerError: Error, Equatable, Sendable {
    case recordNotFound(id: String)
    case recordAlreadyExists(id: String)
}
