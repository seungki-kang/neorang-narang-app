/// Backup operations only; authentication never implies record upload consent.
abstract interface class RecordBackupSession {
  String? get account;
  bool get loggedIn;
  int? get generation;
  bool get consentActive;
  Future<void> grant();
  Future<Map<String, dynamic>> recordBackup(
    String method, {Map<String, dynamic>? body}
  );
}

/// Optional capability of the common-account backup API only.
abstract interface class RecordBackupRevocation {
  Future<({int generation, bool active})> backupConsentStatus();
  Future<void> revokeBackup(int generation);
}
