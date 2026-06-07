import SwiftUI

// MARK: - Card Definitions

struct CardDef: Identifiable, Equatable {
    let id: String
    let rank: String
    let value: Int
    let suit: String
    var isJoker: Bool = false
}

let CARD_RACK: [CardDef] = [
    CardDef(id: "A",  rank: "A",  value: 1,  suit: "♠"),
    CardDef(id: "2",  rank: "2",  value: 2,  suit: "♥"),
    CardDef(id: "3",  rank: "3",  value: 3,  suit: "♦"),
    CardDef(id: "4",  rank: "4",  value: 4,  suit: "♣"),
    CardDef(id: "5",  rank: "5",  value: 5,  suit: "♠"),
    CardDef(id: "6",  rank: "6",  value: 6,  suit: "♥"),
    CardDef(id: "7",  rank: "7",  value: 7,  suit: "♦"),
    CardDef(id: "8",  rank: "8",  value: 8,  suit: "♣"),
    CardDef(id: "9",  rank: "9",  value: 9,  suit: "♠"),
    CardDef(id: "10", rank: "10", value: 10, suit: "♥"),
    CardDef(id: "J",  rank: "J",  value: 10, suit: "♦"),
    CardDef(id: "Q",  rank: "Q",  value: 10, suit: "♣"),
    CardDef(id: "K",  rank: "K",  value: 10, suit: "♠"),
    CardDef(id: "★",  rank: "★",  value: 0,  suit: "★", isJoker: true),
]

struct CardInHand: Identifiable, Equatable {
    let id = UUID()
    let rank: String
    let suit: String
    let value: Int
    let isJoker: Bool

    static func == (lhs: CardInHand, rhs: CardInHand) -> Bool {
        lhs.rank == rhs.rank && lhs.suit == rhs.suit && lhs.value == rhs.value && lhs.isJoker == rhs.isJoker
    }
}

// MARK: - Round Entry Sheet

struct RoundEntryView: View {
    let game: Game
    let activePlayers: [Player]
    let totals: [String: PlayerTotals]
    let onSave: (Round) -> Void
    let onCancel: () -> Void

    @State private var callerId: String? = nil
    @State private var assafIdManual: String? = nil
    @State private var tallies: [String: [CardInHand]]
    @State private var activeId: String?

    init(game: Game, activePlayers: [Player], totals: [String: PlayerTotals], initialActiveId: String? = nil, onSave: @escaping (Round) -> Void, onCancel: @escaping () -> Void) {
        self.game = game
        self.activePlayers = activePlayers
        self.totals = totals
        self.onSave = onSave
        self.onCancel = onCancel
        _tallies = State(initialValue: Dictionary(uniqueKeysWithValues: activePlayers.map { ($0.id, [CardInHand]()) }))
        let startId = initialActiveId.flatMap { id in activePlayers.first(where: { $0.id == id })?.id } ?? activePlayers.first?.id
        _activeId = State(initialValue: startId)
    }

    func handValue(_ id: String) -> Int {
        tallies[id]?.reduce(0) { $0 + $1.value } ?? 0
    }

    func isComplete(_ id: String) -> Bool { !(tallies[id]?.isEmpty ?? true) }

    var autoYanivId: String? {
        let zeroHands = activePlayers.filter { !(tallies[$0.id]?.isEmpty ?? true) && handValue($0.id) == 0 }
        guard zeroHands.count == 1 else { return nil }
        return zeroHands.first?.id
    }

    var effectiveCallerId: String? { callerId ?? autoYanivId }
    var callerHand: Int { effectiveCallerId.map { handValue($0) } ?? 0 }

    var assafId: String? { assafIdManual }
    var activeIsCaller: Bool { activeId == effectiveCallerId }
    var activeIsAssaf: Bool { activeId == assafId }
    var canSave: Bool { canDone }
    var canDone: Bool { effectiveCallerId != nil && callerHand <= 7 }

    func addCard(_ card: CardDef) {
        guard let aid = activeId, handValue(aid) + card.value <= 60 else { return }
        tallies[aid, default: []].append(CardInHand(rank: card.rank, suit: card.suit, value: card.value, isJoker: card.isJoker))
    }

    func undoCard() {
        guard let aid = activeId else { return }
        tallies[aid]?.removeLast()
    }

    func clearCards() {
        guard let aid = activeId else { return }
        tallies[aid] = []
    }

    func toggleYaniv() {
        guard let aid = activeId else { return }
        if callerId == aid {
            callerId = nil
            assafIdManual = nil
        } else {
            callerId = aid
            assafIdManual = nil  // clear assaf when switching caller
        }
    }

    func toggleAssaf() {
        guard let aid = activeId else { return }
        if assafIdManual == aid {
            assafIdManual = nil
        } else {
            // Pressing Assafed on a player means they called Yaniv and got beaten
            assafIdManual = aid
            callerId = aid
        }
    }

