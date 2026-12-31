/// Typed failures raised by backup creation and restore validation.
///
/// UI layers map these types to localized messages instead of inspecting
/// exception text or runtime type names.
sealed class BackupException implements Exception {
  const BackupException();
}

final class BackupFileNotFoundException extends BackupException {
  const BackupFileNotFoundException(this.path);

  final String path;
}

final class BackupPasswordRequiredException extends BackupException {
  const BackupPasswordRequiredException();
}

final class BackupWrongPasswordException extends BackupException {
  const BackupWrongPasswordException();
}

final class BackupCorruptException extends BackupException {
  const BackupCorruptException([this.detail]);

  final String? detail;
}

final class BackupUnsupportedVersionException extends BackupException {
  const BackupUnsupportedVersionException(this.version);

  final int version;
}

final class BackupChecksumMismatchException extends BackupException {
  const BackupChecksumMismatchException();
}

final class BackupLimitExceededException extends BackupException {
  const BackupLimitExceededException(this.limit);

  final String limit;
}

enum BackupValidationKind { structural, forbiddenUnion, manifest }

final class BackupValidationException extends BackupException {
  const BackupValidationException(this.kind, {this.treeId});

  final BackupValidationKind kind;
  final String? treeId;
}

final class BackupSelectionRequiredException extends BackupException {
  const BackupSelectionRequiredException();
}

final class BackupSelectedTreeMissingException extends BackupException {
  const BackupSelectedTreeMissingException(this.treeId);

  final String treeId;
}

final class BackupReplaceConfirmationException extends BackupException {
  const BackupReplaceConfirmationException(this.treeId);

  final String treeId;
}

final class BackupPreRestoreCopyException extends BackupException {
  const BackupPreRestoreCopyException([this.cause]);

  final Object? cause;
}

final class BackupRestoreFailedException extends BackupException {
  const BackupRestoreFailedException([this.cause]);

  final Object? cause;
}
