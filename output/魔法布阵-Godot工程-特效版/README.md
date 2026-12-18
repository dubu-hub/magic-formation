# 魔法布阵 · Godot 特效版

工程已包含运行所需的场景、卡面、字体和脚本。解压后用 Godot 4.7.2 导入 `project.godot`，等待首次资源导入完成，按 F5 运行。主场景为 `scenes/main.tscn`。

## 查看特效

从主菜单打开「玩法指南 → 卡牌图鉴」，点任意咒语卡或物品「吼叫信」，再点「试放」。可用「上一张」「下一张」查看全部 16 种特效。「再次试放」会重置演示棋盘。闪回咒在演示中复制冰冻咒，实战中复制本回合上一个咒语。试放不写入任务、战绩或收藏。

图鉴共 63 张，包含 51 张可收藏卡和 12 张神奇动物衍生物。后者保留原召唤路径。初始牌组和存档键沿用原版。新咒语的费用和规则沿用此前的演示版，均会令己方巫师损失 1 点生命。

|卡号|魔力|效果|
|---|---:|---|
|S13 夺魂咒|3|目标下次攻击同列友军，无友军时攻击自身。|
|S14 钻心咒|4|造成 2 点伤害，目标跳过下次攻击。|
|S15 阿瓦达索命|5|击倒该列第一名敌方伙伴，本回合不能继续出牌。|

## 实现说明

- `scripts/battle_engine.gd` 负责扣费、预留召唤格、命中与回合推进。玩家、AI 和普通攻击共用结算路径。护盾最多 9 点，先吸收伤害，剩余部分才扣生命。反噬直接扣巫师生命。
- `scripts/feedback_specs.gd` 收录各卡时长、颜色、粒子上限和状态元数据。`scripts/duel_feedback.gd` 管理命中时钟、数字、状态、对象池以及低帧率降级。`scripts/feedback_paint.gd` 用 Godot CanvasItem 绘制。所有元素随棋盘等比缩放。短咒语优先遵守卡表的总时长，命中扩散和余光重叠。界面使用工程内置字体，音效沿用原版。
- 进入设置、战况或暂停弹窗时，战斗时钟暂停。关闭弹窗后继续。退出战斗时销毁待播效果。场上最多绘制 3 个咒语，超过视觉上限的动作仍按命中时刻结算。

## 测试与导出

在工程根目录执行以下命令。可将 `godot` 换成引擎路径。

```sh
godot --headless --import
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tests/ui_smoke.gd
godot --headless --script res://tests/feedback_tests.gd
```

使用相同版本的导出模板。`Windows` 预设输出嵌入 PCK 的 x86-64 可执行文件。运行已打包的 Windows 版无需安装编辑器。

`Toy` 预设提供原始 Web 导出。平台包使用 `python tools/toy/build.py` 生成。脚本需要 Python、Pillow、fontTools、Node.js 及 pako。环境变量 `GODOT` 可指定引擎程序，`PAKO_ROOT` 指向 pako 包目录，`TOY_WORK` 和 `TOY_ZIP` 分别指定暂存目录与输出 ZIP 文件。首次构建建议使用空的暂存目录。`index.html` 在 ZIP 根目录，运行时需要同包的引擎和卡面数据。可将解压目录作为本地静态站点根目录进行预览。

`tools/build_assets.py` 和 `tools/build_ui.py` 是原始插画流水线的可选工具，需要外部美术源稿。编辑、运行、测试和导出使用已随包提供的资源，不需要执行这两个工具。
