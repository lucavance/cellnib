# CellNib 项目结构

`lampclaw/cellnib@0.18.0` 的渲染核心位于根包，供 Native、JavaScript、Wasm 和 Wasm GC 共用。公开类型由根包定义，调用方只需导入 `lampclaw/cellnib`。[接口签名](../pkg.generated.mbti) · [可运行示例](../scene.mbt.md)

## 从字符到 SVG

1. [网格](../grid.mbt) 读取原稿，按[显示列](../display_row.mbt)定位字符，保留引号文字和 Legend。原始行与显示列可通过 `CellGrid` 查询。
2. [解析入口](../scene.mbt) 先识别圆、圆弧和曲边，再根据邻接关系生成线段、箭头与文字片段。旧图模式使用 [Svgbob 文字分组](../svgbob_text.mbt)。
3. [线段合并](../join_strokes.mbt)与[轮廓识别](../outlines.mbt)产生按绘制顺序排列的六类 [Element](../element.mbt)。严格兼容模式还会[重放共享框线](../svgbob_outlines.mbt)。
4. `Scene` 保存网格、图元、画布和样式。可以[重复导出 SVG](../render.mbt)、[按需定位来源](../source_span.mbt)、[查询图元边界](../view.mbt)或[生成 JSON](../json.mbt)。

[Markdown 入口](../markdown.mbt)保留文档正文和围栏原文。每个图块按语言选择排版模式，再复用上述解析过程。内部包 `internal/core`、`internal/markdown`、`internal/json` 分别处理边界计算、围栏信息和 JSON 辅助操作。

Playground 只读工作台把 `Scene::element_views()`、`Scene::annotated_elements()` 和 `SourceSpan` 组合成来源检查器。原稿字符、图元列表和预览 overlay 共用同一套 UTF-16 行列坐标。预览 overlay 只负责选择图元，不改变 `Scene::to_svg()` 的下载内容。`ElementView` 还提供标记、虚线、填充、CSS class、文字内容和包围盒命中查询。`Settings::with_custom_styles` 可在 Legend 规则之后追加 class 样式。

## 应用与验证

| 目录 | 职责 |
| --- | --- |
| [cmd/cellnib](../cmd/cellnib) | Native 单图、批量和 Markdown 导出，以及只监听本机的 HTTP 服务 |
| [browser](../browser) | JavaScript 导出、SDK 与 TypeScript 声明 |
| [playground](../playground) | 独立模块，通过本地工作区引用根库。Rabbita 管理交互，MoonStyle 生成样式 |
| [verification](../verification/README.md) | 参考原稿、固定报告和四后端验证程序。测试数据由 [fixtures](../verification/fixtures/moon.pkg) 嵌入 |
| [tools](../tools) | 构建演示，检查集成、[性能](performance.md)、[上游兼容性](upstream.md)和[发布包](release.md) |

调整识别规则时，先在对应的 `*_test.mbt` 增加可复现输入。需要访问私有片段时使用 `*_wbtest.mbt`。运行 `moon check --target all --deny-warn` 后检查接口差异，再运行 `moon test --target all --deny-warn`。
