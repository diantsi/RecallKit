//
//  ContentViewModel.swift
//  PlainDemo
//
//  Created by Діана Цісарук on 28.11.2026.
//

import Foundation
import Observation

struct Card: Identifiable {
    let id: String
    var repetitions = 0
    var interval = 1
    var easeFactor = 2.5
    var nextReviewDate = Date.now
}


@Observable
final class ContentViewModel {
    let words = ["apple": "яблуко", "book": "книга", "cat": "кіт", "sun": "сонце"]

    private(set) var card: Card?
    private(set) var message = ""

    private var cards: [String: Card] = [:]

    func load() {
        for id in words.keys where cards[id] == nil {
            cards[id] = Card(id: id)
        }
        card = nextDueCard()
    }

    func rate(_ score: Int) {
        guard let card else { return }
        let updated = schedule(card, score: score)
        cards[updated.id] = updated
        message = "“\(card.id)” next review in \(updated.interval) day(s)"
        self.card = nextDueCard()
    }

    private func nextDueCard() -> Card? {
        let now = Date.now
        return cards.values
            .filter { $0.nextReviewDate <= now }
            .min {
                $0.nextReviewDate != $1.nextReviewDate
                    ? $0.nextReviewDate < $1.nextReviewDate
                    : $0.id < $1.id
            }
    }

    private func schedule(_ card: Card, score: Int) -> Card {
        var new = card

        if score < 3 {
            new.repetitions = 0
            new.interval = 1
        } else {
            switch card.repetitions {
            case 0: new.interval = 1
            case 1: new.interval = 6
            default: new.interval = Int(ceil(Double(card.interval) * card.easeFactor))
            }
            new.repetitions += 1
        }

        let diff = Double(5 - score)
        new.easeFactor = max(1.3, card.easeFactor + (0.1 - diff * (0.08 + diff * 0.02)))

        new.nextReviewDate = Calendar.current.date(
            byAdding: .day, value: new.interval, to: .now
        ) ?? .now
        return new
    }
}

