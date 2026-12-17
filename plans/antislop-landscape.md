# Panorama anti-slop : 96 dépôts comparés à frontend-orchestrator

Date de l'analyse : 17 décembre 2026. État au 18 décembre : les points 1 à 5 du plan (section 6) sont appliqués au skill, le point 6 est fait (`humanizer`, `humanizer-fr` et `desloppify` installés), les points 7 et 8 attendent une décision.

## 1. Méthode et limites

- **Vérification** : les 96 dépôts de la liste existent (API GitHub). Aucun n'est archivé ni fork. Un seul a changé de nom : `VoltAgent/awesome-agent-skills` redirige vers `VoltAgent/claude-code-skills`. Les étoiles annoncées sont exactes à quelques pour cent près, sauf `petergyang/no-ai-slop` (annoncé 5,8 k, réel 14,3 k), `anthropics/skills` (193 k contre 209 k) et `VoltAgent/awesome-design-md` (129 k contre 142 k).
- **Téléchargement** : 96 clones superficiels en lecture seule (dernier commit, fichiers texte uniquement, sans hooks, sans LFS, sans symlinks), dans le dossier de travail de la session. **Aucun code n'a été exécuté, aucun skill n'a été installé.**
- **Lecture** : 8 dépôts lus en profondeur (hallmark, unprompted, kill-ai-slop, avoid-ai-design, tastemaker, interface-design, styleseed, taste-skill en partie). Les 88 autres sont **indexés** (structure, noms de skills, comptage de 46 familles de signes sur 1,5 Mo de texte par dépôt au plus), pas lus ligne à ligne. Les comptages mesurent l'attention portée à un sujet, pas la qualité d'une règle ; un dépôt de texte et un dépôt de design ne se comparent pas sur ces chiffres.
- **Non faisable ici** : exécuter les scanners tiers (risque, et non demandé), tester leurs effets sur des pages, juger leurs benchmarks.
- **Rappel de prudence** : les étoiles ne prouvent pas la sûreté. Plusieurs dépôts embarquent des hooks ou des installeurs (hallmark, unprompted). Un skill tiers est une surface d'injection : à auditer avant installation.

## 2. Ce que le corpus dit : un consensus net

Familles les plus présentes (nombre de dépôts sur 96, comptage lexical bruité) : score ou grille de contrôle 85, lint ou scanner 81, variation ou rotation 81, mémoire des décisions 79, vérification dans un vrai navigateur 73, emoji 71, interlettrage 70, chiffres inventés 66, focus visible 65, contraste WCAG 63, états vide/chargement/erreur 62, DESIGN.md et jetons 60, mode sombre par défaut 58.

Le consensus de fond, repris presque partout :
1. Un **plancher** non négociable, mesurable, distinct du goût.
2. Une **direction choisie** pour le sujet (pas une valeur par défaut), documentée dans un fichier (`DESIGN.md`).
3. Une **vérification dans un navigateur réel**, pas à la lecture du code.
4. Une **mémoire** entre sessions pour éviter la convergence.
5. Un **statut honnête** : ne pas dire « réussi » sans preuve.

## 3. Ce que nous faisons déjà

| Besoin | Chez nous |
|---|---|
| Routeur à budget de contexte, un skill par catégorie | `SKILL.md`, `conflict-rules.md` (1 direction, 0-2 spécialistes, 1 contrôle) |
| Direction, critique, détecteur | `impeccable`, `unslop`, `design-taste-frontend`, `frontend-design` installés |
| Motion | `emilkowalski/skills` installé |
| Accessibilité | AccessLint, `accessibility-*`, `design-qe` |
| Arrêts humains, aucun fait inventé | checkpoints, `auto-policy.md`, garde-fou de `copy` |
| Revue indépendante en contexte frais | `impeccable-finish-reviewer` (utilisé sur Signal Flags) |
| Repli sans skill | `anti-slop-checklist.md` (51 cases, enrichie en continu) |
| Boucle de correction bornée | 3 itérations, arrêt après 2 échecs identiques |

## 4. Ce qui nous manque, classé par valeur

