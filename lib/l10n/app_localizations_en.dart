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
  String get errorBrandingFetchFailed => 'Unable to retrieve company name.';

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
  String get errorUserFetchFailed => 'Unable to retrieve user\'s information.';

  @override
  String get errorLogoutFailed => 'Unable to close the session.';

  @override
  String get errorTimeout => 'Server request timed out.';

  @override
  String get errorNetwork => 'Network connexion problem.';

  @override
  String get errorUnknown => 'Unknown error.';
}
