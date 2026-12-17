import Foundation
import SwiftUI
import BackgroundTasks

@MainActor
final class GradeStore: ObservableObject {
    static let shared = GradeStore()

    @Published var session: Session? {
        didSet { persistSession() }
    }
    @Published var grades: [Grade] = []
    @Published var isSyncing = false
    @Published var lastSync: Date?
    @Published var errorMessage: String?
    @Published var isDemoFallback = false
    @Published var notificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled") }
    }
    @Published var pollingInterval: TimeInterval {
        didSet {
            UserDefaults.standard.set(pollingInterval, forKey: "pollingInterval")
            restartTimer()
        }
    }

    private var knownGradeIDs: Set<String>
    private var timer: Timer?
    private let syncTaskID = "com.meshgrades.sync"

    private init() {
        let defaults = UserDefaults.standard
        notificationsEnabled = defaults.object(forKey: "notificationsEnabled") as? Bool ?? true
        pollingInterval = defaults.object(forKey: "pollingInterval") as? TimeInterval ?? 300
        knownGradeIDs = Set(defaults.stringArray(forKey: "knownGradeIDs") ?? [])

        if Keychain.load("mesh.demo") == "1" {
            session = Session(token: "", refreshToken: nil, studentId: nil,
                              profile: nil, isDemo: true)
            restartTimer()
        } else if let token = Keychain.load("mesh.token") {
            Task { await restoreSession(token: token) }
        }

        NotificationManager.shared.requestAuthorization()
    }

    // MARK: Authentication

    func signIn(_ newSession: Session) {
        session = newSession
        knownGradeIDs.removeAll()
        UserDefaults.standard.removeObject(forKey: "knownGradeIDs")
        isDemoFallback = false
        errorMessage = nil
        restartTimer()
        Task { await sync(notify: false) }
    }

    func startDemo() {
        signIn(Session(token: "", refreshToken: nil, studentId: nil,
                       profile: nil, isDemo: true))
    }

    func signOut() {
        session = nil
        grades = []
        knownGradeIDs.removeAll()
        lastSync = nil
        errorMessage = nil
        isDemoFallback = false
        Keychain.delete("mesh.token")
        Keychain.delete("mesh.refresh")
        Keychain.delete("mesh.demo")
        UserDefaults.standard.removeObject(forKey: "knownGradeIDs")
        timer?.invalidate()
        timer = nil
    }

    private func restoreSession(token: String) async {
        do {
            let restored = try await MeshAPI.shared.login(token: token)
            session = restored
            restartTimer()
            await sync(notify: false)
        } catch {
            Keychain.delete("mesh.token")
            session = nil
            errorMessage = error.localizedDescription
        }
    }

    private func persistSession() {
        guard let session else { return }
        if session.isDemo {
            Keychain.save("1", "mesh.demo")
        } else {
            Keychain.save(session.token, "mesh.token")
            if let refresh = session.refreshToken {
                Keychain.save(refresh, "mesh.refresh")
            }
        }
    }

    // MARK: Synchronization

    func sync(notify: Bool = true) async {
        guard let currentSession = session else { return }
        guard !isSyncing else { return }

        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        var fetched: [Grade]

        if session?.isDemo == true {
            fetched = DemoData.makeGrades()
            // Simulate a freshly posted mark so push notifications can be demoed.
            if notify && Int.random(in: 0..<3) == 0 {
                fetched.insert(DemoData.randomNewGrade(existing: fetched), at: 0)
            }
            isDemoFallback = false
        } else {
            do {
                let now = Date()
                let from = Calendar.current.date(byAdding: .day, value: -60, to: now) ?? now
                fetched = try await MeshAPI.shared.fetchMarks(session: currentSession, from: from, to: now)
                isDemoFallback = false
            } catch {
                errorMessage = error.localizedDescription
                fetched = grades.isEmpty ? DemoData.makeGrades() : grades
                isDemoFallback = true
            }
        }

        let isFirstSync = knownGradeIDs.isEmpty
        let newGrades = fetched.filter { !knownGradeIDs.contains($0.id) }

        if notify && !isFirstSync && notificationsEnabled {
            for grade in newGrades {
                NotificationManager.shared.notify(grade: grade)
            }
        }

        knownGradeIDs = Set(fetched.map(\.id))
        UserDefaults.standard.set(Array(knownGradeIDs), forKey: "knownGradeIDs")
        grades = fetched
        lastSync = Date()
    }

    // MARK: Polling

    private func restartTimer() {
        timer?.invalidate()
        timer = nil
        guard session != nil else { return }

        timer = Timer.scheduledTimer(withTimeInterval: pollingInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.sync()
            }
        }
    }

    func scheduleBackgroundSync() {
        guard session != nil else { return }
        let request = BGAppRefreshTaskRequest(identifier: syncTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: pollingInterval)
        try? BGTaskScheduler.shared.submit(request)
    }

    func handleBackgroundTask(_ task: BGAppRefreshTask) {
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
        Task { @MainActor in
            await self.sync()
            self.scheduleBackgroundSync()
            task.setTaskCompleted(success: true)
        }
    }
}
