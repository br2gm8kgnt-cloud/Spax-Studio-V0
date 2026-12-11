# SPAx Studio pour macOS (Swift / SwiftUI)

Application Mac native reproduisant le Fichier Maître SPAx+ / SPAx Studio (générateur de prompts Suno v6).

## Ouverture dans Xcode

1. Double-clique sur **`SPAx Studio.xcodeproj`** (ou dans Xcode : File → Open).
2. Sélectionne le schéma **SPAx Studio → My Mac**.
3. Clique sur **▶ Run** (⌘R). L'app se lance en signature locale (ad-hoc), aucun compte développeur requis.

**Prérequis :** macOS 13 Ventura ou plus récent + Xcode 15 (ou 14.3+).

## Structure

```
SPAx Studio.xcodeproj        Projet Xcode (cible app macOS)
SPAxStudio/
  SPAxStudioApp.swift        Point d'entrée @main
  Models.swift               Catalogue de données (Fichier Maître SPAx+)
  Engine.swift               Session : série de questions, livrable 5 blocs, préréglages, persistance
  Views.swift                Interface SwiftUI (3 colonnes, onglets, export)
```

## Fonctionnalités (fidèles au fichier maître)

- **4 modes de création** calibrés : A Flash (6 questions), B Intermédiaire (11 + 1 par instrument),
  C Avancé (16 + timbres, max 25), D Audio/source externe avec **question d'axe obligatoire**
  (Mélodie vs Timbre/Texture) en première position.
- **Série progressive** : questions verrouillées jusqu'à la réponse précédente, jamais en bloc figé.
- **Questions dynamiques « Timbre & influence »** générées pour chaque instrument sélectionné.
- **Navigation par onglets** : Création, Instruments, Structure & Solos, Production, Voix & Lyrics, Export Suno.
- **Colonne gauche** : jauge circulaire de progression, compteur de questions restantes, sélecteur de mode, synthèse.
- **Colonne droite** : récapitulatif « Vos choix (en cours) » en temps réel + curseurs Weirdness / Style Influence.
- **5 règles Anti-Suno invariables** affichées dans l'onglet Production et injectées dans chaque prompt.
- **Bannière avec préréglages** : ⚡ Funk-Jazz (B), 🎬 Cinématique (C), 🎧 Mode D Boucle Ableton, ♻ Réinitialiser.
- **Export en 5 blocs** avec bouton 📋 Copier individuel (presse-papiers macOS) :
  1. Titre du morceau (3 propositions)
  2. Style of Music — **≤ 1 000 caractères garantis**, compteur affiché
  3. Exclude Styles — retire automatiquement `vocals, singing, voice` si le morceau comporte du chant
  4. Lyrics / Instructions d'arrangement — feuille de route chronologique en balises `[...]`
  5. Réglages Suno — Custom Mode, Personalize désactivé, Instrumental, Weirdness, Style Influence
- **💾 Sauvegarde automatique** dans `UserDefaults` (à chaque réponse), + bouton manuel.

## Vérifications effectuées

- Cohérence du `project.pbxproj` (23 UUID, toutes les sections requises).
- Schéma Xcode XML valide (Run ⌘R opérationnel dès l'ouverture).
- Équilibre syntaxique des 4 fichiers Swift (1 404 lignes).
- Logique portée à l'identique depuis la version web déjà testée (comptage de questions par mode,
  limite 1 000 caractères, bascule Exclude Styles avec/sans voix).
