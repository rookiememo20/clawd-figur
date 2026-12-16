# Clawd-Figur

Eine kleine Pixel-Figur, die auf dem Eingabefeld von Claude sitzt und zeigt, was Claude gerade macht.

![Clawd sitzt auf dem Eingabefeld, tippt, winkt, jubelt und schläft ein](beispiel.gif)

*Nachgestellte Ansicht, das echte Claude-Fenster sieht etwas anders aus.*

> Inoffizielles Fan-Projekt, nicht von Anthropic. Clawd und Claude gehören Anthropic.

| Was passiert | Was Clawd macht |
|---|---|
| Nichts los | blinzelt und schläft nach einer Weile ein |
| Claude arbeitet | tippt auf einem Mini-Laptop |
| Aufgabe fertig | jubelt |
| Fehler | erschrickt |
| Claude braucht deine Erlaubnis | winkt |
| Nutzung aufgebraucht | ist erschöpft und schüttelt den Kopf |
| Sitzung wird komprimiert | saugt alles mit einem Staubsauger auf |

![Clawd in allen acht Posen](vorschau.gif)

## Herunterladen

- **Windows 10 und 11:** [Clawd-Windows.zip](downloads/Clawd-Windows.zip)
- **Mac** (macOS 13 oder neuer, Apple-Chip): [Clawd-Mac.zip](downloads/Clawd-Mac.zip)

Auf der verlinkten Seite oben rechts auf das Download-Symbol klicken. In jeder ZIP-Datei liegt eine `LIESMICH.txt` mit allen Schritten.

Die Programme sind nicht bei Apple oder Microsoft signiert, deshalb warnt das System beim ersten Start. Wer das nicht möchte, kann sie aus dem Quelltext selbst bauen. Auf dem Mac braucht das Programm die Freigabe unter „Bedienungshilfen“, weil es die Knöpfe im Claude-Fenster lesen muss.

## Nur der Code-Tab (Mod für Claude Code)

In einer Terminal-Sitzung von Claude Code:

```
/plugin install knolle --marketplace rookiememo20/clawd-figur
```

Oder aus der Shell:

```
claude plugin install knolle --marketplace rookiememo20/clawd-figur
```

In der Claude-App: neben dem Eingabefeld auf **+** klicken, dann **Plugins**, **Add marketplace** mit `rookiememo20/clawd-figur`, danach **Add plugin**.

Befehle: `/knolle`, `/knolle demo`, `/knolle weg`

Wer unter Windows auch das Programm nutzt, installiert die Mod besser mit `Code-Mod installieren.cmd` aus der ZIP-Datei. Sonst erkennt das Programm die Mod nicht, und im Code-Tab stehen zwei Clawds.

## claude.ai in Chrome

1. `chrome://extensions` öffnen und den Entwicklermodus einschalten.
2. **Entpackte Erweiterung laden** wählen und den Ordner `chrome` auswählen.

## Was die Figur liest

Die Programme und die Chrome-Erweiterung suchen nach Knöpfen, dem Eingabefeld und Fehlermeldungen und vergleichen den sichtbaren Text mit festen Hinweisen der App. Sie speichern davon nichts und senden nichts.

## Ordner

| Ordner | Inhalt |
|---|---|
| `code-mod` | Mod für Claude Code |
| `mac` | Mac-Programm (Swift), bauen mit `sh build.sh` |
| `windows` | Windows-Programm (C#), bauen mit `dotnet build -c Release` |
| `chrome` | Chrome-Erweiterung |
| `downloads` | fertige Pakete |
