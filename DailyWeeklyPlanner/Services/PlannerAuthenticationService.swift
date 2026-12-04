import Foundation

/// Stable boundary between the login flow and its authentication implementation.
@MainActor
protocol PlannerAuthenticating {
    func signIn(username: String, password: String) async throws
}

/// Temporary local development implementation.
/// It deliberately accepts any input and performs no credential or network verification.
@MainActor
struct DevelopmentAuthenticationService: PlannerAuthenticating {
    func signIn(username: String, password: String) async throws {
        // Intentionally empty: allow UI and local Planner feature development without Supabase.
    }
}

enum PlannerAuthenticationError: Error {
    case notConfigured
    case invalidCredentials
    case networkUnavailable
    case serviceUnavailable
}

/// Retained integration for the existing Web authentication RPC.
/// Switch the LoginViewModel dependency to this service when cloud authentication is enabled.
struct PlannerAuthenticationService: PlannerAuthenticating {
    private struct LoginRequest: Encodable {
        let p_username: String
        let p_password: String
    }

    func signIn(username: String, password: String) async throws {
        guard let baseURL = AppEnvironment.supabaseURL,
              let anonKey = AppEnvironment.supabaseAnonKey,
              !anonKey.isEmpty else {
            throw PlannerAuthenticationError.notConfigured
        }

        let endpoint = baseURL
            .appending(path: "rest")
            .appending(path: "v1")
            .appending(path: "rpc")
            .appending(path: "planner_login")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            LoginRequest(p_username: username, p_password: password)
        )

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw PlannerAuthenticationError.networkUnavailable
        } catch {
            throw PlannerAuthenticationError.serviceUnavailable
        }

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw PlannerAuthenticationError.serviceUnavailable
        }

        guard let accepted = try? JSONDecoder().decode(Bool.self, from: data) else {
            throw PlannerAuthenticationError.serviceUnavailable
        }

        guard accepted else {
            throw PlannerAuthenticationError.invalidCredentials
        }
    }
}
