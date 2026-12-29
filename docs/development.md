# CellNib 开发路线

本文记录已经交付的版本里程碑和验收结果。`0.4.0` 至 `0.16.1` 均已完成，
后续改动应以版本对应的发布检查和测试门禁为准。

## 已完成里程碑

| 版本 | 已交付内容 |
| --- | --- |
| `0.4.0` | Markdown `bob`/`svgbob` 围栏提取、正文保留、图块范围和原生命令行导出。 |
| `0.5.0` | `SourceSpan` 与 `Scene::annotated_elements`，为可见图元提供只读来源区间。 |
| `0.5.1` | 发布依赖、版本字段和生成接口的一致性修复。 |
| `0.5.2` | 图元来源归属改为基于解析 provenance 的精确映射。 |
| `0.5.3` | 源区间按需计算，并缓存 UTF-16 偏移，减少普通渲染路径开销。 |
| `0.6.0` | Markdown 解析边界完善，多图块旁路 SVG 导出和 CLI 验收。 |
| `0.7.0` | `Scene::to_json` 与 `MarkdownDocument::to_json` 版本化 JSON API。 |
| `0.8.0` | 浏览器包提供 `toSvg`、场景 JSON 和 Markdown JSON 函数。 |
| `0.9.0` | 只读 Playground 工作台，支持字符图、Markdown、多图块预览和来源检查。 |
| `0.9.1` | 双轨 Svgbob 验证、压缩 SVG、调试设置、核心性能基线和过时文档修正。 |
| `0.9.2` | 稳定化双轨报告路径、公开兼容辅助 API、扩展核心基准并同步发布文档。 |
| `0.10.0` | 增加 Scene 语义化只读 getter、来源区间不变量测试和 master SHA 检查。 |
| `0.11.0` | 增加 JavaScript JSON 类型、解码 helper 和显式错误类型。 |
| `0.11.1` | 增加 Chromium headless 交互验收、本地版本检查和性能退化警告。 |
| `0.12.0` | 严格兼容模式重放共享框线，新增 25 项上游 span、circle-map 对照测试。 |
| `0.12.1` | 修复边框、曲线、Unicode 文字和相邻图元的来源区间，增加覆盖率检查与大图基准。 |
| `0.13.0` | 浏览器实际下载与来源交互验收、上游差异报告和本地候选包验证。 |
| `0.14.0` | 来源点只读查询、Markdown 图块便捷渲染、带模式开关的 JSON/JavaScript API、Playground 来源选择和默认几何审计。 |
| `0.14.1` | 补齐升级兼容轨默认几何报告与发布门禁。 |
| `0.14.2` | 固定已验证 MoonBit revision，增加性能 CI 门禁，整理生成验证夹具并完成维护版发布检查。 |
| `0.15.0` | 增加 Rust 核心库与 CLI 对照基准、分阶段性能门禁、QuickCheck 属性测试、ElementView/SceneView 只读视图和内部 core/markdown/json 适配包，并加入 Svgbob 主线周检。 |
| `0.16.0` | 升级 MoonStyle 与 Rabbita，重新生成 Playground 样式产物，完善依赖审计和发布验证。 |
| `0.16.1` | 将 Chromium headless E2E 接入主 CI，修复最终比赛验收的远程浏览器门禁。 |

当前四个后端的基础测试、课程图、命令行、HTTP、Markdown、JSON、源区间和
浏览器构建均由 `docs/release.md` 中的门禁覆盖。默认排版继续保留中文、表情
和标识符的显示列规则，兼容模式用于旧图排版对照。

根包继续保留公开数据类型和方法，避免 `pub using` 把内部包名暴露给现有外部调用方。
`internal/core` 提供语义视图所需的保守边界计算，`internal/markdown` 负责围栏信息
字符串判定，`internal/json` 提供 JSON 引号和 schema 辅助。这样拆出了可独立测试的
适配层，同时保持 `lampclaw/cellnib` 的字段、方法和构造器兼容。

`Scene::view()` 返回包含图元种类、保守渲染边界和来源区间的 `SceneView`，`Point` 与
`Diagram` 提供语义化只读 getter。课程输入和 Rust 参考 SVG 通过 `moon tool embed`
生成的字符串常量集中在 [`verification/fixtures`](../verification/fixtures) 包，根测试
只在测试目标中通过 [`test_fixtures_test.mbt`](../test_fixtures_test.mbt) 引入别名。

