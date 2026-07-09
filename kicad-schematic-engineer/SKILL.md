---
name: kicad-schematic-engineer
description: "触发：用户要求创建、修改或审查 KiCad .kicad_sch 原理图时使用；不触发：仅做 PCB 布局、封装库、制造包导出、高速专项或最终评审时，应使用对应 Skill。"
---

# KiCad Schematic Engineer

## 触发条件

- 用户提供 `.kicad_sch`、`.kicad_pro`、网表、原理图截图或要求创建 KiCad 原理图。
- 用户要求检查位号、Value、Footprint、net label、电源符号、层级标签或 ERC。
- 用户要把需求规格落到原理图连接，但尚未进入 PCB 布局。

## 不应触发的情况

- 只检查 `.kicad_pcb` 走线、板框、铜皮或 DRC。
- 只创建/审查 symbol/footprint/library。
- 只整理 Gerber、Drill、BOM、CPL/positions 制造输出。

## 输入要求

- `.kicad_pro` 和根 `.kicad_sch`，或明确的新原理图需求规格。
- 关键 IC、连接器、模块、传感器、ESD、电源器件的 datasheet/MPN。
- 目标接口、电源输入、测试点、层级 sheet 划分和命名规则。
- 已有 ERC 报告时必须读取 `reports/erc.json` 或等价报告。

## 工作流程

1. 读取项目入口，定位根原理图和层级 sheet。
2. 检查所有符号的 Reference Designator (位号)、Value、Footprint、Datasheet/MPN 字段。
3. 检查 net label (网络标签)、power symbol (电源符号)、hierarchical label (层级标签) 和 sheet pin 一致性。
4. 检查未连接脚、No Connect、引脚电气类型、电源输入是否被驱动。
5. 检查连接器定义、测试点、去耦电容、晶振/复位/启动脚、ESD 和保护器件。
6. 运行或要求运行 ERC；修改后给出复测命令。
7. 按固定输出结构分类问题。

## 必查资料路径

- `docs/official-schematic-editor/eeschema_10.0.pdf`
- `docs/file-format-specs/sexpr-schematic.html`
- `docs/file-format-specs/sexpr-intro.html`
- `official-libs/kicad-symbols/`
- `docs/klc-library-convention/klc-symbol.html`
- `references/schematic-review-checklist.md`

## 输出格式

必须分为：

- 致命错误
- 电气风险
- 可制造风险
- 可维护性问题
- 建议修改
- 复测命令

## 禁止事项

- 禁止手写不完整或无效的 KiCad S-expression (S 表达式) 片段。
- 禁止伪造引脚定义、封装字段或 datasheet。
- 禁止把 ERC error 降级成 warning 或忽略。
- 禁止无报告时盲改已有工程。

## 质量门槛

- 所有关键器件必须有合理 Reference、Value、Footprint 和 datasheet/MPN 状态。
- 所有外部接口必须有清晰 net label 和连接器 pin 定义。
- 电源输入、稳压器输出和电源符号必须通过 ERC 或明确解释。
- 去耦电容必须靠近对应电源引脚，并在原理图中可追溯到每个供电脚。

## 示例任务

- “审查这个 `.kicad_sch`，重点看未连接脚、电源输入和连接器定义。”
- “根据这个需求规格创建 KiCad 原理图草案，但先标出缺 datasheet 的器件。”