    func save() {
        guard let cid = effectiveCallerId, callerHand <= 7 else { return }
        let hands = Dictionary(uniqueKeysWithValues: activePlayers.map { ($0.id, handValue($0.id)) })
        onSave(Round(callerId: cid, hands: hands, assafId: assafId))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.ink.opacity(0.32)
                .ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(spacing: 0) {
                GrabberHandle()

                // Header
                HStack {
                    Button("Cancel", action: onCancel)
                        .font(.system(size: 13))
                        .foregroundColor(.inkSoft)
                    Spacer()
                    VStack(spacing: 1) {
                        Text("The Hand".uppercased())
                            .font(.system(size: 9))
                            .kerning(2.8)
                            .foregroundColor(.inkFaint)
                        Text("Round \(roman(game.rounds.count + 1))")
                            .font(.system(size: 24, design: .serif).italic())
                            .foregroundColor(.ink)
                    }
                    Spacer()
                    Button("Save") { save() }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(canSave ? .ink : .inkFaint)
                        .disabled(!canSave)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

                Hairline()

                // Step 1 hint
                if effectiveCallerId == nil {
                    HStack(spacing: 6) {
                        Text("STEP 1")
                            .font(.system(size: 9, weight: .bold))
                            .kerning(1.8)
                            .foregroundColor(.cardGreen)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.cardGreen, lineWidth: 0.5))
                        HStack(spacing: 0) {
                            Text("Tap a player, then mark them ")
                            Text("Yaniv").italic()
                        }
                        .font(.system(size: 11))
                        .foregroundColor(.inkSoft)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                }

                // Player rows
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(activePlayers.enumerated()), id: \.element.id) { i, player in
                            RoundPlayerRow(
                                player: player,
                                suitIndex: i,
                                isActive: player.id == activeId,
                                isCaller: player.id == effectiveCallerId,
                                isAssaf: player.id == assafId,
                                isComplete: isComplete(player.id),
                                total: handValue(player.id),
                                cards: tallies[player.id] ?? [],
                                currentScore: totals[player.id]?.total,
                                onPick: { activeId = player.id }
                            )
                            .equatable()
                        }

                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                }

                // Tally pad
                TallyPadView(
                    activePlayerName: activePlayers.first(where: { $0.id == activeId })?.name,
                    total: activeId.map { handValue($0) } ?? 0,
                    currentGameScore: activeId.flatMap { totals[$0]?.total },
                    activeIsCaller: activeIsCaller,
                    activeIsAssaf: activeIsAssaf,
                    callerLimitWarning: activeIsCaller && (activeId.map { handValue($0) } ?? 0) > 7,
                    canDone: canDone,
                    onToggleYaniv: toggleYaniv,
                    onToggleAssaf: toggleAssaf,
                    onCard: addCard,
                    onUndo: undoCard,
                    onClear: clearCards,
                    onDone: save
                )
            }
            .background(PaperBackground())
            .clipShape(RoundedCornerShape(corners: [.topLeft, .topRight], radius: 24))
        }
        .ignoresSafeArea()
    }
}

struct RoundedCornerShape: Shape {
    var corners: UIRectCorner
    var radius: CGFloat
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners,
                                cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

// MARK: - Player Row

struct RoundPlayerRow: View {
    let player: Player
    let suitIndex: Int
    let isActive: Bool
    let isCaller: Bool
    let isAssaf: Bool
    let isComplete: Bool
    let total: Int
    let cards: [CardInHand]
    let currentScore: Int?
    let onPick: () -> Void

