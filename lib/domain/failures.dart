enum FailureKind {
  invalidLink,
  unavailable,
  notAVideo,
  network,
  provider,
  permission,
  storage,
  cancelled,
}

class DownloadFailure implements Exception {
  const DownloadFailure(this.kind, this.message);

  final FailureKind kind;
  final String message;

  /// Errores que tiene sentido reintentar.
  bool get retryable =>
      kind == FailureKind.network ||
      kind == FailureKind.provider ||
      kind == FailureKind.storage ||
      kind == FailureKind.cancelled;

  @override
  String toString() => 'DownloadFailure($kind): $message';
}
