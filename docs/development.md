# CellNib 开发路线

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
| 浏览器预览 | Rabbita 在 MoonBit 中处理编辑、示例切换与重置，调用 `@cellnib.render` 同步更新预览和下载内容。MoonStyle 定义桌面双栏和手机单栏布局。[页面源码](../playground/app/main.mbt) · [源码构建说明](../README.md#打开或构建浏览器演示) |

## 后续里程碑

下一轮可从 `circuits.bob`、`demo.bob`、`example.bob`、`long.bob` 和 `merge.bob` 的首个像素差异提取最小复现，补齐复合图形和交叉连接。后续还可补齐底层公开 API、命令行工具和 HTTP 服务，并在真实 MoonBit 文档项目中接入 Markdown 图块。日常移植以 Git 提交记录进展，涉及新能力的版本在通过约定验收后定号。[上游样例](upstream.md)
