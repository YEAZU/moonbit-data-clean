# moonbit-data-clean

一个用 [MoonBit](https://www.moonbitlang.cn/) 写的小型 CSV / JSON 数据清洗工具库。边界清晰、零第三方依赖，适合把电子表格导出的「脏」CSV 快速整理成可用的结构化数据：去空格、删空行、补齐参差不齐的行、填空值与常见空值标记、去重、规范表头，最后输出 CSV 或 JSON。

## 功能

- **CSV 解析** `parse_csv`：支持双引号字段（字段内含逗号、换行）、`""` 转义引号、CRLF / CR 换行，忽略开引号前的空格/制表符（如 `Alice, "hi, there"` 仍解析为两列），并跳过文件开头的 UTF-8 BOM（电子表格导出常见）。
- **字段清洗** `trim_rows`：去掉每个字段首尾的空格、制表符与换行。
- **空行处理** `drop_empty_rows`：删除整行皆空的行。
- **空值填充** `fill_empty`：把空单元格替换为指定占位值（如 `"unknown"`）。
- **空值标记** `fill_null_markers` / `is_null_marker`：把 `NULL`、`null`、`N/A`、`NA`、`none`、`-` 等常见缺失值标记一并替换为占位值（忽略大小写与首尾空白）。
- **宽度补齐** `normalize_width`：把短行补齐到最宽行的列数，参差输入变成矩形；长行不截断。
- **表头规范化** `normalize_headers`：表头去空白、ASCII 小写、空格与连字符转下划线，空表头命名为 `column`，重复表头自动加 `_2`、`_3` 后缀，得到稳定的 JSON 键名。
- **去重** `dedupe_rows` 按整行去重；`dedupe_by_column(rows, column)` 按指定列的键去重（保留表头与每组首行）。
- **一键清洗** `clean_csv(text, fill)` 为基础流水线；`clean_csv_full(text, fill)` 为扩展流水线：解析 → 去空格 → 删空行 → 补齐宽度 → 填空值与空值标记 → 去重 → 规范表头。
- **转 JSON** `rows_to_json` / `csv_to_json` 输出紧凑 JSON，`rows_to_json_pretty` 输出两空格缩进的漂亮 JSON；引号、反斜杠、换行、制表符与其它控制字符都会正确转义（`\u00XX`）。
- **转回 CSV** `rows_to_csv`：需要时自动给字段加引号并转义。
- **数据质量报告** `data_quality_report`：一行汇总总行数、最宽列数、空值/空值标记单元格数与完全重复行数，方便做清洗前后的对比。

## 快速开始

需要先安装 MoonBit 工具链（`moon` 命令），见官方下载页：https://www.moonbitlang.cn/download/

```bash
# 类型检查
moon check

# 运行单元测试
moon test

# 运行示例（清洗一段带空行、重复行、空值标记的样本 CSV）
moon run cmd/main
```

示例输出（已实际运行验证，见下方「验证状态」）：

```text
before: rows=6 width=3 empty_or_null_cells=3 duplicate_rows=0
after:  rows=4 width=3 empty_or_null_cells=0 duplicate_rows=0
cleaned rows:
name,city,note
Alice,Beijing,"likes, commas"
Bob,unknown,unknown
Carol,Paris,unknown

as JSON:
[
  {
    "name": "Alice",
    "city": "Beijing",
    "note": "likes, commas"
  },
  {
    "name": "Bob",
    "city": "unknown",
    "note": "unknown"
  },
  {
    "name": "Carol",
    "city": "Paris",
    "note": "unknown"
  }
]
```

## 在代码里使用

```moonbit
let rows = @lib.clean_csv_full("Name, City\n Alice , Beijing \nBob,NULL\n", "unknown")
let json = @lib.rows_to_json_pretty(rows)
println(json)
println(@lib.data_quality_report(rows))
```

主要 API（均在根包 `data_clean.mbt` 中，`pub` 导出）：

| 函数 | 说明 |
| --- | --- |
| `parse_csv(text)` | CSV 文本 → `Array[Array[String]]`（跳过 BOM） |
| `trim_string(s)` / `trim_rows(rows)` | 去首尾空白 |
| `is_empty_row(row)` / `drop_empty_rows(rows)` | 空行判断与删除 |
| `fill_empty(rows, fill)` | 空单元格填充 |
| `is_null_marker(field)` / `fill_null_markers(rows, fill)` | 空值标记识别与填充 |
| `normalize_width(rows, fill)` | 短行补齐到最宽列数 |
| `normalize_headers(rows)` | 表头规范化为唯一 JSON 键名 |
| `dedupe_rows(rows)` / `dedupe_by_column(rows, column)` | 整行去重 / 按列去重 |
| `clean_rows` / `clean_csv` | 基础清洗流水线 |
| `clean_rows_full` / `clean_csv_full` | 扩展清洗流水线 |
| `json_escape(s)` | JSON 字符串转义（含控制字符） |
| `rows_to_json(rows)` / `csv_to_json(text, fill)` | 紧凑 JSON |
| `rows_to_json_pretty(rows)` | 缩进 JSON |
| `rows_to_csv(rows)` | 序列化回 CSV |
| `data_quality_report(rows)` | 数据质量一行汇总 |

## 设计选择（参赛者可解释的技术决策）

- **零第三方依赖**：只用 MoonBit 内置类型与 `StringBuilder`，降低首次运行与验收时的环境风险。
- **行模型统一为 `Array[Array[String]]`**：解析、清洗、输出三段都用同一模型，每一步都是可单独测试的纯函数。
- **保留原始顺序**：去重保留首次出现，表头规范化只改键名不改列序，结果可预测、方便对照原表。
- **不做类型推断**：JSON 值一律输出字符串，避免把 `00123` 这类编号误转成数字；需要类型化时由调用方在上层处理。
- **空值标记显式列出**：只认 `NULL`、`N/A`、`NA`、`none`、`-` 与空字符串，不猜测其它写法，避免误伤真实数据（例如负数或连字符文本需注意 `-` 单独成格会被当作缺失值）。

## 项目结构

```text
moonbit-data-clean/
├── moon.mod                  # 模块元数据（名称、版本、描述）
├── moon.pkg                  # 根包描述符
├── data_clean.mbt            # 核心库代码
├── data_clean_test.mbt       # 黑盒单元测试
├── cmd/main/
│   ├── main.mbt              # 可运行示例入口
│   └── moon.pkg              # 可执行包配置（导入根包为 @lib）
├── SUBMISSION.md             # 黑客松申报文本与合规自查清单
├── LICENSE                   # Apache-2.0
└── README.md
```

说明：按 MoonBit 官方当前文档，新项目使用 `moon.mod` / `moon.pkg` 描述文件；旧版 `moon.mod.json` / `moon.pkg.json` 为遗留格式，本项目采用现行格式。模块名暂定 `yeazu/moonbit-data-clean`，与参赛者 GitHub ID `@YEAZU` 对应（小写）；发布到 mooncakes.io 前请确认用户名与账号一致。`moon.mod` 里的 `repository` 暂为空，公开仓库建好后填入仓库地址。

## 已知限制

- JSON 转换把所有值都输出为字符串，不做数字/布尔类型推断。
- `rows_to_json` 以第一行为键；短于表头的行缺失单元格输出空字符串，超出表头的单元格被忽略（先用 `normalize_width` 可避免）。
- CSV 解析按常见 RFC 4180 习惯实现，未处理字段中间出现裸引号等极端情况；引号字段后的多余字符会并入字段，清洗流水线会再去首尾空白。
- `-` 单独成格会被 `fill_null_markers` 当作缺失值；若业务里 `-` 是真实值，请改用 `fill_empty`。

## 验证状态

已于 2026-12-31 在本机用 MoonBit 官方工具链实际运行验证：`moon 0.1.20261218 (6ec65ea 2026-12-18)`、`moonc v1.0.0-rc3+59b6157b9 (2026-12-22)`。`moon check` 通过（0 错误、0 警告），`moon test` 全部通过（15/15），`moon run cmd/main` 输出与上方示例一致。验证中发现并修复了一个真实问题：引号字段前带空格（如 `Alice, "likes, commas"`）此前会被误拆成两列，现已正确解析并有回归测试覆盖。

## AI 辅助披露

本项目为 MoonBit 线上开源黑客松参赛作品。代码、测试与文档在 AI 辅助下生成与整理；项目方向、技术选择与质量责任由参赛者本人承担，参赛者能够解释主要技术决策（见上方「设计选择」）。

## 许可证

Apache-2.0，见 `LICENSE`。
