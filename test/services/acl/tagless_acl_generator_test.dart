import 'package:flutter_test/flutter_test.dart';
import 'package:headscalemanager/models/acl_engine_mode.dart';
import 'package:headscalemanager/models/node.dart';
import 'package:headscalemanager/models/taildrive_share.dart';
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/services/acl/acl_policy_orchestrator.dart';
import 'package:headscalemanager/services/acl/alignment_diagnostic_service.dart';
import 'package:headscalemanager/services/acl/tagless_acl_generator.dart';
import 'package:headscalemanager/services/acl_parser_service.dart';

User _user({
  required String id,
  required String name,
  String? email,
  String? displayName,
}) {
  return User(
    id: id,
    name: name,
    email: email,
    displayName: displayName,
    createdAt: DateTime.utc(2026, 11, 27),
  );
}

Node _node({
  required String id,
  required String name,
  required String user,
  String? userId,
  required List<String> ips,
  List<String> tags = const [],
  List<String> sharedRoutes = const [],
}) {
  return Node(
    id: id,
    machineKey: 'mk-$id',
    hostname: name,
    name: name,
    user: user,
    userId: userId ?? 'uid-$user',
    ipAddresses: ips,
    online: true,
    lastSeen: DateTime.utc(2026, 11, 27),
    sharedRoutes: sharedRoutes,
    availableRoutes: sharedRoutes,
    isExitNode: sharedRoutes.contains('0.0.0.0/0') || sharedRoutes.contains('::/0'),
    isLanSharer: sharedRoutes.any((r) => r != '0.0.0.0/0' && r != '::/0'),
    tags: tags,
    baseDomain: 'example.com',
    endpoint: '',
  );
}

