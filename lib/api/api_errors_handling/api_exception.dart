enum ApiError {
  emptyFields,
  invalidCredentials,
  noToken,
  serverUnreachable,
  timeout,
  network,
  unknown,
  sessionExpired,
  // The app itself refuses to talk (release build with a plain HTTP address).
  insecureUrl,
  // The server wants a newer app (426), or the terms accepted again.
  updateRequired,
  termsNotAccepted,
  // Any route.
  notAllowed,
  notFound,
  serverError,
  restaurantSuspended,
  restaurantClosed,
  tooManyAttempts,
  // Login: the account exists but cannot sign in.
  accountPending,
  accountRejected,
  accountDisabled,
  // Login: the account has no password yet (the app then asks for one) or the
  // chosen one awaits an admin's confirmation.
  accountToRestore,
  accountRestorePending,
  // Choosing that password: someone already did (first come, locked), or the
  // account isn't waiting for one.
  restoreAlreadyPending,
  restoreNotAvailable,
  passwordsDiffer,
  // Values the server refuses.
  emailAlreadyUsed,
  invalidEmail,
  nameAlreadyUsed,
  invalidValue,
  valueTooLong,
  registerFailed,
  // Passwords.
  currentPasswordIncorrect,
  passwordTooShort,
  passwordTooWeak,
  incorrectPassword,
  passwordChangeFailed,
  // Profile photo.
  profileUpdateFailed,
  photoFormat,
  photoTooLarge,
  photoDimensions,
  photoInvalid,
  // Accounts.
  accountCreateFailed,
  accountUpdateFailed,
  accountDeleteFailed,
  selfProtected,
  lastAdmin,
  statusTransitionInvalid,
  noPasswordYet,
  // Settings.
  settingsSaveFailed,
  resetFailed,
  categorySaveFailed,
  supplierSaveFailed,
  // Backups.
  exportFailed,
  restoreFailed,
  notAnAccountsFile,
  notADataFile,
  backupDamaged,
  otherRestaurant,
  stockNotEmpty,
  encryptedBackup,
  // Device activation.
  activationKeyTypo,
  activationKeyInvalid,
  activationOtherRestaurant,
  activationUnavailable,
  activationFailed,
  deviceRemoved,
  // Stock and deliveries (refusals of the stock rules).
  lotExpired,
  lotUsedUp,
  fefoEarlierLot,
  quantityExceedsLot,
  lotNotFound,
  productHasHistory,
  categoryNotEmpty,
  supplierInactive,
  supplierUnknown,
  supplierHasHistory,
  deliveryDateInFuture,
  expiryRequired,
  expiryBeforeDelivery,
  nothingToChange,
  codeTaken,
  productGone,
  categoryGone,
  locationGone,
  linesRequired,
  tooManyLines,
  saveFailed,
  deleteFailed,
}

