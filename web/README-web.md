# SPAx Studio — Générateur de prompts Suno v6

Application HTML **autonome et hors-ligne** (un seul fichier : `spax-studio.html`) reproduisant
les fonctionnalités du Fichier Maître SPAx+ / SPAx Studio (Suno v6, Custom Mode).

## Lancement
Ouvrir `spax-studio.html` dans n'importe quel navigateur. Aucun serveur, aucune dépendance.

## Fonctionnalités
- **Bannière nocturne Studio** avec préréglages rapides : ⚡ Funk-Jazz (Mode B), 🎬 Cinématique (Mode C),
  🎧 Mode D Boucle Ableton, ♻ Réinitialisation.
- **4 modes de création** respectant les calibrages du fichier maître :
  - A · Flash / Rapide (6 questions)
  - B · Intermédiaire (11 questions + 1 par instrument sélectionné, 12–19 au total)
  - C · Avancé / Sur-mesure (16 questions + timbres par instrument, max 25)
  - D · Audio / Source externe (axe Mélodie ou Timbre/Texture en première question, puis série type B)
- **Série progressive** : questions verrouillées jusqu'à la réponse précédente, nombre de questions
  toujours respecté, questions dynamiques « Timbre & influence » générées par instrument sélectionné.
- **Navigation par onglets** : Création, Instruments, Structure & Solos, Production, Voix & Lyrics, Export Suno.
- **Colonne gauche** : jauge circulaire de progression, compteur de questions restantes, sélecteur de mode, synthèse rapide.
- **Colonne droite** : récapitulatif « Vos choix (en cours) » en temps réel + curseurs Weirdness / Style Influence.
- **Onglet Production** : les 5 règles acoustiques invariables « Anti-Suno » (dynamique, niveaux, réverbération
  constante, panoramique stéréo, grain organique) avec leurs tags anglais.
- **Export en 5 blocs** avec bouton 📋 Copier individuel :
  1. Titre du morceau (3 propositions)
  2. Style of Music (≤ 1 000 caractères, compteur affiché, 5 règles organique intégrées)
  3. Exclude Styles (retire automatiquement `vocals, singing, voice` si le morceau comporte du chant)
  4. Lyrics / Instructions d'arrangement (feuille de route chronologique en balises `[...]`)
  5. Réglages Suno (Custom Mode, Personalize désactivé, Instrumental, Weirdness, Style Influence)
- **💾 Sauvegarder** : persistance `localStorage` (sauvegarde automatique à chaque réponse également).

## Vérifications
- Syntaxe JavaScript validée (`node --check`).
- Comptage de questions par mode conforme au fichier maître (A:6, B:15 avec 4 instruments, C:16+timbres, D:12+timbres).
- Limite de 1 000 caractères du bloc Style of Music testée et respectée.
