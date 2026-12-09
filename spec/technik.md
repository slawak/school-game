# Technik

## T-01 Laufzeit und Szenen

- Ein Godot-4.7-Projekt in GDScript mit gemeinsamem Spielcode für Desktop und Browser. Die CI installiert Godot 4.7.2. Das Projekt verwendet den GL-Compatibility-Renderer, ein logisches Spielfeld von 960 × 540 und 60 Physik-Ticks pro Sekunde. Im Hochformat bleibt das Spielfeld vollständig sichtbar. Die Tasten nutzen die zusätzliche Höhe unter dem Spielfeld.
- [main.tscn](../game/main.tscn) ist die Startszene. Sie enthält Flur, eine wiederverwendete Klassenzimmerszene, Eingaberouter, HUD, Pausenmenü und Sound. [main.gd](../game/main.gd) koordiniert `CORRIDOR` und `CLASSROOM`. Pause ist ein separater Zustand für Eingabe und Aktualisierung. Das Ende wird im Flur und im Fortschrittsbericht angezeigt.
- Der Export `rooms` in der Hauptszene ist die geordnete Liste der Raumressourcen. Das Schema [classroom_data.gd](../game/data/classroom_data.gd) verknüpft Tür, Stempelschlüssel, Fach, Lehrkraft, Medien, Plattformen, Start- und Arenapositionen und Angriffsparameter.
- Die Klassenzimmerszene baut statische Rechteckkollisionen aus den Raumdaten. Die Spielfigur ist ein `CharacterBody2D`. Lehrkraft und Projektile halten ihren Zustand als GDScript-Objekte, Treffer werden in der Klassenzimmerlogik geprüft. Die separate Ansicht zeichnet die Szene mit horizontalem Kameraoffset und Parallax-Hintergrund.

| Bereich | Einstieg im Code |
| --- | --- |
| Raum betreten, Fortschritt, Flur und Abschluss | [main.gd](../game/main.gd), [hall.gd](../game/hall/hall.gd) |
| Plattformkollision, Kamera, Checkpoints, Kampfabwicklung | [classroom.gd](../game/classroom/classroom.gd), [classroom.tscn](../game/classroom/classroom.tscn) |
| Bewegung, Gegnerverhalten und Projektile | [student.gd](../game/classroom/student.gd), [teacher.gd](../game/classroom/teacher.gd), [projectile.gd](../game/classroom/projectile.gd) |
| Tastatur, Gamepad, Touch und sofortige Browsergesten | [project.godot](../game/project.godot), [input_router.gd](../game/input/input_router.gd), [game_input.gd](../game/input/game_input.gd) |
| Weltansicht, HUD, Menüs und Ton | [classroom_view.gd](../game/classroom/classroom_view.gd), [art](../game/art/), [ui](../game/ui/), [sound.gd](../game/audio/sound.gd) |

Das Spiel nutzt PNG-Hintergründe in 1920 × 1080 und Spritesheets mit drei 128 × 160 großen Einzelbildern. Musik und Effekte sind Ogg Vorbis. Die Musik läuft in Schleife, die zwölf kurzen Effekte nicht.

## T-02 Speicherung und Startoptionen

Das Spiel benötigt keine Konten und keine serverseitige Spiellogik. [preferences.gd](../game/data/preferences.gd) speichert die folgenden Werte lokal in einer Godot-`ConfigFile` unter `user://after_class.cfg`. Unter `/pr/<Nummer>/godot/` verwendet der Web-Export pro Pull Request die Datei `user://after_class_pr_<Nummer>.cfg`. Dadurch gilt auch ein Zurücksetzen nur für die gerade geöffnete Vorschau.

| Abschnitt | Schlüssel | Standard ohne Speicherwert |
| --- | --- | --- |
| `stamps` | Der unveränderte `stamp_key` je Fach | Kein Stempel |
| `campaign` | `floor`, `equipped` | Erste offene Etage; erste freigeschaltete Kraft |
| `stats` | `pupils_cured`, `retries`, `specials_used` | Jeweils 0 |
| `audio` | `enabled` | An |
| `input` | `touch_overlay` | Aktiviert, Overlay erst nach der ersten Berührung sichtbar |

