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

## Motion
- [ ] Une seule séquence orchestrée au chargement ; pas d'entrée fade-up sur chaque section.
- [ ] Mouvement réservé aux transitions d'état ou à une réponse à l'action ; transform/opacity uniquement.
- [ ] `prefers-reduced-motion` respecté ; animations interruptibles ; pas de décalage de layout.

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
