import Foundation
import SwiftUI

// MARK: - Data Models

struct Player: Identifiable, Equatable, Codable {
    let id: String
    var name: String
}

struct Round: Codable {
    let callerId: String
    let hands: [String: Int]
    let assafId: String?
}

struct Game: Codable {
    var players: [Player]
    var threshold: Int
    var rounds: [Round]
    var completedAt: Date? = nil

    static func empty() -> Game {
        Game(players: [], threshold: 100, rounds: [])
    }
}

struct KnownPlayer: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var wins: Int = 0
}

struct RoundDelta {
    let delta: Int
    let dropped: Bool
}

struct PlayerTotals {
    var total: Int
    var history: [RoundDelta]
    var drops: [Int]
    var isEliminated: Bool = false
    var eliminatedAfterRound: Int? = nil
}

// MARK: - Game Logic

func totalsFor(_ game: Game) -> [String: PlayerTotals] {
    var totals: [String: PlayerTotals] = [:]
    for p in game.players {
        totals[p.id] = PlayerTotals(total: 0, history: [], drops: [])
    }

    for (ri, round) in game.rounds.enumerated() {
        let assafId = round.assafId

        for p in game.players {
            if totals[p.id]!.isEliminated { continue }

            let delta: Int
            if p.id == round.callerId {
                // Assaf: caller called Yaniv but got beaten → hand + 30 penalty
                delta = assafId != nil ? (round.hands[p.id] ?? 0) + 30 : 0
            } else {
                delta = round.hands[p.id] ?? 0
            }

            let prev = totals[p.id]!.total
            var next = prev + delta
            var dropped = false
            if game.threshold == 200 {
                if next == 100 {
                    next = 0
                    dropped = true
                } else if next == 200 {
                    next = 100
                    dropped = true
                }
            } else {
                if next == 50 {
                    next = 0
                    dropped = true
                } else if next == 100 {
                    next = 50
                    dropped = true
                }
            }
            totals[p.id]!.total = next
            totals[p.id]!.history.append(RoundDelta(delta: delta, dropped: dropped))
            if dropped {
                totals[p.id]!.drops.append(ri)
            }
            if !dropped && next > game.threshold {
                totals[p.id]!.isEliminated = true
                totals[p.id]!.eliminatedAfterRound = ri
            }
        }
    }
    return totals
}

func winnerOf(_ game: Game) -> Player? {
    let t = totalsFor(game)
    let active = game.players.filter { !(t[$0.id]?.isEliminated ?? false) }
    if active.count == 1 { return active.first }
    return active.min(by: { (t[$0.id]?.total ?? 0) < (t[$1.id]?.total ?? 0) })
}

// MARK: - Helpers

let yanivSuits = ["♠", "♥", "♦", "♣", "♠", "♥"]

func suitColor(at index: Int) -> Color {
    [1, 3, 5].contains(index % 6) ? Color.cardRed : Color.ink
}

func roman(_ n: Int) -> String {
    let map = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII",
               "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX"]
    guard n >= 0, n < map.count else { return "\(n)" }
    return map[n]
}
