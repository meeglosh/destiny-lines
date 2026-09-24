import Foundation

/// The app's only network surface: anonymous auth, the reading pipeline, readings, and
/// entitlement mirroring, all against the Cloudflare Worker.
///
/// An `actor` rather than the old `Sendable` wrapper because it now owns mutable session
/// state — Supabase Auth used to hold the token for us.
actor APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private var accessToken: String?
    private var tokenExpiry: Date?

    /// In-flight sign-in, shared by concurrent callers.
    ///
    /// An actor suspends at every `await`, so without this two callers arriving together
    /// — the splash screen's sign-in and StoreKit's entitlement mirror both run at
    /// launch — would each see no token, each POST `/auth/anonymous`, and the second
    /// would overwrite the first's Keychain entry, orphaning a profile row.
    private var signIn: Task<Void, Error>?

    /// Refresh a little early so a token cannot expire mid-flight on a slow request.
    private static let expiryMargin: TimeInterval = 60

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Auth

    /// True when a stored identity exists. The root uses this to decide whether a launch
    /// lands on auth or on the tabs.
    nonisolated var hasStoredIdentity: Bool { IdentityStore.load() != nil }

    /// Refresh the access token from the stored session secret.
    ///
    /// Unlike the anonymous-only build, this never creates an account on its own: the
    /// flow puts a real sign-in in front of the app, so a missing or rejected identity is
    /// an error the caller surfaces rather than something to paper over.
    func ensureSession() async throws {
        if accessToken != nil, let expiry = tokenExpiry,
           expiry > Date().addingTimeInterval(Self.expiryMargin) {
            return
        }

        if let signIn { return try await signIn.value }

        let task = Task { try await performRefresh() }
        signIn = task
        defer { signIn = nil }
        try await task.value
    }

    private func performRefresh() async throws {
        guard let identity = IdentityStore.load() else { throw APIError.unauthenticated }
        do {
            try await refreshToken(for: identity)
        } catch APIError.unauthenticated {
            // The profile is gone, or the secret was rotated by a sign-in elsewhere.
            IdentityStore.clear()
            throw APIError.unauthenticated
        }
    }

    var userID: String? {
        IdentityStore.load()?.userID
    }

    private struct IdentityResponse: Decodable {
        let userId: String
        let deviceSecret: String
        let accessToken: String
        let expiresIn: TimeInterval
    }

    private struct TokenResponse: Decodable {
        let accessToken: String
        let expiresIn: TimeInterval
    }

    private struct CredentialPayload: Encodable {
        let email: String
        let password: String
    }

    /// Create an email account and sign in to it.
    func signUp(email: String, password: String) async throws {
        try await establishSession(
            path: "/auth/signup",
            payload: CredentialPayload(email: email, password: password)
        )
    }

    /// Sign in to an existing email account.
    func signIn(email: String, password: String) async throws {
        try await establishSession(
            path: "/auth/signin",
            payload: CredentialPayload(email: email, password: password)
        )
    }

    private func establishSession(path: String, payload: CredentialPayload) async throws {
        let response: IdentityResponse = try await send(
            path, method: "POST", body: payload, authorized: false
        )
        IdentityStore.save(
            AnonymousIdentity(userID: response.userId, deviceSecret: response.deviceSecret)
        )
        accessToken = response.accessToken
        tokenExpiry = Date().addingTimeInterval(response.expiresIn)
    }

    /// Drop the local session. The server keeps the account; the next sign-in rotates the
    /// secret, so this device's stored copy stops working either way.
    func signOut() {
        IdentityStore.clear()
        accessToken = nil
        tokenExpiry = nil
    }

    private func refreshToken(for identity: AnonymousIdentity) async throws {
        struct Payload: Encodable {
            let userId: String
            let deviceSecret: String
        }
        let response: TokenResponse = try await send(
            "/auth/token",
            method: "POST",
            body: Payload(userId: identity.userID, deviceSecret: identity.deviceSecret),
            authorized: false
        )
        accessToken = response.accessToken
        tokenExpiry = Date().addingTimeInterval(response.expiresIn)
    }

    // MARK: - Account

    /// Backs the home screen's readings meter.
    struct Account: Decodable, Equatable {
        let email: String?
        let subscribed: Bool
        let subscriptionStatus: String
        let freeReadingsUsed: Int
        let freeReadingsLimit: Int
        let freeReadingsRemaining: Int
    }

    func account() async throws -> Account {
        try await send("/me", method: "GET", body: Empty())
    }

    // MARK: - Reading pipeline

    struct UploadSlot: Decodable {
        let uploadURL: URL
        let objectKey: String
    }

    /// Ask request-upload for a presigned PUT slot.
    func requestUploadSlot() async throws -> UploadSlot {
        try await send("/request-upload", method: "POST", body: Empty())
    }

    /// PUT the JPEG straight to R2. The URL is presigned; no auth header wanted.
    func upload(jpegData: Data, to uploadURL: URL) async throws {
        var request = URLRequest(url: uploadURL)
        request.httpMethod = "PUT"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        let (_, response) = try await session.upload(for: request, from: jpegData)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw PipelineError.uploadFailed
        }
    }

    /// Run analyze-palm. Maps the documented status codes onto typed errors.
    func analyzePalm(objectKey: String) async throws -> Reading {
        struct Payload: Encodable { let objectKey: String }
        struct Response: Decodable { let reading: ReadingContent; let readingId: UUID? }
        let response: Response = try await send(
            "/analyze-palm", method: "POST", body: Payload(objectKey: objectKey)
        )
        return Reading(id: response.readingId ?? UUID(), createdAt: .now, tier: response.reading.tier, content: response.reading)
    }

    /// Record an on-device Gate 1 miss (§6.2a). Instrumentation only: it carries the
    /// detector's confidence and nothing else — no image, no object key.
    func reportGate1Rejection(confidence: Float) async throws {
        struct Payload: Encodable { let confidence: Float }
        struct Response: Decodable { let status: String }
        let _: Response = try await send(
            "/gate1-rejected", method: "POST", body: Payload(confidence: confidence)
        )
    }

    struct NarrationManifest: Decodable {
        let voice: String
        let parts: Int
        let cached: Bool
    }

    func narration(readingID: UUID, voice: NarrationVoice) async throws -> NarrationManifest {
        struct Payload: Encodable { let readingId: UUID; let voice: String }
        let body = try JSONEncoder().encode(Payload(readingId: readingID, voice: voice.rawValue))
        let data = try await narrationRequest(path: "/narration", body: body)
        let result = try JSONDecoder().decode(NarrationManifest.self, from: data)
        guard (1...10).contains(result.parts), NarrationVoice(rawValue: result.voice) != nil else {
            throw NarrationError.message("Narration couldn't load. Please try again.")
        }
        return result
    }

    func narrationAudio(readingID: UUID, part: Int) async throws -> Data {
        try await narrationRequest(path: "/narration/audio", query: [
            URLQueryItem(name: "readingId", value: readingID.uuidString),
            URLQueryItem(name: "part", value: String(part))
        ])
    }

    private func narrationRequest(path: String, query: [URLQueryItem] = [], body: Data? = nil, retry: Bool = true) async throws -> Data {
        try await ensureSession()
        var components = URLComponents(url: APIConfig.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        components.queryItems = query.isEmpty ? nil : query
        var request = URLRequest(url: components.url!, timeoutInterval: 600)
        request.httpMethod = body == nil ? "GET" : "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw PipelineError.serverError }
        if (200..<300).contains(http.statusCode) { return data }
        if http.statusCode == 401 && retry {
            accessToken = nil
            tokenExpiry = nil
            return try await narrationRequest(path: path, query: query, body: body, retry: false)
        }
        switch http.statusCode {
        case 402: throw NarrationError.premiumRequired
        case 429: throw NarrationError.message("You've used your five new narrations this month. You can still replay saved audio.")
        case 409: throw NarrationError.message("Your narration is being prepared. Try again shortly; it won't use another credit.")
        case 404: throw NarrationError.message("This reading isn't available for narration. Refresh your journal and try again.")
        case 503: throw NarrationError.message("Natural voice narration isn't available yet. Please try again later.")
        default: throw NarrationError.message("Narration couldn't be created. Please try again. Failed narrations don't use a credit.")
        }
    }

    // MARK: - Subscription mirroring

    /// POST the signed transaction JWS to verify-subscription (§7.8).
    func verifySubscription(jws: String) async throws {
        struct Payload: Encodable { let jws: String }
        struct Response: Decodable { let status: String }
        let _: Response = try await send(
            "/verify-subscription", method: "POST", body: Payload(jws: jws)
        )
    }

    // MARK: - Readings

    private struct ReadingRow: Decodable {
        let id: UUID
        let createdAt: Date
        let tier: Reading.Tier
        let content: ReadingContent

        enum CodingKeys: String, CodingKey {
            case id, tier, content
            case createdAt = "created_at"
        }
    }

    /// Fetch the caller's readings, newest first. The Worker scopes rows to the JWT
    /// subject; under Supabase this was a direct table read scoped by RLS.
    func fetchReadings() async throws -> [Reading] {
        struct Response: Decodable { let readings: [ReadingRow] }
        let response: Response = try await send("/readings", method: "GET", body: Empty())
        return response.readings.map {
            Reading(id: $0.id, createdAt: $0.createdAt, tier: $0.tier, content: $0.content)
        }
    }

    /// Delete the account and all rows (cascade), then drop the local identity.
    func deleteAccount() async throws {
        struct Response: Decodable { let status: String }
        let _: Response = try await send("/delete-account", method: "POST", body: Empty())
        VoicePreference.clear()
        IdentityStore.clear()
        accessToken = nil
        tokenExpiry = nil
    }

    // MARK: - Transport

    private struct Empty: Encodable {}

    private func send<Body: Encodable, Response: Decodable>(
        _ path: String,
        method: String,
        body: Body,
        authorized: Bool = true,
        retryingAfterAuthFailure: Bool = true
    ) async throws -> Response {
        if authorized { try await ensureSession() }

        var request = URLRequest(url: APIConfig.baseURL.appendingPathComponent(path))
        request.httpMethod = method
        if method != "GET" {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        }
        if authorized, let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, urlResponse) = try await session.data(for: request)
        guard let http = urlResponse as? HTTPURLResponse else { throw PipelineError.serverError }

        if (200..<300).contains(http.statusCode) {
            return try Self.decoder.decode(Response.self, from: data)
        }

        // A token can be rejected because it expired between the margin check and the
        // request. Refresh once and retry before surfacing an error.
        if http.statusCode == 401, authorized, retryingAfterAuthFailure {
            accessToken = nil
            tokenExpiry = nil
            return try await send(
                path, method: method, body: body,
                authorized: authorized, retryingAfterAuthFailure: false
            )
        }

        throw Self.mapError(status: http.statusCode, data: data)
    }

    private static func mapError(status: Int, data: Data) -> Error {
        struct ErrorBody: Decodable {
            let code: String?
            let reason: String?
            let message: String?
        }
        let body = try? JSONDecoder().decode(ErrorBody.self, from: data)
        switch status {
        case 400:
            return APIError.badRequest(body?.message ?? "Please check what you entered.")
        case 401:
            return body?.code == "invalid_credentials"
                ? APIError.invalidCredentials
                : APIError.unauthenticated
        case 409:
            return APIError.emailTaken
        case 402:
            return PipelineError.paywallRequired
        case 422:
            let reason = body?.reason.flatMap(RejectionReason.init(rawValue:)) ?? .flagged
            return PipelineError.rejected(reason)
        case 429:
            return PipelineError.rateLimited
        default:
            return PipelineError.serverError
        }
    }

    /// Postgres timestamps arrive as ISO-8601 with fractional seconds; Foundation's
    /// `.iso8601` strategy rejects those, so accept both spellings.
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        // `Date.ISO8601FormatStyle` is a Sendable value type; `ISO8601DateFormatter` is a
        // reference type and warns when captured by the @Sendable strategy closure.
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text) {
                return date
            }
            if let date = try? Date.ISO8601FormatStyle().parse(text) {
                return date
            }
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "Unrecognised date: \(text)")
            )
        }
        return decoder
    }()
}

enum APIError: Error, Equatable {
    case unauthenticated
    case invalidCredentials
    case emailTaken
    case badRequest(String)
    case server

    /// What the auth screen shows. The server already phrases these for a reader, so
    /// prefer its message when it sent one.
    var userMessage: String {
        switch self {
        case .invalidCredentials, .unauthenticated:
            return "That email and password do not match."
        case .emailTaken:
            return "That email already has an account."
        case .badRequest(let message):
            return message
        case .server:
            return "Something went wrong. Please try again."
        }
    }
}

enum PipelineError: Error, Equatable {
    case uploadFailed
    case paywallRequired
    case rejected(RejectionReason)
    case rateLimited
    case serverError
    case timeout
}


enum NarrationError: LocalizedError {
    case premiumRequired
    case message(String)
    var errorDescription: String? {
        switch self {
        case .premiumRequired: return "Natural voice narration is included with Destiny Pass."
        case .message(let message): return message
        }
    }
}
