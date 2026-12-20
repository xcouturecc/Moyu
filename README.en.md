<p align="center"><img src="Art/Moyu.png" width="96" alt="Moyu"></p>
<h1 align="center">Moyu · Vocabulary for macOS</h1>
<p align="center"><a href="README.md">简体中文</a> · <strong>English</strong></p>

Moyu is a native, offline vocabulary trainer for macOS. Click the fish in the menu bar to practice three words in a spare minute. Press Esc to pause and pick up where you left off later.

[Download the latest release](https://github.com/xcouturecc/Moyu/releases/latest) · [Release notes in Chinese](RELEASE.md) · [License](LICENSE)

## Installation

Moyu runs on macOS 14 or later, on both Apple Silicon and Intel Macs. Open the release’s `.dmg` file and drag Moyu into Applications. The app is ad hoc signed and has not been notarized by Apple, so macOS may block the first launch.

## Start learning

The app interface is in Simplified Chinese.

1. Choose a deck in 词库 (Library). Set a daily new-word goal in 设置 (Settings). The goal applies across all decks.
2. Open 今天 (Today) and choose a batch size of 3, 5 or 10 in Settings. Due reviews come first. You can also start a short session or a multiple-choice quiz.
3. Recall the meaning, then press Space to reveal the definition and example. Click the speaker to hear the word. Press ⇧⌘M for the mini window. Settings lets you adjust its opacity and keep it on top.

Missed words go into the mistakes list and become due again after 10 minutes. Consecutive correct answers extend the review interval to 1, 3, 7, 14, 30 and 60 days. You can keep practicing after reaching your goal. New words from extra practice count toward the daily total. You can search and practice both mistakes and favorites.

| Action | Shortcut |
|---|---|
| Reveal meaning | Space |
| Forgot / Remembered | 1 / 2 |
| Choose an answer | 1–4 |
| Pause | Esc |
| Toggle mini window | ⇧⌘M |
| Hide Moyu | ⌘H |
| Quit | ⌘Q |

## Study between tasks

- Press ⌃⌥M to show or hide the study window. Change or disable the global shortcut in Settings. Launch at login is off by default.
- Start up to three words from the menu bar. Due words take priority and unanswered words in paused sessions are excluded.
- Select 极简一行 for a single line. Hover to reveal the meaning and move away to collapse it automatically. The mini window remembers its position and can dock in a corner.
- Resume the most recent session from Today or choose another unfinished session.

## Decks and imports

The 12 built-in decks cover CET-4, CET-6, the Chinese postgraduate entrance exam, IELTS, TOEFL, GRE, GMAT, SAT, TEM-4, TEM-8, Japanese kana and intermediate Standard Japanese. The vocabulary database comes from the original repository’s `moyu.db`. Third-party content belongs to its respective rights holders.

Import a UTF-8 `.tsv` or `.txt` file in 词库. The filename becomes the deck name. Use a file smaller than 10 MB with at least four distinct entries. Separate fields with tabs in this order — word, Chinese meaning, pronunciation, example sentence and translation. Omit the header. The last three fields are optional.

```tsv
glimpse	一瞥
drift	漂流
shore	海岸
tide	潮汐
```

## Local data and backups

Moyu saves progress in `~/Library/Application Support/com.xcouturecc.moyu.mac/profile.json`. Export a JSON backup from 设置 to keep your custom decks and progress together. Before restoring, Moyu saves a copy of your current data in the same directory. Data from the previous release series is not migrated automatically.

## Build from source

Install Xcode 16 or later and run `./build.sh` from the repository root. The script checks the decks and learning logic, then writes a universal app, a DMG and a SHA-256 checksum to `build/`. GitHub Actions builds on pushes and pull requests to main and publishes on version tags.
