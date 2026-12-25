# Entwicklungsstand

**Titel des Spiels:** Aetherfall (Entscheidung von Elias, 25.12.2026; Arbeitstitel vorher: Vesperine). Die Stadt im Spiel heißt seit 0.13.0 **Aurelia**. **Aktuell:** Version 0.14.1, neuer Name (25.12.2026).

## Befehle

Spielen: Doppelklick auf `Spielen.cmd`. Alles andere über `tools\dev.ps1`:

| Befehl | Zweck |
|---|---|
| `powershell -ExecutionPolicy Bypass -File tools\dev.ps1 edit` | Projekt im Godot-Editor öffnen |
| `... dev.ps1 test` | Automatischer Durchlauf ohne Fenster (Exitcode = Fehlerzahl) |
| `... dev.ps1 city` | Direkt in der Stadt beginnen, mit eigenem Spielstand |
| `... dev.ps1 crown` | Direkt in der Krone (letztes Level) beginnen, mit Ausrüstung |
| `... dev.ps1 balance` | Ein Testskript misst die Kämpfe auf allen drei Schwierigkeitsstufen |
| `... dev.ps1 profile` | Misst Bildzeiten in vier großen Kämpfen (Fenster) |
| `... dev.ps1 soak` | Dauertest: sechs Runden durch alle Level mit Kämpfen |
| `... dev.ps1 capture` | Kontrollbilder nach `%APPDATA%\Godot\app_userdata\Vesperine\capture` |
| `... dev.ps1 models` | Blender-Modelle neu erzeugen (`$env:BLENDER` = Pfad zu blender.exe) |
| `... dev.ps1 faces` | Gesichter neu erzeugen (braucht MPFB und MakeHuman System Assets in Blender) |
| `... dev.ps1 menu` | Bilder und Schrift der Menüs neu erzeugen (`assets/textures/ui`, `assets/fonts`) |
| `... dev.ps1 level` | Level neu erzeugen (überschreibt `skyline.scn`, `weather_station.scn`, `ascent.scn`, `city.scn` und `crown.scn`) |
| `... dev.ps1 pack` | Spieldaten als `build/aetherfall.pck` |
| `... dev.ps1 export` | Eigenständige EXE (braucht die Godot-Export-Templates) |

## Die Idee

Vorgabe von Elias (25.12.2026), sie gilt vor allen älteren Beschreibungen weiter unten.

1931. **Elian**, etwa 19, ist unten in den Bergen als Findelkind bei dem wortkargen Bruno aufgewachsen. Nach Brunos Tod findet er einen Brief seiner Mutter
und eine Karte zu einem verlassenen Haus. Darin steht eine Rakete mit genau einem Sitz. Sie bringt ihn nach **Aurelia**, eine Stadt, die schwebt, weil seine Mutter
in der Herzkammer sie trägt. Elian ist Nummer 7: ein Vaelmont, den die Familie unten reifen ließ, um sie abzulösen.

| Wer | Facette | Preis | Wo |
|---|---|---|---|
| Lady Ysolde | Die Last: macht alles schwerer | Knochen wie Glas, verlässt den Thronstuhl nie | runder Saal der Krone |
| Corvin | Das Eisen: lenkt Metall wie einen Schwarm | fühlt seinen Körper nicht mehr, fast nur noch Prothesen | nachts vor dem Archiv |
| Lyra | Die Feder: ihr Gesang macht leicht | fühlt nichts mehr | nachts am Tor zur Krone |
| Lucan | Der Anker: seine Stimme drückt nieder | kann nie aufhören zu flüstern | nachts am Tor zur Krone |
| Cassian | Der Riss: verlangsamt nur den eigenen Fall | die Scham | Stimme auf den Aufnahmen, am Ende am Hauptventil |
| Elian | Der Sturz: heben und drücken | jede große Kraft hebt die Stadt ein Stück | die Spielfigur |

## Meilenstein 1: fertig

- Bewegung: Gehen, Sprinten, Ducken, Springen, Treppen, Kopfbewegung, Landung, Handlampe, Gamepad-Belegung
- Interaktion: Drücken und Halten, Türen (auch einseitig verriegelt), Hauptschalter, Schleuse, Dokumente, Aufnahmen,
  tragbare und werfbare Kisten, Geheimregal
- Testlevel Wetterwarte: Pfad im Schnee, Halle mit Galerie, Studierzimmer, Geheimraum, Maschinenraum, Raketenschacht
- Stromrätsel: Schleuse ohne Strom, Kriechgang, Hauptschalter, Raum erwacht, Rakete wird enthüllt
- HUD, Dokumentenleser, Pausenmenü mit gespeicherten Optionen
- 38 automatische Prüfungen inklusive komplettem Durchlauf vom Start bis zur Rakete
- Bildzeit in 1920x1080 auf der RTX 2080: etwa 7 bis 11 ms, gemessen an 16 festen Blickpunkten

## Meilenstein 2: fertig

