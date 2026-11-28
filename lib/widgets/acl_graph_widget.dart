import 'dart:math' as math;

import 'package:headscalemanager/models/node.dart' as headscale_node;
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/services/acl_graph_layout_service.dart';
import 'package:headscalemanager/services/acl_parser_service.dart';
import 'package:headscalemanager/services/storage_service.dart';
import 'package:headscalemanager/utils/string_utils.dart';
import 'package:headscalemanager/widgets/diamond_painter.dart';
import 'package:material_ui/material_ui.dart';

class AclGraphWidget extends StatefulWidget {
  final List<User> users;
  final List<headscale_node.Node> nodes;
  final Map<String, dynamic> aclPolicy;
  final String serverUrl;
  final String serverId;

  const AclGraphWidget({
    super.key,
    required this.users,
    required this.nodes,
    required this.aclPolicy,
    required this.serverUrl,
    this.serverId = '',
  });

  @override
  State<AclGraphWidget> createState() => AclGraphWidgetState();
}

class AclGraphWidgetState extends State<AclGraphWidget>
    with SingleTickerProviderStateMixin {
  static const double _graphPadding = 160.0;

  final TransformationController _transformationController =
      TransformationController();
  final StorageService _storageService = StorageService();
  final Map<String, Offset> _customOffsets = {};
  final ValueNotifier<int> _paintNotifier = ValueNotifier<int>(0);

  late final AnimationController _animationController;
  late AclParserService _parser;
  AclGraphLayoutResult? _layout;
  String? _graphError;

  String? _focusedNodeId;
  AclGraphFilter _activeFilter = AclGraphFilter.all;
  bool _onlineOnly = false;
  bool _hasFittedInitially = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..repeat();
    _rebuildLayout();
    _loadCustomPositions();
  }

  @override
  void didUpdateWidget(covariant AclGraphWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.users != widget.users ||
        oldWidget.nodes != widget.nodes ||
        oldWidget.aclPolicy != widget.aclPolicy ||
        oldWidget.serverUrl != widget.serverUrl ||
        oldWidget.serverId != widget.serverId) {
      _rebuildLayout();
      if (oldWidget.serverId != widget.serverId) {
        _customOffsets.clear();
        _focusedNodeId = null;
        _hasFittedInitially = false;
        _loadCustomPositions();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _transformationController.dispose();
    _paintNotifier.dispose();
    super.dispose();
  }

  void _rebuildLayout() {
    try {
      _parser = AclParserService(
        aclPolicy: widget.aclPolicy,
        allNodes: widget.nodes,
        allUsers: widget.users,
      );
      _layout = AclGraphLayoutService.build(
        users: widget.users,
        nodes: widget.nodes,
        aclPolicy: widget.aclPolicy,
        serverUrl: widget.serverUrl,
      );
      _graphError = null;
      if (_focusedNodeId != null &&
          !_layout!.nodesById.containsKey(_focusedNodeId)) {
        _focusedNodeId = null;
      }
      if (!_hasFittedInitially) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_hasFittedInitially) {
            _hasFittedInitially = true;
            _centerAndZoomGraph();
          }
        });
      }
    } catch (e, stack) {
      debugPrint('ACL graph build error: $e\n$stack');
      _graphError = e.toString();
    }
  }

  Future<void> _loadCustomPositions() async {
    if (widget.serverId.isEmpty) return;
    final saved = await _storageService.getGraphNodePositions(widget.serverId);
    if (!mounted || saved.isEmpty) return;
    setState(() {
      _customOffsets.clear();
      for (final entry in saved.entries) {
        final dx = entry.value['dx'] ?? 0.0;
        final dy = entry.value['dy'] ?? 0.0;
        if (dx != 0.0 || dy != 0.0) {
          _customOffsets[entry.key] = Offset(dx, dy);
        }
      }
    });
    _paintNotifier.value++;
  }

  Future<void> _saveCustomPositions() async {
    if (widget.serverId.isEmpty) return;
    final payload = <String, Map<String, double>>{};
    for (final entry in _customOffsets.entries) {
      if (entry.value.dx != 0.0 || entry.value.dy != 0.0) {
        payload[entry.key] = {'dx': entry.value.dx, 'dy': entry.value.dy};
      }
    }
    await _storageService.saveGraphNodePositions(widget.serverId, payload);
  }

  /// Réinitialise toutes les positions déplacées manuellement et recentre le graphe.
  Future<void> resetCustomPositions() async {
    await _storageService.clearGraphNodePositions(widget.serverId);
    if (!mounted) return;
    setState(() {
      _customOffsets.clear();
      _focusedNodeId = null;
      _activeFilter = AclGraphFilter.all;
      _onlineOnly = false;
    });
    _paintNotifier.value++;
    _centerAndZoomGraph();
  }

  void _centerAndZoomGraph() {
    final layout = _layout;
    if (layout == null || layout.nodesById.isEmpty || !mounted) return;

    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    final totalW = layout.canvasSize.width + _graphPadding * 2;
    final totalH = layout.canvasSize.height + _graphPadding * 2;
    if (totalW <= 0 || totalH <= 0) return;

    final scaleX = screenWidth / layout.canvasSize.width;
    final scaleY = (screenHeight * 0.78) / layout.canvasSize.height;
    final scale = math.min(scaleX, scaleY).clamp(0.15, 1.35) * 0.82;

    final scaledGraphWidth = layout.canvasSize.width * scale;
    final scaledGraphHeight = layout.canvasSize.height * scale;

    final dx =
        (screenWidth - scaledGraphWidth) / 2 - (_graphPadding * scale);
    final dy =
        math.max(64.0, (screenHeight - scaledGraphHeight) / 2) -
            (_graphPadding * scale);

    _transformationController.value = Matrix4.identity()
      ..setTranslationRaw(dx, dy, 0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
  }

  void _handleNodeTap(AclGraphNodeData node) {
    setState(() {
      if (_focusedNodeId == node.id) {
        _focusedNodeId = null;
      } else {
        _focusedNodeId = node.id;
      }
    });
    _paintNotifier.value++;
  }

  void _clearFocus() {
    if (_focusedNodeId == null) return;
    setState(() {
      _focusedNodeId = null;
    });
    _paintNotifier.value++;
  }

  Color _getNodeColor(headscale_node.Node node) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final hasSharedRoutes = node.sharedRoutes.isNotEmpty;
    final isExit = node.isExitNode;

    if (isDarkMode) {
      if (isExit && hasSharedRoutes) return Colors.purpleAccent[100]!;
      if (isExit) return Colors.redAccent[100]!;
      if (hasSharedRoutes) return Colors.orangeAccent[100]!;
      return Theme.of(context).colorScheme.primary;
    } else {
      if (isExit && hasSharedRoutes) return Colors.purple[700]!;
      if (isExit) return Colors.red[700]!;
      if (hasSharedRoutes) return Colors.orange[800]!;
      return Theme.of(context).colorScheme.primary;
    }
  }

  void _showNodeDetails(AclGraphNodeData node) {
    final isFr = Localizations.localeOf(context).languageCode == 'fr';
    showDialog(
      context: context,
      builder: (context) {
        String title = isFr ? 'Détails' : 'Details';
        final content = <Widget>[];

        switch (node.kind) {
          case AclGraphNodeKind.user:
            final user = node.user;
            if (user != null) {
              title = '${isFr ? 'Utilisateur' : 'User'} : ${user.name}';
              final norm = normalizeUserName(user.name);
              final nodeCount = widget.nodes
                  .where((n) => n.getNormalizedOwner() == norm)
                  .length;
              content.add(Text(isFr
                  ? 'Cet utilisateur gère $nodeCount machine(s).'
                  : 'This user manages $nodeCount machine(s).'));
              content.add(const SizedBox(height: 8));
              content.add(Text('ID : ${user.id}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)));
            }
            break;

          case AclGraphNodeKind.machine:
            final machine = node.machine;
            if (machine != null) {
              title = 'Machine : ${machine.name}';
              final owner = machine.getNormalizedOwner();
              final matchedUser = widget.users.firstWhere(
                (u) => normalizeUserName(u.name) == owner,
                orElse: () =>
                    User(id: '', name: owner, createdAt: DateTime.now()),
              );
              content.addAll([
                _buildDetailRow(
                    isFr ? 'Propriétaire' : 'Owner', matchedUser.name),
                _buildDetailRow('IPs', machine.ipAddresses.join('\n')),
                _buildDetailRow('Exit Node',
                    machine.isExitNode ? (isFr ? 'Oui' : 'Yes') : (isFr ? 'Non' : 'No')),
                if (machine.tags.isNotEmpty)
                  _buildDetailRow('Tags', machine.tags.join(', ')),
                if (machine.sharedRoutes.isNotEmpty)
                  _buildDetailRow(isFr ? 'Routes partagées' : 'Shared routes',
                      machine.sharedRoutes.join(', ')),
              ]);
            }
            break;

          case AclGraphNodeKind.server:
            title = isFr ? 'Serveur Headscale' : 'Headscale Server';
            content.add(Text('${isFr ? 'URL du serveur' : 'Server URL'} : ${widget.serverUrl}'));
            content.add(Text(isFr
                ? '\nC\'est le point central de votre réseau (Control Plane).'
                : '\nCentral Control Plane of your tailnet.'));
            break;

          case AclGraphNodeKind.internet:
            final machine = node.machine;
            title = isFr
                ? 'Accès Internet (Exit Node)'
                : 'Internet Access (Exit Node)';
            content.add(Text(isFr
                ? 'Ce symbole représente la sortie Internet.'
                : 'This symbol represents Internet egress.'));
            content.add(const SizedBox(height: 10));
            content.add(Text(
              isFr
                  ? 'Le trafic passe par la machine "${machine?.name ?? 'Inconnue'}" qui agit comme passerelle de sortie.'
                  : 'Traffic flows through "${machine?.name ?? 'Unknown'}" acting as Exit Node.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ));
            break;

          case AclGraphNodeKind.taildrive:
            final machine = node.machine;
            final shareName = node.shareName ?? node.label;
            title = isFr ? 'Partage Taildrive' : 'Taildrive Share';
            content.add(Text('${isFr ? 'Nom du partage' : 'Share name'} : $shareName',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)));
            content.add(const SizedBox(height: 10));
            content.add(Text(isFr
                ? 'Ce dossier est partagé par la machine "${machine?.name ?? 'Inconnue'}".'
                : 'Shared folder hosted by "${machine?.name ?? 'Unknown'}".'));
            content.add(const Divider());
            content.add(Text(
                isFr ? 'Accès autorisés :' : 'Authorized recipients:',
                style: const TextStyle(fontWeight: FontWeight.bold)));
            content.add(const SizedBox(height: 8));

            final accessingNodes = <Widget>[];
            for (final candidate in widget.nodes) {
              final perms = _parser.getPermissionsForNode(candidate);
              final matches = perms.allowedTaildriveShares
                  .where((s) => s.shareName == shareName)
                  .toList();
              for (final p in matches) {
                accessingNodes.add(Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline,
                          size: 16, color: Colors.green),
                      const SizedBox(width: 8),
                      Text('${candidate.name} (${p.access})',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ));
              }
            }
            if (accessingNodes.isEmpty) {
              content.add(Text(
                  isFr
                      ? 'Aucun accès distant configuré.'
                      : 'No remote access configured.',
                  style: const TextStyle(fontStyle: FontStyle.italic)));
            } else {
              content.addAll(accessingNodes);
            }
            break;

          case AclGraphNodeKind.lan:
            final routeCidr = node.route ?? node.label;
            title = isFr ? 'Réseau Local (Subnet)' : 'Local Subnet';
            content.add(Text('Route : $routeCidr',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)));
            content.add(const SizedBox(height: 10));
            content.add(Text(isFr
                ? 'Ce symbole indique qu\'une machine partage l\'accès à ce réseau local interne.'
                : 'Indicates a machine advertising this internal LAN subnet.'));
            content.add(const Divider());
            content.add(Text(
                isFr ? 'Accès autorisés :' : 'Authorized clients:',
                style: const TextStyle(fontWeight: FontWeight.bold)));
            content.add(const SizedBox(height: 8));

            final accessingNodes = <Widget>[];
            for (final candidate in widget.nodes) {
              final perms = _parser.getPermissionsForNode(candidate);
              final matches = perms.allowedSubnets
                  .where((s) => s.subnet == routeCidr)
                  .toList();
              if (matches.isNotEmpty) {
                final details = <String>[];
                var fullAccess = false;
                for (final p in matches) {
                  if (p.specificRule == p.subnet) {
                    fullAccess = true;
                  } else {
                    final ports = p.ports.contains('*')
                        ? (isFr ? 'Tout port' : 'All ports')
                        : 'Ports: ${p.ports.join(',')}';
                    details.add('${p.specificRule} ($ports)');
                  }
                }
                final statusText = fullAccess
                    ? (isFr ? 'Accès complet' : 'Full access')
                    : '${isFr ? 'Partiel' : 'Partial'} : ${details.join(', ')}';

                accessingNodes.add(Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Icon(Icons.check_circle_outline,
                            size: 16, color: Colors.green[700]),
                      ),
                      const SizedBox(width: 8),
                      Text('${candidate.name} : ',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(
                          child: Text(statusText,
                              style: const TextStyle(fontSize: 12))),
                    ],
                  ),
                ));
              }
            }
            if (accessingNodes.isEmpty) {
              content.add(Text(
                  isFr
                      ? 'Aucun accès détecté pour d\'autres machines.'
                      : 'No access detected for other nodes.',
                  style: const TextStyle(
                      fontStyle: FontStyle.italic, color: Colors.grey)));
            } else {
              content.addAll(accessingNodes);
            }
            break;

          case AclGraphNodeKind.sharedPeer:
            final target = node.machine;
            title = isFr
                ? 'Partages inter-utilisateurs (${node.sharedSources.length})'
                : 'Cross-user Shares (${node.sharedSources.length})';
            content.add(Text(isFr
                ? 'Machine cible partagée :'
                : 'Shared target node:'));
            content.add(const SizedBox(height: 4));
            content.add(Text(
              '${target?.name ?? '?'} (${target?.user ?? '?'})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ));
            content.add(const Divider());
            content.add(Text(
                isFr ? 'Machines autorisées à y accéder :' : 'Authorized source nodes:',
                style: const TextStyle(fontWeight: FontWeight.bold)));
            content.add(const SizedBox(height: 6));
            for (final src in node.sharedSources) {
              content.add(Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 10,
                      color: src.online ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${src.name} (${src.user})')),
                  ],
                ),
              ));
            }
            break;
        }

        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: content,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(isFr ? 'Fermer' : 'Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text('$label :',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.grey)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildNodeVisual(
    AclGraphNodeData node, {
    required bool isFocused,
    required bool isFr,
  }) {
    switch (node.kind) {
      case AclGraphNodeKind.server:
        return _buildServerNode();
      case AclGraphNodeKind.user:
        return _buildUserNode(node.user!, isFocused: isFocused);
      case AclGraphNodeKind.machine:
        return _buildMachineNode(node.machine!, isFocused: isFocused);
      case AclGraphNodeKind.internet:
        return _buildSymbolNode(
          Icons.public,
          'Exit via\n${node.machine?.name ?? ''}',
          isFocused: isFocused,
          draggable: node.draggable,
        );
      case AclGraphNodeKind.taildrive:
        return _buildSymbolNode(
          Icons.folder_shared,
          node.shareName ?? node.label,
          isFocused: isFocused,
          draggable: node.draggable,
        );
      case AclGraphNodeKind.lan:
        return _buildSymbolNode(
          Icons.lan,
          node.route ?? node.label,
          isFocused: isFocused,
          draggable: node.draggable,
        );
      case AclGraphNodeKind.sharedPeer:
        return _buildSymbolNode(
          Icons.handshake_outlined,
          isFr
              ? 'Partage\n${node.machine?.name ?? ''}'
              : 'Shared\n${node.machine?.name ?? ''}',
          badgeCount: node.badgeCount,
          isFocused: isFocused,
          draggable: node.draggable,
        );
    }
  }

  Widget _buildUserNode(User user, {required bool isFocused}) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Container(
      width: AclGraphLayoutService.userSize.width,
      height: AclGraphLayoutService.userSize.height,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[850] : Colors.blueGrey[100],
        border: Border.all(
          color: isFocused
              ? theme.colorScheme.primary
              : (isDarkMode ? Colors.blueGrey[700]! : Colors.blueGrey[400]!),
          width: isFocused ? 2.2 : 1.0,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        user.name,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isDarkMode ? Colors.white : Colors.black87,
        ),
      ),
    );
  }

  Widget _buildMachineNode(
    headscale_node.Node machine, {
    required bool isFocused,
  }) {
    final isOnline = machine.online;
    final nodeColor = _getNodeColor(machine);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: AclGraphLayoutService.machineSize.width,
      height: AclGraphLayoutService.machineSize.height,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: nodeColor,
        border: isFocused
            ? Border.all(color: Colors.white, width: 2.5)
            : null,
        boxShadow: isOnline
            ? [
                BoxShadow(
                  color: isDarkMode ? Colors.greenAccent[400]! : Colors.green,
                  spreadRadius: isFocused ? 5 : 3,
                  blurRadius: 15,
                  offset: const Offset(0, 0),
                ),
                BoxShadow(
                  color: nodeColor.withValues(alpha: 0.7),
                  spreadRadius: 1,
                  blurRadius: 3,
                )
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  spreadRadius: 1,
                  blurRadius: 2,
                  offset: const Offset(1, 1),
                )
              ],
      ),
      child: Center(
        child: Text(
          machine.name.length >= 2
              ? machine.name.substring(0, 2).toUpperCase()
              : machine.name.toUpperCase(),
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildSymbolNode(
    IconData icon,
    String label, {
    int badgeCount = 0,
    required bool isFocused,
    required bool draggable,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = isFocused
        ? theme.colorScheme.primary
        : (isDark ? Colors.grey[300] : Colors.grey[700]);

    return Container(
      color: Colors.transparent,
      width: AclGraphLayoutService.symbolSize.width,
      height: AclGraphLayoutService.symbolSize.height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: isFocused
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      )
                    : null,
                child: Icon(icon, size: 28, color: color),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          if (badgeCount > 1)
            Positioned(
              top: -2,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '×$badgeCount',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSecondary,
                  ),
                ),
              ),
            ),
          if (draggable)
            Positioned(
              top: 2,
              left: 8,
              child: Icon(
                Icons.drag_indicator,
                size: 11,
                color: color?.withValues(alpha: 0.45),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildServerNode() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: AclGraphLayoutService.serverSize.width,
      height: AclGraphLayoutService.serverSize.height,
      decoration: ShapeDecoration(
        color: isDarkMode ? Colors.green[800] : Colors.green[200],
        shape: const DiamondBorder(),
        shadows: [
          BoxShadow(
            color: (isDarkMode ? Colors.green[800] : Colors.green[200])!
                .withValues(alpha: 0.5),
            spreadRadius: 2,
            blurRadius: 4,
          )
        ],
      ),
      child: const Center(
        child: Icon(Icons.dns, color: Colors.white, size: 40),
      ),
    );
  }

  String _focusSummaryTitle(AclGraphNodeData node, bool isFr) {
    switch (node.kind) {
      case AclGraphNodeKind.server:
        return isFr ? 'Serveur Headscale' : 'Headscale Server';
      case AclGraphNodeKind.user:
        return '${isFr ? 'Utilisateur' : 'User'} : ${node.label}';
      case AclGraphNodeKind.machine:
        return node.machine?.name ?? node.label;
      case AclGraphNodeKind.internet:
        return 'Exit Node • ${node.machine?.name ?? ''}';
      case AclGraphNodeKind.lan:
        return 'LAN • ${node.route ?? node.label}';
      case AclGraphNodeKind.taildrive:
        return 'Taildrive • ${node.shareName ?? node.label}';
      case AclGraphNodeKind.sharedPeer:
        return isFr
            ? 'Partage cible • ${node.machine?.name ?? ''} (×${node.badgeCount})'
            : 'Shared target • ${node.machine?.name ?? ''} (×${node.badgeCount})';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFr = Localizations.localeOf(context).languageCode == 'fr';
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    if (_graphError != null || _layout == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline,
                  size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(
                isFr
                    ? 'Impossible d\'afficher le graphe ACL.'
                    : 'Unable to display ACL graph.',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              if (_graphError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _graphError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final layout = _layout!;
    final filtered = AclGraphLayoutService.filterLayout(
      layout,
      filter: _activeFilter,
      onlineOnly: _onlineOnly,
    );
    final focus = _focusedNodeId != null
        ? AclGraphLayoutService.computeFocusedIds(layout, _focusedNodeId!)
        : null;

    final Color intraUserColor =
        isDarkMode ? Colors.cyanAccent[200]! : Colors.blue[800]!;
    final Color interUserColor =
        isDarkMode ? Colors.amberAccent[200]! : Colors.purple[800]!;
    final Color exitNodeLinkColor = isDarkMode
        ? Colors.greenAccent[400]!
        : const Color.fromARGB(255, 0, 128, 6);

    final totalWidth = layout.canvasSize.width + _graphPadding * 2;
    final totalHeight = layout.canvasSize.height + _graphPadding * 2;
    final focusedNodeData =
        _focusedNodeId != null ? layout.nodesById[_focusedNodeId!] : null;

    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _clearFocus,
          child: InteractiveViewer(
            transformationController: _transformationController,
            constrained: false,
            boundaryMargin: const EdgeInsets.all(900),
            minScale: 0.08,
            maxScale: 4.5,
            child: SizedBox(
              width: totalWidth,
              height: totalHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Couche 1 : Fibres animées sans recalcul de layout
                  RepaintBoundary(
                    child: CustomPaint(
                      size: Size(totalWidth, totalHeight),
                      painter: _FiberEdgesCanvasPainter(
                        layout: layout,
                        paddingOffset:
                            const Offset(_graphPadding, _graphPadding),
                        customOffsets: _customOffsets,
                        visibleEdgeIndices: filtered.visibleEdgeIndices,
                        focusedEdgeIndices: focus?.edgeIndices,
                        intraUserColor: intraUserColor,
                        interUserColor: interUserColor,
                        exitNodeLinkColor: exitNodeLinkColor,
                        animationController: _animationController,
                        repaintNotifier: _paintNotifier,
                      ),
                    ),
                  ),

                  // Couche 2 : Nœuds interactifs (Focus au tap + Drag & Drop bas)
                  for (final id in layout.orderedNodeIds)
                    if (filtered.visibleNodeIds.contains(id))
                      Builder(
                        builder: (context) {
                          final node = layout.nodesById[id]!;
                          final customOffset =
                              _customOffsets[id] ?? Offset.zero;
                          final effectivePos = node.position +
                              const Offset(_graphPadding, _graphPadding) +
                              customOffset;
                          final isHighlighted =
                              focus == null || focus.nodeIds.contains(id);
                          final isSelected = _focusedNodeId == id;

                          return Positioned(
                            left: effectivePos.dx,
                            top: effectivePos.dy,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: isHighlighted ? 1.0 : 0.14,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _handleNodeTap(node),
                                onDoubleTap: () => _showNodeDetails(node),
                                onPanUpdate: node.draggable
                                    ? (details) {
                                        final scale = _transformationController
                                            .value
                                            .getMaxScaleOnAxis()
                                            .clamp(0.08, 10.0);
                                        setState(() {
                                          _customOffsets[id] =
                                              (_customOffsets[id] ??
                                                      Offset.zero) +
                                                  (details.delta / scale);
                                        });
                                        _paintNotifier.value++;
                                      }
                                    : null,
                                onPanEnd: node.draggable
                                    ? (_) => _saveCustomPositions()
                                    : null,
                                child: _buildNodeVisual(
                                  node,
                                  isFocused: isSelected,
                                  isFr: isFr,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ),
            ),
          ),
        ),

        // Barre de filtres rapides discrets en haut
        Positioned(
          top: 8,
          left: 8,
          right: 8,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: isFr ? 'Tout' : 'All',
                  selected: _activeFilter == AclGraphFilter.all,
                  onTap: () {
                    setState(() => _activeFilter = AclGraphFilter.all);
                    _paintNotifier.value++;
                  },
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: 'Exit',
                  icon: Icons.public,
                  selected: _activeFilter == AclGraphFilter.exit,
                  onTap: () {
                    setState(() => _activeFilter = AclGraphFilter.exit);
                    _paintNotifier.value++;
                  },
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: 'LAN',
                  icon: Icons.lan,
                  selected: _activeFilter == AclGraphFilter.lan,
                  onTap: () {
                    setState(() => _activeFilter = AclGraphFilter.lan);
                    _paintNotifier.value++;
                  },
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: 'Peers',
                  icon: Icons.handshake_outlined,
                  selected: _activeFilter == AclGraphFilter.peers,
                  onTap: () {
                    setState(() => _activeFilter = AclGraphFilter.peers);
                    _paintNotifier.value++;
                  },
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: 'Taildrive',
                  icon: Icons.folder_shared,
                  selected: _activeFilter == AclGraphFilter.taildrive,
                  onTap: () {
                    setState(() => _activeFilter = AclGraphFilter.taildrive);
                    _paintNotifier.value++;
                  },
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: isFr ? 'En ligne' : 'Online',
                  icon: Icons.circle,
                  iconColor: Colors.green,
                  selected: _onlineOnly,
                  onTap: () {
                    setState(() => _onlineOnly = !_onlineOnly);
                    _paintNotifier.value++;
                  },
                ),
              ],
            ),
          ),
        ),

        // Mini-bandeau Focus en bas lorsqu'un élément est sélectionné
        if (focusedNodeData != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 14,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(14),
              color: theme.colorScheme.surface.withValues(alpha: 0.96),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _focusSummaryTitle(focusedNodeData, isFr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            isFr
                                ? '${focus?.edgeIndices.length ?? 0} liaison(s) éclairée(s) • Touchez le fond pour tout revoir'
                                : '${focus?.edgeIndices.length ?? 0} link(s) highlighted • Tap background to reset',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => _showNodeDetails(focusedNodeData),
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: Text(isFr ? 'Détails' : 'Details'),
                    ),
                    IconButton(
                      tooltip: isFr ? 'Tout afficher' : 'Show all',
                      onPressed: _clearFocus,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    this.icon,
    this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: selected
          ? cs.primaryContainer.withValues(alpha: 0.95)
          : theme.cardColor.withValues(alpha: 0.92),
      elevation: selected ? 2 : 1,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? cs.primary
                  : theme.dividerColor.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: iconColor ??
                      (selected ? cs.onPrimaryContainer : cs.onSurfaceVariant),
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? cs.onPrimaryContainer : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FiberEdgesCanvasPainter extends CustomPainter {
  final AclGraphLayoutResult layout;
  final Offset paddingOffset;
  final Map<String, Offset> customOffsets;
  final Set<int> visibleEdgeIndices;
  final Set<int>? focusedEdgeIndices;
  final Color intraUserColor;
  final Color interUserColor;
  final Color exitNodeLinkColor;
  final AnimationController animationController;
  final ValueNotifier<int> repaintNotifier;

  _FiberEdgesCanvasPainter({
    required this.layout,
    required this.paddingOffset,
    required this.customOffsets,
    required this.visibleEdgeIndices,
    required this.focusedEdgeIndices,
    required this.intraUserColor,
    required this.interUserColor,
    required this.exitNodeLinkColor,
    required this.animationController,
    required this.repaintNotifier,
  }) : super(
            repaint: Listenable.merge([animationController, repaintNotifier]));

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < layout.edges.length; i++) {
      if (!visibleEdgeIndices.contains(i)) continue;
      final edge = layout.edges[i];
      final sourceNode = layout.nodesById[edge.sourceId];
      final destNode = layout.nodesById[edge.targetId];
      if (sourceNode == null || destNode == null) continue;

      final isDimmed =
          focusedEdgeIndices != null && !focusedEdgeIndices!.contains(i);
      final alpha = isDimmed ? 0.12 : 1.0;

      final srcOffset = customOffsets[sourceNode.id] ?? Offset.zero;
      final dstOffset = customOffsets[destNode.id] ?? Offset.zero;

      final start = sourceNode.bottomAnchor + paddingOffset + srcOffset;
      final end = destNode.topAnchor + paddingOffset + dstOffset;

      final path = _buildBezierPath(start, end, edge.laneRatio);
      final shouldAnimate = edge.animated && !isDimmed;

      final isStructuralFiber = edge.kind == AclGraphEdgeKind.structuralServer ||
          edge.kind == AclGraphEdgeKind.structuralMachine;

      if (isStructuralFiber) {
        final fiberPaint = Paint()
          ..color = const Color.fromARGB(255, 255, 165, 30)
              .withValues(alpha: alpha)
          ..strokeWidth = 6.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(path, fiberPaint);

        if (shouldAnimate) {
          final flowPaint = Paint()
            ..color = Colors.white.withValues(alpha: alpha)
            ..strokeWidth = 2.0
            ..style = PaintingStyle.stroke;
          _drawAnimatedDashes(canvas, path, flowPaint, isReversed: true);
        } else {
          final staticFlowPaint = Paint()
            ..color = Colors.grey.withValues(alpha: 0.5 * alpha)
            ..strokeWidth = 1.0
            ..style = PaintingStyle.stroke;
          canvas.drawPath(path, staticFlowPaint);
        }
      } else {
        final baseColor = _edgeColor(edge.kind);
        final strokeWidth =
            (edge.kind == AclGraphEdgeKind.structuralRoute ||
                    edge.kind == AclGraphEdgeKind.structuralTaildrive)
                ? 3.2
                : 2.0;

        if (shouldAnimate) {
          final animPaint = Paint()
            ..color = baseColor.withValues(alpha: alpha)
            ..strokeWidth = strokeWidth
            ..style = PaintingStyle.stroke;
          _drawAnimatedDashes(canvas, path, animPaint, isReversed: true);
        } else {
          final staticPaint = Paint()
            ..color = (isDimmed ? baseColor : Colors.grey)
                .withValues(alpha: isDimmed ? alpha : 0.55)
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke;
          canvas.drawPath(path, staticPaint);
        }
      }
    }
  }

  Path _buildBezierPath(Offset start, Offset end, double laneRatio) {
    final path = Path()..moveTo(start.dx, start.dy);
    final deltaY = end.dy - start.dy;
    if (deltaY.abs() < 24.0) {
      // Évite de couper horizontalement à travers les nœuds voisins sur le même rang
      final arcDrop = 40.0 + (end.dx - start.dx).abs() * 0.10 * laneRatio;
      path.cubicTo(
        start.dx,
        start.dy + arcDrop,
        end.dx,
        end.dy + arcDrop,
        end.dx,
        end.dy,
      );
    } else {
      final cpOffset = deltaY * laneRatio;
      path.cubicTo(
        start.dx,
        start.dy + cpOffset,
        end.dx,
        end.dy - cpOffset,
        end.dx,
        end.dy,
      );
    }
    return path;
  }

  Color _edgeColor(AclGraphEdgeKind kind) {
    switch (kind) {
      case AclGraphEdgeKind.structuralServer:
      case AclGraphEdgeKind.structuralMachine:
        return Colors.orange;
      case AclGraphEdgeKind.structuralRoute:
        return const Color.fromARGB(255, 255, 0, 0);
      case AclGraphEdgeKind.structuralTaildrive:
        return Colors.orange;
      case AclGraphEdgeKind.intraUser:
        return intraUserColor;
      case AclGraphEdgeKind.interUser:
        return interUserColor;
      case AclGraphEdgeKind.exitNode:
        return exitNodeLinkColor;
    }
  }

  void _drawAnimatedDashes(
    Canvas canvas,
    Path path,
    Paint paint, {
    required bool isReversed,
  }) {
    final pathMetrics = path.computeMetrics();
    for (final pathMetric in pathMetrics) {
      const double dashWidth = 10.0;
      const double dashSpace = 8.0;
      const double totalDash = dashWidth + dashSpace;

      final double phase = isReversed
          ? animationController.value * totalDash
          : -(animationController.value * totalDash);

      double currentDistance = phase;
      while (currentDistance < pathMetric.length) {
        final double start = currentDistance;
        final double end = currentDistance + dashWidth;
        final double visibleStart = start < 0 ? 0 : start;
        final double visibleEnd =
            end > pathMetric.length ? pathMetric.length : end;
        if (visibleStart < visibleEnd) {
          canvas.drawPath(
            pathMetric.extractPath(visibleStart, visibleEnd),
            paint,
          );
        }
        currentDistance += totalDash;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FiberEdgesCanvasPainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.visibleEdgeIndices != visibleEdgeIndices ||
        oldDelegate.focusedEdgeIndices != focusedEdgeIndices ||
        oldDelegate.intraUserColor != intraUserColor ||
        oldDelegate.interUserColor != interUserColor ||
        oldDelegate.exitNodeLinkColor != exitNodeLinkColor;
  }
}