`tools/benchmark-compare.mjs` 使用固定夹具构建 Svgbob Rust master、CellNib 核心和
两个 CLI，输出核心 P50/P95、CLI P50/P95 及峰值 RSS。`tools/check-performance.mjs`
在 observe 阶段只报告警告，切换到 enforce 后要求连续三次中位数越过 20% 阈值才阻断。
`tools/check-property.mjs` 对确定性 Unicode 样本运行 Native、JavaScript、Wasm 和
Wasm GC 四后端差分。`.github/workflows/upstream-monitor.yml` 每周查询主线并上传差异摘要，
不会自动修改 pin、代码或报告。

`Scene::elements_at_source(line, column)` 返回命中来源区间的图元索引，保持绘制顺序。
`MarkdownDocument::blocks_at_source` 查询图块范围，`MarkdownBlock::scene` 和
`MarkdownBlock::to_svg` 复用图块语言选择排版。浏览器包保留原有字符串导出，同时提供
`toSvgWithModes`、`parseJsonWithModes` 以及带校验的 `createCellNibClient`。

## 工具链与依赖维护

当前工具链固定在 `toolchain.json` 的稳定 RC3 revision。安装器参数使用 Moonc 的 RC3
发布版本，`tools/check-toolchain.mbtx`
校验 Moon、Moonc 和 Moonrun 的完整版本字符串。`tools/check-dependencies.mbtx`
在根模块和 Playground 模块运行 registry API 审计，写入 `_build/dependency-audit.json`。
新版本只进入报告，不自动改动 `moon.mod`。撤回或弃用依赖会阻断 CI 和发布检查。

根模块的 `marianoguerra/xml@0.2.2` 与 `moonbit-community/unicodewidth@0.2.1`
保持当前精确版本。Playground 使用 `lampclaw/moonstyle@0.5.1` 与
`moonbit-community/rabbita@0.20.0`，传递依赖解析到 Moonback `0.10.0` 与 MoonBit x `0.5.10`。

## 0.4.0 Markdown 图块接入

`parse_markdown` 提取 `bob` 和 `svgbob` 围栏并保留普通正文。原始围栏、图块正文、属性和行列范围都可读取。原生命令行工具增加 `markdown` 子命令，按图块顺序输出独立 SVG，不改写 Markdown。解析器和 CLI 覆盖多图、缩进、CRLF、空图块、更长围栏和未闭合错误。

## 0.5.0 图元源区间

`SourceSpan` 使用一基行号、零基 UTF-16 列号和半开范围。`Scene::annotated_elements` 与现有绘制顺序相同，为可见图元提供一个或多个来源范围。现有 `Element` 和 SVG 输出接口保持不变。

## 0.3.0 本地 HTTP 渲染服务

从 `e433809` 继续，实现在 `0fee38f`。[cellnib serve](http.md) 在本机接收 UTF-8 原文，返回 SVG。服务和命令行共用渲染参数，单个请求可指定缩放和旧图排版。仅使用 MoonBit 标准库和现有渲染核心，模块依赖与公开接口不变。