- **Kampf:** `Damage`, `Health`, Trefferzonen (Kopf und Rückengefäß sind Schwachpunkte), Zusammenzucken, Tod, Aufwachen am Kontrollpunkt
- **Revolver:** Hitscan, Streuung je nach Bewegung, Rückstoß, Trommel mit Nachladeanimation, Mündungsfeuer, Einschläge je Material
- **Elektrizität ("Gewitter über Triest, 1911"):** betäubt, springt auf weitere Gegner über, leitet durch Wasser, schließt Relais.
  Betäubte Gegner nehmen 50 % mehr Schaden. Kostet Residuum, das sich langsam erneuert.
- **Der Abholer:** Patrouille, Sehen, Hören, Suchen, Verfolgen, Ausholen und Schlagen. Es schlägt immer nur einer, die anderen
  umkreisen. Öffnet Türen, bricht verriegelte auf.
- **Pumpenhaus:** neuer Gebäudeteil mit Wasserbecken, Bedienpodest und Gefäßregalen
- **Ablauf:** Die Schleuse braucht jetzt Strom und Druck. Revolver im Maschinenraum, Fähigkeit im Pumpenhaus, Relais per
  Stromstoß schließen, Angriff durch das Tor überstehen, zurück durch die Halle.
- HUD für Leben, Residuum, Munition, Treffer und Schadensrichtung
- 69 automatische Prüfungen, darunter der ganze Weg mit vier Gegnern, gespielt von einem Testskript
- Bildzeit in 1920x1080 auf der RTX 2080: 6 bis 13 ms an 20 festen Blickpunkten ohne laufenden Kampf

## Meilenstein 3: fertig

Steuerung: Linksklick schießen, R nachladen, 1 bis 3 oder Mausrad Waffe, Rechtsklick Fähigkeit, Q nächste Fähigkeit, Tab Tasche,
E benutzen, F Lampe.

- **Gekürzte Jagdflinte:** neun Kugeln je Schuss, zwei Läufe, stark aus der Nähe, schwach auf Distanz. Liegt in der Schleuse.
- **Leuchtpistole:** Projektilwaffe mit sichtbarer Flugbahn, setzt Ziele und Treibstoff in Brand. Liegt im Leitstand.
- **Feuer ("Der Brand in der Färbergasse, 1904"):** entzündet Gegner, schmilzt Eis, zündet Treibstoff. Wasser löscht.
- **Telekinese ("Die Hand, die losließ, 1919"):** erster Einsatz zieht lose Dinge heran, zweiter schleudert sie auf das Fadenkreuz.
- **Treibstoffkanister** explodieren bei Beschuss, Feuer, Strom oder hartem Aufprall, auch in Ketten. Wände schützen.
- **Der Wäger:** Fernkämpfer. Kündigt jeden Schuss durch Glühen und Ton an, das Geschoss ist langsam genug zum Ausweichen.
  Geht nach zwei Schüssen in Deckung und sucht sich danach eine neue Schussposition.
- **Raketenschacht als Kampfplatz:** Deckung ringsum, zwei Angriffswellen, vereister Durchgang zum neuen Leitstand,
  Hauptsicherung über dem Schacht (Telekinese), absenkbare Brücke bis zur Raketenluke.
- **Speichern:** automatisch an wichtigen Stellen, sobald niemand angreift. Startmenü mit "Fortsetzen", Laden auch im Pausenmenü.
- **Tasche (Tab):** Waffen, Munition, Fähigkeiten und Werte. Anklicken nimmt etwas in die Hand.
- **Drei Aufrüstungen:** Leben (Geheimraum), Residuum (Leitstand), Revolverschaden (Pumpenhaus)
- Bildzeit in 1920x1080 auf der RTX 2080: 6 bis 13 ms an 20 festen Blickpunkten ohne laufenden Kampf

## Meilenstein 4: fertig

- **Reise ohne Schnitt in der Steuerung:** Die Luke im Schacht führt in die Raketenkabine. Kreisel, Treibstoff und Kuppel prüfen,
  hinsetzen, zünden. Umsehen geht die ganze Zeit, es gibt keine Filmsequenz.
- **Start:** Kuppel öffnet sich zur Winternacht, Alarm, Halteklammern, Schub mit Wackeln und Feuerschein, Berge, Schneetreiben,
  Gewitterwolken mit Blitzen.
- **Gewicht überschritten:** Mitten im Sturm ist die Rakete zu schwer. Sie steigt erst weiter, wenn die Figur selbst etwas ablegt.
- **Aurelia:** Durchbruch in den ewigen Abend, 46 Sekunden Anflug mit Kronenturm, sieben Stadtteilen, Brücken, Luftschiffen,
  Seilbahnen, der Großen Waage und einem Wolkenmeer.
- **Bezirk Ankunft:** begehbarer Platz mit Arkaden, Denkmal, Abgabestelle, Torwaage, ansprechbaren Bewohnern und zwei Schriftstücken.
  Kein Kampf, Waffen bleiben eingesteckt.
