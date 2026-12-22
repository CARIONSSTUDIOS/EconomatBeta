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
  String get password => 'MOT DE PASSE';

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
  String get enter_mail => 'Entrez votre adresse e-mail';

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
  String get errorTimeout => 'Le serveur met trop de temps à répondre.';

  @override
  String get errorNetwork => 'Problème de connexion réseau.';

  @override
  String get errorUnknown => 'Erreur inconnue.';

  @override
  String get errorSessionExpired =>
      'Votre session a pris fin. Reconnectez-vous.';

  @override
  String get retry => 'Réessayer';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get dashboardServiceLabel => 'Service';

  @override
  String get dashboardMorning => 'Matin';

  @override
  String get dashboardNoon => 'Midi';

  @override
  String get dashboardAfternoon => 'Après-midi';

  @override
  String get dashboardEvening => 'Soir';

  @override
  String get dashboardTagline =>
      'Ce qui demande une décision ou une vérification.';

  @override
  String get stockCoverageLabel => 'Couverture stock';

  @override
  String get accountsLabel => 'Comptes';

  @override
  String get scanModeLabel => 'Mode scan';

  @override
  String get stockCoverageOk => 'Sous contrôle';

  @override
  String get stockCoverageWatch => 'À surveiller';

  @override
  String get stockCoverageCritical => 'Critique';

  @override
  String get accountsUpToDate => 'À jour';

  @override
  String get accountsActionNeeded => 'Action requise';

  @override
  String get scanAvailable => 'Disponible';

  @override
  String get scanRestricted => 'Restreint';

  @override
  String get kpiThresholdAlerts => 'Alertes seuil';

  @override
  String kpiUrgent(int n) {
    return '$n urgent(s)';
  }

  @override
  String get kpiTodayDeliveries => 'Livraisons du jour';

  @override
  String kpiBatchesCreated(int n) {
    return '$n lot(s) créé(s)';
  }

  @override
  String get kpiTodayOutbound => 'Sorties du jour';

  @override
  String get kpiUnitsOut => 'unités sorties';

  @override
  String get operationalPriority => 'Priorité opérationnelle';

  @override
  String get remaining => 'Restant';

  @override
  String get threshold => 'Seuil';

  @override
  String watchExpiredDetail(String code, int days) {
    return 'Lot $code, expiré depuis $days jour(s). Le niveau critique impose de traiter immédiatement.';
  }

  @override
  String watchExpiringDetail(String code, int days) {
    return 'Lot $code, expire dans $days jour(s).';
  }

  @override
  String get watchQueue => 'File de surveillance';

  @override
  String watchQueueOpen(int n) {
    return '$n ouvert(s)';
  }

  @override
  String get watchQueueEmpty => 'Rien à signaler.';

  @override
  String get expiredProduct => 'Produit expiré';

  @override
  String get expiringSoon => 'Expire bientôt';

  @override
  String get blockingTag => 'BLOQUANT';

  @override
  String get recentActivity => 'Activité récente';

  @override
  String get traceability => 'Traçabilité';

  @override
  String get noRecentActivity => 'Aucune activité récente.';

  @override
  String get movementEntry => 'Entrée stock';

  @override
  String get movementExit => 'Sortie enregistrée';

  @override
  String get movementLoss => 'Perte enregistrée';

  @override
  String get movementDeletion => 'Suppression';

  @override
  String get movementCorrection => 'Correction';

  @override
  String get activeRules => 'Règles actives';

  @override
  String get noCategories => 'Aucune catégorie.';

  @override
  String get categoryModeStandard => 'Standard';

  @override
  String get categoryModeFefo => 'FEFO';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navDelivery => 'Livraison';

  @override
  String get navStock => 'Stock';

  @override
  String get navScan => 'Scan';

  @override
  String get roleAdmin => 'Administrateur';

  @override
  String get roleSteward => 'Économe';

  @override
  String get roleCook => 'Cuisinier';

  @override
  String get usersManagement => 'Gestion des utilisateurs';

  @override
  String get settings => 'Paramètres';

  @override
  String get alertsEyebrow => 'Alertes';

  @override
  String get actionQueue => 'File d\'intervention';

  @override
  String get nextAction => 'Prochaine action';

  @override
  String get tabBlocking => 'Bloquant';

  @override
  String get tabUrgent => 'Urgent';

  @override
  String get tabAttention => 'Attention';

  @override
  String get kpiToWatch => 'À surveiller';

  @override
  String get allTab => 'Tout';

  @override
  String get noAlerts => 'Aucune alerte.';

  @override
  String get expiryShort => 'Exp.';

  @override
  String get outOfStockTag => 'Rupture';

  @override
  String get lowStockTag => 'Stock faible';

  @override
  String outOfStockDetail(String name) {
    return '$name est en rupture de stock.';
  }

  @override
  String lowStockDetail(String name, int qty, String unit) {
    return '$name : $qty $unit restant(s), sous le seuil minimum.';
  }

  @override
  String get profileEyebrow => 'Profil';

  @override
  String get changePhoto => 'Changer photo';

  @override
  String get deletePhoto => 'Supprimer';

  @override
  String get cropPhoto => 'Rogner la photo';

  @override
  String get cancel => 'Annuler';

  @override
  String get validate => 'Valider';

  @override
  String get role => 'Rôle';

  @override
  String get status => 'Statut';

  @override
  String get rights => 'Droits';

  @override
  String get activeRights => 'Droits actifs';

  @override
  String get passwordSection => 'Mot de passe';

  @override
  String get currentPassword => 'Actuel';

  @override
  String get newPassword => 'Nouveau';

  @override
  String get modify => 'Modifier';

  @override
  String get passwordChanged => 'Mot de passe modifié.';

  @override
  String get statusActive => 'Actif';

  @override
  String get statusPending => 'En attente';

  @override
  String get statusRejected => 'Rejeté';

  @override
  String get statusDisabled => 'Désactivé';

  @override
  String get permEditStock => 'Modifier stock';

  @override
  String get permEditLots => 'Modifier lots';

  @override
  String get permEditThresholds => 'Modifier seuils';

  @override
  String get permEditExpirationDates => 'Modifier expirations';

  @override
  String get permValidateDeliveries => 'Valider livraisons';

  @override
  String get permManageCategories => 'Gérer catégories';

  @override
  String get permViewAllAlerts => 'Voir alertes';

  @override
  String get permManageUsers => 'Gérer utilisateurs';

  @override
  String get permApproveAccounts => 'Approuver comptes';

  @override
  String get errorProfileUpdateFailed =>
      'Impossible de mettre à jour le profil.';

  @override
  String get errorPasswordChangeFailed =>
      'Impossible de modifier le mot de passe. Vérifiez le mot de passe actuel.';

  @override
  String get accountsEyebrow => 'Utilisateurs';

  @override
  String get accountsTitle => 'Accès et permissions';

  @override
  String accountsCount(int n) {
    return '$n comptes';
  }

  @override
  String get noAccounts => 'Aucun compte.';

  @override
  String get closeLabel => 'Fermer';

  @override
  String get approveLabel => 'Approuver';

  @override
  String get refuseLabel => 'Refuser';

  @override
  String get disableLabel => 'Désactiver';

  @override
  String get enableLabel => 'Activer';

  @override
  String get genericDelete => 'Supprimer';

  @override
  String get customPermissions => 'Permissions personnalisées';

  @override
  String get adminFullAccessNote =>
      'L\'admin conserve l\'accès complet par défaut.';

  @override
  String rightsCount(int n) {
    return '$n droits';
  }

  @override
  String get refuseAccountTitle => 'Refuser la demande ?';

  @override
  String refuseAccountMessage(String name) {
    return 'La demande de $name sera refusée : cette personne ne pourra pas se connecter.';
  }

  @override
  String get deleteAccountTitle => 'Supprimer le compte ?';

  @override
  String deleteAccountMessage(String name) {
    return '$name ne pourra plus se connecter et son e-mail sera libéré. Son nom reste dans l\'historique.';
  }

  @override
  String get errorAccountUpdateFailed =>
      'Impossible de mettre à jour ce compte.';

  @override
  String get errorAccountDeleteFailed => 'Impossible de supprimer ce compte.';

  @override
  String get settingsTitle => 'Réglages métier';

  @override
  String get appearanceSection => 'Apparence';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get serverSection => 'Connexion serveur';

  @override
  String get serverChecking => 'Vérification du serveur…';

  @override
  String get serverReachable => 'Serveur local visible';

  @override
  String get serverUnreachable => 'Serveur injoignable';

  @override
  String get serverNetworkHint =>
      'Les téléphones et postes doivent être connectés au même réseau que ce serveur.';

  @override
  String get copy => 'Copier';

  @override
  String get copied => 'Copié';

  @override
  String get serverLabel => 'Serveur';

  @override
  String get serverActive => 'Actif';

  @override
  String get serverDown => 'Injoignable';

  @override
  String categoriesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n catégories',
      one: '1 catégorie',
      zero: '0 catégorie',
    );
    return '$_temp0';
  }

  @override
  String get supplierBook => 'Carnet économat';

  @override
  String get newSupplier => 'Nouveau fournisseur';

  @override
  String get contact => 'Contact';

  @override
  String get phone => 'Téléphone';

  @override
  String get supplierHint =>
      'Ces informations alimentent la livraison et l\'historique.';

  @override
  String get create => 'Créer';

  @override
  String get save => 'Enregistrer';

  @override
  String get supplierCreated => 'Fournisseur créé.';

  @override
  String get supplierSaved => 'Fournisseur enregistré.';

  @override
  String get localBackup => 'Sauvegarde locale';

  @override
  String get exportLabel => 'Exporter';

  @override
  String get restoreLabel => 'Restaurer';

  @override
  String get exportDone => 'Sauvegarde exportée.';

  @override
  String get identitySection => 'Restaurant';

  @override
  String get identityHint =>
      'Ces réglages valent pour tout le restaurant. Le nom s\'affiche sur l\'écran de connexion et la barre supérieure.';

  @override
  String get dangerZone => 'Zone sensible';

  @override
  String get resetDatabaseTitle => 'Réinitialiser la base';

  @override
  String get resetDatabaseMessage =>
      'Supprime tous les produits, lots, mouvements, livraisons, catégories, fournisseurs, emplacements et alertes, ainsi que les comptes non-admin. Les comptes administrateurs et les réglages sont conservés. Action irréversible.';

  @override
  String get resetConfirmHint => 'Tapez RESET pour confirmer';

  @override
  String get resetAction => 'Réinitialiser';

  @override
  String get resetDone => 'Base réinitialisée.';

  @override
  String get newCategory => 'Nouvelle catégorie';

  @override
  String get categoryNameHint => 'Nom de la catégorie';

  @override
  String get add => 'Ajouter';

  @override
  String get categoryCreated => 'Catégorie créée.';

  @override
  String get activeCategory => 'Catégorie active';

  @override
  String get managementMode => 'Mode de gestion';

  @override
  String get modeFefoStrict => 'FEFO strict';

  @override
  String get categoryThreshold => 'Seuil catégorie';

  @override
  String get criticalLevel => 'Niveau critique';

  @override
  String get daysSuffix => 'j';

  @override
  String get expiryEnteredAtDelivery => 'Expiration saisie en livraison.';

  @override
  String autoExpiryDays(int n) {
    return 'Expiration automatique : $n j après réception.';
  }

  @override
  String get upToDate => 'À jour.';

  @override
  String get unsavedChanges => 'Modifications non enregistrées.';

  @override
  String get errorDatabaseWipeFailed => 'La réinitialisation a échoué.';

  @override
  String get errorCategorySaveFailed =>
      'Impossible d\'enregistrer la catégorie.';

  @override
  String get errorSupplierSaveFailed =>
      'Impossible d\'enregistrer le fournisseur.';

  @override
  String get errorNameAlreadyUsed => 'Ce nom est déjà utilisé.';

  @override
  String get errorInvalidEmail => 'Adresse e-mail invalide.';

  @override
  String get errorExportFailed => 'L\'export a échoué.';

  @override
  String get errorAccountPending => 'Compte en attente d’approbation admin.';

  @override
  String get errorAccountRejected => 'Compte refusé.';

  @override
  String get errorAccountDisabled => 'Compte désactivé.';

  @override
  String get errorTooManyAttempts =>
      'Trop de tentatives. Patientez une minute puis réessayez.';

  @override
  String get errorEmailAlreadyUsed => 'Un compte existe déjà avec cet e-mail.';

  @override
  String get errorRegisterFailed => 'Demande non envoyée.';

  @override
  String get errorCurrentPasswordIncorrect => 'Mot de passe actuel incorrect.';

  @override
  String get errorPasswordTooShort =>
      'Le mot de passe doit contenir au moins 8 caractères.';

  @override
  String get requestSent =>
      'Demande envoyée. Un admin doit approuver le compte.';

  @override
  String get noticeInactivity => 'Déconnecté après une période d\'inactivité.';

  @override
  String get noticeSessionExpired =>
      'Session expirée. Veuillez vous reconnecter.';

  @override
  String get alertTypeCritical => 'Stock critique';

  @override
  String get alertTypeLowStock => 'Seuil bas';

  @override
  String alertMsgBelowCritical(String name) {
    return '$name sous seuil critique.';
  }

  @override
  String alertMsgNearThreshold(String name) {
    return '$name proche du seuil.';
  }

  @override
  String alertMsgExpired(String code) {
    return '$code expiré, sortie bloquée.';
  }

  @override
  String get alertMsgFefoFirst => 'Lot FEFO à utiliser en priorité.';

  @override
  String alertMsgExpiresSoon(String code) {
    return '$code arrive bientôt à expiration.';
  }

  @override
  String get alertActionBlock => 'Bloquer';

  @override
  String get alertActionFefo => 'FEFO';

  @override
  String get alertActionHandle => 'Traiter';

  @override
  String get alertActionPlan => 'Prévoir';

  @override
  String priorityDetail(String code, String date) {
    return 'Lot $code, expiration $date. Le niveau critique impose une lecture immédiate du détail.';
  }

  @override
  String get toVerify => 'à vérifier';

  @override
  String get toConfirm => 'à confirmer';

  @override
  String ruleAutoExpiry(int n) {
    return 'J+$n';
  }

  @override
  String supplierDeactivated(String name) {
    return '$name désactivé.';
  }

  @override
  String supplierReactivated(String name) {
    return '$name réactivé.';
  }

  @override
  String get reactivateLabel => 'Réactiver';

  @override
  String get autoExpiryLabel => 'Expiration auto';

  @override
  String get connectingToServer => 'Connexion au serveur…';

  @override
  String get serverUnreachableTitle => 'Serveur injoignable';

  @override
  String get backupSensitiveNote =>
      'Les fichiers de sauvegarde contiennent des données personnelles (noms, e-mails, jamais les mots de passe) : conservez-les en lieu sûr.';

  @override
  String get insecureConnectionNote =>
      'Connexion non chiffrée (HTTP) : les mots de passe circulent en clair sur le réseau. Passez le serveur en HTTPS.';

  @override
  String get exportDataLabel => 'Exporter les données';

  @override
  String get exportAccountsLabel => 'Exporter les comptes';

  @override
  String get exportAccountsMessage =>
      'Le fichier des comptes contient des données personnelles. Confirmez avec votre mot de passe administrateur.';

  @override
  String get errorIncorrectPassword => 'Mot de passe incorrect.';

  @override
  String get dataExportDone => 'Données exportées.';

  @override
  String get accountsExportDone => 'Comptes exportés.';

  @override
  String get errorAccountRestorePending =>
      'Votre nouveau mot de passe attend la confirmation d\'un administrateur.';

  @override
  String get errorRestoreAlreadyPending =>
      'Un nouveau mot de passe attend déjà la confirmation d\'un administrateur pour ce compte. Si ce n\'est pas vous, prévenez un administrateur.';

  @override
  String get errorRestoreNotAvailable =>
      'Ce compte n\'attend pas de nouveau mot de passe.';

  @override
  String get errorPasswordsDiffer => 'Les deux mots de passe sont différents.';

  @override
  String get errorNotAccountsFile =>
      'Ce fichier n\'est pas une sauvegarde des comptes Kovo.';

  @override
  String get errorRestoreFailed => 'Restauration impossible.';

  @override
  String get statusToRestore => 'Mot de passe à choisir';

  @override
  String get statusRestored => 'Mot de passe à confirmer';

  @override
  String get restoreAccountTitle => 'Choisissez votre mot de passe';

  @override
  String get restoreAccountIntro =>
      'Ce compte n\'a pas encore de mot de passe. Choisissez-en un : un administrateur le confirmera avec vous.';

  @override
  String get confirmPasswordLabel => 'Confirmer le mot de passe';

  @override
  String get saveNewPassword => 'Enregistrer le mot de passe';

  @override
  String get backToLogin => 'Retour à la connexion';

  @override
  String get restorePasswordSent =>
      'Mot de passe enregistré. Un administrateur doit le confirmer avant votre première connexion.';

  @override
  String get confirmIdentityLabel => 'Confirmer';

  @override
  String passwordChosenAt(String date) {
    return 'Mot de passe choisi le $date. Confirmez seulement après avoir vérifié avec la personne que c\'est bien elle.';
  }

  @override
  String get waitingForPasswordNote =>
      'Cette personne choisira un nouveau mot de passe à sa prochaine connexion.';

  @override
  String get askNewPasswordLabel => 'Nouveau mot de passe';

  @override
  String get askNewPasswordTitle => 'Demander un nouveau mot de passe ?';

  @override
  String askNewPasswordMessage(String name) {
    return 'Le mot de passe actuel de $name sera effacé et sa session fermée. À sa prochaine connexion, cette personne en choisira un nouveau, que vous confirmerez ici.';
  }

  @override
  String get refuseRestoredTitle => 'Refuser ce mot de passe ?';

  @override
  String refuseRestoredMessage(String name) {
    return 'Le mot de passe choisi pour $name sera effacé. La personne pourra en choisir un nouveau.';
  }

  @override
  String get restoreAccountsLabel => 'Restaurer les comptes';

  @override
  String get restoreAccountsMessage =>
      'Confirmez avec votre mot de passe administrateur. Rien n\'est modifié avant votre accord.';

  @override
  String get restoreAccountsPreviewTitle => 'Restaurer les comptes ?';

  @override
  String restoreAccountsPreview(int created, int kept) {
    return '$created compte(s) seront créés, sans mot de passe : chaque personne en choisira un nouveau à sa connexion, puis vous le confirmerez. $kept compte(s) déjà présents ne changent pas.';
  }

  @override
  String restoreAccountsInvalid(int n) {
    return '$n ligne(s) illisible(s) seront ignorée(s).';
  }

  @override
  String restoreAccountsDone(int created) {
    return '$created compte(s) restauré(s). Chaque personne choisit un nouveau mot de passe à sa connexion ; vous le confirmez ensuite dans Comptes.';
  }

  @override
  String get nextLabel => 'Suivant';

  @override
  String get restoreDataLabel => 'Restaurer les données';

  @override
  String get restoreDataMessage =>
      'Confirmez avec votre mot de passe administrateur. La restauration ne fonctionne que sur un stock vide (après RESET) ; rien n\'est modifié avant votre accord.';

  @override
  String get errorNotDataFile =>
      'Ce fichier n\'est pas une sauvegarde des données Kovo.';

  @override
  String get errorStockNotEmpty =>
      'La restauration ne fonctionne que sur un stock vide : faites RESET d\'abord, puis restaurez les comptes, puis les données.';

  @override
  String get missingPeopleTitle => 'Restaurer les comptes d\'abord ?';

  @override
  String missingPeopleMessage(int count) {
    return 'Cette sauvegarde mentionne $count personne(s) qui n\'ont pas de compte ici. Restaurez d\'abord leurs comptes : leurs mouvements et livraisons resteront liés à elles. Sinon, l\'historique garde seulement leur nom.';
  }

  @override
  String missingPeopleNames(String names) {
    return 'Par exemple : $names.';
  }

  @override
  String get restoreAccountsFirst => 'Restaurer les comptes d\'abord';

  @override
  String get restoreAnyway => 'Restaurer quand même';

  @override
  String get restoreDataPreviewTitle => 'Restaurer les données ?';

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
    return 'Seront restaurés : $categories catégorie(s), $suppliers fournisseur(s), $articles article(s), $batches lot(s), $movements mouvement(s), $deliveries livraison(s) et $locations emplacement(s).';
  }

  @override
  String restoreDataSkipped(int n) {
    return '$n ligne(s) incomplète(s) seront ignorée(s).';
  }

  @override
  String get restoreDataDone => 'Données restaurées.';

  @override
  String get errorInsecureUrl =>
      'Adresse du serveur refusée : cette version n\'accepte que HTTPS.';

  @override
  String get errorUpdateRequired => 'Mettez l\'application à jour.';

  @override
  String get errorTermsNotAccepted =>
      'Acceptez d\'abord les conditions d\'utilisation.';

  @override
  String get errorNotAllowed => 'Votre compte n\'a pas le droit de faire cela.';

  @override
  String get errorNotFound => 'Introuvable : il a peut-être été supprimé.';

  @override
  String get errorServer => 'Erreur du serveur. Réessayez.';

  @override
  String get errorRestaurantSuspended => 'Ce restaurant est suspendu.';

  @override
  String get errorRestaurantClosed => 'Ce restaurant est fermé.';

  @override
  String get errorInvalidValue => 'Une valeur saisie n\'est pas valide.';

  @override
  String get errorValueTooLong => 'Un texte saisi est trop long.';

  @override
  String get errorPasswordTooWeak =>
      'Mot de passe trop faible : au moins 8 caractères, pas seulement des chiffres, ni trop courant, ni proche de votre nom ou e-mail.';

  @override
  String get errorPhotoFormat =>
      'Seules les photos JPEG ou PNG sont acceptées.';

  @override
  String get errorPhotoTooLarge => 'Cette photo est trop lourde.';

  @override
  String get errorPhotoDimensions =>
      'La photo doit mesurer entre 16 et 1024 pixels de côté.';

  @override
  String get errorPhotoInvalid => 'Ce fichier n\'est pas une image valide.';

  @override
  String get errorAccountCreateFailed => 'Impossible de créer ce compte.';

  @override
  String get errorSelfProtected =>
      'Vous ne pouvez pas rétrograder, désactiver ou supprimer votre propre compte.';

  @override
  String get errorLastAdmin => 'Il faut au moins un administrateur actif.';

  @override
  String get errorStatusTransition =>
      'Ce changement n\'est plus possible. Fermez puis rouvrez les comptes.';

  @override
  String get errorNoPasswordYet => 'Ce compte n\'a pas encore de mot de passe.';

  @override
  String get errorSettingsSaveFailed =>
      'Impossible d\'enregistrer les réglages.';

  @override
  String get errorBackupDamaged =>
      'Fichier abîmé ou modifié : son empreinte ne correspond pas.';

  @override
  String get errorOtherRestaurant => 'Ce fichier vient d\'un autre restaurant.';

  @override
  String get errorEncryptedBackup =>
      'Ce fichier est protégé par une phrase secrète : l\'application ne sait pas encore l\'ouvrir.';

  @override
  String get alertTypePriceChange => 'Prix';

  @override
  String get tabSuggestion => 'Suggestion';

  @override
  String alertMsgPriceChange(
    String best,
    String bestPrice,
    String latest,
    String latestPrice,
  ) {
    return 'Meilleur prix : $best ($bestPrice). Dernier achat : $latest ($latestPrice).';
  }

  @override
  String get alertActionCompare => 'Comparer';

  @override
  String unreadCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non lues',
      one: '1 non lue',
    );
    return '$_temp0';
  }

  @override
  String get markAllRead => 'Tout marquer comme lu';

  @override
  String get permViewHistory => 'Voir l\'historique';

  @override
  String get permViewPrices => 'Voir les prix';

  @override
  String termsVersionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get termsTitle => 'Avant de commencer';

  @override
  String get termsProvisional =>
      'Texte provisoire, à remplacer par la version juridique avant la mise en service.';

  @override
  String get acceptLabel => 'Accepter';

  @override
  String get declineLabel => 'Refuser';

  @override
  String get termsDeclined =>
      'Il faut accepter les conditions d\'utilisation pour utiliser l\'application.';

  @override
  String get termsReadAgain => 'Relire';

  @override
  String get updateRequiredTitle => 'Mise à jour nécessaire';

  @override
  String updateRequiredMessage(String min, String current) {
    return 'Ce serveur demande la version $min ou plus récente de l\'application (vous avez la $current).';
  }

  @override
  String get kpiExpiringToday => 'Expirent aujourd\'hui';

  @override
  String kpiExpiringTomorrow(int n) {
    return '$n demain';
  }

  @override
  String get kpiTodayExits => 'Sorties enregistrées';

  @override
  String kpiLosses(int n) {
    return '$n perte(s)';
  }

  @override
  String get kpiExpiredProducts => 'Produits expirés';

  @override
  String get kpiToHandle => 'à traiter';

  @override
  String get kpiProducts => 'Produits';

  @override
  String kpiStable(int n) {
    return '$n stable(s)';
  }

  @override
  String get newAccount => 'Nouveau compte';

  @override
  String get newAccountNote =>
      'Sans mot de passe : la personne le choisit à sa première connexion, puis vous le confirmez ici.';

  @override
  String get confirmIdentityTitle => 'Est-ce bien cette personne ?';

  @override
  String confirmIdentityMessage(String name) {
    return 'Ne confirmez que si $name vient de choisir ce mot de passe : vérifiez avec la personne, de vive voix. Celui ou celle qui l\'a choisi obtient ce compte.';
  }

  @override
  String confirmIdentityAdminMessage(String name) {
    return 'Ne confirmez que si $name vient de choisir ce mot de passe : vérifiez avec la personne, de vive voix. Celui ou celle qui l\'a choisi obtient un compte administrateur, avec tous les droits.';
  }

  @override
  String get lastRightNote =>
      'Ce dernier droit ne peut pas être retiré : sans aucun droit, le serveur redonne ceux du rôle. Pour bloquer l\'accès, désactivez le compte.';

  @override
  String get pricesImpliedNote =>
      'Valider les livraisons inclut la consultation des prix.';

  @override
  String get exportDataMessage =>
      'Le fichier contient le stock, l\'historique et les noms des personnes. Confirmez avec votre mot de passe administrateur.';

  @override
  String get otherRestaurantTitle => 'Fichier d\'un autre restaurant';

  @override
  String otherRestaurantMessage(String name) {
    return 'Cette sauvegarde vient de « $name ». Pour la restaurer ici, saisissez ce nom.';
  }

  @override
  String get settingsSaved => 'Réglages enregistrés.';

  @override
  String get restaurantName => 'Nom';

  @override
  String get currencyCode => 'Code de la devise';

  @override
  String get currencySymbol => 'Symbole';

  @override
  String get currencyDecimals => 'Décimales';

  @override
  String get currencyPosition => 'Position du symbole';

  @override
  String get currencyBefore => 'Avant';

  @override
  String get currencyAfter => 'Après';

  @override
  String get timeZoneLabel => 'Fuseau horaire';

  @override
  String get restaurantLanguage => 'Langue du restaurant';

  @override
  String get lotCodePrefix => 'Préfixe des codes de lot';

  @override
  String get historyRetention => 'Conservation des noms (jours)';

  @override
  String get resetPasswordMessage =>
      'Dernière étape, irréversible. Confirmez avec votre mot de passe administrateur.';

  @override
  String get activateDeviceLink => 'Activer cet appareil';

  @override
  String get activateTitle => 'Activation de l\'appareil';

  @override
  String get activateTemporaryNote =>
      'Écran provisoire. La connexion marche aussi sans activation ; activé, l\'appareil apparaît dans la liste des administrateurs, qui peuvent le retirer.';

  @override
  String get activationKeyLabel => 'Clé d\'activation';

  @override
  String get deviceNameLabel => 'Nom de l\'appareil';

  @override
  String get deviceNameHint => 'Tablette cuisine';

  @override
  String get activateAction => 'Activer';

  @override
  String deviceActivated(String name) {
    return 'Cet appareil est activé : $name.';
  }

  @override
  String get forgetActivation => 'Oublier l\'activation';

  @override
  String get errorKeyTypo =>
      'Vérifiez la clé : un caractère est mal tapé ou il en manque.';

  @override
  String get errorKeyInvalid =>
      'Cette clé n\'est pas valide. Demandez-en une nouvelle.';

  @override
  String errorKeyOtherRestaurant(String name) {
    return 'Cette clé est pour « $name », pas pour le restaurant de cette application.';
  }

  @override
  String get errorActivationUnavailable =>
      'Ce serveur n\'accepte pas l\'activation d\'appareils.';

  @override
  String get errorActivationFailed =>
      'L\'activation n\'a pas abouti. Réessayez.';

  @override
  String get errorDeviceRemoved =>
      'Cet appareil n\'est plus reconnu. Reconnectez-vous, ou activez-le à nouveau.';

  @override
  String get statusStable => 'Stable';

  @override
  String get statusLowStock => 'Seuil bas';

  @override
  String get statusCritical => 'Critique';

  @override
  String get statusExpiringSoon => 'Bientôt expiré';

  @override
  String get statusExpired => 'Expiré';

  @override
  String get lotInService => 'En service';

  @override
  String get lotNearlyUsedUp => 'Bientôt épuisé';

  @override
  String get lotUsedUp => 'Épuisé';

  @override
  String get lotDeleted => 'Supprimé';

  @override
  String quantityOutOf(int n) {
    return 'sur $n';
  }

  @override
  String get navInventory => 'Inventaire';

  @override
  String get navHistory => 'Historique';

  @override
  String get stockTitle => 'Stock';

  @override
  String visibleProducts(int n) {
    return '$n Produits visibles';
  }

  @override
  String get searchHint => 'Rechercher';

  @override
  String get noVisibleProduct => 'Aucun produit visible';

  @override
  String get noVisibleProductHint =>
      'La recherche ou le statut isole trop le stock.';

  @override
  String get resetFilters => 'Réinitialiser';

  @override
  String get productIndex => 'Index produits';

  @override
  String get gaugeLabel => 'Répartition du stock par produit';

  @override
  String thresholdValue(int n) {
    return 'Seuil $n';
  }

  @override
  String get statService => 'Service';

  @override
  String get statOpenLots => 'Lots ouverts';

  @override
  String get statNextExpiry => 'Prochaine expiration';

  @override
  String get statExpiry => 'Expiration';

  @override
  String get lotsTitle => 'Lots';

  @override
  String get editAction => 'Modifier';

  @override
  String get closeAction => 'Fermer';

  @override
  String get noOpenLot => 'Aucun lot ouvert';

  @override
  String get scanLotAction => 'Scanner';

  @override
  String lotLine(int quantity, int initial, String unit, String date) {
    return '$quantity/$initial $unit · Exp. $date';
  }

  @override
  String get traceTitle => 'Traçabilité';

  @override
  String get typeEntry => 'Entrée';

  @override
  String get typeExit => 'Sortie';

  @override
  String get typeLoss => 'Perte';

  @override
  String get typeDeletion => 'Suppression';

  @override
  String get typeCorrection => 'Correction';

  @override
  String get lotUnknown => 'lot inconnu';

  @override
  String get systemUser => 'Système';

  @override
  String get deleteCategoryTitle => 'Supprimer la catégorie';

  @override
  String deleteCategoryMessage(String name) {
    return 'Supprimer la catégorie « $name » ?';
  }

  @override
  String get correctionTitle => 'Correction stock';

  @override
  String get productSection => 'Produit';

  @override
  String get lotSection => 'Lot';

  @override
  String get productThreshold => 'Seuil produit';

  @override
  String get productName => 'Nom du produit';

  @override
  String get unitLabel => 'Unité';

  @override
  String get categoryLabel => 'Catégorie';

  @override
  String get locationLabel => 'Emplacement';

  @override
  String get noLocation => 'Aucun emplacement';

  @override
  String get remainingQuantityLabel => 'Quantité restante';

  @override
  String get expiryLabel => 'Expiration';

  @override
  String get noteLabel => 'Note (facultatif)';

  @override
  String get saveCorrection => 'Enregistrer correction';

  @override
  String get deleteLotAction => 'Supprimer le lot';

  @override
  String get deleteProductAction => 'Supprimer le produit';

  @override
  String get deleteLotTitle => 'Supprimer ce lot ?';

  @override
  String deleteLotMessage(String code) {
    return 'Ce qui reste du lot $code sortira du stock comme « suppression ». Le lot reste dans l\'historique.';
  }

  @override
  String get deleteProductTitle => 'Supprimer ce produit ?';

  @override
  String deleteProductMessage(String name) {
    return '« $name » sera supprimé. Seul un produit qui n\'a jamais eu de lot peut l\'être.';
  }

  @override
  String get lotDeletedNotice => 'Lot supprimé.';

  @override
  String get productDeletedNotice => 'Produit supprimé.';

  @override
  String get correctionSaved => 'Correction enregistrée et tracée.';

  @override
  String get noChange => 'Aucune modification à appliquer.';

  @override
  String get dateHint => 'jj-mm-aaaa';

  @override
  String get clearDate => 'Effacer la date';

  @override
  String get errorLotExpired =>
      'Lot expiré : sortie interdite. Enregistrez une perte.';

  @override
  String get errorLotUsedUp => 'Ce lot est épuisé.';

  @override
  String get errorFefoEarlierLot =>
      'Sortie bloquée : un autre lot expire plus tôt et doit sortir en premier.';

  @override
  String get errorQuantityExceedsLot => 'Quantité supérieure au restant.';

  @override
  String get errorLotNotFound => 'Ce lot n\'existe plus.';

  @override
  String get errorProductHasHistory =>
      'Impossible de supprimer : le produit a un historique.';

  @override
  String get errorCategoryNotEmpty =>
      'La catégorie contient encore des produits.';

  @override
  String get errorSupplierInactive => 'Ce fournisseur est désactivé.';

  @override
  String get errorSupplierUnknown =>
      'Créez le fournisseur avant de recevoir sa livraison.';

  @override
  String get errorDeliveryDateFuture =>
      'La date de livraison est dans le futur.';

  @override
  String get errorExpiryRequired =>
      'Une date d\'expiration est obligatoire pour une catégorie FEFO.';

  @override
  String get errorExpiryBeforeDelivery =>
      'L\'expiration est avant la date de livraison.';

  @override
  String get errorNothingToChange => 'Aucune modification à appliquer.';

  @override
  String get errorCodeTaken => 'Ce code est déjà utilisé.';

  @override
  String get errorProductGone => 'Ce produit n\'existe plus.';

  @override
  String get errorCategoryGone => 'Cette catégorie n\'existe plus.';

  @override
  String get errorLocationGone => 'Cet emplacement n\'existe plus.';

  @override
  String get errorSupplierHasHistory =>
      'Ce fournisseur a des livraisons : désactivez-le.';

  @override
  String get errorLinesRequired =>
      'Une livraison a besoin d\'au moins une ligne.';

  @override
  String get errorTooManyLines => 'Trop de lignes dans cette livraison.';

  @override
  String get errorSaveFailed => 'L\'enregistrement a échoué.';

  @override
  String get errorDeleteFailed => 'Suppression impossible.';

  @override
  String get allFilter => 'Tous';

  @override
  String get labelExpiresOn => 'Expire le';

  @override
  String get labelPortions => 'Portions';

  @override
  String get labelReceivedOn => 'Reçu le';

  @override
  String get labelToValidate => 'À valider';

  @override
  String get scanEyebrow => 'Lecture lot';

  @override
  String get scanTitle => 'Scan';

  @override
  String get scanReady => 'Prêt';

  @override
  String get scannerOff => 'Scanner USB non connecté';

  @override
  String get usbWaiting => 'Entrée USB en attente';

  @override
  String get usbMode => 'USB';

  @override
  String get cameraMode => 'Caméra';

  @override
  String get cameraStopped => 'Caméra arrêtée';

  @override
  String get cameraStarting => 'Ouverture caméra...';

  @override
  String get cameraOn => 'Caméra active.';

  @override
  String get cameraUnsupported => 'Caméra indisponible';

  @override
  String get cameraDenied => 'Accès caméra refusé.';

  @override
  String get readFromPhoto => 'Lire depuis une photo';

  @override
  String get photoQr => 'Photo QR';

  @override
  String get takePhoto => 'Prendre une photo';

  @override
  String get chooseImage => 'Choisir une image';

  @override
  String get reading => 'Lecture...';

  @override
  String get readingCode => 'Lecture en cours...';

  @override
  String get noQrInPhoto => 'Aucun QR lisible sur la photo.';

  @override
  String get unreadableImage => 'Image illisible.';

  @override
  String get photoUnsupported =>
      'La lecture d\'une photo n\'est pas disponible sur cet appareil.';

  @override
  String get lotSearch => 'Recherche lot';

  @override
  String get lotSearchHint => 'Produit, lot, catégorie';

  @override
  String get noLotFound => 'Aucun lot trouvé.';

  @override
  String get openAction => 'Ouvrir';

  @override
  String get resultEyebrow => 'Résultat';

  @override
  String get noLotSheet => 'Aucune fiche lot';

  @override
  String get scanPrompt => 'Scannez un QR pour afficher un lot';

  @override
  String get unknownQr => 'QR inconnu';

  @override
  String get qrNotInBase => 'QR absent de la base';

  @override
  String get otherRestaurantEyebrow => 'Autre restaurant';

  @override
  String otherRestaurantLabel(String name) {
    return 'Cette étiquette appartient à « $name ».';
  }

  @override
  String get receivedShort => 'Récept.';

  @override
  String portionsOf(int initial) {
    return '/ $initial portions';
  }

  @override
  String get rulesOk => 'Règles conformes';

  @override
  String get lotDeletedRefusal => 'Ce lot a été supprimé.';

  @override
  String earlierLotFirst(String code, String date) {
    return 'Lot FEFO à utiliser en priorité. $code · $date';
  }

  @override
  String get readThisLot => 'Lire ce lot';

  @override
  String get portionsToRemove => 'Portions à sortir';

  @override
  String get recordExit => 'Enregistrer sortie';

  @override
  String get recordLoss => 'Perte';

  @override
  String get actionBlocked => 'Action bloquée';

  @override
  String get productRecord => 'Fiche';

  @override
  String get labelAction => 'Étiquette';

  @override
  String get exitRecorded => 'Sortie enregistrée.';

  @override
  String get lossRecorded => 'Perte enregistrée.';

  @override
  String get lossTitle => 'Enregistrer une perte';

  @override
  String lossMessage(int quantity, String unit, String name, String code) {
    return '$quantity $unit de « $name » (lot $code) sortent du stock comme perte.';
  }

  @override
  String get scanNext => 'À scanner ensuite';

  @override
  String get allUnderControl => 'Sous contrôle';

  @override
  String get viewAction => 'Voir';

  @override
  String get locationEyebrow => 'Emplacement';

  @override
  String get readOnlySuffix => 'consultation seule';

  @override
  String get lotsCount => 'Lots';

  @override
  String get portionsCount => 'Portions';

  @override
  String get toWatch => 'À surveiller';

  @override
  String expiredLotsHere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lots expirés à sortir de cet emplacement.',
      one: '1 lot expiré à sortir de cet emplacement.',
    );
    return '$_temp0';
  }

  @override
  String get emptyLocation => 'Cet emplacement est vide';

  @override
  String get emptyLocationHint =>
      'Aucun lot en cours n\'y est rangé. Vérifiez que les produits concernés ont bien cet emplacement dans leur fiche.';

  @override
  String get expiredWord => 'expiré';

  @override
  String get expiresToday => 'expire aujourd\'hui';

  @override
  String expiresInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'dans $n jours',
      one: 'dans 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get printFailed => 'Impression impossible.';

  @override
  String get deliveryEyebrow => 'Réception';

  @override
  String get newReceipt => 'Nouvelle réception';

  @override
  String get supplierLabel => 'Fournisseur';

  @override
  String get chooseSupplier => 'Choisir un fournisseur';

  @override
  String get supplierName => 'Nom fournisseur';

  @override
  String get referenceLabel => 'Référence';

  @override
  String get regenerateReference => 'Régénérer la référence';

  @override
  String get deliveryDate => 'Date de livraison';

  @override
  String get dateShort => 'Date';

  @override
  String get lotsShort => 'Lots';

  @override
  String get linesTitle => 'Lignes';

  @override
  String lotNumber(String n) {
    return 'Lot $n';
  }

  @override
  String get newProductTag => 'Nouveau';

  @override
  String get removeLine => 'Supprimer la ligne';

  @override
  String get productFieldLabel => 'Produit';

  @override
  String get chooseOrType => 'Choisir ou saisir';

  @override
  String get quantityShort => 'Qté';

  @override
  String get unitPrice => 'Prix unitaire';

  @override
  String lastPriceHint(String price) {
    return 'dernier $price · toucher pour reprendre';
  }

  @override
  String get thresholdShort => 'Seuil';

  @override
  String get generatedLot => 'Lot généré';

  @override
  String get expiryRequiredHint => 'Obligatoire (FEFO)';

  @override
  String get lineTotal => 'Total ligne';

  @override
  String get addLine => 'Ajouter une ligne';

  @override
  String printQrCount(int n) {
    return 'Imprimer $n QR';
  }

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get validateDelivery => 'Valider et créer les lots';

  @override
  String get validating => 'Validation...';

  @override
  String get deliveryValidated => 'Livraison validée';

  @override
  String get hintSupplier => 'Sélectionnez un fournisseur.';

  @override
  String get hintReference => 'Référence et date requises.';

  @override
  String get hintLine => 'Complétez une ligne : produit, quantité, lot.';

  @override
  String lotsCreated(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lots créés. QR prêts pour impression et scan.',
      one: '1 lot créé. QR prêts pour impression et scan.',
    );
    return '$_temp0';
  }

  @override
  String referenceReplaced(String from, String to) {
    return 'La référence $from était déjà prise : remplacée par $to.';
  }

  @override
  String lotCodeReplaced(String from, String to) {
    return 'Le code $from était déjà pris : remplacé par $to.';
  }

  @override
  String get printQr => 'Imprimer QR';

  @override
  String get scanFirstLot => 'Scanner 1er lot';

  @override
  String get qrLabelsTitle => 'Étiquettes QR';

  @override
  String lotsCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lots',
      one: '1 lot',
      zero: '0 lot',
    );
    return '$_temp0';
  }

  @override
  String get copiesPerLot => 'Copies par lot';

  @override
  String get copiesHint =>
      'Pas de QR par unité : uniquement des duplicatas d\'étiquette.';

  @override
  String get todaysDeliveries => 'Livraisons du jour';

  @override
  String get loadDelivery => 'Charger';

  @override
  String readOnlyDelivery(String date) {
    return 'Livraison enregistrée le $date : consultation et réimpression seulement.';
  }

  @override
  String atLine(String message, String n) {
    return '$message (lot $n)';
  }

  @override
  String get csvSaved => 'Fichier CSV enregistré.';

  @override
  String get csvFailed => 'Export impossible.';

  @override
  String productsInPeriod(int n) {
    return '$n produits sur la période';
  }

  @override
  String get periodTitle => 'Période';

  @override
  String get fromLabel => 'Du';

  @override
  String get toLabel => 'Au';

  @override
  String get allSuppliers => 'Tous les fournisseurs';

  @override
  String get allCategories => 'Toutes les catégories';

  @override
  String get badPeriod => 'La date de début est postérieure à la date de fin.';

  @override
  String get totalPurchases => 'Total achats';

  @override
  String get receivedQuantity => 'Quantité reçue';

  @override
  String get productsMetric => 'Produits';

  @override
  String get changedPrices => 'Prix modifiés';

  @override
  String get noPurchase => 'Aucun achat sur cette période';

  @override
  String get noPurchaseHint =>
      'Élargissez l\'intervalle de dates, ou retirez les filtres fournisseur et catégorie.';

  @override
  String get columnSuppliers => 'Fournisseurs';

  @override
  String get columnTotal => 'Total';

  @override
  String otherSuppliers(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '+ $n autres',
      one: '+ 1 autre',
    );
    return '$_temp0';
  }

  @override
  String suppliersCount(int n) {
    return '$n fournisseurs';
  }

  @override
  String get bySupplierSpread => 'selon le fournisseur';

  @override
  String get totalSpent => 'Total dépensé';

  @override
  String atPrice(String price) {
    return 'à $price';
  }

  @override
  String get noSupplierName => 'Sans fournisseur';

  @override
  String get allPrices => 'Comparer les prix';

  @override
  String get priceCompare => 'Comparaison des prix';

  @override
  String get latestPrice => 'Dernier';

  @override
  String get lowestPrice => 'Plus bas';

  @override
  String get highestPrice => 'Plus haut';

  @override
  String get noPriceHistory => 'Aucun prix enregistré pour ce produit.';

  @override
  String pricedLots(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lots',
      one: '1 lot',
    );
    return '$_temp0';
  }

  @override
  String get inactiveSupplier => 'désactivé';

  @override
  String operationsShown(int n) {
    return '$n opérations affichées';
  }

  @override
  String get historySubtitle =>
      'Toutes les livraisons, sorties et modifications de stock.';

  @override
  String get typeLabel => 'Type';

  @override
  String get allTypes => 'Tous les types';

  @override
  String get allProducts => 'Tous les produits';

  @override
  String get userLabel => 'Utilisateur';

  @override
  String get allUsers => 'Tous les utilisateurs';

  @override
  String get searchHistory => 'Rechercher dans l\'historique';

  @override
  String get noOperation => 'Aucune opération trouvée';

  @override
  String get noOperationHint =>
      'Modifiez les filtres ou la période sélectionnée.';

  @override
  String get noReason => 'Aucun motif renseigné';

  @override
  String deliveryLots(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lots',
      one: '1 lot',
    );
    return '$_temp0';
  }

  @override
  String productsInDelivery(int n) {
    return '$n produits';
  }

  @override
  String quantityChange(int before, int after) {
    return '$before → $after';
  }

  @override
  String expiryChange(String before, String after) {
    return 'Expiration $before → $after';
  }

  @override
  String expiresOn(String date) {
    return 'Expire le $date';
  }

  @override
  String get loadMore => 'Charger plus';

  @override
  String get countBlocking => 'Bloquantes';

  @override
  String get countUrgent => 'Urgentes';

  @override
  String get countSuggestions => 'Suggestions';

  @override
  String get allFemale => 'Toutes';

  @override
  String get openAlertProduct => 'Ouvrir';

  @override
  String get locationsSection => 'Emplacements de stockage';

  @override
  String get locationsHint =>
      'Collez le QR d\'un emplacement sur sa porte. Le scanner affiche ce qu\'il contient, trié par expiration, sans permettre de modification.';

  @override
  String get noLocationYet => 'Aucun emplacement pour l\'instant.';

  @override
  String locationCounts(int products, int lots) {
    String _temp0 = intl.Intl.pluralLogic(
      products,
      locale: localeName,
      other: '$products produits',
      one: '1 produit',
      zero: '0 produit',
    );
    String _temp1 = intl.Intl.pluralLogic(
      lots,
      locale: localeName,
      other: '$lots lots',
      one: '1 lot',
      zero: '0 lot',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get printLocationQr => 'Imprimer le QR';

  @override
  String get editLocation => 'Modifier l\'emplacement';

  @override
  String get newLocation => 'Nouvel emplacement';

  @override
  String get locationName => 'Nom';

  @override
  String get locationCode => 'Code';

  @override
  String get locationNameHint => 'Frigo 2';

  @override
  String get deleteLocationTitle => 'Supprimer l\'emplacement ?';

  @override
  String deleteLocationMessage(String name) {
    return '« $name » sera supprimé. Ses produits restent, sans emplacement.';
  }

  @override
  String get scanToSee => 'Scannez pour voir le contenu';

  @override
  String get locationCreated => 'Emplacement créé.';

  @override
  String get locationSaved => 'Emplacement enregistré.';

  @override
  String get placeProducts => 'Ranger les produits';

  @override
  String get notPlaced => 'Non rangé';

  @override
  String get labelFormatSection => 'Format des étiquettes';

  @override
  String get preset4 => '4 par page';

  @override
  String preset4Hint(String mm) {
    return 'Nom du produit et expiration lisibles depuis l\'allée. QR de $mm mm.';
  }

  @override
  String get preset6 => '6 par page';

  @override
  String get preset6Hint =>
      'Compromis : la hiérarchie reste lisible, on économise le papier.';

  @override
  String get preset8 => '8 par page';

  @override
  String get preset8Hint =>
      'Format d\'origine. Dense, à réserver aux grosses réceptions.';

  @override
  String get preset2 => '2 par page';

  @override
  String get preset2Hint =>
      'Pleine largeur. Pour les emplacements et les gros contenants.';

  @override
  String get pageMargin => 'Marge de page';

  @override
  String get gutter => 'Gouttière';

  @override
  String get columnsLabel => 'Colonnes';

  @override
  String get rowsLabel => 'Rangées';

  @override
  String get labelSize => 'Étiquette';

  @override
  String get qrSize => 'Code QR';

  @override
  String get perPageLabel => 'Par page';

  @override
  String sheetCaption(int n) {
    return 'A4 · $n par page';
  }

  @override
  String get formatSaved => 'Format enregistré.';

  @override
  String get supportSection => 'Accès du support';

  @override
  String get supportHint =>
      'Par défaut, l\'équipe Kovo ne voit que l\'état technique. Ouvrez l\'accès pour qu\'elle regarde vos données pendant 48 heures.';

  @override
  String get supportClosed => 'Accès fermé.';

  @override
  String supportOpenUntil(String date) {
    return 'Accès ouvert jusqu\'au $date.';
  }

  @override
  String get supportReason => 'Motif (facultatif)';

  @override
  String get supportOpen => 'Ouvrir pour 48 h';

  @override
  String get supportClose => 'Fermer l\'accès';

  @override
  String get auditSection => 'Journal d\'audit';

  @override
  String get auditHint =>
      'Ce qui a été changé sur les comptes, les réglages, les appareils et les sauvegardes.';

  @override
  String get auditShow => 'Afficher le journal';

  @override
  String get auditHide => 'Masquer le journal';

  @override
  String get auditAll => 'Toutes les actions';

  @override
  String get auditAccounts => 'Comptes';

  @override
  String get auditSettings => 'Réglages';

  @override
  String get auditDevices => 'Appareils';

  @override
  String get auditBackups => 'Sauvegardes';

  @override
  String get auditSupport => 'Support';

  @override
  String get auditSystem => 'Système';

  @override
  String get auditEmpty => 'Aucune entrée.';

  @override
  String get auditAccountCreated => 'Compte créé';

  @override
  String get auditAccountDeleted => 'Compte supprimé';

  @override
  String get auditAccountRights => 'Droits modifiés';

  @override
  String get auditAccountRole => 'Rôle modifié';

  @override
  String get auditAccountProfile => 'Profil modifié';

  @override
  String get auditAccountPhoto => 'Photo retirée';

  @override
  String get auditAccountRecovered => 'Admin récupéré';

  @override
  String get auditAccountStatus => 'Statut du compte modifié';

  @override
  String get auditSettingsChanged => 'Réglages modifiés';

  @override
  String get auditDeviceEnrolled => 'Appareil activé';

  @override
  String get auditDeviceRenamed => 'Appareil renommé';

  @override
  String get auditDeviceRevoked => 'Appareil révoqué';

  @override
  String get auditBackupAccountsExport => 'Comptes exportés';

  @override
  String get auditBackupAccountsRestore => 'Comptes restaurés';

  @override
  String get auditBackupDataExport => 'Données exportées';

  @override
  String get auditBackupDataRestore => 'Données restaurées';

  @override
  String get auditBackupNightly => 'Sauvegarde de nuit';

  @override
  String get auditSupportOpened => 'Accès du support ouvert';

  @override
  String get auditSupportClosed => 'Accès du support fermé';

  @override
  String get auditSupportStarted => 'Session du support commencée';

  @override
  String get auditSupportEnded => 'Session du support terminée';

  @override
  String get auditReset => 'Base réinitialisée';

  @override
  String get auditOwner => 'Compte propriétaire';

  @override
  String get devicesSection => 'Appareils';

  @override
  String get devicesHint =>
      'Les appareils activés avec une clé. Révoquer déconnecte aussitôt.';

  @override
  String get noDevice => 'Aucun appareil activé.';

  @override
  String get showRevoked => 'Voir les révoqués';

  @override
  String lastSeen(String date) {
    return 'Vu le $date';
  }

  @override
  String get neverSeen => 'Jamais vu';

  @override
  String enrolledOn(String date) {
    return 'Activé le $date';
  }

  @override
  String signedInNames(String names) {
    return 'Connecté : $names';
  }

  @override
  String revokedOn(String date, String name) {
    return 'Révoqué le $date par $name';
  }

  @override
  String get renameAction => 'Renommer';

  @override
  String get revokeAction => 'Révoquer';

  @override
  String get revokeTitle => 'Révoquer l\'appareil ?';

  @override
  String revokeMessage(String name) {
    return '« $name » sera déconnecté et devra être activé à nouveau avec une clé.';
  }

  @override
  String get deviceNameTitle => 'Nom de l\'appareil';

  @override
  String get cropHint =>
      'Faites glisser la photo pour la cadrer, pincez ou utilisez la molette pour zoomer.';

  @override
  String get categoriesLabel => 'Catégories';

  @override
  String get lastSignIn => 'Dernière connexion sur cet appareil';

  @override
  String get forgetAction => 'Oublier';

  @override
  String get todayShort => 'Auj.';

  @override
  String get yesterdayShort => 'Hier';
}
