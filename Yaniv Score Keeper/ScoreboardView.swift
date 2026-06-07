import SwiftUI

struct ScoreboardView: View {
    let game: Game
    let totals: [String: PlayerTotals]
    let onAddRound: () -> Void
    let onPlayerTap: (String) -> Void
    let onEndGame: () -> Void
    let onBack: () -> Void
    let onShowHistory: () -> Void

    var ranked: [(player: Player, totals: PlayerTotals, origIndex: Int)] {
        let all = game.players.enumerated()
            .map { (i, p) in (player: p, totals: totals[p.id]!, origIndex: i) }
        let active = all.filter { !$0.totals.isEliminated }
            .sorted { $0.totals.total < $1.totals.total }
        let eliminated = all.filter { $0.totals.isEliminated }
            .sorted { ($0.totals.eliminatedAfterRound ?? 0) > ($1.totals.eliminatedAfterRound ?? 0) }
        return active + eliminated
    }

    var roundNum: Int { game.rounds.count }
    var leader: String { ranked.first?.player.name ?? "" }
    var lastRound: Round? { game.rounds.last }

    var body: some View {
        ZStack {
            PaperBackground().ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: onBack) {
                        Text("←")
                            .font(.system(size: 22, design: .serif).italic())
                            .foregroundColor(.inkSoft)
                    }
                    Spacer()
                    Text("The Tally".uppercased())
                        .font(.system(size: 10))
                        .kerning(3.0)
                        .foregroundColor(.inkFaint)
                    Spacer()
                    Button(action: onShowHistory) {
                        Text("\(roundNum) rds")
                            .font(.system(size: 13))
                            .foregroundColor(.inkSoft)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                // Round meta
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(roundNum == 0 ? "Round I" : "Round \(roman(roundNum + 1))")
                            .font(.system(size: 44, design: .serif).italic())
                            .foregroundColor(.ink)
                        Text(roundNum == 0 ? "shuffle and deal" : "\(leader) leads")
                            .font(.system(size: 11))
                            .foregroundColor(.inkSoft)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("limit".uppercased())
                            .font(.system(size: 9))
                            .kerning(2.2)
                            .foregroundColor(.inkFaint)
                        Text("\(game.threshold)")
                            .font(.system(size: 26, design: .serif).italic())
                            .foregroundColor(.ink)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 12)

                Hairline(color: .hairlineStrong)

                // Chase graph
                ChaseGraphView(game: game, totals: totals)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)

                // Rankings — tap any active player to jump straight into scoring them
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(ranked.enumerated()), id: \.element.player.id) { rankIdx, item in
                            Button(action: {
                                guard !item.totals.isEliminated else { return }
                                onPlayerTap(item.player.id)
                            }) {
                                PlayerScoreRow(
                                    rank: rankIdx,
                                    player: item.player,
                                    playerTotals: item.totals,
                                    origIndex: item.origIndex,
                                    isLeader: rankIdx == 0 && roundNum > 0,
                                    threshold: game.threshold,
                                    lastDelta: lastRound != nil ? item.totals.history.last : nil
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(item.totals.isEliminated)
                            Hairline()
                        }
                    }
                }

                // Footer
                VStack(spacing: 0) {
                    Hairline()
                    VStack(spacing: 10) {
                        Button(action: onAddRound) {
                            HStack {
                                Text("Score Round \(roman(roundNum + 1))")
                                    .font(.system(size: 16, weight: .medium))
                                    .kerning(0.4)
                                Spacer()
                                Text("+")
                                    .font(.system(size: 22, design: .serif).italic())
                            }
                            .padding(.horizontal, 22)
                            .frame(height: 56)
                            .background(Color.ink)
                            .foregroundColor(.paper)
                            .cornerRadius(14)
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .padding(.horizontal, 20)
                        .padding(.top, 14)

                        if roundNum > 0 {
                            Button(action: onEndGame) {
                                Text("End game early".uppercased())
                                    .font(.system(size: 12))
                                    .kerning(1.2)
                                    .foregroundColor(.inkFaint)
                            }
                        }
                    }
                    .padding(.bottom, 28)
                    .background(Color.paper)
                }
            }
        }
    }
}

