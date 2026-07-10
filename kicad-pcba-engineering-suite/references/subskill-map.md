# KiCad Suite Subskill Map

## 子 Skill 清单

| Skill | 角色 | 主要文件 |
|---|---|---|
| `kicad-requirements-architect` | 需求到工程规格 | `SKILL.md`、`references/requirements-checklist.md` |
| `kicad-schematic-engineer` | 原理图创建/审查 | `SKILL.md`、`references/schematic-review-checklist.md` |
| `kicad-pcb-layout-engineer` | PCB 布局/审查 | `SKILL.md`、`references/pcb-layout-checklist.md` |
| `kicad-library-engineer` | KiCad 库工程 | `SKILL.md`、`references/library-klc-checklist.md` |
| `kicad-pcba-release-engineer` | PCBA 发布 | `SKILL.md`、`references/pcba-release-checklist.md` |
| `kicad-cli-automation` | 自动化检查和导出 | `SKILL.md`、`scripts/run-kicad-check.ps1` |
| `kicad-demo-miner` | 官方 demo 学习模式提炼 | `SKILL.md`、`references/demo-mining-rules.md` |
| `kicad-debug-repair` | 报告驱动修复 | `SKILL.md`、`references/debug-repair-playbook.md` |
| `kicad-high-speed-and-power-review` | 高速/电源专项审查 | `SKILL.md`、`references/high-speed-power-review.md` |
| `kicad-senior-review-board` | 最终高级评审 | `SKILL.md`、`references/senior-review-rules.md` |

## 加载策略

- 单点任务只读取对应子 Skill。
- 跨域任务读取 2-3 个相关子 Skill。
- “调用所有技能”或“全流程总审”读取全部 10 个子 Skill 的 `SKILL.md`，再按报告或资料缺口选择 references。

## 全流程阻塞规则

- 需求不清先停在需求阶段。
- 缺 datasheet、MPN、引脚定义或封装来源时，不能继续给确定性设计结论。
- ERC/DRC error 存在时，必须先修复，不能发布。
- warning 可以进入条件通过，但必须记录解释和复测命令。
- 已有证据证明工程或制造违规时为 `FAIL`；只有关键证据/输出不完整且尚未证实违规时为 `NOT_READY_FOR_PCBA_UPLOAD`。
- `READY_FOR_PCBA_UPLOAD` 只能由发布 Skill 和最终评审 Skill 在证据齐全时给出。