void main() {
  group('Lot 1 (09-C.1) — TaglessAclGeneratorService & 8 Architectures', () {
    final generator = TaglessAclGeneratorService();
    final orchestrator = AclPolicyOrchestrator();

    test('1. tagless + >= 0.29 (0.29.2) + parc 100 % sans tag (local + OIDC + Exit + LAN + Taildrive)', () {
      final jean = _user(id: 'u1', name: 'jean');
      final ely = _user(
        id: 'u2',
        name: 'ely@synology.me',
        email: 'ely@synology.me',
      );

      final jeanLaptop = _node(
        id: 'n1',
        name: 'laptop-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final jeanHomeRouter = _node(
        id: 'n2',
        name: 'box-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.11'],
        sharedRoutes: const ['0.0.0.0/0', '192.168.10.0/24'],
      );
      final elyPhone = _node(
        id: 'n3',
        name: 'pixel-ely',
        user: 'ely@synology.me',
        userId: 'u2',
        ips: const ['100.64.0.20'],
      );

      final share = TaildriveShare(
        sourceNodeId: 'n1',
        shareName: 'docs',
        localPath: '/srv/docs',
        recipient: 'jean',
        accessMode: TaildriveAccessMode.rw,
      );

      final policy = generator.generatePolicy(
        users: [jean, ely],
        nodes: [jeanLaptop, jeanHomeRouter, elyPhone],
        taildriveShares: [share],
        serverVersion: '0.29.2',
      );

      expect(policy['groups'], {
        'group:jean': ['jean@'],
        'group:ely': ['ely@synology.me'],
      });
      expect(policy['tagOwners'], isEmpty);
      expect(policy['hosts'], {
        'host-jean-laptop-jean': '100.64.0.10',
        'host-jean-box-jean': '100.64.0.11',
        'host-ely-pixel-ely': '100.64.0.20',
      });
      expect(policy['autoApprovers'], {
        'routes': {
          '0.0.0.0/0': ['group:jean'],
          '192.168.10.0/24': ['group:jean'],
        },
      });

      final grants = policy['grants'] as List<dynamic>;
      expect(grants, isNotEmpty);
      for (final g in grants.whereType<Map>()) {
        if (g['app'] == null) {
          expect(g.containsKey('via'), isFalse);
        }
      }
      expect(policy['nodeAttrs'], isNotNull);

      final parser = AclParserService(
        aclPolicy: policy,
        allNodes: [jeanLaptop, jeanHomeRouter, elyPhone],
        allUsers: [jean, ely],
      );

      // Intra-user OK, Internet OK, LAN OK, cross-user bloqué
      expect(
        parser.simulateConnection(sourceNode: jeanLaptop, destination: '100.64.0.11').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: jeanLaptop, destination: 'autogroup:internet').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: jeanLaptop, destination: '192.168.10.50').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: elyPhone, destination: '100.64.0.10').allowed,
        isFalse,
      );
      expect(
        parser.simulateConnection(sourceNode: elyPhone, destination: '192.168.10.50').allowed,
        isFalse,
      );
    });

    test('2. tagless + < 0.29 (0.28.0) + parc 100 % sans tag -> acls classiques sans clé grants', () {
      final jean = _user(id: 'u1', name: 'jean');
      final bob = _user(id: 'u2', name: 'bob', email: 'bob@example.com');

      final jeanPc = _node(
        id: 'n1',
        name: 'pc-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final jeanNas = _node(
        id: 'n2',
        name: 'nas-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.11'],
        sharedRoutes: const ['0.0.0.0/0', '192.168.20.0/24'],
      );
      final bobPhone = _node(
        id: 'n3',
        name: 'phone-bob',
        user: 'bob@example.com',
        userId: 'u2',
        ips: const ['100.64.0.20'],
      );

      final policy = orchestrator.generatePolicy(
        engineMode: AclEngineMode.tagless,
        users: [jean, bob],
        nodes: [jeanPc, jeanNas, bobPhone],
        serverVersion: '0.28.0',
      );

      expect(policy.containsKey('grants'), isFalse);
      expect(policy.containsKey('nodeAttrs'), isFalse);
      expect(policy['tagOwners'], isEmpty);
      expect(policy['acls'], isA<List>());

      final parser = AclParserService(
        aclPolicy: policy,
        allNodes: [jeanPc, jeanNas, bobPhone],
        allUsers: [jean, bob],
      );

      expect(
        parser.simulateConnection(sourceNode: jeanPc, destination: '100.64.0.11').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: jeanPc, destination: 'autogroup:internet').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: jeanPc, destination: '192.168.20.12').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: bobPhone, destination: '100.64.0.10').allowed,
        isFalse,
      );
    });

    test('3. tagless + >= 0.29 (0.29.2) + parc hybride -> tolérance hybride, via sur routeur tagué, tagOwners épuré', () {
      final jean = _user(id: 'u1', name: 'jean');
      final clara = _user(id: 'u2', name: 'clara', email: 'clara@oidc.org');

      final jeanPhone = _node(
        id: 'n1',
        name: 'pixel-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final jeanLanRouter = _node(
        id: 'n2',
        name: 'router-jean',
        user: 'tagged-devices',
        userId: 'u1',
        ips: const ['100.64.0.11'],
        tags: const ['tag:jean-client', 'tag:jean-lan-sharer'],
        sharedRoutes: const ['192.168.1.0/24'],
      );
      final claraPhone = _node(
        id: 'n3',
        name: 'iphone-clara',
        user: 'clara@oidc.org',
        userId: 'u2',
        ips: const ['100.64.0.20'],
      );

      final policy = generator.generatePolicy(
        users: [jean, clara],
        nodes: [jeanPhone, jeanLanRouter, claraPhone],
        serverVersion: '0.29.2',
      );

      final tagOwners = policy['tagOwners'] as Map;
      // Uniquement les tags actifs de jean, rien pour clara ni -exit-node inutilisé
      expect(tagOwners.keys.toSet(), {'tag:jean-client', 'tag:jean-lan-sharer'});
      expect(tagOwners.containsKey('tag:clara-client'), isFalse);

      final grants = policy['grants'] as List<dynamic>;
      final jeanLanGrant = grants.whereType<Map>().firstWhere(
            (g) => (g['dst'] as List).contains('192.168.1.0/24'),
          );
      expect(jeanLanGrant['via'], ['tag:jean-lan-sharer']);
      expect(
        jeanLanGrant['src'],
        containsAll(['group:jean', 'tag:jean-client', 'tag:jean-lan-sharer']),
      );

      final parser = AclParserService(
        aclPolicy: policy,
        allNodes: [jeanPhone, jeanLanRouter, claraPhone],
        allUsers: [jean, clara],
      );

      // Communication bidirectionnelle sans tag <-> tagué pour jean
      expect(
        parser.simulateConnection(sourceNode: jeanPhone, destination: '100.64.0.11').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: jeanLanRouter, destination: '100.64.0.10').allowed,
        isTrue,
      );
      final lanSim = parser.simulateConnection(
        sourceNode: jeanPhone,
        destination: '192.168.1.42',
      );
      expect(lanSim.allowed, isTrue);
      expect(lanSim.viaNode?.id, 'n2');

      expect(
        parser.simulateConnection(sourceNode: claraPhone, destination: '100.64.0.11').allowed,
        isFalse,
      );
    });

    test('4. tagless + >= 0.29 (0.29.2) + parc 100 % tagué -> tolérance zéro-coupure et via conservé', () {
      final jean = _user(id: 'u1', name: 'jean');
      final nas = _node(
        id: 'n1',
        name: 'nas-jean',
        user: 'tagged-devices',
        userId: 'u1',
        ips: const ['100.64.0.10'],
        tags: const ['tag:jean-client', 'tag:jean-exit-node'],
        sharedRoutes: const ['0.0.0.0/0'],
      );
      final pc = _node(
        id: 'n2',
        name: 'pc-jean',
        user: 'tagged-devices',
        userId: 'u1',
        ips: const ['100.64.0.11'],
        tags: const ['tag:jean-client'],
      );

      final policy = generator.generatePolicy(
        users: [jean],
        nodes: [nas, pc],
        serverVersion: '0.29.2',
      );

      expect(policy['hosts'], isEmpty);
      final tagOwners = policy['tagOwners'] as Map;
      expect(tagOwners.keys.toSet(), {'tag:jean-client', 'tag:jean-exit-node'});

      final grants = policy['grants'] as List<dynamic>;
      final internetGrant = grants.whereType<Map>().firstWhere(
            (g) => (g['dst'] as List).contains('autogroup:internet'),
          );
      expect(internetGrant['via'], ['tag:jean-exit-node']);

      final parser = AclParserService(
        aclPolicy: policy,
        allNodes: [nas, pc],
        allUsers: [jean],
      );
      expect(
        parser.simulateConnection(sourceNode: pc, destination: '100.64.0.10').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: pc, destination: 'autogroup:internet').allowed,
        isTrue,
      );
    });

    test('5. tagless + < 0.29 (0.28.0) + parc hybride -> acls hybrides et simulation OK', () {
      final jean = _user(id: 'u1', name: 'jean');
      final laptop = _node(
        id: 'n1',
        name: 'laptop-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final server = _node(
        id: 'n2',
        name: 'srv-jean',
        user: 'tagged-devices',
        userId: 'u1',
        ips: const ['100.64.0.11'],
        tags: const ['tag:jean-client', 'tag:jean-lan-sharer'],
        sharedRoutes: const ['10.20.0.0/16'],
      );

      final policy = generator.generatePolicy(
        users: [jean],
        nodes: [laptop, server],
        serverVersion: '0.28.0',
      );

      expect(policy.containsKey('grants'), isFalse);
      final acls = policy['acls'] as List<dynamic>;
      expect(acls, hasLength(1));
      final rule = acls.first as Map<String, dynamic>;
      expect(
        rule['src'],
        containsAll(['group:jean', 'tag:jean-client', 'tag:jean-lan-sharer']),
      );

      final parser = AclParserService(
        aclPolicy: policy,
        allNodes: [laptop, server],
        allUsers: [jean],
      );
      expect(
        parser.simulateConnection(sourceNode: laptop, destination: '100.64.0.11').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: server, destination: '100.64.0.10').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: laptop, destination: '10.20.1.5').allowed,
        isTrue,
      );
    });

    test('6. Non-régression AclPolicyOrchestrator & sérialisation AclEngineMode.tagless', () {
      expect(AclEngineModeStorage.fromStorageKey('tagless'), AclEngineMode.tagless);
      expect(AclEngineMode.tagless.storageKey, 'tagless');

      final jean = _user(id: 'u1', name: 'jean');
      final tagged = _node(
        id: 'n1',
        name: 'pc-jean',
        user: 'tagged-devices',
        userId: 'u1',
        ips: const ['100.64.0.10'],
        tags: const ['tag:jean-client'],
      );

      final stdPolicy = orchestrator.generatePolicy(
        engineMode: AclEngineMode.standard,
        users: [jean],
        nodes: [tagged],
        serverVersion: '0.29.2',
      );
      expect(stdPolicy.containsKey('grants'), isFalse);
      expect((stdPolicy['tagOwners'] as Map).keys, contains('tag:jean-exit-node'));

      final grantsPolicy = orchestrator.generatePolicy(
        engineMode: AclEngineMode.grantsV29,
        users: [jean],
        nodes: [tagged],
        serverVersion: '0.29.2',
      );
      expect(grantsPolicy['grants'], isA<List>());

      final fallbackPolicy = orchestrator.generatePolicy(
        engineMode: AclEngineMode.grantsV29,
        users: [jean],
        nodes: [tagged],
        serverVersion: '0.28.0',
      );
      expect(fallbackPolicy.containsKey('grants'), isFalse);

      final legacyNode = _node(
        id: 'n2',
        name: 'legacy-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.12'],
        tags: const ['tag:jean-client;exit-node'],
      );
      final legacyPolicy = orchestrator.generatePolicy(
        engineMode: AclEngineMode.legacy,
        users: [jean],
        nodes: [legacyNode],
        serverVersion: '0.28.0',
      );
      expect(legacyPolicy['acls'], isA<List>());
    });

    test('7. AlignmentDiagnosticService en mode tagless (0.29.2 et 0.28.0)', () {
      final jean = _user(id: 'u1', name: 'jean');
      final node = _node(
        id: 'n1',
        name: 'laptop-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );

      final policyV29 = generator.generatePolicy(
        users: [jean],
        nodes: [node],
        serverVersion: '0.29.2',
      );
      final reportCleanV29 = AlignmentDiagnosticService.inspect(
        users: [jean],
        nodes: [node],
        serverPolicy: policyV29,
        serverVersion: '0.29.2',
        engineMode: AclEngineMode.tagless,
      );
      expect(reportCleanV29.isClean, isTrue);

      final policyV28 = generator.generatePolicy(
        users: [jean],
        nodes: [node],
        serverVersion: '0.28.0',
      );
      final reportCleanV28 = AlignmentDiagnosticService.inspect(
        users: [jean],
        nodes: [node],
        serverPolicy: policyV28,
        serverVersion: '0.28.0',
        engineMode: AclEngineMode.tagless,
      );
      expect(reportCleanV28.isClean, isTrue);

      // Sur 0.29.2 avec une vieille policy en acls seul -> info "prêt pour Grants Sans Tags"
      final reportNeedsUpgrade = AlignmentDiagnosticService.inspect(
        users: [jean],
        nodes: [node],
        serverPolicy: policyV28,
        serverVersion: '0.29.2',
        engineMode: AclEngineMode.tagless,
      );
      expect(
        reportNeedsUpgrade.issues.any(
          (i) =>
              i.type == AlignmentIssueType.incompatibleEngineOrVersion &&
              i.severity == AlignmentIssueSeverity.info,
        ),
        isTrue,
      );
    });
  });
}
