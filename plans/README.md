# Index des Plans d'Action — Headscale Manager

Ce dossier regroupe par ordre chronologique l'ensemble des plans d'architecture et d'implémentation du projet **Headscale Manager**.

Le tableau de suivi global et les Points de contrôle restent centralisés dans [SUIVI_IMPLEMENTATION.md](../SUIVI_IMPLEMENTATION.md) *(et le registre des versions serveur dans [REGISTRE_DEPRECATION_HEADSCALE.md](../REGISTRE_DEPRECATION_HEADSCALE.md))*.

| #        | Plan                                                                                                                                | Version cible     | Statut                                             |
| -------- | ----------------------------------------------------------------------------------------------------------------------------------- | ----------------- | -------------------------------------------------- |
| **05**   | [Plan 05 — Corrections OIDC & Normalisation](plan_action_05_v1.5.105_oidc_fixes.md)                                                 | `1.5.105`         | ✅ Terminé                                          |
| **06**   | [Plan 06 — Grants `via` Headscale ≥ 0.29](plan_action_06_v2.0.0_grants_via.md)                                                      | `2.0.0`           | ✅ Terminé                                          |
| **07**   | [Plan 07 — Composeur & Éditeur de Grants](plan_action_07_v2.1.0_grants_composer.md)                                                 | `2.1.0`           | ✅ Terminé                                          |
| **08**   | [Plan 08 — Compatibilité Multi-Versions & Sécurité ACL (`PolicyPreserver`)](plan_action_08_v2.2.0_compatibilite_et_securite_acl.md) | `2.2.0` / `2.3.0` | ✅ Validé & Mergé                                   |
| **10**   | [Plan 10 — Cybersécurité & Résilience](plan_action_10_v2.4.0_cybersecurite_et_resilience.md)                                        | `2.2.0+157`       | ✅ Validé & Mergé                                   |
| **11**   | [Plan 11 — Diff Visuel, Simulateur ACL, Tailscale SSH & API](plan_action_11_v2.5.0_simulateur_diff_ssh_et_api.md)                   | `2.4.0+161`       | ✅ Validé & Mergé                                   |
| **09**   | [Plan 09 (Cadre global) — Migration ACL Sans Tags & Hybride](plan_action_09_v2.3.0_acl_sans_tags_et_hybride.md)                     | `2.5.x`–`2.6.0`   | ✅ Terminé (`09-0`, `09-A`, `09-B` & `09-C` mergés) |
| **09-0** | [Sous-Plan 09-0 — Dépréciation N-2 & Diagnostic d'Alignement](plan_action_09_0_deprecation_audit_et_alignement.md)                  | `2.5.0+165`       | ✅ Validé & Mergé                                   |
| **09-A** | [Sous-Plan 09-A — Cœur Hybride Zéro-Coupure & Groupes](plan_action_09_A_coeur_hybride_et_groupes.md)                                | `2.5.1+166`       | ✅ Validé & Mergé                                   |
| **09-B** | [Sous-Plan 09-B — Arrêt de l'Auto-Tagging Forcé & Centre de Bascule](plan_action_09_B_arret_autotagging_et_assistant_bascule.md)    | `2.5.2+169`       | ✅ Validé & Mergé *(Publication #1)*                |
| **09-C** | [Sous-Plan 09-C — 4ème Moteur Sans Tags & Constructeurs Manuels](plan_action_09_C_moteur_tagless_et_constructeurs.md)               | `2.6.0+170`       | ✅ Validé & Mergé *(Publication #2)*                |
| **12**   | [Plan 12 — Vue Graphique « Effet Wahou » & Onboarding Langue FR/EN](plan_action_12_v2.7.0_graphe_visuel_et_onboarding_langue.md)    | `2.7.0`           | ✅ Validé & Mergé                                   |
