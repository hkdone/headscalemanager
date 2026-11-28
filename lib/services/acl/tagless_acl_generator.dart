import 'package:flutter/foundation.dart';
import 'package:headscalemanager/models/node.dart';
import 'package:headscalemanager/models/taildrive_share.dart';
import 'package:headscalemanager/models/user.dart';
import 'package:headscalemanager/models/version_info.dart';
import 'package:headscalemanager/services/acl/policy_infrastructure_builder.dart';
import 'package:headscalemanager/services/acl/policy_preserver.dart';
import 'package:headscalemanager/services/acl/taildrive_builder.dart';
import 'package:headscalemanager/utils/string_utils.dart';

/// Générateur ACL orienté utilisateurs (`AclEngineMode.tagless` — « Sans Tags »).
///
/// Émet des `grants` sur Headscale >= 0.29.0 ou des `acls` classiques sur
/// < 0.29.0, s'appuie sur `group:<user>` et les alias `hosts` (`host-*`),
/// épure `tagOwners` pour ne déclarer que les tags réellement actifs sur le parc,
/// et conserve une tolérance hybride automatique si des machines portent encore
/// des tags.
class TaglessAclGeneratorService {
  /// Génère une politique ACL orientée utilisateurs avec tolérance hybride.
  Map<String, dynamic> generatePolicy({
    required List<User> users,
    required List<Node> nodes,
    List<Map<String, dynamic>> temporaryRules = const [],
    List<TaildriveShare> taildriveShares = const [],
    String? serverVersion,
    bool includeUntaggedNodes = true,
  }) {
    final infra = PolicyInfrastructureBuilder.buildStandard(
      users: users,
      nodes: nodes,
      includeUntaggedNodes: true,
    );
    final managedHosts = PolicyInfrastructureBuilder.buildManagedHosts(
      users: users,
      nodes: nodes,
      includeUntaggedNodes: true,
    );

    final activeNodeTags = nodes
        .expand((n) => n.tags)
        .where((t) => t.startsWith('tag:'))
        .toSet();

    final filteredTagOwners = <String, List<String>>{};
    for (final entry in infra.tagOwners.entries) {
      if (activeNodeTags.contains(entry.key) && entry.value.isNotEmpty) {
        filteredTagOwners[entry.key] = List<String>.from(entry.value);
      }
    }

    for (final node in nodes) {
      for (final tag in node.tags) {
        if (!tag.startsWith('tag:')) continue;
        if (filteredTagOwners.containsKey(tag) &&
            filteredTagOwners[tag]!.isNotEmpty) {
          continue;
        }
        final ownerUser = PolicyInfrastructureBuilder.findOwnerUser(node, users);
        final rawSlug = ownerUser != null
            ? normalizeUserName(ownerUser.name)
            : node.getNormalizedOwner();
        final validSlug = (rawSlug.isNotEmpty && rawSlug != 'tagged-devices')
            ? rawSlug
            : (users.isNotEmpty ? normalizeUserName(users.first.name) : '');
        if (validSlug.isNotEmpty) {
          filteredTagOwners[tag] = ['group:$validSlug'];
        }
      }
    }

    final useGrants = serverVersion != null &&
        VersionInfo.checkVersionAtLeast(serverVersion, '0.29.0');

    final acls = PolicyPreserver.compileTemporaryRulesToAcls(temporaryRules);
    final grants = <Map<String, dynamic>>[];

    for (final user in users) {
      final groupName = 'group:${normalizeUserName(user.name)}';
      final normalizedUser = normalizeUserName(user.name);
      final candidateNorms =
          PolicyInfrastructureBuilder.candidateNormalizedNames(user);

      final userNodes = nodes
          .where((node) =>
              PolicyInfrastructureBuilder.nodeBelongsToUser(node, user))
          .toList();
      if (userNodes.isEmpty) continue;

      final activeUserTags = <String>{};
      var hasActiveExitNodes = false;
      var hasUntaggedExitNode = false;
      String? activeExitTag;
      String? activeLanTag;
      final taggedLanRoutes = <String>{};
      final untaggedLanRoutes = <String>{};

      for (final n in userNodes) {
        if (n.tags.isEmpty && n.isExitNode) {
          hasUntaggedExitNode = true;
          hasActiveExitNodes = true;
        } else if (n.isExitNode) {
          hasActiveExitNodes = true;
        }

        for (final t in n.tags) {
          if (t.startsWith('tag:')) {
            activeUserTags.add(t);
          }
          if (t.contains(';exit-node')) {
            hasActiveExitNodes = true;
            activeExitTag ??= t;
          }
          if (t.contains(';lan-sharer')) {
            activeLanTag ??= t;
          }
        }

        for (final norm in candidateNorms) {
          final stdExitTag = 'tag:$norm-exit-node';
          final stdLanTag = 'tag:$norm-lan-sharer';
          if (n.tags.contains(stdExitTag)) {
            hasActiveExitNodes = true;
            activeExitTag ??= stdExitTag;
          }
          if (n.tags.contains(stdLanTag)) {
            activeLanTag ??= stdLanTag;
          }
        }

        for (final route in n.sharedRoutes) {
          if (route != '0.0.0.0/0' && route != '::/0') {
            if (n.tags.isEmpty) {
              untaggedLanRoutes.add(route);
            } else {
              taggedLanRoutes.add(route);
            }
          }
        }
      }

      final sortedTags = activeUserTags.toList()..sort();
      final fleetSubjects = <String>{groupName, ...sortedTags}.toList();
      final sortedTaggedLanRoutes = taggedLanRoutes.toList()..sort();
      final sortedUntaggedLanRoutes = untaggedLanRoutes.toList()..sort();

      if (useGrants) {
        grants.add({
          'src': fleetSubjects,
          'dst': fleetSubjects,
          'ip': ['*'],
        });

        if (hasActiveExitNodes && activeExitTag != null) {
          grants.add({
            'src': fleetSubjects,
            'dst': ['autogroup:internet'],
            'via': [activeExitTag],
            'ip': ['*'],
          });
        }

        if (hasUntaggedExitNode) {
          grants.add({
            'src': fleetSubjects,
            'dst': ['autogroup:internet'],
            'ip': ['*'],
          });
        }

        if (activeLanTag != null) {
          for (final route in sortedTaggedLanRoutes) {
            grants.add({
              'src': fleetSubjects,
              'dst': [route],
              'via': [activeLanTag],
              'ip': ['*'],
            });
          }
        } else {
          // Si un nœud tagué partage un LAN sans tag lan-sharer explicite, ne pas couper.
          for (final route in sortedTaggedLanRoutes) {
            grants.add({
              'src': fleetSubjects,
              'dst': [route],
              'ip': ['*'],
            });
          }
        }

        for (final route in sortedUntaggedLanRoutes) {
          grants.add({
            'src': fleetSubjects,
            'dst': [route],
            'ip': ['*'],
          });
        }
      } else {
        final sortedSubjects = List<String>.from(fleetSubjects)..sort();
        final destinations = <String>{
          for (final s in sortedSubjects) '$s:*',
        };
        if (hasActiveExitNodes || hasUntaggedExitNode) {
          destinations.add('autogroup:internet:*');
        }
        for (final route in sortedTaggedLanRoutes) {
          destinations.add('$route:*');
        }
        for (final route in sortedUntaggedLanRoutes) {
          destinations.add('$route:*');
        }

        acls.add({
          'action': 'accept',
          'src': sortedSubjects,
          'dst': destinations.toList()..sort(),
        });
      }

      debugPrint(
        'DEBUG Tagless: user $normalizedUser useGrants=$useGrants subjects=$fleetSubjects exit=$activeExitTag untaggedExit=$hasUntaggedExitNode lan=$activeLanTag',
      );
    }

    if (useGrants) {
      final taildriveConfig = TaildriveBuilder.build(
        shares: taildriveShares,
        nodes: nodes,
        users: users,
        serverVersion: serverVersion,
      );
      if (taildriveConfig != null) {
        final taildriveGrants =
            taildriveConfig['grants'] as List<Map<String, dynamic>>? ?? [];
        grants.addAll(taildriveGrants);
      }

      final policy = <String, dynamic>{
        'groups': infra.groups,
        'tagOwners': filteredTagOwners,
        'autoApprovers': infra.autoApprovers,
        'acls': acls,
        'grants': grants,
        'hosts': managedHosts,
      };

      final nodeAttrs =
          taildriveConfig?['nodeAttrs'] as List<Map<String, dynamic>>?;
      if (nodeAttrs != null && nodeAttrs.isNotEmpty) {
        policy['nodeAttrs'] = nodeAttrs;
      }

      return policy;
    }

    return <String, dynamic>{
      'groups': infra.groups,
      'tagOwners': filteredTagOwners,
      'autoApprovers': infra.autoApprovers,
      'acls': acls,
      'hosts': managedHosts,
    };
  }
}
