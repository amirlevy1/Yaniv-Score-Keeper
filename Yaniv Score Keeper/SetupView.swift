import SwiftUI

struct SetupView: View {
    let knownPlayers: [KnownPlayer]
    let lastPlayerIds: [String]
    let onBack: () -> Void
    let onRosterChange: ([KnownPlayer]) -> Void
    let onStart: ([Player], Int, [KnownPlayer]) -> Void

    @State private var selectedIds: Set<String>
    @State private var threshold: Int
    @State private var localRoster: [KnownPlayer]
    @State private var newName: String = ""
    @State private var showManagePlayers = false
    @FocusState private var newNameFocused: Bool

    init(
        knownPlayers: [KnownPlayer],
        lastPlayerIds: [String],
        onBack: @escaping () -> Void,
        onRosterChange: @escaping ([KnownPlayer]) -> Void,
        onStart: @escaping ([Player], Int, [KnownPlayer]) -> Void
    ) {
        self.knownPlayers = knownPlayers
        self.lastPlayerIds = lastPlayerIds
        self.onBack = onBack
        self.onRosterChange = onRosterChange
        self.onStart = onStart
        _localRoster = State(initialValue: knownPlayers)
        _threshold = State(initialValue: 100)
        _selectedIds = State(initialValue: Set(lastPlayerIds))
    }

    var canStart: Bool { selectedIds.count >= 2 }

    var thresholdHint: String {
        if threshold == 200 {
            return "Lowest score wins. Exceed 200 and you're eliminated — last player standing wins.\nBonus drops: hit exactly 100 → drop to 0. Hit exactly 200 → drop to 100."
        } else {
            return "Lowest score wins. Exceed 100 and you're eliminated — last player standing wins.\nBonus drops: hit exactly 50 → drop to 0. Hit exactly 100 → drop to 50."
        }
    }

    var body: some View {
        ZStack {
            PaperBackground().ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Button(action: onBack) {
                        Text("←")
                            .font(.system(size: 22, design: .serif).italic())
                            .foregroundColor(.inkSoft)
                    }
                    Spacer()
                    Text("The Set Up".uppercased())
                        .font(.system(size: 10))
                        .kerning(3.0)
                        .foregroundColor(.inkFaint)
                    Spacer()
                    Button(action: { showManagePlayers = true }) {
                        Text("Players")
                            .font(.system(size: 12))
                            .foregroundColor(.inkSoft)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Text("New Game")
                    .font(.system(size: 48, design: .serif).italic())
                    .foregroundColor(.ink)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

                Text("Choose who's playing and set the limit.")
                    .font(.system(size: 13))
                    .foregroundColor(.inkSoft)
                    .padding(.horizontal, 24)
                    .padding(.top, 4)

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // Players
                        VStack(alignment: .leading, spacing: 0) {
                            SectionLabel(text: "Players · \(selectedIds.count) selected")

                            VStack(spacing: 8) {
                                ForEach(localRoster) { player in
                                    PlayerCheckRow(
                                        player: player,
                                        isSelected: selectedIds.contains(player.id),
                                        onToggle: { toggle(player.id) }
                                    )
                                }

                                // Inline add row
                                HStack(spacing: 12) {
                                    Text("+")
                                        .font(.system(size: 22, design: .serif).italic())
                                        .foregroundColor(.inkSoft)
                                        .frame(width: 28)

                                    TextField("New player…", text: $newName)
                                        .font(.system(size: 16))
                                        .foregroundColor(.ink)
                                        .focused($newNameFocused)
                                        .onSubmit(addPlayer)

                                    if !newName.trimmingCharacters(in: .whitespaces).isEmpty {
                                        Button(action: addPlayer) {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(.ink)
                                                .frame(width: 28, height: 28)
                                        }
                                    }
                                }
                                .frame(height: 52)
                                .padding(.horizontal, 16)
                                .background(Color.paper2)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(style: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                                        .foregroundColor(.hairlineStrong)
                                )
                                .cornerRadius(12)
                            }
                        }
                        .padding(.top, 28)

                        // Threshold
                        VStack(alignment: .leading, spacing: 0) {
                            SectionLabel(text: "Game ends at")

                            HStack(spacing: 8) {
                                ForEach([100, 200], id: \.self) { value in
                                    Button(action: { withAnimation(.easeInOut(duration: 0.18)) { threshold = value } }) {
                                        HStack(alignment: .lastTextBaseline, spacing: 6) {
                                            Text("\(value)")
                                                .font(.system(size: 28, design: .serif).italic())
                                            Text(value == 100 ? "short" : "classic")
                                                .font(.system(size: 11))
                                                .kerning(1.0)
                                                .foregroundColor(.inkFaint)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .background(threshold == value ? Color.paper2 : Color.clear)
                                        .foregroundColor(.ink)
                                        .cornerRadius(10)
                                        .shadow(color: threshold == value ? Color.black.opacity(0.08) : .clear, radius: 3, x: 0, y: 1)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(threshold == value ? Color.hairline : .clear, lineWidth: 0.5)
                                        )
                                    }
                                    .buttonStyle(ScaleButtonStyle())
                                }
                            }
                            .padding(4)
                            .background(Color.ink.opacity(0.05))
                            .cornerRadius(14)

                            Text(thresholdHint)
                                .font(.system(size: 11))
                                .foregroundColor(.inkFaint)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }
                        .padding(.top, 24)
                        .padding(.bottom, 16)
                    }
                    .padding(.horizontal, 24)
                }

                PrimaryButton(title: "Deal & Start", trailing: "→", enabled: canStart) {
                    startGame()
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showManagePlayers, onDismiss: {
            // Remove selections for deleted players, then propagate roster changes
            selectedIds = selectedIds.filter { id in localRoster.contains(where: { $0.id == id }) }
            onRosterChange(localRoster)
        }) {
            ManagePlayersView(knownPlayers: $localRoster, onClose: { showManagePlayers = false })
        }
    }

    private func toggle(_ id: String) {
        if selectedIds.contains(id) { selectedIds.remove(id) } else { selectedIds.insert(id) }
    }

    private func addPlayer() {
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let p = KnownPlayer(name: trimmed)
        localRoster.append(p)
        selectedIds.insert(p.id)
        newName = ""
        newNameFocused = false
    }

    private func startGame() {
        let players = localRoster
            .filter { selectedIds.contains($0.id) }
            .map { Player(id: $0.id, name: $0.name) }
        onStart(players, threshold, localRoster)
    }
}

struct PlayerCheckRow: View {
    let player: KnownPlayer
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? Color.ink : Color.clear)
                        .frame(width: 22, height: 22)
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(isSelected ? Color.ink : Color.hairlineStrong, lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.paper)
                    }
                }
                .frame(width: 28)

                Text(player.name)
                    .font(.system(size: 16))
                    .foregroundColor(.ink)

                Spacer()

                if player.wins > 0 {
                    Text("\(player.wins)W")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gold)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.gold.opacity(0.1))
                        .cornerRadius(5)
                }
            }
            .frame(height: 52)
            .padding(.horizontal, 16)
            .background(Color.paper2)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.inkSoft : Color.hairline, lineWidth: isSelected ? 1 : 0.5)
            )
            .cornerRadius(12)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

#Preview {
    SetupView(
        knownPlayers: [
            KnownPlayer(name: "Alice", wins: 5),
            KnownPlayer(name: "Bob", wins: 2),
        ],
        lastPlayerIds: [],
        onBack: {},
        onRosterChange: { _ in },
        onStart: { _, _, _ in }
    )
}
