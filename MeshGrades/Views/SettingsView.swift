import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var store: GradeStore
    @EnvironmentObject private var theme: ThemeManager

    @State private var showLogoutConfirm = false

    private let columns = [
        GridItem(.adaptive(minimum: 88), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [theme.current.top, theme.current.bottom],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        paletteCard
                        notificationCard
                        syncCard
                        accountCard
                        aboutCard
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Настройки")
        }
        .confirmationDialog("Выйти из аккаунта?", isPresented: $showLogoutConfirm) {
            Button("Выйти", role: .destructive) {
                store.signOut()
            }
            Button("Отмена", role: .cancel) {}
        }
    }

    // MARK: Palette

    private var paletteCard: some View {
        CardBackground {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(title: "Палитра", subtitle: "Меняйте дизайн в один тап")

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(AppTheme.all) { item in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                theme.select(item)
                            }
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(item.accent.gradient)
                                        .frame(width: 44, height: 44)
                                    if item.id == theme.current.id {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .overlay {
                                    Circle()
                                        .stroke(item.id == theme.current.id ? item.accent : Color.clear,
                                                lineWidth: 2)
                                        .padding(-4)
                                }
                                Text(item.name)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(item.id == theme.current.id ? theme.current.accent : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                item.id == theme.current.id
                                    ? theme.current.accent.opacity(0.08)
                                    : Color.clear,
                                in: RoundedRectangle(cornerRadius: 14)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Notifications

    private var notificationCard: some View {
        CardBackground {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Уведомления", subtitle: "Новые оценки в дневнике")
                Toggle("Пушить при новой оценке", isOn: $store.notificationsEnabled)
                    .tint(theme.current.accent)

                Button {
                    NotificationManager.shared.sendTestNotification()
                } label: {
                    Label("Отправить тестовое уведомление", systemImage: "bell.badge")
                        .font(.subheadline)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.current.accent)
            }
        }
    }

    // MARK: Sync

    private var syncCard: some View {
        CardBackground {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Синхронизация", subtitle: "Опрос дневника МЭШ")

                Picker("Интервал", selection: $store.pollingInterval) {
                    Text("1 минута").tag(TimeInterval(60))
                    Text("5 минут").tag(TimeInterval(300))
                    Text("15 минут").tag(TimeInterval(900))
                    Text("1 час").tag(TimeInterval(3600))
                }
                .pickerStyle(.segmented)

                if let last = store.lastSync {
                    Text("Последняя проверка: \(last.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Button {
                    Task { await store.sync() }
                } label: {
                    Label("Проверить оценки сейчас", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline)
                }
                .disabled(store.isSyncing)
                .buttonStyle(.bordered)
                .tint(theme.current.accent)

                Text("Фоновая проверка работает через iOS Background Fetch. Для настоящих удалённых push-уведомлений нужен сервер с APNs.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Account

    private var accountCard: some View {
        CardBackground {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Аккаунт", subtitle: nil)
                HStack {
                    Image(systemName: store.session?.isDemo == true ? "sparkles" : "person.crop.circle.fill")
                        .font(.title2)
                        .foregroundStyle(theme.current.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(accountName).font(.subheadline.weight(.semibold))
                        Text(store.session?.isDemo == true ? "Демо-режим" : "Подключён к МЭШ")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Button("Выйти", role: .destructive) {
                    showLogoutConfirm = true
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var aboutCard: some View {
        CardBackground {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(title: "О приложении", subtitle: "Версия 1.0")
                Text("Неофициальный клиент дневника МЭШ. Используйте на свой страх и риск: внутренний API school.mos.ru может измениться.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var accountName: String {
        if let profile = store.session?.profile, !profile.firstName.isEmpty {
            return [profile.firstName, profile.lastName]
                .filter { !$0.isEmpty }
                .joined(separator: " ")
        }
        return store.session?.isDemo == true ? "Демо-пользователь" : "Ученик"
    }
}
