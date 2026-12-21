<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Art/logo-dark.svg">
    <img src="Art/logo-light.svg" width="96" height="96" alt="Moyu">
  </picture>
</p>
<h1 align="center">Moyu · Vocabulary for macOS</h1>
<p align="center"><a href="README.md">简体中文</a> · <strong>English</strong></p>

Moyu is a native, offline vocabulary trainer for macOS. Click the fish in the menu bar to practice three words in a spare minute. Press Esc to pause and pick up where you left off later.

[Download the latest release](https://github.com/xcouturecc/Moyu/releases/latest) · [Release notes](RELEASE.md) · [License](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/dark.png">
  <img src="docs/screenshots/light.png" width="100%" alt="Moyu Today with due reviews, practice modes and daily progress">
</picture>

## Installation

Moyu runs on macOS 14 or later, on both Apple Silicon and Intel Macs. Open the release’s `.dmg` file and drag Moyu into Applications. The app is ad hoc signed and has not been notarized by Apple, so macOS may block the first launch.

## Screenshots

Review flashcards or take dictation in the mini window, then explore 16 weeks of activity. These screenshots show Moyu 1.3 running on macOS with sample progress.

<p align="center">
  <img src="docs/screenshots/card.png" width="48%" alt="Mini flashcard with a bilingual example">
  <img src="docs/screenshots/listen.png" width="48%" alt="Dictation in the mini window">
</p>

![Activity map and weekly totals](docs/screenshots/history.png)

## Start learning

On first launch, choose a deck, daily goal and batch size or skip setup. Moyu skips the guide for existing profiles. Reopen it from 设置 → 重新查看入门引导.

<p align="center"><img src="docs/screenshots/welcome.png" width="510" alt="Moyu 1.5.1 welcome guide"></p>

The app interface is in Simplified Chinese.

1. Choose a deck in 词库 (Library). Set a daily new-word goal in 设置 (Settings). The goal applies across all decks.
2. Open 今天 (Today) and choose a batch size of 3, 5 or 10 in Settings. Due reviews come first. You can also start a short session or a multiple-choice quiz.
3. Recall the meaning, then press Space to reveal the definition and example. Click the speaker to hear the word. Press ⇧⌘M for the mini window. Settings lets you adjust its opacity and keep it on top.

Due mistakes come first. Correct answers during early practice count toward accuracy without postponing the next review. Missed words go into the mistakes list and become due again after 10 minutes by default. On the standard schedule, consecutive correct answers extend the review interval to 1, 3, 7, 14, 30 and 60 days. You can keep practicing after reaching your goal. New words from extra practice count toward the daily total. You can search and practice both mistakes and favorites.

| Action | Shortcut |
|---|---|
| Reveal meaning | Space |
| Forgot / Remembered | 1 / 2 |
| Choose an answer | 1–4 |
| Pause | Esc |
| Toggle mini window | ⇧⌘M |
| Hide Moyu | ⌘H |
| Quit | ⌘Q |

## Spelling, dictation and review schedules

Choose 拼写练习 to spell from a definition or 听写练习 to type what you hear. Click Play or press ⌘R for system speech. Press Return to submit. Case and extra spaces are ignored. 不会 marks a mistake. Open 详情 after answering or revealing a card, or from favorites and mistakes.

足迹 covers the last 112 days in seven-day columns. Today is at the bottom right. Select a day to see its totals and accuracy. In 设置 choose intensive (1, 2, 4, 7, 14, 30 days), standard (1, 3, 7, 14, 30, 60) or relaxed (2, 5, 10, 20, 40, 90). Retry delays are 5, 10, 20 or 30 minutes. Changes leave existing due dates intact.

## Study between tasks

<p align="center"><img src="docs/screenshots/menu.png" width="326" alt="Moyu 1.5.1 menu bar flashcard"></p>

Click the menu bar fish, press Space to reveal the meaning, then press 1 for forgotten or 2 for remembered. Each batch includes up to three words. Due reviews come first, followed by new words within your daily allowance.

- **Reminders** are off by default. Choose 5, 15, 30 or 60 minutes. When Moyu is in the background and a word is available, a six-second banner appears without taking keyboard focus.
- **Save selected text** in apps that support macOS Services. Select a word and choose Services → 收藏到 Moyu. Moyu checks the current deck first, then other local decks. Only matching entries are saved.
- **Privacy mode** hides the study window and pauses reminders and selection capture. Click the fish to exit. This is a temporary cover, not an access lock.
- **Updates** can be checked manually in Settings. Optional automatic checks run at launch and every 24 hours. Moyu downloads the new DMG from GitHub and verifies its SHA-256. Open the installer, quit Moyu and drag the app into Applications. No study history or selected text is sent to GitHub.


- Press ⌃⌥M to show or hide the study window. Change or disable the global shortcut in Settings. Launch at login is off by default.
- Start up to three words from the menu bar. Due words take priority and unanswered words in paused sessions are excluded.
- Select 极简一行 for a single line. Hover to reveal the meaning and move away to collapse it automatically. The mini window remembers its position and can dock in a corner.
- Resume the most recent session from Today or choose another unfinished session.

## Decks and imports

The 12 built-in decks cover CET-4, CET-6, the Chinese postgraduate entrance exam, IELTS, TOEFL, GRE, GMAT, SAT, TEM-4, TEM-8, Japanese kana and intermediate Standard Japanese. The vocabulary database comes from the original repository’s `moyu.db`. Third-party content belongs to its respective rights holders.

Search or import decks in 词库. Preview the first five entries and edit the name before importing. Use the … menu to export CSV or JSON, rename a custom deck or delete it. Deleting a deck removes its progress, mistakes and favorites while keeping historical study totals.

Import UTF-8 CSV, TSV, TXT or single-deck JSON exported by Moyu. Use files under 10 MB with at least four distinct words. The first occurrence wins. CSV supports an optional `word,meaning,phonetic,example,translation` header. Quote fields containing commas or newlines. TSV and TXT use tabs without a header. The last three columns are optional.

```tsv
glimpse	一瞥
drift	漂流
shore	海岸
tide	潮汐
```

## Local data and backups

Moyu saves progress in `~/Library/Application Support/com.xcouturecc.moyu.mac/profile.json`. Export a full JSON backup from Settings to preserve decks and progress. Check the deck and study day counts before replacing the current profile. Import single-deck JSON in Library.

Use 设置 → 查看备份目录 to find local copies made before upgrading 1.0 or 1.1 data, deleting a deck or restoring a backup. Older builds cannot read 1.2 profiles. Keep the `before-upgrade-` copy for downgrades.

## Build from source

Install Xcode 16 or later and run `./build.sh` from the repository root. The script checks the decks and learning logic, then writes a universal app, a DMG and a SHA-256 checksum to `build/`. GitHub Actions builds on pushes and pull requests to main and publishes on version tags.
