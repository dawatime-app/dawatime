import SwiftUI

/// Clean premium design, original, matching the Android v4+ direction:
/// light grey background, white cards, hairline borders, soft shadows,
/// deep teal primary with coral/amber accents used sparingly.
enum Theme {
    static let background = Color(red: 0.96, green: 0.97, blue: 0.97)
    static let card = Color.white
    static let ink = Color(red: 0.09, green: 0.13, blue: 0.13)
    static let muted = Color(red: 0.42, green: 0.48, blue: 0.48)
    static let hairline = Color.black.opacity(0.06)
    static let teal = Color(red: 0.043, green: 0.365, blue: 0.322)   // #0B5D52
    static let tealSoft = Color(red: 0.88, green: 0.95, blue: 0.93)
    static let coral = Color(red: 0.94, green: 0.42, blue: 0.34)
    static let amber = Color(red: 0.96, green: 0.65, blue: 0.20)

    static let medColors: [Color] = [
        Color(red: 0.043, green: 0.365, blue: 0.322),
        Color(red: 0.94, green: 0.42, blue: 0.34),
        Color(red: 0.96, green: 0.65, blue: 0.20),
        Color(red: 0.25, green: 0.45, blue: 0.85),
        Color(red: 0.55, green: 0.35, blue: 0.80),
        Color(red: 0.85, green: 0.35, blue: 0.60),
        Color(red: 0.20, green: 0.65, blue: 0.45),
        Color(red: 0.45, green: 0.50, blue: 0.55)
    ]

    static func medColor(_ index: Int) -> Color {
        medColors[((index % medColors.count) + medColors.count) % medColors.count]
    }
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Theme.hairline, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func dawaCard() -> some View { modifier(CardModifier()) }
}

struct CapsuleMark: View {
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            Circle().fill(Theme.tealSoft)
            Capsule()
                .fill(LinearGradient(colors: [Theme.teal, Theme.coral],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: size * 0.55, height: size * 0.26)
                .rotationEffect(.degrees(-35))
        }
        .frame(width: size, height: size)
    }
}

struct MedAvatar: View {
    let med: Medication
    let image: UIImage?
    var size: CGFloat = 52
    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Theme.medColor(med.color).opacity(0.16)
                    Text(String(med.name.prefix(1)).uppercased())
                        .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.medColor(med.color))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

struct AdherenceRing: View {
    let fraction: Double
    var size: CGFloat = 92
    var body: some View {
        ZStack {
            Circle().stroke(Theme.tealSoft, lineWidth: 10)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, fraction)))
                .stroke(Theme.teal, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: fraction)
            Text("\(Int((fraction * 100).rounded())) %")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
        }
        .frame(width: size, height: size)
    }
}

struct EmptyState: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 10) {
            CapsuleMark(size: 64)
            Text(title).font(.headline).foregroundStyle(Theme.ink)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .dawaCard()
    }
}

struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.teal)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
