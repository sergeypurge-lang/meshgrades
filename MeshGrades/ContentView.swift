import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: GradeStore

    var body: some View {
        Group {
            if store.session != nil {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: store.session != nil)
    }
}

struct MainTabView: View {
    @EnvironmentObject private var theme: ThemeManager

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Главная", systemImage: "house.fill") }
            GradesView()
                .tabItem { Label("Оценки", systemImage: "star.fill") }
            SettingsView()
                .tabItem { Label("Настройки", systemImage: "gearshape.fill") }
        }
        .tint(theme.current.accent)
    }
}