四后端共用的 151 项测试全部通过，Native 另通过 5 项命令行与服务测试。单图、批量、HTTP 各通过 64/64 组对照。另用 curl 发送上游 `long.bob`，兼容模式返回 386,482 字节，与 CLI 输出逐字节一致。[服务验收](../verification/README.md#本地-http-服务)

## 0.3.0 文档构建命令行工具

从 `01a5f78` 继续，实现在 `9860466`。[原生 CLI](cli.md) 从文件、标准输入或内联字符串读取字符图，支持单图和目录批量转换。它复用 `parse` 与 `Scene::to_svg`，支持旧图兼容排版、缩放、字体、线宽和颜色设置。版本、模块依赖与渲染库公开接口保持不变。

四个后端共用的 151 项测试全部通过，Native 另通过 3 项命令行测试。[命令行验收](../verification/README.md#原生命令行工具)对照 28 份课程原稿、4 份本地样例和两种文字模式。单文件和批量转换各有 64/64 组结果与库输出逐字节一致。

## 0.3.0 字符网格与图元查询

从 `cd627fe` 继续，核心实现见 `4c1188a`。[解析入口](../scene.mbt)返回只读的 `Scene`，调用方可在生成 SVG 前提取标签、查看连线和检查图元坐标。原有入口共用同一识别流程。版本、依赖和浏览器示例数量保持不变。

- [字符网格](../cell_grid.mbt)保留原始字符和显示列偏移，支持宽字符续列、组合字符和引号。样式段单独保存在 `legend` 中。
- [图元](../element.mbt)在闭合轮廓合并、样式归属和绘制排序完成后公开。线段保留虚线标志与终点标记，圆弧保留半径和方向。图元和 `SourceSpan` 均为只读，暂未提供反向编辑。
- [SVG 输出](../render.mbt)可从同一份解析结果多次导出。缩放影响几何，指定宽高只调整视口。[使用示例](../scene.mbt.md)

本轮四后端各通过 151 项测试。用前后两个提交的 Native 程序分别渲染 28 份课程原稿、4 份本地样例和 8 份上游综合图。默认与兼容模式共 80 份 SVG，逐字节一致。复跑课程 28/28、字符与连线 202/202、整圆与圆弧 250/250。上游整图像素一致率保持默认 10/14、兼容 14/14。[验收步骤](../verification/README.md#底层公开接口)

## 0.3.0 带文字的组合图形与旧图兼容

此前从 `e46f193` 继续。渲染器提交 `4ed8aff` 在 JavaScript、Native、Wasm 和 Wasm GC 上各通过 133 项测试，版本和依赖保持不变。新增的 [`to_svg_with_svgbob_text`](../svgbob_text.mbt) 接受可选的 `settings`，适合按 Svgbob 0.7.6 还原旧图。默认入口与浏览器继续按显示列保留中文、表情和代码标识符。

同一环境下，以 Rust 图为参照逐像素比较 RGB 值。表中列出四份仍有默认排版或连线差异的原稿，其余十份在两种模式下均为零差异。

| 上游原稿 | 上轮默认模式 | 本轮默认模式 | 本轮兼容模式 |
| --- | ---: | ---: | ---: |
| `merge.bob` | 1,200 | 1,200 | 0 |
| `example.bob` | 2,439 | 1,797 | 0 |
| `demo.bob` | 7,036 | 5,207 | 0 |
| `long.bob` | 35,403 | 25,014 | 0 |
| 差异像素合计 | 46,078 | 33,218 | 0 |

[默认模式](../verification/upstream-report.md)有 **10/14** 份像素一致，`merge.bob` 的非文字图元全部一致。[兼容模式](../verification/svgbob-text-report.md)有 **14/14** 份像素一致，其中 13 份可见图元也逐项相同。`long.bob` 中，Rust 的 7,239 个图元包含 35 条完全覆盖在矩形边上的实线。CellNib 输出 7,204 个图元。[验收脚本](../tools/check-upstream.mbtx)逐条检查这些线的方向和端点，防止实际缺线被统计数字掩盖。

- [曲边处理](../arc_joins.mbt)在清理共用标点之前记录连接关系。一个点号可以同时提供竖线末端、分叉和圆角。
- [端点识别](../markers.mbt)区分线圈、开关触点、反相器和普通文字中的编号。[兼容模式](../svgbob_diagonals.mbt)还原长斜线的分段，并按[接触关系](../contacts.mbt)确定绘制次序。
- [字符与连线专项](../verification/strokes-report.md)新增 14 个默认模式输入和 18 个兼容模式输入，共 202/202。圆与圆弧 250/250，课程图 28/28。浏览器在 1366、390 和 320 像素宽度分别完成 9 个示例的切换、编辑、恢复和下载，共核对 39 份 SVG。

## 0.3.0 复合图形和图元合并

此前从 `af66dcb` 继续，保持公开接口和依赖版本。四个后端各通过 116 项测试。字符和连线专项新增 30 份组合原稿，共 170/170。上游整图逐像素一致由 9/14 提升至 **10/14**，`circuits.bob` 的 446 个可见图元与整图像素均对齐。[整图报告](../verification/upstream-report.md) · [专项报告](../verification/strokes-report.md)

- [线段合并](../join_strokes.mbt)按方向和所在直线归类，合并相接或重叠的线段。空隙和端点标记会截断合并。
- [跨线识别](../crossings.mbt)将跨线弧和通过弧下的导线分开处理。[接触关系](../contacts.mbt)决定绘制顺序，避免抗锯齿边缘因叠放顺序改变。
- [多向节点](../markers.mbt)只为一个交点画一次标记。[斜角与分叉](../sloping_joins.mbt)支持分向两侧的圆弧。
- [第九个演示](../verification/fixtures/signal-crossing.bob)在同一张图中展示分支与跨线。原稿由 Rabbita 编辑器和上游专项共用。[浏览器验收](../verification/README.md#跨线与连接点)

下表按相同环境、相同画布对照每个像素的 RGB 值。两列分别以 `af66dcb` 和 `e46f193` 生成 SVG，再与 Svgbob 0.7.6 比较。数字越小，差异越少。

| 上游原稿 | 本轮前差异像素 | 本轮后差异像素 |
| --- | ---: | ---: |
| `circuits.bob` | 3,672 | 0 |
| `merge.bob` | 4,174 | 1,200 |
| `example.bob` | 9,234 | 2,439 |
| `demo.bob` | 13,920 | 7,036 |
| `long.bob` | 62,466 | 35,403 |
| 合计 | 93,466 | 46,078 |

`merge.bob` 的非文字图元均已对齐。Svgbob 0.7.6 的 [CellText](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer/fragment_buffer/fragment/text.rs) 使用 UTF-8 字节长度判断文字能否相接。CellNib 按显示列计算位置，将变体选择符与前面的字符一起输出，保留完整单词。该样例仍按包含文字的整图统计。[显示列测试](../display_test.mbt)

## 0.3.0 特殊连线、端点和 Unicode

`dfdc94a` 加入单元格上沿与下沿、感叹号虚线和紧凑圆角框。`9c9e001` 补齐斜向箭头及圆形、方形端点。`6bcc0a8` 加入 29 种双线及混合框线。`af13e32` 补齐 Unicode 箭头、几何符号和色块。[字符与连线报告](../verification/strokes-report.md)

斜边可以接圆角，括号可以连接曲边，连续点划线能在顶点转向。上游 `simple.bob` 的整图像素已与 Rust 一致并加入强制检查，整图结果由 8/14 提升到 **9/14**。四个后端各通过 101 项测试，字符与连线专项通过 140/140，含 93 个单字符与 47 份组合原稿。[曲边测试](../curved_sides_test.mbt) · [上游报告](../verification/upstream-report.md)

## 0.3.0 整圆与三类圆弧

提交 `9179778` 将 Svgbob 的 `circles_generated.bob` 拆为 250 条记录。按字符原稿去重后有 226 份，直径标注不同的记录可能使用相同的字符。验收时以固定版 Rust 实际生成的图元为准。[专项报告](../verification/circles-report.md)

提交 `501ff2f` 移植 22 种整圆轮廓，保留轮廓内的文字、线段及 Legend 标签。提交 `203a8cf` 从直径 4 至 22 的轮廓按象限派生三类圆弧，每类有 19 种直径和四种朝向。识别顺序为整圆、四分之三圆弧、半圆弧、四分之一圆弧。缩放时，圆弧的起点、终点和半径使用同一比例。[轮廓模板](../circle_templates.mbt) · [弧线识别](../arcs.mbt) · [连接规则](../arc_joins.mbt)

圆与圆弧专项通过 **250/250** 条，去重后为 **226/226**。上游整图逐像素一致从 6/14 提升至 **8/14**。`circles.bob` 和 `circles_generated.bob` 都已纳入强制检查。课程图保持 **28/28**，去重后 **24/24**。[上游逐图报告](../verification/upstream-report.md) · [课程图报告](../verification/course-report.md)

第八个示例「圆弧进度图」与黑盒测试共用一份原稿，同一行呈现 25%、50%、75% 和 100%。四个后端各通过 76 项测试。[字符原稿](../verification/fixtures/arc-progress.bob) · [浏览器验收](../verification/README.md#圆弧进度图)

## 0.3.0 上游对照、Legend 和常用连线

上游对照覆盖 Svgbob 0.7.6 的全部八个 `.bob` 综合样例、五个基础图形和一个样式图。初始基线 `4f58975` 的尺寸为 10/14、像素为 5/14。引入 Legend 后，样式图从 224 × 288 恢复到 224 × 208。提交 `6ca4619` 起全部 14 份画布与 Rust 相同，基础图形和样式图整图像素通过 6/6。当时八个综合样例均有图形差异。[上游逐图报告](../verification/upstream-report.md)

ASCII 反斜线可接横竖线，Unicode `╱ ╲ ╳` 可与相邻的对角线合并。`+` 的斜向分支连接到半格中心。横向 `┄` 和纵向 `╎ ┊ ┆` 支持混合实线、空格断开及空心端点。JavaScript、Native、Wasm 和 Wasm GC 各通过 58 项测试，课程图仍为 28/28，按原稿去重为 24/24。[连线测试](../diagonals_test.mbt) · [课程报告](../verification/course-report.md)

## 0.3.0 中文排版与方框连接

功能提交 `27a48cb` 使用 `moonbit-community/unicodewidth@0.2.1` 计算显示列，保留原始文字供 SVG 输出。汉字和全角字母占两列，组合重音与前面的字母共用一列，歧义宽度按窄字符处理。双引号占据原稿位置，引号中的标点可作为文字显示。[显示列实现](../display_row.mbt) · [引号处理](../literals.mbt)

九个符号 `┌ ┐ └ ┘ ├ ┤ ┬ ┴ ┼` 按各自方向连接半个单元格，可组成直角框、共边表格和交叉点，也能衔接 ASCII 箭头。浏览器新增第七个示例「中文流程图」，与四后端回归测试共用一份字符原稿。[框线实现](../box_lines.mbt) · [中文流程图](../verification/fixtures/chinese-flow.bob) · [回归测试](../display_test.mbt)

JavaScript、Native、Wasm、Wasm GC 各通过 42 项测试，固定课程仍为 **28/28** 个图块、**24/24** 份不同原稿。宽字符、带引号的宽字符、组合重音紧邻箭杆时，三个样例的起笔横坐标分别为 16、32、8 像素。后两项记录了 CellNib 的排版选择与 Svgbob 0.7.6 的差异。[验收方法和坐标对照](../verification/README.md#中文排版与框线)

## Box 链表图源码修复

提交 `ec6b553` 在四个后端为课程的 Box 链表图核对完整图元。左侧虚线位于 x=236，从 y=28 延伸到 y=148。右侧两个单元格内的两组 `//` 渲染为四条平行线。固定课程对照通过 **28/28** 个图块、**24/24** 份不同原稿。当前成果以 Git 提交交付。[Box 原稿](../verification/course/smart-pointers--box-2.bob) · [Rust 参考图](../verification/course/smart-pointers--box-2.svg) · [逐图报告](../verification/course-report.md)

## 0.3.0 参赛候选版

本轮的验收目标是让 28 个课程图块中的 24 个与 Svgbob 0.7.6 逐像素一致。闭合轮廓识别将结果从 8/28 提高到 18/28，六个使用 Unicode 框线的图块将结果提高到 24/28，补齐 ASCII 竖边上的横向连接后达到 **27/28**。其中包含课程重复引用的图块，按原稿去重为 **23/24**。用 `git show bc6c13b:verification/course-report.md` 可查看这一版的报告。

- 直角框或圆角框闭合时，渲染器输出一个 SVG 矩形。共墙、开口、带支线的边框以及带内凹折角的区域保留其连接关系。[轮廓识别](../outlines.mbt) · [轮廓测试](../outlines_test.mbt)
- 六种 Unicode 框线 `─ │ ╭ ╮ ╰ ╯` 与横向虚线 `~` 可直接用于字符原稿，引号内的符号按文字保留。离线编辑器增加课程 FFI 原图，可切换双向箭头的线型。[Unicode 回归测试](../unicode_test.mbt) · [FFI 原稿](../verification/course/unsafe-deep-dive--ffi--strategies-2.bob)

## 0.2.0 课程栈堆图

Google 课程的 28 张图经过了同一套对照。移动前后两张主图都通过图元与像素检查。编辑器默认使用移动前的原稿，后端共享同一份 MoonBit 渲染代码。覆盖四向箭头、空心端点、圆角、虚线列、分支和带引号文字。[课程报告](../verification/course-report.md) · [回归测试](../course_test.mbt)

## 0.1.0 首轮移植记录

首轮本地版本为 `lampclaw/cellnib@0.1.0`。根包提供 `pub fn to_svg(input : String) -> String`。输入是多行字符图，输出是独立的 SVG 文本，调用方负责文件读写。

| 已完成任务 | 实现与验收 |
| --- | --- |
| 识别字符网格 | 按行读取，按邻居区分 `+` 表示的文字、拐角或连接点，按连续区间合并横线和竖线。覆盖缩进、移动、加宽、空行和断线。[网格逻辑](../grid.mbt) |
| 生成 SVG | 支持直角方框、分支、向右箭头及文字。文字中的 XML 特殊字符会转义。默认单元格为 8 × 16，空白画布为 16 × 32。[渲染实现](../render.mbt) |
| 与 Svgbob 0.7.6 对照 | 在 JavaScript、Native、Wasm 和 Wasm GC 上解析参考 SVG 和实际输出，比较画布、线段坐标、箭头和文字。四个后端生成的参赛样例 SVG 逐字节相同。[黑盒测试](../render_test.mbt) · [复现说明](../verification/README.md) |
| 浏览器预览 | Rabbita 在 MoonBit 中处理编辑、示例切换与重置。字符图通过 `parse` 和 `Scene::to_svg` 预览，Markdown 按图块解析并显示只读来源范围。MoonStyle 定义桌面双栏和手机单栏布局。[页面源码](../playground/app/main.mbt) · [源码构建说明](../README.md#打开或构建浏览器演示) |

## 后续工作

新工作沿用已完成里程碑的接口和坐标约定。涉及新能力的版本在通过发布检查、
跨后端测试和浏览器构建后定号，日常移植以 Git 提交记录进展。[上游样例](upstream.md)
