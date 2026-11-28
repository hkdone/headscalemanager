# Headscale Manager - Help and User Guide

Welcome to the Headscale Manager application user guide!

This application allows you to easily manage your Headscale server. This guide will help you configure your server and use the application.

Download the android mobile application: https://play.google.com/store/apps/details?id=com.dkstudio.headscalemanager

This application is a flutter application and allows you to compile for IOS, MAC, WEB, Windows as needed.
The code is free to use.
However, please be aware that I have published the application for free on the Play Store and I am not responsible for any paid version on the App Store that a user might publish.

![AISelect_20251120_140826](https://github.com/user-attachments/assets/9f88d2b5-77b6-4129-bed5-70f32e558765)


## How it works: API

The application uses direct calls to the Headscale API for all management operations.

## Tutorial: Add a device and configure it (with a Tailscale client)

Here are the complete steps to add a new device (node) to your Headscale network.

### Step 1: Create a user

If you haven\'t already, go to the "Utilisateurs" (Users) tab and create a new user (for example, "my-user").

### Step 2: Register the device

There are two main methods:

**A) With a pre-authentication key**

1. In the "Utilisateurs" (Users) tab, click on the key icon and create a key for your user. Even if no box is checked, it is necessary to set a 1-day expiration for the key to generate a valid key.
2. Note that an ephemeral key will disconnect the user after the time limit.
3. Copy the provided `tailscale up ...` command.
4. Run this command on the device you want to add. It will be automatically registered and will appear on your dashboard.

**B) Registration via the application (for mobile clients)**

1.  **On the client device (iOS/Android):** In the Tailscale application, go to settings, select "Use alternate server", and paste the URL of your Headscale server.
2.  **In the Headscale Manager application:** After completing step 1, the Tailscale client will provide you with a unique registration URL as well as a command containing a registration key. In the Headscale Manager application, paste the URL provided by the client or the registration key alone. The device will be registered directly via the API.

### Step 3 (Optional): Rename the node and manage tags

Once the node appears on the dashboard, you can configure it. Since **Hybrid Mode (v2.5.1+)**, tags are optional for personal devices: a tagless node remains owned directly by the human user (`group:<user>`), which is ideal for OIDC mobile clients or personal workstations. Tags remain useful for servers/routers requiring dedicated `via` routing.

1. Go to the node details by clicking on it.
2. Use the menu to **renommer** (rename) it (for example, "my-phone").
3. If you want to attach tags (e.g., `tag:user-client`, `tag:user-exit-node`), click the pencil icon to **modifier les tags** (edit tags) or open the **Guided Migration Assistant** directly from the node details screen. The application will update tags and ACLs via the API.

## 1. Prerequisites and Headscale Server Installation

To use this application, you must have a functional Headscale server. Here\'s how to set it up:

### 1.1. Installing Headscale with Docker

It is recommended to install Headscale via Docker using the official `headscale/headscale` image. Make sure to configure data persistence by mounting the necessary volumes.

Example Docker command (to be adapted):
```
docker run -d --name headscale \
  -v <local_config_path>:/etc/headscale \
  -v <local_data_path>:/var/lib/headscale \
  -p 8080:8080 \
  headscale/headscale:latest
```

- `<local_config_path>`: Path on your host machine where the `config.yaml` file will be located.
- `<local_data_path>`: Path on your host machine for Headscale data persistence (database, etc.).

### 1.2. Configuration Files

In the configuration volume (`<local_config_path>`), you will need two files:

