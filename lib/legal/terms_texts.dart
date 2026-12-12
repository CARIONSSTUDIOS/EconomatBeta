/// Text of the terms of use and the privacy notice, in the app's two
/// languages. The version people accept is the server's (`terms_version`,
/// KOVO_TERMS_VERSION): when these texts change, that value must change too.
///
/// PROVISIONAL: the original texts were lost with the earlier app. These only
/// describe what the system does, and must be replaced by the reviewed legal
/// texts before real use. Set [kTermsAreProvisional] to false then.
const kTermsAreProvisional = true;

typedef TermsSection = ({String title, String body});

List<TermsSection> termsSections(String language) => language == 'fr' ? _fr : _en;

const _en = <TermsSection>[
  (
    title: 'Terms of use',
    body: 'This application manages your restaurant\'s storeroom: products, lots, deliveries, stock movements and alerts.\n\n'
        'Your account is personal. You choose your own password and keep it to yourself. Your restaurant\'s administrators create, approve and disable accounts.\n\n'
        'What you record is kept in the history under your name.\n\n'
        'The application helps you follow your stock. It does not replace your own checks of labels, dates and the state of the food.',
  ),
  (
    title: 'Privacy notice',
    body: 'Kept about you: your name, e-mail address, role and rights, your photo if you add one, what you record in the stock, and when and from which kind of device you accepted these terms. Your password is never stored as typed.\n\n'
        'It is stored on your restaurant\'s server and its backups. Your restaurant\'s administrators can see it. The team that runs the server can access it to keep the service working and to help you.\n\n'
        'When your account is deleted, you can no longer sign in and your e-mail address is freed. Your name stays in the stock history for the period your restaurant has chosen, then it is removed.\n\n'
        'To see, correct or delete your data, ask your restaurant\'s administrator.',
  ),
];

const _fr = <TermsSection>[
  (
    title: 'Conditions d\'utilisation',
    body: 'Cette application gère l\'économat de votre restaurant : produits, lots, livraisons, mouvements de stock et alertes.\n\n'
        'Votre compte est personnel. Vous choisissez votre mot de passe et le gardez pour vous. Les administrateurs du restaurant créent, valident et désactivent les comptes.\n\n'
        'Ce que vous enregistrez reste dans l\'historique à votre nom.\n\n'
        'L\'application vous aide à suivre votre stock. Elle ne remplace pas vos propres contrôles des étiquettes, des dates et de l\'état des denrées.',
  ),
  (
    title: 'Confidentialité',
    body: 'Données conservées à votre sujet : nom, adresse e-mail, rôle et droits, votre photo si vous en ajoutez une, ce que vous enregistrez dans le stock, ainsi que la date et le type d\'appareil de votre acceptation de ces conditions. Votre mot de passe n\'est jamais conservé tel que saisi.\n\n'
        'Elles sont stockées sur le serveur de votre restaurant et dans ses sauvegardes. Les administrateurs du restaurant peuvent les voir. L\'équipe qui exploite le serveur peut y accéder pour faire fonctionner le service et vous aider.\n\n'
        'Quand votre compte est supprimé, vous ne pouvez plus vous connecter et votre adresse e-mail est libérée. Votre nom reste dans l\'historique du stock pendant la durée choisie par le restaurant, puis il est effacé.\n\n'
        'Pour consulter, corriger ou supprimer vos données, adressez-vous à l\'administrateur de votre restaurant.',
  ),
];