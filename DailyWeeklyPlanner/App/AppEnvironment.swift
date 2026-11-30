import Foundation

/// Reads non-secret client configuration injected through the Xcode build settings.
enum AppEnvironment {
    static var supabaseURL: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
              !value.isEmpty else {
            return nil
        }
        return URL(string: value)
    }

    static var supabaseAnonKey: String? {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String
    }

    static var isSupabaseConfigured: Bool {
        supabaseURL != nil && !(supabaseAnonKey ?? "").isEmpty
    }
}
