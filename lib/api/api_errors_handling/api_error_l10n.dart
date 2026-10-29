import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../l10n/app_localizations.dart';
import 'api_exception.dart';

extension ApiErrorL10n on AppLocalizations {
  String apiError(Object error) {
    if (error is ApiException) {
      return switch (error.error) {
        ApiError.emptyFields => errorEmptyFields,
        ApiError.invalidCredentials => errorInvalidCredentials,
        ApiError.noToken => errorNoToken,
        ApiError.serverUnreachable => errorServerUnreachable(error.statusCode ?? 0),
        ApiError.userFetchFailed => errorUserFetchFailed,
        ApiError.logoutFailed => errorLogoutFailed,
        ApiError.timeout => errorTimeout,
        ApiError.network => errorNetwork,
        ApiError.unknown => errorUnknown,
        ApiError.brandingFetchFailed => errorBrandingFetchFailed,
        ApiError.sessionExpired => errorSessionExpired,
        ApiError.profileUpdateFailed => errorProfileUpdateFailed,
        ApiError.passwordChangeFailed => errorPasswordChangeFailed,
        ApiError.accountUpdateFailed => errorAccountUpdateFailed,
        ApiError.accountDeleteFailed => errorAccountDeleteFailed,
        ApiError.brandingUpdateFailed => errorBrandingUpdateFailed,
        ApiError.databaseWipeFailed => errorDatabaseWipeFailed,
        ApiError.categorySaveFailed => errorCategorySaveFailed,
        ApiError.supplierSaveFailed => errorSupplierSaveFailed,
        ApiError.supplierDeleteFailed => errorSupplierDeleteFailed,
        ApiError.nameAlreadyUsed => errorNameAlreadyUsed,
        ApiError.invalidEmail => errorInvalidEmail,
        ApiError.exportFailed => errorExportFailed,
        ApiError.accountPending => errorAccountPending,
        ApiError.accountRejected => errorAccountRejected,
        ApiError.accountDisabled => errorAccountDisabled,
        ApiError.tooManyAttempts => errorTooManyAttempts,
        ApiError.emailAlreadyUsed => errorEmailAlreadyUsed,
        ApiError.registerFailed => errorRegisterFailed,
        ApiError.currentPasswordIncorrect => errorCurrentPasswordIncorrect,
        ApiError.passwordTooShort => errorPasswordTooShort,
        ApiError.passwordRejected => error.detail != null
            ? errorPasswordRejected(error.detail!)
            : errorPasswordChangeFailed,
        ApiError.incorrectPassword => errorIncorrectPassword,
        ApiError.accountToRestore => restoreAccountIntro,
        ApiError.accountRestorePending => errorAccountRestorePending,
        ApiError.restoreAlreadyPending => errorRestoreAlreadyPending,
        ApiError.restoreNotAvailable => errorRestoreNotAvailable,
        ApiError.passwordsDiffer => errorPasswordsDiffer,
        ApiError.notAnAccountsFile => errorNotAccountsFile,
        ApiError.restoreFailed => errorRestoreFailed,
        ApiError.notADataFile => errorNotDataFile,
        ApiError.stockNotEmpty => errorStockNotEmpty,
      };
    }
    if (error is TimeoutException) return errorTimeout;
    // http 1.x wraps socket errors in ClientException (SocketException kept for safety).
    if (error is http.ClientException || error is SocketException) return errorNetwork;
    return errorUnknown;
  }
}