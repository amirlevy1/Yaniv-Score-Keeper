import SwiftUI

struct HomeView: View {
    let hasActiveGame: Bool
    let onNewGame: () -> Void
    let onResume: () -> Void
    let onManagePlayers: () -> Void

    var body: some View {
        ZStack {
            // Hero image fills the entire screen
            Image("HomeHero")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            // Top-right "Players" button always visible
            VStack {
                HStack {
                    Spacer()
                    Button(action: onManagePlayers) {
                        Text("Players")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.black.opacity(0.28))
                            .cornerRadius(20)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .padding(.trailing, 24)
                    .padding(.top, 56)
                }
                Spacer()
            }

            // CTAs centered on screen
            VStack(spacing: 16) {
                if hasActiveGame {
                    Button(action: onResume) {
                        Text("Resume Game")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.white)
                            .cornerRadius(14)
                    }
                    .buttonStyle(ScaleButtonStyle())
                }

                Button(action: onNewGame) {
                    Text("New Game")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.white)
                        .cornerRadius(14)
                }
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    HomeView(hasActiveGame: true, onNewGame: {}, onResume: {}, onManagePlayers: {})
}
