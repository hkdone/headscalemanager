import 'package:flutter_test/flutter_test.dart';
import 'package:headscalemanager/models/node.dart';
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/providers/app_provider.dart';
import 'package:headscalemanager/screens/language_onboarding_screen.dart';
import 'package:headscalemanager/services/acl_graph_layout_service.dart';
import 'package:headscalemanager/services/storage_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

User _user({
  required String id,
  required String name,
}) {
  return User(
    id: id,
    name: name,
    createdAt: DateTime.utc(2026, 11, 28),
  );
}

Node _node({
  required String id,
  required String name,
  required String user,
  required String userId,
  required List<String> ips,
  bool online = true,
  List<String> sharedRoutes = const [],
  List<String> tags = const [],
}) {
  return Node(
    id: id,
    machineKey: 'mk-$id',
    hostname: name,
    name: name,
    user: user,
    userId: userId,
    ipAddresses: ips,
    online: online,
    lastSeen: DateTime.utc(2026, 11, 28),
    sharedRoutes: sharedRoutes,
    availableRoutes: sharedRoutes,
    isExitNode:
        sharedRoutes.contains('0.0.0.0/0') || sharedRoutes.contains('::/0'),
    isLanSharer:
        sharedRoutes.any((r) => r != '0.0.0.0/0' && r != '::/0'),
    tags: tags,
    baseDomain: 'example.com',
    endpoint: '',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Plan 12.1 — Onboarding langue & StorageService graphe', () {
    test('hasSelectedLanguage & positions graphe isolées par serveur',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();

      expect(await storage.hasSelectedLanguage(), isFalse);
      await storage.setHasSelectedLanguage(true);
      expect(await storage.hasSelectedLanguage(), isTrue);

      await storage.saveGraphNodePositions('srv-1', {
        'lan_symbol_1_192.168.1.0_24': {'dx': 42.5, 'dy': -18.0},
      });
      await storage.saveGraphNodePositions('srv-2', {
        'internet_symbol_2': {'dx': -10.0, 'dy': 30.0},
      });

      final p1 = await storage.getGraphNodePositions('srv-1');
      final p2 = await storage.getGraphNodePositions('srv-2');
      expect(p1['lan_symbol_1_192.168.1.0_24'], {'dx': 42.5, 'dy': -18.0});
      expect(p2['internet_symbol_2'], {'dx': -10.0, 'dy': 30.0});
      expect(p1.containsKey('internet_symbol_2'), isFalse);

      await storage.clearGraphNodePositions('srv-1');
      expect(await storage.getGraphNodePositions('srv-1'), isEmpty);
      expect(await storage.getGraphNodePositions('srv-2'), isNotEmpty);
    });

    testWidgets(
        'LanguageOnboardingScreen affiche FR/EN simultanément et persiste le choix',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      late AppProvider appProvider;
      await tester.runAsync(() async {
        appProvider = AppProvider();
        await appProvider.isInitialized;
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>.value(
          value: appProvider,
          child: const MaterialApp(
            home: LanguageOnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Choose your language'), findsOneWidget);
      expect(find.textContaining('Choisissez votre langue'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(appProvider.locale.languageCode, 'en');
      await tester.runAsync(() async {
        expect(await StorageService().getLanguage(), 'en');
        expect(await StorageService().hasSelectedLanguage(), isTrue);
      });
      expect(find.text('Continue'), findsOneWidget);

      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();

      expect(appProvider.locale.languageCode, 'fr');
      await tester.runAsync(() async {
        expect(await StorageService().getLanguage(), 'fr');
      });
      expect(find.text('Continuer'), findsOneWidget);
    });
  });

  group('Plan 12.2 — AclGraphLayoutService (pyramide, regroupement, focus, filtres)',
      () {
    test(
        'regroupe N×M partages inter-utilisateurs par machine cible avec badgeCount et préserve la pyramide',
        () {
      final jean = _user(id: 'u1', name: 'jean');
      final clarisse = _user(id: 'u2', name: 'clarisse');

      final j1 = _node(
        id: '1',
        name: 'j-phone',
        user: 'jean',
        userId: 'u1',
        ips: ['100.64.0.1'],
        online: true,
      );
      final j2 = _node(
        id: '2',
        name: 'j-laptop',
        user: 'jean',
        userId: 'u1',
        ips: ['100.64.0.2'],
        online: false,
      );
      final c1 = _node(
        id: '3',
        name: 'c-nas',
        user: 'clarisse',
        userId: 'u2',
        ips: ['100.64.0.3'],
        online: true,
        sharedRoutes: ['192.168.10.0/24', '0.0.0.0/0'],
      );

      final policy = <String, dynamic>{
        'groups': {
          'group:jean': ['jean@'],
          'group:clarisse': ['clarisse@'],
        },
        'hosts': {
          'host-clarisse-c-nas': '100.64.0.3/32',
        },
        'grants': [
          {
            'src': ['group:jean'],
            'dst': ['host-clarisse-c-nas'],
            'ip': ['*'],
          },
          {
            'src': ['group:jean'],
            'dst': ['192.168.10.0/24'],
            'ip': ['*'],
          },
          {
            'src': ['group:jean'],
            'dst': ['autogroup:internet'],
            'ip': ['*'],
          },
        ],
      };

      final layout = AclGraphLayoutService.build(
        users: [jean, clarisse],
        nodes: [j1, j2, c1],
        aclPolicy: policy,
        serverUrl: 'https://hs.example.com',
      );

      // Pyramide : serveur au sommet, puis users, puis machines, puis symboles
      final server = layout.nodesById['server_headscale_server']!;
      final u1Node = layout.nodesById['user_u1']!;
      final m1Node = layout.nodesById['machine_1']!;
      final lanNode = layout.nodesById['lan_symbol_3_192.168.10.0_24']!;
      final exitNode = layout.nodesById['internet_symbol_3']!;
      final sharedTarget = layout.nodesById['shared_peer_target_3']!;

      expect(server.position.dy < u1Node.position.dy, isTrue);
      expect(u1Node.position.dy < m1Node.position.dy, isTrue);
      expect(m1Node.position.dy < lanNode.position.dy, isTrue);
      expect(lanNode.position.dy < exitNode.position.dy, isTrue);
      expect(exitNode.position.dy < sharedTarget.position.dy, isTrue);

      // Regroupement : une seule icône shared_peer_target_3 pour j1 ET j2 -> c1
      final sharedPeerNodes = layout.nodesById.values
          .where((n) => n.kind == AclGraphNodeKind.sharedPeer)
          .toList();
      expect(sharedPeerNodes.length, 1);
      expect(sharedTarget.badgeCount, 2);
      expect(sharedTarget.sharedSources.map((n) => n.id), containsAll(['1', '2']));
      expect(sharedTarget.draggable, isTrue);
      expect(lanNode.draggable, isTrue);
      expect(exitNode.draggable, isTrue);

      // Les arêtes impliquant j2 (offline) doivent être marquées animated=false
      final j2ToShared = layout.edges.firstWhere(
        (e) => e.sourceId == 'machine_2' && e.targetId == 'shared_peer_target_3',
      );
      final j1ToShared = layout.edges.firstWhere(
        (e) => e.sourceId == 'machine_1' && e.targetId == 'shared_peer_target_3',
      );
      expect(j2ToShared.animated, isFalse);
      expect(j1ToShared.animated, isTrue);

      // Focus sur machine_1 : éclaire machine_1, user_u1, server, lan, exit, shared_peer_target_3
      final focus = AclGraphLayoutService.computeFocusedIds(layout, 'machine_1');
      expect(
        focus.nodeIds,
        containsAll([
          'machine_1',
          'user_u1',
          'server_headscale_server',
          'lan_symbol_3_192.168.10.0_24',
          'internet_symbol_3',
          'shared_peer_target_3',
          'machine_3',
          'user_u2',
        ]),
      );
      expect(focus.nodeIds.contains('machine_2'), isFalse);

      // Filtre LAN : garde server/users/machines + LAN, masque internet & sharedPeer
      final lanOnly = AclGraphLayoutService.filterLayout(
        layout,
        filter: AclGraphFilter.lan,
        onlineOnly: false,
      );
      expect(lanOnly.visibleNodeIds.contains('lan_symbol_3_192.168.10.0_24'), isTrue);
      expect(lanOnly.visibleNodeIds.contains('internet_symbol_3'), isFalse);
      expect(lanOnly.visibleNodeIds.contains('shared_peer_target_3'), isFalse);

      // Filtre En ligne : masque machine_2 offline
      final onlineOnly = AclGraphLayoutService.filterLayout(
        layout,
        filter: AclGraphFilter.all,
        onlineOnly: true,
      );
      expect(onlineOnly.visibleNodeIds.contains('machine_1'), isTrue);
      expect(onlineOnly.visibleNodeIds.contains('machine_2'), isFalse);
    });
  });
}
