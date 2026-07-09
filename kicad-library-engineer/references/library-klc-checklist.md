# Library KLC Checklist

- Generic symbol：用于同类器件或无固定厂家器件，不绑定特定 MPN；字段和封装过滤器保持通用。
- Fully specified symbol：绑定具体 MPN/datasheet，可带默认封装、datasheet、制造字段和更严格引脚定义。
- 符号命名：遵守 KLC 命名和库归类，不用供应商营销名替代器件名。
- 引脚：编号、名称、方向、电气类型、隐藏电源脚和多单元策略必须来自 datasheet。
- 字段：Reference、Value、Footprint、Datasheet 为基础；项目可增加 MPN、LCSC、DNP。
- 封装：pad 编号、孔径、外形、阻焊、锡膏、热焊盘、EP pad 和装配方向必须来自封装图。
- 层：Fab 描述实体外形，Silkscreen 可读且不压焊盘，Courtyard 保留装配间距。
- 3D：优先官方或厂商 STEP；缺失时标为缺失，不伪造机械验证。
