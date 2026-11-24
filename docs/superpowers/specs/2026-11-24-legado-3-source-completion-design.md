# 竹影阅读 3.0 书源补全设计

本轮把现有“阅读 3.0 阶段三兼容原型”的明确缺项补齐，不新增页面、导航入口或独立阅读实现。正式版继续复用书源管理、登录、发现、详情、目录、正文和调试页面；Demo 模式与冻结 Demo 不受影响。

## 审查结论

1. `LegadoSourceDefinition.decode` 未对 `eventListener`、`customButton` 做字符串类型校验；无效类型会进入配置字典并在后续功能中以不容易定位的方式失败。`loginUi` 允许原版数组或 JSON 字符串，畸形控件由 `LegadoLoginDefinition` 在登录入口校验。
2. `ruleContent.replaceRegex` 是原版书源的独立内容替换字段。当前 `LegadoBookSource` 只把通用规则管线应用到 `content` 字段，文档也把它列为未支持；因此带该字段的书源无法得到应有的正文净化结果。
3. `ruleToc.isVolume`、`isVip`、`isPay` 已有目录执行路径：卷条目标记为不可读卷项，`isVip` 与 `isPay` 分别求值后共同决定章节是否受限；字段缺失时保持原有可读行为。`ruleContent.nextContentUrl` 已有受限的分页实现，继续保留。
4. 当前机器上普通 `npm test` 有 7 项环境相关失败：5 项网关测试因沙箱禁止 `listen 127.0.0.1`，1 项 codesign 测试因系统应用签名数据变化，1 项主题文档测试因 Swift 模块缓存无写权限。Xcode 编译可通过；书源定向单测 27 项通过。这些属于验证环境限制，不通过放宽测试掩盖。

## 范围

- 在定义解码阶段校验 `eventListener`、`customButton` 必须是字符串或空值；补一条测试确认 `loginUi` 的畸形控件由既有登录解析器拒绝，保持原版配置中的未知字段和值不变。
- 实现 `ruleContent.replaceRegex` 的独立规则执行：在正文提取之后、段落封装和持久化之前运行；使用现有 `LegadoRuleEngine`，保留结构化输入语义，并沿用规则大小、输出、时间和取消额度。
- 保留 `isVolume`、`isVip`、`isPay` 的现有目录语义，并补齐两个受限字段的组合回归：`isVip=false` 不能掩盖 `isPay=true`；卷项目不进入正文阅读，也不参与相邻章节链接。
- 保留 `nextContentUrl` 的受限分页实现，不把字段存在本身当作失败。
- 更新兼容说明，明确 `replaceRegex` 以及 `isVolume`、`isVip`、`isPay` 的支持范围和边界。
- 添加原生单元测试覆盖类型校验、成功替换、无字段时的兼容、错误规则失败和诊断分类；添加 Node 文档回归，确保文档与实现一致。

## 数据流

`DemoSource.configuration` → `LegadoSourceDefinition.decode` 校验并保存原始规则 → `LegadoBookSource.document` 请求并提取正文 → 对每章正文应用 `ruleContent.replaceRegex` → 生成 `LegadoReaderContent` 段落。失败时保留原章节正文和进度，错误进入既有安全诊断分类。

规则语法只使用已实现的选择器、正则替换、模板、变量与 JavaScript 子集；不加载外部资源，不执行未知 Java 接口。替换只影响本次返回的章节正文，不修改书源配置、缓存中的原文或用户阅读位置。

## 兼容性

- 页面、导航、控件文案和可访问标识均不改变。
- 未设置 `replaceRegex` 的现有书源行为保持不变。
- 已导入配置增加字段时仍可导出；新增的类型校验只拒绝明确非法的非字符串值。
- 旧报告和历史验证记录保持原样，新能力另行记录，不改写历史证据。

## 验证

- `xcodebuild` 编译所有相关 scheme。
- 运行新增及现有 Legado 单测，确认至少全部书源定向测试通过。
- `npm run check` 与文档回归通过；完整 `npm test` 的环境相关失败按实际状态报告。
- 每次改动分别提交；提交前检查 diff 和测试输出。
