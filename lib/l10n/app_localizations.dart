import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @signin.
  ///
  /// In fr, this message translates to:
  /// **'CONNEXION'**
  String get signin;

  /// No description provided for @signup.
  ///
  /// In fr, this message translates to:
  /// **'DEMANDE'**
  String get signup;

  /// No description provided for @password.
  ///
  /// In fr, this message translates to:
  /// **'MOT DE PASSSE'**
  String get password;

  /// No description provided for @login.
  ///
  /// In fr, this message translates to:
  /// **'SE CONNECTER'**
  String get login;

  /// No description provided for @name.
  ///
  /// In fr, this message translates to:
  /// **'NOM'**
  String get name;

  /// No description provided for @requested_role.
  ///
  /// In fr, this message translates to:
  /// **'ROLE DEMANDE'**
  String get requested_role;

  /// No description provided for @manager.
  ///
  /// In fr, this message translates to:
  /// **'GESTIONNAIRE'**
  String get manager;

  /// No description provided for @send_request.
  ///
  /// In fr, this message translates to:
  /// **'ENVOYER LA DEMANDE'**
  String get send_request;

  /// No description provided for @email.
  ///
  /// In fr, this message translates to:
  /// **'E-MAIL'**
  String get email;

  /// No description provided for @enter_name.
  ///
  /// In fr, this message translates to:
  /// **'Votre nom'**
  String get enter_name;

  /// No description provided for @enter_mail.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre addresse e-mail'**
  String get enter_mail;

  /// No description provided for @enter_password.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre mot de passe'**
  String get enter_password;

  /// No description provided for @brandEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Économat'**
  String get brandEyebrow;

  /// No description provided for @brandSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion au système interne'**
  String get brandSubtitle;

  /// No description provided for @featureLots.
  ///
  /// In fr, this message translates to:
  /// **'Lots'**
  String get featureLots;

  /// No description provided for @featureLotsSub.
  ///
  /// In fr, this message translates to:
  /// **'Traçabilité'**
  String get featureLotsSub;

  /// No description provided for @featureQr.
  ///
  /// In fr, this message translates to:
  /// **'QR'**
  String get featureQr;

  /// No description provided for @featureQrSub.
  ///
  /// In fr, this message translates to:
  /// **'1 étiquette par lot physique'**
  String get featureQrSub;

  /// No description provided for @featureFefo.
  ///
  /// In fr, this message translates to:
  /// **'FEFO'**
  String get featureFefo;

  /// No description provided for @featureFefoSub.
  ///
  /// In fr, this message translates to:
  /// **'Règles actives'**
  String get featureFefoSub;

  /// No description provided for @errorBrandingFetchFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de récupérer le nom de l\'entreprise'**
  String get errorBrandingFetchFailed;

  /// No description provided for @errorEmptyFields.
  ///
  /// In fr, this message translates to:
  /// **'Remplis tous les champs.'**
  String get errorEmptyFields;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In fr, this message translates to:
  /// **'Email ou mot de passe incorrect.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorNoToken.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur n\'a pas renvoyé de jeton de connexion.'**
  String get errorNoToken;

  /// No description provided for @errorServerUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Serveur inaccessible (code {code}).'**
  String errorServerUnreachable(int code);

  /// No description provided for @errorUserFetchFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de récupérer les informations de l\'utilisateur.'**
  String get errorUserFetchFailed;

  /// No description provided for @errorLogoutFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de fermer la session.'**
  String get errorLogoutFailed;

  /// No description provided for @errorTimeout.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur met trop de temps à répondre.'**
  String get errorTimeout;

  /// No description provided for @errorNetwork.
  ///
  /// In fr, this message translates to:
  /// **'Problème de connexion réseau.'**
  String get errorNetwork;

  /// No description provided for @errorUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Erreur inconnue.'**
  String get errorUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
