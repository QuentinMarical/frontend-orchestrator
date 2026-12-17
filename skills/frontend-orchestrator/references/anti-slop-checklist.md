# Grille de repli anti-slop

À utiliser **uniquement** si la skill dédiée est absente. Vérifier chaque point, corriger, signaler ce qui reste.

## UI
- [ ] Une direction explicite (palette de 4-6 valeurs nommées, 1-2 familles typo, un seul moment mémorable) choisie pour ce sujet, pas par défaut.
- [ ] Pas de kit générique : cartes identiques arrondies à la même valeur, même ombre partout, dégradés décoratifs, grille de 3 icônes + titre.
- [ ] Hiérarchie claire : une action principale par écran, espacements sur une échelle (4/8), texte secondaire distinct par la taille ou le contraste, pas seulement la couleur.
- [ ] Structure signifiante : numérotation seulement pour une vraie séquence ; pas d'étiquette en capitales au-dessus de chaque titre.
- [ ] Contrastes 4,5:1 (texte) et 3:1 (grands textes, contrôles) ; focus visible ; cibles ≥ 24 px (44 px au tactile) ; pas d'information par la couleur seule.
- [ ] Contrôle aux largeurs 1440, 768, 390 : pas de défilement horizontal.
- [ ] Texte blanc sur dégradé ou sur couleur de marque (boutons, bandeaux) : mesurer le contraste au point le plus clair du fond, pas à la teinte moyenne ; foncer le fond plutôt que changer de teinte. Un dégradé de marque repris tel quel est le défaut le plus fréquent d'une page générée par LLM par ailleurs bien briefée (cas observé : 2,5:1 sur un CTA principal).
- [ ] Avant de conclure « générique », distinguer le défaut mécanique (contraste, cible, ordre des étapes, typographie FR) de l'identité (palette, police, logo) : corriger le premier, ne remplacer la seconde que sur demande (*refine* avant *redesign*).
- [ ] État d'attente ou d'aperçu : teintes tirées de la palette (pas un voile d'opacité qui donne des pastels hors palette), et jamais l'air d'un contrôle désactivé ; l'état par défaut doit montrer l'idée de la page.
- [ ] `clip-path` sur un contrôle focusable : il rogne aussi son anneau de focus extérieur ; prévoir un anneau intérieur (`outline-offset` négatif) et le tester avec une vraie touche Tab, pas avec `focus()`.

## Défauts récents (veille 2026)
Le violet est devenu rare (≈ 3 % des pages générées dans une étude publique) : les modèles récents l'évitent. Chercher plutôt ces signes, dont l'**accumulation** trahit une page générée, pas un signe isolé.
- [ ] Rangée de grands chiffres-clés (≈ 30 % des pages) : seulement si les chiffres sont réels et fournis, sinon la retirer (rejoint la règle « aucun chiffre inventé »).
- [ ] Pastille ou étiquette au-dessus du titre (≈ 23 %), suivie d'un sous-titre : laisser la mise en page expliquer ; pas d'étiquette secondaire sans fonction.
- [ ] Deux familles typographiques mélangées dans **un même titre** (ex. mot en italique serif au milieu d'un titre sans serif) : signe le plus voyant ; une famille par titre.
- [ ] Thème sombre par défaut avec texte courant gris : le sombre exige une raison liée au sujet ; sinon thème clair.
- [ ] Liseré de couleur de 4 px en haut ou à gauche d'une carte sans sens ; lueur colorée (≈ 28 px), tache floue (aurora, mesh), verre dépoli sur plus d'un ou deux éléments ; texte en dégradé.
- [ ] Même `border-radius` et même grande ombre partout : rayon selon le rôle (contrôle, carte, bloc), rayon intérieur = rayon extérieur moins le remplissage ; ombre noire à moins de 0,25 d'opacité.
- [ ] Emoji ou icônes décoratives (étincelle, robot, orbe) en puces, titres ou boutons ; flèche sur chaque bouton ; pastille « AI Powered » ou « Beta ».
- [ ] Contre-tendance devenue gabarit : fond crème, papier millimétré, mot serif italique, polices à la mode (Space Grotesk, Instrument Serif) sont eux aussi des signes quand ils sont choisis par réflexe, pas par le sujet. Une technique est admise si l'on peut écrire en une ligne **pourquoi** ici.
- [ ] Mesures : interlettrage de titre plus serré que −0,04 em ou ≥ 0,05 em sur du texte courant ; petites capitales espacées partout ; longueur de ligne > 75 caractères (cible 60-70) ; titre d'accueil > 3 lignes à 1440 px ou > 5 à 390 px ; navigation > 7 entrées.
- [ ] Échelle typographique de 6 à 8 paliers, titre ≥ 2,5 × le texte ; transitions de 150 à 300 ms sur des propriétés nommées (jamais `all`) ; `text-wrap: balance` sur les titres, `pretty` sur le texte.
- [ ] États manquants : vide, chargement, erreur. C'est la première cause d'une interface qui « fait inachevé », avant les couleurs.
- [ ] Rien de mort : pas de lien `#`, de CTA sans action, de lorem, de titre de modèle, de crochets de gabarit, de reste de chatbot ou de Unicode caché ; chaque contrôle a un vrai comportement.
- [ ] Image de partage `og:image` 1200 × 630 dans la police du site, si la page est publique.

## Motion
- [ ] Une seule séquence orchestrée au chargement ; pas d'entrée fade-up sur chaque section.
- [ ] Mouvement réservé aux transitions d'état ou à une réponse à l'action ; transform/opacity uniquement.
- [ ] `prefers-reduced-motion` respecté ; animations interruptibles ; pas de décalage de layout.
- [ ] Un changement d'état (activer, changer d'exemple, rejouer) ne déplace pas l'action principale : mesurer la position du titre et du CTA avant et après.
- [ ] Mouvement qui démarre seul : borné à moins de 5 s au total (WCAG 2.2.2), retour au repos, supprimé en `reduce`.

## Copy (FR/EN)
- [ ] Phrases concrètes, verbes simples, voix active ; pas de formules creuses (« révolutionnaire », « plongez dans », « à l'ère du numérique »).
- [ ] CTA = ce qui se passe réellement ; même verbe tout au long du parcours.
- [ ] FR : guillemets « » avec espaces insécables, majuscule de phrase, espace insécable avant `: ; ! ?`.
- [ ] **Aucun fait, chiffre, témoignage, client ou fonctionnalité inventé** ; lister séparément les infos à confirmer.
- [ ] Test de portabilité : ce titre ou cette phrase pourrait-elle figurer sur le site d'une autre marque sans changer un mot ? Si oui, la réécrire avec un nom, un chiffre ou un détail propres à ce produit.
- [ ] Formes creuses à repérer : « ce n'est pas X, c'est Y », listes de trois systématiques, phrases toutes de même longueur, questions rhétoriques d'accroche, tirets cadratins en rafale dans l'interface (une règle stricte les bannit du texte d'UI) ; mot-clés de remplissage (« seamless », « robuste »).

## Code
- [ ] Pas de code mort, de commentaires qui répètent le code, d'abstractions à usage unique.
- [ ] Tokens (variables CSS) plutôt que valeurs brutes ; sélecteurs sans guerre de spécificité.
- [ ] Éléments sémantiques d'abord, ARIA seulement en complément ; `lang` défini.
- [ ] Build et lint passent avant de conclure.

## Revue indépendante et captures
- [ ] Le relecteur n'a pas de navigateur : lui fournir des captures valides (1440 et 390, plus pages entières), aux mêmes chemins, refaites après chaque lot de corrections.
- [ ] L'état final d'une interaction (hissé, ouvert, validé) a sa propre capture : copie de test avec animations coupées, jamais prise pendant l'animation.
- [ ] La capture sans tête échoue depuis un shell administrateur : la lancer par une tâche planifiée non élevée, puis la supprimer.
- [ ] Une alerte statique sur `clamp()` (ex. `cramped-padding`) est à comparer au rendu réel : si la page rendue est à 0 alerte, ignorer avec raison écrite, jamais en bloc.
- [ ] Le détecteur ne voit pas un débordement horizontal mobile : comparer la largeur d'une capture pleine page à celle de l'écran, et mesurer `scrollWidth - innerWidth` en navigateur.
- [ ] Une étiquette ou une note qui peut devenir longue ne porte jamais `white-space:nowrap` : elle déborde à 390 px. Une note enveloppée dans une boîte a besoin de son propre remplissage vertical (sinon `cramped-padding`).
- [ ] Un message d'état (« ajouté », erreur, résultat) réserve sa place ou se superpose : inséré dans une ligne, il change sa hauteur ; placé entre deux groupes, il crée un vide visible.
- [ ] Un `aria-label` sur un lien remplace son contenu : il masque un compteur (panier). Garder le texte visible et ajouter un texte pour lecteurs d'écran.

## Méthode de contrôle (veille 2026)
- [ ] Juger la **combinaison** des signes, pas chacun isolé : une police par défaut ou un seul dégradé ne condamne pas une page ; trois ou quatre ensemble, si.
- [ ] Un score ou une liste d'alertes est une empreinte, pas un verdict : ne pas viser le chiffre (il se détourne), et noter les alertes acceptées avec une raison (identité de marque, par exemple).
- [ ] Rapport en deux listes, la seconde d'abord : « ressemble à tout le reste » (habitudes de gabarit) et « paraît inachevé ou inventé » (liens morts, témoignages anonymes, chiffres sans source).
- [ ] Un modèle qui relit sa propre production la valide : confier la revue à un relecteur frais, avec des captures.
- [ ] Ne pas empiler de consignes de style lourdes ni reprendre le `DESIGN.md` d'une autre marque : une étude publique rapporte que quelques lignes de contraintes précises ont fait aussi bien ou mieux que la plupart des skills, et qu'un `DESIGN.md` emprunté a donné des pages toutes semblables (source commerciale : à vérifier sur les données brutes avant d'en faire un dogme).
- Ligne minimale utile dans le fichier d'instructions du projet : « pas d'étiquette ni de description secondaire inutile, la mise en page s'explique d'elle-même ; ne jamais inventer témoignages, logos, nombres d'utilisateurs ni chiffres ».
- Sources lues : étude daily.dev (1 100 pages), slop-detect, Sitepeel, Koso, antiwebslop, anti-ai-slop (muris11), Kingdom Builder, skills-hub. Les détecteurs de texte (Ryan Doser, slopdetector, TrueStandard, misbahsy, no-ai-slop) ne couvrent que la rédaction.