    var body: some View {
        Button(action: onPick) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    Text(yanivSuits[suitIndex % 6])
                        .font(.system(size: 22))
                        .foregroundColor(suitColor(at: suitIndex))
                        .frame(width: 22, alignment: .center)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(player.name)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.ink)
                                .lineLimit(1)
                            if let cs = currentScore {
                                Text("\(cs)")
                                    .font(.system(size: 11, design: .serif).italic())
                                    .foregroundColor(.inkFaint)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.hairline, lineWidth: 0.5))
                            }
                            if isCaller {
                                Text("called".uppercased())
                                    .font(.system(size: 9, weight: .semibold))
                                    .kerning(1.8)
                                    .foregroundColor(.cardGreen)
                            }
                            if isAssaf {
                                Text("ASSAF")
                                    .font(.system(size: 9, weight: .bold))
                                    .kerning(1.8)
                                    .foregroundColor(.paper)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.cardRed)
                                    .cornerRadius(3)
                            }
                            if isComplete && !isActive {
                                Spacer()
                                Text("✓")
                                    .font(.system(size: 11))
                                    .foregroundColor(.inkFaint)
                            }
                        }
                        if isCaller && total > 7 {
                            Text("caller's hand must be 7 or less")
                                .font(.system(size: 10))
                                .foregroundColor(.cardRed)
                        }
                    }

                    Spacer()

                    Text((isComplete || !cards.isEmpty) ? "\(total)" : "—")
                        .font(.system(size: isActive ? 40 : 32, design: .serif).italic())
                        .foregroundColor(isAssaf ? .cardRed : (isComplete ? .ink : .inkFaint))
                        .lineLimit(1)
                }

                if isActive {
                    if cards.isEmpty {
                        Text("Tap a card below".uppercased())
                            .font(.system(size: 11))
                            .kerning(1.0)
                            .foregroundColor(.inkFaint)
                            .padding(.top, 6)
                            .padding(.leading, 34)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(cards) { card in
                                    MiniCardView(rank: card.rank, suit: card.suit)
                                }
                            }
                        }
                        .padding(.top, 6)
                        .padding(.leading, 34)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(isActive ? Color.paper2 : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isActive ? Color.ink : (isComplete ? Color.hairline : Color.ink.opacity(0.06)),
                            lineWidth: isActive ? 1 : 0.5)
            )
            .cornerRadius(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 3)
    }
}

extension RoundPlayerRow: Equatable {
    static func == (lhs: RoundPlayerRow, rhs: RoundPlayerRow) -> Bool {
        lhs.player == rhs.player &&
        lhs.suitIndex == rhs.suitIndex &&
        lhs.isActive == rhs.isActive &&
        lhs.isCaller == rhs.isCaller &&
        lhs.isAssaf == rhs.isAssaf &&
        lhs.isComplete == rhs.isComplete &&
        lhs.total == rhs.total &&
        lhs.cards == rhs.cards &&
        lhs.currentScore == rhs.currentScore
    }
}

// MARK: - Mini Card

struct MiniCardView: View {
    let rank: String
    let suit: String
    var isRed: Bool { suit == "♥" || suit == "♦" }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color.paper2)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.hairline, lineWidth: 0.5))
                .shadow(color: Color.black.opacity(0.06), radius: 1.5, x: 0, y: 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(rank).font(.system(size: 12, design: .serif).italic()).foregroundColor(isRed ? .cardRed : .ink)
                Text(suit).font(.system(size: 9)).foregroundColor(isRed ? .cardRed : .ink)
            }
            .padding(.top, 3)
            .padding(.leading, 4)
        }
        .frame(width: 28, height: 40)
    }
}

// MARK: - Card Chip

struct CardChipView: View {
    let card: CardDef
    let onTap: () -> Void
    let disabled: Bool
    var isRed: Bool { card.suit == "♥" || card.suit == "♦" }
    var color: Color { card.isJoker ? .gold : (isRed ? .cardRed : .ink) }

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.paper2)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.hairline, lineWidth: 0.5))
                    .shadow(color: Color.black.opacity(0.06), radius: 1.5, x: 0, y: 1)
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.rank).font(.system(size: 16, design: .serif).italic()).foregroundColor(color)
                    Text(card.suit).font(.system(size: 12)).foregroundColor(color)
                }
                .padding(.top, 4)
                .padding(.leading, 5)
                if card.isJoker {
                    Text("JOK")
                        .font(.system(size: 8))
                        .kerning(1.0)
                        .foregroundColor(.gold)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .padding(.bottom, 4)
                        .padding(.leading, 5)
                }
            }
            .frame(width: 40, height: 56)
            .contentShape(Rectangle())
            .opacity(disabled ? 0.4 : 1)
        }
        .disabled(disabled)
        .buttonStyle(ScaleButtonStyle(scale: 0.94))
    }
}

extension CardChipView: Equatable {
    static func == (lhs: CardChipView, rhs: CardChipView) -> Bool {
        lhs.card == rhs.card && lhs.disabled == rhs.disabled
    }
}

// MARK: - Tally Pad

