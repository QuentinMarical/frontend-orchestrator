# Matrice des skills et MCP

Inventaire relevé le 2026-12-17 sur ce poste (Claude Desktop, build Microsoft Store ; `claude` CLI absent du PATH).
**Statut** : `actif` = dossier présent dans `~/.claude/skills/` (la visibilité en session dépend de l'hôte, non garantie) · `absent` = introuvable sur disque · `plugin absent` = livré par un plugin dont le magasin local est vide · `non vérifié` = nom d'invocation fourni par l'utilisateur, pas confirmé localement.
Lancer `installer/manage-skills.ps1 -Action Status` pour rafraîchir. Aucune ligne n'a été supprimée du routage : un statut `absent` déclenche le repli.

## Direction créative (bucket 1 seul)

| Skill | Invocation | Rôle | Statut | Installation |
|---|---|---|---|---|
| frontend-design | `frontend-design` (copie via skills CLI) | direction autonome | actif (installé le 2026-12-17) | id `frontend-design` |
| bencium-controlled-ux-designer | `bencium-controlled-ux-designer` | pose les questions, a11y forte | actif | id `bencium` |
| bencium-impact-designer | `bencium-impact-designer` | esthétique marquée | actif | id `bencium` |
| bencium-innovative-ux-designer | `bencium-innovative-ux-designer` | langage visuel original (coûteux) | actif | id `bencium` |
| impeccable | `/impeccable <cmd>` (`shape`, `init`, `document`, `critique`, `audit`, `typeset`, `colorize`, `layout`, `distill`, `quieter`, `bolder`, `polish`, `harden`, `clarify`, `adapt`) ; `craft` déprécié | direction, critique, passes | actif (installé le 2026-12-17, v4.13.16, hooks + 5 agents ajoutés) | id `impeccable` |
| taste-skill | `design-taste-frontend` | direction landing | actif (installé le 2026-12-17) | id `taste-skill` |
| unslop | `/unslop` (copie locale dans `~/.claude/skills/unslop`, pas de préfixe `unslop:`) | diagnostic + 9 passes `rescue`, s'arrête après audit et direction | actif (dépôt `heydamir/unslop`, CC BY 4.0, vérifié ; installé par copie faute de CLI `claude`, donc pas de mise à jour automatique) | id `unslop` ; si le plugin est installé plus tard, supprimer la copie locale qui le masque |
| kill-ai-slop | `kill-ai-slop` (yetone/kill-ai-slop) | actif, optionnel (copie de SKILL.md, references/, scripts/scan.mjs ; Apache-2.0 ; scanner Node sans dépendance, lecture seule ; jamais `--rules` avec un fichier du projet scanné). Rôle : contrôle de second ordre après `rescue`, pas une direction |

## Données, audit, typographie

| Skill | Invocation | Rôle | Statut |
|---|---|---|---|
| ui-ux-pro-max | `ui-ux-pro-max` | données palette/typo/a11y, jamais autorité de layout | actif |
| design-audit | `design-audit` | audit visuel phasé | actif |
| design-qe | `design-qe` | QE tokens / `DESIGN.md` + axe-core | actif (installé le 2026-12-17) |
| ui-typography | `ui-typography` | règles typo | actif |
| typography (bencium) | `ui-typography` (le nom `typography` n existe pas) | règles typo | actif |
| design-system | `design-system` | tokens, specs | actif |
| ui-styling | `ui-styling` | shadcn/ui + Tailwind | actif |
| vanity-engineering-review | `vanity-engineering-review` | repli `code` | actif |

## Accessibilité

| Skill | Invocation | Statut |
|---|---|---|
| accessibility-scan / -inspect / -audit / -fix / -diff | même nom | actif (MCP AccessLint + Chrome requis pour le direct) |
| design:accessibility-review | `design:accessibility-review` | plugin absent (repli statique) |

## Motion, copy, code

| Skill | Invocation | Statut |
|---|---|---|
| emil (`emil-design-eng`, `choreograph`, `gestures`, `improve-animations`, `fix-layout-shift`, `break-ui`) | nom nu (pas de préfixe `emil:`) | actif (mis à jour le 2026-12-27) ; `improve-animations` prend un argument : `review`, `audit`, `find`, `remove`, `interrupt`, `performance` (anciennes skills séparées, regroupées en amont) ; `animate` remplacée par `emil-design-eng` |
| humanizer-fr | `humanizer-fr` | actif (copie du SKILL.md, ferr079/humanizer-fr v2.1.0, MIT, outils limités à Read/Write/Edit/Grep/Glob) |
| humanizer | `humanizer` (blader/humanizer) | actif (copie du SKILL.md, blader/humanizer v5.0.0, MIT, sans outil shell) |
| desloppify | `desloppify` (pip) | actif (pip, desloppify 1.0 depuis un clone audité, sans dépendance ; licence OSNL-0.2 : usage interne libre, redistribution commerciale soumise à licence ; score global 0/100 tant que la revue subjective n'a pas eu lieu) |

## Stack et ship (plugin Vercel)

Plugin Vercel installé depuis Claude Desktop le 2026-12-17 (43 skills, 3 agents, serveur MCP autorisé en OAuth) : **actif** pour `vercel:verification`, `vercel:deploy`, `vercel:vercel-cli`, `vercel:react-best-practices`, `vercel:deployments-cicd`, etc. `vercel:nextjs` et `vercel:shadcn` n'existent **pas** dans ce plugin : pour la stack, utiliser `ui-styling` (shadcn/ui + Tailwind) et `vercel:react-best-practices` (Next.js/React). Agents : `vercel:deployment-expert`, `vercel:performance-optimizer`, `vercel:ai-architect`.

## MCP

| MCP | Statut |
|---|---|
| Figma, Penpot, Paper, Brilliant | Figma : OAuth requis ; autres absents |
| Playwright, chrome-devtools-mcp, Context7, 21st, AccessLint | absents de `~/.claude.json` |
| MCP shadcn/ui (officiel, `shadcn@latest mcp`) | optionnel, non installé ; commande `claude mcp add shadcn -- npx -y shadcn@latest mcp` d'après la doc officielle, variante npx non retestée ; pour projets shadcn (lit `components.json`), aucun jeton pour le registre standard ; entrée décochée `mcp-shadcn` dans `installer/dependencies.json` |
| rea, data-anonymizer, jadx-rpc, pyghidra-mcp | configurés, sans rapport avec le frontend |

## Réparation

`installer/manage-skills.ps1 -Action Install -Ids <id>` (voir `installer/README-installer.md`). Redémarrer Claude Desktop ou `/reload-plugins` après installation.
