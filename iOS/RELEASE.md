## Moyu for iPhone 1.0.3

**下载下方 Assets 中的 `Moyu-iOS-1.0.3-unsigned.ipa`，用自己的签名工具签名后安装。** 支持 iOS 17 及以上版本。升级前请在「我的」导出学习记录，并尽量沿用原签名身份和应用标识。

- 支持拖动练习卡片排序、按状态查词、七天复习计划、自定义词书导入导出和 Mac 整库备份迁移。恢复会替换本机进度，保留一次回退。
- 每日系统提醒可选开启。支持「快捷指令」。需要桌面小组件且签名工具支持扩展时，选择 `Moyu-iOS-1.0.3-widget-unsigned.ipa`，同时签署主应用和扩展。
- 首页新增拼写和听写，支持暂停续学、答案核对和错词重练。
- 从错词本或收藏夹打开单词详情，查看例句、朗读和下次复习时间。
- 首页优先提示到期复习，进度环显示新词目标完成率。按钮反馈和数字变化适配「减少动态效果」。
- 首页按下一次复习到期时间和跨天时间刷新，离开首页或进入后台后停止首页计时。
- 首页统计不再排序全部到期词，开始学习时才生成练习队列。
- 首次发音时初始化语音引擎，离开练习后释放。合并排队等待写入的进度，减少连续答题时的磁盘操作。

[查看实际界面](https://github.com/xcouturecc/Moyu/blob/main/README.md) · [macOS 下载](https://github.com/xcouturecc/Moyu/releases/latest)

## English

Download the **unsigned IPA** under Assets, sign it with your own signing tool and install it on an iPhone running iOS 17 or later. Export your progress before upgrading. The app interface is in Simplified Chinese.

Drag to reorder exercises, search by study status, preview the next seven days, import decks and transfer full backups manually. Local reminders are optional. Both builds support Shortcuts. Choose the widget IPA only if your signer supports app extensions.

Spelling and dictation now support resuming and retrying missed words. Open saved or missed words for examples, pronunciation and review dates. The dashboard prioritizes due reviews and shows progress toward your daily goal.

The dashboard refreshes when reviews become due or the day changes. Review sorting now runs when practice starts. Speech resources load on demand, and queued saves are combined to reduce disk writes.
