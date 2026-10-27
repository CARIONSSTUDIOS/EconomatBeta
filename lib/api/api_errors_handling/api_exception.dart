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
}

class ApiException implements Exception {
  const ApiException(this.error, {this.statusCode});
  final ApiError error;
  final int? statusCode;
}