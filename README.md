# KiCad PCBA Engineering Skills

This repository packages a repo-scoped Codex skill suite for KiCad 10.x PCB/PCBA engineering work. It includes the routing skill, task-specific subskills, review checklists, and a KiCad CLI automation script.

本仓库开源一套 KiCad 10.x PCB/PCBA 工程用 Codex Skills，包含总入口、10 个子技能、审查清单和 `kicad-cli` 自动检查脚本。

## What Is Included

- `kicad-pcba-engineering-suite`: one entry point that routes KiCad/PCB/PCBA tasks to the right subskill.
- `kicad-requirements-architect`: requirements, interfaces, power tree, and acceptance criteria.
- `kicad-schematic-engineer`: schematic review and ERC (Electrical Rules Check, 电气规则检查) workflow.
- `kicad-pcb-layout-engineer`: PCB layout, routing, and DRC (Design Rules Check, 设计规则检查) workflow.
- `kicad-library-engineer`: symbol, footprint, KLC (KiCad Library Convention, KiCad 库规范), and 3D model strategy.
- `kicad-pcba-release-engineer`: Gerber, drill, BOM, CPL/positions, and assembly release workflow.
- `kicad-cli-automation`: official `kicad-cli` check/export automation.
- `kicad-demo-miner`: official demo learning and anti-pattern extraction.
- `kicad-debug-repair`: report-driven ERC/DRC/library/path repair workflow.
- `kicad-high-speed-and-power-review`: USB, clock, switch-mode power, differential pair, high-current, motor, and analog-front-end review.
- `kicad-senior-review-board`: final senior review and PASS / PASS_WITH_CONDITIONS / FAIL decision rules.

## Installation

Clone this repository, then copy the skill folders into your Codex skills directory:

```powershell
git clone https://github.com/xianlinyue162-beep/kicad-pcba-engineering-skills.git
Copy-Item .\kicad-pcba-engineering-skills\kicad-* "$env:USERPROFILE\.codex\skills\" -Recurse
```

For repo-scoped use, place the folders under your project at:

```text
.agents/skills/
```

Then select `kicad-pcba-engineering-suite` as the first entry point.

## Scope Boundary

These files are agent workflow instructions and automation helpers. They do not include KiCad official documentation, official libraries, demo projects, datasheets, generated manufacturing packages, or proprietary board designs. Any real PCBA release conclusion still needs project-local evidence, datasheets, board-house rules, and repeatable `kicad-cli` ERC/DRC checks.

## License

Released under the MIT License. See [LICENSE](LICENSE).

---

# Repo-Scoped KiCad Skills

本目录把当前 KiCad 10.x 学习资料库转化为仓库级 Codex Skills。每个 Skill 只负责一个稳定工作流，并通过本仓库的 `docs/`、`official-libs/`、`examples/`、datasheet 或用户输入建立证据链。

## Source Index

| 资料路径 | 当前用途 | 索引结果 |
|---|---|---:|
| `docs/official-getting-started/` | KiCad 工程入口、原理图到 PCB 的官方流程 | 1 个 PDF |
| `docs/official-schematic-editor/` | 原理图编辑、层级、ERC | 1 个 PDF |
| `docs/official-pcb-editor/` | PCB 编辑、布局布线、DRC | 1 个 PDF |
| `docs/official-cli/` | `kicad-cli` 命令行接口 | 1 个 PDF |
| `docs/file-format-specs/` | `.kicad_sch`、`.kicad_pcb`、S-expression 格式 | 3 个 HTML |
| `docs/klc-library-convention/` | KLC symbol/footprint/library 规则 | 3 个 HTML |
| `docs/fab-house-rules/` | 板厂规则、JLCPCB 常用能力与 PCBA BOM/CPL | 4 个 Markdown |
| `docs/fabrication-outputs/` | ERC/DRC 和制造输出流程 | 1 个 Markdown |
| `examples/kicad-source/demos/` | 官方 demo 学习样例 | 746 个文件，含 36 个 `.kicad_pro` |
| `official-libs/kicad-symbols/` | 官方符号库参考 | 22784 个文件 |
| `official-libs/kicad-footprints/` | 官方封装库参考 | 15496 个文件 |
| `official-libs/kicad-templates/` | 官方模板和图框参考 | 177 个文件 |
| `automation/` | 既有 KiCad 自动检查脚本 | 2 个文件 |

## Skill List

| Skill | 稳定工作流 | 是否生成 KiCad 文件 | 是否有脚本 |
|---|---|---|---|
| `kicad-pcba-engineering-suite` | 一键总入口，路由/综合调用全部 KiCad 子技能 | 否，负责路由和综合 | 否 |
| `kicad-requirements-architect` | 需求到 PCBA 工程规格 | 否，只生成规格 | 否 |
| `kicad-schematic-engineer` | `.kicad_sch` 创建/审查 | 可生成/修改原理图 | 否 |
| `kicad-pcb-layout-engineer` | `.kicad_pcb` 布局/审查 | 可生成/修改 PCB | 否 |
| `kicad-library-engineer` | symbol/footprint/library 创建/审查 | 可生成/修改库 | 否 |
| `kicad-pcba-release-engineer` | PCBA 制造包发布 | 生成输出包，不改设计为主 | 否 |
| `kicad-cli-automation` | `kicad-cli` 检查和导出 | 生成报告/制造输出 | 是 |
| `kicad-demo-miner` | 从 demo 抽取学习模式 | 否，只分析 | 否 |
| `kicad-debug-repair` | ERC/DRC/封装/库路径/格式修复 | 可最小修改工程 | 否 |
| `kicad-high-speed-and-power-review` | USB/晶振/电源/差分/大电流专项审查 | 否，只审查 | 否 |
| `kicad-senior-review-board` | 最终高级工程评审 | 否，只评审和决策 | 否 |

## Common Rules

- 默认中文输出；英文术语首次出现时补中文解释。
- 任何设计结论必须可追溯到本仓库资料、datasheet 或用户输入。
- 不得伪造 datasheet、MPN、封装、引脚定义或板厂规则。
- 修改 KiCad 文件后必须运行或给出 ERC/DRC/kicad-cli 复测命令。
- 存在 ERC error 或 DRC error 时不得标记 `READY_FOR_PCBA_UPLOAD`。
- 官方 demo 只能作为学习样例，必须说明适用边界。

## Automation Entry

```powershell
PowerShell -ExecutionPolicy Bypass -File .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 .\path\to\project.kicad_pro
```

warning 严格模式：

```powershell
PowerShell -ExecutionPolicy Bypass -File .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 .\path\to\project.kicad_pro -FailOnWarnings
```

## One-Click Entry

在 Skill 选择器中优先选择 `kicad-pcba-engineering-suite`。它会按任务自动路由到 10 个子 Skill；当用户明确要求“全流程”“调用所有技能”或“最终总审”时，会综合加载并应用全部相关规则。
