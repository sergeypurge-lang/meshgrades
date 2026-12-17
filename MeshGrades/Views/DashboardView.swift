import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: GradeStore
    @EnvironmentObject private var theme: ThemeManager

    private var overall: Double {
        guard !store.grades.isEmpty else { return 0 }
        return Double(store.grades.reduce(0) { $0 + $1.value }) / Double(store.grades.count)
    }

    private var subjectAverages: [SubjectAverage] {
        Dictionary(grouping: store.grades, by: \.subject)
            .map { name, list in
                let average = Double(list.reduce(0) { $0 + $1.value }) / Double(list.count)
                return SubjectAverage(id: name,
                                      subject: name,
                                      average: average,
                                      count: list.count,
                                      lastValue: list.first?.value ?? 0)
            }
            .sorted { $0.average > $1.average }
    }

    private var recentGrades: [Grade] {
        Array(store.grades.prefix(6))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                background
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        greeting
                        averageCard
                        subjectsSection
                        recentSection
                        if store.isDemoFallback { fallbackBanner }
                    }
                    .padding(20)
                }
                .refreshable { await store.sync() }
            }
            .navigationTitle("Главная")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await store.sync() }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    .disabled(store.isSyncing)
                }
            }
        }
        .onAppear {
            if store.grades.isEmpty {
                Task { await store.sync(notify: false) }
            }
        }
    }

    // MARK: Subviews

    private var background: some View {
        LinearGradient(colors: [theme.current.top, theme.current.bottom],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingText)
                .font(.title2.weight(.bold))
            Text(subtitleText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var averageCard: some View {
        CardBackground {
            HStack(spacing: 18) {
                AverageRing(value: overall, accent: theme.current.accent, size: 118)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Средний балл")
                        .font(.headline)
                    Text("\(store.grades.count) оценок за период")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let last = store.lastSync {
                        Text("Обновлено \(last.formatted(date: .omitted, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if store.isSyncing {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var subjectsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "По предметам", subtitle: "Средние баллы")
            if subjectAverages.isEmpty {
                emptyPlaceholder
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(subjectAverages) { subjectCard($0) }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func subjectCard(_ item: SubjectAverage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "book.fill")
                    .foregroundStyle(theme.current.accent)
                Spacer()
                Text("\(item.count) оценок")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(item.subject)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(String(format: "%.1f", item.average))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("/ 5")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(theme.current.accent.opacity(0.15))
                    Capsule()
                        .fill(theme.current.accent.gradient)
                        .frame(width: geometry.size.width * CGFloat(min(max(item.average, 0) / 5, 1)))
                }
            }
            .frame(height: 6)
        }
        .frame(width: 170, alignment: .leading)
        .padding(16)
        .background(theme.current.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(theme.current.accent.opacity(0.12), lineWidth: 1)
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Последние оценки", subtitle: nil)
            if recentGrades.isEmpty {
                emptyPlaceholder
            } else {
                VStack(spacing: 10) {
                    ForEach(recentGrades) { GradeRow(grade: $0) }
                }
            }
        }
    }

    private var fallbackBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(store.errorMessage ?? "Не удалось синхронизироваться. Показаны демо-данные.")
                .font(.caption)
        }
        .foregroundStyle(.orange)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
    }

    private var emptyPlaceholder: some View {
        Text("Пока нет данных. Потяните вниз, чтобы обновить.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(30)
            .background(theme.current.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
    }

    // MARK: Text

    private var greetingText: String {
        if let profile = store.session?.profile, !profile.firstName.isEmpty {
            return "Привет, \(profile.firstName)!"
        }
        return store.session?.isDemo == true ? "Демо-режим" : "Привет!"
    }

    private var subtitleText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: Date())
    }
}
