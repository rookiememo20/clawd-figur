# Clawd figure

English | [Deutsch](README.de.md)

A small pixel figure that sits on Claude's message box and shows what Claude is doing.

![Clawd sits on the message box, types, waves, cheers and falls asleep](example.gif)

*Recreated view. The real Claude window looks a little different.*

> Unofficial fan project, not by Anthropic. Clawd and Claude belong to Anthropic.

| What happens | What Clawd does |
|---|---|
| Nothing going on | blinks, then falls asleep after a while |
| Claude is working | types on a tiny laptop |
| Task done | cheers |
| Error | gets startled |
| Claude needs your permission | waves |
| Usage used up | is worn out and shakes his head |
| Session is being compacted | sucks everything up with a vacuum cleaner |

![Clawd in all eight poses](vorschau.gif)

## Costumes

![Five Clawds: Original, Math, Mechanic, Van Gogh and Code](kostueme.gif)

There are **Original**, **Math**, **Mechanic**, **Van Gogh** and **Code**. Clawd remembers your choice.

| Where | How to choose |
|---|---|
| Windows and Mac | **Costume** in Clawd's menu |
| Code tab | `/knolle math`, `/knolle mechanic`, `/knolle van gogh`, `/knolle code`, `/knolle original` |
| Chrome | click the extension's icon, then **Costume** |

<a id="herunterladen"></a>

## Download

- **Windows 10 and 11:** [Clawd-Windows.zip](downloads/Clawd-Windows.zip)
- **Mac** (macOS 13 or later, Apple silicon): [Clawd-Mac.zip](downloads/Clawd-Mac.zip)

On the linked page, click the download icon at the top right. Each ZIP file has a `README.txt` with all the steps. Clawd speaks German on devices set to German and English everywhere else.

The programs are not signed with Apple or Microsoft, so your system warns you at the first start. If you prefer, you can build them from the source yourself. On the Mac, the app needs permission under **Accessibility**, because it has to read the buttons in the Claude window. From version 0.6.1 on, the Mac app always carries the same signature, so it keeps this permission across updates. Coming from an older version, remove Clawd-Figur there with "−" once and add it again.

### Updates

Choose **Check for updates** in Clawd's menu, or in the extension's window in Chrome. On Windows he can update himself right away. On the Mac and in Chrome he opens this page. Versions before 0.5.0 (Chrome: before 0.4.0) do not have this button yet and must be replaced by hand once.

## Code tab only (mod for Claude Code)

In a terminal session of Claude Code:

```
/plugin install knolle --marketplace rookiememo20/clawd-figur
```

Or from your shell:

```
claude plugin install knolle --marketplace rookiememo20/clawd-figur
```

In the Claude app: click **+** beside the message box, then **Plugins**, **Add marketplace** with `rookiememo20/clawd-figur`, then **Add plugin**.

Commands: `/knolle`, `/knolle demo`, `/knolle hide` and the costumes above

## claude.ai in Chrome

1. Download the Windows or Mac ZIP file above and extract it.
2. Open `chrome://extensions` and turn on developer mode.
3. Choose **Load unpacked** and select the folder `Chrome-Erweiterung`.

## What the figure reads

The programs and the Chrome extension look for buttons, the message box and error messages, and compare the visible text with fixed notices of the app. They store none of it and send nothing. They go online only when you click **Check for updates**: then they ask GitHub for the latest version. Only your choice of costume and whether Clawd is shown are stored.

## Folders

| Folder | Content |
|---|---|
| `code-mod` | mod for Claude Code |
| `mac` | Mac app (Swift), build with `sh build.sh` |
| `windows` | Windows app (C#), build with `dotnet build -c Release` |
| `chrome` | Chrome extension |
| `downloads` | finished packages |
