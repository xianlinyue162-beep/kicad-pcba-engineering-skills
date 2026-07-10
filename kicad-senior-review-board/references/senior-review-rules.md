# Senior Review Rules

## Decision Priority

Apply the first matching state:

| Priority | State | Exact condition |
|---:|---|---|
| 1 | `FAIL` | Available evidence demonstrates an active ERC/DRC error, BOM/CPL inconsistency, invalid footprint/pin mapping, unsafe unresolved electrical/layout condition, invalid manufacturing artifact, or another explicit requirement violation. |
| 2 | `NOT_READY_FOR_PCBA_UPLOAD` | No demonstrated failure currently takes precedence, but mandatory evidence, reports, board-house constraints, assembly data, or release artifacts are missing/stale, so upload readiness cannot be established. |
| 3 | `PASS_WITH_CONDITIONS` | Required evidence is sufficient to judge the requested scope and no blocking defect remains, but documented non-blocking warnings, DFM/assembly review, or accepted conditions still require closure. |
| 4 | `PASS` | Required evidence is complete for the requested scope, active errors are zero, warnings/exclusions are reviewed, outputs are internally consistent, and no open condition blocks the claim. |

When both a demonstrated defect and missing evidence exist, report `FAIL` and list the evidence gaps separately. Missing evidence alone is not proof that the design violates a requirement.

## Upload Readiness

- `READY_FOR_PCBA_UPLOAD = true` requires `PASS` plus every release checklist item verified against the selected variant, target fabricator/assembler, and current output manifest.
- `PASS_WITH_CONDITIONS`, `FAIL`, and `NOT_READY_FOR_PCBA_UPLOAD` always imply `READY_FOR_PCBA_UPLOAD = false`.
- Successful CLI export, clean ERC/DRC, or supplier-formatted CSV files are necessary evidence, not sufficient proof of readiness.
- Final review records exclusions, ignored checks, DNP/variant policy, Gerber layer manifest, BOM/CPL reference-set comparison, and required human rotation/polarity/DFM checks.

The final review gives decisions and repair requirements; it does not silently modify engineering files.
