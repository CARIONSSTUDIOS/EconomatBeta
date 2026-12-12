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
        ApiError.timeout => errorTimeout,
        ApiError.network => errorNetwork,
        ApiError.unknown => errorUnknown,
        ApiError.sessionExpired => errorSessionExpired,
        ApiError.insecureUrl => errorInsecureUrl,
        ApiError.updateRequired => errorUpdateRequired,
        ApiError.termsNotAccepted => errorTermsNotAccepted,
        ApiError.notAllowed => errorNotAllowed,
        ApiError.notFound => errorNotFound,
        ApiError.serverError => errorServer,
        ApiError.restaurantSuspended => errorRestaurantSuspended,
        ApiError.restaurantClosed => errorRestaurantClosed,
        ApiError.tooManyAttempts => errorTooManyAttempts,
        ApiError.accountPending => errorAccountPending,
        ApiError.accountRejected => errorAccountRejected,
        ApiError.accountDisabled => errorAccountDisabled,
        ApiError.accountToRestore => restoreAccountIntro,
        ApiError.accountRestorePending => errorAccountRestorePending,
        ApiError.restoreAlreadyPending => errorRestoreAlreadyPending,
        ApiError.restoreNotAvailable => errorRestoreNotAvailable,
        ApiError.passwordsDiffer => errorPasswordsDiffer,
        ApiError.emailAlreadyUsed => errorEmailAlreadyUsed,
        ApiError.invalidEmail => errorInvalidEmail,
        ApiError.nameAlreadyUsed => errorNameAlreadyUsed,
        ApiError.invalidValue => errorInvalidValue,
        ApiError.valueTooLong => errorValueTooLong,
        ApiError.registerFailed => errorRegisterFailed,
        ApiError.currentPasswordIncorrect => errorCurrentPasswordIncorrect,
        ApiError.passwordTooShort => errorPasswordTooShort,
        ApiError.passwordTooWeak => errorPasswordTooWeak,
        ApiError.incorrectPassword => errorIncorrectPassword,
        ApiError.passwordChangeFailed => errorPasswordChangeFailed,
        ApiError.profileUpdateFailed => errorProfileUpdateFailed,
        ApiError.photoFormat => errorPhotoFormat,
        ApiError.photoTooLarge => errorPhotoTooLarge,
        ApiError.photoDimensions => errorPhotoDimensions,
        ApiError.photoInvalid => errorPhotoInvalid,
        ApiError.accountCreateFailed => errorAccountCreateFailed,
        ApiError.accountUpdateFailed => errorAccountUpdateFailed,
        ApiError.accountDeleteFailed => errorAccountDeleteFailed,
        ApiError.selfProtected => errorSelfProtected,
        ApiError.lastAdmin => errorLastAdmin,
        ApiError.statusTransitionInvalid => errorStatusTransition,
        ApiError.noPasswordYet => errorNoPasswordYet,
        ApiError.settingsSaveFailed => errorSettingsSaveFailed,
        ApiError.resetFailed => errorDatabaseWipeFailed,
        ApiError.categorySaveFailed => errorCategorySaveFailed,
        ApiError.supplierSaveFailed => errorSupplierSaveFailed,
        ApiError.exportFailed => errorExportFailed,
        ApiError.restoreFailed => errorRestoreFailed,
        ApiError.notAnAccountsFile => errorNotAccountsFile,
        ApiError.notADataFile => errorNotDataFile,
        ApiError.backupDamaged => errorBackupDamaged,
        ApiError.otherRestaurant => errorOtherRestaurant,
        ApiError.stockNotEmpty => errorStockNotEmpty,
        ApiError.encryptedBackup => errorEncryptedBackup,
        ApiError.activationKeyTypo => errorKeyTypo,
        ApiError.activationKeyInvalid => errorKeyInvalid,
        ApiError.activationOtherRestaurant => errorKeyOtherRestaurant('${error.extra['restaurant_name'] ?? '?'}'),
        ApiError.activationUnavailable => errorActivationUnavailable,
        ApiError.activationFailed => errorActivationFailed,
        ApiError.deviceRemoved => errorDeviceRemoved,
      };
    }
    if (error is TimeoutException) return errorTimeout;
    // http 1.x wraps socket errors in ClientException (SocketException kept for safety).
    if (error is http.ClientException || error is SocketException) return errorNetwork;
    return errorUnknown;
  }
}