struct TallyPadView: View {
    let activePlayerName: String?
    let total: Int
    let currentGameScore: Int?
    let activeIsCaller: Bool
    let activeIsAssaf: Bool
    let callerLimitWarning: Bool
    let canDone: Bool
    let onToggleYaniv: () -> Void
    let onToggleAssaf: () -> Void
    let onCard: (CardDef) -> Void
    let onUndo: () -> Void
    let onClear: () -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            VStack(spacing: 12) {
                // Running total
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text((activePlayerName == nil ? "Pick a player" : (activeIsCaller ? "Caller's hand" : "Counting")).uppercased())
                            .font(.system(size: 10))
                            .kerning(2.2)
                            .foregroundColor(.inkFaint)
                        if let name = activePlayerName {
                            HStack(alignment: .lastTextBaseline, spacing: 6) {
                                Text(name)
                                    .font(.system(size: 20, design: .serif).italic())
                                    .foregroundColor(.ink)
                                if let cs = currentGameScore {
                                    Text("· \(cs) pts")
                                        .font(.system(size: 11))
                                        .foregroundColor(.inkFaint)
                                }
                            }
                        }
                    }
                    Spacer()
                    HStack(alignment: .lastTextBaseline, spacing: 8) {
                        Text("total".uppercased())
                            .font(.system(size: 10))
                            .kerning(1.8)
                            .foregroundColor(.inkFaint)
                        Text("\(total)")
                            .font(.system(size: 48, design: .serif).italic())
                            .foregroundColor(callerLimitWarning ? .cardRed : .ink)
                    }
                }
                .padding(.horizontal, 4)

                // Role toggles
                HStack(spacing: 8) {
                    RoleToggleButton(label: "Yaniv", glyph: "♥", color: .cardGreen,
                                     active: activeIsCaller, disabled: activePlayerName == nil, onTap: onToggleYaniv)
                    RoleToggleButton(label: "Assafed", glyph: "✦", color: .cardRed,
                                     active: activeIsAssaf,
                                     disabled: activePlayerName == nil,
                                     onTap: onToggleAssaf)
                }

                // Card rack
                VStack(spacing: 6) {
                    HStack(spacing: 5) {
                        ForEach(CARD_RACK.prefix(7)) { card in
                            CardChipView(card: card, onTap: { onCard(card) },
                                         disabled: activePlayerName == nil || total + card.value > 60)
                            .equatable()
                        }
                    }
                    HStack(spacing: 5) {
                        ForEach(Array(CARD_RACK.suffix(7))) { card in
                            CardChipView(card: card, onTap: { onCard(card) },
                                         disabled: activePlayerName == nil || total + card.value > 60)
                            .equatable()
                        }
                    }
                }
                .opacity(activePlayerName == nil ? 0.35 : 1)

                // Action row
                HStack(spacing: 6) {
                    TallyActionBtn(label: "⌫", disabled: activePlayerName == nil || total == 0, onTap: onUndo)
                    TallyActionBtn(label: "Reset", disabled: activePlayerName == nil || total == 0, onTap: onClear)
                    TallyActionBtn(label: "Done", primary: true,
                                   disabled: !canDone, flex: 2, onTap: onDone)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 20)
            .background(Color.ink.opacity(0.03))
        }
    }
}

struct RoleToggleButton: View {
    let label: String
    let glyph: String
    let color: Color
    let active: Bool
    let disabled: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: disabled ? {} : onTap) {
            HStack(spacing: 8) {
                Text(active ? "✓" : glyph).font(.system(size: 14)).opacity(0.9)
                Text(label.uppercased()).font(.system(size: 12, weight: .semibold)).kerning(1.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(active ? color : Color.clear)
            .foregroundColor(active ? .paper : (disabled ? .inkFaint : color))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(active ? color : (disabled ? Color.hairline : color), lineWidth: 1)
            )
            .cornerRadius(10)
            .contentShape(Rectangle())
            .opacity(disabled && !active ? 0.45 : 1)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct TallyActionBtn: View {
    let label: String
    var primary: Bool = false
    var disabled: Bool = false
    var flex: Int = 1
    let onTap: () -> Void

    var body: some View {
        Button(action: disabled ? {} : onTap) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .kerning(0.4)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(primary ? (disabled ? Color.ink.opacity(0.16) : Color.ink) : Color.paper2)
                .foregroundColor(primary ? (disabled ? .inkFaint : .paper) : (disabled ? .inkFaint : .ink))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(primary ? Color.clear : Color.hairline, lineWidth: 0.5)
                )
                .cornerRadius(10)
                .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(disabled)
    }
}

// MARK: - Assaf Notice

struct AssafNoticeView: View {
    let assafCandidates: [Player]
    let assafId: String?
    let onSelect: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Assaf!".uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .kerning(1.8)
                    .foregroundColor(.cardRed)
                Text("\(assafCandidates.first?.name ?? "") matched or beat the caller — caller takes +30.")
                    .font(.system(size: 11))
                    .foregroundColor(.inkSoft)
            }
            if assafCandidates.count > 1 {
                HStack(spacing: 6) {
                    ForEach(assafCandidates) { c in
                        Button(action: { onSelect(c.id) }) {
                            Text(c.name)
                                .font(.system(size: 11))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(c.id == assafId ? Color.cardRed : Color.clear)
                                .foregroundColor(c.id == assafId ? .paper : .cardRed)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.cardRed, lineWidth: 0.5))
                                .cornerRadius(4)
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.cardRed.opacity(0.08))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cardRed.opacity(0.3), lineWidth: 0.5))
        .cornerRadius(10)
    }
}
