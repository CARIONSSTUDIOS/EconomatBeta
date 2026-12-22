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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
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
  /// **'MOT DE PASSE'**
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
  /// **'Entrez votre adresse e-mail'**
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

  /// No description provided for @errorSessionExpired.
  ///
  /// In fr, this message translates to:
  /// **'Votre session a pris fin. Reconnectez-vous.'**
  String get errorSessionExpired;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @logout.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get logout;

  /// No description provided for @dashboardServiceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get dashboardServiceLabel;

  /// No description provided for @dashboardMorning.
  ///
  /// In fr, this message translates to:
  /// **'Matin'**
  String get dashboardMorning;

  /// No description provided for @dashboardNoon.
  ///
  /// In fr, this message translates to:
  /// **'Midi'**
  String get dashboardNoon;

  /// No description provided for @dashboardAfternoon.
  ///
  /// In fr, this message translates to:
  /// **'Après-midi'**
  String get dashboardAfternoon;

  /// No description provided for @dashboardEvening.
  ///
  /// In fr, this message translates to:
  /// **'Soir'**
  String get dashboardEvening;

  /// No description provided for @dashboardTagline.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui demande une décision ou une vérification.'**
  String get dashboardTagline;

  /// No description provided for @stockCoverageLabel.
  ///
  /// In fr, this message translates to:
  /// **'Couverture stock'**
  String get stockCoverageLabel;

  /// No description provided for @accountsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get accountsLabel;

  /// No description provided for @scanModeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mode scan'**
  String get scanModeLabel;

  /// No description provided for @stockCoverageOk.
  ///
  /// In fr, this message translates to:
  /// **'Sous contrôle'**
  String get stockCoverageOk;

  /// No description provided for @stockCoverageWatch.
  ///
  /// In fr, this message translates to:
  /// **'À surveiller'**
  String get stockCoverageWatch;

  /// No description provided for @stockCoverageCritical.
  ///
  /// In fr, this message translates to:
  /// **'Critique'**
  String get stockCoverageCritical;

  /// No description provided for @accountsUpToDate.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get accountsUpToDate;

  /// No description provided for @accountsActionNeeded.
  ///
  /// In fr, this message translates to:
  /// **'Action requise'**
  String get accountsActionNeeded;

  /// No description provided for @scanAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get scanAvailable;

  /// No description provided for @scanRestricted.
  ///
  /// In fr, this message translates to:
  /// **'Restreint'**
  String get scanRestricted;

  /// No description provided for @kpiThresholdAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Alertes seuil'**
  String get kpiThresholdAlerts;

  /// No description provided for @kpiUrgent.
  ///
  /// In fr, this message translates to:
  /// **'{n} urgent(s)'**
  String kpiUrgent(int n);

  /// No description provided for @kpiTodayDeliveries.
  ///
  /// In fr, this message translates to:
  /// **'Livraisons du jour'**
  String get kpiTodayDeliveries;

  /// No description provided for @kpiBatchesCreated.
  ///
  /// In fr, this message translates to:
  /// **'{n} lot(s) créé(s)'**
  String kpiBatchesCreated(int n);

  /// No description provided for @kpiTodayOutbound.
  ///
  /// In fr, this message translates to:
  /// **'Sorties du jour'**
  String get kpiTodayOutbound;

  /// No description provided for @kpiUnitsOut.
  ///
  /// In fr, this message translates to:
  /// **'unités sorties'**
  String get kpiUnitsOut;

  /// No description provided for @operationalPriority.
  ///
  /// In fr, this message translates to:
  /// **'Priorité opérationnelle'**
  String get operationalPriority;

  /// No description provided for @remaining.
  ///
  /// In fr, this message translates to:
  /// **'Restant'**
  String get remaining;

  /// No description provided for @threshold.
  ///
  /// In fr, this message translates to:
  /// **'Seuil'**
  String get threshold;

  /// No description provided for @watchExpiredDetail.
  ///
  /// In fr, this message translates to:
  /// **'Lot {code}, expiré depuis {days} jour(s). Le niveau critique impose de traiter immédiatement.'**
  String watchExpiredDetail(String code, int days);

  /// No description provided for @watchExpiringDetail.
  ///
  /// In fr, this message translates to:
  /// **'Lot {code}, expire dans {days} jour(s).'**
  String watchExpiringDetail(String code, int days);

  /// No description provided for @watchQueue.
  ///
  /// In fr, this message translates to:
  /// **'File de surveillance'**
  String get watchQueue;

  /// No description provided for @watchQueueOpen.
  ///
  /// In fr, this message translates to:
  /// **'{n} ouvert(s)'**
  String watchQueueOpen(int n);

  /// No description provided for @watchQueueEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Rien à signaler.'**
  String get watchQueueEmpty;

  /// No description provided for @expiredProduct.
  ///
  /// In fr, this message translates to:
  /// **'Produit expiré'**
  String get expiredProduct;

  /// No description provided for @expiringSoon.
  ///
  /// In fr, this message translates to:
  /// **'Expire bientôt'**
  String get expiringSoon;

  /// No description provided for @blockingTag.
  ///
  /// In fr, this message translates to:
  /// **'BLOQUANT'**
  String get blockingTag;

  /// No description provided for @recentActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité récente'**
  String get recentActivity;

  /// No description provided for @traceability.
  ///
  /// In fr, this message translates to:
  /// **'Traçabilité'**
  String get traceability;

  /// No description provided for @noRecentActivity.
  ///
  /// In fr, this message translates to:
  /// **'Aucune activité récente.'**
  String get noRecentActivity;

  /// No description provided for @movementEntry.
  ///
  /// In fr, this message translates to:
  /// **'Entrée stock'**
  String get movementEntry;

  /// No description provided for @movementExit.
  ///
  /// In fr, this message translates to:
  /// **'Sortie enregistrée'**
  String get movementExit;

  /// No description provided for @movementLoss.
  ///
  /// In fr, this message translates to:
  /// **'Perte enregistrée'**
  String get movementLoss;

  /// No description provided for @movementDeletion.
  ///
  /// In fr, this message translates to:
  /// **'Suppression'**
  String get movementDeletion;

  /// No description provided for @movementCorrection.
  ///
  /// In fr, this message translates to:
  /// **'Correction'**
  String get movementCorrection;

  /// No description provided for @activeRules.
  ///
  /// In fr, this message translates to:
  /// **'Règles actives'**
  String get activeRules;

  /// No description provided for @noCategories.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie.'**
  String get noCategories;

  /// No description provided for @categoryModeStandard.
  ///
  /// In fr, this message translates to:
  /// **'Standard'**
  String get categoryModeStandard;

  /// No description provided for @categoryModeFefo.
  ///
  /// In fr, this message translates to:
  /// **'FEFO'**
  String get categoryModeFefo;

  /// No description provided for @navDashboard.
  ///
  /// In fr, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Livraison'**
  String get navDelivery;

  /// No description provided for @navStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get navStock;

  /// No description provided for @navScan.
  ///
  /// In fr, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// No description provided for @roleAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Administrateur'**
  String get roleAdmin;

  /// No description provided for @roleSteward.
  ///
  /// In fr, this message translates to:
  /// **'Économe'**
  String get roleSteward;

  /// No description provided for @roleCook.
  ///
  /// In fr, this message translates to:
  /// **'Cuisinier'**
  String get roleCook;

  /// No description provided for @usersManagement.
  ///
  /// In fr, this message translates to:
  /// **'Gestion des utilisateurs'**
  String get usersManagement;

  /// No description provided for @settings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get settings;

  /// No description provided for @alertsEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get alertsEyebrow;

  /// No description provided for @actionQueue.
  ///
  /// In fr, this message translates to:
  /// **'File d\'intervention'**
  String get actionQueue;

  /// No description provided for @nextAction.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine action'**
  String get nextAction;

  /// No description provided for @tabBlocking.
  ///
  /// In fr, this message translates to:
  /// **'Bloquant'**
  String get tabBlocking;

  /// No description provided for @tabUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Urgent'**
  String get tabUrgent;

  /// No description provided for @tabAttention.
  ///
  /// In fr, this message translates to:
  /// **'Attention'**
  String get tabAttention;

  /// No description provided for @kpiToWatch.
  ///
  /// In fr, this message translates to:
  /// **'À surveiller'**
  String get kpiToWatch;

  /// No description provided for @allTab.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get allTab;

  /// No description provided for @noAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Aucune alerte.'**
  String get noAlerts;

  /// No description provided for @expiryShort.
  ///
  /// In fr, this message translates to:
  /// **'Exp.'**
  String get expiryShort;

  /// No description provided for @outOfStockTag.
  ///
  /// In fr, this message translates to:
  /// **'Rupture'**
  String get outOfStockTag;

  /// No description provided for @lowStockTag.
  ///
  /// In fr, this message translates to:
  /// **'Stock faible'**
  String get lowStockTag;

  /// No description provided for @outOfStockDetail.
  ///
  /// In fr, this message translates to:
  /// **'{name} est en rupture de stock.'**
  String outOfStockDetail(String name);

  /// No description provided for @lowStockDetail.
  ///
  /// In fr, this message translates to:
  /// **'{name} : {qty} {unit} restant(s), sous le seuil minimum.'**
  String lowStockDetail(String name, int qty, String unit);

  /// No description provided for @profileEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profileEyebrow;

  /// No description provided for @changePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Changer photo'**
  String get changePhoto;

  /// No description provided for @deletePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get deletePhoto;

  /// No description provided for @cropPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Rogner la photo'**
  String get cropPhoto;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @validate.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get validate;

  /// No description provided for @role.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get role;

  /// No description provided for @status.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get status;

  /// No description provided for @rights.
  ///
  /// In fr, this message translates to:
  /// **'Droits'**
  String get rights;

  /// No description provided for @activeRights.
  ///
  /// In fr, this message translates to:
  /// **'Droits actifs'**
  String get activeRights;

  /// No description provided for @passwordSection.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get passwordSection;

  /// No description provided for @currentPassword.
  ///
  /// In fr, this message translates to:
  /// **'Actuel'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get newPassword;

  /// No description provided for @modify.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get modify;

  /// No description provided for @passwordChanged.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe modifié.'**
  String get passwordChanged;

  /// No description provided for @statusActive.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get statusActive;

  /// No description provided for @statusPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get statusPending;

  /// No description provided for @statusRejected.
  ///
  /// In fr, this message translates to:
  /// **'Rejeté'**
  String get statusRejected;

  /// No description provided for @statusDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Désactivé'**
  String get statusDisabled;

  /// No description provided for @permEditStock.
  ///
  /// In fr, this message translates to:
  /// **'Modifier stock'**
  String get permEditStock;

  /// No description provided for @permEditLots.
  ///
  /// In fr, this message translates to:
  /// **'Modifier lots'**
  String get permEditLots;

  /// No description provided for @permEditThresholds.
  ///
  /// In fr, this message translates to:
  /// **'Modifier seuils'**
  String get permEditThresholds;

  /// No description provided for @permEditExpirationDates.
  ///
  /// In fr, this message translates to:
  /// **'Modifier expirations'**
  String get permEditExpirationDates;

  /// No description provided for @permValidateDeliveries.
  ///
  /// In fr, this message translates to:
  /// **'Valider livraisons'**
  String get permValidateDeliveries;

  /// No description provided for @permManageCategories.
  ///
  /// In fr, this message translates to:
  /// **'Gérer catégories'**
  String get permManageCategories;

  /// No description provided for @permViewAllAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Voir alertes'**
  String get permViewAllAlerts;

  /// No description provided for @permManageUsers.
  ///
  /// In fr, this message translates to:
  /// **'Gérer utilisateurs'**
  String get permManageUsers;

  /// No description provided for @permApproveAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Approuver comptes'**
  String get permApproveAccounts;

  /// No description provided for @errorProfileUpdateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de mettre à jour le profil.'**
  String get errorProfileUpdateFailed;

  /// No description provided for @errorPasswordChangeFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de modifier le mot de passe. Vérifiez le mot de passe actuel.'**
  String get errorPasswordChangeFailed;

  /// No description provided for @accountsEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get accountsEyebrow;

  /// No description provided for @accountsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Accès et permissions'**
  String get accountsTitle;

  /// No description provided for @accountsCount.
  ///
  /// In fr, this message translates to:
  /// **'{n} comptes'**
  String accountsCount(int n);

  /// No description provided for @noAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte.'**
  String get noAccounts;

  /// No description provided for @closeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get closeLabel;

  /// No description provided for @approveLabel.
  ///
  /// In fr, this message translates to:
  /// **'Approuver'**
  String get approveLabel;

  /// No description provided for @refuseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get refuseLabel;

  /// No description provided for @disableLabel.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver'**
  String get disableLabel;

  /// No description provided for @enableLabel.
  ///
  /// In fr, this message translates to:
  /// **'Activer'**
  String get enableLabel;

  /// No description provided for @genericDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get genericDelete;

  /// No description provided for @customPermissions.
  ///
  /// In fr, this message translates to:
  /// **'Permissions personnalisées'**
  String get customPermissions;

  /// No description provided for @adminFullAccessNote.
  ///
  /// In fr, this message translates to:
  /// **'L\'admin conserve l\'accès complet par défaut.'**
  String get adminFullAccessNote;

  /// No description provided for @rightsCount.
  ///
  /// In fr, this message translates to:
  /// **'{n} droits'**
  String rightsCount(int n);

  /// No description provided for @refuseAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Refuser la demande ?'**
  String get refuseAccountTitle;

  /// No description provided for @refuseAccountMessage.
  ///
  /// In fr, this message translates to:
  /// **'La demande de {name} sera refusée : cette personne ne pourra pas se connecter.'**
  String refuseAccountMessage(String name);

  /// No description provided for @deleteAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le compte ?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In fr, this message translates to:
  /// **'{name} ne pourra plus se connecter et son e-mail sera libéré. Son nom reste dans l\'historique.'**
  String deleteAccountMessage(String name);

  /// No description provided for @errorAccountUpdateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de mettre à jour ce compte.'**
  String get errorAccountUpdateFailed;

  /// No description provided for @errorAccountDeleteFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de supprimer ce compte.'**
  String get errorAccountDeleteFailed;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réglages métier'**
  String get settingsTitle;

  /// No description provided for @appearanceSection.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get appearanceSection;

  /// No description provided for @themeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get themeDark;

  /// No description provided for @serverSection.
  ///
  /// In fr, this message translates to:
  /// **'Connexion serveur'**
  String get serverSection;

  /// No description provided for @serverChecking.
  ///
  /// In fr, this message translates to:
  /// **'Vérification du serveur…'**
  String get serverChecking;

  /// No description provided for @serverReachable.
  ///
  /// In fr, this message translates to:
  /// **'Serveur local visible'**
  String get serverReachable;

  /// No description provided for @serverUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Serveur injoignable'**
  String get serverUnreachable;

  /// No description provided for @serverNetworkHint.
  ///
  /// In fr, this message translates to:
  /// **'Les téléphones et postes doivent être connectés au même réseau que ce serveur.'**
  String get serverNetworkHint;

  /// No description provided for @copy.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In fr, this message translates to:
  /// **'Copié'**
  String get copied;

  /// No description provided for @serverLabel.
  ///
  /// In fr, this message translates to:
  /// **'Serveur'**
  String get serverLabel;

  /// No description provided for @serverActive.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get serverActive;

  /// No description provided for @serverDown.
  ///
  /// In fr, this message translates to:
  /// **'Injoignable'**
  String get serverDown;

  /// No description provided for @categoriesCount.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =0{0 catégorie} =1{1 catégorie} other{{n} catégories}}'**
  String categoriesCount(int n);

  /// No description provided for @supplierBook.
  ///
  /// In fr, this message translates to:
  /// **'Carnet économat'**
  String get supplierBook;

  /// No description provided for @newSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau fournisseur'**
  String get newSupplier;

  /// No description provided for @contact.
  ///
  /// In fr, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @phone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get phone;

  /// No description provided for @supplierHint.
  ///
  /// In fr, this message translates to:
  /// **'Ces informations alimentent la livraison et l\'historique.'**
  String get supplierHint;

  /// No description provided for @create.
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get create;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @supplierCreated.
  ///
  /// In fr, this message translates to:
  /// **'Fournisseur créé.'**
  String get supplierCreated;

  /// No description provided for @supplierSaved.
  ///
  /// In fr, this message translates to:
  /// **'Fournisseur enregistré.'**
  String get supplierSaved;

  /// No description provided for @localBackup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde locale'**
  String get localBackup;

  /// No description provided for @exportLabel.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get exportLabel;

  /// No description provided for @restoreLabel.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get restoreLabel;

  /// No description provided for @exportDone.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde exportée.'**
  String get exportDone;

  /// No description provided for @identitySection.
  ///
  /// In fr, this message translates to:
  /// **'Restaurant'**
  String get identitySection;

  /// No description provided for @identityHint.
  ///
  /// In fr, this message translates to:
  /// **'Ces réglages valent pour tout le restaurant. Le nom s\'affiche sur l\'écran de connexion et la barre supérieure.'**
  String get identityHint;

  /// No description provided for @dangerZone.
  ///
  /// In fr, this message translates to:
  /// **'Zone sensible'**
  String get dangerZone;

  /// No description provided for @resetDatabaseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la base'**
  String get resetDatabaseTitle;

  /// No description provided for @resetDatabaseMessage.
  ///
  /// In fr, this message translates to:
  /// **'Supprime tous les produits, lots, mouvements, livraisons, catégories, fournisseurs, emplacements et alertes, ainsi que les comptes non-admin. Les comptes administrateurs et les réglages sont conservés. Action irréversible.'**
  String get resetDatabaseMessage;

  /// No description provided for @resetConfirmHint.
  ///
  /// In fr, this message translates to:
  /// **'Tapez RESET pour confirmer'**
  String get resetConfirmHint;

  /// No description provided for @resetAction.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get resetAction;

  /// No description provided for @resetDone.
  ///
  /// In fr, this message translates to:
  /// **'Base réinitialisée.'**
  String get resetDone;

  /// No description provided for @newCategory.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get newCategory;

  /// No description provided for @categoryNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la catégorie'**
  String get categoryNameHint;

  /// No description provided for @add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get add;

  /// No description provided for @categoryCreated.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie créée.'**
  String get categoryCreated;

  /// No description provided for @activeCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie active'**
  String get activeCategory;

  /// No description provided for @managementMode.
  ///
  /// In fr, this message translates to:
  /// **'Mode de gestion'**
  String get managementMode;

  /// No description provided for @modeFefoStrict.
  ///
  /// In fr, this message translates to:
  /// **'FEFO strict'**
  String get modeFefoStrict;

  /// No description provided for @categoryThreshold.
  ///
  /// In fr, this message translates to:
  /// **'Seuil catégorie'**
  String get categoryThreshold;

  /// No description provided for @criticalLevel.
  ///
  /// In fr, this message translates to:
  /// **'Niveau critique'**
  String get criticalLevel;

  /// No description provided for @daysSuffix.
  ///
  /// In fr, this message translates to:
  /// **'j'**
  String get daysSuffix;

  /// No description provided for @expiryEnteredAtDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Expiration saisie en livraison.'**
  String get expiryEnteredAtDelivery;

  /// No description provided for @autoExpiryDays.
  ///
  /// In fr, this message translates to:
  /// **'Expiration automatique : {n} j après réception.'**
  String autoExpiryDays(int n);

  /// No description provided for @upToDate.
  ///
  /// In fr, this message translates to:
  /// **'À jour.'**
  String get upToDate;

  /// No description provided for @unsavedChanges.
  ///
  /// In fr, this message translates to:
  /// **'Modifications non enregistrées.'**
  String get unsavedChanges;

  /// No description provided for @errorDatabaseWipeFailed.
  ///
  /// In fr, this message translates to:
  /// **'La réinitialisation a échoué.'**
  String get errorDatabaseWipeFailed;

  /// No description provided for @errorCategorySaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer la catégorie.'**
  String get errorCategorySaveFailed;

  /// No description provided for @errorSupplierSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer le fournisseur.'**
  String get errorSupplierSaveFailed;

  /// No description provided for @errorNameAlreadyUsed.
  ///
  /// In fr, this message translates to:
  /// **'Ce nom est déjà utilisé.'**
  String get errorNameAlreadyUsed;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide.'**
  String get errorInvalidEmail;

  /// No description provided for @errorExportFailed.
  ///
  /// In fr, this message translates to:
  /// **'L\'export a échoué.'**
  String get errorExportFailed;

  /// No description provided for @errorAccountPending.
  ///
  /// In fr, this message translates to:
  /// **'Compte en attente d’approbation admin.'**
  String get errorAccountPending;

  /// No description provided for @errorAccountRejected.
  ///
  /// In fr, this message translates to:
  /// **'Compte refusé.'**
  String get errorAccountRejected;

  /// No description provided for @errorAccountDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Compte désactivé.'**
  String get errorAccountDisabled;

  /// No description provided for @errorTooManyAttempts.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives. Patientez une minute puis réessayez.'**
  String get errorTooManyAttempts;

  /// No description provided for @errorEmailAlreadyUsed.
  ///
  /// In fr, this message translates to:
  /// **'Un compte existe déjà avec cet e-mail.'**
  String get errorEmailAlreadyUsed;

  /// No description provided for @errorRegisterFailed.
  ///
  /// In fr, this message translates to:
  /// **'Demande non envoyée.'**
  String get errorRegisterFailed;

  /// No description provided for @errorCurrentPasswordIncorrect.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe actuel incorrect.'**
  String get errorCurrentPasswordIncorrect;

  /// No description provided for @errorPasswordTooShort.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 8 caractères.'**
  String get errorPasswordTooShort;

  /// No description provided for @requestSent.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée. Un admin doit approuver le compte.'**
  String get requestSent;

  /// No description provided for @noticeInactivity.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecté après une période d\'inactivité.'**
  String get noticeInactivity;

  /// No description provided for @noticeSessionExpired.
  ///
  /// In fr, this message translates to:
  /// **'Session expirée. Veuillez vous reconnecter.'**
  String get noticeSessionExpired;

  /// No description provided for @alertTypeCritical.
  ///
  /// In fr, this message translates to:
  /// **'Stock critique'**
  String get alertTypeCritical;

  /// No description provided for @alertTypeLowStock.
  ///
  /// In fr, this message translates to:
  /// **'Seuil bas'**
  String get alertTypeLowStock;

  /// No description provided for @alertMsgBelowCritical.
  ///
  /// In fr, this message translates to:
  /// **'{name} sous seuil critique.'**
  String alertMsgBelowCritical(String name);

  /// No description provided for @alertMsgNearThreshold.
  ///
  /// In fr, this message translates to:
  /// **'{name} proche du seuil.'**
  String alertMsgNearThreshold(String name);

  /// No description provided for @alertMsgExpired.
  ///
  /// In fr, this message translates to:
  /// **'{code} expiré, sortie bloquée.'**
  String alertMsgExpired(String code);

  /// No description provided for @alertMsgFefoFirst.
  ///
  /// In fr, this message translates to:
  /// **'Lot FEFO à utiliser en priorité.'**
  String get alertMsgFefoFirst;

  /// No description provided for @alertMsgExpiresSoon.
  ///
  /// In fr, this message translates to:
  /// **'{code} arrive bientôt à expiration.'**
  String alertMsgExpiresSoon(String code);

  /// No description provided for @alertActionBlock.
  ///
  /// In fr, this message translates to:
  /// **'Bloquer'**
  String get alertActionBlock;

  /// No description provided for @alertActionFefo.
  ///
  /// In fr, this message translates to:
  /// **'FEFO'**
  String get alertActionFefo;

  /// No description provided for @alertActionHandle.
  ///
  /// In fr, this message translates to:
  /// **'Traiter'**
  String get alertActionHandle;

  /// No description provided for @alertActionPlan.
  ///
  /// In fr, this message translates to:
  /// **'Prévoir'**
  String get alertActionPlan;

  /// No description provided for @priorityDetail.
  ///
  /// In fr, this message translates to:
  /// **'Lot {code}, expiration {date}. Le niveau critique impose une lecture immédiate du détail.'**
  String priorityDetail(String code, String date);

  /// No description provided for @toVerify.
  ///
  /// In fr, this message translates to:
  /// **'à vérifier'**
  String get toVerify;

  /// No description provided for @toConfirm.
  ///
  /// In fr, this message translates to:
  /// **'à confirmer'**
  String get toConfirm;

  /// No description provided for @ruleAutoExpiry.
  ///
  /// In fr, this message translates to:
  /// **'J+{n}'**
  String ruleAutoExpiry(int n);

  /// No description provided for @supplierDeactivated.
  ///
  /// In fr, this message translates to:
  /// **'{name} désactivé.'**
  String supplierDeactivated(String name);

  /// No description provided for @supplierReactivated.
  ///
  /// In fr, this message translates to:
  /// **'{name} réactivé.'**
  String supplierReactivated(String name);

  /// No description provided for @reactivateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Réactiver'**
  String get reactivateLabel;

  /// No description provided for @autoExpiryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Expiration auto'**
  String get autoExpiryLabel;

  /// No description provided for @connectingToServer.
  ///
  /// In fr, this message translates to:
  /// **'Connexion au serveur…'**
  String get connectingToServer;

  /// No description provided for @serverUnreachableTitle.
  ///
  /// In fr, this message translates to:
  /// **'Serveur injoignable'**
  String get serverUnreachableTitle;

  /// No description provided for @backupSensitiveNote.
  ///
  /// In fr, this message translates to:
  /// **'Les fichiers de sauvegarde contiennent des données personnelles (noms, e-mails, jamais les mots de passe) : conservez-les en lieu sûr.'**
  String get backupSensitiveNote;

  /// No description provided for @insecureConnectionNote.
  ///
  /// In fr, this message translates to:
  /// **'Connexion non chiffrée (HTTP) : les mots de passe circulent en clair sur le réseau. Passez le serveur en HTTPS.'**
  String get insecureConnectionNote;

  /// No description provided for @exportDataLabel.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les données'**
  String get exportDataLabel;

  /// No description provided for @exportAccountsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les comptes'**
  String get exportAccountsLabel;

  /// No description provided for @exportAccountsMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier des comptes contient des données personnelles. Confirmez avec votre mot de passe administrateur.'**
  String get exportAccountsMessage;

  /// No description provided for @errorIncorrectPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe incorrect.'**
  String get errorIncorrectPassword;

  /// No description provided for @dataExportDone.
  ///
  /// In fr, this message translates to:
  /// **'Données exportées.'**
  String get dataExportDone;

  /// No description provided for @accountsExportDone.
  ///
  /// In fr, this message translates to:
  /// **'Comptes exportés.'**
  String get accountsExportDone;

  /// No description provided for @errorAccountRestorePending.
  ///
  /// In fr, this message translates to:
  /// **'Votre nouveau mot de passe attend la confirmation d\'un administrateur.'**
  String get errorAccountRestorePending;

  /// No description provided for @errorRestoreAlreadyPending.
  ///
  /// In fr, this message translates to:
  /// **'Un nouveau mot de passe attend déjà la confirmation d\'un administrateur pour ce compte. Si ce n\'est pas vous, prévenez un administrateur.'**
  String get errorRestoreAlreadyPending;

  /// No description provided for @errorRestoreNotAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte n\'attend pas de nouveau mot de passe.'**
  String get errorRestoreNotAvailable;

  /// No description provided for @errorPasswordsDiffer.
  ///
  /// In fr, this message translates to:
  /// **'Les deux mots de passe sont différents.'**
  String get errorPasswordsDiffer;

  /// No description provided for @errorNotAccountsFile.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas une sauvegarde des comptes Kovo.'**
  String get errorNotAccountsFile;

  /// No description provided for @errorRestoreFailed.
  ///
  /// In fr, this message translates to:
  /// **'Restauration impossible.'**
  String get errorRestoreFailed;

  /// No description provided for @statusToRestore.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe à choisir'**
  String get statusToRestore;

  /// No description provided for @statusRestored.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe à confirmer'**
  String get statusRestored;

  /// No description provided for @restoreAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre mot de passe'**
  String get restoreAccountTitle;

  /// No description provided for @restoreAccountIntro.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte n\'a pas encore de mot de passe. Choisissez-en un : un administrateur le confirmera avec vous.'**
  String get restoreAccountIntro;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmPasswordLabel;

  /// No description provided for @saveNewPassword.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le mot de passe'**
  String get saveNewPassword;

  /// No description provided for @backToLogin.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get backToLogin;

  /// No description provided for @restorePasswordSent.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe enregistré. Un administrateur doit le confirmer avant votre première connexion.'**
  String get restorePasswordSent;

  /// No description provided for @confirmIdentityLabel.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirmIdentityLabel;

  /// No description provided for @passwordChosenAt.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe choisi le {date}. Confirmez seulement après avoir vérifié avec la personne que c\'est bien elle.'**
  String passwordChosenAt(String date);

  /// No description provided for @waitingForPasswordNote.
  ///
  /// In fr, this message translates to:
  /// **'Cette personne choisira un nouveau mot de passe à sa prochaine connexion.'**
  String get waitingForPasswordNote;

  /// No description provided for @askNewPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get askNewPasswordLabel;

  /// No description provided for @askNewPasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demander un nouveau mot de passe ?'**
  String get askNewPasswordTitle;

  /// No description provided for @askNewPasswordMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe actuel de {name} sera effacé et sa session fermée. À sa prochaine connexion, cette personne en choisira un nouveau, que vous confirmerez ici.'**
  String askNewPasswordMessage(String name);

  /// No description provided for @refuseRestoredTitle.
  ///
  /// In fr, this message translates to:
  /// **'Refuser ce mot de passe ?'**
  String get refuseRestoredTitle;

  /// No description provided for @refuseRestoredMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe choisi pour {name} sera effacé. La personne pourra en choisir un nouveau.'**
  String refuseRestoredMessage(String name);

  /// No description provided for @restoreAccountsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer les comptes'**
  String get restoreAccountsLabel;

  /// No description provided for @restoreAccountsMessage.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez avec votre mot de passe administrateur. Rien n\'est modifié avant votre accord.'**
  String get restoreAccountsMessage;

  /// No description provided for @restoreAccountsPreviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer les comptes ?'**
  String get restoreAccountsPreviewTitle;

  /// No description provided for @restoreAccountsPreview.
  ///
  /// In fr, this message translates to:
  /// **'{created} compte(s) seront créés, sans mot de passe : chaque personne en choisira un nouveau à sa connexion, puis vous le confirmerez. {kept} compte(s) déjà présents ne changent pas.'**
  String restoreAccountsPreview(int created, int kept);

  /// No description provided for @restoreAccountsInvalid.
  ///
  /// In fr, this message translates to:
  /// **'{n} ligne(s) illisible(s) seront ignorée(s).'**
  String restoreAccountsInvalid(int n);

  /// No description provided for @restoreAccountsDone.
  ///
  /// In fr, this message translates to:
  /// **'{created} compte(s) restauré(s). Chaque personne choisit un nouveau mot de passe à sa connexion ; vous le confirmez ensuite dans Comptes.'**
  String restoreAccountsDone(int created);

  /// No description provided for @nextLabel.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get nextLabel;

  /// No description provided for @restoreDataLabel.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer les données'**
  String get restoreDataLabel;

  /// No description provided for @restoreDataMessage.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez avec votre mot de passe administrateur. La restauration ne fonctionne que sur un stock vide (après RESET) ; rien n\'est modifié avant votre accord.'**
  String get restoreDataMessage;

  /// No description provided for @errorNotDataFile.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas une sauvegarde des données Kovo.'**
  String get errorNotDataFile;

  /// No description provided for @errorStockNotEmpty.
  ///
  /// In fr, this message translates to:
  /// **'La restauration ne fonctionne que sur un stock vide : faites RESET d\'abord, puis restaurez les comptes, puis les données.'**
  String get errorStockNotEmpty;

  /// No description provided for @missingPeopleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer les comptes d\'abord ?'**
  String get missingPeopleTitle;

  /// No description provided for @missingPeopleMessage.
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde mentionne {count} personne(s) qui n\'ont pas de compte ici. Restaurez d\'abord leurs comptes : leurs mouvements et livraisons resteront liés à elles. Sinon, l\'historique garde seulement leur nom.'**
  String missingPeopleMessage(int count);

  /// No description provided for @missingPeopleNames.
  ///
  /// In fr, this message translates to:
  /// **'Par exemple : {names}.'**
  String missingPeopleNames(String names);

  /// No description provided for @restoreAccountsFirst.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer les comptes d\'abord'**
  String get restoreAccountsFirst;

  /// No description provided for @restoreAnyway.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer quand même'**
  String get restoreAnyway;

  /// No description provided for @restoreDataPreviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer les données ?'**
  String get restoreDataPreviewTitle;

  /// No description provided for @restoreDataPreview.
  ///
  /// In fr, this message translates to:
  /// **'Seront restaurés : {categories} catégorie(s), {suppliers} fournisseur(s), {articles} article(s), {batches} lot(s), {movements} mouvement(s), {deliveries} livraison(s) et {locations} emplacement(s).'**
  String restoreDataPreview(
    int categories,
    int suppliers,
    int articles,
    int batches,
    int movements,
    int deliveries,
    int locations,
  );

  /// No description provided for @restoreDataSkipped.
  ///
  /// In fr, this message translates to:
  /// **'{n} ligne(s) incomplète(s) seront ignorée(s).'**
  String restoreDataSkipped(int n);

  /// No description provided for @restoreDataDone.
  ///
  /// In fr, this message translates to:
  /// **'Données restaurées.'**
  String get restoreDataDone;

  /// No description provided for @errorInsecureUrl.
  ///
  /// In fr, this message translates to:
  /// **'Adresse du serveur refusée : cette version n\'accepte que HTTPS.'**
  String get errorInsecureUrl;

  /// No description provided for @errorUpdateRequired.
  ///
  /// In fr, this message translates to:
  /// **'Mettez l\'application à jour.'**
  String get errorUpdateRequired;

  /// No description provided for @errorTermsNotAccepted.
  ///
  /// In fr, this message translates to:
  /// **'Acceptez d\'abord les conditions d\'utilisation.'**
  String get errorTermsNotAccepted;

  /// No description provided for @errorNotAllowed.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte n\'a pas le droit de faire cela.'**
  String get errorNotAllowed;

  /// No description provided for @errorNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Introuvable : il a peut-être été supprimé.'**
  String get errorNotFound;

  /// No description provided for @errorServer.
  ///
  /// In fr, this message translates to:
  /// **'Erreur du serveur. Réessayez.'**
  String get errorServer;

  /// No description provided for @errorRestaurantSuspended.
  ///
  /// In fr, this message translates to:
  /// **'Ce restaurant est suspendu.'**
  String get errorRestaurantSuspended;

  /// No description provided for @errorRestaurantClosed.
  ///
  /// In fr, this message translates to:
  /// **'Ce restaurant est fermé.'**
  String get errorRestaurantClosed;

  /// No description provided for @errorInvalidValue.
  ///
  /// In fr, this message translates to:
  /// **'Une valeur saisie n\'est pas valide.'**
  String get errorInvalidValue;

  /// No description provided for @errorValueTooLong.
  ///
  /// In fr, this message translates to:
  /// **'Un texte saisi est trop long.'**
  String get errorValueTooLong;

  /// No description provided for @errorPasswordTooWeak.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop faible : au moins 8 caractères, pas seulement des chiffres, ni trop courant, ni proche de votre nom ou e-mail.'**
  String get errorPasswordTooWeak;

  /// No description provided for @errorPhotoFormat.
  ///
  /// In fr, this message translates to:
  /// **'Seules les photos JPEG ou PNG sont acceptées.'**
  String get errorPhotoFormat;

  /// No description provided for @errorPhotoTooLarge.
  ///
  /// In fr, this message translates to:
  /// **'Cette photo est trop lourde.'**
  String get errorPhotoTooLarge;

  /// No description provided for @errorPhotoDimensions.
  ///
  /// In fr, this message translates to:
  /// **'La photo doit mesurer entre 16 et 1024 pixels de côté.'**
  String get errorPhotoDimensions;

  /// No description provided for @errorPhotoInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas une image valide.'**
  String get errorPhotoInvalid;

  /// No description provided for @errorAccountCreateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de créer ce compte.'**
  String get errorAccountCreateFailed;

  /// No description provided for @errorSelfProtected.
  ///
  /// In fr, this message translates to:
  /// **'Vous ne pouvez pas rétrograder, désactiver ou supprimer votre propre compte.'**
  String get errorSelfProtected;

  /// No description provided for @errorLastAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Il faut au moins un administrateur actif.'**
  String get errorLastAdmin;

  /// No description provided for @errorStatusTransition.
  ///
  /// In fr, this message translates to:
  /// **'Ce changement n\'est plus possible. Fermez puis rouvrez les comptes.'**
  String get errorStatusTransition;

  /// No description provided for @errorNoPasswordYet.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte n\'a pas encore de mot de passe.'**
  String get errorNoPasswordYet;

  /// No description provided for @errorSettingsSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer les réglages.'**
  String get errorSettingsSaveFailed;

  /// No description provided for @errorBackupDamaged.
  ///
  /// In fr, this message translates to:
  /// **'Fichier abîmé ou modifié : son empreinte ne correspond pas.'**
  String get errorBackupDamaged;

  /// No description provided for @errorOtherRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier vient d\'un autre restaurant.'**
  String get errorOtherRestaurant;

  /// No description provided for @errorEncryptedBackup.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est protégé par une phrase secrète : l\'application ne sait pas encore l\'ouvrir.'**
  String get errorEncryptedBackup;

  /// No description provided for @alertTypePriceChange.
  ///
  /// In fr, this message translates to:
  /// **'Prix'**
  String get alertTypePriceChange;

  /// No description provided for @tabSuggestion.
  ///
  /// In fr, this message translates to:
  /// **'Suggestion'**
  String get tabSuggestion;

  /// No description provided for @alertMsgPriceChange.
  ///
  /// In fr, this message translates to:
  /// **'Meilleur prix : {best} ({bestPrice}). Dernier achat : {latest} ({latestPrice}).'**
  String alertMsgPriceChange(
    String best,
    String bestPrice,
    String latest,
    String latestPrice,
  );

  /// No description provided for @alertActionCompare.
  ///
  /// In fr, this message translates to:
  /// **'Comparer'**
  String get alertActionCompare;

  /// No description provided for @unreadCount.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 non lue} other{{n} non lues}}'**
  String unreadCount(int n);

  /// No description provided for @markAllRead.
  ///
  /// In fr, this message translates to:
  /// **'Tout marquer comme lu'**
  String get markAllRead;

  /// No description provided for @permViewHistory.
  ///
  /// In fr, this message translates to:
  /// **'Voir l\'historique'**
  String get permViewHistory;

  /// No description provided for @permViewPrices.
  ///
  /// In fr, this message translates to:
  /// **'Voir les prix'**
  String get permViewPrices;

  /// No description provided for @termsVersionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Version {version}'**
  String termsVersionLabel(String version);

  /// No description provided for @termsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Avant de commencer'**
  String get termsTitle;

  /// No description provided for @termsProvisional.
  ///
  /// In fr, this message translates to:
  /// **'Texte provisoire, à remplacer par la version juridique avant la mise en service.'**
  String get termsProvisional;

  /// No description provided for @acceptLabel.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get acceptLabel;

  /// No description provided for @declineLabel.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get declineLabel;

  /// No description provided for @termsDeclined.
  ///
  /// In fr, this message translates to:
  /// **'Il faut accepter les conditions d\'utilisation pour utiliser l\'application.'**
  String get termsDeclined;

  /// No description provided for @termsReadAgain.
  ///
  /// In fr, this message translates to:
  /// **'Relire'**
  String get termsReadAgain;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour nécessaire'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In fr, this message translates to:
  /// **'Ce serveur demande la version {min} ou plus récente de l\'application (vous avez la {current}).'**
  String updateRequiredMessage(String min, String current);

  /// No description provided for @kpiExpiringToday.
  ///
  /// In fr, this message translates to:
  /// **'Expirent aujourd\'hui'**
  String get kpiExpiringToday;

  /// No description provided for @kpiExpiringTomorrow.
  ///
  /// In fr, this message translates to:
  /// **'{n} demain'**
  String kpiExpiringTomorrow(int n);

  /// No description provided for @kpiTodayExits.
  ///
  /// In fr, this message translates to:
  /// **'Sorties enregistrées'**
  String get kpiTodayExits;

  /// No description provided for @kpiLosses.
  ///
  /// In fr, this message translates to:
  /// **'{n} perte(s)'**
  String kpiLosses(int n);

  /// No description provided for @kpiExpiredProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits expirés'**
  String get kpiExpiredProducts;

  /// No description provided for @kpiToHandle.
  ///
  /// In fr, this message translates to:
  /// **'à traiter'**
  String get kpiToHandle;

  /// No description provided for @kpiProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get kpiProducts;

  /// No description provided for @kpiStable.
  ///
  /// In fr, this message translates to:
  /// **'{n} stable(s)'**
  String kpiStable(int n);

  /// No description provided for @newAccount.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte'**
  String get newAccount;

  /// No description provided for @newAccountNote.
  ///
  /// In fr, this message translates to:
  /// **'Sans mot de passe : la personne le choisit à sa première connexion, puis vous le confirmez ici.'**
  String get newAccountNote;

  /// No description provided for @confirmIdentityTitle.
  ///
  /// In fr, this message translates to:
  /// **'Est-ce bien cette personne ?'**
  String get confirmIdentityTitle;

  /// No description provided for @confirmIdentityMessage.
  ///
  /// In fr, this message translates to:
  /// **'Ne confirmez que si {name} vient de choisir ce mot de passe : vérifiez avec la personne, de vive voix. Celui ou celle qui l\'a choisi obtient ce compte.'**
  String confirmIdentityMessage(String name);

  /// No description provided for @confirmIdentityAdminMessage.
  ///
  /// In fr, this message translates to:
  /// **'Ne confirmez que si {name} vient de choisir ce mot de passe : vérifiez avec la personne, de vive voix. Celui ou celle qui l\'a choisi obtient un compte administrateur, avec tous les droits.'**
  String confirmIdentityAdminMessage(String name);

  /// No description provided for @lastRightNote.
  ///
  /// In fr, this message translates to:
  /// **'Ce dernier droit ne peut pas être retiré : sans aucun droit, le serveur redonne ceux du rôle. Pour bloquer l\'accès, désactivez le compte.'**
  String get lastRightNote;

  /// No description provided for @pricesImpliedNote.
  ///
  /// In fr, this message translates to:
  /// **'Valider les livraisons inclut la consultation des prix.'**
  String get pricesImpliedNote;

  /// No description provided for @exportDataMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier contient le stock, l\'historique et les noms des personnes. Confirmez avec votre mot de passe administrateur.'**
  String get exportDataMessage;

  /// No description provided for @otherRestaurantTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fichier d\'un autre restaurant'**
  String get otherRestaurantTitle;

  /// No description provided for @otherRestaurantMessage.
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde vient de « {name} ». Pour la restaurer ici, saisissez ce nom.'**
  String otherRestaurantMessage(String name);

  /// No description provided for @settingsSaved.
  ///
  /// In fr, this message translates to:
  /// **'Réglages enregistrés.'**
  String get settingsSaved;

  /// No description provided for @restaurantName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get restaurantName;

  /// No description provided for @currencyCode.
  ///
  /// In fr, this message translates to:
  /// **'Code de la devise'**
  String get currencyCode;

  /// No description provided for @currencySymbol.
  ///
  /// In fr, this message translates to:
  /// **'Symbole'**
  String get currencySymbol;

  /// No description provided for @currencyDecimals.
  ///
  /// In fr, this message translates to:
  /// **'Décimales'**
  String get currencyDecimals;

  /// No description provided for @currencyPosition.
  ///
  /// In fr, this message translates to:
  /// **'Position du symbole'**
  String get currencyPosition;

  /// No description provided for @currencyBefore.
  ///
  /// In fr, this message translates to:
  /// **'Avant'**
  String get currencyBefore;

  /// No description provided for @currencyAfter.
  ///
  /// In fr, this message translates to:
  /// **'Après'**
  String get currencyAfter;

  /// No description provided for @timeZoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fuseau horaire'**
  String get timeZoneLabel;

  /// No description provided for @restaurantLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue du restaurant'**
  String get restaurantLanguage;

  /// No description provided for @lotCodePrefix.
  ///
  /// In fr, this message translates to:
  /// **'Préfixe des codes de lot'**
  String get lotCodePrefix;

  /// No description provided for @historyRetention.
  ///
  /// In fr, this message translates to:
  /// **'Conservation des noms (jours)'**
  String get historyRetention;

  /// No description provided for @resetPasswordMessage.
  ///
  /// In fr, this message translates to:
  /// **'Dernière étape, irréversible. Confirmez avec votre mot de passe administrateur.'**
  String get resetPasswordMessage;

  /// No description provided for @activateDeviceLink.
  ///
  /// In fr, this message translates to:
  /// **'Activer cet appareil'**
  String get activateDeviceLink;

  /// No description provided for @activateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Activation de l\'appareil'**
  String get activateTitle;

  /// No description provided for @activateTemporaryNote.
  ///
  /// In fr, this message translates to:
  /// **'Écran provisoire. La connexion marche aussi sans activation ; activé, l\'appareil apparaît dans la liste des administrateurs, qui peuvent le retirer.'**
  String get activateTemporaryNote;

  /// No description provided for @activationKeyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Clé d\'activation'**
  String get activationKeyLabel;

  /// No description provided for @deviceNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'appareil'**
  String get deviceNameLabel;

  /// No description provided for @deviceNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Tablette cuisine'**
  String get deviceNameHint;

  /// No description provided for @activateAction.
  ///
  /// In fr, this message translates to:
  /// **'Activer'**
  String get activateAction;

  /// No description provided for @deviceActivated.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil est activé : {name}.'**
  String deviceActivated(String name);

  /// No description provided for @forgetActivation.
  ///
  /// In fr, this message translates to:
  /// **'Oublier l\'activation'**
  String get forgetActivation;

  /// No description provided for @errorKeyTypo.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez la clé : un caractère est mal tapé ou il en manque.'**
  String get errorKeyTypo;

  /// No description provided for @errorKeyInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Cette clé n\'est pas valide. Demandez-en une nouvelle.'**
  String get errorKeyInvalid;

  /// No description provided for @errorKeyOtherRestaurant.
  ///
  /// In fr, this message translates to:
  /// **'Cette clé est pour « {name} », pas pour le restaurant de cette application.'**
  String errorKeyOtherRestaurant(String name);

  /// No description provided for @errorActivationUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Ce serveur n\'accepte pas l\'activation d\'appareils.'**
  String get errorActivationUnavailable;

  /// No description provided for @errorActivationFailed.
  ///
  /// In fr, this message translates to:
  /// **'L\'activation n\'a pas abouti. Réessayez.'**
  String get errorActivationFailed;

  /// No description provided for @errorDeviceRemoved.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil n\'est plus reconnu. Reconnectez-vous, ou activez-le à nouveau.'**
  String get errorDeviceRemoved;

  /// No description provided for @statusStable.
  ///
  /// In fr, this message translates to:
  /// **'Stable'**
  String get statusStable;

  /// No description provided for @statusLowStock.
  ///
  /// In fr, this message translates to:
  /// **'Seuil bas'**
  String get statusLowStock;

  /// No description provided for @statusCritical.
  ///
  /// In fr, this message translates to:
  /// **'Critique'**
  String get statusCritical;

  /// No description provided for @statusExpiringSoon.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt expiré'**
  String get statusExpiringSoon;

  /// No description provided for @statusExpired.
  ///
  /// In fr, this message translates to:
  /// **'Expiré'**
  String get statusExpired;

  /// No description provided for @lotInService.
  ///
  /// In fr, this message translates to:
  /// **'En service'**
  String get lotInService;

  /// No description provided for @lotNearlyUsedUp.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt épuisé'**
  String get lotNearlyUsedUp;

  /// No description provided for @lotUsedUp.
  ///
  /// In fr, this message translates to:
  /// **'Épuisé'**
  String get lotUsedUp;

  /// No description provided for @lotDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Supprimé'**
  String get lotDeleted;

  /// No description provided for @quantityOutOf.
  ///
  /// In fr, this message translates to:
  /// **'sur {n}'**
  String quantityOutOf(int n);

  /// No description provided for @navInventory.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire'**
  String get navInventory;

  /// No description provided for @navHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get navHistory;

  /// No description provided for @stockTitle.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get stockTitle;

  /// No description provided for @visibleProducts.
  ///
  /// In fr, this message translates to:
  /// **'{n} Produits visibles'**
  String visibleProducts(int n);

  /// No description provided for @searchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get searchHint;

  /// No description provided for @noVisibleProduct.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit visible'**
  String get noVisibleProduct;

  /// No description provided for @noVisibleProductHint.
  ///
  /// In fr, this message translates to:
  /// **'La recherche ou le statut isole trop le stock.'**
  String get noVisibleProductHint;

  /// No description provided for @resetFilters.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get resetFilters;

  /// No description provided for @productIndex.
  ///
  /// In fr, this message translates to:
  /// **'Index produits'**
  String get productIndex;

  /// No description provided for @gaugeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Répartition du stock par produit'**
  String get gaugeLabel;

  /// No description provided for @thresholdValue.
  ///
  /// In fr, this message translates to:
  /// **'Seuil {n}'**
  String thresholdValue(int n);

  /// No description provided for @statService.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get statService;

  /// No description provided for @statOpenLots.
  ///
  /// In fr, this message translates to:
  /// **'Lots ouverts'**
  String get statOpenLots;

  /// No description provided for @statNextExpiry.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine expiration'**
  String get statNextExpiry;

  /// No description provided for @statExpiry.
  ///
  /// In fr, this message translates to:
  /// **'Expiration'**
  String get statExpiry;

  /// No description provided for @lotsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Lots'**
  String get lotsTitle;

  /// No description provided for @editAction.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get editAction;

  /// No description provided for @closeAction.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get closeAction;

  /// No description provided for @noOpenLot.
  ///
  /// In fr, this message translates to:
  /// **'Aucun lot ouvert'**
  String get noOpenLot;

  /// No description provided for @scanLotAction.
  ///
  /// In fr, this message translates to:
  /// **'Scanner'**
  String get scanLotAction;

  /// No description provided for @lotLine.
  ///
  /// In fr, this message translates to:
  /// **'{quantity}/{initial} {unit} · Exp. {date}'**
  String lotLine(int quantity, int initial, String unit, String date);

  /// No description provided for @traceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Traçabilité'**
  String get traceTitle;

  /// No description provided for @typeEntry.
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get typeEntry;

  /// No description provided for @typeExit.
  ///
  /// In fr, this message translates to:
  /// **'Sortie'**
  String get typeExit;

  /// No description provided for @typeLoss.
  ///
  /// In fr, this message translates to:
  /// **'Perte'**
  String get typeLoss;

  /// No description provided for @typeDeletion.
  ///
  /// In fr, this message translates to:
  /// **'Suppression'**
  String get typeDeletion;

  /// No description provided for @typeCorrection.
  ///
  /// In fr, this message translates to:
  /// **'Correction'**
  String get typeCorrection;

  /// No description provided for @lotUnknown.
  ///
  /// In fr, this message translates to:
  /// **'lot inconnu'**
  String get lotUnknown;

  /// No description provided for @systemUser.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get systemUser;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la catégorie'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategoryMessage.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la catégorie « {name} » ?'**
  String deleteCategoryMessage(String name);

  /// No description provided for @correctionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Correction stock'**
  String get correctionTitle;

  /// No description provided for @productSection.
  ///
  /// In fr, this message translates to:
  /// **'Produit'**
  String get productSection;

  /// No description provided for @lotSection.
  ///
  /// In fr, this message translates to:
  /// **'Lot'**
  String get lotSection;

  /// No description provided for @productThreshold.
  ///
  /// In fr, this message translates to:
  /// **'Seuil produit'**
  String get productThreshold;

  /// No description provided for @productName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du produit'**
  String get productName;

  /// No description provided for @unitLabel.
  ///
  /// In fr, this message translates to:
  /// **'Unité'**
  String get unitLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get categoryLabel;

  /// No description provided for @locationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Emplacement'**
  String get locationLabel;

  /// No description provided for @noLocation.
  ///
  /// In fr, this message translates to:
  /// **'Aucun emplacement'**
  String get noLocation;

  /// No description provided for @remainingQuantityLabel.
  ///
  /// In fr, this message translates to:
  /// **'Quantité restante'**
  String get remainingQuantityLabel;

  /// No description provided for @expiryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Expiration'**
  String get expiryLabel;

  /// No description provided for @noteLabel.
  ///
  /// In fr, this message translates to:
  /// **'Note (facultatif)'**
  String get noteLabel;

  /// No description provided for @saveCorrection.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer correction'**
  String get saveCorrection;

  /// No description provided for @deleteLotAction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le lot'**
  String get deleteLotAction;

  /// No description provided for @deleteProductAction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le produit'**
  String get deleteProductAction;

  /// No description provided for @deleteLotTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce lot ?'**
  String get deleteLotTitle;

  /// No description provided for @deleteLotMessage.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui reste du lot {code} sortira du stock comme « suppression ». Le lot reste dans l\'historique.'**
  String deleteLotMessage(String code);

  /// No description provided for @deleteProductTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce produit ?'**
  String get deleteProductTitle;

  /// No description provided for @deleteProductMessage.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » sera supprimé. Seul un produit qui n\'a jamais eu de lot peut l\'être.'**
  String deleteProductMessage(String name);

  /// No description provided for @lotDeletedNotice.
  ///
  /// In fr, this message translates to:
  /// **'Lot supprimé.'**
  String get lotDeletedNotice;

  /// No description provided for @productDeletedNotice.
  ///
  /// In fr, this message translates to:
  /// **'Produit supprimé.'**
  String get productDeletedNotice;

  /// No description provided for @correctionSaved.
  ///
  /// In fr, this message translates to:
  /// **'Correction enregistrée et tracée.'**
  String get correctionSaved;

  /// No description provided for @noChange.
  ///
  /// In fr, this message translates to:
  /// **'Aucune modification à appliquer.'**
  String get noChange;

  /// No description provided for @dateHint.
  ///
  /// In fr, this message translates to:
  /// **'jj-mm-aaaa'**
  String get dateHint;

  /// No description provided for @clearDate.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la date'**
  String get clearDate;

  /// No description provided for @errorLotExpired.
  ///
  /// In fr, this message translates to:
  /// **'Lot expiré : sortie interdite. Enregistrez une perte.'**
  String get errorLotExpired;

  /// No description provided for @errorLotUsedUp.
  ///
  /// In fr, this message translates to:
  /// **'Ce lot est épuisé.'**
  String get errorLotUsedUp;

  /// No description provided for @errorFefoEarlierLot.
  ///
  /// In fr, this message translates to:
  /// **'Sortie bloquée : un autre lot expire plus tôt et doit sortir en premier.'**
  String get errorFefoEarlierLot;

  /// No description provided for @errorQuantityExceedsLot.
  ///
  /// In fr, this message translates to:
  /// **'Quantité supérieure au restant.'**
  String get errorQuantityExceedsLot;

  /// No description provided for @errorLotNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Ce lot n\'existe plus.'**
  String get errorLotNotFound;

  /// No description provided for @errorProductHasHistory.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de supprimer : le produit a un historique.'**
  String get errorProductHasHistory;

  /// No description provided for @errorCategoryNotEmpty.
  ///
  /// In fr, this message translates to:
  /// **'La catégorie contient encore des produits.'**
  String get errorCategoryNotEmpty;

  /// No description provided for @errorSupplierInactive.
  ///
  /// In fr, this message translates to:
  /// **'Ce fournisseur est désactivé.'**
  String get errorSupplierInactive;

  /// No description provided for @errorSupplierUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Créez le fournisseur avant de recevoir sa livraison.'**
  String get errorSupplierUnknown;

  /// No description provided for @errorDeliveryDateFuture.
  ///
  /// In fr, this message translates to:
  /// **'La date de livraison est dans le futur.'**
  String get errorDeliveryDateFuture;

  /// No description provided for @errorExpiryRequired.
  ///
  /// In fr, this message translates to:
  /// **'Une date d\'expiration est obligatoire pour une catégorie FEFO.'**
  String get errorExpiryRequired;

  /// No description provided for @errorExpiryBeforeDelivery.
  ///
  /// In fr, this message translates to:
  /// **'L\'expiration est avant la date de livraison.'**
  String get errorExpiryBeforeDelivery;

  /// No description provided for @errorNothingToChange.
  ///
  /// In fr, this message translates to:
  /// **'Aucune modification à appliquer.'**
  String get errorNothingToChange;

  /// No description provided for @errorCodeTaken.
  ///
  /// In fr, this message translates to:
  /// **'Ce code est déjà utilisé.'**
  String get errorCodeTaken;

  /// No description provided for @errorProductGone.
  ///
  /// In fr, this message translates to:
  /// **'Ce produit n\'existe plus.'**
  String get errorProductGone;

  /// No description provided for @errorCategoryGone.
  ///
  /// In fr, this message translates to:
  /// **'Cette catégorie n\'existe plus.'**
  String get errorCategoryGone;

  /// No description provided for @errorLocationGone.
  ///
  /// In fr, this message translates to:
  /// **'Cet emplacement n\'existe plus.'**
  String get errorLocationGone;

  /// No description provided for @errorSupplierHasHistory.
  ///
  /// In fr, this message translates to:
  /// **'Ce fournisseur a des livraisons : désactivez-le.'**
  String get errorSupplierHasHistory;

  /// No description provided for @errorLinesRequired.
  ///
  /// In fr, this message translates to:
  /// **'Une livraison a besoin d\'au moins une ligne.'**
  String get errorLinesRequired;

  /// No description provided for @errorTooManyLines.
  ///
  /// In fr, this message translates to:
  /// **'Trop de lignes dans cette livraison.'**
  String get errorTooManyLines;

  /// No description provided for @errorSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'L\'enregistrement a échoué.'**
  String get errorSaveFailed;

  /// No description provided for @errorDeleteFailed.
  ///
  /// In fr, this message translates to:
  /// **'Suppression impossible.'**
  String get errorDeleteFailed;

  /// No description provided for @allFilter.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get allFilter;

  /// No description provided for @labelExpiresOn.
  ///
  /// In fr, this message translates to:
  /// **'Expire le'**
  String get labelExpiresOn;

  /// No description provided for @labelPortions.
  ///
  /// In fr, this message translates to:
  /// **'Portions'**
  String get labelPortions;

  /// No description provided for @labelReceivedOn.
  ///
  /// In fr, this message translates to:
  /// **'Reçu le'**
  String get labelReceivedOn;

  /// No description provided for @labelToValidate.
  ///
  /// In fr, this message translates to:
  /// **'À valider'**
  String get labelToValidate;

  /// No description provided for @scanEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Lecture lot'**
  String get scanEyebrow;

  /// No description provided for @scanTitle.
  ///
  /// In fr, this message translates to:
  /// **'Scan'**
  String get scanTitle;

  /// No description provided for @scanReady.
  ///
  /// In fr, this message translates to:
  /// **'Prêt'**
  String get scanReady;

  /// No description provided for @scannerOff.
  ///
  /// In fr, this message translates to:
  /// **'Scanner USB non connecté'**
  String get scannerOff;

  /// No description provided for @usbWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Entrée USB en attente'**
  String get usbWaiting;

  /// No description provided for @usbMode.
  ///
  /// In fr, this message translates to:
  /// **'USB'**
  String get usbMode;

  /// No description provided for @cameraMode.
  ///
  /// In fr, this message translates to:
  /// **'Caméra'**
  String get cameraMode;

  /// No description provided for @cameraStopped.
  ///
  /// In fr, this message translates to:
  /// **'Caméra arrêtée'**
  String get cameraStopped;

  /// No description provided for @cameraStarting.
  ///
  /// In fr, this message translates to:
  /// **'Ouverture caméra...'**
  String get cameraStarting;

  /// No description provided for @cameraOn.
  ///
  /// In fr, this message translates to:
  /// **'Caméra active.'**
  String get cameraOn;

  /// No description provided for @cameraUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Caméra indisponible'**
  String get cameraUnsupported;

  /// No description provided for @cameraDenied.
  ///
  /// In fr, this message translates to:
  /// **'Accès caméra refusé.'**
  String get cameraDenied;

  /// No description provided for @readFromPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Lire depuis une photo'**
  String get readFromPhoto;

  /// No description provided for @photoQr.
  ///
  /// In fr, this message translates to:
  /// **'Photo QR'**
  String get photoQr;

  /// No description provided for @takePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get takePhoto;

  /// No description provided for @chooseImage.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une image'**
  String get chooseImage;

  /// No description provided for @reading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture...'**
  String get reading;

  /// No description provided for @readingCode.
  ///
  /// In fr, this message translates to:
  /// **'Lecture en cours...'**
  String get readingCode;

  /// No description provided for @noQrInPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Aucun QR lisible sur la photo.'**
  String get noQrInPhoto;

  /// No description provided for @unreadableImage.
  ///
  /// In fr, this message translates to:
  /// **'Image illisible.'**
  String get unreadableImage;

  /// No description provided for @photoUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'La lecture d\'une photo n\'est pas disponible sur cet appareil.'**
  String get photoUnsupported;

  /// No description provided for @lotSearch.
  ///
  /// In fr, this message translates to:
  /// **'Recherche lot'**
  String get lotSearch;

  /// No description provided for @lotSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Produit, lot, catégorie'**
  String get lotSearchHint;

  /// No description provided for @noLotFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun lot trouvé.'**
  String get noLotFound;

  /// No description provided for @openAction.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get openAction;

  /// No description provided for @resultEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Résultat'**
  String get resultEyebrow;

  /// No description provided for @noLotSheet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune fiche lot'**
  String get noLotSheet;

  /// No description provided for @scanPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Scannez un QR pour afficher un lot'**
  String get scanPrompt;

  /// No description provided for @unknownQr.
  ///
  /// In fr, this message translates to:
  /// **'QR inconnu'**
  String get unknownQr;

  /// No description provided for @qrNotInBase.
  ///
  /// In fr, this message translates to:
  /// **'QR absent de la base'**
  String get qrNotInBase;

  /// No description provided for @otherRestaurantEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Autre restaurant'**
  String get otherRestaurantEyebrow;

  /// No description provided for @otherRestaurantLabel.
  ///
  /// In fr, this message translates to:
  /// **'Cette étiquette appartient à « {name} ».'**
  String otherRestaurantLabel(String name);

  /// No description provided for @receivedShort.
  ///
  /// In fr, this message translates to:
  /// **'Récept.'**
  String get receivedShort;

  /// No description provided for @portionsOf.
  ///
  /// In fr, this message translates to:
  /// **'/ {initial} portions'**
  String portionsOf(int initial);

  /// No description provided for @rulesOk.
  ///
  /// In fr, this message translates to:
  /// **'Règles conformes'**
  String get rulesOk;

  /// No description provided for @lotDeletedRefusal.
  ///
  /// In fr, this message translates to:
  /// **'Ce lot a été supprimé.'**
  String get lotDeletedRefusal;

  /// No description provided for @earlierLotFirst.
  ///
  /// In fr, this message translates to:
  /// **'Lot FEFO à utiliser en priorité. {code} · {date}'**
  String earlierLotFirst(String code, String date);

  /// No description provided for @readThisLot.
  ///
  /// In fr, this message translates to:
  /// **'Lire ce lot'**
  String get readThisLot;

  /// No description provided for @portionsToRemove.
  ///
  /// In fr, this message translates to:
  /// **'Portions à sortir'**
  String get portionsToRemove;

  /// No description provided for @recordExit.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer sortie'**
  String get recordExit;

  /// No description provided for @recordLoss.
  ///
  /// In fr, this message translates to:
  /// **'Perte'**
  String get recordLoss;

  /// No description provided for @actionBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Action bloquée'**
  String get actionBlocked;

  /// No description provided for @productRecord.
  ///
  /// In fr, this message translates to:
  /// **'Fiche'**
  String get productRecord;

  /// No description provided for @labelAction.
  ///
  /// In fr, this message translates to:
  /// **'Étiquette'**
  String get labelAction;

  /// No description provided for @exitRecorded.
  ///
  /// In fr, this message translates to:
  /// **'Sortie enregistrée.'**
  String get exitRecorded;

  /// No description provided for @lossRecorded.
  ///
  /// In fr, this message translates to:
  /// **'Perte enregistrée.'**
  String get lossRecorded;

  /// No description provided for @lossTitle.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer une perte'**
  String get lossTitle;

  /// No description provided for @lossMessage.
  ///
  /// In fr, this message translates to:
  /// **'{quantity} {unit} de « {name} » (lot {code}) sortent du stock comme perte.'**
  String lossMessage(int quantity, String unit, String name, String code);

  /// No description provided for @scanNext.
  ///
  /// In fr, this message translates to:
  /// **'À scanner ensuite'**
  String get scanNext;

  /// No description provided for @allUnderControl.
  ///
  /// In fr, this message translates to:
  /// **'Sous contrôle'**
  String get allUnderControl;

  /// No description provided for @viewAction.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get viewAction;

  /// No description provided for @locationEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Emplacement'**
  String get locationEyebrow;

  /// No description provided for @readOnlySuffix.
  ///
  /// In fr, this message translates to:
  /// **'consultation seule'**
  String get readOnlySuffix;

  /// No description provided for @lotsCount.
  ///
  /// In fr, this message translates to:
  /// **'Lots'**
  String get lotsCount;

  /// No description provided for @portionsCount.
  ///
  /// In fr, this message translates to:
  /// **'Portions'**
  String get portionsCount;

  /// No description provided for @toWatch.
  ///
  /// In fr, this message translates to:
  /// **'À surveiller'**
  String get toWatch;

  /// No description provided for @expiredLotsHere.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 lot expiré à sortir de cet emplacement.} other{{n} lots expirés à sortir de cet emplacement.}}'**
  String expiredLotsHere(int n);

  /// No description provided for @emptyLocation.
  ///
  /// In fr, this message translates to:
  /// **'Cet emplacement est vide'**
  String get emptyLocation;

  /// No description provided for @emptyLocationHint.
  ///
  /// In fr, this message translates to:
  /// **'Aucun lot en cours n\'y est rangé. Vérifiez que les produits concernés ont bien cet emplacement dans leur fiche.'**
  String get emptyLocationHint;

  /// No description provided for @expiredWord.
  ///
  /// In fr, this message translates to:
  /// **'expiré'**
  String get expiredWord;

  /// No description provided for @expiresToday.
  ///
  /// In fr, this message translates to:
  /// **'expire aujourd\'hui'**
  String get expiresToday;

  /// No description provided for @expiresInDays.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{dans 1 jour} other{dans {n} jours}}'**
  String expiresInDays(int n);

  /// No description provided for @printFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impression impossible.'**
  String get printFailed;

  /// No description provided for @deliveryEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'Réception'**
  String get deliveryEyebrow;

  /// No description provided for @newReceipt.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle réception'**
  String get newReceipt;

  /// No description provided for @supplierLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fournisseur'**
  String get supplierLabel;

  /// No description provided for @chooseSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un fournisseur'**
  String get chooseSupplier;

  /// No description provided for @supplierName.
  ///
  /// In fr, this message translates to:
  /// **'Nom fournisseur'**
  String get supplierName;

  /// No description provided for @referenceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Référence'**
  String get referenceLabel;

  /// No description provided for @regenerateReference.
  ///
  /// In fr, this message translates to:
  /// **'Régénérer la référence'**
  String get regenerateReference;

  /// No description provided for @deliveryDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de livraison'**
  String get deliveryDate;

  /// No description provided for @dateShort.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get dateShort;

  /// No description provided for @lotsShort.
  ///
  /// In fr, this message translates to:
  /// **'Lots'**
  String get lotsShort;

  /// No description provided for @linesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Lignes'**
  String get linesTitle;

  /// No description provided for @lotNumber.
  ///
  /// In fr, this message translates to:
  /// **'Lot {n}'**
  String lotNumber(String n);

  /// No description provided for @newProductTag.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get newProductTag;

  /// No description provided for @removeLine.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la ligne'**
  String get removeLine;

  /// No description provided for @productFieldLabel.
  ///
  /// In fr, this message translates to:
  /// **'Produit'**
  String get productFieldLabel;

  /// No description provided for @chooseOrType.
  ///
  /// In fr, this message translates to:
  /// **'Choisir ou saisir'**
  String get chooseOrType;

  /// No description provided for @quantityShort.
  ///
  /// In fr, this message translates to:
  /// **'Qté'**
  String get quantityShort;

  /// No description provided for @unitPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix unitaire'**
  String get unitPrice;

  /// No description provided for @lastPriceHint.
  ///
  /// In fr, this message translates to:
  /// **'dernier {price} · toucher pour reprendre'**
  String lastPriceHint(String price);

  /// No description provided for @thresholdShort.
  ///
  /// In fr, this message translates to:
  /// **'Seuil'**
  String get thresholdShort;

  /// No description provided for @generatedLot.
  ///
  /// In fr, this message translates to:
  /// **'Lot généré'**
  String get generatedLot;

  /// No description provided for @expiryRequiredHint.
  ///
  /// In fr, this message translates to:
  /// **'Obligatoire (FEFO)'**
  String get expiryRequiredHint;

  /// No description provided for @lineTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total ligne'**
  String get lineTotal;

  /// No description provided for @addLine.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une ligne'**
  String get addLine;

  /// No description provided for @printQrCount.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer {n} QR'**
  String printQrCount(int n);

  /// No description provided for @exportCsv.
  ///
  /// In fr, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @validateDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Valider et créer les lots'**
  String get validateDelivery;

  /// No description provided for @validating.
  ///
  /// In fr, this message translates to:
  /// **'Validation...'**
  String get validating;

  /// No description provided for @deliveryValidated.
  ///
  /// In fr, this message translates to:
  /// **'Livraison validée'**
  String get deliveryValidated;

  /// No description provided for @hintSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez un fournisseur.'**
  String get hintSupplier;

  /// No description provided for @hintReference.
  ///
  /// In fr, this message translates to:
  /// **'Référence et date requises.'**
  String get hintReference;

  /// No description provided for @hintLine.
  ///
  /// In fr, this message translates to:
  /// **'Complétez une ligne : produit, quantité, lot.'**
  String get hintLine;

  /// No description provided for @lotsCreated.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 lot créé. QR prêts pour impression et scan.} other{{n} lots créés. QR prêts pour impression et scan.}}'**
  String lotsCreated(int n);

  /// No description provided for @referenceReplaced.
  ///
  /// In fr, this message translates to:
  /// **'La référence {from} était déjà prise : remplacée par {to}.'**
  String referenceReplaced(String from, String to);

  /// No description provided for @lotCodeReplaced.
  ///
  /// In fr, this message translates to:
  /// **'Le code {from} était déjà pris : remplacé par {to}.'**
  String lotCodeReplaced(String from, String to);

  /// No description provided for @printQr.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer QR'**
  String get printQr;

  /// No description provided for @scanFirstLot.
  ///
  /// In fr, this message translates to:
  /// **'Scanner 1er lot'**
  String get scanFirstLot;

  /// No description provided for @qrLabelsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Étiquettes QR'**
  String get qrLabelsTitle;

  /// No description provided for @lotsCountLabel.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =0{0 lot} =1{1 lot} other{{n} lots}}'**
  String lotsCountLabel(int n);

  /// No description provided for @copiesPerLot.
  ///
  /// In fr, this message translates to:
  /// **'Copies par lot'**
  String get copiesPerLot;

  /// No description provided for @copiesHint.
  ///
  /// In fr, this message translates to:
  /// **'Pas de QR par unité : uniquement des duplicatas d\'étiquette.'**
  String get copiesHint;

  /// No description provided for @todaysDeliveries.
  ///
  /// In fr, this message translates to:
  /// **'Livraisons du jour'**
  String get todaysDeliveries;

  /// No description provided for @loadDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Charger'**
  String get loadDelivery;

  /// No description provided for @readOnlyDelivery.
  ///
  /// In fr, this message translates to:
  /// **'Livraison enregistrée le {date} : consultation et réimpression seulement.'**
  String readOnlyDelivery(String date);

  /// No description provided for @atLine.
  ///
  /// In fr, this message translates to:
  /// **'{message} (lot {n})'**
  String atLine(String message, String n);

  /// No description provided for @csvSaved.
  ///
  /// In fr, this message translates to:
  /// **'Fichier CSV enregistré.'**
  String get csvSaved;

  /// No description provided for @csvFailed.
  ///
  /// In fr, this message translates to:
  /// **'Export impossible.'**
  String get csvFailed;

  /// No description provided for @productsInPeriod.
  ///
  /// In fr, this message translates to:
  /// **'{n} produits sur la période'**
  String productsInPeriod(int n);

  /// No description provided for @periodTitle.
  ///
  /// In fr, this message translates to:
  /// **'Période'**
  String get periodTitle;

  /// No description provided for @fromLabel.
  ///
  /// In fr, this message translates to:
  /// **'Du'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In fr, this message translates to:
  /// **'Au'**
  String get toLabel;

  /// No description provided for @allSuppliers.
  ///
  /// In fr, this message translates to:
  /// **'Tous les fournisseurs'**
  String get allSuppliers;

  /// No description provided for @allCategories.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les catégories'**
  String get allCategories;

  /// No description provided for @badPeriod.
  ///
  /// In fr, this message translates to:
  /// **'La date de début est postérieure à la date de fin.'**
  String get badPeriod;

  /// No description provided for @totalPurchases.
  ///
  /// In fr, this message translates to:
  /// **'Total achats'**
  String get totalPurchases;

  /// No description provided for @receivedQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Quantité reçue'**
  String get receivedQuantity;

  /// No description provided for @productsMetric.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get productsMetric;

  /// No description provided for @changedPrices.
  ///
  /// In fr, this message translates to:
  /// **'Prix modifiés'**
  String get changedPrices;

  /// No description provided for @noPurchase.
  ///
  /// In fr, this message translates to:
  /// **'Aucun achat sur cette période'**
  String get noPurchase;

  /// No description provided for @noPurchaseHint.
  ///
  /// In fr, this message translates to:
  /// **'Élargissez l\'intervalle de dates, ou retirez les filtres fournisseur et catégorie.'**
  String get noPurchaseHint;

  /// No description provided for @columnSuppliers.
  ///
  /// In fr, this message translates to:
  /// **'Fournisseurs'**
  String get columnSuppliers;

  /// No description provided for @columnTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get columnTotal;

  /// No description provided for @otherSuppliers.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{+ 1 autre} other{+ {n} autres}}'**
  String otherSuppliers(int n);

  /// No description provided for @suppliersCount.
  ///
  /// In fr, this message translates to:
  /// **'{n} fournisseurs'**
  String suppliersCount(int n);

  /// No description provided for @bySupplierSpread.
  ///
  /// In fr, this message translates to:
  /// **'selon le fournisseur'**
  String get bySupplierSpread;

  /// No description provided for @totalSpent.
  ///
  /// In fr, this message translates to:
  /// **'Total dépensé'**
  String get totalSpent;

  /// No description provided for @atPrice.
  ///
  /// In fr, this message translates to:
  /// **'à {price}'**
  String atPrice(String price);

  /// No description provided for @noSupplierName.
  ///
  /// In fr, this message translates to:
  /// **'Sans fournisseur'**
  String get noSupplierName;

  /// No description provided for @allPrices.
  ///
  /// In fr, this message translates to:
  /// **'Comparer les prix'**
  String get allPrices;

  /// No description provided for @priceCompare.
  ///
  /// In fr, this message translates to:
  /// **'Comparaison des prix'**
  String get priceCompare;

  /// No description provided for @latestPrice.
  ///
  /// In fr, this message translates to:
  /// **'Dernier'**
  String get latestPrice;

  /// No description provided for @lowestPrice.
  ///
  /// In fr, this message translates to:
  /// **'Plus bas'**
  String get lowestPrice;

  /// No description provided for @highestPrice.
  ///
  /// In fr, this message translates to:
  /// **'Plus haut'**
  String get highestPrice;

  /// No description provided for @noPriceHistory.
  ///
  /// In fr, this message translates to:
  /// **'Aucun prix enregistré pour ce produit.'**
  String get noPriceHistory;

  /// No description provided for @pricedLots.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 lot} other{{n} lots}}'**
  String pricedLots(int n);

  /// No description provided for @inactiveSupplier.
  ///
  /// In fr, this message translates to:
  /// **'désactivé'**
  String get inactiveSupplier;

  /// No description provided for @operationsShown.
  ///
  /// In fr, this message translates to:
  /// **'{n} opérations affichées'**
  String operationsShown(int n);

  /// No description provided for @historySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les livraisons, sorties et modifications de stock.'**
  String get historySubtitle;

  /// No description provided for @typeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get typeLabel;

  /// No description provided for @allTypes.
  ///
  /// In fr, this message translates to:
  /// **'Tous les types'**
  String get allTypes;

  /// No description provided for @allProducts.
  ///
  /// In fr, this message translates to:
  /// **'Tous les produits'**
  String get allProducts;

  /// No description provided for @userLabel.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur'**
  String get userLabel;

  /// No description provided for @allUsers.
  ///
  /// In fr, this message translates to:
  /// **'Tous les utilisateurs'**
  String get allUsers;

  /// No description provided for @searchHistory.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher dans l\'historique'**
  String get searchHistory;

  /// No description provided for @noOperation.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération trouvée'**
  String get noOperation;

  /// No description provided for @noOperationHint.
  ///
  /// In fr, this message translates to:
  /// **'Modifiez les filtres ou la période sélectionnée.'**
  String get noOperationHint;

  /// No description provided for @noReason.
  ///
  /// In fr, this message translates to:
  /// **'Aucun motif renseigné'**
  String get noReason;

  /// No description provided for @deliveryLots.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, =1{1 lot} other{{n} lots}}'**
  String deliveryLots(int n);

  /// No description provided for @productsInDelivery.
  ///
  /// In fr, this message translates to:
  /// **'{n} produits'**
  String productsInDelivery(int n);

  /// No description provided for @quantityChange.
  ///
  /// In fr, this message translates to:
  /// **'{before} → {after}'**
  String quantityChange(int before, int after);

  /// No description provided for @expiryChange.
  ///
  /// In fr, this message translates to:
  /// **'Expiration {before} → {after}'**
  String expiryChange(String before, String after);

  /// No description provided for @expiresOn.
  ///
  /// In fr, this message translates to:
  /// **'Expire le {date}'**
  String expiresOn(String date);

  /// No description provided for @loadMore.
  ///
  /// In fr, this message translates to:
  /// **'Charger plus'**
  String get loadMore;

  /// No description provided for @countBlocking.
  ///
  /// In fr, this message translates to:
  /// **'Bloquantes'**
  String get countBlocking;

  /// No description provided for @countUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Urgentes'**
  String get countUrgent;

  /// No description provided for @countSuggestions.
  ///
  /// In fr, this message translates to:
  /// **'Suggestions'**
  String get countSuggestions;

  /// No description provided for @allFemale.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get allFemale;

  /// No description provided for @openAlertProduct.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get openAlertProduct;

  /// No description provided for @locationsSection.
  ///
  /// In fr, this message translates to:
  /// **'Emplacements de stockage'**
  String get locationsSection;

  /// No description provided for @locationsHint.
  ///
  /// In fr, this message translates to:
  /// **'Collez le QR d\'un emplacement sur sa porte. Le scanner affiche ce qu\'il contient, trié par expiration, sans permettre de modification.'**
  String get locationsHint;

  /// No description provided for @noLocationYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun emplacement pour l\'instant.'**
  String get noLocationYet;

  /// No description provided for @locationCounts.
  ///
  /// In fr, this message translates to:
  /// **'{products, plural, =0{0 produit} =1{1 produit} other{{products} produits}} · {lots, plural, =0{0 lot} =1{1 lot} other{{lots} lots}}'**
  String locationCounts(int products, int lots);

  /// No description provided for @printLocationQr.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer le QR'**
  String get printLocationQr;

  /// No description provided for @editLocation.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'emplacement'**
  String get editLocation;

  /// No description provided for @newLocation.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel emplacement'**
  String get newLocation;

  /// No description provided for @locationName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get locationName;

  /// No description provided for @locationCode.
  ///
  /// In fr, this message translates to:
  /// **'Code'**
  String get locationCode;

  /// No description provided for @locationNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Frigo 2'**
  String get locationNameHint;

  /// No description provided for @deleteLocationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l\'emplacement ?'**
  String get deleteLocationTitle;

  /// No description provided for @deleteLocationMessage.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » sera supprimé. Ses produits restent, sans emplacement.'**
  String deleteLocationMessage(String name);

  /// No description provided for @scanToSee.
  ///
  /// In fr, this message translates to:
  /// **'Scannez pour voir le contenu'**
  String get scanToSee;

  /// No description provided for @locationCreated.
  ///
  /// In fr, this message translates to:
  /// **'Emplacement créé.'**
  String get locationCreated;

  /// No description provided for @locationSaved.
  ///
  /// In fr, this message translates to:
  /// **'Emplacement enregistré.'**
  String get locationSaved;

  /// No description provided for @placeProducts.
  ///
  /// In fr, this message translates to:
  /// **'Ranger les produits'**
  String get placeProducts;

  /// No description provided for @notPlaced.
  ///
  /// In fr, this message translates to:
  /// **'Non rangé'**
  String get notPlaced;

  /// No description provided for @labelFormatSection.
  ///
  /// In fr, this message translates to:
  /// **'Format des étiquettes'**
  String get labelFormatSection;

  /// No description provided for @preset4.
  ///
  /// In fr, this message translates to:
  /// **'4 par page'**
  String get preset4;

  /// No description provided for @preset4Hint.
  ///
  /// In fr, this message translates to:
  /// **'Nom du produit et expiration lisibles depuis l\'allée. QR de {mm} mm.'**
  String preset4Hint(String mm);

  /// No description provided for @preset6.
  ///
  /// In fr, this message translates to:
  /// **'6 par page'**
  String get preset6;

  /// No description provided for @preset6Hint.
  ///
  /// In fr, this message translates to:
  /// **'Compromis : la hiérarchie reste lisible, on économise le papier.'**
  String get preset6Hint;

  /// No description provided for @preset8.
  ///
  /// In fr, this message translates to:
  /// **'8 par page'**
  String get preset8;

  /// No description provided for @preset8Hint.
  ///
  /// In fr, this message translates to:
  /// **'Format d\'origine. Dense, à réserver aux grosses réceptions.'**
  String get preset8Hint;

  /// No description provided for @preset2.
  ///
  /// In fr, this message translates to:
  /// **'2 par page'**
  String get preset2;

  /// No description provided for @preset2Hint.
  ///
  /// In fr, this message translates to:
  /// **'Pleine largeur. Pour les emplacements et les gros contenants.'**
  String get preset2Hint;

  /// No description provided for @pageMargin.
  ///
  /// In fr, this message translates to:
  /// **'Marge de page'**
  String get pageMargin;

  /// No description provided for @gutter.
  ///
  /// In fr, this message translates to:
  /// **'Gouttière'**
  String get gutter;

  /// No description provided for @columnsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Colonnes'**
  String get columnsLabel;

  /// No description provided for @rowsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rangées'**
  String get rowsLabel;

  /// No description provided for @labelSize.
  ///
  /// In fr, this message translates to:
  /// **'Étiquette'**
  String get labelSize;

  /// No description provided for @qrSize.
  ///
  /// In fr, this message translates to:
  /// **'Code QR'**
  String get qrSize;

  /// No description provided for @perPageLabel.
  ///
  /// In fr, this message translates to:
  /// **'Par page'**
  String get perPageLabel;

  /// No description provided for @sheetCaption.
  ///
  /// In fr, this message translates to:
  /// **'A4 · {n} par page'**
  String sheetCaption(int n);

  /// No description provided for @formatSaved.
  ///
  /// In fr, this message translates to:
  /// **'Format enregistré.'**
  String get formatSaved;

  /// No description provided for @supportSection.
  ///
  /// In fr, this message translates to:
  /// **'Accès du support'**
  String get supportSection;

  /// No description provided for @supportHint.
  ///
  /// In fr, this message translates to:
  /// **'Par défaut, l\'équipe Kovo ne voit que l\'état technique. Ouvrez l\'accès pour qu\'elle regarde vos données pendant 48 heures.'**
  String get supportHint;

  /// No description provided for @supportClosed.
  ///
  /// In fr, this message translates to:
  /// **'Accès fermé.'**
  String get supportClosed;

  /// No description provided for @supportOpenUntil.
  ///
  /// In fr, this message translates to:
  /// **'Accès ouvert jusqu\'au {date}.'**
  String supportOpenUntil(String date);

  /// No description provided for @supportReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif (facultatif)'**
  String get supportReason;

  /// No description provided for @supportOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir pour 48 h'**
  String get supportOpen;

  /// No description provided for @supportClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer l\'accès'**
  String get supportClose;

  /// No description provided for @auditSection.
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'audit'**
  String get auditSection;

  /// No description provided for @auditHint.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui a été changé sur les comptes, les réglages, les appareils et les sauvegardes.'**
  String get auditHint;

  /// No description provided for @auditShow.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le journal'**
  String get auditShow;

  /// No description provided for @auditHide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer le journal'**
  String get auditHide;

  /// No description provided for @auditAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les actions'**
  String get auditAll;

  /// No description provided for @auditAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get auditAccounts;

  /// No description provided for @auditSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get auditSettings;

  /// No description provided for @auditDevices.
  ///
  /// In fr, this message translates to:
  /// **'Appareils'**
  String get auditDevices;

  /// No description provided for @auditBackups.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegardes'**
  String get auditBackups;

  /// No description provided for @auditSupport.
  ///
  /// In fr, this message translates to:
  /// **'Support'**
  String get auditSupport;

  /// No description provided for @auditSystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get auditSystem;

  /// No description provided for @auditEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune entrée.'**
  String get auditEmpty;

  /// No description provided for @auditAccountCreated.
  ///
  /// In fr, this message translates to:
  /// **'Compte créé'**
  String get auditAccountCreated;

  /// No description provided for @auditAccountDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Compte supprimé'**
  String get auditAccountDeleted;

  /// No description provided for @auditAccountRights.
  ///
  /// In fr, this message translates to:
  /// **'Droits modifiés'**
  String get auditAccountRights;

  /// No description provided for @auditAccountRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle modifié'**
  String get auditAccountRole;

  /// No description provided for @auditAccountProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil modifié'**
  String get auditAccountProfile;

  /// No description provided for @auditAccountPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo retirée'**
  String get auditAccountPhoto;

  /// No description provided for @auditAccountRecovered.
  ///
  /// In fr, this message translates to:
  /// **'Admin récupéré'**
  String get auditAccountRecovered;

  /// No description provided for @auditAccountStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut du compte modifié'**
  String get auditAccountStatus;

  /// No description provided for @auditSettingsChanged.
  ///
  /// In fr, this message translates to:
  /// **'Réglages modifiés'**
  String get auditSettingsChanged;

  /// No description provided for @auditDeviceEnrolled.
  ///
  /// In fr, this message translates to:
  /// **'Appareil activé'**
  String get auditDeviceEnrolled;

  /// No description provided for @auditDeviceRenamed.
  ///
  /// In fr, this message translates to:
  /// **'Appareil renommé'**
  String get auditDeviceRenamed;

  /// No description provided for @auditDeviceRevoked.
  ///
  /// In fr, this message translates to:
  /// **'Appareil révoqué'**
  String get auditDeviceRevoked;

  /// No description provided for @auditBackupAccountsExport.
  ///
  /// In fr, this message translates to:
  /// **'Comptes exportés'**
  String get auditBackupAccountsExport;

  /// No description provided for @auditBackupAccountsRestore.
  ///
  /// In fr, this message translates to:
  /// **'Comptes restaurés'**
  String get auditBackupAccountsRestore;

  /// No description provided for @auditBackupDataExport.
  ///
  /// In fr, this message translates to:
  /// **'Données exportées'**
  String get auditBackupDataExport;

  /// No description provided for @auditBackupDataRestore.
  ///
  /// In fr, this message translates to:
  /// **'Données restaurées'**
  String get auditBackupDataRestore;

  /// No description provided for @auditBackupNightly.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde de nuit'**
  String get auditBackupNightly;

  /// No description provided for @auditSupportOpened.
  ///
  /// In fr, this message translates to:
  /// **'Accès du support ouvert'**
  String get auditSupportOpened;

  /// No description provided for @auditSupportClosed.
  ///
  /// In fr, this message translates to:
  /// **'Accès du support fermé'**
  String get auditSupportClosed;

  /// No description provided for @auditSupportStarted.
  ///
  /// In fr, this message translates to:
  /// **'Session du support commencée'**
  String get auditSupportStarted;

  /// No description provided for @auditSupportEnded.
  ///
  /// In fr, this message translates to:
  /// **'Session du support terminée'**
  String get auditSupportEnded;

  /// No description provided for @auditReset.
  ///
  /// In fr, this message translates to:
  /// **'Base réinitialisée'**
  String get auditReset;

  /// No description provided for @auditOwner.
  ///
  /// In fr, this message translates to:
  /// **'Compte propriétaire'**
  String get auditOwner;

  /// No description provided for @devicesSection.
  ///
  /// In fr, this message translates to:
  /// **'Appareils'**
  String get devicesSection;

  /// No description provided for @devicesHint.
  ///
  /// In fr, this message translates to:
  /// **'Les appareils activés avec une clé. Révoquer déconnecte aussitôt.'**
  String get devicesHint;

  /// No description provided for @noDevice.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil activé.'**
  String get noDevice;

  /// No description provided for @showRevoked.
  ///
  /// In fr, this message translates to:
  /// **'Voir les révoqués'**
  String get showRevoked;

  /// No description provided for @lastSeen.
  ///
  /// In fr, this message translates to:
  /// **'Vu le {date}'**
  String lastSeen(String date);

  /// No description provided for @neverSeen.
  ///
  /// In fr, this message translates to:
  /// **'Jamais vu'**
  String get neverSeen;

  /// No description provided for @enrolledOn.
  ///
  /// In fr, this message translates to:
  /// **'Activé le {date}'**
  String enrolledOn(String date);

  /// No description provided for @signedInNames.
  ///
  /// In fr, this message translates to:
  /// **'Connecté : {names}'**
  String signedInNames(String names);

  /// No description provided for @revokedOn.
  ///
  /// In fr, this message translates to:
  /// **'Révoqué le {date} par {name}'**
  String revokedOn(String date, String name);

  /// No description provided for @renameAction.
  ///
  /// In fr, this message translates to:
  /// **'Renommer'**
  String get renameAction;

  /// No description provided for @revokeAction.
  ///
  /// In fr, this message translates to:
  /// **'Révoquer'**
  String get revokeAction;

  /// No description provided for @revokeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Révoquer l\'appareil ?'**
  String get revokeTitle;

  /// No description provided for @revokeMessage.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » sera déconnecté et devra être activé à nouveau avec une clé.'**
  String revokeMessage(String name);

  /// No description provided for @deviceNameTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'appareil'**
  String get deviceNameTitle;

  /// No description provided for @cropHint.
  ///
  /// In fr, this message translates to:
  /// **'Faites glisser la photo pour la cadrer, pincez ou utilisez la molette pour zoomer.'**
  String get cropHint;

  /// No description provided for @categoriesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get categoriesLabel;

  /// No description provided for @lastSignIn.
  ///
  /// In fr, this message translates to:
  /// **'Dernière connexion sur cet appareil'**
  String get lastSignIn;

  /// No description provided for @forgetAction.
  ///
  /// In fr, this message translates to:
  /// **'Oublier'**
  String get forgetAction;

  /// No description provided for @todayShort.
  ///
  /// In fr, this message translates to:
  /// **'Auj.'**
  String get todayShort;

  /// No description provided for @yesterdayShort.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get yesterdayShort;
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
