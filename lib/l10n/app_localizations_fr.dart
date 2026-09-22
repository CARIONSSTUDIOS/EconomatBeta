// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get signin => 'CONNEXION';

  @override
  String get signup => 'DEMANDE';

  @override
  String get password => 'MOT DE PASSSE';

  @override
  String get login => 'SE CONNECTER';

  @override
  String get name => 'NOM';

  @override
  String get requested_role => 'ROLE DEMANDE';

  @override
  String get manager => 'GESTIONNAIRE';

  @override
  String get send_request => 'ENVOYER LA DEMANDE';

  @override
  String get email => 'E-MAIL';

  @override
  String get enter_name => 'Votre nom';

  @override
  String get enter_mail => 'Entrez votre addresse e-mail';

  @override
  String get enter_password => 'Entrez votre mot de passe';

  @override
  String get brandEyebrow => 'Économat';

  @override
  String get brandSubtitle => 'Connexion au système interne';

  @override
  String get featureLots => 'Lots';

  @override
  String get featureLotsSub => 'Traçabilité';

  @override
  String get featureQr => 'QR';

  @override
  String get featureQrSub => '1 étiquette par lot physique';

  @override
  String get featureFefo => 'FEFO';

  @override
  String get featureFefoSub => 'Règles actives';

  @override
  String get errorBrandingFetchFailed =>
      'Impossible de récupérer le nom de l\'entreprise';

  @override
  String get errorEmptyFields => 'Remplis tous les champs.';

  @override
  String get errorInvalidCredentials => 'Email ou mot de passe incorrect.';

  @override
  String get errorNoToken =>
      'Le serveur n\'a pas renvoyé de jeton de connexion.';

  @override
  String errorServerUnreachable(int code) {
    return 'Serveur inaccessible (code $code).';
  }

  @override
  String get errorUserFetchFailed =>
      'Impossible de récupérer les informations de l\'utilisateur.';

  @override
  String get errorLogoutFailed => 'Impossible de fermer la session.';

  @override
  String get errorTimeout => 'Le serveur met trop de temps à répondre.';

  @override
  String get errorNetwork => 'Problème de connexion réseau.';

  @override
  String get errorUnknown => 'Erreur inconnue.';
}