- **Station:** zwei Beobachtungsfenster vom Leitstand in den Schacht, Rakete mit sichtbarem Kabinenfenster.
- **Speichern über Levelgrenzen:** Fortsetzen landet im richtigen Level.
- 137 automatische Prüfungen. Das Testskript spielt vom Schneepfad bis zur Torwaage in Aurelia.
- Bildzeit in 1920x1080 auf der RTX 2080: 4 bis 11 ms an 30 festen Blickpunkten der Reise

## Meilenstein 5: fertig

- **Durch das Tor:** Die Waage wiegt die Figur ("Fünfundzwanzig zu schwer. Das macht nichts."), das Gitter versinkt, dahinter liegt
  die Stadt. Eine Aufgabenzeile oben links führt durch den Bezirk, sie steht auch in der Tasche.
- **Abendallee:** Einkaufsstraße mit Maskenladen, Café Abendrot, Haus Nummer 9, Pflaumenwagen, Leierkasten und Aussichtspunkt mit
  Fernrohr. Ohne Porzellangesicht kommt niemand über die Brücke. Mit Gesicht sieht man die Stadt durch dessen Augenlöcher, und die Leute reden anders.
- **Die Glocke:** Alle paar Minuten verneigen sich alle Bewohner neun Sekunden lang. Danach ist der weinende Mann verschwunden, nur seine Schuhe stehen noch da.
- **Hängende Gärten:** Wiesen, Palmenhaus mit einem Baum, der Namen flüstert, Seerosenteich, Geräteschuppen und eine Treppe unter die Insel, wo der Ballast hängt.
- **Seilbahn:** fährt nur mit Gegengewicht. Auf der Waage müssen abgegebene Erinnerungen im Wert von genau 25 liegen, es gibt zwei Lösungen.
- **Archiv:** Halle mit über 4000 Gefäßen, Annahmebuch, Abrufmaschine mit drei Zifferntrommeln und Wiegern, die sich nur bewegen, solange man wegsieht.
- **Wendung:** Das gesuchte Gefäß gehört der Spielfigur. Danach bricht das Porzellangesicht.
- **Geheimnisse:** Raum hinter der Standuhr, Unterseite der Gärten, dazu neun Schriftstücke und vier Aufnahmen.
- Kein Kampf in diesem Abschnitt, wie im Konzept vorgesehen. Die Wieger im Archiv drohen nur.
- 172 automatische Prüfungen. Das Testskript spielt vom Schneepfad bis zur Wendung und läuft gegen 28 Stellen der Brüstungen.
- Bildzeit in 1920x1080 auf der RTX 2080: 5 bis 10 ms an 37 festen Blickpunkten der Stadt

## Meilenstein 6: fertig

Das Spiel hat jetzt eine durchgehende Handlung vom Schneepfad bis zu zwei verschiedenen Enden.

- **Flucht durch die nächtliche Stadt:** Nach der Wendung im Archiv kommen die Waffen zurück in die Hand. Kämpfe im Archiv, in den Gärten
  und auf der Abendallee, am Ende bewacht ein Träger das Tor zur Krone.
- **Neue Gegner:** Der Leichte (schwebt, springt aus der Distanz), der Träger (vorne gepanzert, rennt an und ist benommen, wenn er eine Wand
  trifft), dazu als Endgegnerin die Erste Trägerin, die bei zwei Dritteln und einem Drittel Leben Hilfe ruft.
- **Neue Fähigkeiten:** "Fremder Wille" lässt einen Gegner für die Spielfigur kämpfen. "Zweites Gesicht" fängt Schaden auf und schlägt ihn
  beim zweiten Einsatz zurück.
- **Aufrüstung:** Splitter liegen in der Stadt und kommen von besonderen Gegnern. An drei Schmelzwaagen werden daraus elf Aufrüstungen für
  Körper, Waffen und Fähigkeiten.
- **Entscheidungen:** Drei Gefäße mit Namen lassen sich zurückgeben oder einschmelzen. Wer sein Gedächtnis zurückbekommt, wartet in der Krone
  und hilft. Das Ende erzählt davon.
- **Die Krone (neues Level):** Uhrwerk mit drei Schlössern (Feuer, Strom, Telekinese mit Waage), Glockenrätsel mit Belohnung, runder Saal
  mit dem großen Gefäß, Begegnung mit Dr. Marenholt, Entscheidung am Hauptventil, zwei Enden.
- **Einstellbar:** Schwierigkeit Leicht, Ausgewogen, Schwer (`data\/difficulty`) und fünf Lautstärkeregler im Menü. Feinabstimmung einzelner
  Klanggruppen in `data\/sound_mix.tres`.
- **Musik:** Kampfmusik blendet in Stadt und Krone ein, sobald jemand die Spielfigur jagt.
- 241 automatische Prüfungen. Das Testskript spielt vom Schneepfad bis zum letzten Satz des Endes.
- Bildzeit in 1920x1080 auf der RTX 2080: 5 bis 10 ms an 23 festen Blickpunkten der Nachtstadt und der Krone, ohne laufenden Kampf

