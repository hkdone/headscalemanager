import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:headscalemanager/models/node.dart';
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/services/acl/policy_infrastructure_builder.dart';
import 'package:headscalemanager/services/acl_parser_service.dart';

enum AclGraphNodeKind {
  server,
  user,
  machine,
  lan,
  internet,
  taildrive,
  sharedPeer,
}

enum AclGraphEdgeKind {
  structuralServer,
  structuralMachine,
  structuralRoute,
  structuralTaildrive,
  intraUser,
  interUser,
  exitNode,
}

enum AclGraphFilter {
  all,
  exit,
  lan,
  peers,
  taildrive,
}

class AclGraphNodeData {
  final String id;
  final AclGraphNodeKind kind;
  final Offset position;
  final Size size;
  final bool draggable;
  final bool online;
  final int badgeCount;
  final String label;
  final User? user;
  final Node? machine;
  final String? route;
  final String? shareName;
  final List<Node> sharedSources;

  const AclGraphNodeData({
    required this.id,
    required this.kind,
    required this.position,
    required this.size,
    required this.draggable,
    required this.online,
    this.badgeCount = 0,
    this.label = '',
    this.user,
    this.machine,
    this.route,
    this.shareName,
    this.sharedSources = const [],
  });

  Offset get topCenter => Offset(position.dx + size.width / 2, position.dy);

  Offset get bottomAnchor {
    switch (kind) {
      case AclGraphNodeKind.server:
        return Offset(position.dx + 40.0, position.dy + 80.0);
      case AclGraphNodeKind.user:
        return Offset(position.dx + 60.0, position.dy + 50.0);
      case AclGraphNodeKind.machine:
        return Offset(position.dx + 30.0, position.dy + 40.0);
      case AclGraphNodeKind.lan:
      case AclGraphNodeKind.internet:
      case AclGraphNodeKind.taildrive:
      case AclGraphNodeKind.sharedPeer:
        return Offset(position.dx + size.width / 2, position.dy + 18.0);
    }
  }

  Offset get topAnchor {
    switch (kind) {
      case AclGraphNodeKind.server:
        return Offset(position.dx + 40.0, position.dy);
      case AclGraphNodeKind.user:
        return Offset(position.dx + 60.0, position.dy);
      case AclGraphNodeKind.machine:
        return Offset(position.dx + 30.0, position.dy);
      case AclGraphNodeKind.lan:
      case AclGraphNodeKind.internet:
      case AclGraphNodeKind.taildrive:
      case AclGraphNodeKind.sharedPeer:
        return Offset(position.dx + size.width / 2, position.dy);
    }
  }
}

class AclGraphEdgeData {
  final String sourceId;
  final String targetId;
  final AclGraphEdgeKind kind;
  final double laneRatio;
  final bool animated;

  const AclGraphEdgeData({
    required this.sourceId,
    required this.targetId,
    required this.kind,
    required this.laneRatio,
    required this.animated,
  });
}

class AclGraphLayoutResult {
  final Map<String, AclGraphNodeData> nodesById;
  final List<String> orderedNodeIds;
  final List<AclGraphEdgeData> edges;
  final Size canvasSize;

  const AclGraphLayoutResult({
    required this.nodesById,
    required this.orderedNodeIds,
    required this.edges,
    required this.canvasSize,
  });
}

/// Service pur calculant la topologie pyramide épurée, le regroupement des
/// partages `Shared Peer`, les couloirs de courbes anti-chevauchement,
/// le mode Focus et les filtres sans dépendance widget.
class AclGraphLayoutService {
  static const Size serverSize = Size(80, 80);
  static const Size userSize = Size(120, 50);
  static const Size machineSize = Size(60, 60);
  static const Size symbolSize = Size(68, 92);

  static const double _userLevelY = 180.0;
  static const double _machineLevelY = 360.0;
  static const double _etage1StartY = 490.0;
  static const double _etage1StepY = 108.0;
  static const double _etage2GapY = 68.0;
  static const double _etage2StepY = 104.0;
  static const double _machineSlotWidth = 96.0;
  static const double _minUserBlockWidth = 148.0;
  static const double _userColumnGap = 56.0;

