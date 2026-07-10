---
name: kicad-pcba-engineering-suite
description: "KiCad 10.x PCBA 工程总入口，用于一键选择并路由/综合调用本套 KiCad 子技能。触发：用户说 KiCad 总入口、调用所有 KiCad 技能、全流程 PCBA、从需求到制造、最终总审、帮我选该用哪个 KiCad Skill；不触发：非 KiCad/PCB/PCBA 任务。"
---

# KiCad PCBA Engineering Suite

## 目标

作为本套 KiCad 10.x PCBA Skills 的总入口。被用户显式选择或触发后，先判断任务类型，再读取并执行对应子 Skill 的规则；当用户要求“全流程”“调用所有技能”或“最终总审”时，按全套流程综合所有相关子 Skill。

## 子 Skill 位置

优先使用当前仓库副本：

```text
<your-project>/.agents/skills/
```

若在其他目录被全局选中，使用已安装副本：

```text
<home>/.codex/skills/
```

所有 sibling Skill 和 reference 路径都从当前 `SKILL.md` 所在目录解析，不依赖调用时的工作目录。工程证据先从 `references/source-map.md` 选择官方来源，再叠加当前项目的 datasheet、板厂规则、报告和用户输入。

## 路由规则

按用户意图选择子 Skill：

| 意图 | 子 Skill |
|---|---|
| 需求、规格、接口表、电源树、验收标准 | `kicad-requirements-architect` |
| 原理图、`.kicad_sch`、ERC、未连接脚、电源输入 | `kicad-schematic-engineer` |
| PCB、`.kicad_pcb`、DRC、布局、线宽线距、铜皮、差分对 | `kicad-pcb-layout-engineer` |
| symbol、footprint、KLC、封装过滤器、3D 模型 | `kicad-library-engineer` |
| Gerber、Drill、BOM、CPL、上传 PCBA、版本发布 | `kicad-pcba-release-engineer` |
| `kicad-cli` 自动检查、导出、报告 | `kicad-cli-automation` |
| 官方 demo 学习、分类、模板、反面案例 | `kicad-demo-miner` |
| 修复 ERC/DRC/封装/库路径/格式问题 | `kicad-debug-repair` |
| USB、晶振、开关电源、差分对、大电流、电机驱动、模拟前端 | `kicad-high-speed-and-power-review` |
| 最终高级评审、四态结论、READY_FOR_PCBA_UPLOAD | `kicad-senior-review-board` |

详细映射见 `references/subskill-map.md`；工程来源入口见 `references/source-map.md`。

## 全流程模式

当用户明确要求“调用所有技能”“完整 PCBA 流程”“从需求到制造”“最终总审”时，按此顺序执行：

1. 用 `kicad-requirements-architect` 约束需求。
2. 用 `kicad-library-engineer` 检查缺失 symbol/footprint/library。
3. 用 `kicad-schematic-engineer` 生成或审查原理图。
4. 用 `kicad-pcb-layout-engineer` 生成或审查 PCB。
5. 用 `kicad-cli-automation` 运行 ERC/DRC 和导出。
6. 若报告有 error，用 `kicad-debug-repair` 先修复。
7. 对 USB/电源/高速/大电流/模拟风险，用 `kicad-high-speed-and-power-review` 专项审查。
8. 若用户要学习模式或模板，用 `kicad-demo-miner` 对照 demo。
9. 用 `kicad-pcba-release-engineer` 整理制造输出。
10. 用 `kicad-senior-review-board` 给最终 PASS / PASS_WITH_CONDITIONS / FAIL / NOT_READY_FOR_PCBA_UPLOAD。

## 使用纪律

- 默认中文输出；英文工程术语首次出现时补中文解释。
- 不伪造 datasheet、MPN、封装、引脚定义或板厂规则。
- 修改 KiCad 文件后必须运行或给出 ERC/DRC/kicad-cli 复测命令。
- 存在 ERC error 或 DRC error 时，不得标记 `READY_FOR_PCBA_UPLOAD`。
- 缺少关键证据但未证实违规时使用 `NOT_READY_FOR_PCBA_UPLOAD`；不要把证据不足误写为 `FAIL`。
- 不把官方 demo 当成无条件最佳实践。

## 输出方式

普通任务输出：

- 选择的子 Skill
- 选择原因
- 需要读取的资料/报告
- 执行结果
- 下一步命令或审查项

全流程任务输出：

- Workflow stage
- 子 Skill 调用清单
- Blocking issues
- Electrical risks
- Manufacturing risks
- Assembly risks
- Required fixes
- Exact commands to re-run
- READY_FOR_PCBA_UPLOAD checklist

## 示例任务

- “使用 KiCad 总入口，帮我判断这个任务该调用哪个 Skill。”
- “选中这个总入口，调用所有 KiCad 技能，对这个工程做完整 PCBA 上传前审查。”
