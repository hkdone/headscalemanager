# Headscale Manager - Aide et Guide d'Utilisation

Bienvenue dans le guide d'utilisation de l'application Headscale Manager !

Cette application vous permet de gérer facilement votre serveur Headscale. Ce guide vous aidera à configurer votre serveur et à utiliser l'application.

Telechargement de l'application mobile android : https://play.google.com/store/apps/details?id=com.dkstudio.headscalemanager

Cette application est une application flutter et vous permet de compiler pour IOS,MAC,WEB,Windows au besoin.
Le code est libre d'utilisation.
Sachez toutefois que j'ai publié gratuitement l'application sur le playstore et que je ne suis pas responsable d'une version payante sur applestore qu'un utilisateur pourrais publier.

![AISelect_20251120_140826](https://github.com/user-attachments/assets/c4026256-2474-4ded-bc26-67302d825d54)


## Fonctionnement : API

L'application utilise des appels directs à l'API de Headscale pour toutes les opérations de gestion.

## Tutoriel : Ajouter un appareil et le configurer (avec un client Tailscale)

Voici les étapes complètes pour ajouter un nouvel appareil (nœud) à votre réseau Headscale.

### Étape 1 : Créer un utilisateur

Si ce n'est pas déjà fait, allez dans l'onglet "Utilisateurs" et créez un nouvel utilisateur (par exemple, "mon-user").

### Étape 2 : Enregistrer l'appareil

Il existe deux méthodes principales :

**A) Avec une clé de pré-authentification**

1. Dans l'onglet "Utilisateurs", cliquez sur l'icône de clé et créez une clé pour votre utilisateur. Même si aucune case n'est cochée, il est nécessaire de mettre 1 jour d'expiration de la clé pour générer une clé valide.
2. Notez qu'une clé éphémére deconnectera l'utilisateur aprés le délai.
2. Copiez la commande `tailscale up ...` fournie.
3. Exécutez cette commande sur l'appareil que vous souhaitez ajouter. Il sera automatiquement enregistré et apparaîtra dans votre tableau de bord.

**B) Enregistrement via l'application (pour les clients mobiles)**

1.  **Sur l'appareil client (iOS/Android) :** Dans l'application Tailscale, allez dans les paramètres, sélectionnez "Use alternate server", et collez l'URL de votre serveur Headscale.
2.  **Dans l'application Headscale Manager :** Après avoir effectué l'étape 1, le client Tailscale vous fournira une URL d'enregistrement unique ainsi q'une commande contenant une clé d'enregistrement. Dans l'application Headscale Manager, collez l'URL fournie par le client ou la clé d'enregistrement seule. L'appareil sera enregistré directement via l'API.

### Étape 3 (Optionnel) : Renommer le nœud et gérer ses tags

Une fois le nœud apparu dans le tableau de bord, vous pouvez le configurer. Depuis le **Mode Hybride (v2.5.1+)**, les tags ne sont plus obligatoires pour les appareils personnels : un nœud sans tag reste rattaché directement à l'utilisateur humain (`group:<utilisateur>`), ce qui est idéal pour les clients OIDC mobiles ou les postes utilisateurs. Les tags restent en revanche utiles pour les serveurs/routeurs nécessitant un routage `via` dédié.

1. Allez dans les détails du nœud en cliquant dessus.
2. Utilisez le menu pour le **renommer** (par exemple, `mon-telephone`).
3. Si vous souhaitez lui associer des tags (ex: `tag:user-client`, `tag:user-exit-node`), cliquez sur l'icône de crayon pour **modifier les tags** ou utilisez l'**Assistant de bascule guidée** depuis la fiche du nœud. L'application mettra à jour les tags et les ACLs directement via l'API.

## 1. Prérequis et Installation du Serveur Headscale

Pour utiliser cette application, vous devez disposer d'un serveur Headscale fonctionnel. Voici comment le configurer :

### 1.1. Installation de Headscale avec Docker

Il est recommandé d'installer Headscale via Docker en utilisant l'image officielle `headscale/headscale`. Assurez-vous de configurer la persistance des données en montant les volumes nécessaires.

Exemple de commande Docker (à adapter) :
```
docker run -d --name headscale \
  -v <chemin_local_config>:/etc/headscale \
  -v <chemin_local_data>:/var/lib/headscale \
  -p 8080:8080 \
  headscale/headscale:latest
```

- `<chemin_local_config>` : Chemin sur votre machine hôte où se trouvera le fichier `config.yaml`.
- `<chemin_local_data>` : Chemin sur votre machine hôte pour la persistance des données de Headscale (base de données, etc.).

### 1.2. Fichiers de Configuration

Dans le volume de configuration (`<chemin_local_config>`), vous aurez besoin de deux fichiers :

