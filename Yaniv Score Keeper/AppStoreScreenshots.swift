#if DEBUG
import SwiftUI

// MARK: - App Store Screenshot Previews
//
// How to capture:
// 1. Open this file in Xcode and select a Preview below.
// 2. In the Xcode canvas, click "Previews" and select the target device
//    (iPhone 14 Plus → 1284×2778 px  |  iPhone 11 Pro Max → 1242×2688 px).
// 3. Use Product → Run on Simulator, then Simulator → File → Save Screen (⌘S).
// Portrait and landscape are both captured automatically when you submit via App Store Connect.

// MARK: - Sample Data

private let screenshotPlayers = [
    Player(id: "p1", name: "Alex"),
    Player(id: "p2", name: "Maya"),
    Player(id: "p3", name: "Jordan"),
    Player(id: "p4", name: "Sam"),
]

// 6-round game. Final state:
//   Jordan = 15 (LEAD · 1 DROP in round III)
//   Maya   = 65
//   Sam    = 80  (danger zone)
//   Alex   = ELIMINATED (103)
private let screenshotGame = Game(
    players: screenshotPlayers,
    threshold: 100,
    rounds: [
        // Round I — Alex calls Yaniv
        Round(callerId: "p1", hands: ["p1": 3, "p2": 14, "p3": 22, "p4": 8],  assafId: nil),
        // Round II — Jordan calls
        Round(callerId: "p3", hands: ["p1": 18, "p2": 7,  "p3": 1,  "p4": 25], assafId: nil),
        // Round III — Maya calls; Jordan hits 50 exactly → drops to 0
        Round(callerId: "p2", hands: ["p1": 12, "p2": 4,  "p3": 28, "p4": 14], assafId: nil),
        // Round IV — Alex calls but Jordan assafs! Alex gets hand + 30 penalty
        Round(callerId: "p1", hands: ["p1": 0,  "p2": 22, "p3": 9,  "p4": 14], assafId: "p3"),
        // Round V — Sam calls
        Round(callerId: "p4", hands: ["p1": 28, "p2": 11, "p3": 6,  "p4": 2],  assafId: nil),
        // Round VI — Jordan calls; Alex goes over 100 → eliminated
        Round(callerId: "p3", hands: ["p1": 15, "p2": 11, "p3": 4,  "p4": 19], assafId: nil),
    ]
)

// 5-round game. Final state:
//   Jordan = 32 (WINNER — called Yaniv three times)
//   Alex   = ELIMINATED (105)
//   Maya   = ELIMINATED (106)
private let gameOverGame = Game(
    players: [
        Player(id: "p1", name: "Jordan"),
        Player(id: "p2", name: "Maya"),
        Player(id: "p3", name: "Alex"),
    ],
    threshold: 100,
    rounds: [
        Round(callerId: "p1", hands: ["p1": 5,  "p2": 22, "p3": 31], assafId: nil),
        Round(callerId: "p2", hands: ["p1": 18, "p2": 3,  "p3": 27], assafId: nil),
        Round(callerId: "p3", hands: ["p1": 14, "p2": 33, "p3": 2],  assafId: nil),
        Round(callerId: "p1", hands: ["p1": 3,  "p2": 29, "p3": 11], assafId: nil),
        Round(callerId: "p1", hands: ["p1": 1,  "p2": 22, "p3": 36], assafId: nil),
    ]
)

// MARK: - Screenshot 1 · Home Screen

#Preview("① Home") {
    HomeView(hasActiveGame: true, onNewGame: {}, onResume: {}, onManagePlayers: {})
}

// MARK: - Screenshot 2 · Live Scoreboard

#Preview("② Scoreboard") {
    ScoreboardView(
        game: screenshotGame,
        totals: totalsFor(screenshotGame),
        onAddRound: {},
        onPlayerTap: { _ in },
        onEndGame: {},
        onBack: {},
        onShowHistory: {}
    )
}

// MARK: - Screenshot 3 · Round Entry Sheet

// Shows the card-picking sheet open over the scoreboard after 5 rounds.
#Preview("③ Round Entry") {
    let baseGame = Game(
        players: screenshotPlayers,
        threshold: 100,
        rounds: Array(screenshotGame.rounds.prefix(5))
    )
    let t = totalsFor(baseGame)
    let active = baseGame.players.filter { !(t[$0.id]?.isEliminated ?? false) }

    ZStack {
        ScoreboardView(
            game: baseGame,
            totals: t,
            onAddRound: {},
            onPlayerTap: { _ in },
            onEndGame: {},
            onBack: {},
            onShowHistory: {}
        )
        RoundEntryView(
            game: baseGame,
            activePlayers: active,
            totals: t,
            onSave: { _ in },
            onCancel: {}
        )
    }
}

// MARK: - Screenshot 4 · Round History ("The Book")

#Preview("④ History") {
    ZStack {
        ScoreboardView(
            game: screenshotGame,
            totals: totalsFor(screenshotGame),
            onAddRound: {},
            onPlayerTap: { _ in },
            onEndGame: {},
            onBack: {},
            onShowHistory: {}
        )
        HistoryView(
            game: screenshotGame,
            totals: totalsFor(screenshotGame),
            onClose: {}
        )
    }
}

// MARK: - Screenshot 5 · Game Over

#Preview("⑤ Game Over") {
    GameOverView(
        game: gameOverGame,
        totals: totalsFor(gameOverGame),
        onNewGame: {},
        onBack: {}
    )
}

#endif
