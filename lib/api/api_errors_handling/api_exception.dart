enum ApiError {
  emptyFields,
  invalidCredentials,
  noToken,
  serverUnreachable,
  userFetchFailed,
  logoutFailed,
  timeout,
  network,
  unknown,
  brandingFetchFailed,
  sessionExpired,
  profileUpdateFailed,
  passwordChangeFailed,
  accountUpdateFailed,
  accountDeleteFailed,
  brandingUpdateFailed,
  databaseWipeFailed,
  categorySaveFailed,
  supplierSaveFailed,
  supplierDeleteFailed,
  nameAlreadyUsed,
  invalidEmail,
  exportFailed,
  // Login: account exists but cannot sign in (server answers 403 + status).
  accountPending,
  accountRejected,
  accountDisabled,
  // Login / request: server throttle (429).
  tooManyAttempts,
  // Account request ("Demande").
  emailAlreadyUsed,
  registerFailed,
  // Password change: the server explains why in `detail`.
  currentPasswordIncorrect,
  passwordTooShort,
  passwordRejected,
  // Accounts export: the admin's password didn't match.
  incorrectPassword,
  // Accounts restore. Login: the account has no password yet (the app then
  // asks for a new one) or its new password awaits an admin's confirmation.
  accountToRestore,
  accountRestorePending,
  // Choosing the new password: someone already did (first come, locked),
  // or the account isn't waiting for one.
  restoreAlreadyPending,
  restoreNotAvailable,
  passwordsDiffer,
  // Restoring the accounts file.
  notAnAccountsFile,
  restoreFailed,
  // Restoring the data file: wrong file, or the stock isn't empty.
  notADataFile,
  stockNotEmpty,
}

class ApiException implements Exception {
  const ApiException(this.error, {this.statusCode, this.detail});
  final ApiError error;
  final int? statusCode;

  /// Raw server message (DRF `detail` / field error), shown when the app has
  /// no translation for it (e.g. Django password validator messages).
  final String? detail;

  @override
  String toString() => 'ApiException(${error.name}, status: $statusCode, detail: $detail)';
}