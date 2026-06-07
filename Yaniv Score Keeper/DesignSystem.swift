import SwiftUI

// MARK: - Color Palette

extension Color {
    static let paper        = Color(red: 246/255, green: 240/255, blue: 225/255)
    static let paper2       = Color(red: 250/255, green: 245/255, blue: 231/255)
    static let ink          = Color(red: 26/255,  green: 23/255,  blue: 20/255)
    static let inkSoft      = Color(red: 92/255,  green: 85/255,  blue: 74/255)
    static let inkFaint     = Color(red: 155/255, green: 146/255, blue: 133/255)
    static let cardRed      = Color(red: 184/255, green: 49/255,  blue: 42/255)
    static let cardGreen    = Color(red: 45/255,  green: 74/255,  blue: 58/255)
    static let gold         = Color(red: 176/255, green: 136/255, blue: 71/255)
    static let hairline     = Color(red: 26/255,  green: 23/255,  blue: 20/255).opacity(0.12)
    static let hairlineStrong = Color(red: 26/255, green: 23/255, blue: 20/255).opacity(0.32)
}

// MARK: - Paper Background

struct PaperBackground: View {
    var body: some View {
        ZStack {
            Color.paper
            RadialGradient(
                colors: [Color.gold.opacity(0.04), .clear],
                center: UnitPoint(x: 0.2, y: 0.3),
                startRadius: 0, endRadius: 300
            )
            RadialGradient(
                colors: [Color.cardGreen.opacity(0.03), .clear],
                center: UnitPoint(x: 0.8, y: 0.7),
                startRadius: 0, endRadius: 300
            )
        }
    }
}

// MARK: - Scale Button Style

struct ScaleButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .animation(.easeInOut(duration: 0.08), value: configuration.isPressed)
    }
}

// MARK: - Common Components

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .medium))
            .kerning(2.2)
            .foregroundColor(.inkFaint)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 10)
    }
}

struct Hairline: View {
    var color: Color = .hairline
    var body: some View {
        Rectangle()
            .fill(color)
            .frame(maxWidth: .infinity)
            .frame(height: 0.5)
    }
}

struct GrabberHandle: View {
    var body: some View {
        HStack {
            Spacer()
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.hairlineStrong)
                .frame(width: 36, height: 4)
            Spacer()
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

struct PrimaryButton: View {
    let title: String
    let trailing: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .kerning(0.4)
                Spacer()
                Text(trailing)
                    .font(.system(size: 22, design: .serif).italic())
            }
            .padding(.horizontal, 22)
            .frame(height: 56)
            .background(enabled ? Color.ink : Color.ink.opacity(0.12))
            .foregroundColor(enabled ? .paper : .inkFaint)
            .cornerRadius(14)
        }
        .disabled(!enabled)
        .buttonStyle(ScaleButtonStyle())
    }
}
