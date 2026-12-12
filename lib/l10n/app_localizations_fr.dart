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
  String get dashboardTagline => 'Ce qu\'il faut décider ou vérifier.';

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
  String get navDashboard => 'Tableau de bord';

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
  String get actionQueue => 'File d\'action';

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
  String get zoomLabel => 'Zoom';

  @override
  String get horizontalLabel => 'Horizontal';

  @override
  String get verticalLabel => 'Vertical';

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
}
