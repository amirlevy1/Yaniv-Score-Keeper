import SwiftUI

struct ManagePlayersView: View {
    @Binding var knownPlayers: [KnownPlayer]
    let onClose: () -> Void

    @State private var newName: String = ""
    @FocusState private var addFocused: Bool

    var sorted: [KnownPlayer] {
        knownPlayers.sorted {
            if $0.wins != $1.wins { return $0.wins > $1.wins }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    var body: some View {
        ZStack {
            PaperBackground().ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Button(action: onClose) {
                        Text("←")
                            .font(.system(size: 22, design: .serif).italic())
                            .foregroundColor(.inkSoft)
                    }
                    Spacer()
                    Text("Players".uppercased())
                        .font(.system(size: 10))
                        .kerning(3.0)
                        .foregroundColor(.inkFaint)
                    Spacer()
                    Color.clear.frame(width: 22, height: 22)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Text("Manage Players")
                    .font(.system(size: 40, design: .serif).italic())
                    .foregroundColor(.ink)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionLabel(text: "Roster · \(knownPlayers.count)")

                        VStack(spacing: 8) {
                            if knownPlayers.isEmpty {
                                Text("No players yet. Add someone below.")
                                    .font(.system(size: 14))
                                    .foregroundColor(.inkFaint)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 16)
                            } else {
                                ForEach(sorted) { player in
                                    RosterRow(
                                        player: player,
                                        onDelete: {
                                            withAnimation {
                                                knownPlayers.removeAll { $0.id == player.id }
                                            }
                                        }
                                    )
                                }
                            }

                            // Add player row
                            HStack(spacing: 12) {
                                TextField("Add player…", text: $newName)
                                    .font(.system(size: 16))
                                    .foregroundColor(.ink)
                                    .focused($addFocused)
                                    .onSubmit(addPlayer)

                                if !newName.trimmingCharacters(in: .whitespaces).isEmpty {
                                    Button(action: addPlayer) {
                                        Text("+")
                                            .font(.system(size: 22, design: .serif).italic())
                                            .foregroundColor(.ink)
                                            .frame(width: 32, height: 32)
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
                    .padding(.horizontal, 24)
                    .padding(.top, 28)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    private func addPlayer() {
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        withAnimation { knownPlayers.append(KnownPlayer(name: trimmed)) }
        newName = ""
    }
}

private struct RosterRow: View {
    let player: KnownPlayer
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(player.name)
                .font(.system(size: 16))
                .foregroundColor(.ink)

            Spacer()

            if player.wins > 0 {
                HStack(spacing: 4) {
                    Text("🏆")
                        .font(.system(size: 11))
                    Text("\(player.wins) \(player.wins == 1 ? "win" : "wins")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.gold)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.gold.opacity(0.1))
                .cornerRadius(6)
            } else {
                Text("0 wins")
                    .font(.system(size: 12))
                    .foregroundColor(.inkFaint)
            }

            Button(action: onDelete) {
                Text("×")
                    .font(.system(size: 18))
                    .foregroundColor(.inkFaint)
                    .frame(width: 28, height: 28)
            }
        }
        .frame(height: 52)
        .padding(.horizontal, 16)
        .background(Color.paper2)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.hairline, lineWidth: 0.5)
        )
        .cornerRadius(12)
    }
}

#Preview {
    @Previewable @State var players: [KnownPlayer] = [
        KnownPlayer(name: "Alice", wins: 5),
        KnownPlayer(name: "Bob", wins: 2),
        KnownPlayer(name: "Carol", wins: 0),
    ]
    ManagePlayersView(knownPlayers: $players, onClose: {})
}
