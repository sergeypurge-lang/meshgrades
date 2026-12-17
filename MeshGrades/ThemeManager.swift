import Foundation
import SwiftUI

@MainActor
final class ThemeManager: ObservableObject {
    @Published var current: AppTheme {
        didSet {
            UserDefaults.standard.set(current.id, forKey: "selectedThemeID")
        }
    }

    init() {
        let savedID = UserDefaults.standard.string(forKey: "selectedThemeID") ?? AppTheme.indigo.id
        current = AppTheme.all.first { $0.id == savedID } ?? AppTheme.indigo
    }

    func select(_ theme: AppTheme) {
        current = theme
    }

    func reset() {
        select(.indigo)
    }
}
