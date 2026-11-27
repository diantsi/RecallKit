//
//  RecallSchedulerError.swift
//  RecallKit
//
//  Created by Діана Цісарук on 27.11.2026.
//

/// Errors thrown by ``RecallScheduler``.
public enum RecallSchedulerError: Error, Equatable, Sendable {
    /// No record with this identifier is registered.
    case recordNotFound(id: String)
    /// A record with this identifier is already registered.
    case recordAlreadyExists(id: String)
}
