# 竹影四页掀页 UI 验收记录

日期：2026-12-03。实施分支：ui/four-page-folio，起点：2f10a08。

后续语义修正：用户澄清第三页的“富文本”应为书源的“丰富模式”。本报告保留首轮实施及未决问题的历史证据；修正后的布局、测试与截图见 ../2026-12-03-source-rich-mode/README.md。

## 改造范围与功能保留

按已批准的四页方案实施：整屏封面、书架、书源／富文本、设置，底部使用浮动玻璃导航。封面开读与上掀进入现有阅读器，实际封面加载失败时使用本地插画；正式空书库显示空状态，不插入演示书。

原阅读器、正文与媒体持久化、书源规则引擎、导入器、主题管理器、备份与同步实现继续沿用。书架保留所有布局、分类、排序、分组、批量操作、撤销、追更和导入；原个人页完整保留在设置的“阅读空间”。搜索、发现、足迹及工具始终可从更多菜单进入。入口对照见 ../../superpowers/plans/2026-12-03-four-page-folio.md。

四页分别保留已访问页面的导航栈和状态。隐藏页面的 UIKit 视图移出视图树，避免拦截模态界面；全局播放器位于导航上方。主题导航图标与背景模式继续有效，主题作者契约新增 navigation.cover。

## 环境

- Xcode 27.2、iOS 27.2 Simulator，工程最低系统 iOS 17。
- 主设备：iPhone 18 Pro Max，0ABF6856-30C5-4D70-89BD-46DF1542E955。
- 小屏设备：iPhone SE 3，76C0E9A0-8B40-4F59-B1C2-166275AE6179。
- 构建关闭自动更新包，使用 -packageAuthorizationProvider netrc；模拟器以 ad hoc 签名。
- 本轮不包括真机、iOS 17 实机、真实网络书源验收及新的性能预算测量。

## 已确认结果

| 验证 | 结果与证据 |
| --- | --- |
| Node 语法检查与测试 | npm run check 通过；npm test 106 项通过，0 失败。/tmp/zhuying-folio-node-delivery.log |
| 原生单元测试 | 最终生产代码下 681 项通过，0 失败。/tmp/zhuying-folio-final-validation.log；该批另有一项横屏 UI 断言失败，后续已独立修正测试并通过，不能将整份日志记为成功。 |
| Production Release 构建 | BUILD SUCCEEDED。/tmp/zhuying-folio-production-verified.log |
| LiveAcceptance Release 测试目标编译 | TEST BUILD SUCCEEDED。/tmp/zhuying-folio-live-verified.log；未运行真实网络验收。 |
| Performance Debug 测试目标编译 | TEST BUILD SUCCEEDED。/tmp/zhuying-folio-performance-verified.log；未重新测量性能门槛。 |
| 串行功能补测 | 8 项通过，0 失败，包括两项音频配置、两项阅读器朗读、足迹、主题编辑、深浅主题跨页与备份取消。/tmp/zhuying-folio-serial-final.log |
| 新版界面与工具定向检查 | 四页整屏封面／原阅读器返回、后端配置、非 HTTPS 拒绝、全部阅读设置工具路由、文件选择器取消均通过。/tmp/zhuying-folio-focused-delivery.log |
| 播放器与阅读器回归 | 4 项通过，0 失败：退出阅读器后的播放器四页切换／重开／关闭、正文刷新与两处清缓存、书脊布局／排序及超大字体。/tmp/zhuying-folio-regressions-delivery.log |
| 小屏边界与交互 | 五项定向检查分批通过：四页／整屏封面、导航与书源行手势、原个人页上下边界、富文本及设置底部边界、横屏选书与开读。见 small-delivery、final-validation、landscape-final 三份日志；初次失败与后续复测不混记。 |
| 设置工具复测 | 3 项通过，0 失败：书源编辑后批量报告、阅读素材库导入／管理、横屏封面。/tmp/zhuying-folio-last-ui.log |
| 横屏最终独立复测 | 1 项通过，0 失败；在旋转后实际选书、开读、关闭返回，再通过原生 AX 按钮切换书籍并截图。/tmp/zhuying-folio-landscape-final.log |
| 早期完整并行 UI 回归 | 119 项，90 通过、29 失败；使用该运行启动时的工作副本二进制。其后 11 项已分批修正测试路径／兼容问题并复测通过，18 项文件选择器用例仍未通过。/tmp/zhuying-folio-ui-complete-current.log |