  static AclGraphLayoutResult build({
    required List<User> users,
    required List<Node> nodes,
    required Map<String, dynamic> aclPolicy,
    required String serverUrl,
  }) {
    final parser = AclParserService(
      aclPolicy: aclPolicy,
      allNodes: nodes,
      allUsers: users,
    );

    final nodeById = <String, Node>{for (final n in nodes) n.id: n};
    final permissionsByNodeId = <String, NodePermission>{
      for (final n in nodes) n.id: parser.getPermissionsForNode(n),
    };

    // Association propriétaire -> nœuds
    final ownerKeyByMachineId = <String, String>{};
    final machinesByUserId = <String, List<Node>>{
      for (final u in users) u.id: <Node>[],
    };

    for (final machine in nodes) {
      User? matchedUser;
      for (final u in users) {
        if (PolicyInfrastructureBuilder.nodeBelongsToUser(machine, u)) {
          matchedUser = u;
          break;
        }
      }
      if (matchedUser != null) {
        machinesByUserId[matchedUser.id]!.add(machine);
        ownerKeyByMachineId[machine.id] = matchedUser.id;
      } else {
        ownerKeyByMachineId[machine.id] = machine.getNormalizedOwner();
      }
    }

    for (final list in machinesByUserId.values) {
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

    // Ordonnancement par affinité des utilisateurs ayant des liens inter-utilisateurs
    final orderedUsers = _orderUsersByAffinity(
      users: users,
      nodes: nodes,
      ownerKeyByMachineId: ownerKeyByMachineId,
      permissionsByNodeId: permissionsByNodeId,
    );

    // Placement horizontal des colonnes utilisateurs
    final userPositions = <String, Offset>{};
    final machinePositions = <String, Offset>{};

    double cursorX = 0.0;
    for (final user in orderedUsers) {
      final userMachines = machinesByUserId[user.id] ?? const <Node>[];
      final blockWidth = math.max(
        _minUserBlockWidth,
        userMachines.length * _machineSlotWidth,
      );

      final blockCenterX = cursorX + blockWidth / 2;
      userPositions[user.id] = Offset(
        blockCenterX - userSize.width / 2,
        _userLevelY,
      );

      if (userMachines.isNotEmpty) {
        final machinesSpan = (userMachines.length - 1) * _machineSlotWidth;
        final firstMachineCenterX = blockCenterX - machinesSpan / 2;
        for (int i = 0; i < userMachines.length; i++) {
          final m = userMachines[i];
          final centerX = firstMachineCenterX + i * _machineSlotWidth;
          machinePositions[m.id] = Offset(
            centerX - machineSize.width / 2,
            _machineLevelY,
          );
        }
      }

      cursorX += blockWidth + _userColumnGap;
    }

    // Machines orphelines éventuelles (sans utilisateur dans la liste)
    final orphanMachines = nodes
        .where((m) => !machinePositions.containsKey(m.id))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    for (int i = 0; i < orphanMachines.length; i++) {
      final m = orphanMachines[i];
      machinePositions[m.id] = Offset(
        cursorX + i * _machineSlotWidth,
        _machineLevelY,
      );
    }

    final totalWidth = math.max(
      serverSize.width,
      cursorX - (orderedUsers.isEmpty ? 0.0 : _userColumnGap) +
          (orphanMachines.isEmpty ? 0.0 : orphanMachines.length * _machineSlotWidth),
    );
    final serverX = (totalWidth - serverSize.width) / 2;

    final graphNodes = <String, AclGraphNodeData>{};
    final orderedIds = <String>[];
    final edges = <AclGraphEdgeData>[];
    final edgeKeys = <String>{};

    void addNode(AclGraphNodeData data) {
      if (!graphNodes.containsKey(data.id)) {
        orderedIds.add(data.id);
      }
      graphNodes[data.id] = data;
    }

    void addEdge(
      String sourceId,
      String targetId,
      AclGraphEdgeKind kind, {
      required bool animated,
    }) {
      final dedupeKey = '$sourceId->$targetId#${kind.name}';
      if (!edgeKeys.add(dedupeKey)) return;
      final slot = edges.length;
      edges.add(AclGraphEdgeData(
        sourceId: sourceId,
        targetId: targetId,
        kind: kind,
        laneRatio: _laneRatioForKind(kind, slot),
        animated: animated,
      ));
    }

    // Niveau 0 : Serveur
    const serverId = 'server_headscale_server';
    addNode(AclGraphNodeData(
      id: serverId,
      kind: AclGraphNodeKind.server,
      position: Offset(serverX, 0.0),
      size: serverSize,
      draggable: false,
      online: true,
      label: serverUrl,
    ));

    // Niveau 1 : Utilisateurs
    for (final user in orderedUsers) {
      final userId = 'user_${user.id}';
      addNode(AclGraphNodeData(
        id: userId,
        kind: AclGraphNodeKind.user,
        position: userPositions[user.id]!,
        size: userSize,
        draggable: false,
        online: true,
        label: user.name,
        user: user,
      ));
      addEdge(
        serverId,
        userId,
        AclGraphEdgeKind.structuralServer,
        animated: true,
      );
    }

    // Niveau 2 : Machines
    for (final machine in nodes) {
      final mPos = machinePositions[machine.id]!;
      final mId = 'machine_${machine.id}';
      addNode(AclGraphNodeData(
        id: mId,
        kind: AclGraphNodeKind.machine,
        position: mPos,
        size: machineSize,
        draggable: false,
        online: machine.online,
        label: machine.name,
        machine: machine,
      ));

      final ownerKey = ownerKeyByMachineId[machine.id];
      final parentUser = orderedUsers.where((u) => u.id == ownerKey).firstOrNull;
      if (parentUser != null) {
        addEdge(
          'user_${parentUser.id}',
          mId,
          AclGraphEdgeKind.structuralMachine,
          animated: machine.online,
        );
      }
    }

    // Niveau 3 (Étage 1) : Ressources propres sous chaque machine (LAN, Exit, Taildrive)
    final ownerStacks = <String, int>{};
    double maxEtage1Bottom = _machineLevelY + machineSize.height;

    Offset nextEtage1Position(Node owner) {
      final idx = ownerStacks[owner.id] ?? 0;
      ownerStacks[owner.id] = idx + 1;
      final mPos = machinePositions[owner.id]!;
      final x = mPos.dx + (machineSize.width - symbolSize.width) / 2;
      final y = _etage1StartY + idx * _etage1StepY;
      maxEtage1Bottom = math.max(maxEtage1Bottom, y + symbolSize.height);
      return Offset(x, y);
    }

    for (final machine in nodes) {
      final sortedRoutes = List<String>.from(machine.sharedRoutes)
        ..sort((a, b) {
          final aTrim = a.trim();
          final bTrim = b.trim();
          final aIsExit = aTrim == '0.0.0.0/0' || aTrim == '::/0';
          final bIsExit = bTrim == '0.0.0.0/0' || bTrim == '::/0';
          if (aIsExit != bIsExit) return aIsExit ? 1 : -1;
          return aTrim.compareTo(bTrim);
        });
      for (final route in sortedRoutes) {
        final trimmed = route.trim();
        final isExit = trimmed == '0.0.0.0/0' || trimmed == '::/0';
        final symbolId = isExit
            ? 'internet_symbol_${machine.id}'
            : 'lan_symbol_${machine.id}_${trimmed.replaceAll('/', '_')}';
        if (graphNodes.containsKey(symbolId)) continue;

        addNode(AclGraphNodeData(
          id: symbolId,
          kind: isExit ? AclGraphNodeKind.internet : AclGraphNodeKind.lan,
          position: nextEtage1Position(machine),
          size: symbolSize,
          draggable: true,
          online: machine.online,
          label: isExit ? 'Exit via\n${machine.name}' : trimmed,
          machine: machine,
          route: trimmed,
        ));
        addEdge(
          'machine_${machine.id}',
          symbolId,
          AclGraphEdgeKind.structuralRoute,
          animated: machine.online,
        );
      }
    }

    // Ressources Taildrive déclarées dans les permissions
    for (final machine in nodes) {
      final perms = permissionsByNodeId[machine.id]!;
      for (final td in perms.allowedTaildriveShares) {
        for (final sourceNode in td.sourceNodes) {
          final symbolId = 'taildrive_symbol_${td.shareName}_${sourceNode.id}';
          if (!graphNodes.containsKey(symbolId)) {
            addNode(AclGraphNodeData(
              id: symbolId,
              kind: AclGraphNodeKind.taildrive,
              position: nextEtage1Position(sourceNode),
              size: symbolSize,
              draggable: true,
              online: sourceNode.online,
              label: td.shareName,
              machine: sourceNode,
              shareName: td.shareName,
            ));
            addEdge(
              'machine_${sourceNode.id}',
              symbolId,
              AclGraphEdgeKind.structuralTaildrive,
              animated: sourceNode.online,
            );
          }
        }
      }
    }

    // Collecte des partages inter-utilisateurs regroupés par machine cible
    final sharedSourcesByTargetId = <String, List<Node>>{};

    for (final machine in nodes) {
      final perms = permissionsByNodeId[machine.id]!;
      final sourceOwnerKey = ownerKeyByMachineId[machine.id];
      final sourceGraphId = 'machine_${machine.id}';

      // Subnets partagés
      for (final sub in perms.allowedSubnets) {
        final trimmed = sub.subnet.trim();
        var ownerNodeId = sub.sourceNode?.id;
        if (ownerNodeId == null) {
          for (final n in nodes) {
            if (n.sharedRoutes.contains(trimmed)) {
              ownerNodeId = n.id;
              break;
            }
          }
        }
        final symbolId = ownerNodeId != null
            ? 'lan_symbol_${ownerNodeId}_${trimmed.replaceAll('/', '_')}'
            : 'lan_symbol_${trimmed.replaceAll('/', '_')}';
        final targetSymbol = graphNodes[symbolId];
        if (targetSymbol == null) continue;

        final permOwnerKey = sub.sourceNode != null
            ? ownerKeyByMachineId[sub.sourceNode!.id]
            : null;
        final isIntra = permOwnerKey != null && permOwnerKey == sourceOwnerKey;
        final destOnline = targetSymbol.online;

        addEdge(
          sourceGraphId,
          symbolId,
          isIntra ? AclGraphEdgeKind.intraUser : AclGraphEdgeKind.interUser,
          animated: machine.online && destOnline,
        );
      }

      // Exit Nodes autorisés explicitement
      for (final exitPerm in perms.allowedExitNodes) {
        final permSource = exitPerm.sourceNode;
        if (permSource == null) continue;
        final symbolId = 'internet_symbol_${permSource.id}';
        final targetSymbol = graphNodes[symbolId];
        if (targetSymbol == null) continue;

        final isIntra =
            ownerKeyByMachineId[permSource.id] == sourceOwnerKey;
        addEdge(
          sourceGraphId,
          symbolId,
          isIntra ? AclGraphEdgeKind.intraUser : AclGraphEdgeKind.interUser,
          animated: machine.online && permSource.online,
        );
      }

      // Peers (intra-utilisateur vs inter-utilisateurs regroupés sous la cible)
      for (final peer in perms.allowedPeers) {
        final destMachine = peer.node;
        if (destMachine.id == machine.id) continue;
        final destGraphId = 'machine_${destMachine.id}';
        if (!graphNodes.containsKey(destGraphId)) continue;

        final isSameOwner =
            ownerKeyByMachineId[destMachine.id] == sourceOwnerKey;
        if (isSameOwner) {
          final hasReverse = edges.any((e) =>
              e.sourceId == destGraphId &&
              e.targetId == sourceGraphId &&
              e.kind == AclGraphEdgeKind.intraUser);
          if (!hasReverse) {
            addEdge(
              sourceGraphId,
              destGraphId,
              AclGraphEdgeKind.intraUser,
              animated: machine.online && destMachine.online,
            );
          }
        } else {
          final list = sharedSourcesByTargetId.putIfAbsent(
            destMachine.id,
            () => <Node>[],
          );
          if (!list.any((n) => n.id == machine.id)) {
            list.add(machine);
          }
        }
      }

      // Taildrive permissions
      for (final td in perms.allowedTaildriveShares) {
        for (final srcNode in td.sourceNodes) {
          final symbolId = 'taildrive_symbol_${td.shareName}_${srcNode.id}';
          if (!graphNodes.containsKey(symbolId)) continue;
          final isIntra = ownerKeyByMachineId[srcNode.id] == sourceOwnerKey;
          addEdge(
            sourceGraphId,
            symbolId,
            isIntra ? AclGraphEdgeKind.intraUser : AclGraphEdgeKind.interUser,
            animated: machine.online && srcNode.online,
          );
        }
      }
    }

    // Pass 3 : Exit nodes implicites intra-utilisateur
    final exitNodesByOwner = <String, List<Node>>{};
    for (final n in nodes) {
      if (n.isExitNode) {
        exitNodesByOwner
            .putIfAbsent(ownerKeyByMachineId[n.id] ?? n.getNormalizedOwner(), () => [])
            .add(n);
      }
    }
    for (final machine in nodes) {
      final ownerKey = ownerKeyByMachineId[machine.id] ?? machine.getNormalizedOwner();
      final exitNodes = exitNodesByOwner[ownerKey];
      if (exitNodes == null) continue;
      for (final exitNode in exitNodes) {
        if (machine.id == exitNode.id) continue;
        final symbolId = 'internet_symbol_${exitNode.id}';
        if (!graphNodes.containsKey(symbolId)) continue;
        final alreadyLinked = edges.any((e) =>
            e.sourceId == 'machine_${machine.id}' && e.targetId == symbolId);
        if (!alreadyLinked) {
          addEdge(
            'machine_${machine.id}',
            symbolId,
            AclGraphEdgeKind.exitNode,
            animated: machine.online && exitNode.online,
          );
        }
      }
    }

    // Niveau 4 (Étage 2) : Placement épuré des Shared Peers regroupés sous leur machine cible
    final etage2BaseY = maxEtage1Bottom + _etage2GapY;
    final targetIdsSorted = sharedSourcesByTargetId.keys.toList()
      ..sort((a, b) {
        final ax = machinePositions[a]?.dx ?? 0;
        final bx = machinePositions[b]?.dx ?? 0;
        return ax.compareTo(bx);
      });

    final etage2Stacks = <int, int>{};
    for (final targetId in targetIdsSorted) {
      final targetMachine = nodeById[targetId];
      if (targetMachine == null) continue;
      final sources = List<Node>.from(sharedSourcesByTargetId[targetId]!)
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      final targetPos = machinePositions[targetId]!;
      final x = targetPos.dx + (machineSize.width - symbolSize.width) / 2;
      final bucket = (x / 76).round();
      final row = etage2Stacks[bucket] ?? 0;
      etage2Stacks[bucket] = row + 1;
      final y = etage2BaseY + row * _etage2StepY;

      final symbolId = 'shared_peer_target_$targetId';
      addNode(AclGraphNodeData(
        id: symbolId,
        kind: AclGraphNodeKind.sharedPeer,
        position: Offset(x, y),
        size: symbolSize,
        draggable: true,
        online: targetMachine.online,
        badgeCount: sources.length,
        label: 'Partage\n${targetMachine.name}',
        machine: targetMachine,
        sharedSources: sources,
      ));

      // Lien structurel cible -> ressource partagée
      addEdge(
        'machine_$targetId',
        symbolId,
        AclGraphEdgeKind.interUser,
        animated: targetMachine.online,
      );

      // Liens depuis chaque machine source autorisée
      for (final src in sources) {
        addEdge(
          'machine_${src.id}',
          symbolId,
          AclGraphEdgeKind.interUser,
          animated: src.online && targetMachine.online,
        );
      }
    }

    // Calcul des bornes totales du canevas
    double minX = 0;
    double minY = 0;
    double maxX = 400;
    double maxY = 400;
    if (graphNodes.isNotEmpty) {
      minX = double.infinity;
      minY = double.infinity;
      maxX = double.negativeInfinity;
      maxY = double.negativeInfinity;
      for (final n in graphNodes.values) {
        minX = math.min(minX, n.position.dx);
        minY = math.min(minY, n.position.dy);
        maxX = math.max(maxX, n.position.dx + n.size.width);
        maxY = math.max(maxY, n.position.dy + n.size.height);
      }
      if (minX < 0 || minY < 0) {
        final shiftX = minX < 0 ? -minX : 0.0;
        final shiftY = minY < 0 ? -minY : 0.0;
        for (final id in orderedIds) {
          final n = graphNodes[id]!;
          graphNodes[id] = AclGraphNodeData(
            id: n.id,
            kind: n.kind,
            position: n.position + Offset(shiftX, shiftY),
            size: n.size,
            draggable: n.draggable,
            online: n.online,
            badgeCount: n.badgeCount,
            label: n.label,
            user: n.user,
            machine: n.machine,
            route: n.route,
            shareName: n.shareName,
            sharedSources: n.sharedSources,
          );
        }
        maxX += shiftX;
        maxY += shiftY;
      }
    }

    return AclGraphLayoutResult(
      nodesById: graphNodes,
      orderedNodeIds: orderedIds,
      edges: edges,
      canvasSize: Size(math.max(300, maxX), math.max(300, maxY)),
    );
  }

  static double _laneRatioForKind(AclGraphEdgeKind kind, int slot) {
    switch (kind) {
      case AclGraphEdgeKind.structuralServer:
      case AclGraphEdgeKind.structuralMachine:
      case AclGraphEdgeKind.structuralRoute:
      case AclGraphEdgeKind.structuralTaildrive:
        return 0.50;
      case AclGraphEdgeKind.intraUser:
        return 0.34 + (slot % 4) * 0.04;
      case AclGraphEdgeKind.exitNode:
        return 0.42 + (slot % 3) * 0.04;
      case AclGraphEdgeKind.interUser:
        return 0.62 + (slot % 5) * 0.04;
    }
  }

  static List<User> _orderUsersByAffinity({
    required List<User> users,
    required List<Node> nodes,
    required Map<String, String> ownerKeyByMachineId,
    required Map<String, NodePermission> permissionsByNodeId,
  }) {
    if (users.length <= 2) {
      return List<User>.from(users)
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

    final affinity = <String, Map<String, int>>{};
    void bump(String? a, String? b) {
      if (a == null || b == null || a == b) return;
      affinity.putIfAbsent(a, () => <String, int>{})[b] =
          (affinity[a]?[b] ?? 0) + 1;
      affinity.putIfAbsent(b, () => <String, int>{})[a] =
          (affinity[b]?[a] ?? 0) + 1;
    }

    for (final m in nodes) {
      final srcOwner = ownerKeyByMachineId[m.id];
      final perms = permissionsByNodeId[m.id]!;
      for (final p in perms.allowedPeers) {
        bump(srcOwner, ownerKeyByMachineId[p.node.id]);
      }
      for (final s in perms.allowedSubnets) {
        if (s.sourceNode != null) {
          bump(srcOwner, ownerKeyByMachineId[s.sourceNode!.id]);
        }
      }
      for (final e in perms.allowedExitNodes) {
        if (e.sourceNode != null) {
          bump(srcOwner, ownerKeyByMachineId[e.sourceNode!.id]);
        }
      }
      for (final td in perms.allowedTaildriveShares) {
        for (final srcNode in td.sourceNodes) {
          bump(srcOwner, ownerKeyByMachineId[srcNode.id]);
        }
      }
    }

    int totalScore(String userId) =>
        (affinity[userId]?.values ?? const <int>[]).fold(0, (s, v) => s + v);

    final remaining = List<User>.from(users)
      ..sort((a, b) {
        final cmp = totalScore(b.id).compareTo(totalScore(a.id));
        if (cmp != 0) return cmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final ordered = <User>[remaining.removeAt(0)];
    var placeRight = true;
    while (remaining.isNotEmpty) {
      remaining.sort((a, b) {
        int scoreFor(User candidate) {
          var score = 0;
          for (final placed in ordered) {
            score += affinity[candidate.id]?[placed.id] ?? 0;
          }
          return score;
        }

        final cmp = scoreFor(b).compareTo(scoreFor(a));
        if (cmp != 0) return cmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

      final next = remaining.removeAt(0);
      final leftAnchor = ordered.first;
      final rightAnchor = ordered.last;
      final leftScore = affinity[next.id]?[leftAnchor.id] ?? 0;
      final rightScore = affinity[next.id]?[rightAnchor.id] ?? 0;

      if (rightScore > leftScore) {
        ordered.add(next);
        placeRight = false;
      } else if (leftScore > rightScore) {
        ordered.insert(0, next);
        placeRight = true;
      } else if (placeRight) {
        ordered.add(next);
        placeRight = false;
      } else {
        ordered.insert(0, next);
        placeRight = true;
      }
    }

    return ordered;
  }

  /// Calcule les nœuds et indices d'arêtes éclairés en mode Projecteur (Focus).
  static ({Set<String> nodeIds, Set<int> edgeIndices}) computeFocusedIds(
    AclGraphLayoutResult layout,
    String focusedNodeId,
  ) {
    final focusedNode = layout.nodesById[focusedNodeId];
    if (focusedNode == null) {
      return (nodeIds: const {}, edgeIndices: const {});
    }

    final nodeIds = <String>{focusedNodeId};
    final edgeIndices = <int>{};

    if (focusedNode.kind == AclGraphNodeKind.server) {
      return (
        nodeIds: layout.nodesById.keys.toSet(),
        edgeIndices: {for (int i = 0; i < layout.edges.length; i++) i},
      );
    }

    // Arêtes directes incidentes au nœud sélectionné
    for (int i = 0; i < layout.edges.length; i++) {
      final edge = layout.edges[i];
      if (edge.sourceId == focusedNodeId || edge.targetId == focusedNodeId) {
        edgeIndices.add(i);
        nodeIds.add(edge.sourceId);
        nodeIds.add(edge.targetId);
      }
    }

    // Si on focalise un utilisateur, inclure également toutes ses machines & leurs liens
    if (focusedNode.kind == AclGraphNodeKind.user) {
      final userMachines = <String>{};
      for (int i = 0; i < layout.edges.length; i++) {
        final e = layout.edges[i];
        if (e.sourceId == focusedNodeId &&
            e.kind == AclGraphEdgeKind.structuralMachine) {
          userMachines.add(e.targetId);
          nodeIds.add(e.targetId);
          edgeIndices.add(i);
        }
      }
      for (int i = 0; i < layout.edges.length; i++) {
        final e = layout.edges[i];
        if (userMachines.contains(e.sourceId) ||
            userMachines.contains(e.targetId)) {
          edgeIndices.add(i);
          nodeIds.add(e.sourceId);
          nodeIds.add(e.targetId);
        }
      }
    }

    // Remonter la chaîne structurelle (machine -> user -> server)
    var added = true;
    while (added) {
      added = false;
      for (int i = 0; i < layout.edges.length; i++) {
        final e = layout.edges[i];
        final isStructuralParent = e.kind == AclGraphEdgeKind.structuralServer ||
            e.kind == AclGraphEdgeKind.structuralMachine ||
            e.kind == AclGraphEdgeKind.structuralRoute ||
            e.kind == AclGraphEdgeKind.structuralTaildrive;
        if (isStructuralParent &&
            nodeIds.contains(e.targetId) &&
            !nodeIds.contains(e.sourceId)) {
          nodeIds.add(e.sourceId);
          edgeIndices.add(i);
          added = true;
        } else if (isStructuralParent &&
            nodeIds.contains(e.targetId) &&
            nodeIds.contains(e.sourceId) &&
            !edgeIndices.contains(i)) {
          edgeIndices.add(i);
        }
      }
    }

    return (nodeIds: nodeIds, edgeIndices: edgeIndices);
  }

  /// Filtre les nœuds et arêtes visibles sans recalculer la géométrie.
  static ({Set<String> visibleNodeIds, Set<int> visibleEdgeIndices})
      filterLayout(
    AclGraphLayoutResult layout, {
    required AclGraphFilter filter,
    required bool onlineOnly,
  }) {
    final visibleNodes = <String>{};
    for (final entry in layout.nodesById.entries) {
      final n = entry.value;
      if (onlineOnly && n.kind == AclGraphNodeKind.machine && !n.online) {
        continue;
      }
      if (filter == AclGraphFilter.all) {
        visibleNodes.add(n.id);
      } else {
        final isAnchor = n.kind == AclGraphNodeKind.server ||
            n.kind == AclGraphNodeKind.user ||
            n.kind == AclGraphNodeKind.machine;
        final matchesKind = switch (filter) {
          AclGraphFilter.all => true,
          AclGraphFilter.exit => n.kind == AclGraphNodeKind.internet,
          AclGraphFilter.lan => n.kind == AclGraphNodeKind.lan,
          AclGraphFilter.peers => n.kind == AclGraphNodeKind.sharedPeer,
          AclGraphFilter.taildrive => n.kind == AclGraphNodeKind.taildrive,
        };
        if (isAnchor || matchesKind) {
          visibleNodes.add(n.id);
        }
      }
    }

    final visibleEdges = <int>{};
    for (int i = 0; i < layout.edges.length; i++) {
      final e = layout.edges[i];
      if (!visibleNodes.contains(e.sourceId) ||
          !visibleNodes.contains(e.targetId)) {
        continue;
      }
      final srcKind = layout.nodesById[e.sourceId]?.kind;
      final dstKind = layout.nodesById[e.targetId]?.kind;

      final matchesFilter = switch (filter) {
        AclGraphFilter.all => true,
        AclGraphFilter.exit => e.kind == AclGraphEdgeKind.structuralServer ||
            e.kind == AclGraphEdgeKind.structuralMachine ||
            e.kind == AclGraphEdgeKind.exitNode ||
            dstKind == AclGraphNodeKind.internet ||
            srcKind == AclGraphNodeKind.internet,
        AclGraphFilter.lan => e.kind == AclGraphEdgeKind.structuralServer ||
            e.kind == AclGraphEdgeKind.structuralMachine ||
            dstKind == AclGraphNodeKind.lan ||
            srcKind == AclGraphNodeKind.lan,
        AclGraphFilter.peers => e.kind == AclGraphEdgeKind.structuralServer ||
            e.kind == AclGraphEdgeKind.structuralMachine ||
            dstKind == AclGraphNodeKind.sharedPeer ||
            (e.kind == AclGraphEdgeKind.intraUser &&
                srcKind == AclGraphNodeKind.machine &&
                dstKind == AclGraphNodeKind.machine),
        AclGraphFilter.taildrive => e.kind == AclGraphEdgeKind.structuralServer ||
            e.kind == AclGraphEdgeKind.structuralMachine ||
            e.kind == AclGraphEdgeKind.structuralTaildrive ||
            dstKind == AclGraphNodeKind.taildrive ||
            srcKind == AclGraphNodeKind.taildrive,
      };

      if (matchesFilter) {
        visibleEdges.add(i);
      }
    }

    // En mode onlineOnly, masquer les icônes de service qui n'ont aucune arête active visible
    if (onlineOnly) {
      final connectedServiceIds = <String>{};
      for (final idx in visibleEdges) {
        final e = layout.edges[idx];
        connectedServiceIds.add(e.sourceId);
        connectedServiceIds.add(e.targetId);
      }
      visibleNodes.removeWhere((id) {
        final kind = layout.nodesById[id]?.kind;
        if (kind == null) return false;
        final isService = kind == AclGraphNodeKind.lan ||
            kind == AclGraphNodeKind.internet ||
            kind == AclGraphNodeKind.taildrive ||
            kind == AclGraphNodeKind.sharedPeer;
        return isService && !connectedServiceIds.contains(id);
      });
    }

    return (visibleNodeIds: visibleNodes, visibleEdgeIndices: visibleEdges);
  }
}