// MARK: - Chase Graph

struct ChaseGraphView: View {
    let game: Game
    let totals: [String: PlayerTotals]

    var body: some View {
        if game.rounds.isEmpty {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.ink.opacity(0.025))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                            .foregroundColor(.hairlineStrong)
                    )
                Text("Chase graph  ·  awaits round I".uppercased())
                    .font(.system(size: 11))
                    .kerning(1.8)
                    .foregroundColor(.inkFaint)
            }
            .frame(height: 96)
        } else {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.ink.opacity(0.025))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.hairline, lineWidth: 0.5)
                    )

                Text("The Chase".uppercased())
                    .font(.system(size: 9, weight: .medium))
                    .kerning(2.2)
                    .foregroundColor(.inkFaint)
                    .padding(.top, 6)
                    .padding(.leading, 12)

                Canvas { ctx, size in
                    drawGraph(ctx: ctx, size: size)
                }
                .padding(EdgeInsets(top: 8, leading: 6, bottom: 4, trailing: 6))
            }
            .frame(height: 96)
        }
    }

    private func drawGraph(ctx: GraphicsContext, size: CGSize) {
        let W = size.width, H = size.height
        let padL: CGFloat = 18, padR: CGFloat = 40, padT: CGFloat = 12, padB: CGFloat = 16
        let innerW = W - padL - padR
        let innerH = H - padT - padB
        let rounds = game.rounds.count
        guard rounds > 0 else { return }

        func xAt(_ i: Int) -> CGFloat { padL + CGFloat(i) / CGFloat(rounds) * innerW }

        var peak = game.threshold
        for p in game.players {
            var cum = 0
            for h in totals[p.id]!.history {
                cum = h.dropped ? 0 : cum + h.delta
                peak = max(peak, cum)
            }
        }
        let yMax = CGFloat(peak)
        func yAt(_ v: CGFloat) -> CGFloat { padT + innerH - (v / yMax) * innerH }

        // Threshold line
        let threshY = yAt(CGFloat(game.threshold))
        var threshPath = Path()
        threshPath.move(to: CGPoint(x: padL, y: threshY))
        threshPath.addLine(to: CGPoint(x: W - padR, y: threshY))
        ctx.stroke(threshPath, with: .color(Color.cardRed.opacity(0.55)),
                   style: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
        ctx.draw(
            Text("\(game.threshold)").font(.system(size: 8, design: .monospaced)).foregroundColor(.cardRed.opacity(0.75)),
            at: CGPoint(x: W - padR + 18, y: threshY),
            anchor: .center
        )

        // Baseline
        var basePath = Path()
        basePath.move(to: CGPoint(x: padL, y: yAt(0)))
        basePath.addLine(to: CGPoint(x: W - padR, y: yAt(0)))
        ctx.stroke(basePath, with: .color(Color.hairlineStrong), style: StrokeStyle(lineWidth: 0.5))

        // Player lines
        for (i, p) in game.players.enumerated() {
            let t = totals[p.id]!
            let color: Color = [1, 3, 5].contains(i) ? .cardRed : .ink

            var points: [(x: CGFloat, y: CGFloat, dropped: Bool)] = [(xAt(0), yAt(0), false)]
            var cum = 0
            for (ri, h) in t.history.enumerated() {
                cum = h.dropped ? 0 : cum + h.delta
                points.append((xAt(ri + 1), yAt(CGFloat(min(cum, Int(yMax)))), h.dropped))
            }

            var linePath = Path()
            for (j, pt) in points.enumerated() {
                if j == 0 { linePath.move(to: CGPoint(x: pt.x, y: pt.y)) }
                else { linePath.addLine(to: CGPoint(x: pt.x, y: pt.y)) }
            }
            ctx.stroke(linePath, with: .color(color.opacity(0.9)),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))

            for pt in points {
                let r: CGFloat = pt.dropped ? 2.2 : 1.4
                let dotColor: Color = pt.dropped ? .cardGreen : color
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                         with: .color(dotColor))
            }

            if let last = points.last {
                ctx.draw(
                    Text("\(t.total)").font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundColor(color),
                    at: CGPoint(x: W - padR + 20, y: last.y),
                    anchor: .center
                )
            }
        }

        // X-ticks
        for i in 0...rounds {
            let x = xAt(i)
            var tickPath = Path()
            tickPath.move(to: CGPoint(x: x, y: yAt(0)))
            tickPath.addLine(to: CGPoint(x: x, y: yAt(0) + 2))
            ctx.stroke(tickPath, with: .color(Color.hairlineStrong), style: StrokeStyle(lineWidth: 0.5))
            let label = i == 0 ? "·" : roman(i)
            ctx.draw(
                Text(label).font(.system(size: 7.5, design: .monospaced)).foregroundColor(.inkFaint),
                at: CGPoint(x: x, y: H - 1),
                anchor: .bottom
            )
        }
    }
}

