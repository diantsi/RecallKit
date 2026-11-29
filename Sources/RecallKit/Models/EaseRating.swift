//
//  EaseRating.swift
//  RecallKit
//
//  Created by Діана Цісарук on 21.11.2026.
//

/// How well the learner recalled an item during a review.
///
/// `EaseScore` follows the 0–5 quality scale of the SuperMemo SM-2 algorithm.
/// Pass it to ``RecallScheduler/schedule(id:score:)`` after the learner answers.
///
/// Scores below ``hesitate`` (``blackout``, ``failure``, ``difficult``) count as a
/// failed recall: the item's repetition streak is reset and it comes back the next day.
/// Scores of ``hesitate`` and above count as a successful recall and grow the interval.
public enum EaseScore: Int, Sendable, CaseIterable {
    /// Complete blackout: the learner did not remember the item at all.
    case blackout = 0
    /// Incorrect answer, but the correct one felt familiar once shown.
    case failure = 1
    /// Incorrect answer, but the correct one seemed easy to recall once shown.
    case difficult = 2
    /// Correct answer recalled with serious difficulty. The lowest passing score.
    case hesitate = 3
    /// Correct answer after some hesitation.
    case good = 4
    /// Correct answer recalled instantly and effortlessly.
    case perfect = 5
}
