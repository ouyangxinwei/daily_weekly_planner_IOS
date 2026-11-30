import Foundation

/// Sync orchestration boundary. Implementation is deferred until the shared
/// Web/Supabase data contract and conflict policy have been confirmed.
actor SyncManager {
    func start() async {
        // TODO: Start durable queue processing and Realtime lifecycle.
    }

    func stop() async {
        // TODO: Cancel sync work and release subscriptions.
    }
}
