import SwiftUI

enum LoginMode: String, CaseIterable, Identifiable {
    case password = "Логин и пароль"
    case token = "Токен"
    case demo = "Демо"

    var id: String { rawValue }
}

struct LoginView: View {
    @EnvironmentObject private var store: GradeStore
    @EnvironmentObject private var theme: ThemeManager

    @State private var mode: LoginMode = .password
    @State private var isRegistering = false
    @State private var login = ""
    @State private var password = ""
    @State private var token = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showInfo = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [theme.current.top, theme.current.bottom],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            Circle()
                .fill(theme.current.accent.opacity(0.12))
                .frame(width: 340, height: 340)
                .offset(x: 150, y: -330)
            Circle()
                .fill(theme.current.accent.opacity(0.08))
                .frame(width: 280, height: 280)
                .offset(x: -160, y: 340)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    header
                    modePicker
                    inputCard

                    if let errorMessage {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text(errorMessage)
                        }
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                    }

                    submitButton
                    footer
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 36)
            }
        }
        .sheet(isPresented: $showInfo) { infoSheet }
    }

    // MARK: Subviews

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(theme.current.accent.gradient)
                    .frame(width: 84, height: 84)
                    .shadow(color: theme.current.accent.opacity(0.35), radius: 18, y: 8)
                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(.white)
            }
            Text("Оценки МЭШ")
                .font(.system(size: 32, weight: .bold, design: .rounded))
            Text("Все оценки и средние баллы — в одном приложении")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var modePicker: some View {
        Picker("Способ входа", selection: $mode) {
            ForEach(LoginMode.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        .padding(.top, 6)
    }

    @ViewBuilder
    private var inputCard: some View {
        CardBackground {
            VStack(spacing: 14) {
                switch mode {
                case .password:
                    Label(isRegistering ? "Привязка аккаунта" : "Вход в дневник",
                          systemImage: "person.text.rectangle")
                        .font(.headline)
                    field("Логин или email", text: $login, icon: "envelope")
                    secureField("Пароль от mos.ru", text: $password, icon: "lock")
                    Text("Аккаунт МЭШ выдаётся школой. Привяжите его, чтобы синхронизировать оценки.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .token:
                    Label("Вход по токену", systemImage: "key.fill")
                        .font(.headline)
                    secureField("aupd_token", text: $token, icon: "key")
                    Button("Как получить токен?") { showInfo = true }
                        .font(.caption)
                case .demo:
                    Label("Демо-режим", systemImage: "sparkles")
                        .font(.headline)
                    Text("Пример оценок и имитация появления новых оценок с уведомлениями.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func field(_ title: String, text: Binding<String>, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            TextField(title, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func secureField(_ title: String, text: Binding<String>, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            SecureField(title, text: text)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var submitButton: some View {
        Button {
            Task { await performLogin() }
        } label: {
            ZStack {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(buttonTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 16)
            .background(buttonGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .foregroundStyle(.white)
            .shadow(color: theme.current.accent.opacity(canSubmit ? 0.3 : 0), radius: 12, y: 6)
        }
        .disabled(isLoading || !canSubmit)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            if mode == .password {
                Button(isRegistering ? "Уже есть аккаунт? Войти" : "Нет аккаунта? Привязать") {
                    isRegistering.toggle()
                }
                .font(.footnote)
            }
            Button { showInfo = true } label: {
                Label("Как это работает", systemImage: "info.circle")
                    .font(.footnote)
            }
        }
    }

    private var infoSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    infoBlock(icon: "1.circle.fill", title: "Регистрация и вход",
                              text: "Введите логин и пароль от портала mos.ru — тот же аккаунт, что используется в дневнике МЭШ на school.mos.ru. Приложение проверяет его на реальном сайте.")
                    infoBlock(icon: "2.circle.fill", title: "Двухфакторная защита",
                              text: "Если МЭШ запросит код из SMS или email, войдите по токену: откройте school.mos.ru в браузере, авторизуйтесь и скопируйте значение cookie aupd_token.")
                    infoBlock(icon: "3.circle.fill", title: "Синхронизация и пуши",
                              text: "Приложение периодически опрашивает API дневника. При появлении новой оценки отправляется push-уведомление.")
                    infoBlock(icon: "4.circle.fill", title: "Важно",
                              text: "Неофициальный клиент. Внутренний API МЭШ может измениться без предупреждения — если вход не работает, используйте демо-режим.")
                }
                .padding(20)
            }
            .navigationTitle("Справка")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { showInfo = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func infoBlock(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(theme.current.accent)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Logic

    private var buttonTitle: String {
        switch mode {
        case .password: return isRegistering ? "Привязать и войти" : "Войти"
        case .token: return "Войти по токену"
        case .demo: return "Открыть демо"
        }
    }

    private var canSubmit: Bool {
        switch mode {
        case .password: return !login.isEmpty && !password.isEmpty
        case .token: return !token.isEmpty
        case .demo: return true
        }
    }

    private var buttonGradient: LinearGradient {
        if canSubmit {
            return LinearGradient(colors: [theme.current.accent,
                                           theme.current.accent.opacity(0.72)],
                                  startPoint: .topLeading,
                                  endPoint: .bottomTrailing)
        }
        return LinearGradient(colors: [.gray.opacity(0.5)],
                              startPoint: .leading,
                              endPoint: .trailing)
    }

    @MainActor
    private func performLogin() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        switch mode {
        case .demo:
            store.startDemo()
        case .token:
            do {
                store.signIn(try await MeshAPI.shared.login(token: token))
            } catch {
                errorMessage = error.localizedDescription
            }
        case .password:
            do {
                store.signIn(try await MeshAPI.shared.login(login: login, password: password))
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
