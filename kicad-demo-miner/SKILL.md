---
name: kicad-demo-miner
description: "触发：用户要从 KiCad 官方 demos 或 golden PCBA projects 中抽取可学习模式、分类、模板或反面案例时使用；不触发：用户要直接复制 demo、发布制造包、修复工程或做 datasheet 级结论时。"
---

# KiCad Demo Miner

## 触发条件

- 用户要求学习官方 demo 的原理图结构、PCB 结构或制造输出组织。
- 用户要对 `examples/kicad-source/demos/` 或 `examples/golden-pcba-projects/` 分类。
- 用户想找可复用模板或反面案例。

## 不应触发的情况

- 用户要求生成真实 PCBA 设计而不是学习模式。
- 用户要求把 demo 的电路、引脚或封装直接用于量产项目。
- 用户要求修复 ERC/DRC 或发布制造包。

## 输入要求

- 目标学习方向：层级原理图、USB、PMIC、电源树、连接器、复杂板、高速接口、制造输出等。
- 可选 demo 路径或项目名。
- 学习输出粒度：分类、结构提炼、模板、反面案例或对照表。

## 工作流程

1. 读取 demo 索引和 golden 项目索引。
2. 按项目规模、接口类型、层级结构、库用法、制造输出和风险分类。
3. 提炼适合学习的原理图结构。
4. 提炼适合学习的 PCB 结构。
5. 标出反面案例或不应直接复用的地方。
6. 给出可复用模板，但必须写适用边界。

## 必查资料路径

- `examples/kicad-source/demos/DEMO_INDEX.md`
- `examples/golden-pcba-projects/PROJECT_INDEX.md`
- `examples/kicad-source/demos/`
- `docs/official-getting-started/getting_started_in_kicad_10.0.pdf`
- `references/demo-mining-rules.md`

## 输出格式

- Demo 分类
- 适合学习的原理图结构
- 适合学习的 PCB 结构
- 反面案例
- 可复用模板
- 适用边界
- 不可替代的资料

## 禁止事项

- 禁止把 demo 当成无条件最佳实践。
- 禁止把 demo 中的 MPN、封装、引脚或走线策略直接转成用户项目结论。
- 禁止忽略 demo 年代、器件停产、私有库和板厂差异。
- 禁止把只有仿真或无 PCB 的 demo 说成 PCBA 制造样例。

## 质量门槛

- 每个模式必须写明来自哪个 demo。
- 每个可复用模板必须写适用边界和需要重新确认的资料。
- 至少包含一个“不要直接照抄”的反面提示。
- 对高速、电源、RF、USB、连接器必须提示 datasheet 和板层参数。

## 示例任务

- “从官方 demos 里找适合学习层级原理图的结构，并说明不能照抄的地方。”
- “提炼 StickHub、RoyalBlue54L 和 Jetson baseboard 的 PCBA 学习模板。”
