# PCBA Release Checklist

- ERC：`reports/erc.json` 存在，error 为 0；warning 已人工审查。
- DRC：`reports/drc.json` 存在，启用 schematic parity，error 为 0；warning 已人工审查。
- Manifest：记录 KiCad CLI 版本、variant、DNP/供应商策略、相对路径、非零字节数和 SHA-256；重跑来源明确。
- Gerber：`.gbrjob` 中铜层数量与 stackup 一致，包含 Profile/Edge.Cuts、F/B.Mask 和所需丝印；每个声明文件非空且 ZIP 可读。
- Drill：PTH/NPTH、slot、map、drill report 生成、非空并可解压；孔格式和原点策略与板厂一致。
- BOM：Designator、Comment/Value、Footprint、Datasheet、MPN、assembly part number、DNP/variant 字段策略清楚。
- CPL/positions：保留原生位置文件；供应商文件必须明确转换规则、单位 mm、Top/Bottom、Rotation、Mid X/Mid Y，并与 BOM 比较完整位号集合。
- JLCPCB：头格式转换后仍需检查 LCSC 缺失、元件匹配、旋转/极性和上传预览；不得仅凭 CSV 生成成功给 READY。
- Schematic PDF：用于人工审查，不替代 ERC 或 datasheet 审查。
- Assembly notes：说明 pin 1、极性、DNP、手焊件、连接器方向、测试点和特殊装配要求。
- README：说明 KiCad 版本、板厂规则来源、输出文件、已知风险和不可确认项。
