<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Art/logo-dark.svg">
    <img src="Art/logo-light.svg" width="96" height="96" alt="Moyu">
  </picture>
</p>
<h1 align="center">Moyu · 摸鱼背单词</h1>
<p align="center"><strong>简体中文</strong> · <a href="README.en.md">English</a></p>
<p align="center">Mac 菜单栏练 3 个词，iPhone 闪卡随手复习。<br>
12 本离线词书 · 间隔复习 · 无需账号</p>
<p align="center">
  <a href="https://github.com/xcouturecc/Moyu/releases/download/v1.5.3/Moyu-1.5.3.dmg"><strong>下载 macOS 1.5.3</strong></a> ·
  <a href="https://github.com/xcouturecc/Moyu/releases/download/ios-v1.0.3/Moyu-iOS-1.0.3-unsigned.ipa"><strong>下载 iOS 1.0.3 普通版 IPA</strong></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/dark.png">
    <img src="docs/screenshots/light.png" width="74%" alt="Mac 今日学习和复习进度">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/ios/dark.png">
    <img src="docs/screenshots/ios/light.png" width="24%" alt="iPhone 今日练习和待复习词数">
  </picture>
</p>

## 下载安装

| 平台 | 系统要求 | 获取方式 |
| --- | --- | --- |
| macOS | macOS 14+，Apple Silicon 或 Intel | [正式版 DMG](https://github.com/xcouturecc/Moyu/releases/download/v1.5.3/Moyu-1.5.3.dmg) · [更新说明](RELEASE.md) |
| iPhone | iOS 17+，原生玻璃控件需 iOS 26+ | [普通版 IPA](https://github.com/xcouturecc/Moyu/releases/download/ios-v1.0.3/Moyu-iOS-1.0.3-unsigned.ipa) · [小组件版 IPA](https://github.com/xcouturecc/Moyu/releases/download/ios-v1.0.3/Moyu-iOS-1.0.3-widget-unsigned.ipa) · [版本说明](https://github.com/xcouturecc/Moyu/releases/tag/ios-v1.0.3) · [iOS 源码](https://github.com/xcouturecc/Moyu/tree/main/iOS) |

**Mac** 打开 DMG，将 Moyu 拖入「应用程序」。当前采用临时签名，未经 Apple 公证，首次打开时系统可能拦截。

**iPhone** 从 GitHub Releases 下载未签名的 `.ipa`，无需解压。将文件导入自己的签名工具，签名后安装。发布页同时提供 SHA-256 校验文件。

两端分别保存学习进度，暂不自动同步。换签或卸载前，请先在 iPhone「我的」里导出学习记录，保存到应用目录之外。

## 本次更新 · Mac 1.5.3 与 iPhone 1.0.3

- 拖动「今天」里的练习卡片调整顺序。Mac 按 ⌘F，iPhone 进入「词库 → 本书查词」，可筛选到期、未学、已学和待巩固的词。「足迹」展示本书未来七天的复习安排。
- iPhone 新增拼写、听写、每日提醒和快捷指令。普通自签包无需签署扩展。带 `widget` 的包提供桌面快捷入口，需签署主应用和扩展。
- 在「词库」导入单本 CSV、TSV、TXT 或 JSON。在 Mac「设置」或手机「我的」导出整库备份，传给另一端后恢复。恢复会替换本地记录，建议先分别导出两端数据。手机可回退最近一次恢复或删书操作，Mac 可在备份目录找回旧记录。

## iPhone · 随手复习

从「今天」开始闪卡、选择题、拼写或听写练习，点「暂停」后可从原题继续。在「词库」查看当前词书的错词和收藏，在「足迹」查看近七天的学习量。

<p align="center">
  <img src="docs/screenshots/ios/light.png" width="36%" alt="iPhone 浅色模式">
  <img src="docs/screenshots/ios/dark.png" width="36%" alt="iPhone 深色模式">
</p>
<p align="center"><sub>iOS 1.0.3 · 实际界面 · 浅色与深色模式</sub></p>

## Mac · 工作间隙背词

点菜单栏小鱼，按空格显示释义，再按 1 标记「忘了」或按 2 标记「记住了」。每组最多 3 个词，优先安排到期词，其次使用当天的新词额度。没有可用词时，可以回到未完成的任务。

按 ⌃⌥M 唤出或隐藏迷你窗。选「极简一行」，鼠标移入看释义，移开后自动收起。

<p align="center">
  <img src="docs/screenshots/menu.png" width="44%" alt="菜单栏背词">
  <img src="docs/screenshots/card.png" width="46%" alt="迷你闪卡">
</p>
<p align="center"><sub>菜单栏练习 · 迷你闪卡 · Mac 截图使用示例进度</sub></p>

## Mac 使用指南

<details>
<summary><strong>入门设置与快捷键</strong></summary>

首次打开时，可直接选择词书、每日新词目标和每组词数，也可以跳过。已有学习记录的用户会直接进入原来的界面。在「设置 → 重新查看入门引导」中可再次打开。

<p align="center"><img src="docs/screenshots/welcome.png" width="510" alt="Moyu 1.5.1 首次使用引导"></p>

1. 在「词库」选择词书，在「设置」指定每日新词目标。所有词书共享这一目标。
2. 在「今天」开始学习，每组可选 3、5 或 10 词。有到期词时先复习，也可以选「摸鱼一分钟」或四选一测试。
3. 先回忆，再按空格查看释义和例句。点击扬声器可听发音。按 ⇧⌘M 切换迷你窗，置顶和透明度可在「设置」调整。

到期错词优先。提前答对计入正确率，原定复习时间不变。答错的词会进入错词本，默认 10 分钟后可再次复习。标准节奏下连续答对时，复习间隔依次为 1、3、7、14、30、60 天。计划完成后仍可自由练习，遇到的新词也计入当日进度。错词本和收藏夹都支持搜索和单独练习。

| 操作 | 快捷键 |
|---|---|
| 显示释义 | 空格 |
| 忘了 / 记住了 | 1 / 2 |
| 选择答案 | 1 至 4 |
| 暂停 | Esc |
| 切换迷你窗 | ⇧⌘M |
| 隐藏应用 | ⌘H |
| 退出 | ⌘Q |

</details>

<details>
<summary><strong>菜单栏、弹词提醒与隐私模式</strong></summary>

- **定时弹词** 默认关闭。可选每 5、15、30 或 60 分钟，在后台有待学词时显示 6 秒，不抢输入焦点。
- **划词收藏** 在支持 macOS 服务的应用里选中单词，右键选择「服务 → 收藏到 Moyu」。优先匹配当前词书，再查其他本地词书。只收藏已有词条。找不到服务时，先把应用放入「应用程序」并启动，检查系统的服务菜单设置。
- **隐私模式** 在菜单栏或设置中开启，隐藏学习窗口，暂停提醒和划词收藏。点小鱼退出。它只用于临时遮挡，不提供密码保护。
- **更新** 在设置里手动检查，或开启自动检查和下载（默认关闭）。开启后启动时和每隔 24 小时访问 GitHub，下载新版并核对 SHA-256。点「打开安装包」后退出 Moyu，再拖到「应用程序」完成更新。学习记录和选中的单词不会发送给 GitHub。
- 按 ⌃⌥M 显示或隐藏学习窗。可在设置中更换组合或关闭全局快捷键，登录启动默认关闭。
- 选择「极简一行」，鼠标移入查看释义，移开后可自动收起。迷你窗支持靠角停放和记住位置。
- 在「今天」继续最近的任务，也可以从未完成列表选择其他练习。

</details>

<details>
<summary><strong>拼写、听写与学习足迹</strong></summary>

在「今天」选择拼写或听写。拼写显示释义，听写使用系统语音，点播放或按 ⌘R 才会发声。输入后按回车提交，大小写、首尾空格和连续空白不影响判分。点「不会」会记入错词本。提交后可查看详情，未完成的练习可从「今天」继续。翻开闪卡后、在错词本或收藏夹中也可以打开详情。

「足迹」显示最近 112 天，每列 7 天，右下角为今天。点格子查看当天的学习量和正确率。「设置」可调整答对后的间隔，已有排期保持不变。

| 节奏 | 间隔天数 |
|---|---|
| 加强 | 1、2、4、7、14、30 |
| 标准（默认） | 1、3、7、14、30、60 |
| 舒缓 | 2、5、10、20、40、90 |

答错后可选 5、10、20 或 30 分钟重练。

<p align="center"><img src="docs/screenshots/listen.png" width="320" alt="听写练习"></p>

![七天复习计划、学习足迹与近七天统计](docs/screenshots/history.png)

</details>

<details>
<summary><strong>词书管理与导入格式</strong></summary>

内置 12 本词书，覆盖大学英语四级、六级、考研、雅思、托福、GRE、GMAT、SAT、英语专四、专八、日语五十音和标准日本语中级。词库沿用原仓库的 `moyu.db`，第三方内容权利归原权利人。

在「词库」搜索或导入词书。选择文件后可预览前五个词条并修改名称。点词书右侧的「…」导出 CSV 或 JSON，也可重命名或删除自定义词书。删除会移除该书进度、错词和收藏，历史学习统计保留。

支持 UTF-8 CSV、TSV、TXT 和 Moyu 导出的单本 JSON。文件须小于 10 MB，至少 4 个不同词条，重复单词保留第一条。文本列依次为单词、释义、音标、例句和译文，后 3 列可省略。CSV 可使用 `word,meaning,phonetic,example,translation` 表头，含逗号或换行的字段请用双引号包裹。TSV 和 TXT 用制表符分隔，不加表头。

```tsv
glimpse	一瞥
drift	漂流
shore	海岸
tide	潮汐
```

</details>

<details>
<summary><strong>本地记录与备份恢复</strong></summary>

学习记录保存在 `~/Library/Application Support/com.xcouturecc.moyu.mac/profile.json`。在「设置」导出整库 JSON 备份，可同时保存自定义词书和进度。恢复时先核对词书数量与学习天数，确认后会覆盖当前记录。单本词书 JSON 请从「词库」导入。

首次升级 1.0 或 1.1 数据、删除词书和恢复整库前，Moyu 会先在同一目录保存副本。点「设置 → 查看备份目录」找到副本。旧版无法直接读取 1.2 的记录，降级请保留 `before-upgrade-` 开头的文件。

</details>

## 从源码构建

**macOS** — 安装 Xcode 16 或更高版本，在仓库根目录运行 `./build.sh`。脚本检查词库和学习逻辑，将通用应用、DMG 和 SHA-256 校验文件写入 `build/`。GitHub Actions 在主分支推送及拉取请求时构建，推送版本标签时发布。

**iOS** — 使用 Xcode 26 或更高版本打开 `iOS/Moyu.xcodeproj`，或在仓库根目录运行 `./iOS/build.sh`。未签名 IPA 和 SHA-256 校验文件位于 `build/ios/`。

<p align="center"><a href="https://github.com/xcouturecc/Moyu/tree/main/iOS">iOS 源码</a> ·
  <a href="LICENSE">许可证</a></p>