1. **Statuts à trois états avec preuve.** `unprompted` n'écrit jamais PASS tant qu'une preuve manque : il écrit INCOMPLETE, et un « N/A » doit être prouvé. Nous avons la règle « ne jamais simuler un succès » mais pas le statut. À ajouter au résumé final et à `auto-policy.md`.
2. **Étages de gravité.** `hallmark` sépare le **plancher** (jamais waivable), les **réflexes** (waivables avec une raison écrite) et les **finitions** (n'arrêtent jamais). Notre grille est plate. À reprendre.
3. **Contrôle de second ordre.** `kill-ai-slop` (section « slop évolué ») et `avoid-ai-design` constatent que le remplaçant du slop en est un : « le terminal de bon goût » (mono partout, presque noir, un accent chaud), « le tableau de bord éditorial » (grand salut en serif, papier crème, étiquette en capitales), Space Grotesk, Geist, Manrope ou Plus Jakarta à la place d'Inter, papier chaud plus serif plus terracotta. **Nos propres redesigns de test n'y échappent pas** : « fiche technique » (étiquettes en mono, accent orange sur fond clair), « épreuve d'imprimerie » (mono pour les métadonnées, rouge de correcteur), « registre comptable » (Plex Mono) et plusieurs fonds papier. Ils passent le détecteur d'impeccable, mais `hallmark` les classerait « mono comme déguisement » (porte 64) et `avoid-ai-design` demanderait si le choix est justifié par le sujet. À intégrer dans `rescue` comme étape de relecture.
4. **Mémoire anti-convergence.** `hallmark` (journal de builds, interdit la même forme que les trois derniers), `tastemaker` (journal structurel de projet), `interface-design` (`.interface-design/system.md` rechargé à chaque session). Nous avons seulement `.unslop/state.json`, sans historique de directions. Nos 8 tests ont choisi des mondes différents à la main ; rien ne le garantit en usage courant.
5. **Seuils mesurés dans le rendu.** `hallmark` (`sloplint --render`) et `unprompted` mesurent : accent au-delà de ≈ 5 % du viewport, ≈ 80 mots par fenêtre de 900 px, intervalle entre sections ≥ 120 px à 1440, titres de section ≥ 40 px, « bande morte » > 160 px sous le héros, bandeau de formulaire d'e-mail en clôture sans objet, blocs vides (> 5 emplacements d'image vides), même fait imprimé dans 4 sections. Nous n'avons que le détecteur d'impeccable.
6. **Inventaire de matière avant de concevoir.** `hallmark` pose une seule question (matière, public, usage, ton), jamais d'inférence de faits, et décrit « le travail du visiteur » (s'abonner, réserver…) avant la mise en page ; `tastemaker` ancre dans des images de référence. Nos modes `build` et `rescue` ne demandent pas la matière disponible.
7. **Interdits CSS précis** (plancher de `hallmark`) absents de notre grille : `transition: all` ; animer `width`/`height`/`top`/`left` ; `overflow-x: clip` sur `html` et `body` (jamais `hidden`, jamais `100vw`) ; pistes de grille avec `minmax(0, 1fr)` ; hauteurs en `dvh`/`svh`, pas `vh` ; noir ou blanc purs hors jetons ; neutres à chroma nulle sur une page à teinte d'ancrage ; un mot en italique dans un titre romain ; tête en capitales avec interligne < 1,0 ; deux éléments `sticky` au même `top` ; formulaire qui affiche « envoyé » sans requête ; fausse barre de navigateur dessinée ; toast de réussite inutile ; info-bulle dont le délai au focus égale celui du survol.
8. **Anatomie par genre et macro-structures.** 21 formes de page nommées, choisies selon le travail du visiteur ; le gabarit « héros, trois atouts, appel à l'action, pied de page » est un réflexe. Nous n'avons pas de catalogue de structures.
9. **Texte.** `blader/humanizer`, `humanizer-fr` et `desloppify` sont routés mais **non installés** (matrice : « absent »). Le corpus propose aussi des linters déterministes sans réseau (`sloptrim`, `Aboudjem/humanizer-skill` avec score et seuil CI, `stop-slop` avec grille /50). Rien de spécifique au français hors `humanizer-fr`.
10. **Code.** Les principes courts de `andrej-karpathy-skills` et la règle de « plus petite modification complète » de `ponytail` vont dans le sens de la mesure daily.dev (quelques lignes précises valent souvent mieux que beaucoup de consignes). Pour JS/TS : `dmmulroy/anti-slop` (18 règles Oxlint), `antfu/eslint-plugin-slop`.
11. **Outils d'ancrage.** `shadcn-ui-mcp-server` n'est pas dans notre matrice ; `awesome-design-md` donne 73 modèles de `DESIGN.md` en référence de format (à ne pas recopier).

## 5. Ce qu'il ne faut PAS faire

