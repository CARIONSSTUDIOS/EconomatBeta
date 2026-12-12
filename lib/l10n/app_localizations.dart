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
  /// **'Ce qu\'il faut décider ou vérifier.'**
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
  /// **'Tableau de bord'**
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
  /// **'File d\'action'**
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

  /// No description provided for @zoomLabel.
  ///
  /// In fr, this message translates to:
  /// **'Zoom'**
  String get zoomLabel;

  /// No description provided for @horizontalLabel.
  ///
  /// In fr, this message translates to:
  /// **'Horizontal'**
  String get horizontalLabel;

  /// No description provided for @verticalLabel.
  ///
  /// In fr, this message translates to:
  /// **'Vertical'**
  String get verticalLabel;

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
