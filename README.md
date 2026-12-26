# 烬果地宫 · Ash Orchard

一套独立的 Godot 专家级 roguelike 游戏开发题，含题面与标准解。默认种子 7029，第一步点 F 再按 E，可以打断右侧直线上的怪物。先找齐当层的金种，再登阶。游戏内为英文短词，以下是中文操作与验收说明。

![第四层的攻击预告](evidence/07-violet.png)

## 两份工程分别运行

解压固定版本后保持目录结构。实测 Windows x64，Godot 4.8 stable 标准版 6b1d9928d，Compatibility，1536×960 逻辑画布，窗口默认 1152×720。仅使用 GDScript、内置字体和绘图函数。无需联网、插件、账号或额外素材。请从 [官方归档](https://godotengine.org/download/archive/4.8-stable/) 获取引擎。下文 godot 代表标准版可执行文件，Windows 核对输出可用同目录的 console 版本。

```text
godot --path starter
godot --path reference
```

- 出题时只发 [brief.md](brief.md)、starter 整个目录、[RIGHTS.md](RIGHTS.md) 与 [GODOT-LICENSE.txt](GODOT-LICENSE.txt)。起始工程可用 1–5、N、R 查看布局。它和参考工程互不依赖。题目使用起始工程提供的数据格式与绘图库。
- reference 进入即玩。上排 Q、W，左右 A、E，下排 S、D。走向敌人格为原地近战。按 F 或 C 再选方向，分别为射箭与瞬移。再按技能键或右键取消。V 喝药，空格防御并回蓝。点角色也能防御。悬停可行格显示一步结算，用鼠标也能操作。红框数字表示当前预告总伤，实际结果取决于走位、击杀与打断。火口每四回合喷发，菱形点为剩余回合。
- H 看图鉴与手册，P 暂停，N 输入新种子，R 重试。1–3 在下楼时选嫁接。结算后 1 重试，2 换种，T 看本局回放，空格暂停，左右键变速，X 退出并重试。成绩仅限本次打开期间。
- [playtest.md](playtest.md) 是验收人员与 Agent 使用的评分表、操作轨迹和预期结果。[changes.md](changes.md) 是 AI 制作及实测记录。

## 离线验收

在包根目录执行。无需在编辑器中导入。若先打开过编辑器，建议在新解压目录做文件核对。

```text
godot --headless --path starter --quit-after 3
godot --headless --path reference --quit-after 3
godot --headless --path reference --quit-after 90 --script res://verify.gd
godot --headless --path reference --quit-after 90 --script res://play.gd
node tests/integrity.cjs
```

前两条只检验启动，不会自动通关。后两条 Godot 程序分别要看到 MODEL 和 SCENE 行及 0 failed，退出码 0，全程无 ERROR。最后一条只用于文件核对，实测 Node.js 24，读取 SHA256SUMS.txt 中除清单自身外的文件，不参与游戏。可直接查看 [逻辑日志](evidence/logic.txt)、[输入日志](evidence/input.txt) 与 [首层截图](evidence/01-cellar.png)。

在带图形界面的机器运行以下命令，可在 reference/shots 中生成 10 张 PNG。它们来自同一回放的画面节点，不能代替规则判定。图形驱动、缩放或系统可能引起像素差异。

```text
godot --path reference --resolution 1536x960 --audio-driver Dummy --quit-after 220 --script res://play.gd -- screens
```

## 阅读代码

helix.gd 给出轴坐标、稳定顺序洗牌和 BFS。atlas.gd 用运行时几何构成角色、敌人、物品、道具和地形。cycle.gd 为独立回合模型，new(n) 或 reset(n) 重建，act(code) 应用一条指令，predict(code) 在隔离的状态副本执行一步。返回值中的 digest 可与真实执行后的 digest() 对照。history 只记录合法操作。table.gd 管输入、特效、UI 和回放。verify.gd 直接检查规则和轨迹。play.gd 向实际场景输入事件。四个 win 开头的文本为测试用输入，不参与普通游戏逻辑。