- **`config.yaml`** : Le fichier de configuration principal de Headscale. Voici un exemple de configuration "clé en main" :
```yaml
server_url: https://<VOTRE_FQDN_PUBLIC>:8081
listen_addr: 0.0.0.0:8080
metrics_listen_addr: 127.0.0.1:9090
grpc_listen_addr: 127.0.0.1:50443
grpc_allow_insecure: false
noise:
  private_key_path: /var/lib/headscale/noise_private.key
prefixes:
  v4: 100.64.0.0/10
  v6: fd7a:115c:a1e0::/48
  allocation: sequential
derp:
  server:
    enabled: false
    region_id: 999
    region_code: "headscale"
    region_name: "Headscale Embedded DERP"
    verify_clients: true
    stun_listen_addr: "0.0.0.0:3478"
    private_key_path: /var/lib/headscale/derp_server_private.key
    automatically_add_embedded_derp_region: true
    ipv4: 1.2.3.4
    ipv6: 2001:db8::1
  urls:
    - https://controlplane.tailscale.com/derpmap/default
  paths: []
  auto_update_enabled: true
  update_frequency: 24h
disable_check_updates: false
ephemeral_node_inactivity_timeout: 30m
database:
  type: sqlite
  debug: false
  gorm:
    prepare_stmt: true
    parameterized_queries: true
    skip_err_record_not_found: true
    slow_threshold: 1000
  sqlite:
    path: /var/lib/headscale/db.sqlite
    write_ahead_log: true
    wal_autocheckpoint: 1000
acme_url: https://acme-v02.api.letsencrypt.org/directory
acme_email: ""
tls_letsencrypt_hostname: ""
tls_letsencrypt_cache_dir: /var/lib/headscale/cache
tls_letsencrypt_challenge_type: HTTP-01
tls_letsencrypt_listen: ":http"
tls_cert_path: ""
tls_key_path: ""
log:
  level: info
  format: text
policy:
   mode: database
   path: ""
dns:
  magic_dns: true
  base_domain: <VOTRE_DOMAINE_DE_BASE>.com
  override_local_dns: false
  nameservers:
    global:
      - 1.1.1.1
      - 1.0.0.1
      - 2606:4700:4700::1111
      - 2606:4700:4700::1001
    split:
      {}
  search_domains: []
  extra_records: []
unix_socket: /var/run/headscale/headscale.sock
unix_socket_permission: "0770"
logtail:
  enabled: false
randomize_client_port: false
preauthkey_expiry: 5m
routes:
   enabled: true
```

**N'oubliez pas de remplacer `<VOTRE_FQDN_PUBLIC>` par le nom de domaine public que vous utiliserez.**



### 1.3. Configuration d'un Proxy Inverse (Recommandé)

Pour des raisons de sécurité et d'accessibilité, il est fortement recommandé de placer votre serveur Headscale derrière un proxy inverse (comme Nginx, Caddy, ou Traefik).

Assurez-vous que :
- Vous avez un **FQDN (Fully Qualified Domain Name) public** (ex: `headscale.mondomaine.com`).
- Vous avez un **certificat SSL/TLS valide** pour ce FQDN (ex: via Let's Encrypt).
- Le proxy inverse redirige le **port externe HTTPS (8081)** vers le **port interne HTTP (8080)** de votre conteneur Headscale.

### 1.4. Génération de la Clé API Headscale

Une fois votre serveur Headscale opérationnel et accessible via votre FQDN public, vous devrez générer une clé API pour que l'application puisse s'y connecter.

Connectez-vous à votre serveur Headscale (par exemple, via SSH sur la machine hôte de Docker) et utilisez la commande :
```
headscale apikeys create
```

**Gardez précieusement cette clé API unique dans un gestionnaire de mots de passe.** Elle est essentielle pour l'authentification de l'application.

## 2. Configuration de l'Application

Dans l'application Headscale Manager :

1.  Allez dans l'écran **Paramètres** (icône d'engrenage en haut à droite).
2.  Entrez l'**adresse publique de votre serveur Headscale** (votre FQDN public, ex: `https://headscale.mondomaine.com`).
3.  Collez la **clé API** que vous avez générée précédemment. Ce champ est masqué pour des raisons de sécurité.
4.  Sauvegardez les paramètres. L'application redémarrera pour appliquer les nouveaux paramètres.

## 3. Utilisation de l'Application

L'application est divisée en plusieurs sections accessibles via la barre de navigation inférieure :

### 3.1. Tableau de Bord (Dashboard)

Cet écran affiche un aperçu de l'état de votre réseau Headscale. Vous y trouverez des informations sur le nombre de nœuds en ligne/hors ligne, le nombre d'utilisateurs, etc. Les nœuds sont regroupés par utilisateur et peuvent être développés pour afficher plus de détails. Taper sur un nœud vous mènera à son écran de détails (`Détails du Nœud`).

