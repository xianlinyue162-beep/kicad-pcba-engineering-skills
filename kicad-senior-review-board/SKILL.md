---
name: kicad-senior-review-board
description: "触发：用户要求最终高级工程评审、上传 PCBA 前决策或跨原理图/PCB/库/制造综合审查时使用；不触发：用户只需要创建文件、修复单个错误、自动导出或学习 demo 模式时。"
---

# KiCad Senior Review Board

## 触发条件

- 用户要求“最终评审”“高级工程师审查”“能不能上传 PCBA”“给 PASS/FAIL 决策”。
- 需要综合需求、原理图、PCB、库、自动化输出、制造包和高速/电源专项。
- 已有工程文件和至少一轮 ERC/DRC 或制造输出。

## 不应触发的情况

- 需求还没有约束，应先用 `kicad-requirements-architect`。
- 原理图、PCB、库或 debug 仍是单点任务，应先用对应 Skill。
- 没有工程文件或报告却要求 READY 结论。

## 输入要求

- `.kicad_pro`、`.kicad_sch`、`.kicad_pcb`、库文件、ERC/DRC JSON、BOM、CPL、Gerber、Drill、PDF。
- datasheet、MPN、封装来源、板厂规则、装配规则和用户验收标准。
- 目标结论范围：学习审查、打样前审查、PCBA 上传前最终审查。

## 工作流程

1. 调用或参考前面相关 Skills 的规则：需求、原理图、PCB、库、发布、CLI、demo、debug、高速/电源。
2. 检查资料完整性和证据来源。
3. 审查 ERC/DRC error/warning、BOM/CPL、Gerber/Drill、assembly notes 和 README。
4. 汇总 blocking issues、风险和必须修复项。
5. 给出 Executive decision：`PASS`、`PASS_WITH_CONDITIONS` 或 `FAIL`。
6. 输出精确复测命令和 READY_FOR_PCBA_UPLOAD checklist。

## 必查资料路径

- `.agents/skills/kicad-requirements-architect/SKILL.md`
- `.agents/skills/kicad-schematic-engineer/SKILL.md`
- `.agents/skills/kicad-pcb-layout-engineer/SKILL.md`
- `.agents/skills/kicad-library-engineer/SKILL.md`
- `.agents/skills/kicad-pcba-release-engineer/SKILL.md`
- `.agents/skills/kicad-cli-automation/SKILL.md`
- `.agents/skills/kicad-debug-repair/SKILL.md`
- `.agents/skills/kicad-high-speed-and-power-review/SKILL.md`
- `references/senior-review-rules.md`

## 输出格式

必须使用固定结构：

- Executive decision：PASS / PASS_WITH_CONDITIONS / FAIL
- Blocking issues
- Electrical risks
- Manufacturing risks
- Assembly risks
- Maintainability risks
- Required fixes
- Recommended improvements
- Exact commands to re-run
- READY_FOR_PCBA_UPLOAD checklist

## 禁止事项

- 禁止在缺少 ERC/DRC 或存在 error 时给 PASS。
- 禁止把 `PASS_WITH_CONDITIONS` 写成 READY_FOR_PCBA_UPLOAD。
- 禁止替代 datasheet、DFM、装配预览和人工极性/旋转检查。
- 禁止在最终评审中悄悄修改工程文件；如需修复，转交 `kicad-debug-repair`。

## 质量门槛

- 决策必须可追溯到报告、文件、datasheet、板厂规则或用户输入。
- Blocking issues 必须优先列出。
- READY checklist 中任何未满足项必须保持未勾选。
- 必须给出精确 PowerShell 复测命令。

## 示例任务

- “对这个 KiCad 工程做最终高级评审，给 PASS/PASS_WITH_CONDITIONS/FAIL。”
- “检查这个制造包能不能标记 READY_FOR_PCBA_UPLOAD，并列阻塞项。”
