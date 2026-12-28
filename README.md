# 光路接力 · Lumen Relay

一道中等难度的 Godot 4.5.1 单机解谜开发题。转动镜片，让同一束光经过所有菱形节点，从指定行射出。三关依次考查反射、必经点与光路交叉。

![第一关开局，青色发射器在左，接收环在右](evidence/begin.png)

## 从哪里开始

| 目的 | 打开 |
| --- | --- |
| 向开发者或模型发题 | 只提供 [题面](TASK.md) 和 [起始工程](starter/)。若需要盲测，请隔离其余文件和仓库历史。 |
| 玩完整游戏 | 导入 [参考工程](reference/project.godot) 后按 F5。两个工程相互独立，仓库根目录不是 Godot 工程。 |
| 检查答案 | [需求对照、关卡回放与 100 分评分表](ACCEPTANCE.md) 含解法。 |
| 复核迭代、工具与失败对照 | [开发与试玩记录](PROCESS.md) |
| 查看来源和使用范围 | [原创内容授权与引擎许可](RIGHTS.md) |

## 运行环境

实测 Windows 11 x64、[Godot 4.5.1 stable 标准版](https://godotengine.org/download/archive/4.5.1-stable/)（`4.5.1.stable.official.f62fdbde1`），GDScript，Compatibility 渲染器。图形回放使用 OpenGL 3.3。无需 .NET、第三方插件、素材下载、联网或账号。引擎另行安装。

下列命令均从仓库根目录执行。`godot` 代表上述版本的可执行文件。Windows 如未配置 PATH，可将 `godot` 换成 PowerShell 的 `& "引擎所在目录\Godot_v4.5.1-stable_win64_console.exe"`，以便看到控制台输出。

```sh
godot --version
godot --headless --path starter --script smoke.gd
godot --headless --path reference --script verify.gd
godot --path reference
```

最后一条会进入正常游玩。鼠标左键转动圆镜。键盘用左右方向键选择、空格翻转，Z 撤销，R 重置，M 切换动效。过关后按 Enter 或点击右下角继续，第三关结束后可重玩。镜面角度决定反射方向，金色菱形中心亮起表示已经过。PAR 是最少步数，不是操作上限。

## 如何确认通过

- 起始工程只检查可启动、可翻转、可重置。输出应包含 `PASS starter input and reset`。[实测原文](evidence/smoke.txt)
- 完整验收检查工程入口、历史布局 84 种和正式布局 324 种状态。另对正式关卡逐一执行 2,424 次翻转与对应撤销，检查 16 次胜后锁定，复验镜面点击边界、循环、重置与关卡推进。输出应以 `PASS 84 baseline + 324 reference, cycle, input and replay` 结束。[实测原文](evidence/verify.txt)
- 两项都要求进程退出码为 0 且无脚本报错。测试脚本报告的断言失败返回 1。静默、超时或缺少 PASS 均不算通过。

有图形显示时，可选择自动试玩。脚本向游戏窗口内部注入操作，不控制桌面鼠标。省略 `-- --fast` 可逐场景观察，每个检查点停留约 1.4 秒。

```sh
godot --path reference --resolution 960x680 --script playtest.gd
godot --path reference --resolution 672x476 --script playtest.gd -- --fast
```

预期两种尺寸均输出 `PASS rendered input` 并以 0 退出。原始记录见 [960×680](evidence/render-960x680.txt) 和 [672×476](evidence/render-672x476.txt)。图形回放不代替无界面穷举测试。
