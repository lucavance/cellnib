# JSON 与 JavaScript SDK

从仓库根目录运行 `moon build --target js --release browser`，再在支持 ES 模块的 Node.js 中运行下面的示例。无需安装 npm 依赖。

```sh
node --input-type=module <<'JS'
import * as api from "./_build/js/release/build/browser/browser.js"
import { createCellNibClient } from "./browser/sdk.mjs"

const client = createCellNibClient(api)
const scene = client.parseScene("A-->B")
console.log(scene.schema, scene.elements.map(element => element.kind))
JS
```

## 两种只读格式

| MoonBit 接口 | schema | 内容 |
| --- | --- | --- |
| `Scene::to_json()` | `cellnib.scene.v1` | 画布尺寸、按绘制顺序排列的图元、Legend 和来源标注 |
| `MarkdownDocument::to_json()` | `cellnib.markdown.v1` | 保留原文的 `parts` 与图块列表 `blocks`，包括语言、属性、原始围栏、正文和位置 |

图元的 `kind` 为 `line`、`arc`、`rectangle`、`circle`、`polygon` 或 `text`。坐标使用场景默认像素。标注以 `element_index` 关联图元，文档中的图块引用以 `index` 关联图块，索引都从 0 开始。来源区间采用一基行号、零基 UTF-16 列号，结束位置不计入区间。

## 调用与解码

[原始导出](../browser/export.mbt)返回字符串。用 `toSvg`、`toSvgWithModes` 渲染，用 `parseJson`、`parseJsonWithSvgbobText`、`parseJsonWithModes` 或 `parseMarkdownJson` 读取 JSON。输出紧凑，字段和数组顺序固定。

[SDK](../browser/sdk.mjs) 提供 `renderSvg`、`parseScene`、`parseMarkdown`。前两个方法可传入 `{ svgbobText: true, strictElements: true }` 复刻旧图的重复笔画。[类型声明](../browser/index.d.ts)列出了完整参数和返回值。

已有 JSON 字符串时，用 `decodeSceneJson` 或 `decodeMarkdownJson` 解码。无效 JSON、未知 schema 或字段不合法时抛出 `CellNibJsonError`。未闭合的图块会返回带 `error` 的 Markdown v1 对象。运行 `node tools/check-sdk.mjs` 检查正常与错误路径。

渲染库的只读 `ElementView` 还可以直接读取图元标记、虚线和填充状态、class、文字内容、来源区间以及包围盒命中结果。SVG 样式扩展使用 `Settings::with_custom_styles`，它只接受单个 CSS class 名称和对应声明体，不会改变 `cellnib.scene.v1` 的字段。
