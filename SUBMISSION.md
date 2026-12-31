# MoonBit 线上开源黑客松申报材料

## 申报表单可直接填写

项目名称：

```text
moonbit-data-clean
```

项目简述：

```text
moonbit-data-clean：面向开发者的轻量 CSV/JSON 数据清洗工具库。用 MoonBit 实现 CSV 解析（引号字段、转义引号、CRLF、BOM、开引号前空格容错）、去空格、删空行、补齐参差行、填空值与 NULL/N/A 等空值标记、整行与按列去重、表头规范化为唯一 JSON 键名，并输出紧凑/缩进 JSON、CSV 与一行数据质量报告。零第三方依赖，附可运行示例与单元测试。AI 辅助生成代码与测试，技术选择与质量由参赛者负责。
```

GitHub ID：`YEAZU`（群昵称改成这个；MoonBit365 用同一 GitHub 账号注册）

## 合规自查（对照官方规则）

- [x] 以 MoonBit 为主要实现语言：核心库、测试与示例均为 `.mbt`，无其它语言代码。
- [x] 原创项目：从零编写，未移植或复制他人代码；无第三方依赖。
- [x] AI 辅助披露：README 与源码文件头均已披露，参赛者能解释主要技术决策（见 README「设计选择」）。
- [x] 开源许可证：Apache-2.0，`LICENSE` 已随仓库提供，`moon.mod` 中 `license = "Apache-2.0"`。
- [ ] 公开仓库：需参赛者本人把本目录推到自己的 GitHub 公开仓库，并保留连续提交记录；推好后把仓库地址填入 `moon.mod` 的 `repository`。
- [ ] 报名申报：需参赛者本人在官方页面飞书表单提交（名称与简述见上）。
- [ ] 赛事交流群：需参赛者本人加入并把群昵称改为 GitHub ID，否则影响奖金发放。
- [ ] MoonBit365 注册：需参赛者本人用申报时填写的 GitHub 账号注册并登录，奖励才能发放。
- [x] 实际运行验证：2026-12-31 已用官方工具链（moon 0.1.20261218 / moonc v1.0.0-rc3+59b6157b9）实际运行，`moon check` 0 错误 0 警告，`moon test` 15/15 通过，`moon run cmd/main` 输出与 README 示例一致；README「验证状态」已更新。

## 验收材料清单

- 代码：`data_clean.mbt`
- 测试：`data_clean_test.mbt`
- 示例：`cmd/main/main.mbt`（`moon run cmd/main`）
- 文档：`README.md`（功能、API、设计选择、已知限制、验证状态、AI 披露）
- 模块配置：`moon.mod`、`moon.pkg`、`cmd/main/moon.pkg`
