# Rafale — Simulateur de vol 3D

Petit simulateur de vol de Dassault Rafale dans le navigateur, en WebGL avec
[Three.js](https://threejs.org/) — sans build, sans dépendance à installer.

## Lancer

Les modules ES nécessitent un petit serveur local (ouvrir `index.html` directement
ne fonctionne pas) :

```bash
cd rafale-sim
python3 -m http.server 8000
# puis ouvrir http://localhost:8000
```

ou, avec Node :

```bash
npx serve .
```

Three.js est chargé depuis un CDN (connexion Internet requise au premier chargement).

## Commandes

| Touche | Action |
| --- | --- |
| `↑` / `↓` (ou `Z` / `S`) | Tangage — piquer / cabrer |
| `←` / `→` (ou `Q` / `D`) | Roulis |
| `A` / `E` | Lacet (palonnier) |
| `Maj` / `Ctrl` | Gaz + / − (post-combustion au-delà de 92 %) |
| `C` | Caméra poursuite / cockpit |
| `M` | Son moteur on / off |
| `R` | Réinitialiser |

Le départ se fait en vol à 350 m, face à la piste. Voler sous ~235 km/h fait
décrocher l'avion ; toucher le sol ou l'eau provoque un crash (`R` pour recommencer).
Les virages se prennent en inclinant l'avion puis en tirant légèrement sur le manche.

## Fonctionnalités

- Modèle 3D du Rafale construit en primitives : ailes delta, plans canard,
  dérives jumelles inclinées, post-combustible animé, feuux de navigation,
  cocarde tricolore.
- Physique de vol arcade : poussée / traînée / gravité, autorité des gouvernes
  dépendant de la vitesse, décrochage, virage coordonné en inclinaison.
- Terrain procédural infini côté collisions (collines, vallées en eau), piste
  2 800 m avec tour de contrôle et hangars, ciel dégradé, nuages, brouillard.
- HUD type Head-Up Display : horizont artificiel avec échelle de tangage,
  échelle d'inclinaison, bandeau de cap, vitesse, altitude, vario, Mach, facteur
  de charge, jauge de gaz + indicateur PC.
- Son moteur synthétisé en Web Audio (souffle lié à la vitesse).

## Structure

```
rafale-sim/
├── index.html        # page, overlay de démarrage, import map Three.js
├── css/style.css     # mise en page HUD + overlays
└── js/
    ├── main.js       # boucle de jeu, physique de vol, caméras
    ├── aircraft.js   # modèle 3D du Rafale
    ├── world.js      # terrain, piste, ciel, nuages, lumières
    ├── controls.js   # clavier (compatible AZERTY / QWERTY)
    ├── hud.js        # rendu 2D du HUD sur canvas
    └── sound.js      # moteur audio synthétisé
```
