# CellNib

A MoonBit port of Svgbob for rendering ASCII and Unicode diagrams as SVG.

Source repository [github.com/lucavance/cellnib](https://github.com/lucavance/cellnib).

CellNib 将字符图渲染为 SVG。**MoonBit 可以把同一份渲染核心编译为 JavaScript、原生代码（Native）、Wasm 和 Wasm GC。** 浏览器中的离线编辑器、Node.js 文档脚本和原生构建工具可以共用这套渲染规则。[各后端的调用方式](#渲染后端)

当前发布版为 `lampclaw/cellnib@0.15.0`。`to_svg(input : String) -> String` 接收多行字符图。支持跨线弧、多向节点、单线、双线和混合框线、圆角框、整圆、圆弧、分支、直向与斜向箭头、虚线、圆形与方形端点和双引号文字。中文标签可与 ASCII 连线混排。闭合方框会合并为 SVG 矩形，共用框边和带分支的连接点则保留独立线段。

```moonbit
fn diagram() -> String {
  @cellnib.to_svg("+------+\n| Cell +--->\n+------+")
}
```

![CellNib 渲染的带文字方框和右向箭头](verification/fixtures/box-arrow.cellnib.svg)

从源码运行 `moon run tools/build-demo.mbtx`，用浏览器打开 `demo/index.html`。九个示例中，默认展示 Google《Comprehensive Rust》的移动前栈堆图。选择「跨线与连接点」，可以比较相交的导线和实际连接的分支。选择「圆弧进度图」，可以看到 25%、50%、75% 和 100% 四个阶段。将圆内的「完成」改为「达标」，把 `#ccfbf1` 换成 `#fef3c7`，预览和下载的 SVG 会同步更新。[进度图原稿](verification/fixtures/arc-progress.bob) · [中文流程图](verification/fixtures/chinese-flow.bob) · [构建环境与步骤](#打开或构建浏览器演示)

四个后端均运行渲染、Markdown、源区间和 JSON 回归测试，Native 另测命令行和 HTTP 服务。固定课程的 **28/28** 个图块与 Svgbob 0.7.6 在同一环境下逐像素一致，按原稿去重为 **24/24**。其中 Box 链表图的画布为 696 × 176 像素。[Box 字符原稿](verification/course/smart-pointers--box-2.bob) · [逐图对照报告](verification/course-report.md)

圆与圆弧专项通过 **250/250** 条上游记录，包括 22 个整圆和各 76 个四分之一圆弧、半圆弧、四分之三圆弧。相同原稿只测一次，去重后 **226/226** 份的画布、几何和像素与 Rust 一致。[圆弧专项报告](verification/circles-report.md)

字符与连线专项通过 **202/202** 份输入，覆盖 93 个不同的 Unicode 字符和 109 份组合原稿。组合图形包含线圈、开关触点、共用标点的圆角和斜线分叉。[字符与连线报告](verification/strokes-report.md)

### 在命令行生成 SVG

从源码仓库根目录构建原生命令行工具。下面两条转换命令分别生成一张中文流程图和整套课程插图。

```sh
moon install ./cmd/cellnib --bin _build/bin
_build/bin/cellnib verification/fixtures/chinese-flow.bob -o _build/flow.svg
_build/bin/cellnib build -i verification/course -o _build/course
```

也可以将字符图通过管道传入。用 `--svgbob` 迁移旧图，用 `--scale 2` 放大两倍。[输入输出、样式和退出码](docs/cli.md) · [复核单图和批量结果](verification/README.md#原生命令行工具)

### 本地 HTTP 服务

构建命令行工具后，执行 `_build/bin/cellnib serve --port 3000`。在另一个终端从仓库根目录发送字符图，即可得到 SVG。服务仅监听本机，按 Ctrl+C 停止。

```sh
curl -fsS --data-binary @verification/fixtures/chinese-flow.bob 'http://127.0.0.1:3000/?scale=2' -o _build/flow.svg
```

`GET /` 返回程序名和版本。`POST /` 接收最多 128 KiB 的 UTF-8 原文，可逐次设置 `scale` 和 `svgbob`。[接口与错误码](docs/http.md) · [HTTP 对照验收](verification/README.md#本地-http-服务)

### 从 Markdown 生成图块

`cellnib markdown guide.md -o guide-assets` 会提取 `bob` 和 `svgbob` 围栏，为每个图块生成稳定命名的 SVG，原 Markdown 保持不变。[Markdown 接入说明](docs/markdown.md)

### 读取网格和图元

文档工具可以用 `@cellnib.parse` 提取图中标签和坐标，编辑器可以从同一个解析结果生成预览和导出图。

```moonbit
let drawing = @cellnib.parse("A-->B")
let source = drawing.grid.cell(0, 0)
let elements = drawing.elements
let origins = drawing.annotated_elements()
let preview = drawing.to_svg(settings={ ..@cellnib.Settings::default(), scale: 4.0 })
let full = drawing.to_svg()
```

`grid` 按原稿的显示列和行查询，从零开始。`elements` 按绘制顺序提供线段、圆弧、矩形、圆、多边形和文字。默认一格宽 8、高 16。可选参数 `svgbob_text=true` 可用于迁移旧图。[可运行的接口示例](scene.mbt.md) · [公开签名](pkg.generated.mbti)

`annotated_elements()` 按相同顺序返回图元和来源区间。行从 1 开始，列从 0 开始，按 UTF-16 码元计，结束列不包含在内。合并图元可以对应多个区间，引号文字包含定界符。接口只读。[来源检查报告](verification/provenance-report.md)

`elements_at_source(line, column)` 可直接返回命中位置的图元索引，结果仍按绘制顺序排列。
Markdown 文档可用 `blocks_at_source` 查询图块，`MarkdownBlock::scene` 和 `to_svg` 可在
同一份提取结果上继续解析和导出。浏览器模块还提供 `toSvgWithModes`、`parseJsonWithModes`
和 `createCellNibClient`，其 TypeScript 声明与 JSON 解码错误类型保持同步。

需要统一处理图元和来源区间时，可以使用 `Scene::view()`。它返回 `SceneView`，其中的
`ElementView` 提供 `index()`、`element()`、`kind()`、`bounds()` 和 `source_spans()`。
`Bounds` 是覆盖 SVG 几何的保守坐标包络，适合命中测试和只读检查。`Point::x()`、
`Point::y()` 以及 `Diagram::svg()`、`width()`、`height()` 可避免依赖记录字段布局。
实现层还提供 `internal/core`、`internal/markdown`、`internal/json` 三个适配包，根包
继续保留原有公开字段、方法和构造器。

### 选择文字排版方式

编写新图时，建议使用默认入口 `to_svg`。它按显示列处理中文和表情，把 `a_b`、`fn()` 这类标识符保留为文字。迁移 Svgbob 0.7.6 旧图时，可以调用 `to_svg_with_svgbob_text`。它按上游的 UTF-8 字节跨度合并文字，也沿用上游的连线分段和绘制顺序。需要原样保留的文字可在图中用双引号包围。

```moonbit
let normal = @cellnib.to_svg("a_b")
let legacy = @cellnib.to_svg_with_svgbob_text("a_b")
let quoted = @cellnib.to_svg_with_svgbob_text("\"a_b\"")
```

同一组 14 份上游原稿分别调用两个入口。在每种模式内，四后端的 SVG 字节均一致，14 份画布尺寸均与 Rust 一致。

| 入口 | 整图像素与 Rust 一致 | 适用场景 |
| --- | ---: | --- |
| [`to_svg`](verification/upstream-report.md) | **10/14** | 中文、表情、代码标识符和浏览器编辑器 |
| [`to_svg_with_svgbob_text`](verification/svgbob-text-report.md) | **14/14** | 复用已有的 Svgbob 字符图 |
| [兼容入口加 `strict_elements=true`](verification/svgbob-strict-elements-report.md) | **14/14** | 按含重复项的可见图元集合对照旧图 |

默认模式下，`merge.bob` 的非文字图元全部一致，两行表情符号旁的文字排版仍有差异。`demo.bob`、`example.bob` 和 `long.bob` 也存在差异。兼容模式下，`long.bob` 少输出 35 条与其他笔画重叠的实线。使用 `@cellnib.parse(input, svgbob_text=true, strict_elements=true)` 或 `cellnib --svgbob-strict-elements` 可保留这 35 条线。严格模式下，14 份原稿的图元和样式类均与 Rust 一致，比较时忽略 XML 顺序和分组。结果限于本次固定样本和栅格环境。[复核三种模式](verification/README.md#上游样例与四后端)

### 渲染后端

Rust 版 Svgbob 的在线编辑器会加载单独的 Wasm 模块，CellNib 的网页调用方可以直接导入编译生成的 JavaScript。Typograms 也适合用 JavaScript 在网页里绘图。如果还要在 MoonBit 原生工具中生成同一张图，CellNib 可作为库直接编入可执行文件，省去运行 JavaScript 的步骤。[Svgbob 在线编辑器](https://ivanceras.github.io/svgbob-editor/) · [Typograms 用法](https://google.github.io/typograms/)

| 后端 | 调用方式 |
| --- | --- |
| JavaScript | Rabbita 离线编辑器直接运行编译后的 JavaScript。运行 `moon build --target js --release browser` 可生成 ES 模块，网页和 Node.js 构建脚本都可导入 `toSvg` 并传入字符图文本。[JavaScript 接口](browser/export.mbt) |
| Native | MoonBit 文档构建工具可直接调用 `@cellnib.to_svg`。已有构建脚本可通过 [cellnib 命令](docs/cli.md)读取文件或标准输入并生成 SVG。 |
| Wasm、Wasm GC | 使用 MoonBit 的 `moonrun` 在两个后端运行渲染核心。课程栈堆图、Unicode FFI 图和中文流程图的 SVG 正文均与 JavaScript、Native 一致。[复核步骤](verification/README.md) |

从仓库根目录运行以下命令，可以检查库、在四个后端运行同一组测试，并在本地生成样例 SVG。

```sh
moon check
moon test --target all
moon run --target native cmd/cellnib -- verification/fixtures/box-arrow.bob -o _build/box-arrow.svg
```

每列宽 8 像素，每行高 16 像素。汉字与全角拉丁字母占两列，组合重音占零列，宽度有歧义的字符按一列处理。双引号内保留原文，后续连线按原稿列定位。将绘图字符放入双引号即可保留为文字。[字宽与框线测试](display_test.mbt)

### 绘制连线与双线框

```text
╔════╦════╗
║输入║输出║
╚════╩════╝
  O────▶
```

双线框的内外边界各自闭合，`╒═╕`、`╓─╖` 这类混合框线可以分别接单竖线和单横线。用 `o`、`O`、`*`、`#` 接在线段端部，可表示小空心圆、大空心圆、实心圆和方块。斜线与 `^`、`v` 或 `V` 相接时可画斜向箭头。纵向相连的 `!`、`:` 形成虚线，单独的标点仍保留为文字。

`___` 在单元格下沿绘制，`‾‾‾` 在上沿绘制。CellNib 保留 `foo_bar` 和 `fn()` 这类代码标识符。按 Svgbob 0.7.6 的映射，`▁` 和 `▇` 渲染成同样高度的色块。[双线框测试](double_lines_test.mbt) · [端点和箭头](markers_test.mbt) · [Unicode 符号](symbols_test.mbt) · [斜线连接](diagonals_test.mbt)

渲染核心使用 MoonBit 核心库和纯 MoonBit 字宽库 `moonbit-community/unicodewidth@0.2.1`。测试用 `marianoguerra/xml@0.2.2` 解析 SVG。[依赖声明](moon.mod) · [验证说明](verification/README.md)

### 跨线与连接点

在[信号分支原稿](verification/fixtures/signal-crossing.bob)中，`o` 把输入信号分到 TX 和 LOG。时钟线在 `)` 处绕过横线，继续通往 SYNC。把 `)` 换成 `(`，跨线弧会朝另一侧弯曲。需要直接相连的十字节点时使用 `+`。

```text
              CLK
               |
 .----.        |          .----.
 | IN | --o----)--------->| TX |
 '----'   |    |          '----'
          |    |
          |    '---------> SYNC
          |
          '--------------> LOG
```

重复的 `=` 会画出两条平行线。双引号可保护运算符和标点，例如 `"a == b"`。[复合图形测试](crossings_test.mbt)

### 绘制圆与圆弧

以下原稿以相同半径依次画出四分之一圆弧、半圆弧、四分之三圆弧和整圆。前三个图形使用 SVG 路径的 `A` 命令，整圆输出为 `circle`。保留各行开头的空格，弧线方向由字符位置决定。将 `()` 写成 `"()"` 可以让括号保持为文字。

```text
  __         __         __        ___
    '.         '.         '.    ,'{a}'.
      )          )  (       )  ( 完成  )
               .'    `.   .'    `.   .'
             -'        `-'        `-'

 25%        50%        75%       100%
# Legend:
a = {fill: #ccfbf1; stroke: #0f766e;}
```

默认画布为 328 × 128，半径均为 32 像素。`{a}` 将下方的填色和描边绑定到整圆。`Settings.scale` 会同时缩放圆心、半径与圆弧端点。[整圆测试](circles_test.mbt) · [圆弧测试](arcs_test.mbt) · [进度图测试](arc_progress_test.mbt)

### 设置画布与图形样式

默认每列 8 像素。传入 `Settings` 可以分别指定列宽、字号、字体、描边颜色与宽度、实心图形填色和背景。`Settings::for_debug()` 关闭背景、内嵌 CSS 和标记定义。三个布尔字段 `include_backdrop`、`include_styles`、`include_defs` 控制这些输出。`to_svg_compressed` 只移除序列化换行，不改变图形内容。固定画布宽高时，仍按所选列宽绘制图元。[公开接口](pkg.generated.mbti)

```moonbit
let settings = { ..@cellnib.Settings::default(), scale: 6.5, stroke_color: "navy" }
let automatic = @cellnib.to_svg_with_settings("-->", settings)
let fixed = @cellnib.to_svg_with_override_size("-->", settings, 120.0, 48.0)
```

在单独一行写 `# Legend:`，然后按声明顺序给类名设置 CSS。以下示例为闭合方框使用两条规则。标签归属最内层的闭合方框或整圆。轮廓外或双引号中的标签作为文字保留。[样式测试](legend_test.mbt)

```text
+----------+
| {a,b} OK |
+----------+
# Legend:
a = { fill: papayawhip; }
b = { stroke: navy; }
```

### 打开或构建浏览器演示

参赛仓库交付演示源码和手写 HTML 入口。安装 MoonBit 工具链和本机 C 编译器，在源码仓库根目录运行以下命令。首次构建需要联网获取依赖。

```sh
moon run tools/build-demo.mbtx
```

Rabbita 0.17.2 负责页面、输入事件与状态更新。字符图模式调用 `@cellnib.parse` 和 `Scene::to_svg`，Markdown 模式调用 `@cellnib.parse_markdown`，按图块生成预览并显示只读来源范围。MoonStyle 0.4.0 从 MoonBit 样式声明生成 CSS。两个依赖都在独立的 `playground` 模块中。[页面和交互](playground/app/main.mbt) · [示例与状态](playground/app/examples.mbt) · [样式](playground/styles/styles.mbt)

脚本在本机生成 `demo/playground.js` 和 `demo/playground.css`。用浏览器直接打开 `demo/index.html`，即可断网切换示例、编辑和重置。字符图模式可下载 SVG，Markdown 模式按图块提供稳定命名的 SVG 旁路文件。选择「课程 FFI · Unicode 框线」，把 `~` 改成 `-`，可观察双向箭头从虚线变为实线。

### 核对浏览器导出与本地构建

[自动化下载检查](verification/README.md#浏览器实际下载)覆盖桌面和两种手机宽度的 48 份 SVG。也可以手工核对单个示例。

1. 在 CellNib 源码仓库根目录运行 `moon check`，生成 `_build/` 目录。
2. 打开离线演示，选择方框与箭头示例，把框内的 `Cell` 改成 `Moon`，保持连线原样。点击“下载 SVG”，将下载的 `cellnib.svg` 保存到 `_build/`。
3. 在仓库根目录运行以下命令，用同样的文字生成 SVG，再与下载的文件逐字节比较。

```sh
moon install ./cmd/cellnib --bin _build/bin
sed 's/Cell/Moon/' verification/fixtures/box-arrow.bob | _build/bin/cellnib -o _build/box-arrow.cli.svg
cmp _build/cellnib.svg _build/box-arrow.cli.svg
```

`cmp` 成功时无输出，退出码为 0。另可使用 [verification 验证入口](verification/README.md#上游样例与四后端)对照四个后端。该入口通过 `println` 额外输出一个换行，正式命令和浏览器导出均保留库返回的 SVG 原文。

## 来源与授权

本项目是 Svgbob 0.7.6 的独立 MoonBit 移植，沿用 Apache-2.0。上游版权声明为 `Copyright 2016 Jovansonlee B. Cesar`。课程字符图、参考 SVG 及演示中的三幅课程示例按 CC BY 4.0 提供。逐图来源与作者见课程索引。[课程署名与许可证](verification/course/README.md)

直接移植的文件按来源指引注明对应的 Rust 路径和修改内容。[LICENSE](LICENSE) · [来源指引](docs/upstream.md) · [Svgbob 上游](https://github.com/ivanceras/svgbob)
