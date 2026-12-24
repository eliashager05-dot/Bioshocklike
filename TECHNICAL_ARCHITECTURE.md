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
core/         Autoloads: Events, Settings, Sfx, Fx (Effekte). Dazu Stairs, MaterialLibrary, LightningArc
combat/       Damage, Health, Hitbox, Reactive, ConductiveWater
weapons/      WeaponData (Werte) und WeaponRig (Schuss, Nachladen, Bewegung in der Hand)
abilities/    Ability (Basis), ShockAbility, AbilityUser (linke Hand, Residuum)
ai/           Enemy, Senses, EnemyData, states/
player/       Player (Körper), PlayerView (Kamera), Interactor (Benutzen/Tragen), Footsteps
interaction/  Interactable-Komponente und konkrete Objekte (Tür, Hebel, Schleuse, Dokument, Aufnahme ...)
world/        PowerCircuit und Verbraucher, RoomZone, Levelskript, Einstiegsszene
ui/           HUD, Dokumentenleser, Pausenmenü
data/         Inhalte und Balancing als .tres (Spielerwerte, Dokumente, Aufnahmen)
assets/       Texturen, Materialien, Sounds, Shader
tools/        Generatoren und Entwicklerbefehle (nicht im Spiel enthalten)
tests/        Automatischer Spieldurchlauf und Bildaufnahmen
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

`tools/build_station.gd` baut mit `MeshKit` die Szene `world/weather_station.scn`. Sie lässt sich normal im Editor
öffnen. **Achtung:** Ein erneuter Lauf überschreibt Handarbeit darin. Pro Raum und Material entsteht ein Mesh.

### Physik-Ebenen

1 Welt, 2 Spieler, 3 bewegliche Objekte, 4 nur Interaktion, 5 Zonen, 6 Trefferzonen und Wasser, 7 Gegner

## Kampf

- **Ein Weg für allen Schaden:** `Damage.apply_to(ziel)` erreicht Trefferzonen, `Health`, `Reactive` und Physikobjekte.
- **`Reactive`** macht Weltobjekte empfindlich für Schadensarten. Relais und Wasser kennen die Fähigkeit nicht.
- **Neue Waffe:** `WeaponData` in `data/weapons` anlegen und Modell zuweisen. Projektile brauchen noch ein eigenes Schussmodul.
- **Neue Fähigkeit:** von `Ability` ableiten, `execute()` schreiben, `.tres` anlegen. `AbilityUser` und HUD bleiben unverändert.
- **Gegner:** `Enemy` ist Körper und Zustandsautomat. Jeder Zustand ist eine Klasse in `ai/states`, `tick()` liefert den nächsten
  Zustand. `Senses` ist getrennt: Sicht baut Aufmerksamkeit auf (Ducken bremst, Lampe beschleunigt), Geräusche kommen
  über `Events.noise_made` mit Radius, Wände dämpfen.
- **Navigation:** Das Netz wird beim Levelbau aus den festen Kollisionskörpern gebacken. Türen fehlen darin absichtlich, Gegner
  öffnen sie. Ohne Neubau des Levels kennt die KI neue Wände nicht.
- **Waffen in der Hand** nutzen ein eigenes Sichtfeld und eine gestauchte Tiefe, damit sie nicht in Wände ragen.
- **Modelle:** Blender-Materialien sind nur Namen. `MaterialLibrary` ersetzt sie durch `assets/materials/model/<name>.tres`.

## Geplant (Meilenstein 3)

- Schussmodule für Projektile, Waffenwechsel mit Waffenrad, Aufrüstungen als Ressourcen
- Speichern: Zustand der Stromkreise, Gegner, Aufsammelobjekte und des Spielers

## Risiken

| Risiko | Umgang |
|---|---|
| Figuren, Waffen und Animationen sind reine Handarbeit in Blender | Skripte tragen für maskierte Figuren und Waffen. Für Gesichter und Bewohner CC0-Basismodelle oder Handarbeit |
| Skyline der Himmelsstadt | Entfernte Bezirke als wenige große Meshes mit LOD, begehbare Bezirke streamen |
| Viele Lichter mit Schatten | Reichweiten-Ausblendung ist aktiv, Budget 8 Schattenlichter pro Bild |
| Sprachaufnahmen fehlen | Untertitel tragen die Geschichte, `AudioLogData.voice` ist vorbereitet |
