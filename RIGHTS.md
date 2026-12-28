# 来源清单与交付授权

## 本题创作内容

在交付方有权许可的范围内，交付方就本题自行制作的代码、关卡数据、程序绘制图形、成品、说明、测试记录及游戏截图，向本次委托客户授予非独占的使用许可。客户可为 AI 模型训练、微调、评测及配套数据集制作而复制、存储、运行、标注、修改、改写、加工和整合这些内容，可据此制作衍生版本用于上述工作。第三方引擎与组件沿用各自许可。此说明不将公开可读性扩展为向所有访客授予相同的客户权利。

| 项目 | 文件范围 | 来源与处理 |
| --- | --- | --- |
| 游戏与题目骨架 | 两个工程的 project.godot、main.tscn、main.gd | 针对本题从零编写，起始工程与参考工程共享界面和数据，前者留出两项实现任务。 |
| 棋盘、镜片、光束、节点、按钮与背景 | 两个 main.gd 的数据和绘图函数 | 运行时几何绘制，未引入图片包、音频、模型、商业素材、网络内容或外部字体文件。文字使用引擎内置回退字体。 |
| 验收代码 | starter/smoke.gd、reference/verify.gd、reference/playtest.gd、reference/oracle.gd | 专为本题开发。AI 辅助分工见 [开发记录](PROCESS.md)。没有从其他游戏或开源测试框架复制源码。 |
| 文档与证据 | 根目录说明文件、evidence 下的 PNG 和 TXT | 本题编写的文档、实际游戏视口截图与引擎测试输出。未附真实业务数据、账号材料或玩家隐私。 |

## 外部运行依赖

本工程使用 [Godot Engine 4.5.1 stable](https://godotengine.org/download/archive/4.5.1-stable/)，引擎采用 MIT 许可。引擎著作权归 Godot Engine contributors（2014 年至今）、Juan Linietsky 和 Ariel Manzur（2007–2014 年）等相应权利人所有。

- [4.5.1 引擎许可证原文](https://raw.githubusercontent.com/godotengine/godot/4.5.1-stable/LICENSE.txt)
- [随引擎提供的第三方组件及许可清单](https://github.com/godotengine/godot/blob/4.5.1-stable/COPYRIGHT.txt)
- [引擎官方许可说明](https://godotengine.org/license/)

交付物只含工程源码和材料，不包含 Godot 引擎二进制、导出模板、引擎内置字体文件或其源码。如另行分发含引擎的可执行版本，应同时提供引擎版权与许可声明，并核对所含第三方组件的许可要求。
