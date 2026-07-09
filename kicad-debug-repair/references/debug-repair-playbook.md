# Debug Repair Playbook

- hole_clearance：优先检查目标板厂孔间距规则、连接器 datasheet、pad/via/NPTH/PTH 关系；不能简单缩小规则。
- unconnected pin：确认是故意未连、No Connect 缺失、网名错误还是层级标签不匹配。
- power input not driven：检查电源输出器件、PWR_FLAG 是否合理、隐藏电源脚和电源域命名。
- missing footprint：检查 symbol Footprint 字段、库表、项目相对路径和官方/项目库来源。
- duplicate reference：重新注释原理图，保持 PCB 同步；不要手动制造重复位号。
- library not found：检查 `sym-lib-table`、`fp-lib-table`、环境变量和项目私有库路径。
- schematic/PCB mismatch：从原理图更新 PCB 或从 PCB 回注前必须确认哪个是权威来源。