- **`config.yaml`**: The main configuration file for Headscale. Here is a "turnkey" configuration example:
```yaml
server_url: https://<YOUR_PUBLIC_FQDN>:8081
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
  base_domain: <YOUR_BASE_DOMAIN>.com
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

**Don\'t forget to replace `<YOUR_PUBLIC_FQDN>` with the public domain name you will be using.**

### 1.3. Configuring a Reverse Proxy (Recommended)

For security and accessibility reasons, it is highly recommended to place your Headscale server behind a reverse proxy (like Nginx, Caddy, or Traefik).

Make sure that:
- You have a **public FQDN (Fully Qualified Domain Name)** (e.g., `headscale.mydomain.com`).
- You have a **valid SSL/TLS certificate** for this FQDN (e.g., via Let\'s Encrypt).
- The reverse proxy redirects the **external HTTPS port (8081)** to the **internal HTTP port (8080)** of your Headscale container.

### 1.4. Generating the Headscale API Key

Once your Headscale server is operational and accessible via your public FQDN, you will need to generate an API key so that the application can connect to it.

Connect to your Headscale server (e.g., via SSH on the Docker host machine) and use the command:
```
headscale apikeys create
```

**Keep this unique API key safe in a password manager.** It is essential for application authentication.

## 2. Application Configuration

In the Headscale Manager application:

1.  Go to the **Paramètres** (Settings) screen (gear icon in the top right).
2.  Enter the **public address of your Headscale server** (your public FQDN, e.g., `https://headscale.mydomain.com`).
3.  Paste the **API key** you generated earlier. This field is hidden for security reasons.
4.  Save the settings. The application will restart to apply the new settings.

## 3. Using the Application

The application is divided into several sections accessible via the bottom navigation bar:

### 3.1. Tableau de Bord (Dashboard)

This screen displays an overview of the status of your Headscale network. You will find information on the number of online/offline nodes, the number of users, etc. Nodes are grouped by user and can be expanded to show more details. Tapping on a node will take you to its details screen (`Détails du Nœud` - Node Details).