原生单元测试新增四页邻接、辅助入口归属、旧快捷入口迁移与全部导航图标角色导出断言。UI 测试保留旧功能检查并适配新入口，新增整屏封面、上掀、空书库、四页状态保留、手势冲突、底部边界、横屏及全局播放器检查。

## 回归中发现并处理的问题

- 书架紧凑继续行补齐整行点击区域。
- 托管页面显式传递原主题按钮、进度及 tint 样式，保留自定义导航图标。
- 封面主题背景沿用 fit、tile、fill 模式。
- 全局朗读按钮在新底栏中暴露的点击区域过小，补齐原 44 点按钮范围。
- 系统菜单不暴露 ThemeButton 包装层的测试标识，刷新正文与两处清缓存检查改按实际菜单标题查找，保留原业务断言。
- 大屏书脊测试根据可用宽度计算每行容量，按实际书架基线与横坐标核对顺序，不依赖 AX 对不同高度封面的枚举顺序。
- 主题工具测试按现有“主题管理 → 工具 → 阅读素材”路径检查阅读搭配、标题和段评；编辑器只点击实际可见的键盘 Return。
- 后端配置测试补齐已有书源的必要夹具；非 HTTPS 浏览器测试使用真实 HTTP 输入并检查未加载、未导入。
- 每项掀页测试先恢复竖屏；旋转期间系统可能返回无效 AX 激活点，横屏检查以实际点击、选书结果、开读与返回验证，稳定后补原生 AX 点击检查。截图在交互完成后从整屏采集，避免保留旋转中的裁切画面。

## 系统文件选择器的未决问题

完整回归中，多项真实文件导入检查停在“我的 iPhone → 竹影”目录，未到达选中文件后的业务断言。目录显示的文件数量与 App Documents 中的夹具一致。原导入器和主题管理器没有为绕过测试而更改。

在独立 worktree 使用原版 2f10a08 对照，真实 TXT 导入也在同一步失败；旧版后端与浏览器旧测试也复现失败，后两项已修正测试前提／断言并在新版通过。文件夹长按可显示系统菜单，但未证明单击不能进入目录的根因。不能据此直接断言为系统缺陷，也不能把这些导入用例记为通过。

对照日志：/tmp/zhuying-folio-baseline-test.log、/tmp/zhuying-folio-baseline-system-context.log、/tmp/zhuying-folio-baseline-press.log。系统文件选择器仍需补充可重复的端到端验收证据。18 项未通过用例与 11 项复测通过用例的完整标识见 regression-results.json；没有删除或跳过这些断言来获得通过结果。

## 原生截图

以下为当前四页宿主运行后的真实原生截图，非概念图。原始截图导自 NavigationFlowTests/testFourPageCoverFillsScreenAndOpensRealReader，记录于 /tmp/zhuying-folio-latest-screens；仓库保留缩放 JPEG。

- cover.jpg：整屏封面。
- shelf.jpg：默认三列书架与原有工具。
- sources.jpg：书源工作区。
- rich-text.jpg：富文本预览与已有编辑入口。
- settings.jpg：阅读、数据、应用分组。
- player.jpg：全局朗读播放器位于导航上方。
- small-cover.jpg、small-landscape.jpg：小屏竖屏与横屏。
- small-rich-text-bottom.jpg、small-settings-bottom.jpg：小屏最后一个功能入口及导航边界。

## 最终回归状态

四页 UI 已实施，原功能入口已逐项核对，全部工具页面可达检查通过。新增 UI 与修正后的导航／主题／播放器／小屏用例已分批通过，原生 681 项单元测试与 Node 106 项测试通过，三个 scheme 的上述构建／测试目标编译通过。

完整 UI 验收仍未通过：18 项真实文件选择器用例待解决。没有在最终工作副本重跑整套 119 项，不把不同批次结果包装成一次完整通过。早期完整回归还记录过负数尺寸与视图更新期间发布状态的运行时警告；最终单元／音频批次记录了音频 API 主线程及 QoS 警告，未在本次 UI 改造中宣称这些性能问题已解决。真机、iOS 17、真实网络和性能门槛仍未验收。
