# PCBA Release Checklist

- ERC：`reports/erc.json` 存在，error 为 0；warning 已人工审查。
- DRC：`reports/drc.json` 存在，启用 schematic parity，error 为 0；warning 已人工审查。
- Gerber：层、板框、阻焊、丝印、Fab/用户层输出符合目标板厂要求。
- Drill：PTH/NPTH、slot、map、drill report 生成并可解压。
- BOM：Designator、Comment/Value、Footprint、Datasheet、MPN、LCSC、DNP 字段策略清楚。
- CPL/positions：单位 mm，Top/Bottom、Rotation、Mid X/Mid Y 和位号与 BOM 一致。
- Schematic PDF：用于人工审查，不替代 ERC 或 datasheet 审查。
- Assembly notes：说明 pin 1、极性、DNP、手焊件、连接器方向、测试点和特殊装配要求。
- README：说明 KiCad 版本、板厂规则来源、输出文件、已知风险和不可确认项。
