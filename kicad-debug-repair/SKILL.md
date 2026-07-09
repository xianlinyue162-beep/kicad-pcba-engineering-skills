---
name: kicad-debug-repair
description: "触发：用户要求修复 KiCad 工程中的 ERC/DRC、封装、库路径、文件格式或 schematic/PCB mismatch 问题时使用；不触发：没有报告或错误信息且只是想做新设计、demo 学习或最终评审时。"
---

# KiCad Debug Repair

## 触发条件

- 用户提供 ERC/DRC 报告、`kicad-cli` 日志、KiCad 打开错误或库路径错误。
- 用户要求修复 hole_clearance、unconnected pin、power input not driven、missing footprint、duplicate reference、library not found、schematic/PCB mismatch。
- 用户要求“先读报告再改”。

## 不应触发的情况

- 没有任何错误报告、日志或可复现命令。
- 主要目标是从需求开始生成新板。
- 只做最终审查，不允许修改文件。

## 输入要求

- `.kicad_pro`、相关 `.kicad_sch`/`.kicad_pcb`/库文件。
- `reports/erc.json`、`reports/drc.json`、KiCad 弹窗错误、日志或用户贴出的具体错误。
- 允许修改的文件范围。
- datasheet、板厂规则和封装来源，若修复涉及器件/封装。

## 工作流程

1. 先读取报告和日志，定位错误类型、对象和文件。
2. 判断根因：原理图、PCB、库路径、封装、规则、文件格式或版本不匹配。
3. 制定最小修改方案，避免无关重构。
4. 修改文件前说明要改什么。
5. 修改后运行或给出复测命令。
6. 输出根因、修改文件、修改原因、剩余风险和复测命令。

## 必查资料路径

- `docs/official-schematic-editor/eeschema_10.0.pdf`
- `docs/official-pcb-editor/pcbnew_10.0.pdf`
- `docs/official-cli/cli_10.0.pdf`
- `docs/file-format-specs/sexpr-schematic.html`
- `docs/file-format-specs/sexpr-pcb.html`
- `.agents/skills/kicad-cli-automation/scripts/run-kicad-check.ps1`
- `references/debug-repair-playbook.md`

## 输出格式

- 根因
- 修改文件
- 修改原因
- 已修复问题
- 剩余风险
- 复测命令
- 是否仍阻塞 READY_FOR_PCBA_UPLOAD

## 禁止事项

- 禁止盲改，必须读取报告或错误信息。
- 禁止删除器件、网络、DRC 规则或封装来掩盖错误。
- 禁止无 datasheet 修改引脚编号或封装焊盘编号。
- 禁止把修复后的 warning/error 状态说成已通过，除非复测证明。

## 质量门槛

- 每个改动必须对应一个报告项、日志项或可解释根因。
- 修改范围最小，保留用户现有工程意图。
- 复测命令必须可执行，优先 PowerShell。
- 若无法复测，必须说明缺少什么工具或资料。

## 示例任务

- “根据 `reports/drc.json` 修复 hole_clearance 和 schematic mismatch，不要盲改。”
- “这个工程提示 missing footprint 和 duplicate reference，先读报告再修。”