/// The server's stable `code` -> what the app shows. The English `detail` that
/// comes with it is for developers and is never displayed.
const kServerErrorCodes = <String, ApiError>{
  'credentials_missing': ApiError.emptyFields,
  'invalid_credentials': ApiError.invalidCredentials,
  'new_password_required': ApiError.accountToRestore,
  'account_pending': ApiError.accountPending,
  'account_rejected': ApiError.accountRejected,
  'account_disabled': ApiError.accountDisabled,
  'account_not_active': ApiError.accountDisabled,
  'awaiting_approval': ApiError.accountRestorePending,
  'no_password_expected': ApiError.restoreNotAvailable,
  'throttled': ApiError.tooManyAttempts,
  'terms_not_accepted': ApiError.termsNotAccepted,
  'terms_version_mismatch': ApiError.termsNotAccepted,
  'app_update_required': ApiError.updateRequired,
  'session_invalid': ApiError.sessionExpired,
  'session_expired': ApiError.sessionExpired,
  'not_authenticated': ApiError.sessionExpired,
  'token_not_valid': ApiError.sessionExpired,
  'missing_permission': ApiError.notAllowed,
  'permission_denied': ApiError.notAllowed,
  'admin_only': ApiError.notAllowed,
  'not_found': ApiError.notFound,
  'server_error': ApiError.serverError,
  'restaurant_suspended': ApiError.restaurantSuspended,
  'restaurant_closed': ApiError.restaurantClosed,
  'password_too_short': ApiError.passwordTooShort,
  'password_too_weak': ApiError.passwordTooWeak,
  'current_password_incorrect': ApiError.currentPasswordIncorrect,
  'password_incorrect': ApiError.incorrectPassword,
  'email_taken': ApiError.emailAlreadyUsed,
  'name_taken': ApiError.nameAlreadyUsed,
  'field_required': ApiError.emptyFields,
  'field_invalid': ApiError.invalidValue,
  'field_out_of_range': ApiError.invalidValue,
  'field_too_small': ApiError.invalidValue,
  'field_too_large': ApiError.invalidValue,
  'field_too_long': ApiError.valueTooLong,
  'photo_format': ApiError.photoFormat,
  'photo_too_large': ApiError.photoTooLarge,
  'photo_dimensions': ApiError.photoDimensions,
  'photo_invalid': ApiError.photoInvalid,
  'self_protected': ApiError.selfProtected,
  'last_admin': ApiError.lastAdmin,
  'status_transition_invalid': ApiError.statusTransitionInvalid,
  'no_password_yet': ApiError.noPasswordYet,
  'not_a_backup': ApiError.restoreFailed,
  'backup_damaged': ApiError.backupDamaged,
  'other_restaurant': ApiError.otherRestaurant,
  'stock_not_empty': ApiError.stockNotEmpty,
  'key_typo': ApiError.activationKeyTypo,
  'invalid_key': ApiError.activationKeyInvalid,
  'enrolment_closed': ApiError.activationUnavailable,
  'enrolment_expired': ApiError.activationFailed,
  'enrolment_used': ApiError.activationFailed,
  'enrolment_invalid': ApiError.activationFailed,
  'device_unknown': ApiError.deviceRemoved,
  'device_revoked': ApiError.deviceRemoved,
  'lot_expired': ApiError.lotExpired,
  'lot_used_up': ApiError.lotUsedUp,
  'fefo_earlier_lot': ApiError.fefoEarlierLot,
  'quantity_exceeds_lot': ApiError.quantityExceedsLot,
  'lot_not_found': ApiError.lotNotFound,
  'lot_deleted': ApiError.lotNotFound,
  'product_has_history': ApiError.productHasHistory,
  'category_not_empty': ApiError.categoryNotEmpty,
  'supplier_inactive': ApiError.supplierInactive,
  'supplier_unknown': ApiError.supplierUnknown,
  'supplier_has_history': ApiError.supplierHasHistory,
  'delivery_date_in_future': ApiError.deliveryDateInFuture,
  'expiry_required': ApiError.expiryRequired,
  'expiry_before_delivery': ApiError.expiryBeforeDelivery,
  'nothing_to_change': ApiError.nothingToChange,
  'code_taken': ApiError.codeTaken,
  'code_invalid': ApiError.invalidValue,
  'product_unknown': ApiError.productGone,
  'category_unknown': ApiError.categoryGone,
  'location_unknown': ApiError.locationGone,
  'lines_required': ApiError.linesRequired,
  'too_many_lines': ApiError.tooManyLines,
};

class ApiException implements Exception {
  const ApiException(this.error, {this.statusCode, this.code, this.extra = const {}});

  final ApiError error;
  final int? statusCode;

  /// The server's `code`, when it sent one.
  final String? code;

  /// The rest of the error body (`field`, `restaurant_name`, `retry_after`...).
  final Map<String, dynamic> extra;

  /// Reads kovo's error shape `{detail, code, fields?}`. [fallback] says what
  /// failed when the server gives nothing more precise (proxy page, 500...).
  factory ApiException.fromResponse(int status, Map<String, dynamic> body, {ApiError fallback = ApiError.unknown}) {
    final code = body['code']?.toString();
    ApiError? error;
    if (code == 'invalid') {
      error = _fromFields(body['fields']);
    } else if (body['field'] == 'email' && (code == 'field_invalid' || code == 'field_required')) {
      error = ApiError.invalidEmail;
    } else {
      error = kServerErrorCodes[code];
    }
    error ??= switch (status) {
      429 => ApiError.tooManyAttempts,
      403 => ApiError.notAllowed,
      _ => fallback,
    };
    return ApiException(error, statusCode: status, code: code, extra: body);
  }

  /// `fields: {email: [{message, code}], ...}`: the first one decides.
  static ApiError _fromFields(Object? fields) {
    if (fields is! Map || fields.isEmpty) return ApiError.invalidValue;
    final codes = <String>{
      for (final errors in fields.values)
        if (errors is List)
          for (final e in errors)
            if (e is Map) e['code'].toString(),
    };
    if (codes.contains('email_taken')) return ApiError.emailAlreadyUsed;
    if (fields.containsKey('email')) return ApiError.invalidEmail;
    if (fields.containsKey('password')) return ApiError.passwordTooWeak;
    if (codes.contains('max_length')) return ApiError.valueTooLong;
    if (codes.contains('blank') || codes.contains('required')) return ApiError.emptyFields;
    return ApiError.invalidValue;
  }

  @override
  String toString() => 'ApiException(${error.name}, status: $statusCode, code: $code)';
}