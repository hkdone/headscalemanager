# Plan d'Action 12 (v2.7.0) — Vue Graphique ACL « Effet Wahou » & Onboarding Langue FR / EN

> [!NOTE]
> **Branche Git dédiée prévue :** `feat/graph-view-and-language-onboarding` *(à créer depuis `master` une fois le Sous-Plan `09-C` validé et mergé)*  
> **Version cible :** `2.7.0`  
> **Risque production :** 🟢 Faible *(aucune modification des générateurs ACL ni de la logique serveur ; uniquement UI, persistance locale de préférences/coordonnées et parcours de première installation)*

---

## 🎯 Objectifs du Plan 12

Ce plan répond à deux besoins utilisateur concrets et complémentaires :
1. **Onboarding Langue FR / EN dès la première installation (`12.1`)** : un utilisateur non francophone ouvrant l'application pour la première fois tombe actuellement sur une interface en français (`Locale('fr')` par défaut dans `AppProvider`) et peine à trouver le sélecteur de langue dans les Paramètres avant même de configurer son serveur. Un écran dédié de sélection de langue apparaît **uniquement avant la toute première configuration**, sans aucun impact sur les installations existantes.
2. **Refonte ergonomique & visuelle « Effet Wahou » de la Vue Graphique ACL (`12.2`)** : supprimer l'effet « sac de nœuds » en bas du graphe pyramide tout en **préservant intégralement** l'architecture hiérarchique (`Serveur → Utilisateurs → Machines → Services`), les couleurs par type de lien et la **« fibre optique » animée** (tirets mobiles quand le nœud est en ligne, trait plein hors ligne, aucun trait lorsqu'il n'y a aucune liaison spécifique).

---

## 🌍 Lot 1 (`12.1`) — Sélecteur de Langue FR / EN à la Première Installation

### Problème actuel constaté
- Dans [app_provider.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/providers/app_provider.dart), `_locale` est initialisé à `const Locale('fr')`.
- Dans [splash_screen.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/screens/splash_screen.dart), si `appProvider.servers.isEmpty`, l'utilisateur est envoyé directement vers `SettingsScreen` (dans une langue qu'il ne comprend potentiellement pas).

