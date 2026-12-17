# Règles de conflit

Un seul skill par bucket et par tâche. Ordre fixe : **ancrage → direction → stack → typographie/motion/copy → contrôle**.

## Buckets d'exclusion mutuelle

| Bucket | Un seul parmi |
|---|---|
| Direction créative | `frontend-design` · `bencium-controlled-ux-designer` · `bencium-impact-designer` · `bencium-innovative-ux-designer` · `impeccable` (`shape`/build) · `taste-skill` (`design-taste-frontend`) · `unslop` (mode `rescue` uniquement) |
| Typographie | `ui-typography` / `typography` · `/impeccable typeset` · passe typo d'`unslop` |
| Audit visuel (lecture seule) | `design-audit` · `/impeccable critique` (+ `audit` technique) · diagnostic initial `unslop` |
| Contrôle navigateur / a11y (complémentaires, **2 maximum**) | AccessLint MCP + Chrome · `design-qe` · Playwright MCP / `chrome-devtools-mcp` · repli `design:accessibility-review` |

## Règles

- `bencium-controlled` (pose des questions) ne se combine jamais avec une direction autonome.
- `ui-ux-pro-max` fournit des **données et de l'a11y** ; jamais autorité de direction, et jamais de layout en `build:landing`.
- La typographie passe **après** le code généré ; les contrôles a11y passent **après** la typographie.
- `craft` (impeccable) est déprécié : router vers `shape` puis build.
- `unslop` en `rescue` : diagnostic, arrêt humain, puis passes ; ne pas enchaîner un second skill de direction.
- Détecteur `impeccable detect` après un `rescue` d'`unslop` : outil de contrôle seulement. Ses alertes sur la palette crème et sur certaines polices peuvent contredire les jetons d'`unslop` ; les ranger en désaccord entre moteurs, les signaler, ne pas boucler pour les faire disparaître.
- `copy` : ne jamais ajouter de contenu factuel absent de la source.
- Skill absent ou MCP indisponible : sauter, signaler en une ligne, prendre le repli (ou `anti-slop-checklist.md`), continuer. Ne jamais simuler un succès.
- Actions sortantes (déploiement prod, push, Pages) : confirmation humaine avant.
- Boucles de qualité : 2 à 3 itérations maximum par barrière.

## Historique de directions (anti-convergence)
Pour `rescue` et `full`, `.unslop/state.json` garde un journal court, cinq entrées au plus, une par build : date, forme de page (la structure, pas le contenu), monde visuel, familles de polices, teinte d'ancrage. Ne pas reprendre la même forme que les trois dernières entrées, ni le même monde et les mêmes polices, sauf demande explicite de l'utilisateur ou `DESIGN.md` verrouillé. Si un fichier de système existe déjà dans le projet, il prime sur l'historique. Le fichier reste local et dans le `.gitignore`.
- `kill-ai-slop` : contrôle de second ordre optionnel après un `rescue` ou un `build`, jamais une direction ni un deuxième audit visuel. Scanner en lecture seule (`scripts/scan.mjs <racine>`) ; ne jamais passer `--rules` avec un fichier du projet scanné ; les détections sont des pistes à confirmer en lisant le code, et les faux positifs (symbole © signalé comme emoji, par exemple) se notent au lieu de se corriger. Le viser sur les sources du projet seulement, jamais sur du CSS de framework compilé ou minifié (Bootstrap par exemple) : il y signale le framework, pas la page. Il complète le détecteur d'`impeccable` sans le remplacer : sur un test, il n'a trouvé que deux faux positifs, alors que le détecteur avait vu la ligne orpheline. Absent : se rabattre sur la section Second ordre de la grille.
