import 'package:material_ui/material_ui.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:headscalemanager/models/acl_engine_mode.dart';
import 'package:headscalemanager/models/node.dart';
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/models/version_info.dart';
import 'package:headscalemanager/providers/app_provider.dart';
import 'package:headscalemanager/screens/acl_migration_center_screen.dart';
import 'package:headscalemanager/screens/help_screen.dart';
import 'package:headscalemanager/screens/help_screen_en.dart';
import 'package:headscalemanager/screens/security_settings_screen.dart';
import 'package:headscalemanager/services/notification_service.dart';
import 'package:headscalemanager/services/route_conflict_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:headscalemanager/screens/add_edit_server_screen.dart';
import 'package:headscalemanager/services/tag_migration_service.dart';
import 'package:headscalemanager/widgets/server_list_tile.dart';
import 'package:headscalemanager/widgets/grants_migration_dialog.dart';
import 'package:headscalemanager/screens/api_keys_screen.dart';
import 'package:headscalemanager/services/acl/alignment_diagnostic_service.dart';
import 'package:headscalemanager/services/acl/policy_preserver.dart';
import 'package:headscalemanager/utils/snack_bar_utils.dart';
import 'package:headscalemanager/widgets/acl/alignment_assistant_dialog.dart';
import 'package:headscalemanager/widgets/deprecated_server_banner.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appProvider = context.watch<AppProvider>();
    final isFr = appProvider.locale.languageCode == 'fr';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isFr ? 'Paramètres' : 'Settings',
            style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: theme.appBarTheme.iconTheme,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DeprecatedServerBanner(
                serverVersion: appProvider.serverVersion,
                isFr: isFr,
                margin: const EdgeInsets.only(bottom: 12),
                onOpenDiagnostic: () => AlignmentAssistantDialog.show(context),
              ),
              Text(isFr ? 'Serveurs' : 'Servers',
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 16),
              Expanded(
                flex: 1, // Give 1/3 of space to server list (adjust as needed)
                child: _buildServerList(context),
              ),
              const Divider(height: 16),
              Expanded(
                flex: 2, // Give 2/3 of space to scrollable settings
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                            isFr
                                ? 'Notifications en arrière-plan'
                                : 'Background Notifications',
                            style: theme.textTheme.titleMedium),
                        subtitle: Text(
                            isFr
                                ? 'Vérifie périodiquement les nouvelles demandes d\'approbation.'
                                : 'Periodically check for new approval requests.',
                            style: theme.textTheme.bodySmall),
                        value: _notificationsEnabled,
                        onChanged: (bool value) async {
                          setState(() {
                            _notificationsEnabled = value;
                          });
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('notificationsEnabled', value);
                          await NotificationService.enableBackgroundTask(value);
                        },
                      ),
                      const Divider(height: 16),
                      // --- Grouped ACL & Migration Section ---
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header with Help
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      isFr
                                          ? 'Moteur ACL & Migration'
                                          : 'ACL Engine & Migration',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.help_outline,
                                        color: Colors.blue),
                                    onPressed: () =>
                                        _showMigrationHelpDialog(context, isFr),
                                    tooltip: isFr ? 'Aide' : 'Help',
                                  ),
                                ],
                              ),
                              const Divider(),
                              Text(
                                isFr
                                    ? 'Moteur de génération ACL'
                                    : 'ACL Generation Engine',
                                style: theme.textTheme.bodyLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              _AclEngineModeTile(
                                isFr: isFr,
                                mode: AclEngineMode.legacy,
                                groupValue: appProvider.aclEngineMode,
                                title: isFr ? 'Legacy' : 'Legacy',
                                subtitle: isFr
                                    ? 'Tags fusionnés (ancien format).'
                                    : 'Merged tags (legacy format).',
                                onChanged: (mode) => _handleSwitchEngineMode(
                                    context, appProvider, mode, isFr),
                              ),
                              _AclEngineModeTile(
                                isFr: isFr,
                                mode: AclEngineMode.standard,
                                groupValue: appProvider.aclEngineMode,
                                title: isFr ? 'Standard' : 'Standard',
                                subtitle: isFr
                                    ? 'Tags séparés (Identity vs Capability).'
                                    : 'Split tags (Identity vs Capability).',
                                onChanged: (mode) => _handleSwitchEngineMode(
                                    context, appProvider, mode, isFr),
                              ),
                              _AclEngineModeTile(
                                isFr: isFr,
                                mode: AclEngineMode.grantsV29,
                                groupValue: appProvider.aclEngineMode,
                                title: isFr
                                    ? 'Grants V29 (via)'
                                    : 'Grants V29 (via)',
                                subtitle: isFr
                                    ? 'Headscale ≥ 0.29 — routage via pour LAN/exit.'
                                    : 'Headscale ≥ 0.29 — via routing for LAN/exit.',
                                enabled: VersionInfo.checkVersionAtLeast(
                                  appProvider.serverVersion,
                                  '0.29.0',
                                ),
                                onChanged: (mode) => _handleSwitchEngineMode(
                                    context, appProvider, mode, isFr),
                              ),
                                if (!VersionInfo.checkVersionAtLeast(
                                  appProvider.serverVersion,
                                  '0.29.0',
                                ))
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 16, bottom: 8),
                                    child: Text(
                                      isFr
                                          ? 'Grants V29 nécessite Headscale 0.29.0+.'
                                          : 'Grants V29 requires Headscale 0.29.0+.',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ),
                              _AclEngineModeTile(
                                isFr: isFr,
                                mode: AclEngineMode.tagless,
                                groupValue: appProvider.aclEngineMode,
                                title: isFr
                                    ? 'Sans Tags (Utilisateurs)'
                                    : 'Tagless (Users)',
                                subtitle: isFr
                                    ? 'Basé sur group:<user> & hosts (Grants ≥ 0.29 ou ACLs < 0.29), tolérance hybride.'
                                    : 'Based on group:<user> & hosts (Grants ≥ 0.29 or ACLs < 0.29), hybrid-safe.',
                                onChanged: (mode) => _handleSwitchEngineMode(
                                    context, appProvider, mode, isFr),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                secondary: const Icon(Icons.device_hub,
                                    color: Colors.teal),
                                title: Text(
                                  isFr
                                      ? 'Inclure les nœuds sans tags (Mode Hybride)'
                                      : 'Include tagless nodes (Hybrid Mode)',
                                ),
                                subtitle: Text(
                                  isFr
                                      ? 'Relie automatiquement les appareils sans tag à leur flotte. Désactivez uniquement pour mettre ces appareils en quarantaine.'
                                      : 'Automatically links tagless devices to their user fleet. Disable only to quarantine untagged devices.',
                                  style: theme.textTheme.bodySmall,
                                ),
                                value: appProvider.includeUntaggedNodes,
                                onChanged: (value) async {
                                  await appProvider
                                      .setIncludeUntaggedNodes(value);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isFr
                                              ? (value
                                                  ? 'Mode Hybride sans tag activé. Régénérez les ACLs pour appliquer.'
                                                  : 'Quarantaine sans tag activée. Régénérez les ACLs pour appliquer.')
                                              : (value
                                                  ? 'Tagless Hybrid Mode enabled. Regenerate ACLs to apply.'
                                                  : 'Tagless quarantine enabled. Regenerate ACLs to apply.'),
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                              const Divider(),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.info_outline,
                                    color: Colors.blue),
                                title: Text(
                                  isFr
                                      ? 'Version du serveur'
                                      : 'Server Version',
                                  style: theme.textTheme.bodyLarge,
                                ),
                                trailing: Text(
                                  appProvider.serverVersion,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                    Icons.health_and_safety_outlined,
                                    color: Colors.teal),
                                title: Text(
                                  isFr
                                      ? 'Diagnostic & Alignement ACL'
                                      : 'ACL Alignment Diagnostic',
                                  style: theme.textTheme.bodyLarge,
                                ),
                                subtitle: Text(
                                  isFr
                                      ? 'Vérifie identités Local/OIDC, groups (@), tagOwners et noms DNS-1123.'
                                      : 'Checks Local/OIDC identities, groups (@), tagOwners and DNS-1123 names.',
                                  style: theme.textTheme.bodySmall,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () =>
                                    AlignmentAssistantDialog.show(context),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.explore_outlined,
                                    color: Colors.indigo),
                                title: Text(
                                  isFr
                                      ? 'Ouvrir l\'assistant de bascule guidée'
                                      : 'Open Guided Migration Assistant',
                                  style: theme.textTheme.bodyLarge,
                                ),
                                subtitle: Text(
                                  isFr
                                      ? 'Basculer nœud par nœud (Taggé ↔ Sans tag / OIDC) avec test en direct.'
                                      : 'Switch node by node (Tagged ↔ Tagless / OIDC) with live validation.',
                                  style: theme.textTheme.bodySmall,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const AclMigrationCenterScreen(),
                                  ),
                                ),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.alt_route,
                                    color: Colors.teal),
                                title: Text(
                                  isFr
                                      ? 'Attribuer les IPs manquantes (Backfill IPs)'
                                      : 'Assign Missing IPs (Backfill IPs)',
                                  style: theme.textTheme.bodyLarge,
                                ),
                                subtitle: Text(
                                  isFr
                                      ? 'Recalcule les IPs (IPv4/IPv6) des nœuds selon config.yaml (ex: après ajout IPv6).'
                                      : 'Recalculates node IPs (IPv4/IPv6) to match config.yaml prefixes (e.g. after enabling IPv6).',
                                  style: theme.textTheme.bodySmall,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _handleBackfillNodeIps(
                                    context, appProvider, isFr),
                              ),
                              const SizedBox(height: 8),
                              // Danger Zone Header inside Card
                              Text(
                                isFr
                                    ? 'Zone de Danger / Migration'
                                    : 'Danger / Migration Zone',
                                style: theme.textTheme.titleSmall?.copyWith(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(isFr
                                    ? 'Migrer vers Grants V29'
                                    : 'Migrate to Grants V29'),
                                subtitle: Text(isFr
                                    ? 'Régénère la politique avec routage via.'
                                    : 'Regenerates policy with via routing.'),
                                trailing: const Icon(Icons.alt_route,
                                    color: Colors.green),
                                enabled: VersionInfo.checkVersionAtLeast(
                                  appProvider.serverVersion,
                                  '0.29.0',
                                ),
                                onTap: VersionInfo.checkVersionAtLeast(
                                  appProvider.serverVersion,
                                  '0.29.0',
                                )
                                    ? () => showDialog(
                                          context: context,
                                          builder: (_) =>
                                              const GrantsMigrationDialog(),
                                        )
                                    : null,
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(isFr
                                    ? 'Rollback Grants → Standard'
                                    : 'Rollback Grants → Standard'),
                                subtitle: Text(isFr
                                    ? 'Revient au moteur Standard (tags séparés).'
                                    : 'Reverts to Standard engine (split tags).'),
                                trailing: const Icon(Icons.undo,
                                    color: Colors.orange),
                                onTap: appProvider.aclEngineMode ==
                                        AclEngineMode.grantsV29
                                    ? () => _handleSwitchEngineMode(
                                          context,
                                          appProvider,
                                          AclEngineMode.standard,
                                          isFr,
                                          forceConfirm: true,
                                        )
                                    : null,
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(isFr
                                    ? 'Migrer vers Standard'
                                    : 'Migrate to Standard'),
                                subtitle: Text(isFr
                                    ? 'Convertit les tags fusionnés.'
                                    : 'Converts merged tags.'),
                                trailing: const Icon(Icons.arrow_forward,
                                    color: Colors.orange),
                                onTap: () => _confirmAction(
                                    context,
                                    isFr
                                        ? 'Migrer tous les nœuds ?'
                                        : 'Migrate all nodes?',
                                    isFr
                                        ? 'Ceci va modifier les tags de TOUS vos nœuds. Assurez-vous d\'avoir activé le moteur Standard avant.'
                                        : 'This will modify tags for ALL nodes. Ensure Standard Engine is enabled first.',
                                    () => _performMigration(
                                        context, appProvider)),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(isFr
                                    ? 'Rollback vers Legacy'
                                    : 'Rollback to Legacy'),
                                subtitle: Text(isFr
                                    ? 'Re-fusionne les tags.'
                                    : 'Re-merges tags.'),
                                trailing: const Icon(Icons.history,
                                    color: Colors.red),
                                onTap: () => _confirmAction(
                                    context,
                                    isFr
                                        ? 'Annuler la migration ?'
                                        : 'Rollback migration?',
                                    isFr
                                        ? 'Ceci va remettre les tags au format fusionné (legacy).'
                                        : 'This will revert tags to the merged format.',
                                    () =>
                                        _performRollback(context, appProvider)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () {
                          final locale = context.read<AppProvider>().locale;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => locale.languageCode == 'fr'
                                  ? const HelpScreen()
                                  : const HelpScreenEn(),
                            ),
                          );
                        },
                        child: Text(isFr ? 'Besoin d\'aide ?' : 'Need help?',
                            style: theme.textTheme.labelLarge
                                ?.copyWith(color: theme.colorScheme.primary)),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          backgroundColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                        ),
                        child: Text(isFr ? 'Fermer' : 'Close',
                            style: theme.textTheme.labelLarge?.copyWith(
                                fontSize: 16,
                                color: theme.colorScheme.onPrimary)),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: SpeedDial(
        icon: Icons.menu,
        activeIcon: Icons.close,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        children: [
          SpeedDialChild(
            child: const Icon(Icons.add),
            label: isFr ? 'Ajouter un serveur' : 'Add Server',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddEditServerScreen()),
              );
            },
          ),
          SpeedDialChild(
            child: const Icon(Icons.security),
            label: isFr ? 'Sécurité' : 'Security',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const SecuritySettingsScreen()),
              );
            },
          ),
          SpeedDialChild(
            child: const Icon(Icons.vpn_key),
            label: isFr ? 'Clés API' : 'API Keys',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ApiKeysScreen()),
              );
            },
          ),
          SpeedDialChild(
            child: Text(isFr ? 'EN' : 'FR'),
            label: isFr ? 'Switch to English' : 'Passer en Français',
            onTap: () {
              final newLocale = isFr ? const Locale('en') : const Locale('fr');
              appProvider.setLocale(newLocale);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildServerList(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final servers = appProvider.servers;

    if (servers.isEmpty) {
      return Center(
        child: Text(
          appProvider.locale.languageCode == 'fr'
              ? 'Aucun serveur configuré.'
              : 'No servers configured.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }
    return ListView.builder(
      itemCount: servers.length,
      itemBuilder: (context, index) {
        final server = servers[index];
        return ServerListTile(server: server);
      },
    );
  }

  Future<void> _confirmAction(BuildContext context, String title,
      String content, VoidCallback onConfirm) async {
    final isFr = context.read<AppProvider>().locale.languageCode == 'fr';
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
              child: Text(isFr ? 'Annuler' : 'Cancel'),
              onPressed: () => Navigator.of(ctx).pop()),
          TextButton(
              child: Text(isFr ? 'Confirmer' : 'Confirm'),
              onPressed: () {
                Navigator.of(ctx).pop();
                onConfirm();
              }),
        ],
      ),
    );
  }

  Future<void> _performMigration(
      BuildContext context, AppProvider appProvider) async {
    final migrationService = TagMigrationService(appProvider.apiService);
    final isFr = appProvider.locale.languageCode == 'fr';

    showDialog(
        barrierDismissible: false,
        context: context,
        builder: (_) => const Center(child: CircularProgressIndicator()));

    final result = await migrationService.migrateToStandard();

    if (context.mounted) Navigator.of(context).pop(); // Close loader

    if (context.mounted) {
      showDialog(
          context: context,
          builder: (_) => AlertDialog(
                title: Text(isFr ? 'Résultat Migration' : 'Migration Result'),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Succès: ${result.successCount}'),
                      Text('Echecs: ${result.failureCount}'),
                      if (result.errors.isNotEmpty) ...[
                        const Divider(),
                        ...result.errors.map((e) => Text(e,
                            style: const TextStyle(
                                color: Colors.red, fontSize: 12))),
                      ]
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'))
                ],
              ));
    }
  }

  Future<void> _performRollback(
      BuildContext context, AppProvider appProvider) async {
    final migrationService = TagMigrationService(appProvider.apiService);
    final isFr = appProvider.locale.languageCode == 'fr';

    showDialog(
        barrierDismissible: false,
        context: context,
        builder: (_) => const Center(child: CircularProgressIndicator()));

    final result = await migrationService.rollbackToLegacy();

    if (context.mounted) Navigator.of(context).pop(); // Close loader

    if (context.mounted) {
      showDialog(
          context: context,
          builder: (_) => AlertDialog(
                title: Text(isFr ? 'Résultat Rollback' : 'Rollback Result'),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Succès: ${result.successCount}'),
                      Text('Echecs: ${result.failureCount}'),
                      if (result.errors.isNotEmpty) ...[
                        const Divider(),
                        ...result.errors.map((e) => Text(e,
                            style: const TextStyle(
                                color: Colors.red, fontSize: 12))),
                      ]
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'))
                ],
              ));
    }
  }

  Future<void> _handleBackfillNodeIps(
    BuildContext context,
    AppProvider appProvider,
    bool isFr,
  ) async {
    final shouldApply = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          isFr
              ? 'Recalculer les IPs des nœuds ?'
              : 'Recalculate Node IPs (Backfill)?',
        ),
        content: SizedBox(
          width: 460,
          child: Text(
            isFr
                ? 'Cet outil de maintenance Headscale vérifie les adresses IP (IPv4 / IPv6) de tous vos nœuds existants par rapport aux plages ("prefixes") de votre fichier config.yaml.\n\n• Utile si vous avez activé IPv6 après avoir déjà enregistré des appareils.\n• Attention : les IPs manquantes seront ajoutées, et d\'éventuelles IPs hors de vos plages actuelles peuvent être retirées.'
                : 'This Headscale maintenance tool reconciles IPv4 / IPv6 addresses of existing nodes with the "prefixes" in your server config.yaml.\n\n• Useful after enabling IPv6 on an existing server.\n• Warning: missing IPs are assigned, and out-of-range IPs may be removed.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(isFr ? 'Annuler' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(isFr ? 'Exécuter Backfill IPs' : 'Run Backfill IPs'),
          ),
        ],
      ),
    );

    if (shouldApply != true || !context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final appliedChanges =
          await appProvider.apiService.backfillNodeIps(confirmed: true);
      if (context.mounted) Navigator.of(context).pop();
      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        builder: (resultCtx) => AlertDialog(
          title: Text(
            isFr ? 'Résultat Backfill IPs' : 'Backfill IPs Result',
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: appliedChanges.isEmpty
                  ? Text(
                      isFr
                          ? 'Aucune modification nécessaire : tous vos nœuds possèdent déjà des adresses IP conformes aux plages de config.yaml.'
                          : 'No changes needed: all nodes already have IPs matching your config.yaml prefixes.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isFr
                              ? 'Modifications effectuées (${appliedChanges.length}) :'
                              : 'Changes applied (${appliedChanges.length}):',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...appliedChanges.map(
                          (c) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: SelectableText(
                              '• $c',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(resultCtx).pop(),
              child: Text(isFr ? 'Fermer' : 'Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) Navigator.of(context).pop();
      if (context.mounted) {
        showSafeSnackBar(
          context,
          isFr
              ? 'Erreur lors du Backfill IPs : $e'
              : 'Backfill IPs error: $e',
        );
      }
    }
  }

  void _showMigrationHelpDialog(BuildContext context, bool isFr) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFr ? 'Aide Migration ACL' : 'ACL Migration Help'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHelpSection(
                context,
                isFr ? '1. Principe' : '1. Principle',
                isFr
                    ? 'Le moteur Legacy utilise des tags "fusionnés" (ex: tag:user;exit-node). Le moteur Standard sépare l\'identité (tag:user-client) des capacités (tag:user-exit-node) pour une meilleure gestion.'
                    : 'Legacy engine uses "merged" tags (e.g. tag:user;exit-node). Standard engine splits identity (tag:user-client) from capabilities (tag:user-exit-node) for better management.',
              ),
              _buildHelpSection(
                context,
                isFr ? '2. Procédure de Migration' : '2. Migration Procedure',
                isFr
                    ? 'A. Activez "Utiliser le moteur ACL standard".\nB. Cliquez sur "Migrer vers Standard".\nC. Redémarrez si nécessaire et vérifiez la connectivité.'
                    : 'A. Enable "Use Standard ACL Engine".\nB. Click "Migrate to Standard".\nC. Restart if needed and check connectivity.',
              ),
              _buildHelpSection(
                context,
                isFr ? '3. Procédure de Rollback' : '3. Rollback Procedure',
                isFr
                    ? 'A. Cliquez sur "Rollback vers Legacy".\nB. Désactivez "Utiliser le moteur ACL standard".\nC. Vérifiez que vos anciens tags sont revenus.'
                    : 'A. Click "Rollback to Legacy".\nB. Disable "Use Standard ACL Engine".\nC. Verify your old tags are back.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  Future<void> _handleSwitchEngineMode(
    BuildContext context,
    AppProvider appProvider,
    AclEngineMode targetMode,
    bool isFr, {
    bool forceConfirm = false,
  }) async {
    if (appProvider.aclEngineMode == targetMode && !forceConfirm) return;

    // Pre-flight check d'alignement avant bascule vers un moteur moderne (Grants V29, Sans Tags ou sortie Legacy)
    if (targetMode == AclEngineMode.grantsV29 ||
        targetMode == AclEngineMode.tagless ||
        (appProvider.aclEngineMode == AclEngineMode.legacy &&
            targetMode != AclEngineMode.legacy)) {
      try {
        final results = await Future.wait([
          appProvider.apiService.getUsers(),
          appProvider.apiService.getNodes(),
        ]);
        final policy = await PolicyPreserver.fetchServerPolicySafely(
          appProvider.apiService,
        );
        final serverId = appProvider.activeServer?.id;
        final tempRules = serverId != null
            ? await appProvider.storageService.getTemporaryRules(serverId)
            : const <Map<String, dynamic>>[];
        final report = AlignmentDiagnosticService.inspect(
          users: results[0] as List<User>,
          nodes: results[1] as List<Node>,
          serverPolicy: policy,
          serverVersion: appProvider.serverVersion,
          engineMode: targetMode,
          temporaryRules: tempRules,
          taildriveShares: appProvider.taildriveShares,
        );
        if (!report.isClean && context.mounted) {
          final proceed = await AlignmentAssistantDialog.show(
            context,
            isPreflight: true,
            targetEngineMode: targetMode,
          );
          if (!proceed || !context.mounted) return;
        }
      } catch (_) {
        // Serveur inaccessible : ne pas bloquer le changement manuel.
      }
    }

    if (appProvider.aclEngineMode == AclEngineMode.grantsV29 &&
        targetMode != AclEngineMode.grantsV29) {
      Map<String, List<dynamic>> duplicates = {};
      try {
        final nodes = await appProvider.apiService.getNodes();
        duplicates = RouteConflictService.findCrossUserDuplicateCidrs(nodes);
      } catch (_) {
        // Serveur inaccessible : poursuivre vers la confirmation standard.
      }

      if (!context.mounted) return;

      if (duplicates.isNotEmpty) {
        final details = duplicates.entries.map((entry) {
          final users =
              entry.value.map((n) => '${n.name} (${n.user})').join(', ');
          return '• ${entry.key} → $users';
        }).join('\n');

        final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(
                  isFr
                      ? 'Conflit de CIDR détecté avant rollback'
                      : 'CIDR Conflict Detected Before Rollback',
                ),
                content: SingleChildScrollView(
                  child: Text(
                    isFr
                        ? 'Attention : plusieurs utilisateurs partagent actuellement des sous-réseaux identiques grâce à l\'isolation "via" de Grants V29 :\n\n$details\n\nRevenir au mode Standard, Legacy ou Sans Tags (pour les routeurs sans tag) entraînera un routage ambigu ou des conflits de routes. Voulez-vous vraiment continuer ?'
                        : 'Warning: multiple users currently share identical subnets using Grants V29 "via" isolation:\n\n$details\n\nSwitching to Standard, Legacy, or Tagless mode (for tagless routers) may cause ambiguous routing or route conflicts. Do you really want to continue?',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(isFr ? 'Annuler' : 'Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(
                      isFr ? 'Continuer quand même' : 'Continue anyway',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ) ??
            false;
        if (!confirmed || !context.mounted) return;
      } else if (forceConfirm) {
        _confirmAction(
          context,
          isFr ? 'Revenir au moteur Standard ?' : 'Revert to Standard engine?',
          isFr
              ? 'Les grants via ne seront plus générés. Régénérez la politique ACL ensuite.'
              : 'Via grants will no longer be generated. Regenerate ACL policy afterwards.',
          () async {
            await appProvider.setAclEngineMode(targetMode);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isFr
                      ? 'Moteur Standard activé.'
                      : 'Standard engine enabled.'),
                ),
              );
            }
          },
        );
        return;
      }
    }

    await appProvider.setAclEngineMode(targetMode);
    if (forceConfirm && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              isFr ? 'Moteur Standard activé.' : 'Standard engine enabled.'),
        ),
      );
    }
  }

  Widget _buildHelpSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(content),
        ],
      ),
    );
  }
}

class _AclEngineModeTile extends StatelessWidget {
  final bool isFr;
  final AclEngineMode mode;
  final AclEngineMode groupValue;
  final String title;
  final String subtitle;
  final bool enabled;
  final ValueChanged<AclEngineMode> onChanged;

  const _AclEngineModeTile({
    required this.isFr,
    required this.mode,
    required this.groupValue,
    required this.title,
    required this.subtitle,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final selected = groupValue == mode;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: enabled,
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: selected
          ? Icon(Icons.check_circle,
              color: Theme.of(context).colorScheme.primary)
          : Icon(Icons.circle_outlined,
              color: Theme.of(context).colorScheme.outline),
      onTap: enabled ? () => onChanged(mode) : null,
    );
  }
}
