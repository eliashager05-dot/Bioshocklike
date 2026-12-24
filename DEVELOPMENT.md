# Entwicklungsstand

**Arbeitstitel:** Vesperine. **Aktuell:** Meilenstein 1 abgeschlossen (24.12.2026).

## Befehle

Spielen: Doppelklick auf `Spielen.cmd`. Alles andere über `tools\dev.ps1`:

| Befehl | Zweck |
|---|---|
| `powershell -ExecutionPolicy Bypass -File tools\dev.ps1 edit` | Projekt im Godot-Editor öffnen |
| `... dev.ps1 test` | Automatischer Durchlauf ohne Fenster (Exitcode = Fehlerzahl) |
| `... dev.ps1 capture` | Kontrollbilder nach `%APPDATA%\Godot\app_userdata\Vesperine\capture` |
| `... dev.ps1 level` | Level neu erzeugen (überschreibt `weather_station.scn`) |
| `... dev.ps1 pack` | Spieldaten als `build/vesperine.pck` |
| `... dev.ps1 export` | Eigenständige EXE (braucht die Godot-Export-Templates) |

## Die Idee

1931. Eine verlassene Wetterwarte misst seit Jahren nicht das Wetter, sondern ein Gewicht am Himmel. Darüber schwebt
**Vesperine**, eine Stadt im ewigen Abend. Sie schwebt, weil ihre Bewohner alles ablegen, was sie unten hält: Schuld,
Trauer, Erinnerung. Diese Last wird in Behältern gelagert. Jetzt wird die Stadt wieder schwerer, und jemand hat eine Rakete mit
genau einem Sitz bestellt, passend für die Spielfigur. Übernatürliche Fähigkeiten stammen aus fremden, abgelegten Erinnerungen.

## Meilenstein 1: fertig

- Bewegung: Gehen, Sprinten, Ducken, Springen, Treppen, Kopfbewegung, Landung, Handlampe, Gamepad-Belegung
- Interaktion: Drücken und Halten, Türen (auch einseitig verriegelt), Hauptschalter, Schleuse, Dokumente, Aufnahmen,
  tragbare und werfbare Kisten, Geheimregal
- Testlevel Wetterwarte: Pfad im Schnee, Halle mit Galerie, Studierzimmer, Geheimraum, Maschinenraum, Raketenschacht
- Stromrätsel: Schleuse ohne Strom, Kriechgang, Hauptschalter, Raum erwacht, Rakete wird enthüllt
- HUD, Dokumentenleser, Pausenmenü mit gespeicherten Optionen
- 38 automatische Prüfungen inklusive komplettem Durchlauf vom Start bis zur Rakete
- Bildzeit in 1920x1080 auf der RTX 2080: etwa 7 bis 11 ms, gemessen an 16 festen Blickpunkten

## Bekannte Punkte

- Klänge und Musik sind synthetisch erzeugt und wurden noch nicht von einem Menschen abgehört.
- Aufnahmen haben Untertitel, aber keine Stimmen.
- Jolt meldete in einem Testlauf einmal "exceeded the maximum number of jobs", danach nicht mehr. Beobachten.
- Godot meldet beim Beenden einzelne nicht freigegebene Texturen. Ohne Wirkung im Spiel.
- Kein Speichersystem (Meilenstein 3).
- Gamepad ist belegt, aber nicht mit echtem Gerät getestet.

## Roadmap

1. **Technisches Fundament**: fertig
2. **Gameplay-Prototyp**: Leben und Schaden, Revolver (Hitscan), ein Gegner mit Patrouille, Sehen und Hören, Fähigkeit
   Elektrizität (Gegner, Maschinen, Wasser), ein Kampf in einem Nebentrakt
3. **Erweitertes Gameplay**: Telekinese und Feuer, Schrotflinte und Werfer, Deckung, Inventar, Speichern
4. **Eröffnung**: Wetterwarte ausbauen, Startanlage, bedienbarer Start in der Rakete, Durchbruch durch die Wolken, Ankunft
5. **Himmelsstadt**: Ankunftsbezirk ohne Kampf, danach weitere Bezirke, Bewohner, Verkehr
6. **Volle Systeme**: weitere Gegner und Fähigkeiten, Aufrüstung, Rätsel, Begegnungen
7. **Feinschliff**: Animation, Leistung, Klang, Stabilität
