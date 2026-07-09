---
name: kicad-library-engineer
description: "触发：用户要求创建或审查 KiCad symbol、footprint、库表、封装过滤器或 3D 模型策略时使用；不触发：主要任务是整板原理图、PCB 布局、制造包发布或高级系统评审时。"
---

# KiCad Library Engineer

## 触发条件

- 用户要新增、修复或审查 `.kicad_sym`、`.kicad_mod`、`.pretty`、library table 或 footprint filter。
- 用户要求按 KLC (KiCad Library Convention，KiCad 库规范) 检查符号/封装。
- 用户需要区分 generic symbol (通用符号) 和 fully specified symbol (完全指定符号)。

## 不应触发的情况

- 整板原理图连接审查是主要任务。
- PCB 走线、板框、铜皮、DRC 是主要任务。
- 制造输出导出或发布清单是主要任务。

## 输入要求

- 目标器件 datasheet、MPN、封装图、推荐 land pattern (焊盘图形) 和 3D 模型来源。
- 现有 symbol/footprint/library 文件路径。
- 是否进入官方库风格、项目私有库或制造项目专用库。
- 目标装配厂对封装、CPL rotation 和 LCSC/MPN 的要求。

## 工作流程

1. 判定符号类型：generic symbol 还是 fully specified symbol。
2. 检查符号命名、引脚编号、引脚名称、引脚电气类型、单位/门、字段和别名。
3. 检查 footprint filter、默认 Footprint、Datasheet、MPN/LCSC 字段策略。
4. 检查封装焊盘编号、形状、尺寸、层、孔、阻焊、锡膏、Courtyard、Fab、Silkscreen。
5. 检查 3D 模型策略：官方模型、厂商 STEP、项目局部模型或缺失说明。
6. 用 KLC 和 datasheet 对照输出问题与修正建议。

## 必查资料路径

- `docs/klc-library-convention/klc-index.html`
- `docs/klc-library-convention/klc-symbol.html`
- `docs/klc-library-convention/klc-footprint.html`
- `docs/file-format-specs/sexpr-intro.html`
- `official-libs/kicad-symbols/`
- `official-libs/kicad-footprints/`
- `references/library-klc-checklist.md`

## 输出格式

- 符号问题
- 封装问题
- 字段和封装过滤器问题
- 3D 模型策略
- Datasheet/MPN 待确认项
- KLC 偏离项
- 建议修改
- 复测命令或人工检查步骤

## 禁止事项

- 禁止凭相似封装猜测引脚编号或焊盘尺寸。
- 禁止伪造 MPN、Datasheet、3D 模型或 footprint。
- 禁止把 generic symbol 写成 fully specified symbol，或反过来混淆。
- 禁止通过删掉 Courtyard/Fab/Silkscreen 来规避冲突。

## 质量门槛

- 符号引脚编号必须和 datasheet 一致，电气类型有依据。
- 封装 pad 编号和机械尺寸必须和 datasheet/推荐 footprint 一致。
- Courtyard、Fab、Silkscreen、pin 1、极性和装配方向完整可读。
- 3D 模型缺失时必须说明，不得冒充已验证。

## 示例任务

- “按 KLC 审查这个 USB-C 连接器 footprint，重点看固定脚和孔间距。”
- “为这个传感器建 KiCad symbol，区分 generic 和 fully specified 的字段策略。”