### Modifications prévues
1. **Persistance & pré-détection système ([storage_service.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/services/storage_service.dart) & [app_provider.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/providers/app_provider.dart))** :
   - Ajouter `hasSelectedLanguage()` et `setHasSelectedLanguage(bool value)` dans `StorageService` via `SharedPreferences` (clé `has_selected_language`).
   - Dans `AppProvider._loadLocale()`, si `getLanguage()` vaut `null`, initialiser la langue par défaut selon la locale du système (`PlatformDispatcher.instance.locale.languageCode == 'fr' ? 'fr' : 'en'`), sans la figer tant que l'utilisateur n'a pas validé son choix.
   - Quand `setLocale(...)` est appelé (que ce soit depuis l'onboarding ou depuis `SettingsScreen`), enregistrer également `setHasSelectedLanguage(true)`.

2. **Nouvel écran `lib/screens/language_onboarding_screen.dart`** :
   - Écran épuré, **bilingue simultané dès l'affichage** (`Choose your language / Choisissez votre langue` + sous-titre explicatif dans les deux langues).
   - **2 grandes cartes interactives** :
     - 🇫🇷 **Français**
     - 🇬🇧 **English**
   - Un tap sur une carte applique immédiatement la locale en aperçu (`appProvider.setLocale(...)` ou prévisualisation directe du bouton d'action) et met en valeur la carte sélectionnée (animation douce, bordure primaire, coche).
   - Bouton principal **« Continue / Continuer »** qui valide `setHasSelectedLanguage(true)` et enchaîne avec `Navigator.of(context).pushReplacement(...)` vers `SettingsScreen()` pour la configuration du premier serveur Headscale.

3. **Routage non-intrusif dans [splash_screen.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/screens/splash_screen.dart)** :
   - Dans `_checkCredentials()` :
     - Si `hasServers` est `true` $\rightarrow$ comportement inchangé (`LockScreen` ou `HomeScreen`), **zéro interruption pour les utilisateurs existants**.
     - Si `!hasServers && !hasSelectedLanguage` $\rightarrow$ navigation vers `LanguageOnboardingScreen()`.
     - Si `!hasServers && hasSelectedLanguage` $\rightarrow$ navigation directe vers `SettingsScreen()`.

4. **Tests dédiés (`12.1`)** :
   - Test unitaire sur `StorageService` / `AppProvider` (détection locale par défaut, drapeau `has_selected_language`).
   - Widget test sur `LanguageOnboardingScreen` et le routage initial (bascule FR $\leftrightarrow$ EN, persistance et non-apparition lorsqu'un serveur existe déjà).

---

## ✨ Lot 2 (`12.2`) — Refonte Visuelle & Interactive de la Vue Graphique ACL (`AclGraphWidget`)

### Diagnostic de l'existant ([acl_graph_widget.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/widgets/acl_graph_widget.dart))
- Le style pyramide et le `FiberCurvedEdgePainter` donnent déjà une signature visuelle forte.
- Le « sac de nœuds » en bas vient de 3 facteurs :
  1. **Multiplication des icônes `shared_peer_<A>_<B>`** : chaque paire d'appareils entre utilisateurs crée un nœud autonome en bas et double les longs traits horizontaux.
  2. **Recalcul `GraphView` dans `AnimatedBuilder`** : reconstruire `GraphView` à chaque tick d'animation consomme inutilement du CPU/batterie et fige le layout sans possibilité de réorganiser les icônes au doigt.
  3. **Couloir horizontal unique** : toutes les courbes de liaison se croisent à la même ordonnée `y`, formant un ruban épais difficile à suivre.

### Les 5 améliorations coordonnées retenues (« Effet Wahou » + Zéro Casse)
> [!IMPORTANT]
> **Règles de préservation :** La vue pyramide (`Serveur → Utilisateurs → Machines → Services`), le code couleur (intra-utilisateur, inter-utilisateurs, exit node, structurel rouge/orange) et l'animation « fibre optique » (tirets animés si `online == true`, trait plein sinon) sont **intégralement conservés**.

1. **Séparation Layout / Rendu des Fibres (`CustomPainter` dédié)** :
   - Ne calculer le positionnement `TidierTreeLayoutAlgorithm` qu'**une seule fois** après construction du graphe (`didChangeDependencies` / changement de données).
   - Remplacer la double couche `GraphView` animée par :
     - Un `CustomPainter` (`_FiberEdgesCanvasPainter`) animé par `_animationController` (dessinant uniquement les courbes de Bézier et la fibre optique animée, avec opacité dynamique).
     - Une couche de nœuds/icônes positionnés via `Positioned` dans un `Stack` aux dimensions calculées du graphe.
   - **Bénéfices immédiats** : fluidité 60–120 FPS, consommation batterie réduite, et liberté totale de positionnement manuel.

2. **Regroupement intelligent des `Shared Peer` sous la machine cible** :
   - Remplacer les $N \times M$ nœuds `shared_peer_<id1>_<id2>` isolés par **une seule icône de partage rattachée sous chaque machine partagée** (ou vers son propriétaire) avec un **badge compteur** discret indiquant le nombre de sources autorisées (ex. `×3`).
   - Les machines clientes autorisées pointent vers cette ressource unique, divisant mécaniquement par 2 à 4 le nombre de traits traversants ; le dialogue au tap liste clairement toutes les machines source/cible liées à ce partage.

3. **Étagement vertical propre & couloirs anti-chevauchement** :
   - **Étage 1 (juste sous chaque machine)** : ses ressources propres (`LAN`, `Exit Node`, `Taildrive`).
   - **Étage 2 (en dessous, espacé proprement)** : les icônes de partage inter-utilisateurs (`Shared Peer`) avec **ordonnancement barycentrique** pour limiter les croisements.
   - **Couloirs de courbes** : moduler légèrement la hauteur/courbure de contrôle Bézier selon le type de flux (`LAN`, `Exit`, `Taildrive`, `Peer`) et l'index d'arête afin d'éviter la superposition en ruban horizontal.

4. **Drag & Drop libre des icônes du bas (+ persistance par serveur)** :
   - Chaque icône du bas (et optionnellement via appui long / glisser) devient déplaçable au doigt sur le canevas grâce à un `GestureDetector` (`onPanUpdate`) qui ajuste son offset `(dx, dy)` en direct — **les fibres animées suivent en temps réel** !
   - Sauvegarde locale par serveur dans [storage_service.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/services/storage_service.dart) (`graph_custom_positions_<serverId>` au format JSON `{nodeKey: {dx, dy}}`).
   - Ajout d'un bouton **« Réaligner auto »** (`Icons.auto_fix_high` / `Icons.restart_alt`) dans la barre d'actions de [acl_manager_screen.dart](file:///c:/Users/jeanv/Desktop/Projets/StudioProjects/headscaleManager/lib/screens/acl_manager_screen.dart) pour réinitialiser la disposition sur un serveur.

5. **Mode « Projecteur / Focus » au tap + Filtres rapides discrets** :
   - **Mode Projecteur (Focus)** :
     - Au **tap simple** sur un utilisateur, une machine ou une icône du bas : toutes **ses** liaisons directes et nœuds reliés restent éclairés à 100 % avec animation active ; tout le reste du graphe passe à **~12 % d'opacité**.
     - Un **mini-bandeau flottant** en bas d'écran affiche le nom de l'élément sélectionné + le résumé de ses accès actifs et un bouton **« Détails »** (ouvrant la modale complète actuelle) + **« Tout afficher »** (ou tap dans le vide pour quitter le focus).
   - **Barre de puces filtres rapide (discrète, repliable)** en haut de la vue graphe :
     - `Tout` • `Exit` • `LAN` • `Peers` • `Taildrive` • `En ligne`
     - Permet d'isoler instantanément un type de flux ou uniquement les machines actuellement connectées sans quitter la pyramide.

---

## 🧪 Point de Contrôle 5 (Validation avant merge de `feat/graph-view-and-language-onboarding`)

- [ ] **Analyse statique** : `flutter analyze` $\rightarrow$ `0 issue`.
- [ ] **Tests automatisés (`flutter test`)** :
  - Tests unitaires & widget `LanguageOnboardingScreen` + `SplashScreen` (premier lancement sans serveur vs utilisateur déjà configuré).
  - Tests unitaires de persistance des positions personnalisées par `serverId` dans `StorageService`.
  - Tests de regroupement des `Shared Peer`, calcul des liaisons en mode Focus et filtres par type/statut en ligne.
- [ ] **Tests visuels réels sur appareil** :
  1. Vérifier que la vue pyramide et les tirets animés / traits pleins fonctionnent à l'identique sur un réseau complet.
  2. Tester le **Focus au tap** sur une machine et sur une icône `Shared Peer` / `Exit`.
  3. Déplacer des icônes au doigt (**Drag & Drop**), quitter/revenir sur `View` pour confirmer la persistance par serveur, puis tester **Réaligner auto**.
  4. Tester une installation vierge (ou reset préférences test) pour valider l'écran **Choix de langue FR / EN** avant la saisie serveur.
- [ ] **Documentation finale** : mise à jour de `README.md`, `README.En.md`, `help_screen.dart`, `help_screen_en.dart` et `whats_new_data.dart` pour `v2.7.0`.
