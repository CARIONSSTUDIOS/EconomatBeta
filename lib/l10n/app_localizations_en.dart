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
  String get dashboardTagline => 'What needs to be decided or verified.';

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
  String get zoomLabel => 'Zoom';

  @override
  String get horizontalLabel => 'Horizontal';

  @override
  String get verticalLabel => 'Vertical';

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
}
