import SwiftUI

struct RoundSummaryView: View {
    let game: Game
    let totals: [String: PlayerTotals]
    let lastRound: Round
    let onContinue: () -> Void
    let onUndo: () -> Void

    var callerName: String { game.players.first(where: { $0.id == lastRound.callerId })?.name ?? "" }
    var assafName: String? { lastRound.assafId.flatMap { id in game.players.first(where: { $0.id == id })?.name } }

    var rows: [(player: Player, delta: Int, dropped: Bool, total: Int)] {
        game.players.map { p in
            let t = totals[p.id]!
            let last = t.history.last!
            return (player: p, delta: last.delta, dropped: last.dropped, total: t.total)
        }
    }

    var body: some View {
        ZStack {
            Color.ink.opacity(0.40)
                .ignoresSafeArea()
                .onTapGesture { onContinue() }

            VStack(spacing: 0) {
                // Title
                VStack(spacing: 8) {
                    Text((lastRound.assafId != nil ? "Assaf!" : "Round Sealed").uppercased())
                        .font(.system(size: 10))
                        .kerning(3.0)
                        .foregroundColor(.inkFaint)

                    Group {
                        if lastRound.assafId != nil {
                            Text("\(Text(callerName).italic()) was assafed")
                        } else {
                            Text("\(Text(callerName).italic()) took it")
                        }
                    }
                    .font(.system(size: 40, design: .serif))
                    .foregroundColor(.ink)
                    .multilineTextAlignment(.center)
                }
                .padding(.top, 28)
                .padding(.horizontal, 24)

                // Rows
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.player.id) { i, row in
                        HStack(alignment: .lastTextBaseline) {
                            Text(yanivSuits[game.players.firstIndex(where: { $0.id == row.player.id })! % 6])
                                .font(.system(size: 16))
                                .foregroundColor(suitColor(at: game.players.firstIndex(where: { $0.id == row.player.id })!))
                                .frame(width: 22, alignment: .center)
                                .padding(.trailing, 4)

                            Text(row.player.name)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.ink)

                            Spacer()

                            Group {
                                if row.dropped { Text("↓ DROP") }
                                else if row.delta == 0 { Text("—") }
                                else { Text("+\(row.delta)") }
                            }
                            .font(.system(size: 13, design: .monospaced).weight(.semibold))
                            .foregroundColor(row.dropped ? .cardGreen : (row.delta == 0 ? .inkFaint : (row.delta >= 30 ? .cardRed : .inkSoft)))
                            .frame(minWidth: 50, alignment: .trailing)

                            Text("\(row.total)")
                                .font(.system(size: 26, design: .serif).italic())
                                .foregroundColor(.ink)
                                .frame(minWidth: 50, alignment: .trailing)
                                .padding(.leading, 10)
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                        if i < rows.count - 1 { Hairline() }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                // Undo only — auto-dismisses after 2 seconds
                VStack(spacing: 8) {
                    Button(action: onUndo) {
                        Text("Undo this round".uppercased())
                            .font(.system(size: 12))
                            .kerning(1.4)
                            .foregroundColor(.inkFaint)
                            .frame(height: 36)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 22)
            }
            .background(PaperBackground())
            .cornerRadius(22)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color.hairlineStrong, lineWidth: 0.5)
            )
            .shadow(color: Color.black.opacity(0.30), radius: 30, x: 0, y: 15)
            .padding(20)
        }
        .task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            onContinue()
        }
    }
}