| Messung mit Testskript (Schaden an der Figur) | Leicht | Ausgewogen | Schwer |
|---|---|---|---|
| Archiv, drei Gegner | 18 | 128 | 162 |
| Allee, drei Gegner | 18 | 0 | 23 |
| Torwächter | 37 | 128 | 177 |
| Uhrwerk, vier Gegner | 18 | 48 | 93 |
| Endgegnerin (danach um ein Sechstel abgeschwächt) | 188 | 594 | 1026 |

Das Skript weicht nicht aus, heilt nicht und benutzt keine Fähigkeiten. Die Figur hat ohne Aufrüstung 100 Leben. Jeder Kampf wurde je Stufe einmal gemessen.

## Meilenstein 7: technischer Teil fertig

Kampfgefühl und Klang bleiben offen, bis ein Mensch gespielt hat.

- **Keine Ruckler mehr bei Effekten:** Godot verwarf den Shader jedes Effekts nach Gebrauch und übersetzte ihn beim nächsten Schuss neu.
  Einzelne Bilder dauerten dadurch bis zu 330 ms. Effekte teilen sich jetzt ihre Materialien und werden beim Start einmal vorgewärmt.
- **Gemessen in Kämpfen mit acht zusätzlichen Gegnern** (1920x1080, RTX 2080, vier Orte): Mittel 6,5 bis 8,9 ms, längstes Bild 25 ms auf "Hoch".
- **Grafikstufen** Niedrig, Mittel, Hoch im Pausenmenü. Niedrig braucht im selben Test 3,2 bis 4,2 ms, Mittel 5,5 bis 7,2 ms im Mittel.
- **Dauertest:** 24 Levelwechsel mit Kämpfen, Objekte und Speicher bleiben gleich, keine Skriptfehler.
- **Spielstand:** Ist die neueste Datei beschädigt, wird die vorige geladen.
- **Animation:** Köpfe folgen dem, was die Figur ansieht. Treffer stoßen den Körper in Schussrichtung. Körper lehnen sich beim Anlaufen und Wenden.
- **Krone:** Pilaster, Gesimse, Wandlampen, Bodenstrahlen, Leitungen, klarer Nachthimmel über der Kuppel.
- 246 automatische Prüfungen

## Bildsprache nach Elias' Referenzbildern: erster Durchgang fertig (0.8.0)

Vorgabe: sonnige, dicht geschmückte Himmelsstadt mit warmen Innenräumen, aber eigene Zeichen (Masken, Gefäße, Ring, Waagen).

- **Himmel und Licht:** blauer Himmel mit hohen Wolken, warme Sonne im Rücken des Ankommenden, kräftigere Farben. Innen und nachts zurückgenommen.
- **Ankunftsplatz:** vier verschiedene Häuser mit acht Läden, Blumenring und Wasserspiele am Denkmal, Kioske, Fahnen, Lichterketten.
- **Allee:** vier Haustypen (Backstein, Palais, Giebelhaus, Jugendstil), Läden mit modellierter Ware, Ausleger, Dachschriften, Plakate, Beete, Efeu,
  Denkmal des Gründers, Schwebebahn mit fahrendem Wagen, sechs nahe Inseln.
- **Innenräume:** Maskenladen und Café mit Mahagoni, Damast, Kassettendecke, Vorhängen und Lichttafeln. Foyer der Krone mit Porträts der zehn früheren Besuche.
- **Gärten:** Rosenbögen, Formschnitt, Blumenuhr, Musikpavillon, "Die Schlafende", bepflanzte Brücke. **Archiv:** Fahnen und Kronleuchter.
- **Leistung** (1920x1080, Hoch, RTX 2080): Stadt 5,3 bis 10,5 ms je Bild, vorher 5,5 bis 10,2 ms. Kleinteile verschwinden ab 75 m und werfen keinen Schatten.

## Figuren und zweiter Durchgang: fertig (0.9.0)

Vorgabe von Elias: Referenzbilder für Figuren als Maßstab für Qualität und Stil, wichtige Figuren zuerst. Aetherfall behält eigene Gesichter und Kleidung.

- **Gesichter:** 16 eigene Köpfe, sieben davon für wichtige Figuren (Marenholt, Lobwein, Pflaumenfrau, Quint, der Weinende, Empfangsdame, Beamter).
  Sie blinzeln, sehen den Spieler an, bewegen die Lippen passend zum Untertitel und zeigen eine Stimmung.
