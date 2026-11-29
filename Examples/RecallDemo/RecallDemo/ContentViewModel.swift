//
//  ContentViewModel.swift
//  RecallKit
//
//  Created by Діана Цісарук on 28.11.2026.
//

import Foundation
import RecallKit

@Observable
final class ContentViewModel {
    let words = ["apple": "яблуко", "book": "книга", "cat": "кіт", "sun": "сонце"]

    private(set) var card: RecallRecord?
    private(set) var message = ""
    private(set) var progress: RecallProgress?
    private(set) var forecast: [ReviewForecastDay] = []
    
    private let scheduler = RecallScheduler(storage: InMemoryRepetitionStorage())

    func load() async {
        try? await scheduler.register(ids: Array(words.keys))
        card = try? await scheduler.nextDueRecord()
        await loadStatistics()
    }

    func rate(_ score: EaseScore) async {
        guard let card,
              let updated = try? await scheduler.schedule(id: card.id, score: score)
        else { return }
        message = "“\(card.id)” next review in \(updated.interval) day(s)"
        self.card = try? await scheduler.nextDueRecord()
        await loadStatistics()
    }

    private func loadStatistics() async {
        progress = try? await scheduler.progress()
        forecast = (try? await scheduler.forecast(days: 7)) ?? []
    }
}
