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