- **Kleidung:** sechs Modelle (Dame, Kostüm, sitzende Dame, Frack, Arbeiter, Junge), gebundene Schleifen, Falten, vier Stoffmuster, Farben je Person fest.
- **Masken:** einige Bewohner und der Brückenwart tragen weiter das Abendgesicht. Das ist Teil der Geschichte.
- **Reaktion:** Bewohner ducken sich bei Schüssen und Explosionen in ihrer Nähe.
- **Umgebung:** Uhrwerk und Rundsaal der Krone sowie die Wetterstation sind dichter eingerichtet, in der Stadt sitzen Paare auf Bänken und im Café.
- **Leistung** (1920x1080, Hoch, RTX 2080): Stadt 5,5 bis 11,5 ms, Ankunft 5,4 bis 10,4 ms, Krone 6,0 bis 8,4 ms, Station 5,6 bis 13,4 ms je Bild.
- **Offen:** Lippen folgen den Buchstaben, nicht einer Stimme, denn Stimmen gibt es noch nicht.

Quelle der Kopfgeometrie, Haut-, Haar- und Augenbilder: MakeHuman System Assets (CC0), verarbeitet mit MPFB 2.0.18 in Blender.
Im Repo liegen nur die fertigen Ergebnisse, nicht das Add-on.

## Gegner nach den Figuren-Referenzen: fertig (0.10.0)

- **Gesichter:** sieben eigene Köpfe. Beim Abholer, Wäger und Träger ist eine Hälfte Porzellan mit goldenen Nähten, bei den Leichten ist nur der Mund geblieben.
  Welcher Kopf es ist, hängt am Namen des Gegners und bleibt deshalb bei jedem Laden gleich.
- **Mimik:** traurig auf Streife, wütend bei Sicht, erschrocken bei Betäubung und vor dem Schuss. Die Lippen folgen den Untertiteln, Tote schließen die Augen.
- **Ausrüstung:** geschlossene Schultern, Taschen, Schlüsselbund, Umhangkette, Gurt mit Fläschchen, Lampenauge am Lederriemen, offener Taucherhelm, Brustpanzer mit Messuhr.
- **Leistung** (`dev.ps1 profile`, acht Gegner, 1920x1080): Median 9,0 bis 10,8 ms je Bild, vorher 7,7 bis 10,0 ms. Ein erwachender Gegner kostet höchstens ein Bild mit 14 ms.

## Grafik der Umgebung: fertig (0.11.0)

Vorgabe von Elias: Umgebung, Licht und Materialien deutlich aufwerten, Aufbau, Wege, Kollisionen, Spielablauf und Figuren unverändert lassen.

- **Oberflächen:** ein gemeinsamer Shader für alles Gebaute mit abgestoßenen Kanten, Schmutz in Ecken, Regenspuren und wechselndem Glanz.
  Dazu 13 fotografierte Materialien (Kalkstein, Bruchstein, Ziegel, Putz, Schiefer, Dachziegel, Pflaster, Rinde).
- **Fassaden:** profilierte Gesimse, Pilaster, Konsolen, Girlanden, Fenster mit Vorhängen und perspektivisch gezeichneten Zimmern, ausgearbeitete Rückseiten,
  Läden mit gefüllten Regalen. Nachts brennt hinter gut der Hälfte der Fenster Licht.
- **Pflanzen:** Bäume, Hecken, Palmen, Efeu, Blumen und Tannen aus eigenen Pflanzenbildern, im Wind bewegt.
- **Himmel und Licht:** räumliche Wolken, in der Stadt wird Licht zwischen den Häusern weitergeworfen (SDFGI, nur Grafikstufe "Hoch").
- **Ferne Stadt:** dichte Viertel mit Kuppeln, Uhrtürmen, Terrassen und Kielen, dazu 34 weitere Stadtteile bis 4,6 km Entfernung.
- **Straße, Station, Krone:** Bordsteine, Gullys, Einlegearbeiten, Blütenblätter und Ballons; Bruchsteinmauern, Schnitzgiebel und verschneite Tannen; polierter Stein.
- **Nachweis, dass nichts verschoben wurde:** `tests/layout_check.tscn` vergleicht alle Kollisionskörper, Gegner, Türen und Zonen der vier Level mit dem Stand 0.10.0.
- **Leistung** (1920x1080, Hoch, RTX 2080): Stadt 7 bis 13 ms, Aufstieg 5 bis 11 ms, Nachtstadt und Krone 6 bis 12 ms, Station 7 bis 14 ms je Bild.

Quelle der fotografierten Materialien: Poly Haven (CC0). Pflanzen, Wolken und alle übrigen Texturen sind selbst erzeugt.

## Fehlerbehebung: Mausblick (0.11.1)

Der Zielpunkt der Anzeige (`Hud._dot`) lag unter der festgehaltenen Maus und verschluckte jede Bewegung. Anzeigen nehmen jetzt keine Maus mehr an, und
`PlayerView` liest Mausbewegungen vor der Oberfläche. `_test_devices` schickt echte Maus- und Tastenereignisse durch das Spiel (`run_tests.tscn -- devices`).

## Feinschliff der Umgebung: fertig (0.11.2)

Grundlage war ein Rundgang mit Bildern von 80 zufälligen Standorten (`tests/capture_tour.tscn`). Aufbau, Kollisionen, Wege, Spielablauf und Figuren sind
unverändert (`layout_check.tscn` meldet keine Abweichung, 268 Prüfungen, 0 Fehler).

