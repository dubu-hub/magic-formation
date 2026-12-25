# 魔法布阵

[**下载最新版**](https://github.com/dubu-hub/magic-formation/releases/tag/update-20261225) · [完整工作区归档（12-18）](https://github.com/dubu-hub/magic-formation/releases/tag/archive-20261218) · [还原说明](archive/README.md) · [实机截图](output/Godot预览) · [12-17 更新宣传片](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/trailer-update-1217.mp4)

![魔法布阵 · 12 月 24 日界面音乐版更新](output/Godot预览/2026-12-24-界面音乐版总览.jpg)

## 12 月 24 日更新 · 界面音乐版

- **禁林试炼**：五关地图、关卡详情、固定 AI 卡组、首通奖励与每日重复奖励。
- **荣誉室**：25 枚徽章 + 3 枚梅林勋章，记录学院分与每项进度。
- **开局刷新**：「本局环境」卷轴 + 四大学院被动四选一；每日挑战、AI 流派与咒语连锁。
- **新卡与规则**：C13 狼人、C14 虎斑猫、P13 纽特·斯卡曼德、I13 神奇动物皮箱；P07 麦格变形、M04 狼毒药剂、野兽/狼人标签。
- **界面与音乐**：统一画面排版与字体；新增大厅 / 决斗背景音乐，设置里可分别开关背景音乐与操作音效。

## 12 月 25 日修订 · 活点地图与关注解锁

- **活点地图**：`I04 活点地图` 改为显示敌方单位当前攻击目标；红色剑标表示攻击我方单位，金色巫师标表示将直击巫师，灰色斜杠表示当前不能攻击。玩家结束回合后标记消失，不预测 AI 下回合。
- **关注解锁**：新安装进入游戏后先显示 B 站关注提示；打开 `学家多酒团队` 的主页完成关注后，玩家手动点击解锁。游戏不读取关注状态，也不上传游戏数据，解锁只保存在本机存档。
- **版本**：游戏内版本号更新为 `v0.1.1`。

## 运行与下载

当前工程是**界面音乐版**。用 Godot 4.7.2 导入 [`godot/project.godot`](godot/project.godot)，资源导入完成后按 **F5**。只想试试决斗，也可以下载 [Canvas2D 单页版](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/game-canvas2d.zip)，解压后直接打开 `index.html`。

| 版本 | 源码目录 | Godot 工程 ZIP | B 站 Toy | Windows |
| --- | --- | --- | --- | --- |
| 界面音乐版（12-25） | [工程](godot) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/godot-ui-music.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/toy-ui-music.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/windows-ui-music.zip) |
| 牌库洗回版 | [工程](output/魔法布阵-Godot工程-洗回版) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/godot-reshuffle.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/toy-reshuffle.zip) | — |
| 回合版 | [工程](output/魔法布阵-Godot工程-回合版) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/godot-turns.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/toy-turns.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/windows-turns.zip) |
| 特效版 | [工程](output/魔法布阵-Godot工程-特效版) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/godot-effects.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/toy-effects.zip) | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/windows-effects.zip) |
| 全面屏版 | — | — | [下载](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/toy-fullscreen.zip) | — |

更新包 SHA-256：[SHA256SUMS-ui-music.txt](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/SHA256SUMS-ui-music.txt)

[Godot 规则与测试](godot/README.md) · [Canvas2D 操作说明](canvas2d/README.md) · [源能战牌原始工程](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/original-godot.zip)

## 美术与实机截图

| 决斗场 | 收藏与组牌 |
| --- | --- |
| ![决斗场](output/Godot预览/09-决斗场.png) | ![收藏与组牌](output/Godot预览/05-收藏与组牌.png) |

- [界面与 48 张卡牌原图](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/art-cards-48.zip) · [卡牌总览](output/imagegen/02-全套卡牌/48张卡牌总览.jpg)
- [神奇动物衍生池](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/art-creatures.zip) · [12 张衍生卡总览](output/imagegen/04-神奇动物衍生池/神奇动物总览.jpg)
- [界面总览](output/Godot预览/Godot界面总览.jpg) · [特效预览](output/魔法布阵-Godot特效预览.jpg) · [Canvas2D 截图](output/Canvas_QA)
- [12 月 24 日新版实机截图](output/Godot预览/2026-12-24-界面音乐版总览.jpg)：[开局刷新](output/Godot预览/开局刷新) · [禁林试炼](output/Godot预览/禁林试炼) · [荣誉室](output/Godot预览/荣誉室)
- [本地生图与排版源稿](本地生图/使用说明.md) · [风格参考图](风格参考图) · [策划大纲](大纲文件)

## 宣传片与封面

| 内容 | 视频原件 | 封面与宣传图 |
| --- | --- | --- |
| 12 月 24 日更新（界面音乐版） | [更新宣传片 MP4](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224.mp4) · [成片分镜](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-storyboard.jpg) | [三款封面与公告](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-posters.zip) · [16:9 封面](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-cover-16x9.jpg) · [公告一图流](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-announcement.jpg) |
| 12 月 17 日更新 | [更新宣传片 MP4](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/trailer-update-1217.mp4) | [三款封面及更新公告](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/poster-update.zip) |
| 首版宣传 | [实机宣传片 MP4](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/trailer-gameplay.mp4) | [三款封面](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/poster-launch.zip) |
| 实机记录 | [完整实机录屏 MP4](https://github.com/dubu-hub/magic-formation/releases/download/archive-20261218/gameplay-full.mp4) | [全部封面预览](output/宣传片) |

[12 月 24 日独立动效工程](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-motion-project.zip) · [完整宣传片制作源分卷说明](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-source-reassemble.txt) · [Release 全部附件](https://github.com/dubu-hub/magic-formation/releases/tag/update-20261225) · [更新公告 TXT](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/trailer-update-1224-announcement.txt) · [宣传片文件 SHA-256](https://github.com/dubu-hub/magic-formation/releases/download/update-20261225/SHA256SUMS-promo-update-1224.txt)

[剪辑工程](宣传片制作/cut)和[录制、配乐与导出脚本](宣传片制作)在主分支。重新剪辑时请先还原完整工作区，取回原始录像、逐帧图像、混音和依赖。

## 完整工作区

2026 年 12 月 18 日的原始工作区共 **34,677 个文件**（10,882,471,472 字节）。主分支便于阅读和修改；要保留各版原包、测试记录、原始媒体、缓存和空目录，请下载 [Release 的全部附件](https://github.com/dubu-hub/magic-formation/releases/tag/archive-20261218)，按[还原说明](archive/README.md)操作。GitHub 的 **Code → Download ZIP** 仅包含主分支。
