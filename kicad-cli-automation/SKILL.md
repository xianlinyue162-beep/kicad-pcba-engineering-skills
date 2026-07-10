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
- 可选：`-OutputDir` 指定脚本专用输出目录，`-FailOnWarnings` 控制 warning/复核条件是否导致失败。
- 可选：`-Variant`、`-JobsetPath`/`-JobsetOutput`、`-AssemblyProvider Generic|JLCPCB`、`-AssemblyPartField`、`-IncludeDnp`。

## 工作流程

1. 自动定位同目录同 basename 的 `.kicad_sch` 和 `.kicad_pcb`；若只有一个候选文件，也可使用。
2. 创建带 ownership marker 的专用输出目录；重跑时只删除上一版 `output-manifest.json` 登记的文件，拒绝项目根目录、文件系统根目录和非本脚本所有的非空目录。
3. 运行 ERC；运行带 schematic parity 和 zone refill 的 DRC。按 `excluded` 属性分别统计 active error、active warning 和 exclusion，并记录 ignored checks。
4. 导出 schematic PDF、原生 BOM/positions；同步应用 variant 和 DNP 策略，再转换为 `assembly-bom.csv`/`assembly-cpl.csv`。只有显式选择 JLCPCB 时才生成对应头格式文件，且仍要求人工旋转/极性/上传预览。
5. 用明确的铜层、双面阻焊、丝印和 `Edge.Cuts` 导出 Gerber，并用 `.gbrjob` 检查层数、文件存在性和 ZIP；检查 Drill、map、report 和 ZIP。
6. 若传入 `.kicad_jobset`，用 `--stop-on-error` 运行指定 destination；jobset 自定义输出仍按其自身定义审查。
7. 生成 `check_summary.json` 和带 SHA-256 的 `output-manifest.json`，再按退出码规则返回。

## 证据入口

- 从当前 Skill 目录解析并读取 `../kicad-pcba-engineering-suite/references/source-map.md`，核对当前 KiCad 10.x CLI 选项和制造输出要求。
- 使用 `scripts/run-kicad-check.ps1`，并读取 `references/cli-automation-rules.md`。
- 将项目的 `check_summary.json`、`output-manifest.json`、ERC/DRC JSON 和命令日志作为本次运行证据；不得用旧报告替代当前运行。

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
- 禁止把原生 `positions.csv` 直接称为供应商可上传 CPL。
- 禁止盲目删除用户工程或共享输出；没有有效 ownership marker/manifest 时必须拒绝清理。

## 质量门槛

- 必须创建 `scripts/run-kicad-check.ps1`。
- 输入 `.kicad_pro` 后必须自动定位 `.kicad_sch` 和 `.kicad_pcb`。
- 必须输出 ERC/DRC JSON、PDF、原生与标准化 BOM/CPL、Gerber/Drill ZIP、summary 和 manifest。
- Gerber 必须验证所有铜层、`Edge.Cuts`、F/B.Mask 和 `.gbrjob` 中列出的非空文件；Drill 必须验证 Excellon、map 和 report。
- ERC/DRC error、BOM/CPL 位号不一致和制造输出验证失败必须返回非零；warning 是否失败由参数控制。

## 示例任务

- “对这个 `.kicad_pro` 跑完整 kicad-cli 检查并导出制造文件。”
- “生成一个 PowerShell 命令，warning 不失败，但 error 必须失败。”