- Putz, Stuck und Beton bekommen aus der Nähe eine zweite, feine Körnung statt eines vergrößerten Fotos (`surface.gdshader`, `fine`).
- Gefäße und Laternen sind rundes Glas mit treibendem Licht (`vessel.gdshader`). `MeshKit.lathe` rundet Profile aus `ROUND`-Materialien selbst.
- Hausflanken haben Sockel, Eckquader, Pilaster, Bogenfenster und Nischen (`CityFacades._flank`).
- In den Rahmen hängen 24 Bilder: Porträts, Familienbilder, Besatzungsfotos, Ansichten. `tools/paint_pictures.tscn` malt sie aus den Figuren und Leveln des Spiels.
- Die Schlafende im Garten ist aus einem Kopf der Bewohner modelliert, die Bergkette der Station ein eigenes Höhenmodell, Schnee liegt als Wehe an den Wänden.
- Foyer der Krone mit Kassettendecke. Beete und Kübel mit Erde, Wurzeln und Bodenpflanzen.
- Behoben: Meldung "Lambda capture" nach dem Laden eines Spielstands, Warnung beim Wechsel der Grafikstufe.
- Messung (1080p, "Hoch", RTX 2080): Allee ruhig 6,0 ms, Gärten 6,8 ms, runder Saal 5,0 ms im Median, Kämpfe 5,6 bis 7,7 ms.

## Durchgang mit echten Eingaben: fertig (0.11.3)

Alle Prüfungen schicken jetzt die Ereignisse, die Tastatur und Maus wirklich senden (`tests/virtual_player.gd`). Vorher setzten sie Aktionen und Blickrichtung
direkt und konnten Fehler wie den Mausblick nicht sehen. Dazu drei neue Prüfungen:

- `tests/full_run.tscn` spielt vom Startmenü bis zu beiden Enden: keine Sprünge, keine Geschenke, echte Kämpfe, Laden und Fortsetzen über die Menüs. `-- from=<Kapitel>` steigt später ein.
- `tests/load_check.tscn` lädt in ungünstigen Momenten: beim Ortswechsel, im Flug, in Zwischenszenen, in beiden Enden. Braucht die Spielstände von `full_run`.
- `tests/reach_check.tscn` prüft, ob jeder benutzbare Gegenstand und jede Person von einem begehbaren Punkt aus mit E zu treffen ist.

Behoben:

- Laden während eines Ortswechsels ließ das Laden im Hintergrund weiterlaufen und führte zu Skriptfehlern, im Test ohne Bild auch zu einem Absturz. Laden im Flug meldete ebenfalls Skriptfehler.
- Untertitel, Titel und Ziele liefen während der Pause ab und waren danach verloren. Sie warten jetzt.
- Verlor das Fenster beim Lesen den Fokus, schloss Esc zuerst das Blatt unter dem Menü, und E wirkte durch das Menü hindurch.
- Wer beim Lesen starb, bekam nach dem Tod kurz die Steuerung zurück, und das Blatt blieb offen.
- Die Schmelzwaage speicherte nur über "Fertig", nicht mit Esc.
- Ohne Spielstand ist der Knopf zum Laden grau und sagt es. Vorher stand die Meldung kaum lesbar hinter dem Menü.
- Prüfungen benutzen eigene Einstellungen und lassen die des Spielers unberührt (`Settings.path`).

## Erste Rückmeldungen aus dem Spieltest (0.11.4)

- Einsteigen in die Seilbahn geht jetzt auch direkt an der Kabine, nicht nur an der Kupfersäule daneben (`CableCar._doorway`). Elias hatte die Säule nicht als Einstieg erkannt.

## Läden, Wasser, Türöffnung (0.12.0)

Drei Aufgaben von Elias nach dem Spieltest, dazu die schwebende Bahnstrecke.

- **Geländer in der Kabine:** Es war als voller Ring gebaut und lief deshalb quer durch die Luke. Es endet jetzt links und rechts der Tür in einer Wandhalterung
  (`build_ascent.gd`, `_wall_rail`). Das Türblatt ragt offen nicht mehr durch die Wand. `run_tests` geht fünfmal hin und zurück und sucht nach Teilen in der Öffnung.
- **Schwelle:** `Stairs.step_up` überging Kanten bis 2 cm. Genau so hoch ist die Schwelle der Luke, dort konnte man hängen bleiben. Behoben für Spieler und Gegner überall.
- **Bahnstrecke:** Sie endete in der Luft. Jetzt hat sie zwei Stationen auf Inseln, schwebende Pfeiler und Tragseile (`city_heights.gd`).
- **Läden:** 33 modellierte Waren stehen auf echten Brettern, mit Etiketten, Schatten unter jedem Stück und zufälliger Größe, Farbe und Drehung (`city_shops.gd`, `build_wares.gd`).
  Warme Lampe je Fenster, Scheiben mit gespiegelter Straße und Himmel, Markisen aus gewebtem Stoff. Ab 42 m zeigt die gemalte Rückwand (`shop_back.gdshader`) die Waren.
