---
name: kicad-pcb-layout-engineer
description: "触发：用户要求创建、修改或审查 KiCad .kicad_pcb 布局布线时使用；不触发：只做需求规格、原理图、库符号封装、CLI 导出或最终评审时使用其他 Skill。"
---

# KiCad PCB Layout Engineer

## 触发条件

- 用户提供 `.kicad_pcb`、`.kicad_pro` 或要求进行 PCB 布局布线。
- 用户要求审查板框、层叠、net class、线宽线距、过孔、孔间距、铜皮、回流路径、差分对、丝印或 DRC。
- 用户要把已完成的原理图转成可布局 PCB。

## 不应触发的情况

- 原理图连接、字段、ERC 是主要任务。
- 只做 KLC 符号/封装库审查。
- 只做 PCBA 发布包整理。
- 缺少 datasheet、板层参数和目标板厂时，不做确定性高速或阻抗结论。

## 输入要求

- `.kicad_pro`、`.kicad_pcb`、对应 `.kicad_sch` 和最新 DRC 报告。
- 目标板厂、层数、板厚、铜厚、最小线宽/线距、孔、阻焊、拼板或装配要求。
- 机械尺寸、连接器位置、安装孔、禁布区、外壳或 3D 约束。
- 高速/大电流网络的 datasheet、阻抗、长度匹配和电流要求。

## 工作流程

1. 检查板框、原点、层叠、板厚、铜厚和制造规则来源。
2. 检查 net class、差分对规则、线宽线距、过孔、孔间距和自定义 DRC。
3. 检查布局分区、连接器机械约束、安装孔、fiducial (基准点) 和边距。
4. 检查铜皮、参考平面、回流路径、地分割风险、热释放和大电流路径。
5. 检查丝印、Fab 层、Courtyard (元件占位外框)、装配方向、极性和 pin 1 标识。
6. 运行或要求运行 DRC，并启用 schematic parity (原理图一致性检查)。
7. 输出问题分类和复测命令。

## 必查资料路径

- `docs/official-pcb-editor/pcbnew_10.0.pdf`
- `docs/file-format-specs/sexpr-pcb.html`
- `docs/klc-library-convention/klc-footprint.html`
- `docs/fab-house-rules/README.md`
- `docs/fab-house-rules/jlcpcb/pcb_capabilities.md`
- `docs/fab-house-rules/jlcpcb/safe_2layer_4layer_rules.md`
- `references/pcb-layout-checklist.md`

## 输出格式

- 致命错误
- 电气风险
- 可制造风险
- 装配风险
- 机械风险
- 可维护性问题
- 建议修改
- 复测命令

## 禁止事项

- 禁止把板厂极限值当保守设计值。
- 禁止在缺少板层参数和阻抗目标时断言差分阻抗合格。
- 禁止忽略 DRC error、hole_clearance、courtyard、silkscreen overlap 或 schematic mismatch。
- 禁止随意删除铜皮、规则或封装来“消除”错误。

## 质量门槛

- 板框闭合，层叠、net class 和规则来源清楚。
- 普通线宽线距不低于目标板厂保守值；局部极限必须说明原因和 DFM 验证要求。
- 所有连接器、安装孔和机械约束必须和 datasheet/结构输入一致。
- Fab、Courtyard、Silkscreen、pin 1、极性和装配方向可读。

## 示例任务

- “审查这个 `.kicad_pcb` 是否适合 JLCPCB 4 层 1 oz，重点看孔间距和回流路径。”
- “根据已完成原理图做一个 2 层 MCU 小板布局，先给出布局约束和 DRC 规则。”
