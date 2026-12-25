# Technische Architektur

Stand: 24.12.2026, Godot 4.7.2, Windows 11, i7-8700K, RTX 2080, 16 GB RAM

## Technologie-Entscheidungen

| Technologie | Entscheidung | Begründung |
|---|---|---|
| **Godot 4.7.2** | Hauptengine, Forward+, statisch typisiertes GDScript | War schon installiert. GDScript braucht keinen Kompilierschritt. Der Mono-Build ließe C# später zu. |
| **Jolt Physics** | Aktiv, eingebautes Godot-Modul | Seit Godot 4.6 Standard für neue 3D-Projekte. Keine eigene GDExtension nötig ([Doku](https://docs.godotengine.org/en/4.7/tutorials/physics/using_jolt_physics.html)). |
| **meshoptimizer** | Aktiv, über Godot | Godot erzeugt damit LOD-Stufen beim Import ([Doku](https://docs.godotengine.org/en/4.7/tutorials/3d/mesh_lod.html)). Eigene Meshes nutzen es über `SurfaceTool.optimize_indices_for_cache()` und `ImporterMesh.generate_lods()`. |
| **Wicked Engine** | Nicht integrieren | Eigenständige Engine mit eigenem Renderer (DX12/Vulkan), eigener Szene und eigenem Materialsystem. Siehe unten. |
| **ozz-animation** | Vorerst nicht integrieren | Keine fertige Godot-Anbindung gefunden. Siehe unten. |
| **FMOD** | Zurückgestellt | Godots Busse, 3D-Audio und Hallzonen reichen bis Meilenstein 4. Es gibt eine [GDExtension](https://github.com/utopia-rise/fmod-gdextension). Kompatibilität mit 4.7 und die FMOD-Lizenz sind vorher zu prüfen. |
| **Blender** | Aktiv, Version 5.3.1 | Figuren, Waffen und Animationen entstehen aus Python-Skripten in `tools/blender` und werden als GLB exportiert. Zum Spielen nicht nötig. |
| **Substance 3D Painter** | Optional | Kostenpflichtig. Eigene Texturen und CC0-Material decken den Bedarf vorerst. |

### Warum keine Wicked Engine?

Die Recherche fand keine bestehende Godot-Anbindung. GDExtension bietet nach unserer Einschätzung keine
Schnittstelle, um den 3D-Renderer auszutauschen. Übrig blieben:

1. **Godot-Fork mit neuem Rendering-Backend.** Der gesamte RenderingServer müsste nachgebaut werden.
2. **Zwei Renderer mit geteilten GPU-Texturen.** Szene, Licht, Schatten, Tiefe und Partikel müssten doppelt
   gepflegt und synchronisiert werden. Der Editor zeigt dann nicht mehr, was das Spiel zeigt.

Beides kostet mehr als der Rest des Spiels. Was wir optisch brauchen, liefert Forward+: volumetrischer Nebel,
SSAO, SSIL, SSR, Reflection Probes, Decals, TAA und bei Bedarf SDFGI. Neue Effekte lassen sich über
`CompositorEffect` und Compute-Shader ergänzen.

### Warum noch kein ozz-animation?

Godot hat AnimationTree (State Machines, Blend Spaces), Retargeting und Skeleton-Modifier samt IK. ozz lohnt sich erst, wenn
der Profiler bei großen Menschenmengen Animation als Engpass zeigt. Einstieg wäre dann eine GDExtension, die Posen
berechnet und in `Skeleton3D` schreibt. Prüfpunkt: Meilenstein 5.

## Aufbau

```
core/         Autoloads: Events, Settings, Sfx, Fx (Effekte), SaveGame. Dazu Stairs, MaterialLibrary, LightningArc
combat/       Damage, Health, Hitbox, Reactive, ConductiveWater, Projectile, Explosion, Burning, Volatile
weapons/      WeaponData (Werte) und WeaponRig (Schuss, Nachladen, Bewegung in der Hand)
abilities/    Ability (Basis), ShockAbility, FireAbility, TelekinesisAbility, WillAbility, WardAbility, FeatherAbility, AnchorAbility, WeightAbility, AbilityUser (linke Hand, Residuum)
ai/           Enemy, Senses, EnemyData, CoverFinder, states/
player/       Player (Körper), PlayerView (Kamera), Interactor (Benutzen/Tragen), Footsteps, Progress (Splitter, Aufrüstungen, Entscheidungen)
interaction/  Interactable-Komponente und konkrete Objekte (Tür, Hebel, Schleuse, Dokument, Aufnahme ...)
world/        PowerCircuit und Verbraucher, RoomZone, Levelskript, Einstiegsszene
boss/         Die Kämpfe der Familie: Corvin, Twins, Ysolde, dazu Vaelmont (Basis), Tearable (abreißbare Teile), VoiceWave, Scrap
npc/          Bewohner der Stadt (Gehen, Zuwenden, Sprechen)
ui/           HUD, Dokumentenleser, Pausenmenü
data/         Inhalte und Balancing als .tres (Spielerwerte, Dokumente, Aufnahmen)
assets/       Texturen, Materialien, Sounds, Shader
tools/        Generatoren und Entwicklerbefehle (nicht im Spiel enthalten)
tests/        Prüfungen mit echten Tasten- und Mausereignissen (virtual_player.gd), Spieldurchlauf, Bildaufnahmen
```

### Regeln

- **Gameplay sendet, UI hört zu.** Verbindung nur über `Events`.
- **Komponenten statt Vererbung.** Jeder Körper wird benutzbar, sobald er ein `Interactable` als Kind hat. Der
  Spieler kennt keine Türen oder Hebel.
- **Zustand gehört einer Quelle.** Alles Elektrische hört auf einen `PowerCircuit`.
- **Zahlen in Ressourcen.** Werte in `data/`, nicht im Code. Waffen, Gegner und Fähigkeiten folgen demselben Muster.

### Spieler

- Zylinder statt Kapsel, damit Stufenkanten saubere Normalen liefern. Stufen bis 0,38 m werden per Test nach oben,
  vorn und unten erklommen. `_snap_down()` verhindert Hüpfen treppab.
- `Player.grounded` benutzen, nicht `is_on_floor()`.
- Die Kamera läuft pro Bild und folgt dem interpolierten Körper. Mausbewegung wartet also nie auf einen Physik-Tick.

### Level

`LevelBuilder` enthält gemeinsame Helfer. `build_station.gd` baut `world/weather_station.scn`, `build_ascent.gd` (mit `CityKit`) baut
`world/ascent.scn`. Beide Szenen lassen sich normal im Editor öffnen. **Achtung:** Ein erneuter Lauf überschreibt Handarbeit darin. Pro Raum und Material entsteht ein Mesh.

Die Stadt entsteht aus einer Kette: `SkylineBuilder` (Himmel, Wolken, Fernsicht), `CityShops` (Läden und Waren), `CityDressing` (Straßenmöbel, Brunnen), `CityHeights`
(Schwebebahn, Fahnen, nahe Inseln), `CityParlours` (Innenausbau), `CityAvenue`, `CityGardens`, `CityArchive`, zuletzt
`build_city.gd`, das `world/city.scn` speichert. `build_skyline.gd` backt die Fernsicht einmal nach `world/skyline.scn`, die Flug und Stadt
gemeinsam nutzen. Beide Level haben dieselben Koordinaten, deshalb passt der Blick vor und hinter dem Tor zusammen.

`world/city.gd` führt durch die Stufen (`Stage`), läutet die Glocke und mischt Licht, Nebel und Klang je Bezirk. Viele gleiche Kleinteile
(Gefäße, Wolken) liegen in `Scatter`. Ein einfaches MultiMesh verliert beim Backen ohne Fenster seine Positionen.

Nach der Wendung übernimmt `world/city_night.gd`: Es weckt je Bezirk einen `PowerCircuit`, an dem Gegner hängen, und zeigt nur nachts
vorhandene Dinge. Gebaut wird das in `CityNightBuilder`, von dem über `CrownDressing` auch `build_crown.gd` erbt. Die Wetterstation bekommt ihre Einrichtung aus `StationDressing`. `world/crown.gd` führt durch die Krone.
`CircuitGate` öffnet, sobald alle eingetragenen Stromkreise an sind, `CombatMusic` lässt sich in jedes Level setzen.

`world/main.gd` hält Spieler und HUD am Leben und tauscht nur das Level. `Events.travel_requested(pfad)` blendet ab, lädt im
Hintergrund und blendet wieder auf. Ein Level braucht `spawn` und kann `adopt(player)` anbieten.

In `ascent.scn` steht die Kabine immer im Ursprung. Schacht, Berge und Stadt bewegen sich an ihr vorbei. Dadurch bleibt die Physik
in der Kabine ruhig. Bewegte Teile brauchen Materialien mit der Endung `_obj` (Textur klebt am Objekt statt an der Welt).

### Bewohner und Gesichter

- `tools/blender/citizen.py` baut Kleidung und Animationen (`idle`, `walk`, `bow`, `cower`, `sit`). Jede Datei hat drei Meshes: `Citizen` (Kleidung), `Mask`
  (alles, was ein echtes Gesicht ersetzt) und `Hat`.
- `tools/blender/face.py` baut die Köpfe aus den Rezepten in `face_recipes.py`: Mesh `Face` mit Blendshapes, `Hair`, `Glasses`, zwei drehbare Augen. Bilder landen einmal in
  `assets/textures/faces`, Materialangaben in `faces.json`. `tools/build_faces.gd` macht daraus Materialien in `assets/materials/model`.
- `npc/face.gd` setzt den Kopf zur Laufzeit auf das Skelett des Kleidermodells und nimmt Maske und wahlweise Hut ab. Ab 16 m steht die Mimik still.
- Wer welches Gesicht trägt, steht in `SkylineBuilder.FACES` (Sprecher) und `CROWD` (alle anderen reihum). Nach Änderungen die Level neu bauen.
- Gegner bekommen ihren Kopf über `EnemyData.faces`. Das Porzellan auf dem Gesicht (`Porcelain`) entsteht in `face.py` aus der Gesichtsform selbst, die Bruchlinien stehen in `BREAKS`.
- Neue Köpfe: MPFB und MakeHuman System Assets in Blender installieren, Rezept ergänzen, dann `dev.ps1 faces`.
- Bilder zur Kontrolle: `tests/portraits.tscn` (alle Köpfe, mit `-- enemies` die Gegner) und `tests/capture_people.tscn -- ascent|city|crown` (jeder Bewohner an seinem Platz).

### Physik-Ebenen

1 Welt, 2 Spieler, 3 bewegliche Objekte, 4 nur Interaktion, 5 Zonen, 6 Trefferzonen und Wasser, 7 Gegner, 8 Geländer (hält Körper auf, aber keine Geschosse und
keine geworfenen Gegenstände)

## Kampf

- **Ein Weg für allen Schaden:** `Damage.apply_to(ziel)` erreicht Trefferzonen, `Health`, `Reactive` und Physikobjekte.
- **`Reactive`** macht Weltobjekte empfindlich für Schadensarten. Relais und Wasser kennen die Fähigkeit nicht.
- **Neue Waffe:** `WeaponData` in `data/weapons` anlegen und Modell zuweisen. Ist `projectile` gesetzt, fliegt ein Geschoss, sonst zählt der Strahl.
- **Neue Fähigkeit:** von `Ability` ableiten, `execute()` schreiben, `.tres` anlegen. `AbilityUser` und HUD bleiben unverändert.
- **Gegner:** `Enemy` ist Körper und Zustandsautomat. Jeder Zustand ist eine Klasse in `ai/states`, `tick()` liefert den nächsten
  Zustand. `Senses` ist getrennt: Sicht baut Aufmerksamkeit auf (Ducken bremst, Lampe beschleunigt), Geräusche kommen
  über `Events.noise_made` mit Radius, Wände dämpfen.
- **Navigation:** Das Netz wird beim Levelbau aus den festen Kollisionskörpern gebacken. Türen fehlen darin absichtlich, Gegner
  öffnen sie. Ohne Neubau des Levels kennt die KI neue Wände nicht.
- **Waffen in der Hand** nutzen ein eigenes Sichtfeld und eine gestauchte Tiefe, damit sie nicht in Wände ragen.
- **Modelle:** Blender-Materialien sind nur Namen. `MaterialLibrary` ersetzt sie durch `assets/materials/model/<name>.tres`.

- **Fernkampf:** Hat `EnemyData` ein `projectile`, ersetzen `SkirmishState` und `ShootState` das Verfolgen und Schlagen.
  `CoverFinder` prüft Punkte auf dem Navigationsnetz darauf, ob der Spieler sie sieht.
- **Explosionen** fragen lebende Ziele und Welt getrennt ab, weil die vielen Wandformen sonst das Trefferlimit füllen.

### Die Kämpfe der Familie

- `Corvin` ist ein `Enemy` mit eigenem Zustand (`SwarmState`). `Twins` und `Ysolde` sind keine Gegner im Sinn der KI, sondern eigene Abläufe mit `Vaelmont`, einem Bewohner mit `Health`.
- **`Tearable`** ist alles, was Stoß und Zug abreißen kann. `loose` entscheidet, ob es gerade geht. `come_off()` liefert ein tragbares Stück.
- Der Balken oben am Bild hört auf `Events.boss_appeared(titel, health)` und braucht nur eine `Health`.
- Solange ein Knoten in der Gruppe `duel` ist, wird nicht gespeichert und die Kampfmusik läuft.
- `Enemy.lift()`, `hold_at()`, `let_go()` und `pin()` sind die gemeinsame Schnittstelle für Anheben und Festnageln.
- **Steigende Stadt:** `AbilityUser` meldet Kraftaufwand an `Progress.strain()`. Je 100 im Kampf steigt die Stadt eine Handbreit (`Events.city_rose`), `RisingCity` zeigt es.

## Darstellung

- **Dichte ohne Kosten:** Kleinteile gehören in Chunks mit "fine" im Namen. `MeshKit` blendet sie ab 75 m aus und lässt sie keinen Schatten werfen. Lange Reihen
  mit `_cell()` in Stücke teilen. `CityFacades` baut Häuser aus vier Stilen, `build_ascent.gd` nutzt dieselben Bausteine.
- **Effekte:** `Fx` hält je Partikelart ein gemeinsames Mesh und behält die Materialien aus `prewarm()`. Neue Effektarten dort ergänzen, sonst ruckelt ihr
  erster Einsatz. Prüfen mit `dev.ps1 profile`.
- **Grafikstufen:** `Quality` ändert Auflösung (FSR 2), Schatten, Nebel und Umgebungseffekte. Was ein Level selbst abschaltet, bleibt aus.
- **`BodyLanguage`** ist ein `SkeletonModifier3D` über den Clips: Blick, Treffer, Neigung. `get_bone_global_pose()` meldet nur den Clip, die fertige Haltung
  steht in den `BoneAttachment3D`.
- **Oberflächen:** `LevelBuilder._surface()` legt Materialien mit `surface.gdshader` an, `LOOK` regelt Abnutzung je Familie. UV und UV2 tragen den Abstand
  zur Mitte und die halbe Größe jeder Fläche in Metern, daraus entstehen Fasen und Kanten ohne zusätzliche Geometrie. Zusammengesetzte Flächen setzen `kit.seamless`.
- **Fotos statt Rechenbild:** Liegt `assets/textures/photo/<name>_albedo.jpg` vor, nimmt `_surface()` dieses. Import mit `tools/import_photos.gd`.
- **Fenster:** `glazing.gdshader` zeichnet Zimmer und Vorhänge aus einer Nummer je Fenster, `City.light_windows()` schaltet das Licht. `shop_back.gdshader` zeichnet Regale.
- **Waren:** `tools/build_wares.gd` modelliert mit `WareKit` je Ware ein Mesh nach `assets/models/wares`. Alle teilen `ware.gdshader`: UV2.x wählt die Textur, Vertexfarbe Alpha den Anteil der Stückfarbe,
  `INSTANCE_CUSTOM` (in `Scatter.customs`) Farbe und Etikett. `CityShops.STOCK` legt fest, was ein Geschäft führt. Reihenfolge: Texturen, `--import`, Waren, dann Level backen.
- **Wasser:** `Fountain` schaltet Tropfen und Schritte der Spiegelung nach Entfernung und Grafikstufe und nimmt die Reflexionssonde einmal auf, nachts neu.
- **Fernsicht:** `facade.gdshader` malt ganze Hausfronten auf glatte Wände. `MeshKit.distant` spart Kanten an dünnen Teilen.
- **Bilder an den Wänden:** `tools/paint_pictures.tscn -- <Ordner mit Ansichten>` rendert Figuren und filtert sie mit `tools/art.gdshader` zu Ölbild oder Foto nach `assets/textures/art`. Danach `--import`, dann die Level backen. `_picture()` und `_frame()` hängen sie per Namen auf.
- **Glasgefäße:** `_glass_glow()` legt Materialien mit `vessel.gdshader` an.
- **Unfertige Stellen suchen:** `tests/capture_tour.tscn -- level=city count=36 seed=1 [close] [night]` besucht zufällige begehbare Punkte, `at=x,y,z,tx,ty,tz;…` feste Ansichten.
- **Pflanzen:** `kit.card()`, `frond()` und `bough()` setzen Bilder aus `tools/generate_foliage.gd` als Karten mit `foliage.gdshader`.
- **Zufall:** Schmuck würfelt mit `c._own(ort)`. Der gemeinsame Zufallsgenerator bestimmt Orte mit Kollision und darf nicht öfter oder seltener gezogen werden.
  Nach jedem Backen `tests/layout_check.tscn` laufen lassen.

## Fortschritt und Einstellung

- **Neue Aufrüstung:** `UpgradeData` in `data/upgrades` anlegen. Ziel ist der Pfad einer Waffe oder Fähigkeit samt Eigenschaft, oder leer für den Körper.
- **Neuer Gegner:** `EnemyData` anlegen, `style` wählen (BRAWLER, GUNNER, LEAPER, BRUTE) und ein Modell mit denselben Knochen zuweisen.
- **Schwierigkeit:** `Settings.rules()` liefert die Werte aus `data/difficulty`. Schaden, Munition, Heilung, Residuum, Pausen und Splitter hängen daran.
- **Klang:** Fünf Busse mit Reglern. `data/sound_mix.tres` verschiebt ganze Klanggruppen nach Namensanfang.
- **Entscheidungen:** `Events.choice_requested(titel, text, antworten, rückruf)` öffnet das Auswahlfenster. `Progress.returned` und `kept` merken sich die Personen.

## Speichern


- `SaveGame` sichert jeden Levelknoten mit `save_state()` unter seinem Pfad, dazu den Spieler. Neue Objekte brauchen nur
  `save_state()` und `load_state()`.
- Fehlt ein Knoten im Speicherstand, wurde er genommen, zerstört oder besiegt und wird beim Laden entfernt.
- Geladen wird, bevor das Level in den Baum kommt. `load_state()` setzt nur Variablen, das Aussehen entsteht in `_ready()`.
- Der Speicherstand merkt sich das Level. Beim Fortsetzen wird genau dieses geladen.
- Der Spieler wird vor `adopt(player)` geladen, damit das Level seine Ausrüstung und Entscheidungen kennt.
- Gespeichert wird nur, wenn niemand jagt. Nach Schlüsselszenen also erst speichern, dann Gegner wecken.
- Neue Knoten bekommen `set_meta("since", 4)`. Dann bleiben sie beim Laden älterer Spielstände stehen, statt als "besiegt" zu gelten. `SaveGame.OLDEST` ist die älteste lesbare Version.
- `CityNight.meet()` und `Crown.adopt()` holen für alte Spielstände nach, was dort noch nicht gelernt werden konnte. Prüfung: `tests/old_saves_check.tscn`.

## Risiken

| Risiko | Umgang |
|---|---|
| Figuren, Waffen und Animationen sind reine Handarbeit in Blender | Skripte tragen für maskierte Figuren und Waffen. Bewohner tragen Porzellangesichter, offene Gesichter brauchen CC0-Basismodelle oder Handarbeit |
| Skyline der Himmelsstadt | Entfernte Bezirke als wenige große Meshes mit LOD, begehbare Bezirke gezielt nachladen, falls die Bildzeit steigt (derzeit nicht nötig) |
| Viele Lichter mit Schatten | Reichweiten-Ausblendung ist aktiv, Budget 8 Schattenlichter pro Bild |
| Sprachaufnahmen fehlen | Untertitel tragen die Geschichte, `AudioLogData.voice` ist vorbereitet |
