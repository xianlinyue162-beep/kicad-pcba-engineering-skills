# KiCad PCBA Engineering Skills

An open-source Codex skill suite for evidence-based KiCad 10.x PCB/PCBA engineering. The repository contains one routing skill, ten focused subskills, review checklists, and a PowerShell wrapper around the official `kicad-cli`.

本仓库提供一套以证据链和可复测命令为核心的 KiCad 10.x PCB/PCBA Codex Skills，包括总入口、10 个子技能、审查清单和 `kicad-cli` 自动化脚本。

## Included Skills

| Skill | Responsibility |
|---|---|
| `kicad-pcba-engineering-suite` | Route a KiCad task to the appropriate subskill and coordinate full reviews |
| `kicad-requirements-architect` | Requirements, interfaces, power tree, and acceptance criteria |
| `kicad-schematic-engineer` | Schematic creation/review and ERC |
| `kicad-pcb-layout-engineer` | PCB layout/routing review and DRC |
| `kicad-library-engineer` | Symbols, footprints, KLC, and 3D-model strategy |
| `kicad-pcba-release-engineer` | Gerber, drill, BOM, CPL, and release readiness |
| `kicad-cli-automation` | Repeatable official CLI checks and exports |
| `kicad-demo-miner` | Bounded learning from official or user-provided demos |
| `kicad-debug-repair` | Report-driven ERC/DRC/library/path repair |
| `kicad-high-speed-and-power-review` | High-speed, power, thermal, and return-path review |
| `kicad-senior-review-board` | Final cross-domain review and status decision |

## Installation

Clone the repository and copy the `kicad-*` folders into the Codex skills directory:

```powershell
git clone https://github.com/xianlinyue162-beep/kicad-pcba-engineering-skills.git
Copy-Item .\kicad-pcba-engineering-skills\kicad-* "$env:USERPROFILE\.codex\skills\" -Recurse
```

For repository-scoped use, place the same folders under:

```text
.agents/skills/
```

Select `kicad-pcba-engineering-suite` as the entry point. Skill-relative links use sibling folders, so copy the complete `kicad-*` set rather than an isolated subskill when running a full workflow.

## Evidence Model

This repository intentionally does not redistribute KiCad manuals, official libraries, demo projects, datasheets, board-house rule snapshots, or generated manufacturing packages. Instead, the versioned [source map](kicad-pcba-engineering-suite/references/source-map.md) records authoritative URLs, version scope, and local discovery patterns.

For each engineering claim:

1. Start with the source map and select the exact official or vendor source needed for the task.
2. Record the document title, revision/date, URL or local path, and the rule or parameter used.
3. Add project-local evidence such as datasheets, stackup, board-house capabilities, ERC/DRC JSON, BOM/CPL, and user requirements.
4. Mark missing or stale evidence as `待确认`; do not substitute a demo or remembered value.

Official demos are learning inputs only. A demo path must be supplied by the user or discovered from an installed KiCad/source checkout before `kicad-demo-miner` can make demo-specific claims.

## Automation

Run the complete check from a repository-scoped installation:

```powershell
PowerShell -NoProfile -ExecutionPolicy Bypass -File `
  .\.agents\skills\kicad-cli-automation\scripts\run-kicad-check.ps1 `
  .\path\to\project.kicad_pro
```

The script uses a dedicated managed output directory, runs ERC/DRC with schematic parity and zone checks, exports manufacturing files, validates Gerber/drill/BOM/CPL content, and writes a machine-readable manifest. See [CLI automation rules](kicad-cli-automation/references/cli-automation-rules.md) for variants, jobsets, provider-specific outputs, and exit codes.

## Review Status

- `PASS`: required evidence is complete for the requested scope and no blocking issue remains.
- `PASS_WITH_CONDITIONS`: no known blocking defect remains, but explicitly accepted non-blocking conditions still require closure.
- `FAIL`: available evidence demonstrates an engineering, consistency, or manufacturing violation.
- `NOT_READY_FOR_PCBA_UPLOAD`: mandatory evidence or release artifacts are incomplete, so upload readiness cannot yet be established.

`READY_FOR_PCBA_UPLOAD` is only true when the final status is `PASS` and every release checklist item is verified. It is never implied by a successful export alone.

## Scope Boundary

These skills are workflow instructions and automation helpers, not a substitute for datasheets, PCB fabricator/assembler review, DFM feedback, impedance calculations, safety/EMC certification, or human polarity/rotation inspection. Board-house limits are live vendor data and must be rechecked before ordering.

## License

Released under the MIT License. See [LICENSE](LICENSE).
