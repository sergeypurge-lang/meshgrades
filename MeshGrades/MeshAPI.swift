import Foundation
import Security

// MARK: - Errors

enum APIError: LocalizedError {
    case invalidCredentials
    case twoFactorRequired
    case tokenExpired
    case network(String)
    case parsing(String)
    case missingStudentID

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Неверный логин или пароль"
        case .twoFactorRequired:
            return "МЭШ запросил подтверждение (SMS / email). Используйте вход по токену — инструкция в окне входа."
        case .tokenExpired:
            return "Токен истёк. Выполните вход заново."
        case .network(let message):
            return "Ошибка сети: \(message)"
        case .parsing(let message):
            return "Не удалось прочитать ответ МЭШ: \(message)"
        case .missingStudentID:
            return "Не удалось определить ID ученика"
        }
    }
}

// MARK: - Keychain

enum Keychain {
    static func save(_ value: String, _ key: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func load(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(_ key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - MЭШ API client
//
// Endpoints are taken from the unofficial open-source client MOSDiary
// (https://github.com/vra000/MOSDiary) and dnevnik-mos-ru-api.
// The internal API of МЭШ may change without notice.

final class MeshAPI {
    static let shared = MeshAPI()
    private init() {}

    private let apiRoot = "https://school.mos.ru/api/"

    // MARK: Token auth (most reliable)

    func login(token: String) async throws -> Session {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw APIError.invalidCredentials }
        clearMosCookies()

        let profile = try? await fetchProfile(token: trimmed)
        let studentID = try await fetchStudentId(token: trimmed)
        return Session(token: trimmed,
                       refreshToken: nil,
                       studentId: studentID,
                       profile: profile,
                       isDemo: false)
    }

    // MARK: Login + password auth (best effort)
    //
    // login.mos.ru is a browser-based SPS flow. A native request works when
    // there is no second factor. If МЭШ asks for SMS / email confirmation we
    // surface a clear error and suggest the token method.

    func login(login: String, password: String) async throws -> Session {
        clearMosCookies()

        guard let url = URL(string: "https://login.mos.ru/sps/login/methods/password") else {
            throw APIError.network("неверный адрес")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        request.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("https://login.mos.ru", forHTTPHeaderField: "Origin")
        request.setValue("https://login.mos.ru/sps/login/methods/password", forHTTPHeaderField: "Referer")
        request.timeoutInterval = 25

        let allowed = CharacterSet.alphanumerics
        let encodedLogin = login.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        let encodedPassword = password.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        request.httpBody = "login=\(encodedLogin)&password=\(encodedPassword)".data(using: .utf8)

        let (_, response) = try await URLSession.shared.data(for: request)
        let finalURL = response.url?.absoluteString ?? ""

        if let token = aupdTokenFromCookies() {
            let profile = try? await fetchProfile(token: token)
            let studentID = try? await fetchStudentId(token: token)
            return Session(token: token,
                           refreshToken: refreshTokenFromCookies(),
                           studentId: studentID,
                           profile: profile,
                           isDemo: false)
        }

        if finalURL.contains("methods2") || finalURL.contains("askToTrust") ||
           finalURL.contains("flashCall") || finalURL.contains("methods/sms") ||
           finalURL.contains("methods/email") {
            throw APIError.twoFactorRequired
        }

        throw APIError.invalidCredentials
    }

    // MARK: Profile

    private func fetchProfile(token: String) async throws -> UserProfile {
        let data = try await get("v1/oauth/userinfo", token: token)
        let json = try object(from: data)
        let firstName = string(json["firstName"]) ?? string(json["first_name"]) ?? ""
        let lastName = string(json["lastName"]) ?? string(json["last_name"]) ?? ""
        let id = int(json["id"]) ?? 0
        let className = string(json["className"]) ?? string(json["class"]) ?? ""
        return UserProfile(id: id, firstName: firstName, lastName: lastName, className: className)
    }

    private func fetchStudentId(token: String) async throws -> Int {
        let data = try await get("family/web/v1/profile", token: token)
        let json = try object(from: data)
        if let id = int(json["id"]) { return id }
        if let payload = json["payload"] as? [String: Any], let id = int(payload["id"]) { return id }
        if let profile = json["profile"] as? [String: Any], let id = int(profile["id"]) { return id }
        throw APIError.missingStudentID
    }

    // MARK: Marks

    func fetchMarks(session: Session, from: Date, to: Date) async throws -> [Grade] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let studentID = session.studentId ?? 0
        let endpoint = "family/web/v1/marks?student_id=\(studentID)" +
                       "&from=\(formatter.string(from: from))" +
                       "&to=\(formatter.string(from: to))"

        let data = try await get(endpoint, token: session.token)
        let json = try object(from: data)
        let payload = (json["payload"] as? [[String: Any]]) ?? (json["response"] as? [[String: Any]]) ?? []

        return payload.compactMap { item in
            let subject = string(item["subject_name"]) ?? string(item["subject"]) ??
                          string(item["subjectName"]) ?? "Предмет"
            let value = markValue(item)
            guard value > 0 else { return nil }

            let dateString = string(item["date"]) ?? ""
            let date = parseDate(dateString) ?? Date()
            let comment = string(item["comment"]) ?? ""
            let id = string(item["id"]) ?? "\(subject)-\(dateString)-\(value)-\(comment.count)"

            return Grade(id: id,
                         subject: subject,
                         value: value,
                         date: date,
                         weight: 1,
                         comment: comment)
        }
    }

    private func markValue(_ item: [String: Any]) -> Int {
        if let value = int(item["mark"]) { return value }
        if let value = int(item["value"]) { return value }
        if let value = int(item["grade"]) { return value }

        for key in ["mark", "value", "grade"] {
            if let nested = item[key] as? [String: Any] {
                if let five = int(nested["five"]) { return five }
                if let value = int(nested["value"]) { return value }
            }
        }
        return 0
    }

    // MARK: Transport

    private func get(_ endpoint: String, token: String) async throws -> Data {
        guard let url = URL(string: apiRoot + endpoint) else {
            throw APIError.network("неверный endpoint")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("aupd_token=\(token)", forHTTPHeaderField: "Cookie")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("familyweb", forHTTPHeaderField: "X-mes-subsystem")
        request.timeoutInterval = 25

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.network("нет ответа")
        }
        if http.statusCode == 401 { throw APIError.tokenExpired }
        guard (200...299).contains(http.statusCode) else {
            throw APIError.network("HTTP \(http.statusCode)")
        }
        return data
    }

    // MARK: Helpers

    private func object(from data: Data) throws -> [String: Any] {
        let any = try JSONSerialization.jsonObject(with: data)
        if let dictionary = any as? [String: Any] { return dictionary }
        if let array = any as? [[String: Any]], let first = array.first { return first }
        throw APIError.parsing("ожидался JSON-объект")
    }

    private func string(_ value: Any?) -> String? {
        if let text = value as? String { return text }
        if let number = value as? NSNumber { return number.stringValue }
        return nil
    }

    private func int(_ value: Any?) -> Int? {
        if let number = value as? NSNumber { return number.intValue }
        if let text = value as? String { return Int(text) }
        return nil
    }

    private func parseDate(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        if let date = formatter.date(from: value) { return date }
        return ISO8601DateFormatter().date(from: value)
    }

    private func clearMosCookies() {
        guard let cookies = HTTPCookieStorage.shared.cookies else { return }
        for cookie in cookies where cookie.domain.contains("mos.ru") {
            HTTPCookieStorage.shared.deleteCookie(cookie)
        }
    }

    private func aupdTokenFromCookies() -> String? {
        HTTPCookieStorage.shared.cookies?.first { $0.name == "aupd_token" }?.value
    }

    private func refreshTokenFromCookies() -> String? {
        HTTPCookieStorage.shared.cookies?.first { $0.name == "aupd_refresh_token" }?.value
    }
}
