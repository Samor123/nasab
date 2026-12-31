/// Classified application startup failure without UI strings or secrets.
enum AppFailureKind {
  keyStore,
  database,
  preferences,
  trees,
  unexpected,
}

/// A classified startup failure; [cause] is diagnostics only and is never
/// rendered in the UI or included in [toString].
class AppFailure {
  const AppFailure(this.kind, {this.cause});

  final AppFailureKind kind;
  final Object? cause;

  @override
  String toString() => 'AppFailure(${kind.name})';
}
