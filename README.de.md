# Clawd-Figur

[English](README.md) | Deutsch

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

## Kostüme

![Fünf Clawds: Original, Mathe, Mechanik, Van Gogh und Code](kostueme.gif)

Es gibt **Original**, **Mathe**, **Mechanik**, **Van Gogh** und **Code**. Clawd merkt sich die Auswahl.

| Wo | So wählst du aus |
|---|---|
| Windows und Mac | im Menü von Clawd unter **Kostüm** |
| Code-Tab | `/knolle mathe`, `/knolle mechanik`, `/knolle van gogh`, `/knolle code`, `/knolle original` |
| Chrome | auf das Symbol der Erweiterung klicken, dann **Kostüm** |

## Herunterladen

- **Windows 10 und 11:** [Clawd-Windows.zip](downloads/Clawd-Windows.zip)
- **Mac** (macOS 13 oder neuer, Apple-Chip): [Clawd-Mac.zip](downloads/Clawd-Mac.zip)

Auf der verlinkten Seite oben rechts auf das Download-Symbol klicken. In jeder ZIP-Datei liegt eine `LIESMICH.txt` mit allen Schritten. Die Texte von Clawd sind auf Deutsch, wenn dein Gerät auf Deutsch eingestellt ist, sonst auf Englisch.

Die Programme sind nicht bei Apple oder Microsoft signiert, deshalb warnt das System beim ersten Start. Wer das nicht möchte, kann sie aus dem Quelltext selbst bauen. Auf dem Mac braucht das Programm die Freigabe unter „Bedienungshilfen“, weil es die Knöpfe im Claude-Fenster lesen muss. Ab Version 0.6.1 trägt die Mac-App immer dieselbe Unterschrift und behält die Freigabe bei Updates. Wer von einer älteren Version kommt, entfernt Clawd-Figur dort einmal mit „−“ und fügt es neu hinzu.

### Updates

Im Menü von Clawd **Nach Update suchen** wählen, in Chrome im Fenster der Erweiterung. Unter Windows kann er sich gleich selbst aktualisieren. Auf dem Mac und in Chrome öffnet er diese Seite. Versionen vor 0.5.0 (Chrome: vor 0.4.0) haben den Knopf noch nicht und müssen einmal von Hand ersetzt werden.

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

Befehle: `/knolle`, `/knolle demo`, `/knolle weg` und die Kostüme von oben. Deutsche Befehle beantwortet Clawd auf Deutsch, alle anderen auf Englisch.

## claude.ai in Chrome

1. `chrome://extensions` öffnen und den Entwicklermodus einschalten.
2. **Entpackte Erweiterung laden** wählen und den Ordner `chrome` auswählen.

## Was die Figur liest

Die Programme und die Chrome-Erweiterung suchen nach Knöpfen, dem Eingabefeld und Fehlermeldungen und vergleichen den sichtbaren Text mit festen Hinweisen der App. Sie speichern davon nichts und senden nichts. Ins Internet gehen sie nur beim Klick auf **Nach Update suchen**: Dann fragen sie bei GitHub nach der neuesten Version. Gespeichert wird nur die Auswahl des Kostüms und ob Clawd zu sehen ist.

## Ordner

| Ordner | Inhalt |
|---|---|
| `code-mod` | Mod für Claude Code |
| `mac` | Mac-Programm (Swift), bauen mit `sh build.sh` |
| `windows` | Windows-Programm (C#), bauen mit `dotnet build -c Release` |
| `chrome` | Chrome-Erweiterung |
| `downloads` | fertige Pakete |
