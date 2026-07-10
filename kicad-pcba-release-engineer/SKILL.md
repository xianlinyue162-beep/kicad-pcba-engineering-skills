---
name: kicad-pcba-release-engineer
description: "触发：用户要把 KiCad 工程整理成可上传 PCBA 制造包、版本发布或上传前检查时使用；不触发：需求约束、原理图/PCB 首次设计、库制作或单个 ERC/DRC 修复任务。"
---

# KiCad PCBA Release Engineer

## 触发条件

- 用户要求生成 Gerber、Drill、BOM、CPL/positions、schematic PDF、assembly notes、README 或发布包。
- 用户问“能不能上传 PCBA”“是否 READY_FOR_PCBA_UPLOAD”。
- 用户要做版本号、制造检查清单和交付资料整理。

## 不应触发的情况

- 原理图或 PCB 尚未完成，仍在设计阶段。
- 主要问题是库、封装、ERC/DRC 根因修复。
- 缺少目标板厂、装配方式或 datasheet 时，不能给 READY 结论。

## 输入要求

- `.kicad_pro`、根 `.kicad_sch`、`.kicad_pcb` 和最新 ERC/DRC 报告。
- 目标板厂、层数、板厚、铜厚、阻焊颜色、表面处理、装配面、DNP 和版本号。
- BOM 字段策略：Designator、Comment/Value、Footprint、MPN、LCSC、Datasheet、DNP。
- 装配注意事项、极性、pin 1、连接器方向、手焊件、测试点和打样数量。

## 工作流程

1. 运行 ERC 和 DRC；DRC 必须包含 schematic parity。
2. 若存在 ERC error 或 DRC error，停止 READY 结论，转交 `kicad-debug-repair`。
3. 绑定 release variant、DNP 策略、装配供应商和料号字段，再导出 schematic PDF、BOM、CPL/positions、Gerber、Drill。
4. 生成 assembly notes、README、版本号和制造检查清单。
5. 检查 manifest/hash、Gerber 必需层、Drill、BOM/CPL 完整位号集合、DNP、装配面、极性、旋转、连接器方向和机械风险。供应商格式转换只证明 schema，不证明上传接受。
6. 输出 `READY_FOR_PCBA_UPLOAD` checklist；未满足项必须保持未勾选。

## 证据入口

- 从当前 Skill 目录解析并读取 `../kicad-pcba-engineering-suite/references/source-map.md`，按需打开 KiCad CLI、制造输出和目标供应商实时规则。
- 使用 sibling Skill 中的 `../kicad-cli-automation/scripts/run-kicad-check.ps1`，不要假设当前工作目录存在 `.agents/skills/`。
- 读取 `references/pcba-release-checklist.md`。
- 项目本地证据至少包括 ERC/DRC JSON、输出 manifest、BOM/CPL、装配说明、版本、关键 datasheet 和下单参数记录。

## 输出格式

- Release version
- Generated outputs
- ERC/DRC status
- BOM/CPL status
- Assembly notes
- README content summary
- Manufacturing checklist
- Blocking issues
- READY_FOR_PCBA_UPLOAD checklist
- Exact commands to re-run

## 禁止事项

- 禁止存在 ERC error 或 DRC error 仍标记为 `READY_FOR_PCBA_UPLOAD`。
- 禁止把 BOM/CPL 导出成功等同于装配厂接受。
- 禁止伪造 LCSC、MPN、Datasheet 或装配旋转。
- 禁止压缩、移动或重命名用户原始资料目录。

## 质量门槛

- 必须生成或要求生成：Gerber、Drill、BOM、CPL/positions、schematic PDF、assembly notes、README 和版本号。
- 所有 error 为 0；warning 必须审查并说明是否接受。
- BOM 与 CPL 位号一致，DNP 和手焊件策略一致。
- 发布结论必须区分 `PASS`、`PASS_WITH_CONDITIONS`、`FAIL` 和 `NOT_READY_FOR_PCBA_UPLOAD`；READY 仅可附着于完整 `PASS`。

## 示例任务

- “把这个 KiCad 工程整理成 JLCPCB 可上传的 PCBA 包，列出版本和清单。”
- “检查这些制造输出是否可以标记 READY_FOR_PCBA_UPLOAD。”