// MARK: - Player Score Row

struct PlayerScoreRow: View {
    let rank: Int
    let player: Player
    let playerTotals: PlayerTotals
    let origIndex: Int
    let isLeader: Bool
    let threshold: Int
    let lastDelta: RoundDelta?

    var out: Bool { playerTotals.isEliminated }
    var dangerous: Bool { !playerTotals.isEliminated && playerTotals.total >= threshold - 20 }
    var pct: Double { min(1.0, Double(playerTotals.total) / Double(threshold)) }

    var rankLabel: String {
        rank == 0 ? "lead" : ["2nd", "3rd", "4th", "5th", "6th"][min(rank - 1, 5)]
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(spacing: 2) {
                Text(yanivSuits[origIndex % 6])
                    .font(.system(size: 24))
                    .foregroundColor(suitColor(at: origIndex))
                Text(rankLabel.uppercased())
                    .font(.system(size: 9, weight: .semibold))
                    .kerning(1.4)
                    .foregroundColor(isLeader ? .cardGreen : .inkFaint)
            }
            .frame(width: 36)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(player.name)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(.ink)
                        .lineLimit(1)

                    if !playerTotals.drops.isEmpty {
                        Text("×\(playerTotals.drops.count) DROP".uppercased())
                            .font(.system(size: 9, weight: .semibold))
                            .kerning(1.0)
                            .foregroundColor(.cardGreen)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .overlay(
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(Color.cardGreen, lineWidth: 0.5)
                            )
                    }
                }

                if playerTotals.isEliminated {
                    Text("ELIMINATED")
                        .font(.system(size: 9, weight: .bold))
                        .kerning(1.4)
                        .foregroundColor(.cardRed)
                } else {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 999)
                                .fill(Color.ink.opacity(0.08))
                            RoundedRectangle(cornerRadius: 999)
                                .fill(dangerous ? Color.cardRed : (isLeader ? Color.cardGreen : Color.ink))
                                .frame(width: geo.size.width * pct)
                                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: pct)
                        }
                    }
                    .frame(height: 3)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(playerTotals.total)")
                    .font(.system(size: 44, design: .serif).italic())
                    .foregroundColor(playerTotals.isEliminated ? .cardRed : (dangerous ? .cardRed : .ink))
                    .lineLimit(1)

                if let d = lastDelta {
                    Group {
                        if d.dropped { Text("↓ DROP") }
                        else if d.delta == 0 { Text("— 0") }
                        else { Text("+ \(d.delta)") }
                    }
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(d.dropped ? .cardGreen : .inkFaint)
                }
            }
            .frame(minWidth: 64, alignment: .trailing)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .opacity(out ? 0.5 : 1.0)
    }
}

#Preview {
    let game = Game(
        players: [Player(id: "p1", name: "Alex"), Player(id: "p2", name: "Mia"), Player(id: "p3", name: "Sam")],
        threshold: 100,
        rounds: [
            Round(callerId: "p1", hands: ["p1": 4, "p2": 12, "p3": 8], assafId: nil),
            Round(callerId: "p3", hands: ["p1": 22, "p2": 6, "p3": 5], assafId: nil),
        ]
    )
    ScoreboardView(game: game, totals: totalsFor(game), onAddRound: {}, onPlayerTap: { _ in }, onEndGame: {}, onBack: {}, onShowHistory: {})
}