- **Ne pas installer 40 skills.** Le budget de contexte est notre règle fondatrice ; une étude publique rapporte que des skills coûteux ont fait moins bien que rien, et que beaucoup de consignes aggravent le résultat (source commerciale, à vérifier). Plusieurs dépôts chevauchent déjà ce que nous routons (`miqdadbadjuber/anti-slop`, `huashu-design`, `unprompted`).
- **Ne pas viser un score.** Tous les auteurs sérieux écrivent qu'un score est une empreinte, pas un verdict.
- **Ne pas copier un `DESIGN.md` d'une autre marque.**

## 6. Plan proposé

À faire en local, sans rien installer :
1. Étages **plancher / réflexe / finition** et statut **INCOMPLETE** dans `anti-slop-checklist.md` et `auto-policy.md`.
2. Section **second ordre** dans la grille et une étape dans `rescue` : le remplaçant choisi doit être justifié par le sujet (mono, capitales, crème, serif d'affichage).
3. **Seuils de rendu** (accent, mots, intervalles, bande morte) et **interdits CSS** chiffrés dans la grille.
4. **Historique de directions** : étendre `.unslop/state.json` d'un journal court (forme, monde, polices des derniers builds) et la règle « pas la même forme que les trois derniers ».
5. **Inventaire de matière** en tête de `build:landing` et de `rescue`.

À décider, car cela touche à des tiers :
6. Installer `humanizer`, `humanizer-fr`, `desloppify` (déjà routés, déjà décrits dans l'installateur).
7. Auditer `hallmark` et `kill-ai-slop` avant toute installation (hooks et scripts), pour en reprendre un détecteur zéro dépendance si l'audit est propre.
8. Ajouter `shadcn-ui-mcp-server` comme MCP optionnel.

## 7. Annexe : les 96 dépôts

Colonnes : dépôt, catégorie, étoiles réelles au 17/12/2026, dernier push, lecture (profonde ou indexée), statut chez nous, remarque.

| Dépôt | Catégorie | Étoiles | Dernier push | Lecture | Chez nous | Remarque |
|---|---|---|---|---|---|---|
| nextlevelbuilder/ui-ux-pro-max-skill | UI | 164 963 | 2026-12-17 | indexée | installé |  |
| Leonxlnx/taste-skill | UI | 130 346 | 2026-12-17 | profonde | installé |  |
| pbakaus/impeccable | UI | 127 743 | 2026-12-17 | indexée | installé |  |
| Nutlope/hallmark | UI | 71 086 | 2026-11-11 | profonde | — | Concurrent direct de la couche « direction » : plancher non négociable  portes waivables  lint de rendu  tirage de thème avec journal. Idées à reprendre ; installation à auditer (hooks). |
| emilkowalski/skills | UI | 66 357 | 2026-12-17 | indexée | installé |  |
| alchaincyf/huashu-design | UI | 32 460 | 2026-12-10 | indexée | — |  |
| heydamir/unslop | UI | 31 293 | 2026-12-11 | indexée | installé |  |
| miqdadbadjuber/anti-slop | UI | 11 582 | 2026-12-13 | indexée | — | Règles transversales UI  texte  code. Chevauche unslop et taste-skill. |
| MengTo/Skills | UI | 10 799 | 2026-12-17 | indexée | — |  |
| dickwu/apple-design-skill | UI | 8 680 | 2026-12-15 | indexée | — |  |
| nateherkai/scroll-craft | UI | 6 515 | 2026-09-30 | indexée | — |  |
| Appllama/appllama-skills | UI | 6 227 | 2026-11-21 | indexée | — |  |
| dammyjay93/interface-design | UI | 6 150 | 2026-06-20 | profonde | — | Mémoire des décisions design dans un fichier de système  rechargé à chaque session. |
| oil-oil/oil-ui | UI | 4 695 | 2026-12-16 | indexée | — |  |
| erkamyaman/unslop-anything | UI | 4 495 | 2026-12-17 | indexée | — |  |
| dominikmartn/nothing-design-skill | UI | 2 962 | 2026-11-10 | indexée | — |  |
| bergside/typeui | UI | 2 322 | 2026-10-22 | indexée | — |  |
| zanwei/design-dna | UI | 2 245 | 2026-08-28 | indexée | — |  |
| Trystan-SA/product-engineer-skills | UI | 2 085 | 2026-11-23 | indexée | — |  |
| yetone/kill-ai-slop | UI | 1 515 | 2026-09-15 | profonde | — | Taxonomie de 35+ signes dont « slop évolué » (seconde vague). Scanner sans dépendance. Idée à reprendre. |
| felipebasurto/unslop-ui | UI | 1 228 | 2026-12-16 | indexée | — |  |
| INSANE0777/Awwwards-mcp | UI | 1 245 | 2026-12-17 | indexée | — |  |
| superdesigndev/superdesign-skill | UI | 1 169 | 2026-08-21 | indexée | — |  |
| bitjaru/styleseed | UI | 1 109 | 2026-12-14 | profonde | — | Preuves de vérification et score ; apprentissage par contexte validé. |
| AThevon/genjutsu | UI | 1 013 | 2026-12-16 | indexée | — |  |
| Yu-369/VibeCurb | UI | 1 031 | 2026-08-05 | indexée | — |  |
| agiwhitelist/auteur | UI | 942 | 2026-08-06 | indexée | — |  |
| carmahhawwari/ui-design-brain | UI | 920 | 2026-02-28 | indexée | — |  |
| xiaopu-ai/web-design | UI | 846 | 2026-06-24 | indexée | — |  |
| ItsssssJack/power-design | UI | 844 | 2026-08-10 | indexée | — |  |
| mocasus/unprompted | UI | 735 | 2026-12-05 | profonde | — | 67 contrôles + rapport de direction + statut INCOMPLETE si une preuve manque. Idée à reprendre. |
| ceorkm/mobile-app-ui-design | UI | 734 | 2026-10-28 | indexée | — |  |
| joeseesun/qiaomu-design | UI | 705 | 2026-10-13 | indexée | — |  |
| pulkitxm/claude-directory | UI | 703 | 2026-12-17 | indexée | — |  |
| codeswithroh/tastemaker | UI | 665 | 2026-12-07 | profonde | — | Diversification structurelle avec mémoire de projet. Idée à reprendre. |
| educlopez/ui-craft | UI | 527 | 2026-12-13 | indexée | — |  |
| bencium/bencium-marketplace | UI | 514 | 2026-11-27 | indexée | installé |  |
| smokeeaasd/flawless-ui-ux | UI | 279 | 2026-11-27 | indexée | — |  |
| Wholiver/swiftui-design-skill | UI | 225 | 2026-05-01 | indexée | — |  |
| funboy322/avoid-ai-design | UI | 193 | 2026-12-07 | profonde | — | Contrôle de second ordre : le remplaçant du slop (papier chaud  vermillon) est lui-même du slop. |
| h3nryprod01/design-taste | UI | 120 | 2026-11-09 | indexée | — |  |
| superdesigndev/superdesign-prompts | UI | 108 | 2026-11-12 | indexée | — |  |
| blader/humanizer | Texte | 81 835 | 2026-12-13 | indexée | routé  non installé |  |
| op7418/Humanizer-zh | Texte | 25 138 | 2026-09-23 | indexée | — |  |
| hardikpandya/stop-slop | Texte | 19 686 | 2026-03-17 | indexée | — |  |
| AhmadHassan-BTed/Turnitout-Humanizer | Texte | 13 170 | 2026-12-17 | indexée | — |  |
| AIScientists-Dev/academic-humanizer | Texte | 7 722 | 2026-12-10 | indexée | — |  |
| larashero3-dotcom/lieflat-less-ai-tone | Texte | 10 946 | 2026-11-11 | indexée | — |  |
| petergyang/no-ai-slop | Texte | 14 292 | 2026-09-02 | indexée | — |  |
| conorbronsdon/avoid-ai-writing | Texte | 6 778 | 2026-12-17 | indexée | — |  |
| lynote-ai/humanize-text | Texte | 3 428 | 2026-11-30 | indexée | — |  |
| MrGeDiao/shuorenhua | Texte | 3 113 | 2026-12-17 | indexée | — |  |
| Nanako0129/sepia | Texte | 4 107 | 2026-12-07 | indexée | — |  |
| alexgreensh/attention-span | Texte | 1 659 | 2026-12-06 | indexée | — |  |
| realrossmanngroup/no_ai_slop_writing_rules | Texte | 722 | 2026-05-30 | indexée | — |  |
| ilyautov/humanizer-ru | Texte | 688 | 2026-12-12 | indexée | — |  |
| harshaneel/humanize | Texte | 677 | 2026-09-22 | indexée | — |  |
| jalaalrd/anti-ai-slop-writing | Texte | 671 | 2026-04-18 | indexée | — |  |
| mshumer/unslop | Texte | 577 | 2026-03-18 | indexée | — |  |
| seyedehsanhadi/sloptrim | Texte | 454 | 2026-12-02 | indexée | — |  |
| Dodaios/ste80-humanizer | Texte | 1 421 | 2026-11-24 | indexée | — |  |
| devswha/patina | Texte | 400 | 2026-09-29 | indexée | — |  |
| Aboudjem/humanizer-skill | Texte | 346 | 2026-12-16 | indexée | — |  |
| adhiprib/humanizer-indonesia | Texte | 476 | 2026-11-18 | indexée | — |  |
| rudra496/StealthHumanizer | Texte | 272 | 2026-12-17 | indexée | — |  |
| aashaexo/soundshuman | Texte | 315 | 2026-08-07 | indexée | — |  |
| pablocaeg/sloptotal | Texte | 257 | 2026-12-17 | indexée | — |  |
| MohamedAbdallah-14/unslop | Texte | 214 | 2026-12-14 | indexée | — |  |
| manavmishra/ZeroSlop | Texte | 197 | 2026-12-12 | indexée | — |  |
| ferr079/humanizer-fr | Texte | 40 | 2026-11-14 | indexée | routé  non installé |  |
| multica-ai/andrej-karpathy-skills | Code | 241 736 | 2026-04-20 | indexée | — | Quatre principes courts de CLAUDE.md : cohérent avec la mesure qu’une ligne précise suffit souvent. |
| DietrichGebert/ponytail | Code | 215 381 | 2026-12-14 | indexée | — | Plus petite modification complète possible (code). |
| garrytan/gstack | Code | 144 649 | 2026-12-17 | indexée | — | Suite généraliste ; catalogue de revue contre les raccourcis (code). |
| addyosmani/agent-skills | Code | 125 481 | 2026-12-03 | indexée | — |  |
| alibaba/open-code-review | Code | 59 583 | 2026-12-17 | indexée | — |  |
| anthropics/claude-plugins-official | Code | 50 108 | 2026-12-17 | indexée | — |  |
| dmmulroy/anti-slop | Code | 6 777 | 2026-11-20 | indexée | — | 18 règles Oxlint pour JS/TS ; utile pour le mode code. |
| peteromallet/desloppify | Code | 4 290 | 2026-10-27 | indexée | routé  non installé |  |
| lennney/stop-that-shit | Code | 4 263 | 2026-12-15 | indexée | — |  |
| deterministic-machines/deslop-please | Code | 1 933 | 2026-12-17 | indexée | — |  |
| NB-Corp/gpt-with-taste | Code | 1 183 | 2026-12-05 | indexée | — |  |
| peakoss/anti-slop | Code | 899 | 2026-12-01 | indexée | — | Action GitHub contre les PR générées à la chaîne ; hors périmètre UI. |
| scanaislop/aislop | Code | 827 | 2026-12-16 | indexée | — |  |
| antfu/eslint-plugin-slop | Code | 137 | 2026-09-03 | indexée | — | Plugin ESLint équivalent. |
| roedyrustam/vibes-plug | Code | 136 | 2026-12-16 | indexée | — |  |
| LeonardNJU/code-humanizer | Code | 119 | 2026-07-26 | indexée | — |  |
| anthropics/skills | Ancrage | 209 063 | 2026-12-17 | indexée | installé (frontend-design) |  |
| VoltAgent/awesome-design-md | Ancrage | 141 988 | 2026-12-11 | indexée | — | 73 DESIGN.md de vrais systèmes : référence de format ; ne pas les recopier (pages devenues identiques dans une étude). |
| nexu-io/open-design | Ancrage | 112 608 | 2026-12-17 | indexée | — |  |
| VoltAgent/awesome-agent-skills | Ancrage | 38 187 | 2026-12-15 | indexée | — |  |
| GLips/Figma-Context-MCP | Ancrage | 16 458 | 2026-12-17 | indexée | — | MCP Figma ; la matrice liste déjà Figma. |
| Jpisnice/shadcn-ui-mcp-server | Ancrage | 3 131 | 2026-10-03 | indexée | — | MCP du contexte réel de shadcn/ui : à ajouter comme optionnel à la matrice. |
| maxbogo/awesome-ai-tools-for-ui | Ancrage | 1 101 | 2026-11-03 | indexée | — |  |
| shannhk/avoid-slop | Ancrage | 207 | 2026-08-24 | indexée | — |  |
| zhuyansen/awesome-claude-design-skills | Ancrage | 41 | 2026-12-17 | indexée | — | Index noté en sécurité : utile pour auditer avant d’installer. |
| zhuyansen/awesome-humanizer-skills | Ancrage | 27 | 2026-12-17 | indexée | — | Index de humanizers avec comparatifs. |