- **Wasser:** bewegte Oberfläche, Ringe und Schaum an den Strahlen, Brechung, Tiefenfarbe, weiche Ränder, Lichtnetze am Boden, fallende Strahlen mit Tropfen (`water*.gdshader`, `world/fountain.gd`).
  Spiegelungen kommen aus dem Bild, sonst aus einer Reflexionssonde. Echtes Raytracing für Materialien bietet Godot 4.7.2 nicht, nur Bausteine auf unterster Ebene.
- **Leistung** (1920x1080, RTX 2080, Gang durch die Allee, Median): Hoch 12,0 ms, vorher 11,2 ms. Niedrig 9,1 ms, vorher 8,8 ms.
  Beim allerersten Durchgang nach der Installation übersetzt die Grafikkarte die neuen Shader, das kann kurz ruckeln.

Herkunft der neuen Texturen, alle selbst erzeugt, nichts heruntergeladen:

| Datei in `assets/textures` | Inhalt | Erzeugt von |
|---|---|---|
| `wares_albedo/normal/orm.png` | Holz, Lack, Messing, Porzellan, Blech, Papier, Stoff, Stroh | `tools/generate_ware_textures.gd` |
| `linen_albedo/normal/orm.png` | Leinen für Segel und Kissen | `tools/generate_ware_textures.gd` |
| `water_normal.png` | kleine Wellen | `tools/generate_ware_textures.gd` |
| `ware_labels.png` | Etiketten, Zifferblätter, Porträts | `tools/generate_labels.gd` (braucht ein Fenster) |

## Die Vaelmonts (0.13.0)

Vorgabe von Elias: mehr Tiefe in der Geschichte, gebaut um das bestehende Spiel herum. Wege, Rätsel und Codes sind unverändert.

- **Texte:** alle Schriftstücke, Aufnahmen, Schilder, Aufgaben und Gespräche erzählen jetzt die neue Geschichte.
- **Stoß und Zug** gehört Elian von Anfang an. Er hebt damit auch Gegner an, schleudert sie und reißt loses Eisen ab.
- **Kampf 1, Corvin:** Er steigt vor der Seilbahn am Archiv aus. Sechs Platten schützen ihn. Lose sind sie nur, wenn sein Schwarm fliegt oder er betäubt ist. Danach: **Eisen** (Schild aus Trümmern).
- **Kampf 2, Lyra und Lucan:** Sie stehen sich am Platz vor dem Tor gegenüber. Kugeln wirken erst, wenn die Stimme des einen den anderen trifft. Danach: **Feder** (weite Sprünge) und **Anker** (Gegner festnageln).
- **Kampf 3, Ysolde:** Sie ist nicht zu verletzen. Drei Halterungen tragen die eiserne Krone über ihr. Sie lockern sich nur, während sie drückt. Fallen alle drei, zieht ihre eigene Kraft die Krone herab.
  Danach: **Last** (zerquetscht den ganzen Raum), gleich an ihrer letzten Wache zu erproben.
- **Aurelia steigt:** Wer im Kampf viel Kraft einsetzt, hebt die Stadt. Die Wolken sinken, Stimmen melden sich, Gläubige knien am Weg.
- **Zwei Enden:** die Mutter befreien und die Stadt sanft landen, oder ihren Platz einnehmen.
- **Ersetzt:** der Torwächter und das alte zweite Gesicht. Dr. Marenholt ist nur noch der Wissenschaftler unten im Haus, seine Rolle oben hat Cassian.
- **Alte Spielstände** (0.11 und 0.12) laden weiter. Wer an einem Kampf schon vorbei ist, bekommt die Fähigkeit trotzdem (`tests/old_saves_check.tscn`, Beispiele in `tests/old_saves`).
- **Erste Trägerin:** 800 statt 1200 Lebenspunkte, weil Ysolde im selben Saal gleichzeitig drückt.
- **Geprüft:** `run_tests` 323 Prüfungen, `full_run` vom Startmenü bis zu beiden Enden 269 Prüfungen ohne Fehler (drei Tode; danach nur die Lebenspunkte der Trägerin gesenkt und die Krone erneut geprüft), alte Spielstände, Laden im falschen Moment.
  Bildzeit beim Gang durch Stadt und Gärten wie in 0.12.0 (Median etwa 10 bis 12 ms).

## Aufgabe im Menü (0.13.1)

- Das Pausenmenü zeigt oben die aktuelle Aufgabe (`hud.gd`, `_menu_goal`), dieselbe wie kurz links oben im Bild und in der Tasche.
- Haus und Raketenflug hatten bisher keine Aufgaben. `WeatherStation._errand()` und `Ascent._errand()` lesen sie aus dem Zustand des Levels, deshalb stimmen sie auch nach dem Laden.
- Schnelle Prüfung: `run_tests.tscn -- menu`.

## Menüs im eigenen Stil (0.14.0)