**Boutons et Fonctionnalités :**
- **Développer/Réduire les groupes d'utilisateurs :** Tapez sur le nom d'un utilisateur pour afficher ou masquer les nœuds qui lui sont associés.
- **Afficher les détails du nœud :** Tapez sur n'importe quel nœud dans la liste pour naviguer vers son écran de détails (`Détails du Nœud`).
- **Gérer les clés d'API (icône 'api') :** Ouvre un écran pour gérer les clés d'API de votre serveur Headscale.

### 3.2. Utilisateurs (Users)

Gérez les utilisateurs de votre serveur Headscale. Vous pouvez voir la liste des utilisateurs existants, en créer de nouveaux et les supprimer.

**Boutons et Fonctionnalités :**
- **Ajouter Utilisateur (icône '+' en bas à droite) :** Ouvre un dialogue pour créer un nouvel utilisateur. Entrez simplement le nom d'utilisateur souhaité. L'application ajoutera automatiquement `le suffixe de domaine de votre serveur Headscale (par exemple, "@votre_domaine.com")` au nom d'utilisateur si non présent.
- **Gérer les clés de pré-authentification (icône 'vpn_key' en bas à droite) :** Ouvre un écran pour gérer les clés de pré-authentification de votre serveur Headscale.
- **Supprimer Utilisateur (icône de poubelle à côté de chaque utilisateur) :** Supprime l'utilisateur sélectionné. Une confirmation vous sera demandée. Notez que la suppression échouera si l'utilisateur possède encore des appareils.
- **Détails Utilisateur (clic sur un utilisateur) :** Affiche les détails de l'utilisateur, y compris les nœuds qui lui sont associés et les clés de pré-authentification.

### 3.3. ACLs (Access Control Lists)

Cette section vous permet de générer et de gérer la politique de contrôle d'accès de votre réseau.

> **Note Importante :** L'ajout d'un ou plusieurs utilisateurs peut nécessiter une mise à jour de la politique ACL pour que leurs appareils fonctionnent correctement.

**Principe de base : Isolation Stricte par Utilisateur**

Le générateur de politique de cette application est basé sur un principe de sécurité fondamental : **chaque utilisateur est isolé dans sa propre "bulle"**. Par défaut :
- Les appareils d'un utilisateur ne peuvent communiquer qu'avec les autres appareils de ce même utilisateur.
- Si un utilisateur possède un **exit node**, seuls ses propres appareils peuvent l'utiliser.
- Si un utilisateur partage un **sous-réseau local**, seuls ses propres appareils peuvent y accéder.
- Jean ne peut pas voir ou contacter les appareils, exit nodes ou sous-réseaux de Clarisse, et vice-versa.

**Moteurs ACL (Paramètres → Moteur de génération ACL — isolé par serveur) :**

| Moteur | Usage |
|---|---|
| **Legacy** | Tags fusionnés (`tag:user-client;exit-node`) — anciennes configs |
| **Standard** | Tags séparés (`tag:user-client`, `tag:user-exit-node`, `tag:user-lan-sharer`) — Headscale < 0.29 ou préférence explicite |
| **Grants V29** | Grants Headscale ≥ 0.29 avec routage **`via`** — recommandé si plusieurs utilisateurs partagent le même CIDR LAN |
| **Sans Tags (`tagless`)** | Architecture sans tags (`group:<utilisateur>` + alias `hosts: host-<user>-<node>`), émet automatiquement **`grants`** (≥ 0.29) ou **`acls`** (< 0.29), épure `tagOwners` aux seuls tags actifs et tolère les parcs hybrides |

L'écran ACL propose **quatre onglets** :
- **Grants** : visualisation et édition des grants réseau (`ip` + `via` ou directs sans `via`) et Taildrive, ainsi que le **Composeur de grants** (Headscale ≥ 0.29, ouvert également en mode **Sans Tags** avec choix `group:`, `host-*` et routeurs sans tag directs).
- **ACLs** : exceptions classiques (`acls`) et autorisations spécifiques nœud-à-nœud (compatibles avec ou sans tags).
- **SSH** : gestionnaire visuel des règles **Tailscale SSH** (`"ssh": [...]`) avec bouton rapide **« Modèle Sans Tag (self) »** (`autogroup:member` → `autogroup:self`), cibles `group:<user>` et validation stricte (`autogroup:self` ou `tag:` lorsque `src != dst`).
- **JSON** : éditeur **HuJSON** complet (commentaires `//`, `/* */` et virgules finales) synchronisé en direct avec le serveur, avec bannière persistante **Appliquer / Annuler** et détection des orphelins (`PolicyOrphanCleaner`).

