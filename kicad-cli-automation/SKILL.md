---
name: kicad-cli-automation
description: "触发：用户要用 kicad-cli 自动运行 ERC/DRC、导出 PDF/BOM/CPL/Gerber/Drill 或生成检查报告时使用；不触发：用户需要人工工程判断、原理图/PCB 设计、库制作或 datasheet 选型时。"
---

# KiCad CLI Automation

## 触发条件

- 用户提供 `.kicad_pro` 并要求自动检查、导出或生成制造输出。
- 用户要求运行 ERC、DRC、schematic PDF、BOM、positions、Gerber、Drill。
- 用户需要可复测的 PowerShell 命令和退出码策略。

## 不应触发的情况

- 需要先定义需求、画原理图、布局 PCB 或修复根因。
- 需要判断 datasheet、封装、电气风险或可制造性风险。
- 用户只问概念，不需要运行命令或生成文件。

## 输入要求

- 一个 `.kicad_pro` 文件。
- KiCad 10.x 的 `kicad-cli` 可执行文件；优先 PATH，其次 `C:\Program Files\KiCad\10.0\bin\kicad-cli.exe`。
- 可选：`-OutputDir` 指定输出目录，`-FailOnWarnings` 控制 warning 是否导致失败。

## 工作流程

1. 自动定位同目录同 basename 的 `.kicad_sch` 和 `.kicad_pcb`；若只有一个候选文件，也可使用。
2. 运行 ERC，输出 `reports/erc.json`。
3. 运行 DRC，启用 schematic parity，输出 `reports/drc.json`。
4. 导出 `schematic.pdf`、`bom.csv`、`positions.csv`。
5. 导出 Gerber 和 Drill，并压缩为 `gerbers.zip`、`drill.zip`。
6. 生成 `check_summary.json`，记录命令、退出码、路径和 ERC/DRC 统计。
7. 按退出码规则返回结果。

## 必查资料路径

- `docs/official-cli/cli_10.0.pdf`
- `docs/fabrication-outputs/README.md`
- `automation/check_kicad_project.ps1`
- `scripts/run-kicad-check.ps1`
- `references/cli-automation-rules.md`

## 输出格式

- Command
- KiCad CLI version/path
- Located schematic/board
- Generated files
- ERC summary
- DRC summary
- Exit code
- Next action

## 禁止事项

- 禁止把自动导出成功解释为 datasheet 合规或板厂可装配。
- 禁止忽略 `kicad-cli` 非零退出码。
- 禁止在 ERC/DRC error 存在时返回 READY 发布结论。
- 禁止盲目删除用户工程文件；脚本只清理目标输出目录中的已知输出。

## 质量门槛

- 必须创建 `scripts/run-kicad-check.ps1`。
- 输入 `.kicad_pro` 后必须自动定位 `.kicad_sch` 和 `.kicad_pcb`。
- 必须输出 `reports/erc.json`、`reports/drc.json`、`schematic.pdf`、`bom.csv`、`positions.csv`、`gerbers.zip`、`drill.zip`。
- ERC/DRC error 必须失败；warning 是否失败由参数控制。

## 示例任务

- “对这个 `.kicad_pro` 跑完整 kicad-cli 检查并导出制造文件。”
- “生成一个 PowerShell 命令，warning 不失败，但 error 必须失败。”
