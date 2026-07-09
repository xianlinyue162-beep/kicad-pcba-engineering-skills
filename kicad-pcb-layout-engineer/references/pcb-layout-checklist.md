# PCB Layout Checklist

- 板框：`Edge.Cuts` 闭合、尺寸来源明确、连接器突出/退让符合机械约束。
- 层叠：层数、板厚、铜厚、介质参数和阻抗目标必须可追溯。
- Net class：普通信号、电源、大电流、差分对、敏感模拟和高压网络分开设置。
- 线宽线距：默认用保守设计值；接近板厂极限必须单独标注 DFM 风险。
- 过孔/孔间距：via drill/diameter、PTH/NPTH、slot、hole_clearance 必须符合板厂和 datasheet。
- 铜皮：GND/电源铜皮要完整，避免高速、晶振、开关电源回流路径被切断。
- 差分对：阻抗、间距、长度匹配、参考平面、换层过孔和回流过孔必须检查。
- 丝印/Fab/Courtyard：文字不压焊盘，pin 1 和极性清楚，Courtyard 不冲突。
- 安装孔：孔径、铜环、禁布、接地策略和结构件 clearance 必须确认。
