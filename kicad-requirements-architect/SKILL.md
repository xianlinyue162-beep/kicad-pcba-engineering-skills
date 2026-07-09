---
name: kicad-requirements-architect
description: "触发：用户要把产品想法、模块需求或接口需求转成 KiCad PCBA 工程规格时使用；不触发：用户已经要求具体编辑 .kicad_sch/.kicad_pcb、修复 ERC/DRC 或导出制造包时，应转交对应工程 Skill。"
---

# KiCad Requirements Architect

## 触发条件

- 用户描述一个待设计 PCBA，但缺少工程规格、接口表、电源树或验收标准。
- 用户要求“先规划”“先约束需求”“把需求变成 KiCad 项目规格”。
- 用户给出芯片、模块或连接器清单，需要判断还缺哪些 datasheet (数据手册) 和板厂条件。

## 不应触发的情况

- 已有 `.kicad_sch` 或 `.kicad_pcb` 要直接审查或修改。
- 只需要跑 `kicad-cli`、ERC (Electrical Rules Check，电气规则检查) 或 DRC (Design Rules Check，设计规则检查)。
- 用户只要求库符号、封装或制造输出。

## 输入要求

- 功能目标、使用场景、环境条件、尺寸/安装约束、目标成本和数量。
- 电源输入范围、负载电流、接口清单、信号速率、连接器方向、测试/调试需求。
- 已确认的 datasheet、MPN (Manufacturer Part Number，制造商料号)、模块资料、目标板厂和装配方式。
- 若信息缺失，必须列为待确认，不得补造。

## 工作流程

1. 把用户目标拆成系统功能块，给出功能框图。
2. 建接口表：信号名、方向、电平、速率、连接器/测试点、ESD (Electrostatic Discharge，静电放电) 需求。
3. 建电源树：输入保护、DC/DC、LDO、负载、估算电流、上电顺序和热风险。
4. 建关键器件清单：只写已确认来源；未确认的只列候选类别和待确认资料。
5. 建风险清单：电气、机械、制造、装配、供应链、测试和认证。
6. 建待确认 datasheet 列表和验收标准。
7. 输出下一步路由：原理图、库、PCB、高速/电源审查或发布 Skill。

## 必查资料路径

- `docs/official-getting-started/getting_started_in_kicad_10.0.pdf`
- `docs/fab-house-rules/README.md`
- `docs/fab-house-rules/jlcpcb/pcb_capabilities.md`
- `docs/fabrication-outputs/README.md`
- `examples/golden-pcba-projects/PROJECT_INDEX.md`
- `official-libs/kicad-templates/`
- `references/requirements-checklist.md`

## 输出格式

必须使用以下结构：

- 功能框图
- 接口表
- 电源树
- 关键器件清单
- 风险清单
- 待确认 datasheet 列表
- 验收标准
- 下一步建议 Skill

## 禁止事项

- 禁止直接画板或承诺可制造，必须先完成需求约束。
- 禁止伪造 datasheet、MPN、封装、引脚定义或板厂规则。
- 禁止把 demo 里的连接直接复制成用户项目结论。
- 禁止把“估算”写成“已验证”。

## 质量门槛

- 每个关键器件要么有 datasheet/MPN 来源，要么明确标为待确认。
- 每个外部接口必须有方向、电平/速率、连接器或测试策略。
- 电源树必须覆盖输入保护、主要转换级、负载和热风险。
- 验收标准必须可测试，可转交原理图和 PCB 工程。

## 示例任务

- “我要做一个 ESP32-S3 环境传感器板，先帮我整理 KiCad 设计规格，不要直接画图。”
- “把这个 USB-C 供电的小型控制板需求转成接口表、电源树和验收标准。”
