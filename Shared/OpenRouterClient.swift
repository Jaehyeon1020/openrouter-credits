import Foundation

enum OpenRouterError: LocalizedError, Sendable {
    case missingKey
    case unauthorized(String?)
    case forbidden(String?)
    case rateLimited(String?)
    case http(status: Int, message: String?)
    case network(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "API 키를 먼저 입력해 주세요."
        case .unauthorized(let message):
            return Self.withDetail("API 키가 유효하지 않습니다. (401)", message)
        case .forbidden(let message):
            return Self.withDetail("이 키로는 크레딧을 조회할 수 없습니다. (403)", message)
        case .rateLimited(let message):
            return Self.withDetail("요청이 너무 잦습니다. 잠시 후 다시 시도해 주세요. (429)", message)
        case .http(let status, let message):
            return Self.withDetail("OpenRouter 오류 (\(status))", message)
        case .network(let message):
            return "네트워크 오류: \(message)"
        case .decoding(let message):
            return "응답을 해석하지 못했습니다: \(message)"
        }
    }

    private static func withDetail(_ base: String, _ detail: String?) -> String {
        guard let detail, !detail.isEmpty else { return base }
        return "\(base) \(detail)"
    }
}

struct OpenRouterClient: Sendable {
    private let baseURL = URL(string: "https://openrouter.ai/api/v1")!
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// 1) `GET /credits`로 계정 전체 잔액을 시도하고,
    /// 2) 일반 키라서 403이 오면 `GET /key`로 폴백해 키 한도 정보를 돌려준다.
    func fetchSnapshot(apiKey: String) async throws -> CreditSnapshot {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw OpenRouterError.missingKey }

        do {
            let envelope: CreditsEnvelope = try await get("credits", apiKey: key)
            let data = envelope.data
            return CreditSnapshot(
                source: .account,
                remaining: data.totalCredits - data.totalUsage,
                totalCredits: data.totalCredits,
                totalUsage: data.totalUsage,
                keyUsage: nil,
                keyLimit: nil,
                keyLabel: nil,
                fetchedAt: .now
            )
        } catch OpenRouterError.forbidden {
            let envelope: KeyEnvelope = try await get("key", apiKey: key)
            let data = envelope.data
            return CreditSnapshot(
                source: .key,
                remaining: data.effectiveBudget?.remainingUsd ?? data.limitRemaining,
                totalCredits: nil,
                totalUsage: nil,
                keyUsage: data.usage,
                keyLimit: data.limit,
                keyLabel: data.label,
                fetchedAt: .now
            )
        }
    }

    // MARK: - Private

    private func get<T: Decodable>(_ path: String, apiKey: String) async throws -> T {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw OpenRouterError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw OpenRouterError.http(status: -1, message: "HTTP 응답이 아닙니다.")
        }

        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data))?.error.message
            switch http.statusCode {
            case 401: throw OpenRouterError.unauthorized(message)
            case 403: throw OpenRouterError.forbidden(message)
            case 429: throw OpenRouterError.rateLimited(message)
            default: throw OpenRouterError.http(status: http.statusCode, message: message)
            }
        }

        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(T.self, from: data)
        } catch {
            throw OpenRouterError.decoding(error.localizedDescription)
        }
    }
}

// MARK: - Wire models

private struct CreditsEnvelope: Decodable {
    struct Payload: Decodable {
        let totalCredits: Double
        let totalUsage: Double
        let grantCredits: Double?
        let grantUsage: Double?
    }
    let data: Payload
}

private struct KeyEnvelope: Decodable {
    struct Payload: Decodable {
        struct Budget: Decodable {
            let remainingUsd: Double?
        }
        let label: String?
        let limit: Double?
        let limitRemaining: Double?
        let usage: Double?
        let effectiveBudget: Budget?
    }
    let data: Payload
}

private struct ErrorEnvelope: Decodable {
    struct Payload: Decodable {
        let message: String?
    }
    let error: Payload
}
