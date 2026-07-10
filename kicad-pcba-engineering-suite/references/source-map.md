# KiCad Engineering Source Map

Use this file as the stable evidence entry point. It records authoritative locations without redistributing third-party manuals, libraries, demos, or vendor rules. Verify live vendor capabilities at order time and record the exact revision/date used in the project review.

Last reviewed: 2026-07-10. Primary KiCad scope: 10.0.

## KiCad Documentation

| Topic | Authoritative source | Use |
|---|---|---|
| Getting started and fabrication flow | [KiCad 10 Getting Started](https://docs.kicad.org/10.0/en/getting_started_in_kicad/getting_started_in_kicad.html) | Project flow, ERC/DRC, fabrication-output baseline |
| Schematic editor | [KiCad 10 Schematic Editor](https://docs.kicad.org/10.0/en/eeschema/eeschema.html) | Hierarchy, symbol fields, ERC, BOM |
| PCB editor | [KiCad 10 PCB Editor](https://docs.kicad.org/10.0/en/pcbnew/pcbnew.html) | Stackup, rules, zones, DRC, plotting |
| Command line | [KiCad 10 CLI](https://docs.kicad.org/10.0/en/cli/cli.html) | Exact `kicad-cli` commands and options |
| File-format overview | [KiCad developer file formats](https://dev-docs.kicad.org/en/file-formats/) | Versioned S-expression format entry point |
| Schematic format | [Schematic file format](https://dev-docs.kicad.org/en/file-formats/sexpr-schematic/) | `.kicad_sch` structure |
| PCB format | [Board file format](https://dev-docs.kicad.org/en/file-formats/sexpr-pcb/) | `.kicad_pcb` structure |
| Library convention | [KiCad Library Convention](https://klc.kicad.org/) | Official-library contribution rules; not a universal replacement for project requirements |

## Official Libraries And Demos

| Resource | Authoritative source | Local discovery |
|---|---|---|
| Symbols | [KiCad symbols repository](https://gitlab.com/kicad/libraries/kicad-symbols) | KiCad path variable `${KICAD10_SYMBOL_DIR}` or a user-supplied checkout |
| Footprints | [KiCad footprints repository](https://gitlab.com/kicad/libraries/kicad-footprints) | KiCad path variable `${KICAD10_FOOTPRINT_DIR}` or a user-supplied checkout |
| Templates | [KiCad templates repository](https://gitlab.com/kicad/libraries/kicad-templates) | Installed KiCad `share/kicad/template` or a user-supplied checkout |
| Demos | [KiCad source demos](https://gitlab.com/kicad/code/kicad/-/tree/master/demos) | Installed KiCad `share/kicad/demos`, source checkout, or an explicit user path |

Do not claim a demo-specific pattern until the exact project path and source revision are available. Do not treat official-library style as proof that a selected part, footprint, or pin map matches a project datasheet.

## Assembly And Board-House Sources

| Topic | Source | Required handling |
|---|---|---|
| JLCPCB KiCad BOM/CPL workflow | [JLCPCB KiCad export guide](https://jlcpcb.com/help/article/how-to-generate-the-bom-and-centroid-file-from-kicad) | Confirm current headers, units, part-number field, DNP, and variant policy |
| Pick-and-place schema | [JLCPCB Pick & Place file guide](https://jlcpcb.com/help/article/pick-place-file-for-pcb-assembly) | Validate `Designator`, `Mid X`, `Mid Y`, `Rotation`, `Layer`, and mm units |
| BOM/CPL consistency | [JLCPCB preparation recommendations](https://jlcpcb.com/help/article/advice-for-bom-and-cpl-files-preparation) | Compare complete reference-designator sets and inspect unmatched parts |
| Live manufacturing capabilities | Target fabricator/assembler order portal and capability pages | Record the selected process, stackup, copper, drill, mask, finish, panel, and assembly constraints at order time |

Vendor pages are mutable. A project release must record the access date or a controlled project-local snapshot; this repository does not freeze vendor limits.

## Component And Specialized Evidence

- Use the exact manufacturer datasheet revision for pinout, absolute ratings, package drawing, recommended land pattern, thermal data, and application constraints.
- For USB, clocks, switch-mode power, current sensing, motor drive, analog front ends, isolation, high voltage, or EMC, add the relevant manufacturer application note/reference design and state its applicability.
- Treat an alternate distributor page, community footprint, or demo as secondary evidence only.
- For safety spacing, creepage, insulation, EMC, and regulatory conclusions, require the applicable standard and product/environment classification; otherwise mark the conclusion out of scope or `待确认`.

## Project Evidence Record

For every source actually used, capture:

```text
Source: <title>
Revision/date: <revision or access date>
URL or local path: <location>
Applied rule/parameter: <what was used>
Scope/assumption: <where it applies>
```

Minimum release evidence normally includes the project files, ERC/DRC JSON, schematic PDF, BOM, CPL/positions, Gerber/drill manifests, assembly notes, release README, exact KiCad CLI version, target board-house/assembler rules, and critical component/package sources.
