// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get signin => 'SIGN IN';

  @override
  String get signup => 'REQUEST';

  @override
  String get password => 'PASSWORD';

  @override
  String get login => 'SIGN IN';

  @override
  String get name => 'NAME';

  @override
  String get requested_role => 'REQUESTED ROLE';

  @override
  String get manager => 'MANAGER';

  @override
  String get send_request => 'SEND REQUEST';

  @override
  String get email => 'E-MAIL';

  @override
  String get enter_name => 'Your name';

  @override
  String get enter_mail => 'Enter your e-mail address';

  @override
  String get enter_password => 'Enter your password';

  @override
  String get brandEyebrow => 'Economat';

  @override
  String get brandSubtitle => 'Connexion to the internal system';

  @override
  String get featureLots => 'Lots';

  @override
  String get featureLotsSub => 'Traceability';

  @override
  String get featureQr => 'QR';

  @override
  String get featureQrSub => '1 Label per physical lot';

  @override
  String get featureFefo => 'FEFO';

  @override
  String get featureFefoSub => 'Active Rules';

  @override
  String get errorEmptyFields => 'Fill up all the fields.';

  @override
  String get errorInvalidCredentials => 'E-mail or password incorrect.';

  @override
  String get errorNoToken => 'The server didn\'t return a connexion token.';

  @override
  String errorServerUnreachable(int code) {
    return 'Server unreachable (code $code).';
  }

  @override
  String get errorTimeout => 'Server request timed out.';

  @override
  String get errorNetwork => 'Network connexion problem.';

  @override
  String get errorUnknown => 'Unknown error.';

  @override
  String get errorSessionExpired =>
      'Your session has ended. Please sign in again.';

  @override
  String get retry => 'Retry';

  @override
  String get logout => 'Logout';

  @override
  String get dashboardServiceLabel => 'Service';

  @override
  String get dashboardMorning => 'Morning';

  @override
  String get dashboardNoon => 'Noon';

  @override
  String get dashboardAfternoon => 'Afternoon';

  @override
  String get dashboardEvening => 'Evening';

  @override
  String get dashboardTagline => 'What needs a decision or a check.';

  @override
  String get stockCoverageLabel => 'Stock coverage';

  @override
  String get accountsLabel => 'Accounts';

  @override
  String get scanModeLabel => 'Scan mode';

  @override
  String get stockCoverageOk => 'Under control';

  @override
  String get stockCoverageWatch => 'To monitor';

  @override
  String get stockCoverageCritical => 'Critique';

  @override
  String get accountsUpToDate => 'Up to date';

  @override
  String get accountsActionNeeded => 'Action required';

  @override
  String get scanAvailable => 'Available';

  @override
  String get scanRestricted => 'Restricted';

  @override
  String get kpiThresholdAlerts => 'Threshold alerts';

  @override
  String kpiUrgent(int n) {
    return '$n urgent(s)';
  }

  @override
  String get kpiTodayDeliveries => 'Today\'s deliveries';

  @override
  String kpiBatchesCreated(int n) {
    return '$n batch(es) created';
  }

  @override
  String get kpiTodayOutbound => 'Today\'s releases';

  @override
  String get kpiUnitsOut => 'units released';

  @override
  String get operationalPriority => 'Operational priority';

  @override
  String get remaining => 'Remaining';

  @override
  String get threshold => 'Threshold';

  @override
  String watchExpiredDetail(String code, int days) {
    return 'Batch $code, expired $days day(s) ago. The critical level requires immediate action.';
  }

  @override
  String watchExpiringDetail(String code, int days) {
    return 'Batch $code, expires in $days day(s).';
  }

  @override
  String get watchQueue => 'Monitoring queue';

  @override
  String watchQueueOpen(int n) {
    return '$n open';
  }

  @override
  String get watchQueueEmpty => 'Nothing to report.';

  @override
  String get expiredProduct => 'Expired product';

  @override
  String get expiringSoon => 'Expires soon';

  @override
  String get blockingTag => 'BLOCKING';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get traceability => 'Traceability';

  @override
  String get noRecentActivity => 'No recent activity.';

  @override
  String get movementEntry => 'Stock entry';

  @override
  String get movementExit => 'Exit recorded';

  @override
  String get movementLoss => 'Recorded loss';

  @override
  String get movementDeletion => 'Suppression';

  @override
  String get movementCorrection => 'Correction';

  @override
  String get activeRules => 'Active rules';

  @override
  String get noCategories => 'No categories.';

  @override
  String get categoryModeStandard => 'Standard';

  @override
  String get categoryModeFefo => 'FEFO';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navDelivery => 'Delivery';

  @override
  String get navStock => 'Stock';

  @override
  String get navScan => 'Scan';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleSteward => 'Steward';

  @override
  String get roleCook => 'Cook';

  @override
  String get usersManagement => 'User management';

  @override
  String get settings => 'Settings';

  @override
  String get alertsEyebrow => 'Alerts';

  @override
  String get actionQueue => 'Action queue';

  @override
  String get nextAction => 'Next action';

  @override
  String get tabBlocking => 'Blocking';

  @override
  String get tabUrgent => 'Urgent';

  @override
  String get tabAttention => 'Attention';

  @override
  String get kpiToWatch => 'To monitor';

  @override
  String get allTab => 'All';

  @override
  String get noAlerts => 'No alert.';

  @override
  String get expiryShort => 'Exp.';

  @override
  String get outOfStockTag => 'Out of stock';

  @override
  String get lowStockTag => 'Low stock';

  @override
  String outOfStockDetail(String name) {
    return '$name is out of stock.';
  }

  @override
  String lowStockDetail(String name, int qty, String unit) {
    return '$name : $qty $unit remaining, below the minimum threshold.';
  }

  @override
  String get profileEyebrow => 'Profile';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get deletePhoto => 'Delete';

  @override
  String get cropPhoto => 'Crop the photo';

  @override
  String get cancel => 'Cancel';

  @override
  String get validate => 'Validate';

  @override
  String get role => 'Role';

  @override
  String get status => 'Status';

  @override
  String get rights => 'Rights';

  @override
  String get activeRights => 'Active rights';

  @override
  String get passwordSection => 'Password';

  @override
  String get currentPassword => 'Current';

  @override
  String get newPassword => 'New';

  @override
  String get modify => 'Modify';

  @override
  String get passwordChanged => 'Password changed.';

  @override
  String get statusActive => 'Active';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusDisabled => 'Disabled';

  @override
  String get permEditStock => 'Edit stock';

  @override
  String get permEditLots => 'Edit lots';

  @override
  String get permEditThresholds => 'Edit thresholds';

  @override
  String get permEditExpirationDates => 'Edit expirations';

  @override
  String get permValidateDeliveries => 'Validate deliveries';

  @override
  String get permManageCategories => 'Manage categories';

  @override
  String get permViewAllAlerts => 'View alerts';

  @override
  String get permManageUsers => 'Manage users';

  @override
  String get permApproveAccounts => 'Approve accounts';

  @override
  String get errorProfileUpdateFailed => 'Unable to update the profile.';

  @override
  String get errorPasswordChangeFailed =>
      'Unable to change the password. Check the current password.';

  @override
  String get accountsEyebrow => 'Users';

  @override
  String get accountsTitle => 'Access and permissions';

  @override
  String accountsCount(int n) {
    return '$n account(s)';
  }

  @override
  String get noAccounts => 'No accounts.';

  @override
  String get closeLabel => 'Close';

  @override
  String get approveLabel => 'Approve';

  @override
  String get refuseLabel => 'Reject';

  @override
  String get disableLabel => 'Disable';

  @override
  String get enableLabel => 'Enable';

  @override
  String get genericDelete => 'Delete';

  @override
  String get customPermissions => 'Custom permissions';

  @override
  String get adminFullAccessNote => 'The admin keeps full acess by default.';

  @override
  String rightsCount(int n) {
    return '$n rights';
  }

  @override
  String get refuseAccountTitle => 'Decline the request?';

  @override
  String refuseAccountMessage(String name) {
    return 'The request from $name will be refused: this person won\'t be able to sign in.';
  }

  @override
  String get deleteAccountTitle => 'Delete the account ?';

  @override
  String deleteAccountMessage(String name) {
    return '$name won\'t be able to sign in again and the e-mail is freed. The name stays in the history.';
  }

  @override
  String get errorAccountUpdateFailed => 'Unable to update this account.';

  @override
  String get errorAccountDeleteFailed => 'Unable to delete this account.';

  @override
  String get settingsTitle => 'Business settings';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get serverSection => 'Server connection';

  @override
  String get serverChecking => 'Checking server…';

  @override
  String get serverReachable => 'Local server reachable';

  @override
  String get serverUnreachable => 'Server unreachable';

  @override
  String get serverNetworkHint =>
      'Phones and computers must be on the same network as this server.';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get serverLabel => 'Server';

  @override
  String get serverActive => 'Active';

  @override
  String get serverDown => 'Unreachable';

  @override
  String categoriesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n categories',
      one: '1 category',
    );
    return '$_temp0';
  }

  @override
  String get supplierBook => 'Supplier book';

  @override
  String get newSupplier => 'New supplier';

  @override
  String get contact => 'Contact';

  @override
  String get phone => 'Phone';

  @override
  String get supplierHint => 'This information feeds deliveries and history.';

  @override
  String get create => 'Create';

  @override
  String get save => 'Save';

  @override
  String get supplierCreated => 'Supplier created.';

  @override
  String get supplierSaved => 'Supplier saved.';

  @override
  String get localBackup => 'Local backup';

  @override
  String get exportLabel => 'Export';

  @override
  String get restoreLabel => 'Restore';

  @override
  String get exportDone => 'Backup exported.';

  @override
  String get identitySection => 'Restaurant';

  @override
  String get identityHint =>
      'These settings apply to the whole restaurant. The name shows on the login screen and the top bar.';

  @override
  String get dangerZone => 'Danger zone';

  @override
  String get resetDatabaseTitle => 'Reset the database';

  @override
  String get resetDatabaseMessage =>
      'Deletes all products, lots, movements, deliveries, categories, suppliers, locations and alerts, as well as non-admin accounts. Admin accounts and settings are kept. This cannot be undone.';

  @override
  String get resetConfirmHint => 'Type RESET to confirm';

  @override
  String get resetAction => 'Reset';

  @override
  String get resetDone => 'Database reset.';

  @override
  String get newCategory => 'New category';

  @override
  String get categoryNameHint => 'Category name';

  @override
  String get add => 'Add';

  @override
  String get categoryCreated => 'Category created.';

  @override
  String get activeCategory => 'Active category';

  @override
  String get managementMode => 'Management mode';

  @override
  String get modeFefoStrict => 'Strict FEFO';

  @override
  String get categoryThreshold => 'Category threshold';

  @override
  String get criticalLevel => 'Critical level';

  @override
  String get daysSuffix => 'd';

  @override
  String get expiryEnteredAtDelivery => 'Expiry entered at delivery.';

  @override
  String autoExpiryDays(int n) {
    return 'Automatic expiry: $n d after receipt.';
  }

  @override
  String get upToDate => 'Up to date.';

  @override
  String get unsavedChanges => 'Unsaved changes.';

  @override
  String get errorDatabaseWipeFailed => 'The reset failed.';

  @override
  String get errorCategorySaveFailed => 'Could not save the category.';

  @override
  String get errorSupplierSaveFailed => 'Could not save the supplier.';

  @override
  String get errorNameAlreadyUsed => 'This name is already in use.';

  @override
  String get errorInvalidEmail => 'Invalid email address.';

  @override
  String get errorExportFailed => 'Export failed.';

  @override
  String get errorAccountPending => 'Account awaiting admin approval.';

  @override
  String get errorAccountRejected => 'Account refused.';

  @override
  String get errorAccountDisabled => 'Account disabled.';

  @override
  String get errorTooManyAttempts =>
      'Too many attempts. Wait a minute and try again.';

  @override
  String get errorEmailAlreadyUsed =>
      'An account already exists with this e-mail.';

  @override
  String get errorRegisterFailed => 'Request not sent.';

  @override
  String get errorCurrentPasswordIncorrect => 'Current password is incorrect.';

  @override
  String get errorPasswordTooShort =>
      'The password must be at least 8 characters long.';

  @override
  String get requestSent => 'Request sent. An admin must approve the account.';

  @override
  String get noticeInactivity => 'Logged out after a period of inactivity.';

  @override
  String get noticeSessionExpired => 'Session expired. Please sign in again.';

  @override
  String get alertTypeCritical => 'Critical stock';

  @override
  String get alertTypeLowStock => 'Low threshold';

  @override
  String alertMsgBelowCritical(String name) {
    return '$name is below the critical level.';
  }

  @override
  String alertMsgNearThreshold(String name) {
    return '$name is close to its threshold.';
  }

  @override
  String alertMsgExpired(String code) {
    return '$code expired, release blocked.';
  }

  @override
  String get alertMsgFefoFirst => 'FEFO batch: use it first.';

  @override
  String alertMsgExpiresSoon(String code) {
    return '$code expires soon.';
  }

  @override
  String get alertActionBlock => 'Block';

  @override
  String get alertActionFefo => 'FEFO';

  @override
  String get alertActionHandle => 'Handle';

  @override
  String get alertActionPlan => 'Plan';

  @override
  String priorityDetail(String code, String date) {
    return 'Batch $code, expiry $date. The critical level calls for an immediate look at the details.';
  }

  @override
  String get toVerify => 'to check';

  @override
  String get toConfirm => 'to confirm';

  @override
  String ruleAutoExpiry(int n) {
    return 'D+$n';
  }

  @override
  String supplierDeactivated(String name) {
    return '$name deactivated.';
  }

  @override
  String supplierReactivated(String name) {
    return '$name reactivated.';
  }

  @override
  String get reactivateLabel => 'Reactivate';

  @override
  String get autoExpiryLabel => 'Auto expiry';

  @override
  String get connectingToServer => 'Connecting to the server…';

  @override
  String get serverUnreachableTitle => 'Can\'t reach the server';

  @override
  String get backupSensitiveNote =>
      'Backup files contain personal data (names, e-mails, never passwords): keep them somewhere safe.';

  @override
  String get insecureConnectionNote =>
      'Unencrypted connection (HTTP): passwords travel in clear text on the network. Switch the server to HTTPS.';

  @override
  String get exportDataLabel => 'Export data';

  @override
  String get exportAccountsLabel => 'Export accounts';

  @override
  String get exportAccountsMessage =>
      'The accounts file contains personal data. Confirm with your administrator password.';

  @override
  String get errorIncorrectPassword => 'Incorrect password.';

  @override
  String get dataExportDone => 'Data exported.';

  @override
  String get accountsExportDone => 'Accounts exported.';

  @override
  String get errorAccountRestorePending =>
      'Your new password is waiting for an administrator\'s confirmation.';

  @override
  String get errorRestoreAlreadyPending =>
      'A new password is already waiting for an administrator\'s confirmation for this account. If it wasn\'t you, tell an administrator.';

  @override
  String get errorRestoreNotAvailable =>
      'This account isn\'t waiting for a new password.';

  @override
  String get errorPasswordsDiffer => 'The two passwords are different.';

  @override
  String get errorNotAccountsFile => 'This file isn\'t a Kovo accounts backup.';

  @override
  String get errorRestoreFailed => 'Restore failed.';

  @override
  String get statusToRestore => 'Needs a new password';

  @override
  String get statusRestored => 'Password to confirm';

  @override
  String get restoreAccountTitle => 'Choose your password';

  @override
  String get restoreAccountIntro =>
      'This account has no password yet. Choose one: an administrator will confirm it with you.';

  @override
  String get confirmPasswordLabel => 'Confirm the password';

  @override
  String get saveNewPassword => 'Save the password';

  @override
  String get backToLogin => 'Back to sign in';

  @override
  String get restorePasswordSent =>
      'Password saved. An administrator must confirm it before you can sign in.';

  @override
  String get confirmIdentityLabel => 'Confirm';

  @override
  String passwordChosenAt(String date) {
    return 'Password chosen on $date. Confirm only after checking with the person that it was them.';
  }

  @override
  String get waitingForPasswordNote =>
      'This person will choose a new password at their next sign-in.';

  @override
  String get askNewPasswordLabel => 'New password';

  @override
  String get askNewPasswordTitle => 'Ask for a new password?';

  @override
  String askNewPasswordMessage(String name) {
    return '$name\'s current password will be erased and their session closed. At their next sign-in they choose a new one, which you then confirm here.';
  }

  @override
  String get refuseRestoredTitle => 'Refuse this password?';

  @override
  String refuseRestoredMessage(String name) {
    return 'The password chosen for $name will be erased. The person can choose a new one.';
  }

  @override
  String get restoreAccountsLabel => 'Restore accounts';

  @override
  String get restoreAccountsMessage =>
      'Confirm with your administrator password. Nothing changes before you agree.';

  @override
  String get restoreAccountsPreviewTitle => 'Restore the accounts?';

  @override
  String restoreAccountsPreview(int created, int kept) {
    return '$created account(s) will be created, without a password: each person chooses a new one at sign-in, then you confirm it. $kept account(s) already here stay as they are.';
  }

  @override
  String restoreAccountsInvalid(int n) {
    return '$n unreadable line(s) will be skipped.';
  }

  @override
  String restoreAccountsDone(int created) {
    return '$created account(s) restored. Each person chooses a new password at sign-in; you then confirm it in Accounts.';
  }

  @override
  String get nextLabel => 'Next';

  @override
  String get restoreDataLabel => 'Restore data';

  @override
  String get restoreDataMessage =>
      'Confirm with your administrator password. A restore only works on an empty stock (after RESET); nothing changes before you agree.';

  @override
  String get errorNotDataFile => 'This file isn\'t a Kovo data backup.';

  @override
  String get errorStockNotEmpty =>
      'A restore only works on an empty stock: run RESET first, then restore the accounts, then the data.';

  @override
  String get missingPeopleTitle => 'Restore the accounts first?';

  @override
  String missingPeopleMessage(int count) {
    return 'This backup mentions $count person(s) with no account here. Restore their accounts first so their movements and deliveries stay linked to them. Otherwise the history only keeps their names.';
  }

  @override
  String missingPeopleNames(String names) {
    return 'For example: $names.';
  }

  @override
  String get restoreAccountsFirst => 'Restore accounts first';

  @override
  String get restoreAnyway => 'Restore anyway';

  @override
  String get restoreDataPreviewTitle => 'Restore the data?';

  @override
  String restoreDataPreview(
    int categories,
    int suppliers,
    int articles,
    int batches,
    int movements,
    int deliveries,
    int locations,
  ) {
    return 'To be restored: $categories categories, $suppliers suppliers, $articles articles, $batches lots, $movements movements, $deliveries deliveries and $locations locations.';
  }

  @override
  String restoreDataSkipped(int n) {
    return '$n incomplete line(s) will be skipped.';
  }

  @override
  String get restoreDataDone => 'Data restored.';

  @override
  String get errorInsecureUrl =>
      'Server address refused: this build only accepts HTTPS.';

  @override
  String get errorUpdateRequired => 'Update the app.';

  @override
  String get errorTermsNotAccepted => 'Accept the terms of use first.';

  @override
  String get errorNotAllowed => 'Your account isn\'t allowed to do this.';

  @override
  String get errorNotFound => 'Not found: it may have been deleted.';

  @override
  String get errorServer => 'Server error. Try again.';

  @override
  String get errorRestaurantSuspended => 'This restaurant is suspended.';

  @override
  String get errorRestaurantClosed => 'This restaurant is closed.';

  @override
  String get errorInvalidValue => 'One of the values isn\'t valid.';

  @override
  String get errorValueTooLong => 'One of the texts is too long.';

  @override
  String get errorPasswordTooWeak =>
      'Password too weak: at least 8 characters, not only digits, not a common one, not close to your name or e-mail.';

  @override
  String get errorPhotoFormat => 'Only JPEG or PNG photos are accepted.';

  @override
  String get errorPhotoTooLarge => 'This photo is too large.';

  @override
  String get errorPhotoDimensions =>
      'The photo must be between 16 and 1024 pixels a side.';

  @override
  String get errorPhotoInvalid => 'This file isn\'t a valid image.';

  @override
  String get errorAccountCreateFailed => 'Unable to create this account.';

  @override
  String get errorSelfProtected =>
      'You can\'t demote, disable or delete your own account.';

  @override
  String get errorLastAdmin => 'At least one active administrator is required.';

  @override
  String get errorStatusTransition =>
      'That change isn\'t possible any more. Close and reopen Accounts.';

  @override
  String get errorNoPasswordYet => 'This account has no password yet.';

  @override
  String get errorSettingsSaveFailed => 'Could not save the settings.';

  @override
  String get errorBackupDamaged =>
      'The file is damaged or was edited: its fingerprint doesn\'t match.';

  @override
  String get errorOtherRestaurant => 'This file comes from another restaurant.';

  @override
  String get errorEncryptedBackup =>
      'This file is protected by a passphrase: the app can\'t open it yet.';

  @override
  String get alertTypePriceChange => 'Price change';

  @override
  String get tabSuggestion => 'Suggestion';

  @override
  String alertMsgPriceChange(
    String best,
    String bestPrice,
    String latest,
    String latestPrice,
  ) {
    return 'Best price: $best ($bestPrice). Latest purchase: $latest ($latestPrice).';
  }

  @override
  String get alertActionCompare => 'Compare';

  @override
  String unreadCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n unread',
      one: '1 unread',
    );
    return '$_temp0';
  }

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get permViewHistory => 'View history';

  @override
  String get permViewPrices => 'View prices';

  @override
  String termsVersionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get termsTitle => 'Before you start';

  @override
  String get termsProvisional =>
      'Provisional text, to be replaced by the legal version before real use.';

  @override
  String get acceptLabel => 'Accept';

  @override
  String get declineLabel => 'Decline';

  @override
  String get termsDeclined =>
      'You need to accept the terms of use to use the app.';

  @override
  String get termsReadAgain => 'Read again';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String updateRequiredMessage(String min, String current) {
    return 'This server needs version $min of the app or later (you have $current).';
  }

  @override
  String get kpiExpiringToday => 'Expiring today';

  @override
  String kpiExpiringTomorrow(int n) {
    return '$n tomorrow';
  }

  @override
  String get kpiTodayExits => 'Exits recorded';

  @override
  String kpiLosses(int n) {
    return '$n loss(es)';
  }

  @override
  String get kpiExpiredProducts => 'Expired products';

  @override
  String get kpiToHandle => 'to handle';

  @override
  String get kpiProducts => 'Products';

  @override
  String kpiStable(int n) {
    return '$n stable';
  }

  @override
  String get newAccount => 'New account';

  @override
  String get newAccountNote =>
      'No password: the person chooses it at their first sign-in, then you confirm it here.';

  @override
  String get confirmIdentityTitle => 'Was it really them?';

  @override
  String confirmIdentityMessage(String name) {
    return 'Only confirm if $name chose this password themselves: check with them in person. Whoever chose it gets this account.';
  }

  @override
  String confirmIdentityAdminMessage(String name) {
    return 'Only confirm if $name chose this password themselves: check with them in person. Whoever chose it gets an administrator account, with every right.';
  }

  @override
  String get lastRightNote =>
      'The last right can\'t be removed: with none, the server gives the role\'s defaults back. To block access, disable the account.';

  @override
  String get pricesImpliedNote =>
      'Validating deliveries includes seeing prices.';

  @override
  String get exportDataMessage =>
      'The file holds the stock, the history and people\'s names. Confirm with your administrator password.';

  @override
  String get otherRestaurantTitle => 'Another restaurant\'s file';

  @override
  String otherRestaurantMessage(String name) {
    return 'This backup comes from \"$name\". To restore it here, type that name.';
  }

  @override
  String get settingsSaved => 'Settings saved.';

  @override
  String get restaurantName => 'Name';

  @override
  String get currencyCode => 'Currency code';

  @override
  String get currencySymbol => 'Symbol';

  @override
  String get currencyDecimals => 'Decimals';

  @override
  String get currencyPosition => 'Symbol position';

  @override
  String get currencyBefore => 'Before';

  @override
  String get currencyAfter => 'After';

  @override
  String get timeZoneLabel => 'Time zone';

  @override
  String get restaurantLanguage => 'Restaurant language';

  @override
  String get lotCodePrefix => 'Lot code prefix';

  @override
  String get historyRetention => 'Names kept in history (days)';

  @override
  String get resetPasswordMessage =>
      'Last step, and it can\'t be undone. Confirm with your administrator password.';

  @override
  String get activateDeviceLink => 'Activate this device';

  @override
  String get activateTitle => 'Device activation';

  @override
  String get activateTemporaryNote =>
      'Temporary screen. Signing in also works without it; once activated, the device appears in the administrators\' list, and they can remove it.';

  @override
  String get activationKeyLabel => 'Activation key';

  @override
  String get deviceNameLabel => 'Device name';

  @override
  String get deviceNameHint => 'Kitchen tablet';

  @override
  String get activateAction => 'Activate';

  @override
  String deviceActivated(String name) {
    return 'This device is activated: $name.';
  }

  @override
  String get forgetActivation => 'Forget this activation';

  @override
  String get errorKeyTypo =>
      'Check the key: a character is mistyped or missing.';

  @override
  String get errorKeyInvalid => 'This key isn\'t valid. Ask for a new one.';

  @override
  String errorKeyOtherRestaurant(String name) {
    return 'This key is for \"$name\", not the restaurant this app connects to.';
  }

  @override
  String get errorActivationUnavailable =>
      'This server doesn\'t accept device activations.';

  @override
  String get errorActivationFailed => 'Activation didn\'t finish. Try again.';

  @override
  String get errorDeviceRemoved =>
      'This device isn\'t recognised any more. Sign in again, or activate it again.';

  @override
  String get statusStable => 'Stable';

  @override
  String get statusLowStock => 'Low threshold';

  @override
  String get statusCritical => 'Critical';

  @override
  String get statusExpiringSoon => 'Expiring soon';

  @override
  String get statusExpired => 'Expired';

  @override
  String get lotInService => 'In service';

  @override
  String get lotNearlyUsedUp => 'Almost depleted';

  @override
  String get lotUsedUp => 'Depleted';

  @override
  String get lotDeleted => 'Deleted';

  @override
  String quantityOutOf(int n) {
    return 'of $n';
  }

  @override
  String get navInventory => 'Inventory';

  @override
  String get navHistory => 'History';

  @override
  String get stockTitle => 'Stock';

  @override
  String visibleProducts(int n) {
    return '$n Visible products';
  }

  @override
  String get searchHint => 'Search';

  @override
  String get noVisibleProduct => 'No visible product';

  @override
  String get noVisibleProductHint =>
      'The search or status filters the stock too narrowly.';

  @override
  String get resetFilters => 'Reset';

  @override
  String get productIndex => 'Product index';

  @override
  String get gaugeLabel => 'Stock breakdown by product';

  @override
  String thresholdValue(int n) {
    return 'Threshold $n';
  }

  @override
  String get statService => 'Service';

  @override
  String get statOpenLots => 'Open batches';

  @override
  String get statNextExpiry => 'Next expiration';

  @override
  String get statExpiry => 'Expiration';

  @override
  String get lotsTitle => 'Batches';

  @override
  String get editAction => 'Edit';

  @override
  String get closeAction => 'Close';

  @override
  String get noOpenLot => 'No open batch';

  @override
  String get scanLotAction => 'Scan';

  @override
  String lotLine(int quantity, int initial, String unit, String date) {
    return '$quantity/$initial $unit · Exp. $date';
  }

  @override
  String get traceTitle => 'Traceability';

  @override
  String get typeEntry => 'Entry';

  @override
  String get typeExit => 'Exit';

  @override
  String get typeLoss => 'Loss';

  @override
  String get typeDeletion => 'Deletion';

  @override
  String get typeCorrection => 'Correction';

  @override
  String get lotUnknown => 'unknown batch';

  @override
  String get systemUser => 'System';

  @override
  String get deleteCategoryTitle => 'Delete the category';

  @override
  String deleteCategoryMessage(String name) {
    return 'Delete the category “$name”?';
  }

  @override
  String get correctionTitle => 'Stock correction';

  @override
  String get productSection => 'Product';

  @override
  String get lotSection => 'Batch';

  @override
  String get productThreshold => 'Product threshold';

  @override
  String get productName => 'Product name';

  @override
  String get unitLabel => 'Unit';

  @override
  String get categoryLabel => 'Category';

  @override
  String get locationLabel => 'Location';

  @override
  String get noLocation => 'No location';

  @override
  String get remainingQuantityLabel => 'Remaining quantity';

  @override
  String get expiryLabel => 'Expiration';

  @override
  String get noteLabel => 'Note (optional)';

  @override
  String get saveCorrection => 'Save correction';

  @override
  String get deleteLotAction => 'Delete batch';

  @override
  String get deleteProductAction => 'Delete product';

  @override
  String get deleteLotTitle => 'Delete this batch?';

  @override
  String deleteLotMessage(String code) {
    return 'What is left of batch $code leaves the stock as a “deletion”. The batch stays in the history.';
  }

  @override
  String get deleteProductTitle => 'Delete this product?';

  @override
  String deleteProductMessage(String name) {
    return '“$name” will be deleted. Only a product that never had a batch can be.';
  }

  @override
  String get lotDeletedNotice => 'Batch deleted.';

  @override
  String get productDeletedNotice => 'Product deleted.';

  @override
  String get correctionSaved => 'Correction saved and logged.';

  @override
  String get noChange => 'No change to apply.';

  @override
  String get dateHint => 'dd-mm-yyyy';

  @override
  String get clearDate => 'Clear the date';

  @override
  String get errorLotExpired =>
      'Expired batch: no exit. Record a loss instead.';

  @override
  String get errorLotUsedUp => 'This batch is used up.';

  @override
  String get errorFefoEarlierLot =>
      'Exit blocked: another batch expires earlier and must go first.';

  @override
  String get errorQuantityExceedsLot => 'Quantity higher than what is left.';

  @override
  String get errorLotNotFound => 'This batch no longer exists.';

  @override
  String get errorProductHasHistory =>
      'Cannot delete: the product has a history.';

  @override
  String get errorCategoryNotEmpty => 'The category still has products.';

  @override
  String get errorSupplierInactive => 'This supplier is turned off.';

  @override
  String get errorSupplierUnknown =>
      'Create the supplier before receiving its delivery.';

  @override
  String get errorDeliveryDateFuture => 'The delivery date is in the future.';

  @override
  String get errorExpiryRequired => 'A FEFO category needs an expiry date.';

  @override
  String get errorExpiryBeforeDelivery =>
      'The expiry date is before the delivery date.';

  @override
  String get errorNothingToChange => 'No change to apply.';

  @override
  String get errorCodeTaken => 'This code is already used.';

  @override
  String get errorProductGone => 'This product no longer exists.';

  @override
  String get errorCategoryGone => 'This category no longer exists.';

  @override
  String get errorLocationGone => 'This location no longer exists.';

  @override
  String get errorSupplierHasHistory =>
      'This supplier has deliveries: turn it off instead.';

  @override
  String get errorLinesRequired => 'A delivery needs at least one line.';

  @override
  String get errorTooManyLines => 'Too many lines in this delivery.';

  @override
  String get errorSaveFailed => 'Saving failed.';

  @override
  String get errorDeleteFailed => 'Deletion failed.';

  @override
  String get allFilter => 'All';

  @override
  String get labelExpiresOn => 'Expires';

  @override
  String get labelPortions => 'Portions';

  @override
  String get labelReceivedOn => 'Received';

  @override
  String get labelToValidate => 'To validate';

  @override
  String get scanEyebrow => 'Batch reading';

  @override
  String get scanTitle => 'Scan';

  @override
  String get scanReady => 'Ready';

  @override
  String get scannerOff => 'USB scanner not connected';

  @override
  String get usbWaiting => 'Waiting for USB input';

  @override
  String get usbMode => 'USB';

  @override
  String get cameraMode => 'Camera';

  @override
  String get cameraStopped => 'Camera stopped';

  @override
  String get cameraStarting => 'Opening camera...';

  @override
  String get cameraOn => 'Camera on.';

  @override
  String get cameraUnsupported => 'Camera unavailable';

  @override
  String get cameraDenied => 'Camera access denied.';

  @override
  String get readFromPhoto => 'Read from a photo';

  @override
  String get photoQr => 'QR photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseImage => 'Choose an image';

  @override
  String get reading => 'Reading...';

  @override
  String get readingCode => 'Reading...';

  @override
  String get noQrInPhoto => 'No readable QR in the photo.';

  @override
  String get unreadableImage => 'Unreadable image.';

  @override
  String get photoUnsupported =>
      'Reading a photo isn\'t available on this device.';

  @override
  String get lotSearch => 'Batch search';

  @override
  String get lotSearchHint => 'Product, batch, category';

  @override
  String get noLotFound => 'No batch found.';

  @override
  String get openAction => 'Open';

  @override
  String get resultEyebrow => 'Result';

  @override
  String get noLotSheet => 'No batch record';

  @override
  String get scanPrompt => 'Scan a QR to display a batch';

  @override
  String get unknownQr => 'Unknown QR';

  @override
  String get qrNotInBase => 'QR not in the database';

  @override
  String get otherRestaurantEyebrow => 'Another restaurant';

  @override
  String otherRestaurantLabel(String name) {
    return 'This label belongs to “$name”.';
  }

  @override
  String get receivedShort => 'Received';

  @override
  String portionsOf(int initial) {
    return '/ $initial portions';
  }

  @override
  String get rulesOk => 'Rules compliant';

  @override
  String get lotDeletedRefusal => 'This batch was deleted.';

  @override
  String earlierLotFirst(String code, String date) {
    return 'Use this FEFO batch first. $code · $date';
  }

  @override
  String get readThisLot => 'Read that batch';

  @override
  String get portionsToRemove => 'Portions to issue';

  @override
  String get recordExit => 'Record exit';

  @override
  String get recordLoss => 'Loss';

  @override
  String get actionBlocked => 'Action blocked';

  @override
  String get productRecord => 'Record';

  @override
  String get labelAction => 'Label';

  @override
  String get exitRecorded => 'Exit recorded.';

  @override
  String get lossRecorded => 'Loss recorded.';

  @override
  String get lossTitle => 'Record a loss';

  @override
  String lossMessage(int quantity, String unit, String name, String code) {
    return '$quantity $unit of “$name” (batch $code) leave the stock as a loss.';
  }

  @override
  String get scanNext => 'Scan next';

  @override
  String get allUnderControl => 'Under control';

  @override
  String get viewAction => 'View';

  @override
  String get locationEyebrow => 'Location';

  @override
  String get readOnlySuffix => 'view only';

  @override
  String get lotsCount => 'Batches';

  @override
  String get portionsCount => 'Portions';

  @override
  String get toWatch => 'To watch';

  @override
  String expiredLotsHere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n expired batches to remove from this location.',
      one: '1 expired batch to remove from this location.',
    );
    return '$_temp0';
  }

  @override
  String get emptyLocation => 'This location is empty';

  @override
  String get emptyLocationHint =>
      'No open batch is stored here. Check that the products concerned have this location on their record.';

  @override
  String get expiredWord => 'expired';

  @override
  String get expiresToday => 'expires today';

  @override
  String expiresInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'in $n days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get printFailed => 'Printing failed.';

  @override
  String get deliveryEyebrow => 'Receipt';

  @override
  String get newReceipt => 'New receipt';

  @override
  String get supplierLabel => 'Supplier';

  @override
  String get chooseSupplier => 'Choose a supplier';

  @override
  String get supplierName => 'Supplier name';

  @override
  String get referenceLabel => 'Reference';

  @override
  String get regenerateReference => 'Regenerate the reference';

  @override
  String get deliveryDate => 'Delivery date';

  @override
  String get dateShort => 'Date';

  @override
  String get lotsShort => 'Batches';

  @override
  String get linesTitle => 'Lines';

  @override
  String lotNumber(String n) {
    return 'Batch $n';
  }

  @override
  String get newProductTag => 'New';

  @override
  String get removeLine => 'Remove the line';

  @override
  String get productFieldLabel => 'Product';

  @override
  String get chooseOrType => 'Choose or type';

  @override
  String get quantityShort => 'Qty';

  @override
  String get unitPrice => 'Unit price';

  @override
  String lastPriceHint(String price) {
    return 'last $price · tap to use';
  }

  @override
  String get thresholdShort => 'Threshold';

  @override
  String get generatedLot => 'Generated batch';

  @override
  String get expiryRequiredHint => 'Required (FEFO)';

  @override
  String get lineTotal => 'Line total';

  @override
  String get addLine => 'Add a line';

  @override
  String printQrCount(int n) {
    return 'Print $n QR';
  }

  @override
  String get exportCsv => 'CSV export';

  @override
  String get validateDelivery => 'Validate and create the batches';

  @override
  String get validating => 'Validating...';

  @override
  String get deliveryValidated => 'Delivery validated';

  @override
  String get hintSupplier => 'Select a supplier.';

  @override
  String get hintReference => 'Reference and date required.';

  @override
  String get hintLine => 'Complete a line: product, quantity, batch.';

  @override
  String lotsCreated(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n batches created. QR ready to print and scan.',
      one: '1 batch created. QR ready to print and scan.',
    );
    return '$_temp0';
  }

  @override
  String referenceReplaced(String from, String to) {
    return 'Reference $from was already taken: replaced by $to.';
  }

  @override
  String lotCodeReplaced(String from, String to) {
    return 'Code $from was already taken: replaced by $to.';
  }

  @override
  String get printQr => 'Print QR';

  @override
  String get scanFirstLot => 'Scan the 1st batch';

  @override
  String get qrLabelsTitle => 'QR labels';

  @override
  String lotsCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n batches',
      one: '1 batch',
      zero: '0 batches',
    );
    return '$_temp0';
  }

  @override
  String get copiesPerLot => 'Copies per batch';

  @override
  String get copiesHint => 'No QR per unit: only duplicate labels.';

  @override
  String get todaysDeliveries => 'Today\'s deliveries';

  @override
  String get loadDelivery => 'Load';

  @override
  String readOnlyDelivery(String date) {
    return 'Delivery recorded on $date: view and reprint only.';
  }

  @override
  String atLine(String message, String n) {
    return '$message (batch $n)';
  }

  @override
  String get csvSaved => 'CSV file saved.';

  @override
  String get csvFailed => 'Export failed.';

  @override
  String productsInPeriod(int n) {
    return '$n products in the period';
  }

  @override
  String get periodTitle => 'Period';

  @override
  String get fromLabel => 'From';

  @override
  String get toLabel => 'To';

  @override
  String get allSuppliers => 'All suppliers';

  @override
  String get allCategories => 'All categories';

  @override
  String get badPeriod => 'The start date is after the end date.';

  @override
  String get totalPurchases => 'Total purchases';

  @override
  String get receivedQuantity => 'Quantity received';

  @override
  String get productsMetric => 'Products';

  @override
  String get changedPrices => 'Changed prices';

  @override
  String get noPurchase => 'No purchase in this period';

  @override
  String get noPurchaseHint =>
      'Widen the date range, or remove the supplier and category filters.';

  @override
  String get columnSuppliers => 'Suppliers';

  @override
  String get columnTotal => 'Total';

  @override
  String otherSuppliers(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '+ $n others',
      one: '+ 1 other',
    );
    return '$_temp0';
  }

  @override
  String suppliersCount(int n) {
    return '$n suppliers';
  }

  @override
  String get bySupplierSpread => 'by supplier';

  @override
  String get totalSpent => 'Total spent';

  @override
  String atPrice(String price) {
    return 'at $price';
  }

  @override
  String get noSupplierName => 'No supplier';

  @override
  String get allPrices => 'Compare prices';

  @override
  String get priceCompare => 'Price comparison';

  @override
  String get latestPrice => 'Latest';

  @override
  String get lowestPrice => 'Lowest';

  @override
  String get highestPrice => 'Highest';

  @override
  String get noPriceHistory => 'No price recorded for this product.';

  @override
  String pricedLots(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n batches',
      one: '1 batch',
    );
    return '$_temp0';
  }

  @override
  String get inactiveSupplier => 'turned off';

  @override
  String operationsShown(int n) {
    return '$n operations shown';
  }

  @override
  String get historySubtitle => 'All deliveries, exits and stock changes.';

  @override
  String get typeLabel => 'Type';

  @override
  String get allTypes => 'All types';

  @override
  String get allProducts => 'All products';

  @override
  String get userLabel => 'User';

  @override
  String get allUsers => 'All users';

  @override
  String get searchHistory => 'Search the history';

  @override
  String get noOperation => 'No operation found';

  @override
  String get noOperationHint => 'Change the filters or the selected period.';

  @override
  String get noReason => 'No reason provided';

  @override
  String deliveryLots(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n batches',
      one: '1 batch',
    );
    return '$_temp0';
  }

  @override
  String productsInDelivery(int n) {
    return '$n products';
  }

  @override
  String quantityChange(int before, int after) {
    return '$before → $after';
  }

  @override
  String expiryChange(String before, String after) {
    return 'Expiry $before → $after';
  }

  @override
  String expiresOn(String date) {
    return 'Expires on $date';
  }

  @override
  String get loadMore => 'Load more';

  @override
  String get countBlocking => 'Blocking';

  @override
  String get countUrgent => 'Urgent';

  @override
  String get countSuggestions => 'Suggestions';

  @override
  String get allFemale => 'All';

  @override
  String get openAlertProduct => 'Open';

  @override
  String get locationsSection => 'Storage locations';

  @override
  String get locationsHint =>
      'Stick a location\'s QR on its door. The scanner shows what it holds, sorted by expiry, without allowing any change.';

  @override
  String get noLocationYet => 'No location yet.';

  @override
  String locationCounts(int products, int lots) {
    String _temp0 = intl.Intl.pluralLogic(
      products,
      locale: localeName,
      other: '$products products',
      one: '1 product',
      zero: '0 products',
    );
    String _temp1 = intl.Intl.pluralLogic(
      lots,
      locale: localeName,
      other: '$lots batches',
      one: '1 batch',
      zero: '0 batches',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get printLocationQr => 'Print the QR';

  @override
  String get editLocation => 'Edit the location';

  @override
  String get newLocation => 'New location';

  @override
  String get locationName => 'Name';

  @override
  String get locationCode => 'Code';

  @override
  String get locationNameHint => 'Fridge 2';

  @override
  String get deleteLocationTitle => 'Delete the location?';

  @override
  String deleteLocationMessage(String name) {
    return '“$name” will be deleted. Its products stay, with no location.';
  }

  @override
  String get scanToSee => 'Scan to see what is inside';

  @override
  String get locationCreated => 'Location created.';

  @override
  String get locationSaved => 'Location saved.';

  @override
  String get placeProducts => 'Put products away';

  @override
  String get notPlaced => 'Not placed';

  @override
  String get labelFormatSection => 'Label format';

  @override
  String get preset4 => '4 per page';

  @override
  String preset4Hint(String mm) {
    return 'Product name and expiry readable from the aisle. $mm mm QR.';
  }

  @override
  String get preset6 => '6 per page';

  @override
  String get preset6Hint => 'A compromise: still readable, and saves paper.';

  @override
  String get preset8 => '8 per page';

  @override
  String get preset8Hint => 'Original format. Dense, for large deliveries.';

  @override
  String get preset2 => '2 per page';

  @override
  String get preset2Hint => 'Full width. For locations and large containers.';

  @override
  String get pageMargin => 'Page margin';

  @override
  String get gutter => 'Gutter';

  @override
  String get columnsLabel => 'Columns';

  @override
  String get rowsLabel => 'Rows';

  @override
  String get labelSize => 'Label';

  @override
  String get qrSize => 'QR code';

  @override
  String get perPageLabel => 'Per page';

  @override
  String sheetCaption(int n) {
    return 'A4 · $n per page';
  }

  @override
  String get formatSaved => 'Format saved.';

  @override
  String get supportSection => 'Support access';

  @override
  String get supportHint =>
      'By default the Kovo team only sees technical health. Open access for them to look at your data for 48 hours.';

  @override
  String get supportClosed => 'Access closed.';

  @override
  String supportOpenUntil(String date) {
    return 'Access open until $date.';
  }

  @override
  String get supportReason => 'Reason (optional)';

  @override
  String get supportOpen => 'Open for 48 h';

  @override
  String get supportClose => 'Close access';

  @override
  String get auditSection => 'Audit log';

  @override
  String get auditHint =>
      'What changed on accounts, settings, devices and backups.';

  @override
  String get auditShow => 'Show the log';

  @override
  String get auditHide => 'Hide the log';

  @override
  String get auditAll => 'All actions';

  @override
  String get auditAccounts => 'Accounts';

  @override
  String get auditSettings => 'Settings';

  @override
  String get auditDevices => 'Devices';

  @override
  String get auditBackups => 'Backups';

  @override
  String get auditSupport => 'Support';

  @override
  String get auditSystem => 'System';

  @override
  String get auditEmpty => 'No entry.';

  @override
  String get auditAccountCreated => 'Account created';

  @override
  String get auditAccountDeleted => 'Account deleted';

  @override
  String get auditAccountRights => 'Rights changed';

  @override
  String get auditAccountRole => 'Role changed';

  @override
  String get auditAccountProfile => 'Profile changed';

  @override
  String get auditAccountPhoto => 'Photo removed';

  @override
  String get auditAccountRecovered => 'Admin recovered';

  @override
  String get auditAccountStatus => 'Account status changed';

  @override
  String get auditSettingsChanged => 'Settings changed';

  @override
  String get auditDeviceEnrolled => 'Device activated';

  @override
  String get auditDeviceRenamed => 'Device renamed';

  @override
  String get auditDeviceRevoked => 'Device revoked';

  @override
  String get auditBackupAccountsExport => 'Accounts exported';

  @override
  String get auditBackupAccountsRestore => 'Accounts restored';

  @override
  String get auditBackupDataExport => 'Data exported';

  @override
  String get auditBackupDataRestore => 'Data restored';

  @override
  String get auditBackupNightly => 'Nightly backup';

  @override
  String get auditSupportOpened => 'Support access opened';

  @override
  String get auditSupportClosed => 'Support access closed';

  @override
  String get auditSupportStarted => 'Support session started';

  @override
  String get auditSupportEnded => 'Support session ended';

  @override
  String get auditReset => 'Database reset';

  @override
  String get auditOwner => 'Owner account';

  @override
  String get devicesSection => 'Devices';

  @override
  String get devicesHint =>
      'Devices activated with a key. Revoking signs them out at once.';

  @override
  String get noDevice => 'No activated device.';

  @override
  String get showRevoked => 'Show revoked';

  @override
  String lastSeen(String date) {
    return 'Seen $date';
  }

  @override
  String get neverSeen => 'Never seen';

  @override
  String enrolledOn(String date) {
    return 'Activated $date';
  }

  @override
  String signedInNames(String names) {
    return 'Signed in: $names';
  }

  @override
  String revokedOn(String date, String name) {
    return 'Revoked $date by $name';
  }

  @override
  String get renameAction => 'Rename';

  @override
  String get revokeAction => 'Revoke';

  @override
  String get revokeTitle => 'Revoke the device?';

  @override
  String revokeMessage(String name) {
    return '“$name” will be signed out and must be activated again with a key.';
  }

  @override
  String get deviceNameTitle => 'Device name';

  @override
  String get cropHint =>
      'Drag the photo to frame it, pinch or use the wheel to zoom.';

  @override
  String get categoriesLabel => 'Categories';

  @override
  String get lastSignIn => 'Last sign-in on this device';

  @override
  String get forgetAction => 'Forget';

  @override
  String get todayShort => 'Today';

  @override
  String get yesterdayShort => 'Yesterday';
}
