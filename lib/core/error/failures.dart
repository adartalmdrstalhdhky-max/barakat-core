import 'package:equatable/equatable.dart';

/// Base failure class for the application.
/// All specific failures extend this.
abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Failure originating from local database operations.
class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache operation failed']);
}

/// Failure originating from remote/server operations.
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server operation failed']);
}

/// Failure originating from synchronization operations.
class SyncFailure extends Failure {
  const SyncFailure([super.message = 'Sync operation failed']);
}
