import SwiftUI

// MARK: - Grade badge

struct GradeBadge: View {
    let value: Int

    var body: some View {
        Text("\(value)")
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 38, height: 38)
            .background(markColor.gradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .shadow(color: markColor.opacity(0.3), radius: 6, y: 3)
    }

    private var markColor: Color {
        switch value {
        case 5: return Color(hex: "22C55E")
        case 4: return Color(hex: "3B82F6")
        case 3: return Color(hex: "F59E0B")
        case 2: return Color(hex: "EF4444")
        default: return Color(hex: "94A3B8")
        }
    }
}

// MARK: - Average ring

struct AverageRing: View {
    let value: Double
    let accent: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(accent.opacity(0.15), lineWidth: 12)
            Circle()
                .trim(from: 0, to: min(CGFloat(max(value, 0)) / 5, 1))
                .stroke(accent.gradient, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.7, dampingFraction: 0.8), value: value)

            VStack(spacing: 1) {
                Text(String(format: "%.1f", value))
                    .font(.system(size: size * 0.27, weight: .bold, design: .rounded))
                Text("из 5")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Glass card

struct CardBackground<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(.white.opacity(0.45), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.06), radius: 14, y: 8)
    }
}

// MARK: - Section title

struct SectionTitle: View {
    let title: String
    let subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Grade row

struct GradeRow: View {
    @EnvironmentObject private var theme: ThemeManager
    let grade: Grade

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(theme.current.accent.opacity(0.12))
                Image(systemName: "book.fill")
                    .foregroundStyle(theme.current.accent)
                    .font(.system(size: 15))
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(grade.subject)
                        .font(.subheadline.weight(.semibold))
                    if grade.isNew {
                        Text("NEW")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(theme.current.accent.opacity(0.18), in: Capsule())
                            .foregroundStyle(theme.current.accent)
                    }
                }
                Text(grade.formattedDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !grade.comment.isEmpty {
                    Text(grade.comment)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
            GradeBadge(value: grade.value)
        }
        .padding(14)
        .background(theme.current.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(theme.current.accent.opacity(0.10), lineWidth: 1)
        }
    }
}

extension Grade {
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }
}
