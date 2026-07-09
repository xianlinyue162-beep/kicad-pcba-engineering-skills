# Senior Review Rules

- `PASS`：所有必需资料存在，ERC/DRC error 为 0，warning 已解释，BOM/CPL/Gerber/Drill/PDF/assembly notes/README 完整，关键 datasheet 和板厂规则已确认。
- `PASS_WITH_CONDITIONS`：没有已知致命 error，但仍有需要下单前确认的资料、warning、DFM/装配预览或人工极性/旋转检查。
- `FAIL`：存在 ERC/DRC error、缺关键 datasheet、缺制造输出、BOM/CPL 不一致、封装/引脚不可信、板厂规则不明或关键高速/电源风险未解决。
- 最终评审只给决策和修复要求，不直接改工程文件。
- READY_FOR_PCBA_UPLOAD checklist 必须逐项勾选，不能用一句“通过”替代。
