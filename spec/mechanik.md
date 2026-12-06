# Mechanik

Zeitangaben sind Sekunden, Weg und Geschwindigkeit beziehen sich auf Pixel der logischen Spielansicht. Die Spielphysik läuft mit 60 Ticks pro Sekunde.

## M-01 Eingaben

| Aktion | Tastatur | Gamepad | Touch |
| --- | --- | --- | --- |
| Im Flur gehen | Pfeile oder WASD | Linker Stick oder Steuerkreuz | Vier Richtungstasten |
| Tür in Reichweite betreten | Leertaste, Z, Enter, X oder J | A oder X (Xbox-Belegung) | `ENTER` oder Tür direkt antippen |
| Im Klassenzimmer laufen | Links/Rechts oder A/D | Linker Stick oder Steuerkreuz | Links/Rechts halten |
| Springen | Leertaste oder Z | A | `JUMP` |
| Papierflieger werfen | X, J oder Enter | X | `THROW` |
| Pause öffnen oder schließen | Esc oder P | Start/Menu | Pausensymbol oben rechts |
| Pausenmenü bedienen | Hoch/Runter, mit Leertaste, Z oder Enter bestätigen | Stick/Steuerkreuz, mit A bestätigen | Menüzeile antippen |
| Ton umschalten | M | Y | Pausenmenü |
| Touch-Overlay umschalten | T | Pausenmenü | Pausenmenü |
| Vollbild umschalten | F | Pausenmenü mit Web-Einschränkung | Pausenmenü |

Das Touch-Overlay startet im Modus `Auto` und wird durch die erste Berührung sichtbar (`On`). Ein Gerätewechsel blendet es nicht wieder aus. `Off` deaktiviert das Overlay, aber nicht das Antippen von Türen und Menüoptionen. Der Ein-/Aus-Schalter wird gespeichert, die erkannte Berührung nicht. Mehrere Finger werden getrennt verarbeitet. Wer eine Richtung hält und die Sprungtaste mit dem zweiten Finger loslässt, läuft weiter.

## M-02 Bewegung und Springen

- Im Flur bewegt sich die Figur frei auf der Bodenfläche mit maximal 220 px/s. Diagonales Gehen erhöht das Tempo nicht. Türwahl, Bewegungsgrenzen und Rückkehrposition stehen in [Räume](raeume.md#r-01-schulflur).
- Im Unterricht läuft die Figur nach links oder rechts mit bis zu 280 px/s. Die Sprunggeschwindigkeit beginnt bei −490 px/s. Loslassen während des Aufstiegs begrenzt sie auf −220 px/s und verkürzt den Sprung. Die Fallbeschleunigung beträgt 1270 px/s², die maximale Fallgeschwindigkeit 800 px/s.
- Ein Sprungbefehl wird bis zu 0,14 s vor dem Bodenkontakt vorgemerkt. Ein Sprung ist noch bis zu 0,11 s nach dem Verlassen einer Plattform möglich.

## M-03 Checkpoints

- Beim Betreten startet die Figur am Raumstart mit 3 Lebenspunkten. Die Arena ist noch nicht aktiv. Der mittlere Checkpoint wird gesetzt, sobald die Figur am Boden mehr als 30 px hinter dem Anfang der vorgesehenen Plattform steht. Für die Arena liegt diese Schwelle bei 32 px. Das Erreichen der Arena setzt den Arena-Checkpoint und aktiviert die Lehrkraft.
- Ein Sturz unter die Spielfläche (`y > 580`) oder der Verlust aller Lebenspunkte setzt die Figur am letzten Checkpoint mit 3 Lebenspunkten und 1 s Unverwundbarkeit zurück. Alle laufenden Projektile verschwinden.
- In der Arena erhält beim Neustart auch die Lehrkraft wieder ihre vollen 6 Lebenspunkte. Die laufende Angriffsankündigung wird verworfen. Die Folge der Angriffstypen fängt dabei nicht grundsätzlich von vorne an.
- Beim Verlassen des Raums gehen Checkpoint und laufender Kampf verloren. Ein erneuter Eintritt startet den Raum neu. Verdiente Stempel bleiben gespeichert.

## M-04 Kampf

- Papierflieger fliegen waagerecht mit 535 px/s in Blickrichtung. Gedrückthalten wirft automatisch nach, frühestens alle 0,27 s. Ein Treffer zieht der Lehrkraft 1 Lebenspunkt ab. Treffer zählen erst in der aktiven Arena.
- Die Lehrkraft hat 6 Lebenspunkte und bleibt am konfigurierten Standort. Sie wiederholt drei Angriffstypen in fester Reihenfolge. Eine Ankündigung dauert 0,65 s. Das Intervall zwischen den Ankündigungen und die Flugparameter hängen vom Fach ab.

| Reihenfolge | Muster | Verhalten |
| --- | --- | --- |
| 1 | Salve | Drei Schüsse, die beim Abfeuern zur aktuellen Spielerposition in leicht unterschiedlichen Winkeln zielen. |
| 2 | Fallangriff | Drei Projektile fallen um die X-Position, die bei der Ankündigung erfasst wurde. Bodenmarkierungen zeigen die Fallzone. Seitwärtsdrift ist je nach Raum möglich. |
| 3 | Bodenangriff | Zwei versetzte Projektile laufen bodennah in Richtung der Figur. Je nach Raum hüpfen sie. |

- Gegnerische Treffer ziehen der Spielfigur 1 Lebenspunkt ab. Danach ist sie 1,15 s unverwundbar und blinkt.
- Bei 0 Lebenspunkten der Lehrkraft werden alle Projektile entfernt und der Stempel sofort gespeichert. Nach 1,2 s kehrt das Spiel in den Flur zurück und zeigt bei vollständigem Satz den Abschluss. Während der kurzen Bestätigung gibt es keine weiteren Kampfaktionen.

## M-05 Pause, Anzeigen und Rückmeldung

- Pause stoppt das Fortschreiten der Szenerie und des Kampfes. Bei Fokusverlust pausiert das Spiel im Klassenzimmer automatisch. Im Pausenmenü sind Fortsetzen, Ton, Touch und Vollbild verfügbar. Im Klassenzimmer gibt es zusätzlich die Rückkehr zum Flur. Auf Desktop ist `Quit game` im Flur und im Klassenzimmer verfügbar.
- Das HUD zeigt im Flur das Verhältnis von gesammelten zu konfigurierten Stempeln und einen Hinweis zur nächstgelegenen Tür. Im Klassenzimmer zeigt es Fach und Lebenspunkte, in der Arena zusätzlich den Namen und die Lebensleiste der Lehrkraft.
- Kurze Meldungen begleiten Eintritt, Checkpoint, Arena und Stempel. Es gibt getrennte Musik für Flur und Fächer sowie Klangeffekte für Ereignisse. Browser-Ton benötigt zunächst eine Tastatur-, Maus- oder Touch-Geste. Ein Gamepad-Knopf allein aktiviert ihn nicht.
- Vollbild im Browser braucht beim Einschalten eine geeignete Geste. `F`, ein Klick oder ein Antippen funktioniert. Wählt man Vollbild nur per Gamepad aus, zeigt das Spiel den Hinweis auf die nötige Geste.

Die Eingabebelegung steht in [project.godot](../game/project.godot), die Regeln für Sprung und Treffer in [student.gd](../game/classroom/student.gd), [teacher.gd](../game/classroom/teacher.gd) und [classroom.gd](../game/classroom/classroom.gd).
