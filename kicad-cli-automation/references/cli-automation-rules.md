# CLI Automation Rules

- Windows PowerShell 默认命令：

```powershell
PowerShell -ExecutionPolicy Bypass -File .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 .\project.kicad_pro
```

- warning 严格模式：

```powershell
PowerShell -ExecutionPolicy Bypass -File .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 .\project.kicad_pro -FailOnWarnings
```

- 退出码：
  - `0`：kicad-cli 命令成功，ERC/DRC error 为 0，且未触发 warning 失败策略。
  - `1`：ERC/DRC error 存在。
  - `2`：kicad-cli 命令执行失败。
  - `3`：`-FailOnWarnings` 已设置且 ERC/DRC warning 存在。

- 自动化报告不能替代 datasheet、封装、装配方向或板厂 DFM 审查。
