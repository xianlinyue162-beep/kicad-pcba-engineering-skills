---
name: kicad-high-speed-and-power-review
description: "触发：用户要求审查 USB、晶振、开关电源、差分对、大电流、电机驱动或模拟前端时使用；不触发：缺少 datasheet、板层参数或阻抗目标却要求确定性合格结论，或只是普通 ERC/DRC 自动化任务。"
---

# KiCad High-Speed And Power Review

## 触发条件

- 用户要求专项审查 USB、晶振、差分对、开关电源、大电流、电机驱动、模拟前端或 ESD。
- 用户提供 PCB 布局、层叠、关键网络、datasheet 和目标阻抗/电流。
- 用户要求判断回流路径、环路面积、阻抗、长度匹配、热设计或地分割风险。

## 不应触发的情况

- 缺少 datasheet、板层参数、阻抗目标或关键网络说明，却要求确定性结论。
- 只是普通原理图字段检查、封装 KLC 或制造输出导出。
- 只需要跑 `kicad-cli`。

## 输入要求

- `.kicad_pcb`、对应 `.kicad_sch`、层叠、板厚、介质、铜厚和目标板厂。
- 关键器件 datasheet、参考设计、阻抗目标、电流、开关频率、热限制。
- 高速/电源网络名、差分对规则、长度匹配规则、测试点和连接器信息。

## 工作流程

1. 确认资料完整性；缺失时先标为假设或待确认。
2. 检查回流路径、参考平面、地分割、换层过孔和回流过孔。
3. 检查 USB/差分对阻抗、间距、长度匹配、stub、ESD 位置和连接器扇出。
4. 检查晶振走线、负载电容、保护环/地、靠近 MCU/SoC 和噪声源隔离。
5. 检查开关电源环路面积、开关节点、输入/输出电容、电感、补偿、热路径。
6. 检查大电流、电机驱动、模拟前端的热、噪声、采样、Kelvin sense 和测试点。
7. 输出确定结论、假设结论和待确认项。

## 证据入口

- 从当前 Skill 目录解析并读取 `../kicad-pcba-engineering-suite/references/source-map.md`，选择 KiCad PCB、目标板厂和器件厂商 application note/reference design。
- 读取 `references/high-speed-power-review.md`。
- 项目本地证据至少包括 PCB/原理图、stackup、阻抗或电流目标、关键器件 datasheet、制造能力记录和明确的网络范围。
- demo 仅在用户提供确切路径/版本后作为次要学习证据，不得替代 datasheet、计算或仿真。

## 输出格式

- 资料完整性
- Blocking issues
- Electrical risks
- Layout risks
- Thermal risks
- Manufacturing/assembly risks
- Assumptions and unknowns
- Required fixes
- Recommended improvements
- Exact commands or views to re-run/check

## 禁止事项

- 禁止在没有 datasheet、板层参数、阻抗目标时给出确定性合格结论。
- 禁止用 ERC/DRC 通过代替高速、电源或热设计审查。
- 禁止把 demo 走线当作用户项目的阻抗证明。
- 禁止忽略 ESD 回流、开关节点铜皮、地分割和测试点影响。

## 质量门槛

- 所有结论必须标为“已证据支持”“假设”或“待确认”。
- USB/差分对必须检查回流路径、阻抗、长度匹配、ESD 和连接器扇出。
- 开关电源必须检查高 di/dt 环路、开关节点、输入电容和热路径。
- 大电流必须检查线宽、铜厚、温升、连接器额定值和保险/保护。

## 示例任务

- “审查这个 USB2.0 HS 布线，缺什么资料就标待确认，不要硬判合格。”
- “检查这颗 buck 电源的布局，重点看环路面积、开关节点和热设计。”
