import SwiftUI

enum AppScreen {
    case home, setup, scoreboard, gameOver, managePlayers
}

struct ContentView: View {
    @State private var screen: AppScreen = .home
    @State private var game: Game = .empty()
    @State private var pendingRound: Round? = nil
    @State private var showHistory = false
    @State private var showRoundEntry = false
    @State private var initialActivePlayerId: String? = nil
    @State private var completedGames: [Game] = []
    @State private var lastPlayers: [Player] = []
    @State private var knownPlayers: [KnownPlayer] = []

    var hasActiveGame: Bool {
        game.players.count > 0 && game.rounds.count > 0 && screen != .gameOver
    }

    private func loadHistory() async {
        guard let data = UserDefaults.standard.data(forKey: "yaniv.completedGames") else { return }
        let decoded = await Task.detached(priority: .userInitiated) {
            try? JSONDecoder().decode([Game].self, from: data)
        }.value
        if let games = decoded { completedGames = games }
    }

    private func saveHistory() {
        let snapshot = completedGames
        Task.detached(priority: .background) {
            if let data = try? JSONEncoder().encode(snapshot) {
                UserDefaults.standard.set(data, forKey: "yaniv.completedGames")
            }
        }
    }

    private func loadKnownPlayers() async {
        guard let data = UserDefaults.standard.data(forKey: "yaniv.knownPlayers") else { return }
        let decoded = await Task.detached(priority: .userInitiated) {
            try? JSONDecoder().decode([KnownPlayer].self, from: data)
        }.value
        if let players = decoded { knownPlayers = players }
    }

    private func saveKnownPlayers() {
        let snapshot = knownPlayers
        Task.detached(priority: .background) {
            if let data = try? JSONEncoder().encode(snapshot) {
                UserDefaults.standard.set(data, forKey: "yaniv.knownPlayers")
            }
        }
    }

    var body: some View {
        // Compute once per render pass instead of re-running totalsFor on every access
        let totals = totalsFor(game)
        let activePlayers = game.players.filter { !(totals[$0.id]?.isEliminated ?? false) }

        ZStack {
            // Main screen
            Group {
                switch screen {
                case .home:
                    HomeView(
                        hasActiveGame: hasActiveGame,
                        onNewGame: {
                            lastPlayers = game.players.isEmpty ? lastPlayers : game.players
                            game = .empty()
                            screen = .setup
                        },
                        onResume: { screen = .scoreboard },
                        onManagePlayers: { screen = .managePlayers }
                    )
                case .setup:
                    SetupView(
                        knownPlayers: knownPlayers,
                        lastPlayerIds: lastPlayers.map { $0.id },
                        onBack: { screen = .home },
                        onRosterChange: { updated in
                            knownPlayers = updated
                            saveKnownPlayers()
                        },
                        onStart: { players, threshold, updatedRoster in
                            knownPlayers = updatedRoster
                            saveKnownPlayers()
                            game = Game(players: players, threshold: threshold, rounds: [])
                            lastPlayers = players
                            screen = .scoreboard
                        }
                    )
                case .scoreboard:
                    ScoreboardView(
                        game: game,
                        totals: totals,
                        onAddRound: {
                            initialActivePlayerId = nil
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) { showRoundEntry = true }
                        },
                        onPlayerTap: { playerId in
                            initialActivePlayerId = playerId
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) { showRoundEntry = true }
                        },
                        onEndGame: { screen = .gameOver },
                        onBack: { screen = .home },
                        onShowHistory: { withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) { showHistory = true } }
                    )
                case .gameOver:
                    GameOverView(
                        game: game,
                        totals: totals,
                        onNewGame: {
                            lastPlayers = game.players
                            game = .empty()
                            screen = .setup
                        },
                        onBack: { screen = .scoreboard }
                    )
                case .managePlayers:
                    ManagePlayersView(
                        knownPlayers: $knownPlayers,
                        onClose: {
                            saveKnownPlayers()
                            screen = .home
                        }
                    )
                }
            }
            .zIndex(0)

            // Round entry sheet
            if showRoundEntry {
                RoundEntryView(
                    game: game,
                    activePlayers: activePlayers,
                    totals: totals,
                    initialActiveId: initialActivePlayerId,
                    onSave: { round in
                        initialActivePlayerId = nil
                        game.rounds.append(round)
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                            showRoundEntry = false
                        }
                        pendingRound = round
                    },
                    onCancel: {
                        initialActivePlayerId = nil
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                            showRoundEntry = false
                        }
                    }
                )
                .transition(.move(edge: .bottom))
                .zIndex(10)
            }

            // Round summary
            if let round = pendingRound {
                RoundSummaryView(
                    game: game,
                    totals: totals,
                    lastRound: round,
                    onContinue: {
                        pendingRound = nil
                        let remaining = game.players.filter { !(totals[$0.id]?.isEliminated ?? false) }
                        if remaining.count <= 1 {
                            var finished = game
                            finished.completedAt = Date()
                            completedGames.insert(finished, at: 0)
                            saveHistory()
                            // Track win in known players roster
                            if let winner = winnerOf(finished),
                               let idx = knownPlayers.firstIndex(where: { $0.id == winner.id }) {
                                knownPlayers[idx].wins += 1
                                saveKnownPlayers()
                            }
                            game = finished
                            lastPlayers = game.players
                            screen = .gameOver
                        }
                    },
                    onUndo: {
                        game.rounds = Array(game.rounds.dropLast())
                        pendingRound = nil
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(12)
            }

            // History sheet
            if showHistory {
                HistoryView(
                    game: game,
                    totals: totals,
                    onClose: {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                            showHistory = false
                        }
                    }
                )
                .transition(.move(edge: .bottom))
                .zIndex(11)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.8), value: pendingRound == nil)
        .task {
            await loadHistory()
            await loadKnownPlayers()
        }
    }
}

#Preview {
    ContentView()
}