**Vue Puzzle (Builder) & Commentaires sanctuarisés :**
- La **Vue Puzzle** organise les règles en trois colonnes (`Source | Via | Destination`), sépare les alias hôtes **`host-<user>-<node>`** des routeurs **`VIA`**, et génère automatiquement au format **`grants`** dès que le moteur est `Grants V29` ou `Sans Tags` sur Headscale ≥ 0.29.
- Tout nom donné à une règle dans le Puzzle génère un commentaire `// <nom>` juste au-dessus du bloc JSON correspondant — et inversement, tout commentaire `//` présent avant une règle sur le serveur nomme automatiquement la règle dans le Puzzle.

**Sécurité des exports & Outils avancés (v2.3–v2.6.0) :**
- **4ème Moteur `Sans Tags` (`tagless`) & Constructeurs adaptés (v2.6.0) :** Permet d'administrer un parc 100 % sans tags (ou en transition) sans blocage ni popup forcée `Grants V29`, tout en préservant et adaptant les règles personnalisées existantes via `PolicyPreserver` (remplacement des tags morts par `group:`, déduplication inter-moteurs bornée, et **garde-fou anti-élargissement** lors du retrait de `via` si plusieurs utilisateurs partagent le même Exit Node ou CIDR LAN).
- **Mode Hybride Zéro-Coupure (v2.5.1+) :** Prise en charge simultanée des machines taguées (`tagged-devices`) et des machines sans tag (OIDC ou locales via `group:<utilisateur>`) dans `Standard` et `Grants V29`. Génère automatiquement les alias `hosts` (`host-<user>-<node>`), adapte le routage `via` (tagué) vs direct (sans tag), hybridation automatique des règles inter-utilisateurs existantes, et offre le réglage *Paramètres → Inclure les nœuds sans tags (Mode Hybride)* (activé par défaut).
- **Centre d'Assistance à la Bascule Guidée (v2.5.2+) :** Accessible sans intrusion depuis *Paramètres → Ouvrir l'assistant de bascule guidée*, le menu `⋮` (ou la bannière moteur) de l'écran *ACLs*, et la fiche d'un Nœud (*Détails du Nœud* / *Modifier les tags*). Propose 3 parcours guidés :
  - **Parcours A (Taggé → Sans Tag / OIDC)** en 3 étapes : préparation du filet ACL hybride, déconnexion/commande `tailscale up --force-reauth` pré-remplie (routes incluses), puis **régénération ACL automatique** et vérification en direct dans le simulateur.
  - **Parcours B (Sans Tag → Taggé)** en 1 clic API avec préservation et régénération ACL immédiate.
  - **Parcours C (Serveur)** : audit d'alignement et bascule `Grants V29` / `Standard` avec simulation post-bascule.
