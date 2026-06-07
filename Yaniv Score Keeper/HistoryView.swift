import SwiftUI

struct HistoryView: View {
    let game: Game
    let totals: [String: PlayerTotals]
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.ink.opacity(0.40)
                .ignoresSafeArea()
                .onTapGesture { onClose() }

            VStack(spacing: 0) {
                GrabberHandle()

                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("The Book".uppercased())
                            .font(.system(size: 10))
                            .kerning(3.0)
                            .foregroundColor(.inkFaint)
                        Text("History")
                            .font(.system(size: 32, design: .serif).italic())
                            .foregroundColor(.ink)
                    }
                    Spacer()
                    Button("Done", action: onClose)
                        .font(.system(size: 14))
                        .foregroundColor(.inkSoft)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 14)

                ScrollView {
                    if game.rounds.isEmpty {
                        Text("No rounds yet.")
                            .font(.system(size: 13))
                            .foregroundColor(.inkFaint)
                            .padding(40)
                    } else {
                        VStack(spacing: 8) {
                            ForEach(Array(game.rounds.enumerated()), id: \.offset) { ri, round in
                                RoundHistoryCard(
                                    roundIndex: ri,
                                    round: round,
                                    game: game,
                                    totals: totals
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                }
            }
            .background(PaperBackground())
            .clipShape(RoundedCornerShape(corners: [.topLeft, .topRight], radius: 24))
            .frame(maxHeight: UIScreen.main.bounds.height * 0.78)
        }
        .ignoresSafeArea()
    }
}

struct RoundHistoryCard: View {
    let roundIndex: Int
    let round: Round
    let game: Game
    let totals: [String: PlayerTotals]

    var callerName: String { game.players.first(where: { $0.id == round.callerId })?.name ?? "" }
    var assafName: String? { round.assafId.flatMap { id in game.players.first(where: { $0.id == id })?.name } }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .lastTextBaseline) {
                Text("Round \(roman(roundIndex + 1))")
                    .font(.system(size: 22, design: .serif).italic())
                    .foregroundColor(.ink)
                Spacer()
                Group {
                    if let assaf = assafName {
                        (Text(assaf).italic() + Text(" assaf'd ") + Text(callerName).italic())
                    } else {
                        (Text(callerName).italic() + Text(" called"))
                    }
                }
                .font(.system(size: 11))
                .foregroundColor(.inkSoft)
            }

            // 3-col grid of player deltas
            let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(game.players.enumerated()), id: \.element.id) { i, player in
                    let h = totals[player.id]!.history[roundIndex]
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 3) {
                            Text(yanivSuits[i % 6])
                                .font(.system(size: 9))
                                .foregroundColor(suitColor(at: i))
                            Text(player.name.uppercased())
                                .font(.system(size: 9))
                                .kerning(1.0)
                                .foregroundColor(.inkFaint)
                                .lineLimit(1)
                        }
                        Group {
                            if h.dropped { Text("↓ 0") }
                            else if h.delta == 0 { Text("—") }
                            else { Text("+\(h.delta)") }
                        }
                        .font(.system(size: 13, design: .monospaced).weight(.semibold))
                        .foregroundColor(h.dropped ? .cardGreen : .ink)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.paper2)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.hairline, lineWidth: 0.5))
        .cornerRadius(12)
    }
}
