class WhatsNewVersion {
  final String version;
  final String title;
  final String description;
  final String verification;

  const WhatsNewVersion({
    required this.version,
    required this.title,
    required this.description,
    required this.verification,
  });

  static List<WhatsNewVersion> getVersions(bool isFr) {
    return [
      WhatsNewVersion(
        version: '2.7.0',
        title: isFr
            ? 'Release 2.7.0 — Vue Graphique Interactive & Onboarding Langue FR / EN'
            : 'Release 2.7.0 — Interactive Graph View & First-Install Language Selector',
        description: isFr
            ? 'Refonte de la Vue Graphique (pyramide et fibres optiques animées préservées) : mode Projecteur / Focus au tap avec mini-bandeau Détails, filtres rapides (Tout, Exit, LAN, Peers, Taildrive, En ligne), regroupement des Shared Peer sous la machine cible (×N), centrage symétrique et Drag & Drop manuel des icônes du bas persisté par serveur (+ Réaligner auto). Ajout d\'un sélecteur de langue EN / FR dès la première installation.'
            : 'Redesigned Graph View (preserving pyramid layout and animated optical fibers): tap-to-highlight Focus mode with Details bar, quick filters (All, Exit, LAN, Peers, Taildrive, Online), target-grouped Shared Peer icons (×N), symmetric hub layout, and per-server persisted Drag & Drop for lower icons (+ Reset layout). Added EN / FR language selector on first installation.',
        verification: isFr
            ? 'Menu > View (Vue graphique) • Icône Réaligner auto • Premier lancement sans serveur'
            : 'Menu > View (Graph View) • Reset layout icon • First launch without server',
      ),
      WhatsNewVersion(
        version: '2.6.0',
        title: isFr
            ? 'Release 2.6.0 — 4ème Moteur « Sans Tags » & Constructeurs Manuels'
            : 'Release 2.6.0 — 4th "Tagless" ACL Engine & Manual Builders',
        description: isFr
            ? 'Nouveau moteur ACL "Sans Tags" (group:<user> + alias hosts: host-<user>-<node>, grants sur ≥ 0.29 et acls sur < 0.29, épuration tagOwners) sans toucher aux 3 moteurs existants. Composeur/Éditeur de Grants (routeurs sans tag directs), Vue Puzzle (briques host-* séparées de VIA), onglet SSH (modèle rapide autogroup:self) et garde-fous anti-élargissement dans PolicyPreserver.'
            : 'New "Tagless" ACL engine (group:<user> + hosts: host-<user>-<node>, grants on ≥ 0.29 and acls on < 0.29, trimmed tagOwners) isolated from existing engines. Grant Composer/Editor (direct tagless routers), Puzzle View (host-* bricks separated from VIA), SSH Tab (1-click autogroup:self template), and PolicyPreserver anti-broadening guards.',
        verification: isFr
            ? 'Paramètres > Moteur ACL : Sans Tags • ACLs > Composeur / Puzzle / Onglet SSH'
            : 'Settings > ACL Engine: Tagless • ACLs > Composer / Puzzle / SSH Tab',
      ),
      WhatsNewVersion(
        version: '2.5.2',
        title: isFr
            ? 'Release 2.5.2 — Centre d\'Assistance à la Bascule & Fin du Taggage Forcé'
            : 'Release 2.5.2 — ACL Migration Center & No Forced Auto-Tagging',
        description: isFr
            ? 'Nouveau Centre d\'Assistance à la Bascule nœud par nœud (Taggé ↔ Sans tag / OIDC) avec préparation du filet ACL, commande CLI/OIDC pré-remplie, régénération ACL automatique en fin de bascule et vérification en direct dans le simulateur, plus conservation sans tag par défaut sur PreAuthKey, déplacements et approbations de routes (Flutter 3.50 & aide mise à jour).'
            : 'New node-by-node ACL Migration Center (Tagged ↔ Tagless / OIDC) with ACL net prep, pre-filled CLI/OIDC instructions, automatic ACL regeneration after switching, and live simulator validation, plus opt-in tagging on PreAuthKeys, moves, and route approvals (Flutter 3.50 & updated help guide).',
        verification: isFr
            ? 'Paramètres > Assistant de bascule guidée • ACLs > menu ⋮ • Fiche Nœud'
            : 'Settings > Guided Migration Assistant • ACLs > ⋮ menu • Node Details',
      ),
      WhatsNewVersion(
        version: '2.5.1',
        title: isFr
            ? 'Release 2.5.1 — Cœur Hybride Zéro-Coupure (Tags + Sans Tags)'
            : 'Release 2.5.1 — Zero-Downtime Hybrid Core (Tagged + Tagless)',
        description: isFr
            ? 'Support hybride natif (Grants V29 & Standard) : les appareils sans tag (OIDC/Locaux) sont reliés automatiquement à la flotte via group:<user>, conservent leurs règles personnalisées inter-utilisateurs (avec hybridation automatique), génèrent des alias hosts dédiés et sont pleinement résolus dans le Simulateur et le Graphe ACL.'
            : 'Native hybrid support (Grants V29 & Standard): tagless devices (OIDC/Local) are automatically linked via group:<user>, preserve and auto-hybridize cross-user custom rules, get managed hosts aliases, and resolve cleanly in the ACL Simulator and Graph.',
        verification: isFr
            ? 'Paramètres > Inclure les nœuds sans tags • ACLs > Simulateur & Composeur de Grants'
            : 'Settings > Include tagless nodes • ACLs > Simulator & Grant Composer',
      ),
      WhatsNewVersion(
        version: '2.5.0',
        title: isFr
            ? 'Release 2.5.0 — Gouvernance N-2 & Diagnostic Intelligent ACL'
            : 'Release 2.5.0 — N-2 Governance & Smart ACL Diagnostic',
        description: isFr
            ? 'Alerte visuelle pour les serveurs Headscale obsolètes (≤ 0.27), alignement automatique des groupes Policy v2 ("nom@" pour comptes locaux et unification Local/OIDC), et nouvel assistant Diagnostic & Alignement ACL avec correction 1-clic sur aperçu Diff.'
            : 'Visual warning banner for outdated Headscale servers (≤ 0.27), Policy v2 group alignment ("username@" for local accounts and Local/OIDC identity unification), and new ACL Alignment Diagnostic assistant with 1-click Diff-preview fixes.',
        verification: isFr
            ? 'ACLs > icône bouclier/santé (ou menu ⋮) • Paramètres > Diagnostic & Alignement ACL'
            : 'ACLs > health shield icon (or ⋮ menu) • Settings > ACL Alignment Diagnostic',
      ),
      WhatsNewVersion(
        version: '2.4.0',
        title: isFr
            ? 'Release 2.4.0 — Diff Visuel, Simulateur ACL, Tailscale SSH & API'
            : 'Release 2.4.0 — Visual Diff, ACL Simulator, Tailscale SSH & API',
        description: isFr
            ? 'Comparateur visuel ligne-par-ligne coloré (+/-) avec garde-fou >1500 lignes, simulateur interactif de flux ACL ("Qui peut parler à qui ?") et épinglage dans le bloc "tests" (Headscale 0.29+), onglet dédié Tailscale SSH ("ssh"), expiration de session d\'un nœud sans suppression et outil de maintenance Backfill IPs.'
            : 'Colored line-by-line visual Diff (+/-) with >1500-line fallback, interactive ACL flow simulator with regression "tests" pinning (Headscale 0.29+), dedicated Tailscale SSH tab, non-destructive node session expiration, and Backfill IPs maintenance tool.',
        verification: isFr
            ? 'ACLs > Simulateur / Onglet SSH / Aperçu Diff • Paramètres > Backfill IPs'
            : 'ACLs > Simulator / SSH Tab / Diff Preview • Settings > Backfill IPs',
      ),
      WhatsNewVersion(
        version: '2.3.0',
        title: isFr
            ? 'Release 2.3.0 — Fusion ACL Non-Destructive & Compatibilité Multi-Versions'
            : 'Release 2.3.0 — Non-Destructive ACL Merge & Multi-Version Compatibility',
        description: isFr
            ? 'Préservation automatique des blocs manuels serveur (ssh, tests, hosts, ipsets, derpMap, nodeAttrs) lors des régénérations ACL, support HuJSON complet, gestion unifiée des tags, autorisation des CIDR partagés via Grants V29 (0.29+), isolation du moteur ACL par serveur et compatibilité PreAuthKey v0.28+.'
            : 'Automatic preservation of manual server policy blocks (ssh, tests, hosts, ipsets, derpMap, nodeAttrs) during ACL regenerations, full HuJSON parser, unified tag capability handling, shared CIDR support via Grants V29 (0.29+), per-server ACL engine isolation, and PreAuthKey v0.28+ compatibility.',
        verification: isFr
            ? 'ACLs > Générer / Paramètres > Moteur ACL par serveur'
            : 'ACLs > Generate / Settings > Per-server ACL engine',
      ),
      WhatsNewVersion(
        version: '2.2.0',
        title: isFr
            ? 'Release 2.2.0 — Durcissement Cybersécurité & Résilience'
            : 'Release 2.2.0 — Cybersecurity & Network Hardening',
        description: isFr
            ? 'Renforcement du code PIN (PBKDF2 salé avec migration transparente, support 4 ou 6 chiffres, anti-bruteforce), verrouillage automatique en arrière-plan, timeouts HTTP, alerte HTTP non chiffré et diagnostic Internet opt-in.'
            : 'Strengthened PIN security (salted PBKDF2 with seamless migration, 4/6-digit support, anti-bruteforce lockout), background auto-lock, HTTP timeouts, cleartext HTTP warning, and opt-in Internet exit diagnostics.',
        verification: isFr
            ? 'Paramètres > Sécurité > Verrouillage automatique / Configurer PIN'
            : 'Settings > Security > Auto-lock / Set up PIN',
      ),
      WhatsNewVersion(
        version: '2.1.9',
        title: isFr
            ? 'Release 2.1.9 — Outil de normalisation et suppression des tags'
            : 'Release 2.1.9 — Tag normalization and deletion tool',
        description: isFr
            ? 'Permet désormais de supprimer individuellement les tags d\'un nœud et d\'auto-normaliser en 1 clic les tags contenant des points (.) pour réintégrer immédiatement les appareils isolés dans le réseau.'
            : 'Now allows individually deleting node tags and auto-normalizing tags with dots (.) in 1 click to immediately reintegrate isolated devices into the network.',
        verification: isFr
            ? 'Détails de l\'utilisateur > Modifier les tags > Normaliser le tag'
            : 'User Details > Edit Tags > Normalize tag',
      ),
      WhatsNewVersion(
        version: '2.1.8',
        title: isFr
            ? 'Release 2.1.8 — Correction stricte du format des tagOwners'
            : 'Release 2.1.8 — Strict tagOwners format compliance',
        description: isFr
            ? 'Correction de l\'erreur Go v2.OwnerEnc lors de la sauvegarde ACL : seuls les groupes (group:*) ou emails valides avec @ sont autorisés dans tagOwners. Nettoyage automatique des anciens propriétaires non conformes.'
            : 'Fixed Go v2.OwnerEnc error when saving ACLs: only groups (group:*) or valid emails with @ are allowed in tagOwners. Automatic cleanup of legacy non-compliant owners.',
        verification: isFr
            ? 'Détails de l\'utilisateur > Modifier les tags > Sauvegarder'
            : 'User Details > Edit Tags > Save',
      ),
      WhatsNewVersion(
        version: '2.1.7',
        title: isFr
            ? 'Release 2.1.7 — Normalisation des tags OIDC'
            : 'Release 2.1.7 — OIDC Tag Normalization',
        description: isFr
            ? 'Correction de l\'initialisation des tags pour les utilisateurs OIDC : normalisation automatique des noms contenant des points ou caractères spéciaux (conformité Tailscale/Headscale) et auto-résolution des permissions tagOwners.'
            : 'Fixed tag initialization for OIDC users: automatic normalization of names containing dots or special characters (Tailscale/Headscale compliance) and auto-resolution of tagOwners permissions.',
        verification: isFr
            ? 'Utilisateur OIDC > Détails > Initialiser le Tag > Sauvegarder'
            : 'OIDC User > Details > Initialize Tag > Save',
      ),
      WhatsNewVersion(
        version: '2.1.6',
        title: isFr
            ? 'Release 2.1.6 — Affichage bord à bord'
            : 'Release 2.1.6 — Edge-to-edge display',
        description: isFr
            ? 'Conformité Android 15+ : affichage bord à bord (edge-to-edge) avec gestion correcte des encarts système (barre de statut et navigation).'
            : 'Android 15+ compliance: edge-to-edge display with proper system inset handling (status and navigation bars).',
        verification: isFr
            ? 'Play Console > affichage bord à bord'
            : 'Play Console > edge-to-edge display',
      ),
      WhatsNewVersion(
        version: '2.1.5',
        title: isFr
            ? 'Release 2.1.5 — Cible Android 16'
            : 'Release 2.1.5 — Android 16 target',
        description: isFr
            ? 'Mise à jour du niveau d\'API cible vers Android 16 (API 36) pour rester conforme aux exigences Google Play Store.'
            : 'Updated target API level to Android 16 (API 36) to meet Google Play Store requirements.',
        verification: isFr
            ? 'Play Console > conformité niveau d\'API cible'
            : 'Play Console > target API level compliance',
      ),
      WhatsNewVersion(
        version: '2.1.3',
        title: isFr
            ? 'Release 2.1.3 — Puzzle & persistance'
            : 'Release 2.1.3 — Puzzle & persistence',
        description: isFr
            ? 'Correction de la sauvegarde des noms et icônes dans le Puzzle ACL (SharedPreferences + migration des clés Grants V29). Renommage possible sur la colonne Via.'
            : 'Fixed ACL Puzzle name and icon persistence (SharedPreferences + Grants V29 key migration). Rename enabled on Via column.',
        verification: isFr
            ? 'Puzzle > personnaliser une règle > fermer l\'app > rouvrir'
            : 'Puzzle > customize a rule > close app > reopen',
      ),
      WhatsNewVersion(
        version: '2.1.2',
        title: isFr
            ? 'Release 2.1.2 — ACL plus clair'
            : 'Release 2.1.2 — Clearer ACL UI',
        description: isFr
            ? 'Écran ACL simplifié : guide pas-à-pas en brouillon, défilement sur toute la page, formulaire avancé replié, bandeau migration sans lien Rollback confus, SafeArea corrigé sur le composeur de grants.'
            : 'Simplified ACL screen: step-by-step draft guide, full-page scroll, collapsed advanced form, migration banner without confusing Rollback link, SafeArea fix on grant composer.',
        verification: isFr
            ? 'ACL > brouillon local : guide 4 étapes | Composeur : bouton Suivant visible'
            : 'ACL > local draft: 4-step guide | Composer: Next button visible',
      ),
      WhatsNewVersion(
        version: '2.1.1',
        title: isFr
            ? 'Release 2.1.1 — Backup & brouillon ACL'
            : 'Release 2.1.1 — ACL Backup & Draft',
        description: isFr
            ? 'Export et import de la policy ACL en JSON (backup daté), workflow « repartir de zéro » en brouillon local (tout autoriser sans toucher au serveur), bandeau brouillon non publié, et correction des radios du composeur d\'édition.'
            : 'Export and import ACL policy as JSON (dated backup), « start from scratch » workflow as local draft (allow all without touching the server), unpublished draft banner, and edit composer radio fixes.',
        verification: isFr
            ? 'ACL > ⋮ > Exporter backup JSON | Importer depuis JSON | Repartir : tout autoriser… > Brouillon local'
            : 'ACL > ⋮ > Export JSON Backup | Import from JSON | Start over: allow all… > Local draft',
      ),
      WhatsNewVersion(
        version: '2.1.0',
        title: isFr
            ? 'Release 2.1.0 — Composeur de Grants'
            : 'Release 2.1.0 — Grant Composer',
        description: isFr
            ? 'Nouveau composeur guidé de règles Grants V29 (templates LAN, Internet, intra-flotte, IP), édition inline des grants, bandeau post-migration, et picker routeur par nœud dans le Puzzle. Disponible uniquement en mode Grants V29 sur Headscale ≥ 0.29.'
            : 'New guided Grants V29 rule composer (LAN, Internet, intra-fleet, IP templates), inline grant editing, post-migration banner, and per-node router picker in Puzzle. Available only in Grants V29 mode on Headscale ≥ 0.29.',
        verification: isFr
            ? 'ACL > Composeur | Tap grant pour éditer | Fiche nœud > icône baguette'
            : 'ACL > Composer | Tap grant to edit | Node detail > wand icon',
      ),
      WhatsNewVersion(
        version: '2.0.0',
        title: isFr
            ? 'Release 2.0.0 — Grants, Via & UI ACL'
            : 'Release 2.0.0 — Grants, Via & ACL UI',
        description: isFr
            ? 'Refonte complète de l\'écran ACL (onglets Grants/ACLs/JSON), Puzzle 3 colonnes avec routage via, graphe ACL enrichi, wizard de migration Grants V29, rollback moteur, et avertissements utilisateurs sans nœud tagué.'
            : 'Full ACL screen overhaul (Grants/ACLs/JSON tabs), 3-column Puzzle with via routing, enhanced ACL graph, Grants V29 migration wizard, engine rollback, and warnings for users without tagged nodes.',
        verification: isFr
            ? 'ACL > onglets | Puzzle > colonne Via | Paramètres > Migration Grants V29'
            : 'ACL > tabs | Puzzle > Via column | Settings > Grants V29 migration',
      ),
      WhatsNewVersion(
        version: '1.10.0',
        title: isFr
            ? 'Moteur Grants V29 (via)'
            : 'Grants V29 Engine (via)',
        description: isFr
            ? 'Nouveau moteur ACL basé sur les grants Headscale 0.29+ avec routage via pour les sous-réseaux LAN et exit nodes. Résout les collisions quand plusieurs utilisateurs partagent le même CIDR (ex. 192.168.1.0/24). Sélectionnable dans Paramètres > Moteur de génération ACL. Activation automatique sur serveurs ≥ 0.29 si aucun choix explicite.'
            : 'New ACL engine based on Headscale 0.29+ grants with via routing for LAN subnets and exit nodes. Resolves collisions when multiple users share the same CIDR (e.g. 192.168.1.0/24). Selectable in Settings > ACL Generation Engine. Auto-enabled on servers ≥ 0.29 when no explicit choice was made.',
        verification: isFr
            ? 'Paramètres > Moteur ACL > Grants V29. Nécessite Headscale 0.29.0+.'
            : 'Settings > ACL Engine > Grants V29. Requires Headscale 0.29.0+.',
      ),
      WhatsNewVersion(
        version: '1.9.0',
        title: isFr
            ? 'Support Officiel Taildrive (Headscale v0.29.0+)'
            : 'Official Taildrive Support (Headscale v0.29.0+)',
        description: isFr
            ? 'Taildrive est désormais pleinement supporté ! Intégration complète avec les nodeAttrs (drive:share, drive:access) et les grants (tailscale.com/cap/drive). La fonctionnalité est activée automatiquement pour les serveurs Headscale v0.29.0 et supérieurs. Accédez directement à la gestion des partages depuis le menu ACL (icône dossier partagé).'
            : 'Taildrive is now fully supported! Complete integration with nodeAttrs (drive:share, drive:access) and grants (tailscale.com/cap/drive). The feature is automatically enabled for Headscale servers v0.29.0 and above. Access share management directly from the ACL menu (shared folder icon).',
        verification: isFr
            ? 'Menu ACL > icône dossier partagé (📁). Nécessite Headscale v0.29.0+.'
            : 'ACL Menu > shared folder icon (📁). Requires Headscale v0.29.0+.',
      ),
      WhatsNewVersion(
        version: '1.8.0',
        title: isFr
            ? 'Personnalisation Utilisateurs & Appareils'
            : 'User & Device Personalization',
        description: isFr
            ? 'Affichage en Liste ou Grille persistant pour les utilisateurs. Mémos d\'administration persistants avec sauvegarde automatique intelligente dans le détail utilisateur. Auto-détection intelligente et sélecteur d\'icônes d\'appareils. Curseur de seuil de latence ping avec coloration dynamique des alertes dans les logs et graphique épuré.'
            : 'Persistent Grid/List toggle for the users screen. Administration notes with smart auto-save in user details. Default device icon auto-detection & manual selection override. Ping latency threshold slider with reactive visual highlights in logs and graphs.',
        verification: isFr
            ? 'Écran Utilisateurs > changer de vue ; Détails Utilisateur > zone mémos ; Détail Appareil > clic icône ou outils de diagnostic.'
            : 'Users Screen > toggle view; User Details > notes area; Device Details > click icon or diagnostic tools.',
      ),
      WhatsNewVersion(
        version: '1.7.1',
        title: isFr
            ? 'Stabilité Android & Puzzle ACL'
            : 'Android Stability & ACL Puzzle',
        description: isFr
            ? 'Correctif majeur résolvant un écran noir au démarrage causé par des erreurs de déchiffrement du Keystore Android lors des mises à jour. Ajout de la personnalisation riche des couleurs et icônes d\'en-têtes de blocs du Puzzle ACL avec adaptation automatique des contrastes (luminance) et retour à la ligne intelligent pour les noms longs. Désactivation explicative de Taildrive.'
            : 'Major hotfix resolving a black screen on startup caused by Android Keystore decryption errors during updates. Adds rich color and icon customization for ACL Puzzle block headers with automatic contrast adjustment (luminance) and smart text wrapping for long names. Explanatory Taildrive disabling.',
        verification: isFr
            ? 'Écran ACL > Puzzle View > Bouton de réglages (tune) sur chaque bloc'
            : 'ACL Screen > Puzzle View > settings button (tune) on each block',
      ),
      WhatsNewVersion(
        version: '1.6.0',
        title: isFr
            ? 'Partage de fichiers (Taildrive)'
            : 'File Sharing (Taildrive)',
        description: isFr
            ? 'Intégration de Taildrive ! Partagez des dossiers entre vos appareils directement via les ACL. Inclut un filtre de connectivité intelligent pour ne proposer que des partages fonctionnels.'
            : 'Taildrive Integration! Share folders between your devices directly via ACLs. Includes an intelligent connectivity filter to only suggest functional shares.',
        verification: isFr
            ? 'Écran ACL > Bouton (+) > Partages Taildrive'
            : 'User Screen > (+) Button > Taildrive Shares',
      ),
      WhatsNewVersion(
        version: '1.5.105',
        title: isFr
            ? 'Connexion OIDC & Corrections Importantes'
            : 'OIDC Connection & Important Fixes',
        description: isFr
            ? 'Nouveau : Choix entre connexion Classique et OIDC lors de l\u2019ajout d\u2019un appareil. Correction automatique des utilisateurs OIDC créés sans nom (email utilisé comme nom). Correction d\u2019un bug d\u2019affichage du graphe ACL. Suppression des warnings de dépréciation.'
            : 'New: Choose between Classic and OIDC connection when adding a device. Auto-fix for OIDC users created without a name (email used as name). Fixed ACL graph display bug. Removed deprecation warnings.',
        verification: isFr
            ? 'Écran Utilisateur > Nouvel Appareil > choisir le mode de connexion.'
            : 'User Screen > New Device > choose connection mode.',
      ),
      WhatsNewVersion(
        version: '1.5.104',
        title: isFr
            ? 'Gestion des Clés API Restaurée'
            : 'API Key Management Restored',
        description: isFr
            ? 'L\'écran de gestion des clés API est de retour ! Accessible depuis les Paramètres avec un design modernisé. Gérez vos clés d\'administration en toute sécurité.'
            : 'The API Key management screen is back! Accessible from Settings with a modernized design. Manage your admin keys securely.',
        verification: isFr
            ? 'Paramètres > Bouton (+) > Clés API'
            : 'Settings > (+) Button > API Keys',
      ),
      WhatsNewVersion(
        version: '1.5.103',
        title: isFr
            ? 'Support des Commentaires ACL (HuJSON)'
            : 'ACL Comments Support (HuJSON)',
        description: isFr
            ? 'Les commentaires (//) dans vos ACL sont désormais correctement gérés par les vues Graphique et Puzzle. Plus de crash lors de la visualisation de configurations complexes !'
            : 'Comments (//) in your ACLs are now correctly handled by Graph and Puzzle views. No more crashes when viewing complex configurations!',
        verification: isFr
            ? 'Ajoutez un commentaire "// test" dans l\'éditeur ACL et ouvrez la vue Puzzle.'
            : 'Add a "// test" comment in the ACL editor and open the Puzzle view.',
      ),
      WhatsNewVersion(
        version: '1.5.102',
        title:
            isFr ? 'Support OIDC Avancé & ACLs' : 'Advanced OIDC & ACL Support',
        description: isFr
            ? 'Mise à jour majeure pour OIDC ! Support des noms d\'utilisateurs type email (user@domaine.com) pour s\'aligner avec les ACLs. Correction des nœuds "orphelins" via matching par ID. Ajout de l\'auto-tagging pour les nouveaux appareils OIDC.'
            : 'Major OIDC update! Support for email-style usernames (user@domain.com) to align with ACLs. Fixed "orphaned" nodes via ID-based matching. Added auto-tagging for new OIDC devices.',
        verification: isFr
            ? 'Renommez votre utilisateur en "email" et voyez vos nœuds réapparaître automatiquement.'
            : 'Rename your user to "email" format and watch your nodes reappear automatically.',
      ),
      WhatsNewVersion(
        version: '1.4.97',
        title: isFr ? 'Renommer l\'Utilisateur (OIDC)' : 'Rename User (OIDC)',
        description: isFr
            ? 'Vous pouvez maintenant renommer les utilisateurs ! Idéal pour corriger les identifiants techniques (ID) générés par OIDC (Google) en noms lisibles (ex: "Jean").'
            : 'You can now rename users! Perfect for fixing technical IDs generated by OIDC (Google) into readable names (e.g., "John").',
        verification: isFr
            ? 'Option "Renommer" disponible dans le menu (...) de la liste des utilisateurs.'
            : '"Rename" option available in the User List (...) menu.',
      ),
      WhatsNewVersion(
        version: '1.4.96',
        title: isFr
            ? 'Historique des Versions & Nettoyage'
            : 'Version History & Cleanup',
        description: isFr
            ? 'Ajout de cet écran "Nouveautés" pour suivre les évolutions de l\'application. Nettoyage du code et suppression des fichiers de tests obsolètes pour une meilleure stabilité.'
            : 'Added this "What\'s New" screen to track application changes. Code cleanup and removal of obsolete test files for better stability.',
        verification: isFr
            ? 'Vous consultez actuellement cet écran !'
            : 'You are currently viewing this screen!',
      ),
    ];
  }
}