**Buttons and Features:**
- **Expand/Collapse user groups:** Tap on a user\'s name to show or hide the nodes associated with them.
- **Show node details:** Tap on any node in the list to navigate to its details screen (`Détails du Nœud` - Node Details).
- **Manage API keys (icon \'api\'):** Opens a screen to manage your Headscale server\'s API keys.

### 3.2. Utilisateurs (Users)

Manage your Headscale server\'s users. You can see the list of existing users, create new ones, and delete them.

**Buttons and Features:**
- **Ajouter Utilisateur** (Add User) (icon \'+\' at the bottom right): Opens a dialog to create a new user. Simply enter the desired username. The application will automatically add `the domain suffix of your Headscale server (for example, "@your_domain.com")` to the username if it is not present.
- **Gérer les clés de pré-authentification** (Manage pre-authentication keys) (icon \'vpn_key\' at the bottom right): Opens a screen to manage your Headscale server\'s pre-authentication keys.
- **Supprimer Utilisateur** (Delete User) (trash can icon next to each user): Deletes the selected user. You will be asked for confirmation. Note that deletion will fail if the user still has devices.
- **Détails Utilisateur** (User Details) (click on a user): Displays the user\'s details, including their associated nodes and pre-authentication keys.

### 3.3. ACLs (Access Control Lists)

This section allows you to generate and manage your network\'s access control policy.

> **Important Note:** Adding one or more users may require an update to the ACL policy for their devices to work correctly.

**Basic principle: Strict Isolation by User**

This application\'s policy generator is based on a fundamental security principle: **each user is isolated in their own "bubble"**. By default:
- A user\'s devices can only communicate with that same user\'s other devices.
- If a user has an **exit node**, only their own devices can use it.
- If a user shares a **local subnet**, only their own devices can access it.
- John cannot see or contact Jane\'s devices, exit nodes, or subnets, and vice-versa.

**ACL Engines (Settings → ACL Generation Engine — isolated per server):**

| Engine | Usage |
|---|---|
| **Legacy** | Merged tags (`tag:user-client;exit-node`) — legacy configs |
| **Standard** | Split tags (`tag:user-client`, `tag:user-exit-node`, `tag:user-lan-sharer`) — Headscale < 0.29 |
| **Grants V29** | Headscale ≥ 0.29 grants with **`via`** routing — recommended when multiple users share the same LAN CIDR |
| **Tagless (`tagless`)** | Zero-tag architecture (`group:<user>` + `hosts: host-<user>-<node>` aliases), automatically emits **`grants`** (≥ 0.29) or **`acls`** (< 0.29), trims `tagOwners` to active tags, and tolerates hybrid nodes |

The ACL screen has **four tabs**:
- **Grants**: network (`ip` + `via` or direct tagless) and Taildrive grants, plus the **Grant Composer** (Headscale ≥ 0.29, also unlocked in **Tagless** mode with `group:`, `host-*`, and direct tagless routers).
- **ACLs**: classic `acls` exceptions and node-to-node rules (tagless and tagged compatible).
- **SSH**: visual **Tailscale SSH** rule manager (`"ssh": [...]`) with a 1-click **"Tagless Template (self)"** button (`autogroup:member` → `autogroup:self`), `group:<user>` targets, and strict validation (`autogroup:self` or `tag:` when `src != dst`).
- **JSON**: live-synced **HuJSON** editor (`//`, `/* */`, trailing commas) with a persistent **Apply / Reset** banner and dead-reference cleanup (`PolicyOrphanCleaner`).

**Puzzle View (Builder) & Comment Synchronization:**
- The ACL Puzzle shows three columns (`Source | Via | Destination`), separates **`host-<user>-<node>`** host bricks from **`VIA`** routers, and automatically builds **`grants`** when using `Grants V29` or `Tagless` on Headscale ≥ 0.29.
- Naming a rule in Puzzle writes a `// <name>` comment directly above that rule in JSON, and existing `//` comments on the server automatically hydrate rule names in Puzzle.

**Export Safety & Advanced Tools (v2.3–v2.6.0):**
- **4th `Tagless` Engine & Adapted Builders (v2.6.0):** Run a pure tagless (or transitioning) tailnet without forced `Grants V29` popups, while `PolicyPreserver` safely converts dead tags into `group:<user>`, deduplicates cross-engine rules cleanly, and enforces an **anti-broadening guard** before dropping `via` if multiple users share the same Exit Node or LAN CIDR.
- **Zero-Downtime Hybrid Mode (v2.5.1+):** Simultaneous support for tagged nodes (`tagged-devices`) and tagless devices (OIDC/Local via `group:<user>`) in both `Standard` and `Grants V29`. Automatically generates managed `hosts` aliases (`host-<user>-<node>`), chooses `via` (tagged router) vs direct routing (tagless router), auto-hybridizes cross-user custom rules, and provides the *Settings → Include tagless nodes (Hybrid Mode)* toggle (enabled by default).
- **Guided ACL Migration Center (v2.5.2+):** Non-intrusively accessible from *Settings → Open Guided Migration Assistant*, the *ACLs* `⋮` menu (or engine banner), and *Node Details* / *Edit Tags*. Features 3 guided workflows:
  - **Path A (Tagged → Tagless / OIDC)** in 3 steps: hybrid ACL net preparation, pre-filled `tailscale up --force-reauth` command (preserving advertised routes), then **automatic ACL regeneration** and live simulator verification.
  - **Path B (Tagless → Tagged)** in 1 API click with rule preservation and immediate ACL regeneration.
  - **Path C (Server)**: alignment audit and `Grants V29` / `Standard` switch with post-switch user simulation.
- **No Forced Auto-Tagging (v2.5.2+):** Creating a PreAuthKey (opt-in *"Attach ACL tags"* switch, off by default), registering a device, moving a node, and approving routes keep personal devices tagless by default unless explicitly requested.
- **Non-Destructive Merge (`PolicyPreserver`)**: preserves manual server blocks (`ssh`, `tests`, `hosts`, `ipsets`, `derpMap`, `randomizeClientPort`, non-Taildrive `nodeAttrs`) and custom/cross-user OIDC rules during regeneration.
- **Line-by-Line Visual Diff (`PolicyDiffDialog`)**: colored `+`/`-` diff against the live server policy (with *"Show differences only"* filter and >1500-line section fallback) before exporting from the ACL screen, Migration Center, or Puzzle View.
- **ACL Flow Simulator**: read-only reachability check (`ALLOWED` with `via` router or `BLOCKED`), full resolution of `hosts`, `"username@"`, OIDC emails, and `autogroup:member`, plus optional non-regression `"tests"` pinning (Headscale ≥ 0.29, single numeric port required + pre-export validation).
- **ACL Alignment Diagnostic (v2.5+)**: audits Local/OIDC profiles, Policy v2 groups (`"username@"`), `tagOwners`, legacy/dotted tags, and DNS-1123 node names, cascading fixes across all rules and shares (with Diff preview) according to the active server version and ACL engine. Also shows a red deprecation banner for outdated servers (`≤ 0.27`, $N-2$ rule).
- **OIDC Multi-Identifier Support**: matches OIDC users across `name`, `email`, and `displayName` with `group:` fallback for untagged nodes.
- **Interactive Visual Graph View (`View`, v2.7.0)**: pyramid topology with animated optical-fiber links (moving dashes when online, solid lines offline), **Spotlight / Focus mode** on tap (with floating *Details* bar), quick filter pills (`All`, `Exit`, `LAN`, `Peers`, `Taildrive`, `Online`), target-grouped `Shared Peer` icons with `×N` badges, symmetric center-out layout, and **Drag & Drop** repositioning persisted per server (plus an *Auto-realign* button).
- **First-Install EN / FR Language Selector (v2.7.0)**: on first launch with no configured server yet, a bilingual screen lets users choose English or French before entering Settings.

**ACL page workflow:**

The ACL page has two main functions:

1.  **Generate the secure base policy:**
    - Press the **Générer la Politique** (Generate Policy) button.
    - The application will analyze all your users and devices and create a secure ACL policy based on the isolation principle described above.
    - The generated policy is displayed in the text field for inspection.
    - Use the menu (⋮) and select **Exporter vers le serveur** (Export to server) to apply the rules.

2.  **Create exceptions for maintenance:**
    - If you need to temporarily allow one of John\'s devices to communicate with one of Jane\'s devices, use the **Autorisations Spécifiques** (Specific Permissions) section.
    - Select a `Source` tag and a `Destination` tag.
    - Click **Ajouter et Appliquer** (Add and Apply).
    - The policy will be **automatically updated and applied** on the server to authorize this specific communication.
    - To remove the authorization, simply click the cross (x) on the active rule.

### 3.4. Testeur ACL (ACL Tester)

This new page, accessible via a dedicated button, allows you to test and visualize the impact of different ACL policies without applying them directly to your Headscale server. It\'s a safe environment for experimentation.

### 3.5. Network Overview

This screen, accessible from the navigation bar, offers a dynamic, real-time view of your network topology from the perspective of the current device. It is particularly useful for diagnosing connections and checking which `exit node` is being used.

**Main Features:**
- **Current Node Selector:** At the top of the page, a dropdown menu allows you to select the device you consider your starting point.
- **Path Visualization:** A simple graph shows the network path from your selected device to the Internet. If traffic passes through an `exit node` on your Headscale network, it will be displayed as an intermediary.
- **Exit Node Detection:** The page performs a `traceroute` to a public destination (Google DNS) to map the hops. If one of the hops matches the IP address of one of your nodes, that node is identified as the exit node currently in use.
- **Ping Status:** A list of all other nodes on your network is displayed with their status (online/offline) and average latency.
- **Traceroute Details:** An expandable section shows you the raw `traceroute` result, listing each hop (IP address) between your device and the final destination.

### 3.6. Client Commands

This page provides a library of command-line interface (`CLI`) commands for the Tailscale client. It is designed to help you quickly find the command you need for various tasks, without having to memorize all the options.

**Features:**
- **Filters:** You can filter commands by platform (Windows/Linux) and by category (Connection, Routing, Troubleshooting, etc.).
- **Dynamic Commands:** Some commands are pre-filled with information from your server (URL, existing nodes, etc.) to save you time.
- **Configuration and Copy:** For complex commands, a dialog allows you to configure the parameters before copying the final command to your clipboard.
## 4. Advanced Features

This section describes advanced features that simplify security management and network monitoring.

### 4.1. Simplified Permission Management (ACLs)

Headscale Manager introduces several mechanisms to make Access Control List (ACL) management more intuitive and less error-prone.

#### A. Automation from the Dashboard

The dashboard is now your command center for common permissions. When nodes request to share subnets or become an "Exit Node", warning icons appear.

*   **One-Click Approval (tagless-safe):**
    *   **On an already tagged node:** adds the requested capability tag (`-lan-sharer` / `-exit-node`), approves the routes, and automatically regenerates and applies the ACL policy.
    *   **On a tagless node:** opens a choice dialog defaulting to **"Approve tagless (Recommended)"** (approves routes via `group:<user>` in Hybrid Mode) or **"Convert to tagged router"** (only needed if two users share the exact same LAN CIDR with `via`).
    *   **Benefit:** No need to manually edit tags or force personal devices into `tagged-devices`; everything stays synchronized in a single action.

*   **Smart Cleanup:**
    *   **What it does:** If a client disables route sharing or the exit node function, a blue warning icon appears. The cleanup button allows you to:
        1.  **Remove the obsolete tags**.
        2.  **Delete the routes** that are no longer advertised.
        3.  **Regenerate and apply the ACL policy** to revoke the old permissions.
    *   **Benefit:** Keeps your ACL configuration clean and synchronized with the actual state of your clients.

#### B. Specific Permissions (ACL Exceptions)

The "ACLs" page contains a powerful section: **"Specific Permissions"**. Its purpose is to create exceptions to the strict user isolation rule.

*   **Use Case:** Allow a device from user "John" to access a service hosted on a device from user "Jane".

*   **How it works:**
    1.  **Select Source and Destination:** Choose the source node (the one initiating the connection) and the destination node. The application uses the first tag of each node to create the rule.
    2.  **Specify the Port:** Enter the destination port or port range (e.g., `80`, `443`, `1000-2000`).
    3.  **Add and Apply:** By clicking this button, the ACL policy is **immediately regenerated and applied** to the server, including this new exception rule.

*   **Specific Case: Access to Shared Subnets**
    *   If the destination node shares one or more subnets (it has the `;lan-sharer` tag), a dialog will open asking what type of access to grant:
        *   **Full Access:** Allows the source node to access all subnets shared by the destination entirely.
        *   **Custom Access:** Allows you to specify unique IP addresses, IP ranges (e.g., `192.168.1.10-192.168.1.20`), and specific ports within those subnets.
    *   This provides very fine-grained control over access permissions to shared local networks.

### 4.2. Notifications and Monitoring

#### A. Background Notifications

To be informed of important events without having to open the application:

1.  **Activation:** Go to **Settings** and enable the **"Background Notifications"** switch.
2.  **How it works:** The application will check your network status every 15 minutes (if a network connection is available) and send you a push notification if:
    *   A node requires **approval** for new routes.
    *   A node requires a **cleanup** of its configuration.

#### B. Per-Node Status Monitoring

If you have critical devices (a server, a gateway, etc.), you can be specifically notified of their status changes.

1.  **Activation:** Navigate to a **node's detail page**.
2.  Enable the **"Monitor Status"** switch.
3.  **How it works:** The background task will send you a notification whenever this node goes from "online" to "offline", or vice-versa.

### 4.3. Cybersecurity, Maintenance & Node Lifecycle

- **Strengthened PIN & Auto-Lock (`Security`):** Salted **PBKDF2-HMAC-SHA256** PIN derivation (with seamless migration from legacy PINs), 4- or 6-digit PINs, 5-attempt anti-bruteforce lockout, biometrics, and configurable background auto-lock.
- **Network Hardening:** 20-second API timeouts, strict URL parameter encoding (`Uri.encodeComponent`), cleartext HTTP warning outside local networks, and opt-in Internet exit diagnostics.
- **Node Session Expiration (`expireNode`):** Disconnect a node from **Node Details** or **User Details** without deleting it or losing its tags/routes (`tailscale up` re-authenticates it).
- **Backfill IPs (`Settings`):** After explicit confirmation (`confirmed=true`), reconciles missing or out-of-range IPv4/IPv6 addresses for existing nodes against `config.yaml` prefixes (e.g. after enabling IPv6).
- **Taildrive Shares (Headscale ≥ 0.29) & PreAuthKey v0.28+:** Manage WebDAV folder shares non-destructively and expire PreAuthKeys using v0.28+ IDs/names safely. PreAuthKey creation keeps ACL tagging opt-in (off by default) so personal devices stay tagless unless needed.
- **Hybrid Mode & Guided Migration Assistant (`Settings`):** Toggle *Include tagless nodes (Hybrid Mode)* per server and launch the *Guided Migration Assistant* to switch individual nodes cleanly between Tagged and Tagless/OIDC modes.