Wunsch von Elias mit einem Bild als Richtung für Stimmung und Qualität. Übernommen ist nur die Idee "gerahmtes altes Papier in einem warm beleuchteten Zimmer", alles Sichtbare ist eigen.

- **Entwurf:** Wiegezimmer in Aurelia am Abend. Das Titelschild ist die Mitte eines Waagebalkens mit zwei Schalen, auf dem Tisch wiegt eine Feder schwerer als ein Gewicht, die Tapete zeigt Federn und Waagen.
- **Bilder:** `tools/build_menu_room.tscn` baut das Zimmer mit denselben Bausteinen wie die Level und speichert `room.webp` (Start, Pause, Einstellungen) und `board.webp` (nur die Tafel, vor dem laufenden Spiel: Tasche, Schmelzwaage, Entscheidungen). Im Spiel kostet das nur je ein Bild.
- **Papier:** `tools/paint_paper.gd`, auch für alle Briefe (`sheet.webp`).
- **Schrift:** `assets/fonts/aurelia.ttf`, Strich für Strich in `tools/generate_font.gd` gezeichnet. Nur Großbuchstaben, ß wird SS. Fehlende Zeichen dort ergänzen. Fließtext bleibt in der Serifenschrift des Systems.
- **Code:** `ui/menu_board.gd` (Tafel), `menu_entry.gd` (Zeile zum Anklicken), `menu_slider.gd`, `menu_stepper.gd` (Wort zwischen zwei Pfeilen).
- **Neu in der Bedienung:** Einstellungen sind eine eigene Seite, erreichbar aus Start- und Pausenmenü. Jede Zeile erklärt sich oben auf dem Papier. Alle Menüs gehen auch mit Pfeiltasten und Eingabe; Entscheidungen der Geschichte sind nie vorausgewählt.
- **Prüfen:** `tests/capture_ui.tscn -- menus` nimmt alle Menüs auf (Bilder 22 bis 28).

## Neuer Name (0.14.1)

Das Spiel heißt Aetherfall: Titelschild, Fenster, Export. Die Stadt heißt weiter Aurelia. Spielstand und Einstellungen liegen absichtlich weiter unter
`%APPDATA%\Godot\app_userdata\Vesperine` (`custom_user_dir_name` in `project.godot`), damit vorhandene Spielstände gelten. Den Ordnernamen nicht ändern.

## Bekannte Punkte

- Start, Flug und Klang wurden nur in Bildern und per Testskript geprüft. Ob sich Schub, Wackeln und Lautstärke gut anfühlen, muss ein Mensch beurteilen.
- Während des Flugs wird nicht gespeichert. Wer dort aufhört, beginnt wieder in der Kabine vor dem Start.
- Bewohner gehen feste Runden, sie haben noch keinen Tagesablauf.
- Aus Aurelia führt kein Weg zurück zur Station. Was dort liegen blieb, ist verloren.
- Spielstände ab 0.11 werden übernommen, ältere nicht.
- Bewohner sind nachts nur ausgeblendet, ihre Häuser öffnen sich nicht. Von der Krone führt kein Weg zurück in die Stadt.
- Nach einem Ende geht es ins Startmenü. "Fortsetzen" führt dann in die Krone vor die Entscheidung.
- Begehbar sind Maskenladen, Café, Haus Nummer 9, Palmenhaus, Schuppen und Archiv. Alle anderen Fassaden sind geschlossen.
- Schwierigkeit ist nur mit dem Testskript abgestimmt, das sehr genau zielt. Menschliches Spielgefühl ist ungeprüft.
- Der Umhang und der Mantel folgen den Knochen, es gibt keine Stoffsimulation. Bei nahen Schlägen ragt der Arm ins Bild.
- Klänge und Musik sind synthetisch erzeugt und wurden noch nicht von einem Menschen abgehört.
- Aufnahmen haben Untertitel, aber keine Stimmen.
- Jolt meldete in einem Testlauf einmal "exceeded the maximum number of jobs", danach nicht mehr. Beobachten.
- Godot meldet beim Beenden einzelne nicht freigegebene Texturen. Ohne Wirkung im Spiel.
- Es gibt genau einen Speicherstand. Nicht geplünderte Leichen und ihre Munition fehlen nach dem Laden.
- Die zweite Welle ist knapp: Das Testskript stirbt dort manchmal und wacht am Kontrollpunkt auf.
- Leistung ist nur auf einem Rechner (i7-8700K, RTX 2080) gemessen. Beim allerersten Start auf einem neuen Rechner kann es länger dauern.
- Gamepad ist belegt, aber nicht mit echtem Gerät getestet.

## Roadmap

1. **Technisches Fundament**: fertig
2. **Gameplay-Prototyp**: fertig
3. **Erweitertes Gameplay**: fertig
4. **Eröffnung**: fertig
5. **Himmelsstadt**: fertig
6. **Volle Systeme**: fertig
7. **Feinschliff**: Technik fertig. Offen: Kampfgefühl und Klang nach dem ersten Spieltest