- **Arrêt de l'auto-tagging forcé (v2.5.2+) :** Les clés PreAuthKey, enregistrements d'appareils, déplacements de nœuds et approbations de routes conservent par défaut vos appareils personnels sans tag (conversion en routeur tagué uniquement sur choix explicite).
- **Fusion non-destructive (`PolicyPreserver`) :** lors des régénérations automatiques, les blocs serveur manuels (`ssh`, `tests`, `hosts`, `ipsets`, `derpMap`, `randomizeClientPort`, `nodeAttrs` non-Taildrive) et les règles personnalisées/OIDC inter-utilisateurs sont préservés.
- **Diff Visuel ligne-par-ligne (`PolicyDiffDialog`) :** avant chaque publication (depuis l'écran ACL, le Centre de bascule ou la Vue Puzzle), un comparateur coloré (`+` vert / `-` rouge) compare votre brouillon à la politique réellement en ligne sur le serveur (avec filtre *"Afficher uniquement les différences"* et résumé par section au-delà de 1500 lignes).
- **Simulateur de flux ACL :** vérifiez en lecture seule si une machine source peut joindre une destination/port (`AUTORISÉ` avec routeur `via` ou `BLOQUÉ`), avec résolution complète de `hosts`, `"user@"`, emails OIDC et `autogroup:member`, et épinglage facultatif dans `"tests"` (Headscale ≥ 0.29, port numérique unique + validation pré-export).
- **Diagnostic & Alignement ACL (v2.5+) :** inspecte les comptes Locaux/OIDC, les groupes Policy v2 (`"nom@"`), les `tagOwners`, les tags legacy/avec points et les noms DNS-1123, puis répercute les corrections en cascade dans les règles et partages (avec aperçu Diff) en tenant compte de la version serveur et du moteur actif. Un bandeau rouge d'avertissement signale également les serveurs obsolètes (`≤ 0.27`, règle $N-2$).
- **Comptes OIDC :** prise en charge multi-identifiants (`name`, `email`, `displayName`) et repli `group:` pour les appareils OIDC non tagués.
- **Vue Graphique interactive (`View`, v2.7.0) :** topologie en pyramide avec fibres optiques animées (tirets mobiles en ligne / trait plein hors ligne), **Mode Projecteur / Focus** au tap (avec mini-bandeau *Détails*), filtres rapides (`Tout`, `Exit`, `LAN`, `Peers`, `Taildrive`, `En ligne`), regroupement des `Shared Peer` sous la machine cible avec badge `×N`, centrage symétrique automatique et **Drag & Drop libre** des icônes du bas persisté par serveur (+ bouton *Réaligner auto*).
- **Sélecteur de langue FR / EN à l'installation (v2.7.0) :** au tout premier lancement sans serveur configuré, un écran bilingue simultané permet de choisir l'anglais ou le français avant d'accéder aux Paramètres.

**Workflow d'utilisation de la page ACL :**

La page ACL a deux fonctions principales :

1.  **Générer la politique de base sécurisée :**
    - Appuyez sur le bouton **Générer la Politique**.
    - L'application va analyser tous vos utilisateurs et appareils et créer une politique ACL sécurisée basée sur le principe d'isolation décrit ci-dessus.
    - La politique générée s'affiche dans le champ de texte pour inspection.
    - Utilisez le menu (⋮) et sélectionnez **Exporter vers le serveur** pour appliquer les règles.

2.  **Créer des exceptions pour la maintenance :**
    - Si vous avez besoin d'autoriser temporairement un appareil de Jean à communiquer avec un appareil de Clarisse, utilisez la section **Autorisations Spécifiques**.
    - Sélectionnez un tag `Source` et un tag `Destination`.
    - Cliquez sur **Ajouter et Appliquer**.
    - La politique sera **automatiquement mise à jour et appliquée** sur le serveur pour autoriser cette communication spécifique.
    - Pour retirer l'autorisation, cliquez simplement sur la croix (x) de la règle active.

### 3.4. Testeur ACL (ACL Tester)

Cette nouvelle page, accessible via un bouton dédié, vous permet de tester et de visualiser l'impact de différentes politiques ACL sans les appliquer directement à votre serveur Headscale. C'est un environnement sûr pour expérimenter.

**Fonctionnalités :**
- **Génération de Politique :** Similaire à la page ACL principale, vous pouvez générer une politique basée sur vos utilisateurs et nœuds existants.
- **Règles Temporaires :** Ajoutez et supprimez des règles temporaires pour voir comment elles affectent la politique générée.
- **Visualisation Instantanée :** La politique ACL résultante est affichée en temps réel dans un champ de texte, vous permettant de l'inspecter.
- **Exportation Optionnelle :** Une fois satisfait du résultat, vous pouvez choisir d'exporter la politique vers votre serveur Headscale.

### 3.5. Détails Utilisateur

Cet écran affiche les informations détaillées d'un utilisateur et liste tous les appareils (nœuds) qui lui sont associés.

**Boutons et Fonctionnalités :**
- **Enregistrer un nouvel appareil (bouton central) :** Ouvre un dialogue en deux étapes pour enregistrer un nouvel appareil sous cet utilisateur. La première étape fournit une commande `tailscale up` à exécuter sur l'appareil, et la seconde étape génère la commande `headscale nodes register` à exécuter sur votre serveur Headscale après avoir collé le lien web obtenu.
- **Gestion des Nœuds (pour chaque appareil listé) :** Chaque nœud est affiché avec son statut en ligne/hors ligne. Taper sur un nœud vous mènera à son écran de détails (`Détails du Nœud`). Un menu contextuel (icône "trois points" ou "plus") offre des actions spécifiques pour chaque nœud.

### 3.6. Détails du Nœud

Cet écran affiche toutes les informations détaillées d'un nœud spécifique, y compris son FQDN (construit dynamiquement à partir du nom du nœud et du domaine de base de votre serveur Headscale), ses adresses IP, ses routes annoncées et ses tags.

**Boutons et Fonctionnalités :**
- **Modifier les Tags (icône de crayon dans l'AppBar) :** Ouvre un dialogue pour modifier les tags associés au nœud. Vous entrez les tags sous forme de liste séparée par des virgules. L'application mettra à jour les tags directement via l'API.
- **Menu d'Actions (icône "trois points" ou "plus" à côté de chaque nœud dans les listes) :** Ce menu contextuel offre plusieurs actions pour le nœud :
  - **Renommer l'appareil :** Permet de changer le nom affichable du nœud.
  - **Déplacer l'appareil :** Permet de transférer le nœud vers un autre utilisateur.
  - **Activer le nœud de sortie :** Affiche une commande `tailscale up --advertise-exit-node` pour configurer le nœud comme nœud de sortie. Cette commande doit être exécutée manuellement sur l'appareil.
  - **Désactiver le nœud de sortie :** Désactive la fonctionnalité de nœud de sortie via l'API.
  - **Partager le sous-réseau local :** Ouvre un dialogue pour entrer un sous-réseau CIDR. Affiche une commande `tailscale up --advertise-routes` pour annoncer le sous-réseau. Cette commande doit être exécutée manuellement sur l'appareil.
  - **Désactiver les routes de sous-réseau :** Désactive les routes de sous-réseau annoncées via l'API.
  - **Expirer la session (Déconnecter sans supprimer) :** Coupe immédiatement la session du nœud côté serveur sans le supprimer ni perdre ses tags, IPs et routes *(accessible également depuis le menu contextuel de la liste des nœuds d'un utilisateur)*. L'appareil devra être réauthentifié (`tailscale up`) pour se reconnecter.
  - **Supprimer l'appareil :** Supprime le nœud du serveur Headscale après confirmation.

**Note Importante sur les Modifications des Nœuds :**
Toute modification apportée à un nœud (ajout, renommage, déplacement, modification des tags, activation/désactivation de routes) via cette application est enregistrée immédiatement dans la base de données de Headscale. Cependant, pour que ces changements soient réellement pris en compte par les autres nœuds du réseau et que la nouvelle configuration soit propagée, il est souvent nécessaire de redémarrer le service Headscale sur votre serveur. Headscale pousse les informations de sa base de données aux autres nœuds principalement au démarrage du service.

### 3.7. Vue d'ensemble du réseau

Cet écran, accessible depuis la barre de navigation, offre une vue dynamique et en temps réel de votre topologie réseau du point de vue de l'appareil actuel. Il est particulièrement utile pour diagnostiquer les connexions et vérifier quel `exit node` est utilisé.

**Fonctionnalités principales :**
- **Sélecteur de Nœud Actuel :** En haut de la page, un menu déroulant vous permet de sélectionner l'appareil que vous considérez comme votre point de départ.
- **Visualisation du Chemin :** Un graphique simple montre le chemin réseau depuis votre appareil vers Internet. Si le trafic passe par un `exit node` de votre réseau Headscale, celui-ci sera affiché comme intermédiaire.
- **Détection d'Exit Node :** La page effectue un `traceroute` vers une destination publique (Google DNS) pour cartographier les sauts. Si l'un des sauts correspond à l'adresse IP d'un de vos nœuds, ce dernier est identifié comme l'exit node en cours d'utilisation.
- **Statut des Pings :** Une liste de tous les autres nœuds de votre réseau s'affiche avec leur statut (en ligne/hors ligne) et la latence moyenne, vous donnant un aperçu rapide de la connectivité globale.
- **Détails du Traceroute :** Une section dépliable vous montre le résultat brut du `traceroute`, listant chaque saut (adresse IP) entre votre appareil et la destination finale.

### 3.8. Commandes Clients

Cette page fournit une bibliothèque de commandes en ligne de commande (`CLI`) pour le client Tailscale. Elle est conçue pour vous aider à trouver rapidement la commande dont vous avez besoin pour diverses tâches, sans avoir à mémoriser toutes les options.

**Fonctionnalités :**
- **Filtres :** Vous pouvez filtrer les commandes par plateforme (Windows/Linux) et par catégorie (Connexion, Routage, Dépannage, etc.).
- **Commandes dynamiques :** Certaines commandes sont pré-remplies avec les informations de votre serveur (URL, nœuds existants, etc.) pour vous faire gagner du temps.
- **Configuration et Copie :** Pour les commandes complexes, une boîte de dialogue vous permet de configurer les paramètres avant de copier la commande finale dans votre presse-papiers.

### 3.9. Clés de Pré-authentification

Cet écran (accessible via le bouton `vpn_key` sur l'écran Utilisateurs) vous permet de visualiser, créer et expirer des clés de pré-authentification. Ces clés sont utilisées pour enregistrer
de nouveaux appareils sans intervention manuelle sur le serveur.

**Boutons et Fonctionnalités :**
- **Créer Clé (icône '+' en bas à droite) :** Ouvre un dialogue pour créer une nouvelle clé de pré-authentification. Vous pouvez spécifier l'utilisateur, si elle est réutilisable, éphémère, sa durée d'expiration en jours, ainsi que l'interrupteur optionnel **« Associer des tags ACL (Serveur / Infrastructure) »** (désactivé par défaut pour laisser l'appareil rattaché à l'utilisateur humain sans tag). Après création, une commande `tailscale up` est affichée pour enregistrer un client.
- **Expirer Clé (icône de poubelle à côté de chaque clé) :** Fait expirer une clé de pré-authentification existante après confirmation.
- **Expirer toutes les clés (icône 'delete_sweep' en bas à droite) :** Fait expirer toutes les clés de pré-authentification existantes après confirmation.

Pour toute question ou problème, veuillez consulter la documentation officielle de Headscale ou les ressources de la communauté.

### 3.10. Paramètres

Cet écran vous permet de configurer l'application pour qu'elle se connecte à votre serveur Headscale.

**Champs et Fonctionnalités :**
- **URL du Serveur :** Entrez l'adresse publique (FQDN) de votre serveur Headscale (ex: `https://headscale.mondomaine.com`). Une alerte s'affiche si une URL `http://` non chiffrée est utilisée hors réseau local.
- **Clé API :** Collez la clé API unique que vous avez générée depuis votre serveur Headscale. Ce champ est masqué et stocké dans le coffre sécurisé du système.
- **Moteur ACL (isolé par serveur) :** Choix entre `Legacy`, `Standard`, `Grants V29` (si serveur ≥ 0.29) et **`Sans Tags`** (`group:`/`hosts:` sans tags forcés, `grants` ≥ 0.29 ou `acls` < 0.29), mémorisé indépendamment pour chaque serveur configuré.
- **Inclure les nœuds sans tags (Mode Hybride) :** Relie automatiquement les appareils personnels sans tag à leur flotte utilisateur via `group:<utilisateur>` (activé par défaut ; désactivez uniquement pour mettre ces nœuds en quarantaine).
- **Ouvrir l'assistant de bascule guidée :** Accède au Centre d'Assistance nœud par nœud (Taggé ↔ Sans tag / OIDC) avec test en direct.
- **Diagnostic & Alignement ACL :** Inspecte identités Local/OIDC, groupes (`"nom@"`), `tagOwners` et noms DNS-1123 avec aperçu Diff.
- **Migration Grants V29 / Rollback :** Wizard guidé dans la zone Danger avec détection préalable des conflits CIDR avant rollback.
- **Maintenance — Attribuer les IPs manquantes (Backfill IPs) :** Après confirmation explicite (`confirmed=true`), recalcule les adresses IPv4/IPv6 manquantes ou hors-plage des nœuds existants par rapport à `config.yaml` (ex: après activation d'IPv6).
- **Sécurité de l'application (`Sécurité`) :** Code PIN à 4 ou 6 chiffres (haché en **PBKDF2-HMAC-SHA256 salé**, avec blocage anti-bruteforce après 5 échecs), déverrouillage biométrique et verrouillage automatique configurable lors du passage en arrière-plan.

### 3.11. Partages Taildrive (Headscale ≥ 0.29)

- Gérez vos partages de dossiers WebDAV entre nœuds depuis le menu de l'écran ACL (**Partages Taildrive**).
- L'application injecte automatiquement les blocs `nodeAttrs` (`cap:taildrive`) et `grants` (`tailscale.com/cap/drive`) nécessaires sans écraser les autres attributs de nœuds présents sur le serveur.

### 3.12. Gestion des clés API

Cet écran (accessible via le bouton `api` sur l'écran du tableau de bord) vous permet de visualiser, créer, et supprimer des clés d'API. Ces clés sont utilisées pour authentifier les requêtes à l'API de Headscale.

**Boutons et Fonctionnalités :**
- **Créer Clé (icône '+' en bas à droite) :** Ouvre un dialogue pour créer une nouvelle clé d'API. La nouvelle clé sera affichée à l'écran et devra être copiée immédiatement, car elle ne sera plus visible par la suite.
- **Expirer Clé (icône d'horloge à côté de chaque clé) :** Fait expirer une clé d'API existante après confirmation.
- **Supprimer Clé (icône de poubelle à côté de chaque clé) :** Supprime une clé d'API existante après confirmation.

## 4. Fonctionnalités Avancées

Cette section décrit les fonctionnalités avancées qui simplifient la gestion de la sécurité et la surveillance de votre réseau.

### 4.1. Gestion des Permissions Simplifiée (ACLs)

Headscale Manager introduit plusieurs mécanismes pour rendre la gestion des listes de contrôle d'accès (ACLs) plus intuitive et moins sujette aux erreurs.

#### A. Automatisation depuis le Tableau de Bord

Le tableau de bord est désormais votre centre de commande pour les permissions courantes. Lorsque des nœuds demandent à partager des sous-réseaux ou à devenir un "Exit Node", des icônes d'avertissement apparaissent.

*   **Approbation en un clic (respectueuse des appareils sans tag) :**
    *   **Sur un nœud déjà tagué :** l'application ajoute la capacité demandée (`-lan-sharer` / `-exit-node`), approuve les routes et régénère automatiquement la politique ACL.
    *   **Sur un nœud sans tag :** une boîte de dialogue vous propose par défaut **« Approuver sans tag (Recommandé) »** (approbation via `group:<utilisateur>` en Mode Hybride) ou **« Convertir en routeur tagué »** (uniquement nécessaire si deux utilisateurs partagent exactement le même CIDR LAN avec `via`).
    *   **Avantage :** Plus besoin de modifier manuellement les tags ou de convertir vos appareils personnels en `tagged-devices` : tout reste synchronisé et sécurisé en une seule action.

*   **Nettoyage intelligent :**
    *   **Ce que ça fait :** Si un client désactive le partage de route ou la fonction d'exit node, une icône d'avertissement bleue apparaît. Le bouton de nettoyage permet de :
        1.  **Retirer les tags** devenus obsolètes.
        2.  **Supprimer les routes** qui ne sont plus annoncées.
        3.  **Régénérer et appliquer la politique ACL** pour révoquer les anciennes permissions.
    *   **Avantage :** Maintient votre configuration ACL propre et synchronisée avec l'état réel de vos clients.

#### B. Autorisations Spécifiques (Exceptions ACL)

La page "ACLs" contient une section puissante : **"Autorisations Spécifiques"**. Son but est de créer des exceptions à la règle d'isolation stricte par utilisateur.

*   **Cas d'usage :** Permettre à un appareil de l'utilisateur "Jean" d'accéder à un service hébergé sur un appareil de l'utilisatrice "Clarisse".

*   **Comment ça marche :**
    1.  **Sélectionnez la Source et la Destination :** Choisissez le nœud source (celui qui initie la connexion) et le nœud destination. L'application utilise le premier tag de chaque nœud pour créer la règle.
    2.  **Spécifiez le Port :** Entrez le port ou la plage de ports de destination (ex: `80`, `443`, `1000-2000`).
    3.  **Ajouter et Appliquer :** En cliquant sur ce bouton, la politique ACL est **immédiatement régénérée et appliquée** au serveur, incluant cette nouvelle règle d'exception.

*   **Cas Spécifique : Accès aux Sous-réseaux Partagés**
    *   Si le nœud de destination partage un ou plusieurs sous-réseaux (il a le tag `;lan-sharer`), une boîte de dialogue s'ouvrira pour vous demander quel type d'accès donner :
        *   **Accès Complet :** Autorise le nœud source à accéder à l'intégralité de tous les sous-réseaux partagés par la destination.
        *   **Accès Personnalisé :** Vous permet de spécifier des adresses IP uniques, des plages d'IP (ex: `192.168.1.10-192.168.1.20`) et des ports spécifiques à l'intérieur de ces sous-réseaux.
    *   Cela offre un contrôle très fin sur les permissions d'accès aux réseaux locaux partagés.

### 4.2. Notifications et Surveillance

#### A. Notifications en Tâche de Fond

Pour être informé des événements importants sans avoir à ouvrir l'application :

1.  **Activation :** Allez dans **Paramètres** et activez l'interrupteur **"Notifications en arrière-plan"**.
2.  **Fonctionnement :** L'application vérifiera l'état de votre réseau toutes les 15 minutes (si une connexion réseau est disponible) et vous enverra une notification push si :
    *   Un nœud nécessite une **approbation** pour de nouvelles routes.
    *   Un nœud nécessite un **nettoyage** de sa configuration.

#### B. Surveillance du Statut par Nœud

Si vous avez des appareils critiques (un serveur, une passerelle...), vous pouvez être notifié spécifiquement de leurs changements de statut.

1.  **Activation :** Naviguez vers la page de **détails d'un nœud**.
2.  Activez l'interrupteur **"Surveiller le statut"**.
3.  **Fonctionnement :** La tâche de fond vous enverra une notification chaque fois que ce nœud passera de "en ligne" à "hors ligne", ou vice-versa.

### 4.3. Cybersécurité & Résilience Réseau

- **Chiffrement local & PIN renforcé :** Dérivation de clé PIN via **PBKDF2-HMAC-SHA256** (migration transparente des anciens PINs), support 4 ou 6 chiffres, temporisation anti-bruteforce après 5 tentatives erronées et verrouillage automatique en arrière-plan.
- **Protection réseau :** Timeouts de 20s sur toutes les requêtes API Headscale, encodage strict des paramètres d'URL (`Uri.encodeComponent`), avertissement sur les connexions HTTP en clair, et diagnostic Internet opt-in (aucune requête vers un service tiers sans action explicite de l'utilisateur).
- **Compatibilité PreAuthKey v0.28+ :** Gestion unifiée de l'expiration et de l'identification des clés par ID selon la version de Headscale détectée.
