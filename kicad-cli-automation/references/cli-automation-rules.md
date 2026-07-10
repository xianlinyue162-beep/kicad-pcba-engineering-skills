# CLI Automation Rules

## Commands

Windows PowerShell 默认命令：

```powershell
PowerShell -ExecutionPolicy Bypass -File .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 .\project.kicad_pro
```

- warning 严格模式：

```powershell
PowerShell -ExecutionPolicy Bypass -File .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 .\project.kicad_pro -FailOnWarnings
```

指定 variant 和 JLCPCB 头格式：

```powershell
PowerShell -NoProfile -ExecutionPolicy Bypass -File `
  .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 `
  .\project.kicad_pro `
  -Variant Prototype-A `
  -AssemblyProvider JLCPCB `
  -AssemblyPartField Auto
```

运行项目 jobset：

```powershell
PowerShell -NoProfile -ExecutionPolicy Bypass -File `
  .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 `
  .\project.kicad_pro `
  -JobsetPath .\release.kicad_jobset `
  -JobsetOutput Manufacturing
```

## Parameters

- `-OutputDir`：视为一次运行的专用目录。目录非空且没有有效 ownership marker/manifest 时脚本拒绝执行；不得指向项目目录或其祖先。
- `-Variant`：同一名称传给 schematic PDF、BOM、positions 和 Gerber。Drill 在 KiCad 10 CLI 中没有 variant 参数。
- `-AssemblyPartField Auto`：按 `LCSC Part #`、`JLCPCB Part #`、`LCSC`、`JLC` 顺序发现已有字段；找不到时使用兼容的空 `LCSC` 列。也可传入项目真实字段名。
- `-AssemblyProvider Generic`：仅生成供应商中立的 `assembly-bom.csv` 和 `assembly-cpl.csv`。
- `-AssemblyProvider JLCPCB`：额外生成 `jlcpcb-bom.csv` 与 `jlcpcb-cpl.csv`。这里只保证头、单位和位号集合，不能替代旋转/极性、料号匹配和上传预览。
- `-IncludeDnp`：显式保留 DNP；默认 BOM 和 positions 都使用 `--exclude-dnp`。
- `-UseBoardPlotSettings`：使用 PCB 已保存的 plot selection。仍会执行 `.gbrjob` 完整性检查，因此缺层会失败。
- `-JobsetPath`/`-JobsetOutput`：运行已存在的 `.kicad_jobset` 及可选 destination；jobset 定义的额外输出不自动等同于已验证制造包。

## Output Contract

- 默认目录：`<project>/reports/kicad-check/<variant-or-default>/`。
- `check_summary.json`：CLI 版本、命令退出码、active error/warning、exclusion、ignored checks、制造验证和自动化状态。
- `output-manifest.json`：本次生成文件的相对路径、字节数和 SHA-256；下一次重跑只清理这里登记的文件。
- Gerber：从板文件发现 active copper layers，再加 F/B.Mask、F/B.SilkS、Edge.Cuts；用 `.gbrjob` 校验铜层数、Profile、双面阻焊和实际文件。
- Assembly：保留原生 `bom.csv`/`positions.csv`，另生成标准化 assembly 文件并比较完整位号集合。

## Exit Codes

- `0`：CLI 和制造验证通过；可能仍为 `PASS_WITH_CONDITIONS`，因为普通 warning 默认不改变退出码。
- `1`：active ERC/DRC error 存在。
- `2`：`kicad-cli` 或 jobset 命令失败。
- `3`：设置 `-FailOnWarnings` 后发现 ERC/DRC warning 或制造复核条件。
- `4`：制造输出验证失败，例如缺 Gerber 层、ZIP/Drill 不完整或 BOM/CPL 位号不一致。

- 自动化报告不能替代 datasheet、封装、装配方向或板厂 DFM 审查。