Die Ränge werden aus den eindeutigen Stempeln der geheilten Raumleitungen berechnet. Vorhandene Stempel zählen auch dann, wenn ihr Raum jenseits der ersten offenen Tür liegt. Nur die nächste offene Tür bewegt die Kampagne weiter. Der sichtbare Fachname kann sich ändern, ohne den Stempel zu verlieren. Eine Änderung am `stamp_key` erfordert dagegen eine Entscheidung über bestehende Speicherstände. Checkpoints, Kampfzustand und Vollbildstatus werden nicht gespeichert.

Native Starts können nach `--` die Optionen `--fullscreen` oder `--windowed`, `--sound` oder `--no-sound` und `--touch-controls` oder `--no-touch-controls` setzen. Sie überschreiben beim Start nur den Wert für diese Sitzung und lassen die gespeicherten Werte unverändert. Bei gegensätzlichen Optionen gewinnt die letzte. Explizites `--touch-controls` zeigt das Overlay sofort.

## T-03 Lokaler Start, Builds und Veröffentlichung

| Befehl | Ergebnis |
| --- | --- |
| `make run`, `make editor` | Projekt starten bzw. im Godot-Editor öffnen |
| `make run-desktop` | Paket für die lokale Plattform bei Bedarf bauen und aus einem temporären Verzeichnis starten |
| `make steam-add`, `make steam-remove` | Das native Paket auf Steam Deck oder Windows als Steam-fremdes Spiel hinzufügen bzw. nur die Verknüpfung entfernen |
| `make linux`, `make launcher-package` | Linux-Spielpaket bzw. Steam-Deck-Launcher mit Installer für x86-64 bauen |
| `make web`, `make serve-web` | Browserexport nach `build/godot/` bzw. lokale Vorschau |
| `make site`, `make serve-site` | Website mit Spiel und Quell-ZIP in `build/pages/` vorbereiten bzw. lokal anzeigen |
| `make desktop` | Release-ZIPs für Linux/Steam Deck (x86-64), Windows (x86-64) und macOS (Intel/Apple Silicon) |
| `make assets` | Die [Spielmedien](raeume.md#r-05-raumgrafik-und-musik) mit Python, Pillow und FFmpeg aus den Generatoren neu erzeugen. |

[run-godot.sh](../tools/run-godot.sh) nutzt eine explizite Binärdatei per `GODOT`/`GODOT_BIN`, eine lokale Godot-Installation oder das Steam-Deck-Flatpak. Exporte brauchen zur Engine-Version passende Templates. Der [Web-Export](../game/export_presets.cfg) ist ohne Threads konfiguriert und braucht einen Browser mit WebAssembly und WebGL 2.

Steam muss beim Hinzufügen und Entfernen geschlossen sein. Die Verknüpfung zeigt auf das unter `build/steam/` entpackte Paket und startet es mit `-- --fullscreen --sound`. Wiederholtes Hinzufügen aktualisiert den Build ohne doppelten Eintrag. Entfernen lässt Paket und Spielstände unverändert.

Der [Publish-Workflow](../.github/workflows/publish.yml) prüft Pull Requests und baut Release-Artefakte. Der geprüfte Web-Build von `master` steht im Projektstamm. Ein Pull Request aus demselben Repository kann direkt auf den Standardbranch zielen oder auf den Branch eines weiteren offenen PRs, dessen Kette zum Standardbranch führt. Unter `/pr/<Nummer>/` stehen die geprüfte Web-Vorschau, das passende Quellarchiv und der Deck-Installer. `playtests.json` verweist auf die geprüften Linux-Pakete verfügbarer PRs. Schließen oder Verlassen dieser Kette entfernt die Online-Vorschau. Der Branch `pages-state` hält die geprüften Archive für die gemeinsame Veröffentlichung. Die GitHub-Umgebung `github-pages` benötigt die Branchregeln `master` und `refs/pull/*/merge`. Ein Versions-Tag `vMAJOR.MINOR.PATCH` stößt die Desktop-Pakete und einen GitHub-Release mit Launcher-ZIP an. Der Tag muss mit der in `game/project.godot` gesetzten und im Pausenmenü angezeigten Versionsnummer übereinstimmen. Die CI startet das Linux-Spielpaket für native PR-Vorschauen und Releases headless.

Das [Papierflieger-Icon](../game/art/icon.png) ist das Godot-Projekticon. Der Web-Export erzeugt daraus das Favicon und das Apple-Touch-Icon für die Spielseite und die vorgeschaltete Website. Windows und macOS übernehmen es als App-Icon. Unter Linux dient es als Fenstericon und liegt zusätzlich als `after-class.png` im ZIP für Steam- oder Desktop-Verknüpfungen.

## T-04 Tests

- `make test` startet einen Headless-Durchlauf. Der Testtreiber geht die konfigurierte Raumliste durch und wechselt von Raum zu Raum zwischen Tastatur, Touch und Gamepad.
- `make test-matrix` startet je Eingabemethode einen Durchlauf durch alle konfigurierten Räume. Bei 15 Räumen ergibt das 45 Kombinationen. Der Treiber sendet normale Eingaben und prüft unter anderem Medien, Pause, Touch-Sichtbarkeit, Bewegung beim Springen, mindestens zwei Angriffsarten und verdiente Stempel. Spielerspeicher werden im QA-Modus nicht gelesen oder geschrieben.
- `python3 tests/test-pages-snapshots.py` prüft das Zusammensetzen von Stammseite und mehreren PR-Vorschauen, das Aufräumen geschlossener PRs und verspätet eintreffende Builds.
- `make test-pages` prüft die aufgebaute Site per HTTP unter `/school-game/`, einschließlich WebAssembly-Laufzeit, Spielpaket und Quell-ZIP.
- `make test-web-audio` startet denselben Web-Export mit Playwright in Chromium. Der Test zählt die Wiedergabestarts der Flurmusik nach einer ersten Geste und prüft, dass sie nicht ohne Zustandswechsel neu startet. Er prüft auch Pause, Fortsetzen und Ton aus/an.
- `make test-web-touch` prüft den Export in Chromium im Hoch- und Querformat. Der Test drückt mit zwei Fingern neben die Tastenmitte und kontrolliert unter anderem, dass das Loslassen von Springen die Bewegung nicht beendet.
- `make test-steam` prüft das Entpacken sowie das Hinzufügen, Aktualisieren und Entfernen von Verknüpfungen mit einem temporären Steam-Profil.
- `make test-launcher` prüft Installation, Quellenwechsel, Release- und PR-Pakete, abgebrochene Downloads, Offline-Start und Übergabe an das native Spiel mit temporären Daten.
- Für Änderungen an Bedienung, Ton oder Darstellung ergänzt ein manueller Test im Desktop- oder Browser-Build die Headless-Prüfungen. Für Touch und Gamepad gehört dazu ein Lauf mit dem betreffenden Eingabegerät.

Die Kampagnentests verwenden isolierte Spielstände, damit Neustart, Abbruch, Schließen und Wiederöffnen des Fortschrittsberichts sowie die Übernahme älterer Stempel gezielt geprüft werden können.

Testquellen sind [playthrough.gd](../game/qa/playthrough.gd), [run-godot-test.sh](../tests/run-godot-test.sh) und [test-pages.py](../tests/test-pages.py).

## T-05 Nativer Steam-Deck-Launcher

Die Steam-Verknüpfung **After Class Playtests** startet eine native Godot-Oberfläche. Einmalig installiert, erlaubt sie das Herunterladen, Aktualisieren und Spielen im Gaming Mode über Controller oder Touchscreen. Der Launcher zeigt den letzten veröffentlichten Release-Tag sowie verfügbare native PR-Builds mit Commit-Kürzel. Ein Merge allein löst kein Update des Release-Eintrags aus. Die [Umstiegsanleitung](../docs/steam-deck-launcher.md) beschreibt die Einrichtung neben der bisherigen Steam-Verknüpfung.

- Die Standardquelle für eine frische Installation ist das Repository, das das Launcher-Paket gebaut hat. Repository und optionale HTTPS-Adresse des Vorschauindexes sind im Launcher änderbar. Beide Kanäle folgen der gewählten Quelle.
- Der Launcher prüft das Linux-Paket gegen die SHA-256-Prüfsumme und aktiviert es erst nach vollständiger Installation. Bei einem abgebrochenen Update bleibt die vorherige Installation spielbar. Ein bereits installiertes Spiel kann auch offline oder nach dem Schließen seines PRs gestartet werden.
- Der offizielle Release liest denselben lokalen Spielstand wie die bisherige native Installation. Andere Repositories und die einzelnen PR-Nummern haben getrennte Spielstände. Verschiedene Commits desselben PRs teilen sich den Fortschritt.

Niederlage und Rückkehr zum Kontrollpunkt haben jeweils einen eigenen Klang.
