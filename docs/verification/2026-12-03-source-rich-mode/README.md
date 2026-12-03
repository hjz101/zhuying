# 竹影书源丰富模式语义修正

日期：2026-12-03。分支：ui/four-page-folio。起点：ad2fa12。

## 用户澄清与实现范围

用户明确第三页所说的“富文本模式”实际指“书源的丰富模式”。本次将第三页改为“书源管理 / 丰富模式”，直接复用 DiscoverView 的现有丰富发现实现，包括选源、登录、书源详情与设置、分类、筛选、搜索、书籍详情与加载更多。未改动书源引擎、网络协议、导入器或书架持久化。

嵌入的丰富模式固定使用单源发现，不改写独立发现页保存的简洁/丰富模式偏好。书源管理的搜索、分类、分组、排序、批量操作、行滑动、导入导出及原有工具入口保留。原正文样式工作台移到“设置 → 正文与样式”，高亮、章节标题、段评、排版、字体、主题与正文净化入口继续保留。

## 验证结果

设备为 iPhone 18 Pro Max，iOS 27.2 Simulator（0ABF6856-30C5-4D70-89BD-46DF1542E955）。

| 检查 | 结果 |
| --- | --- |
| 测试先行 | 新增入口回归先在未修正实现上运行，因缺少书源丰富模式入口失败：0 通过、1 失败。 |
| Node 语法与测试 | npm run check 通过；npm test 106 通过，0 失败、0 跳过。 |
| 最终原生回归 | 同一批次共 693 项通过，0 失败、0 跳过：681 项单元测试和 12 项相关 UI 测试。原始 xcresult 摘要见 regression-results.json。 |
| Production Release | Zhuying Production scheme 构建成功。 |
| 视觉检查 | 已检查同一原生运行导出的丰富模式、正文样式与底部边界截图，未见文字截断或最终操作被底部导航遮挡。 |

12 项 UI 回归包含 DiscoveryFlowTests 全部 7 项、NavigationFlowTests 4 项与 GlobalThemeFlowTests 1 项：

- 第三页丰富模式浏览、打开书籍详情、切回管理和设置中的正文样式入口。
- 第三页丰富模式不改写独立发现页模式偏好。
- 无书源时显示空状态，保留管理入口，不插入测试书籍。
- 精准搜索与详情刷新。
- 七组筛选、取消不应用、频道联动、末项分类，以及辅助大字号下仅纵向操作的完整检查。筛选检查改为从第三页新入口进入，原业务断言保留。
- 独立发现入口的丰富/简洁模式与刷新仍可用。
- 四页整屏封面与原阅读器、跨页搜索/统计/书源模式状态保留、书源行滑动、正文样式及设置底部边界。
- 深浅主题跨封面、书架、书源管理、丰富模式、搜索和设置检查。

初版模式隔离测试未先建立独立发现页的简洁模式前提，受已保存的模式偏好影响失败；随后改为先通过真实菜单选择简洁模式，保留隔离断言，最终通过。没有为获得通过而删除或跳过功能断言。

最终测试工具调用达到 300 秒后超时，但底层 xcodebuild 继续正常运行。未重启这批测试；等待同一个进程结束后，原日志记录 TEST EXECUTE SUCCEEDED，再从同一个 xcresult 导出 693 项通过的摘要。

## 原始证据

- 测试先行日志：/Users/a138/Library/Developer/XcodeBuildMCP/workspaces/workspace-8373e1fbc33a/logs/test_sim_2026-12-03T12-47-17-770Z_pid56871_7781541f.log
- 最终测试日志：/Users/a138/Library/Developer/XcodeBuildMCP/workspaces/workspace-8373e1fbc33a/logs/test_sim_2026-12-03T12-52-06-771Z_pid56871_65fdf8e8.log
- 最终结果包：/Users/a138/Library/Developer/XcodeBuildMCP/workspaces/workspace-8373e1fbc33a/result-bundles/test_sim_2026-12-03T12-52-06-771Z_pid56871_44cb5b6e.xcresult
- Node 日志：/tmp/zhuying-source-rich-node.log
- 正式模式构建日志：/tmp/zhuying-source-rich-production.log
- source-rich.jpg：正式模式测试夹具下的第三页书源丰富模式，网络内容为固定联调数据，不作为真实网络验收。
- text-styles.jpg：设置中的正文与样式，最后一个净化规则入口位于底部导航上方。

## 范围与既有未决项

本次运行全部单元测试与上述 12 项相关 UI 回归，没有重跑上一轮全部 119 项 UI 套件。先前 18 项真实系统文件选择器用例仍以 ../2026-12-03-folio/README.md 及其中的 regression-results.json 为准，本次不将其标记为通过。

本次未验收真机、iOS 17、真实网络或新的性能预算。xcresult 仍记录三条线程 QoS 运行时警告，构建仍有既有并发/导入警告，均未在本次入口修正中宣称解决。
