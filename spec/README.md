# After Class – Spielspec

Diese Spec beschreibt den Stand des lokalen Projekts als Ausgangspunkt für die Weiterentwicklung. Sie ist auf Deutsch geschrieben. Namen, Eingabebelegungen und Texte aus dem Spiel sind so angegeben, wie sie im Projekt stehen. Die Spieloberfläche selbst ist derzeit überwiegend englisch.

| Datei | Inhalt |
| --- | --- |
| [Storyline](storyline.md) | Prämisse, Rolle der Spielfigur, Spielablauf und Abschluss |
| [Mechanik](mechanik.md) | Steuerung, Bewegung, Checkpoints, Kampf und Pause |
| [Räume](raeume.md) | Flur, Türen, Raumlayouts, Lehrkräfte, Angriffe und Medienstatus |
| [Technik](technik.md) | Godot-Aufbau, Zuständigkeiten, Speicherstand, Builds und Tests |

Die Kampagne führt in fester Reihenfolge durch 15 Räume auf sechs Stationen. Die ursprünglichen sechs Fächer liegen auf den ersten beiden Etagen. Raumkatalog, Freischaltungen, Eingaben und Speicherregeln gelten für denselben Godot-Build auf Desktop und im Browser.

## Änderungen direkt in der Spec vorgeben

1. Die erste Fassung in Git als gemeinsamen Ausgangspunkt festhalten. Danach das gewünschte Verhalten direkt im passenden Abschnitt ändern. Eine kurze, beobachtbare Erwartung dazuschreiben, wenn sie nicht aus dem Text hervorgeht. Die Kennungen wie `M-03` bleiben als Verweise stehen.
2. Den Agenten mit „Setze den aktuellen Diff in `spec/` um“ beauftragen. Sind die Spec-Änderungen bereits committet, den letzten Stand **vor** der gewünschten Änderung als Basis nennen.
3. Der Agent liest den Diff und den Kontext in den betroffenen Specs, setzt die fachlichen Änderungen im Projekt um und prüft das Ergebnis. Unveränderte Anforderungen und schon vorhandene offene Punkte sind kein neuer Auftrag. Reine Textkorrekturen ändern das Spiel nicht. Falls der Diff fachlich mehrdeutig ist, fragt der Agent gezielt nach.
4. Bei der Übergabe nennt der Agent die betroffenen Kennungen, die durchgeführten Prüfungen und Abweichungen. Die Spec behält das gewünschte Verhalten, auch wenn seine Umsetzung noch teilweise offen ist.

`git diff HEAD -- spec/` zeigt geänderte versionierte Dateien einschließlich vorgemerkter Änderungen. Für bereits committete Spec-Änderungen zeigt `git diff <basis> -- spec/` den Unterschied zur genannten Basis. Beide Befehle lassen neue, noch nicht von Git erfasste Dateien aus. Der Agent prüft deshalb zusätzlich `git status --short --untracked-files=all -- spec/` und liest solche Dateien direkt.

Ein möglicher Änderungswunsch in [M-03](mechanik.md#m-03-checkpoints) wäre „Beim Neustart am Arena-Checkpoint behält die Lehrkraft ihre verbleibenden Lebenspunkte.“ Daran ist erkennbar, welche Regel ersetzt wird und was nach einem Neustart zu prüfen ist.
