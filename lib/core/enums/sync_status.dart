/// Represents the synchronization status of a local entity.
enum SyncStatus {
  /// Entity has been created locally but not yet synced to remote.
  pending,

  /// Entity is currently being synced.
  syncing,

  /// Entity is fully synced with the remote source.
  synced,

  /// Entity sync failed and needs retry.
  failed,
}
