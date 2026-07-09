# Schematic Review Checklist

- Reference：位号唯一、前缀符合器件类型，不能有 `?` 或重复位号。
- Value：能表达阻值、容值、器件型号或功能；不能用含糊占位符进入发布。
- Footprint：每个待装配器件必须有封装字段；封装来源必须可追溯。
- Net label：电源、地、接口、复位、时钟、调试和测试信号必须命名清楚。
- 电源符号：power input not driven 必须用真实电源输出或 PWR_FLAG 解释，不得随意放置 PWR_FLAG 掩盖错误。
- 层级标签：sheet pin、hierarchical label 和跨页网络方向必须一致。
- 未连接脚：必须使用 No Connect 或解释连接策略。
- 引脚电气类型：输入、输出、双向、电源输入、电源输出必须匹配 datasheet。
- 连接器：必须确认 pin 1、机械方向、屏蔽壳、固定脚、ESD 和测试策略。
- 去耦电容：每个 IC 电源域必须有本地去耦，容值、电压、封装和布局要求待 PCB 阶段确认。
