import SwiftUI

struct GameOverView: View {
    let game: Game
    let totals: [String: PlayerTotals]
    let onNewGame: () -> Void
    let onBack: () -> Void

    var ranked: [(player: Player, total: Int, drops: Int, origIndex: Int)] {
        game.players.enumerated()
            .map { (i, p) in (player: p, total: totals[p.id]!.total, drops: totals[p.id]!.drops.count, origIndex: i) }
            .sorted { $0.total < $1.total }
    }

    var winner: (player: Player, total: Int, drops: Int, origIndex: Int) { ranked[0] }

    var body: some View {
        ZStack {
            PaperBackground().ignoresSafeArea()

            // Decorative frame
            RoundedRectangle(cornerRadius: 34)
                .stroke(Color.hairlineStrong, lineWidth: 0.5)
                .padding(14)
                .allowsHitTesting(false)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Text("Hand  ·  Closed".uppercased())
                    .font(.system(size: 10))
                    .kerning(3.2)
                    .foregroundColor(.inkFaint)
                    .padding(.top, 20)

                // Winner
                VStack(spacing: 0) {
                    Text(yanivSuits[winner.origIndex % 6])
                        .font(.system(size: 56))
                        .foregroundColor(suitColor(at: winner.origIndex))
                    Text("The Winner".uppercased())
                        .font(.system(size: 11))
                        .kerning(2.8)
                        .foregroundColor(.inkSoft)
                        .padding(.top, 14)
                    Text(winner.player.name)
                        .font(.system(size: 64, design: .serif).italic())
                        .foregroundColor(.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.top, 4)
                    Text("finished with ")
                        + Text("\(winner.total)")
                            .font(.system(size: 14, design: .monospaced).weight(.semibold))
                        + Text(" points")
                }
                .multilineTextAlignment(.center)
                .padding(.top, 38)
                .font(.system(size: 13))
                .foregroundColor(.inkSoft)

                // Final tally
                VStack(alignment: .leading, spacing: 0) {
                    SectionLabel(text: "Final tally")

                    VStack(spacing: 0) {
                        ForEach(Array(ranked.dropFirst().enumerated()), id: \.element.player.id) { i, item in
                            HStack(alignment: .lastTextBaseline) {
                                Text(["II", "III", "IV", "V", "VI"][min(i, 4)])
                                    .font(.system(size: 11, weight: .semibold))
                                    .kerning(0.6)
                                    .foregroundColor(.inkFaint)
                                    .frame(width: 22, alignment: .leading)

                                Text(yanivSuits[item.origIndex % 6])
                                    .font(.system(size: 16))
                                    .foregroundColor(suitColor(at: item.origIndex))
                                    .padding(.trailing, 6)

                                Text(item.player.name)
                                    .font(.system(size: 15))
                                    .foregroundColor(.ink)

                                Spacer()

                                Text("\(item.total)")
                                    .font(.system(size: 26, design: .serif).italic())
                                    .foregroundColor(.ink)
                            }
                            .padding(.vertical, 10)
                            .padding(.horizontal, 4)
                            Hairline()
                        }
                    }
                }
                .padding(.top, 32)
                .padding(.horizontal, 24)

                Spacer()

                Text("\(game.rounds.count) rounds played".uppercased())
                    .font(.system(size: 11))
                    .kerning(1.2)
                    .foregroundColor(.inkFaint)
                    .padding(.bottom, 14)

                HStack(spacing: 8) {
                    Button(action: onBack) {
                        Text("Review")
                            .font(.system(size: 15, weight: .medium))
                            .kerning(0.4)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.hairlineStrong, lineWidth: 0.5)
                            )
                            .foregroundColor(.ink)
                            .cornerRadius(14)
                    }
                    .buttonStyle(ScaleButtonStyle())

                    Button(action: onNewGame) {
                        HStack(spacing: 8) {
                            Text("Deal Again")
                                .font(.system(size: 15, weight: .medium))
                                .kerning(0.4)
                            Text("↻")
                                .font(.system(size: 20, design: .serif).italic())
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.ink)
                        .foregroundColor(.paper)
                        .cornerRadius(14)
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }
}

#Preview {
    let game = Game(
        players: [Player(id: "p1", name: "Alex"), Player(id: "p2", name: "Mia")],
        threshold: 100,
        rounds: [Round(callerId: "p1", hands: ["p1": 3, "p2": 45], assafId: nil)]
    )
    GameOverView(game: game, totals: totalsFor(game), onNewGame: {}, onBack: {})
}
