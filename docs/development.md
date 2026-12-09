# CellNib 开发路线

## 0.2.0 参赛候选版

Google 课程的 28 张图经过了同一套对照。移动前后两张主图都通过图元与像素检查。编辑器默认使用移动前的原稿，后端共享同一份 MoonBit 渲染代码。覆盖四向箭头、空心端点、圆角、虚线列、分支和带引号文字。[课程报告](../verification/course-report.md) · [回归测试](../course_test.mbt)

## 0.1.0 首轮移植记录

首轮本地版本为 `lampclaw/cellnib@0.1.0`。根包提供 `pub fn to_svg(input : String) -> String`。输入是多行字符图，输出是独立的 SVG 文本，调用方负责文件读写。

| 已完成任务 | 实现与验收 |
| --- | --- |
| 识别字符网格 | 按行读取，按邻居区分 `+` 表示的文字、拐角或连接点，按连续区间合并横线和竖线。覆盖缩进、移动、加宽、空行和断线。[网格逻辑](../grid.mbt) |
| 生成 SVG | 支持直角方框、分支、向右箭头及文字。文字中的 XML 特殊字符会转义。默认单元格为 8 × 16，空白画布为 16 × 32。[渲染实现](../render.mbt) |
| 与 Svgbob 0.7.6 对照 | 在 JavaScript、Native、Wasm 和 Wasm GC 上解析参考 SVG 和实际输出，比较画布、线段坐标、箭头和文字。四个后端生成的参赛样例 SVG 逐字节相同。[黑盒测试](../render_test.mbt) · [复现说明](../verification/README.md) |
| 浏览器预览 | Rabbita 在 MoonBit 中处理编辑、示例切换与重置，调用 `@cellnib.render` 同步更新预览和下载内容。MoonStyle 定义桌面双栏和手机单栏布局。[页面源码](../playground/app/main.mbt) · [源码构建说明](../README.md#打开或构建浏览器演示) |

文字目前按 Unicode 码点读取，每个码点占一个网格位置。

## 后续里程碑

以每份未通过样例在报告中的首个差异分类安排下一轮。

| 受影响样例数 | 已观察到的差异与复核入口 |
| --- | --- |
| 13 | 标签及坐标一致，线条或图元成像有差异。先用报告列出的像素位置拆解 typestate 方框和箭头交接，再检查智能指针、Chromium 等例子。 |
| 6 | Unicode 框线被识别成文字。以 FFI 的 `strategies` 和 unsafe 章节的 `definition` 为例补充直线和圆角。 |
| 1 | 智能指针 `box` 的第二张图在 (234, 28) 多出句点，优先缩小该字符的邻域。 |

继续按最小输入、Rust 预期、通用规则和整图回归的顺序迭代。随后验证全角与组合字符的显示宽度，并在真实 MoonBit 文档项目中接入 Markdown 图块。[上游样例](upstream.md) · [逐图坐标](../verification/course-report.md)
