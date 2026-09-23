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

    /// Ensure a valid session exists, minting an anonymous identity on first launch (§3).
    func ensureSession() async throws {
        if accessToken != nil, let expiry = tokenExpiry,
           expiry > Date().addingTimeInterval(Self.expiryMargin) {
            return
        }

        if let signIn { return try await signIn.value }

        let task = Task { try await performSignIn() }
        signIn = task
        defer { signIn = nil }
        try await task.value
    }

    private func performSignIn() async throws {
        guard let identity = IdentityStore.load() else {
            try await createIdentity()
            return
        }

        do {
            try await refreshToken(for: identity)
        } catch APIError.unauthenticated {
            // The profile is gone — the account was deleted, or this install predates
            // the current backend. Start a fresh anonymous identity rather than
            // stranding the user with a credential nothing recognises.
            IdentityStore.clear()
            try await createIdentity()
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

    private func createIdentity() async throws {
        let response: IdentityResponse = try await send(
            "/auth/anonymous", method: "POST", body: Empty(), authorized: false
        )
        IdentityStore.save(
            AnonymousIdentity(userID: response.userId, deviceSecret: response.deviceSecret)
        )
        accessToken = response.accessToken
        tokenExpiry = Date().addingTimeInterval(response.expiresIn)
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
    func analyzePalm(objectKey: String) async throws -> ReadingContent {
        struct Payload: Encodable { let objectKey: String }
        struct Response: Decodable { let reading: ReadingContent }
        let response: Response = try await send(
            "/analyze-palm", method: "POST", body: Payload(objectKey: objectKey)
        )
        return response.reading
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
        }
        let body = try? JSONDecoder().decode(ErrorBody.self, from: data)
        switch status {
        case 401:
            return APIError.unauthenticated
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
}

enum PipelineError: Error, Equatable {
    case uploadFailed
    case paywallRequired
    case rejected(RejectionReason)
    case rateLimited
    case serverError
    case timeout
}
