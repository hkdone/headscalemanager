import 'package:flutter_test/flutter_test.dart';
import 'package:headscalemanager/models/acl_engine_mode.dart';
import 'package:headscalemanager/models/acl_puzzle_model.dart';
import 'package:headscalemanager/models/node.dart';
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/services/acl/acl_policy_orchestrator.dart';
import 'package:headscalemanager/services/acl/grant_composer_service.dart';
import 'package:headscalemanager/services/acl/grants_v29_generator.dart';
import 'package:headscalemanager/services/acl/policy_preserver.dart';
import 'package:headscalemanager/services/acl/tagless_acl_generator.dart';
import 'package:headscalemanager/services/acl_parser_service.dart';
import 'package:headscalemanager/services/acl_puzzle_service.dart';
import 'package:headscalemanager/widgets/acl/ssh_rules_list_view.dart';

User _user({
  required String id,
  required String name,
  String? email,
}) {
  return User(
    id: id,
    name: name,
    email: email,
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
  group('Lot 2 (09-C.2) — Builders Manuels & PolicyPreserver Sécurisé', () {
    test('1. GrantComposerService détecte routeurs sans tag et expose group: + host-*', () {
      final jean = _user(id: 'u1', name: 'jean');
      final ely = _user(
        id: 'u2',
        name: 'ely@synology.me',
        email: 'ely@synology.me',
      );
      final elyBox = _node(
        id: 'n1',
        name: 'box-ely',
        user: 'ely@synology.me',
        userId: 'u2',
        ips: const ['100.64.0.20'],
        sharedRoutes: const ['0.0.0.0/0', '192.168.50.0/24'],
      );
      final jeanRouter = _node(
        id: 'n2',
        name: 'srv-jean',
        user: 'tagged-devices',
        userId: 'u1',
        ips: const ['100.64.0.10'],
        tags: const ['tag:jean-client', 'tag:jean-lan-sharer'],
        sharedRoutes: const ['192.168.1.0/24'],
      );

      final lanRouters = GrantComposerService.routerOptions(
        nodes: [elyBox, jeanRouter],
        users: [jean, ely],
        forExit: false,
      );
      expect(lanRouters.any((r) => r.isTagless && r.selectionKey == 'direct:n1'), isTrue);
      expect(lanRouters.any((r) => !r.isTagless && r.viaTag == 'tag:jean-lan-sharer'), isTrue);

      final exitRouters = GrantComposerService.routerOptions(
        nodes: [elyBox, jeanRouter],
        users: [jean, ely],
        forExit: true,
      );
      expect(exitRouters, hasLength(1));
      expect(exitRouters.first.isTagless, isTrue);
      expect(exitRouters.first.viaTag, isEmpty);
      expect(exitRouters.first.ownerNorm, 'ely');

      final intraDst = GrantComposerService.destinationOptions(
        nodes: [elyBox, jeanRouter],
        users: [jean, ely],
        template: GrantComposerTemplate.intraFleet,
      ).map((o) => o.value).toList();
      expect(intraDst, containsAll(['group:ely', 'host-ely-box-ely', 'tag:jean-client']));

      final restrictedLan = GrantComposerService.destinationOptions(
        nodes: [elyBox, jeanRouter],
        users: [jean, ely],
        template: GrantComposerTemplate.lanAccess,
        restrictToOwnerNorm: 'ely',
      ).map((o) => o.value).toList();
      expect(restrictedLan, ['192.168.50.0/24']);
    });

    test('2. AclPuzzleService reconnaît host-* et hosts manuels, et émet grants en tagless >= 0.29', () {
      final puzzleService = AclPuzzleService();
      final policy = {
        'groups': {
          'group:jean': ['jean@'],
        },
        'tagOwners': {},
        'hosts': {
          'host-jean-laptop': '100.64.0.10',
          'nas-manuel': '192.168.1.50',
        },
        'grants': [
          {
            'src': ['group:jean'],
            'dst': ['host-jean-laptop', 'nas-manuel'],
            'ip': ['*'],
          },
        ],
      };

      final rules = puzzleService.parseJsonToPuzzle(
        jsonPolicy: policy,
        availableEntities: const [],
      );
      expect(rules, hasLength(1));
      expect(rules.first.destinations[0].type, PuzzleEntityType.host);
      expect(rules.first.destinations[1].type, PuzzleEntityType.host);

      final exported = puzzleService.convertPuzzleToJson(
        rules: rules,
        basePolicy: {
          'groups': policy['groups'],
          'tagOwners': policy['tagOwners'],
          'hosts': policy['hosts'],
          'autoApprovers': {'routes': {}},
        },
        emitGrants: true,
      );
      expect(exported['grants'], hasLength(1));
      expect(exported.containsKey('acls'), isFalse);
    });

    test('3. SshRuleValidator valide le modèle sans tag et rejette les cibles cross-group non self', () {
      expect(
        SshRuleValidator.validate(
          src: const ['autogroup:member'],
          dst: const ['autogroup:self'],
          users: const ['autogroup:nonroot', 'root'],
          isFr: true,
        ),
        isNull,
      );
      expect(
        SshRuleValidator.validate(
          src: const ['group:jean'],
          dst: const ['group:jean'],
          users: const ['autogroup:nonroot'],
          isFr: true,
        ),
        isNull,
      );
      expect(
        SshRuleValidator.validate(
          src: const ['group:jean'],
          dst: const ['group:ely'],
          users: const ['autogroup:nonroot'],
          isFr: true,
        ),
        isNotNull,
      );
    });

    test('4. PolicyPreserver remplace tag mort par group: en 100 % sans tag et préserve les règles tierces en mode tagless', () {
      final jean = _user(id: 'u1', name: 'jean');
      final ely = _user(id: 'u2', name: 'ely@synology.me', email: 'ely@synology.me');

      final jeanNode = _node(
        id: 'n1',
        name: 'pc-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final elyNode = _node(
        id: 'n2',
        name: 'pixel-ely',
        user: 'ely@synology.me',
        userId: 'u2',
        ips: const ['100.64.0.20'],
      );

      final generatedTagless = TaglessAclGeneratorService().generatePolicy(
        users: [jean, ely],
        nodes: [jeanNode, elyNode],
        serverVersion: '0.29.2',
      );
      expect(generatedTagless['tagOwners'], isEmpty);

      final serverPolicy = {
        'grants': [
          // Ancienne règle inter-utilisateurs encore écrite avec les anciens tags clients
          {
            'src': ['tag:ely-client'],
            'dst': ['tag:jean-client'],
            'ip': ['*'],
          },
        ],
      };

      final merged = PolicyPreserver.merge(
        generatedTagless,
        serverPolicy,
        preserveCustomRules: true,
        users: [jean, ely],
        nodes: [jeanNode, elyNode],
        includeUntaggedNodes: true,
      );

      final grants = (merged['grants'] as List).whereType<Map>().toList();
      final crossRule = grants.firstWhere(
        (g) =>
            (g['src'] as List).contains('group:ely') &&
            (g['dst'] as List).contains('group:jean'),
      );
      // En 100 % sans tag, les tags morts sont remplacés (pas laissés en erreur dans src/dst)
      expect(crossRule['src'], ['group:ely']);
      expect(crossRule['dst'], ['group:jean']);
    });

    test('5. Routeur tiers passé sans tag SANS ambiguïté -> retire via pour passer en direct', () {
      final ely = _user(id: 'u1', name: 'ely');
      final tiers = _user(id: 'u2', name: 'tiers');

      final elyPhone = _node(
        id: 'n1',
        name: 'phone-ely',
        user: 'ely',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final tiersRouter = _node(
        id: 'n2',
        name: 'box-tiers',
        user: 'tiers',
        userId: 'u2',
        ips: const ['100.64.0.20'],
        sharedRoutes: const ['0.0.0.0/0', '192.168.99.0/24'],
      );

      final generated = TaglessAclGeneratorService().generatePolicy(
        users: [ely, tiers],
        nodes: [elyPhone, tiersRouter],
        serverVersion: '0.29.2',
      );

      final serverPolicy = {
        'grants': [
          {
            'src': ['tag:ely-client'],
            'dst': ['autogroup:internet'],
            'via': ['tag:tiers-exit-node'],
            'ip': ['*'],
          },
          {
            'src': ['tag:ely-client'],
            'dst': ['192.168.99.0/24'],
            'via': ['tag:tiers-lan-sharer'],
            'ip': ['*'],
          },
        ],
      };

      final merged = PolicyPreserver.merge(
        generated,
        serverPolicy,
        preserveCustomRules: true,
        users: [ely, tiers],
        nodes: [elyPhone, tiersRouter],
        includeUntaggedNodes: true,
      );

      final grants = (merged['grants'] as List).whereType<Map>().toList();
      final elyInternet = grants.firstWhere(
        (g) =>
            (g['src'] as List).contains('group:ely') &&
            (g['dst'] as List).contains('autogroup:internet'),
      );
      expect(elyInternet.containsKey('via'), isFalse);

      final elyLan = grants.firstWhere(
        (g) =>
            (g['src'] as List).contains('group:ely') &&
            (g['dst'] as List).contains('192.168.99.0/24'),
      );
      expect(elyLan.containsKey('via'), isFalse);

      final parser = AclParserService(
        aclPolicy: merged,
        allNodes: [elyPhone, tiersRouter],
        allUsers: [ely, tiers],
      );
      expect(
        parser.simulateConnection(sourceNode: elyPhone, destination: 'autogroup:internet').allowed,
        isTrue,
      );
      expect(
        parser.simulateConnection(sourceNode: elyPhone, destination: '192.168.99.42').allowed,
        isTrue,
      );
    });

    test('6. Garde-fou routeur tiers AVEC conflit (2 Exit Nodes ou même LAN CIDR) -> refuse élargissement silencieux', () {
      final ely = _user(id: 'u1', name: 'ely');
      final tiers = _user(id: 'u2', name: 'tiers');
      final jean = _user(id: 'u3', name: 'jean');

      final elyPhone = _node(
        id: 'n1',
        name: 'phone-ely',
        user: 'ely',
        userId: 'u1',
        ips: const ['100.64.0.10'],
      );
      final tiersRouter = _node(
        id: 'n2',
        name: 'box-tiers',
        user: 'tiers',
        userId: 'u2',
        ips: const ['100.64.0.20'],
        sharedRoutes: const ['0.0.0.0/0', '192.168.1.0/24'],
      );
      // Jean possède aussi un Exit Node ET partage le même CIDR 192.168.1.0/24 !
      final jeanRouter = _node(
        id: 'n3',
        name: 'box-jean',
        user: 'tagged-devices',
        userId: 'u3',
        ips: const ['100.64.0.30'],
        tags: const ['tag:jean-client', 'tag:jean-exit-node', 'tag:jean-lan-sharer'],
        sharedRoutes: const ['0.0.0.0/0', '192.168.1.0/24'],
      );

      final generated = TaglessAclGeneratorService().generatePolicy(
        users: [ely, tiers, jean],
        nodes: [elyPhone, tiersRouter, jeanRouter],
        serverVersion: '0.29.2',
      );

      final serverPolicy = {
        'grants': [
          {
            'src': ['tag:ely-client'],
            'dst': ['autogroup:internet'],
            'via': ['tag:tiers-exit-node'],
            'ip': ['*'],
          },
          {
            'src': ['tag:ely-client'],
            'dst': ['192.168.1.0/24'],
            'via': ['tag:tiers-lan-sharer'],
            'ip': ['*'],
          },
        ],
      };

      final merged = PolicyPreserver.merge(
        generated,
        serverPolicy,
        preserveCustomRules: true,
        users: [ely, tiers, jean],
        nodes: [elyPhone, tiersRouter, jeanRouter],
        includeUntaggedNodes: true,
      );

      final grants = (merged['grants'] as List).whereType<Map>().toList();
      // Ely ne doit surtout PAS recevoir un grant sans via qui lui ouvrirait l'Exit Node ou le LAN de Jean !
      final elyToInternet = grants.where(
        (g) =>
            (g['src'] as List).contains('group:ely') &&
            (g['dst'] as List).contains('autogroup:internet'),
      );
      expect(elyToInternet, isEmpty);

      final elyToLan = grants.where(
        (g) =>
            (g['src'] as List).contains('group:ely') &&
            (g['dst'] as List).contains('192.168.1.0/24'),
      );
      expect(elyToLan, isEmpty);
    });

    test('7. Changement de moteur Standard <-> Grants V29 <-> Sans Tags : filtre doublons auto mais garde 100 % des règles custom', () {
      final jean = _user(id: 'u1', name: 'jean');
      final ely = _user(id: 'u2', name: 'ely');

      final jeanPc = _node(
        id: 'n1',
        name: 'pc-jean',
        user: 'jean',
        userId: 'u1',
        ips: const ['100.64.0.10'],
        sharedRoutes: const ['0.0.0.0/0'],
      );
      final elyPc = _node(
        id: 'n2',
        name: 'pc-ely',
        user: 'ely',
        userId: 'u2',
        ips: const ['100.64.0.20'],
      );

      // Politique serveur venant du moteur Standard (acls) avec 2 règles custom à conserver
      final standardPolicy = AclPolicyOrchestrator().generatePolicy(
        engineMode: AclEngineMode.standard,
        users: [jean, ely],
        nodes: [jeanPc, elyPc],
        serverVersion: '0.28.0',
      );
      final standardAcls = List<Map<String, dynamic>>.from(standardPolicy['acls'] as List);
      standardAcls.addAll([
        // Exception port/proto intra-utilisateur -> doit être conservée !
        {
          'action': 'accept',
          'proto': 'tcp',
          'src': ['group:jean'],
          'dst': ['host-jean-pc-jean:443'],
        },
        // Règle inter-utilisateurs -> doit être conservée !
        {
          'action': 'accept',
          'src': ['group:ely'],
          'dst': ['group:jean:22'],
        },
      ]);
      final serverFromStandard = {...standardPolicy, 'acls': standardAcls};

      // Bascule vers Sans Tags >= 0.29 (grants)
      final taglessPolicy = AclPolicyOrchestrator().generatePolicy(
        engineMode: AclEngineMode.tagless,
        users: [jean, ely],
        nodes: [jeanPc, elyPc],
        serverVersion: '0.29.2',
      );
      final mergedToTagless = PolicyPreserver.merge(
        taglessPolicy,
        serverFromStandard,
        preserveCustomRules: true,
        users: [jean, ely],
        nodes: [jeanPc, elyPc],
        includeUntaggedNodes: true,
      );

      final aclsAfterUpgrade = (mergedToTagless['acls'] as List).whereType<Map>().toList();
      // Les 2 anciennes règles auto-générées intra-user (`group:jean -> group:jean:*`, `group:ely -> group:ely:*`) ont été filtrées !
      expect(aclsAfterUpgrade, hasLength(2));
      expect(aclsAfterUpgrade.any((a) => (a['dst'] as List).contains('host-jean-pc-jean:443')), isTrue);
      expect(aclsAfterUpgrade.any((a) => (a['dst'] as List).contains('group:jean:22')), isTrue);

      // Et bascule inverse Grants -> Standard (acls) sur 0.28 :
      final mergedBackToStandard = PolicyPreserver.merge(
        standardPolicy,
        GrantsV29GeneratorService().generatePolicy(
          users: [jean, ely],
          nodes: [jeanPc, elyPc],
          serverVersion: '0.29.2',
        ),
        preserveCustomRules: true,
        users: [jean, ely],
        nodes: [jeanPc, elyPc],
        includeUntaggedNodes: true,
      );
      // Les anciens grants auto-générés ne sont pas dupliqués en extraGrants quand le moteur repasse en Standard (acls) !
      expect(mergedBackToStandard.containsKey('grants'), isFalse);
    });
  });
}
