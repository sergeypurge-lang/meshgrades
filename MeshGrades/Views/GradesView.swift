import SwiftUI

struct GradesView: View {
    @EnvironmentObject private var store: GradeStore
    @EnvironmentObject private var theme: ThemeManager

    @State private var selectedSubject = "Все"
    @State private var search = ""

    private var subjects: [String] {
        ["Все"] + Array(Set(store.grades.map(\.subject))).sorted()
    }

    private var filtered: [Grade] {
        store.grades.filter { grade in
            let matchesSubject = selectedSubject == "Все" || grade.subject == selectedSubject
            let matchesSearch = search.isEmpty ||
                grade.subject.localizedCaseInsensitiveContains(search) ||
                grade.comment.localizedCaseInsensitiveContains(search)
            return matchesSubject && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [theme.current.top, theme.current.bottom],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                VStack(spacing: 14) {
                    searchField
                    subjectMenu

                    ScrollView(showsIndicators: false) {
                        if filtered.isEmpty {
                            Text("Оценки не найдены")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(40)
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(filtered) { GradeRow(grade: $0) }
                            }
                            .padding(.bottom, 16)
                        }
                    }
                    .refreshable { await store.sync() }
                }
                .padding(20)
            }
            .navigationTitle("Оценки")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(filtered.count)")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(theme.current.accent.opacity(0.15), in: Capsule())
                        .foregroundStyle(theme.current.accent)
                }
            }
        }
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Поиск по предмету или комментарию", text: $search)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var subjectMenu: some View {
        Menu {
            Picker("Предмет", selection: $selectedSubject) {
                ForEach(subjects, id: \.self) { Text($0).tag($0) }
            }
        } label: {
            HStack {
                Image(systemName: "line.3.horizontal.decrease.circle")
                Text(selectedSubject)
                Spacer()
                Image(systemName: "chevron.down")
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}
