<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Art/logo-dark.svg">
    <img src="Art/logo-light.svg" width="96" height="96" alt="Moyu">
  </picture>
</p>
<h1 align="center">Moyu · Vocabulary for Mac and iPhone</h1>
<p align="center"><a href="README.md">简体中文</a> · <strong>English</strong></p>
<p align="center">Review three words from the Mac menu bar or practice with flashcards on iPhone.<br>
12 offline decks · Spaced repetition · No account required</p>
<p align="center">
  <a href="https://github.com/xcouturecc/Moyu/releases/download/v1.5.3/Moyu-1.5.3.dmg"><strong>Get macOS 1.5.3</strong></a> ·
  <a href="https://github.com/xcouturecc/Moyu/releases/download/ios-v1.0.3/Moyu-iOS-1.0.3-unsigned.ipa"><strong>iOS 1.0.3 standard IPA</strong></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/dark.png">
    <img src="docs/screenshots/light.png" width="74%" alt="Today's practice and progress on Mac">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/ios/dark.png">
    <img src="docs/screenshots/ios/light.png" width="24%" alt="Today's practice and due words on iPhone">
  </picture>
</p>

## Installation

| Platform | Requirements | Get Moyu |
| --- | --- | --- |
| macOS | macOS 14+, Apple Silicon or Intel | [Release DMG](https://github.com/xcouturecc/Moyu/releases/download/v1.5.3/Moyu-1.5.3.dmg) · [Release notes](RELEASE.md) |
| iPhone | iOS 17+, native Liquid Glass on iOS 26+ | [Standard IPA](https://github.com/xcouturecc/Moyu/releases/download/ios-v1.0.3/Moyu-iOS-1.0.3-unsigned.ipa) · [Widget IPA](https://github.com/xcouturecc/Moyu/releases/download/ios-v1.0.3/Moyu-iOS-1.0.3-widget-unsigned.ipa) · [Release notes](https://github.com/xcouturecc/Moyu/releases/tag/ios-v1.0.3) · [iOS source](https://github.com/xcouturecc/Moyu/tree/main/iOS) |

**Mac** — Open the DMG and drag Moyu into Applications. The app is ad hoc signed and has not been notarized by Apple. macOS may block the first launch.

**iPhone** — Download the unsigned IPA directly from GitHub Releases. Import it into your own signing tool without unzipping it, then sign and install it. The matching SHA-256 file is available on the release page.

The interface is in Simplified Chinese. Progress stays on each device without automatic sync. Before re-signing or uninstalling, export your progress from 我的 and save it outside the app folder.

## What's new · Mac 1.5.3 and iPhone 1.0.3

- Drag practice cards to reorder them. Search the active deck with ⌘F on Mac or 词库 → 本书查词 on iPhone. Filter by learning status and check the seven-day forecast in 足迹.
- iPhone adds spelling, dictation, optional daily reminders and Shortcuts. The regular IPA needs a single signature. The widget IPA requires signing the app and its extension.
- Import individual CSV, TSV, TXT or JSON decks. To move progress, export a full backup in 设置 on Mac or 我的 on iPhone and restore it on the other device. Restore replaces existing records. Export both devices first. iPhone keeps one recovery copy and Mac keeps prior records in the backup directory.

## iPhone · Review on the go

Start flashcards, a multiple-choice quiz, spelling or dictation in 今天. Pause and return to the same word later. Find mistakes and favorites in 词库 and check the past seven days in 足迹.

<p align="center">
  <img src="docs/screenshots/ios/light.png" width="36%" alt="iPhone in light mode">
  <img src="docs/screenshots/ios/dark.png" width="36%" alt="iPhone in dark mode">
</p>
<p align="center"><sub>iOS 1.0.3 · App screenshots · Light and dark modes</sub></p>

## Mac · Study between tasks

Click the menu bar fish, press Space to reveal the meaning, then press 1 for forgotten or 2 for remembered. Each batch includes up to three words. Due reviews come first, followed by new words within your daily allowance.

Press ⌃⌥M to show or hide the mini window. Choose 极简一行 to reveal meanings on hover and collapse the window when you move away.

<p align="center">
  <img src="docs/screenshots/menu.png" width="44%" alt="Menu bar practice">
  <img src="docs/screenshots/card.png" width="46%" alt="Mini flashcard">
</p>
<p align="center"><sub>Menu bar practice and mini flashcards · Mac screenshots use sample data</sub></p>

## Mac guide

<details>
<summary><strong>Getting started and keyboard shortcuts</strong></summary>

On first launch, choose a deck, daily goal and batch size or skip setup. Moyu skips the guide for existing profiles. Reopen it from 设置 → 重新查看入门引导.

<p align="center"><img src="docs/screenshots/welcome.png" width="510" alt="Moyu 1.5.1 welcome guide"></p>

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

</details>

<details>
<summary><strong>Menu bar, reminders and privacy</strong></summary>

- **Reminders** are off by default. Choose 5, 15, 30 or 60 minutes. When Moyu is in the background and a word is available, a six-second banner appears without taking keyboard focus.
- **Save selected text** in apps that support macOS Services. Select a word and choose Services → 收藏到 Moyu. Moyu checks the current deck first, then other local decks. Only matching entries are saved.
- **Privacy mode** hides the study window and pauses reminders and selection capture. Click the fish to exit. This is a temporary cover, not an access lock.
- **Updates** can be checked manually in Settings. Optional automatic checks run at launch and every 24 hours. Moyu downloads the new DMG from GitHub and verifies its SHA-256. Open the installer, quit Moyu and drag the app into Applications. No study history or selected text is sent to GitHub.
- Press ⌃⌥M to show or hide the study window. Change or disable the global shortcut in Settings. Launch at login is off by default.
- Select 极简一行 for a single line. Hover to reveal the meaning and move away to collapse it automatically. The mini window remembers its position and can dock in a corner.
- Resume the most recent session from Today or choose another unfinished session.

</details>

<details>
<summary><strong>Spelling, dictation and activity</strong></summary>

Choose 拼写练习 to spell from a definition or 听写练习 to type what you hear. Click Play or press ⌘R for system speech. Press Return to submit. Case and extra spaces are ignored. 不会 marks a mistake. Open 详情 after answering or revealing a card, or from favorites and mistakes.

足迹 covers the last 112 days in seven-day columns. Today is at the bottom right. Select a day to see its totals and accuracy. In 设置 choose intensive (1, 2, 4, 7, 14, 30 days), standard (1, 3, 7, 14, 30, 60) or relaxed (2, 5, 10, 20, 40, 90). Retry delays are 5, 10, 20 or 30 minutes. Changes leave existing due dates intact.

<p align="center"><img src="docs/screenshots/listen.png" width="320" alt="Dictation"></p>

![Review forecast, activity map and weekly totals](docs/screenshots/history.png)

</details>

<details>
<summary><strong>Deck management and import formats</strong></summary>

The 12 built-in decks cover CET-4, CET-6, the Chinese postgraduate entrance exam, IELTS, TOEFL, GRE, GMAT, SAT, TEM-4, TEM-8, Japanese kana and intermediate Standard Japanese. The vocabulary database comes from the original repository’s `moyu.db`. Third-party content belongs to its respective rights holders.

Search or import decks in 词库. Preview the first five entries and edit the name before importing. Use the … menu to export CSV or JSON, rename a custom deck or delete it. Deleting a deck removes its progress, mistakes and favorites while keeping historical study totals.

Import UTF-8 CSV, TSV, TXT or single-deck JSON exported by Moyu. Use files under 10 MB with at least four distinct words. The first occurrence wins. CSV supports an optional `word,meaning,phonetic,example,translation` header. Quote fields containing commas or newlines. TSV and TXT use tabs without a header. The last three columns are optional.

```tsv
glimpse	一瞥
drift	漂流
shore	海岸
tide	潮汐
```

</details>

<details>
<summary><strong>Local data and backups</strong></summary>

Moyu saves progress in `~/Library/Application Support/com.xcouturecc.moyu.mac/profile.json`. Export a full JSON backup from Settings to preserve decks and progress. Check the deck and study day counts before replacing the current profile. Import single-deck JSON in Library.

Use 设置 → 查看备份目录 to find local copies made before upgrading 1.0 or 1.1 data, deleting a deck or restoring a backup. Older builds cannot read 1.2 profiles. Keep the `before-upgrade-` copy for downgrades.

</details>

## Build from source

**macOS** — Install Xcode 16 or later and run `./build.sh` from the repository root. The script checks the decks and learning logic, then writes a universal app, a DMG and a SHA-256 checksum to `build/`. GitHub Actions builds on pushes and pull requests to main and publishes on version tags.

**iOS** — Open `iOS/Moyu.xcodeproj` in Xcode 26 or later, or run `./iOS/build.sh` from the repository root. The unsigned IPA and SHA-256 checksum are written to `build/ios/`.

<p align="center"><a href="https://github.com/xcouturecc/Moyu/tree/main/iOS">iOS source</a> ·
  <a href="LICENSE">License</a></p>
