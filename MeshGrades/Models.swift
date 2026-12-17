import Foundation
import SwiftUI

// MARK: - Domain models

struct Grade: Identifiable, Codable, Hashable {
    let id: String
    let subject: String
    let value: Int
    let date: Date
    let weight: Double
    let comment: String
    var isNew: Bool

    init(id: String,
         subject: String,
         value: Int,
         date: Date,
         weight: Double = 1,
         comment: String = "",
         isNew: Bool = false) {
        self.id = id
        self.subject = subject
        self.value = value
        self.date = date
        self.weight = weight
        self.comment = comment
        self.isNew = isNew
    }
}

struct SubjectAverage: Identifiable, Hashable {
    let id: String
    let subject: String
    let average: Double
    let count: Int
    let lastValue: Int
}

struct UserProfile: Codable {
    let id: Int
    let firstName: String
    let lastName: String
    let className: String
}

struct Session: Codable {
    let token: String
    let refreshToken: String?
    let studentId: Int?
    let profile: UserProfile?
    let isDemo: Bool
}

// MARK: - Color from hex

extension Color {
    init(hex: String) {
        let raw = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var number: UInt64 = 0
        Scanner(string: raw).scanHexInt64(&number)
        let a, r, g, b: UInt64
        switch raw.count {
        case 3:
            (a, r, g, b) = (255, (number >> 8) * 17, (number >> 4 & 0xF) * 17, (number & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, number >> 16, number >> 8 & 0xFF, number & 0xFF)
        case 8:
            (a, r, g, b) = (number >> 24, number >> 16 & 0xFF, number >> 8 & 0xFF, number & 0xFF)
        default:
            (a, r, g, b) = (255, 99, 102, 241)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

// MARK: - Themes (palette)

struct AppTheme: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let emoji: String
    let accentHex: String
    let topHex: String
    let bottomHex: String
    let cardHex: String
    let isDark: Bool

    var accent: Color { Color(hex: accentHex) }
    var top: Color { Color(hex: topHex) }
    var bottom: Color { Color(hex: bottomHex) }
    var card: Color { Color(hex: cardHex) }
}

extension AppTheme {
    static let all: [AppTheme] = [
        AppTheme(id: "indigo", name: "Индиго", emoji: "💜", accentHex: "6366F1",
                 topHex: "EEF2FF", bottomHex: "FDF2F8", cardHex: "FFFFFF", isDark: false),
        AppTheme(id: "sunset", name: "Закат", emoji: "🧡", accentHex: "F97316",
                 topHex: "FFF7ED", bottomHex: "FEF2F2", cardHex: "FFFFFF", isDark: false),
        AppTheme(id: "forest", name: "Лес", emoji: "💚", accentHex: "10B981",
                 topHex: "ECFDF5", bottomHex: "F0FDF4", cardHex: "FFFFFF", isDark: false),
        AppTheme(id: "ocean", name: "Океан", emoji: "💙", accentHex: "0EA5E9",
                 topHex: "F0F9FF", bottomHex: "ECFEFF", cardHex: "FFFFFF", isDark: false),
        AppTheme(id: "lavender", name: "Лаванда", emoji: "✨", accentHex: "8B5CF6",
                 topHex: "F5F3FF", bottomHex: "FDF4FF", cardHex: "FFFFFF", isDark: false),
        AppTheme(id: "midnight", name: "Полночь", emoji: "🌙", accentHex: "A78BFA",
                 topHex: "0F172A", bottomHex: "1E1B4B", cardHex: "1E293B", isDark: true)
    ]

    static let indigo = all[0]
}

// MARK: - Demo data

enum DemoData {
    static let subjects = [
        "Математика", "Русский язык", "Физика", "Химия",
        "История", "Английский язык", "Информатика", "Биология"
    ]

    static func makeGrades() -> [Grade] {
        var result: [Grade] = []
        let calendar = Calendar.current
        for (index, subject) in subjects.enumerated() {
            let count = 3 + index % 4
            for i in 0..<count {
                let daysAgo = i * 4 + index
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
                let value = [5, 4, 5, 3, 5, 4][(i + index) % 6]
                result.append(Grade(id: "demo-\(subject)-\(i)",
                                    subject: subject,
                                    value: value,
                                    date: date,
                                    weight: 1,
                                    comment: i % 3 == 0 ? "Контрольная работа" : ""))
            }
        }
        return result.sorted { $0.date > $1.date }
    }

    static func randomNewGrade(existing: [Grade]) -> Grade {
        let subject = subjects.randomElement() ?? "Математика"
        let value = [5, 4, 5, 3].randomElement() ?? 5
        return Grade(id: "demo-new-\(subject)-\(Int(Date().timeIntervalSince1970))",
                     subject: subject,
                     value: value,
                     date: Date(),
                     weight: 1,
                     comment: "Только что выставлена",
                     isNew: true)
    }
}
