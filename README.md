# CellNib

Render ASCII and Unicode diagrams as SVG with MoonBit.

CellNib 把纯文本或 Markdown 里的字符图转换成 SVG。它移植了 [Rust Svgbob 0.7.6](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f) 的图形识别规则，并让文档构建工具和浏览器编辑器共用一份 MoonBit 渲染核心。

[源码仓库](https://github.com/lucavance/cellnib) · 开发版本 `lampclaw/cellnib@0.18.0` · [公开接口](pkg.generated.mbti) · [项目结构](docs/development.md)

## 用这份 README 生成一张图

下面是一个真正的 `bob` 代码块。汉字各占两列，箭头从左框的分支点指向右框。

```bob
┌────────┐     ┌────────┐
│ 输入   ├---->│ 输出   │
└────────┘     └────────┘
```

![CellNib 生成的 SVG，输入框通过向右箭头连接输出框](verification/fixtures/chinese-flow.cellnib.svg)

1. 准备 [MoonBit 工具链](toolchain.json) 和本机 C 编译器。下载或克隆[当前源码](https://github.com/lucavance/cellnib)，进入含本文件和 `moon.mod` 的仓库根目录。首次使用请联网运行 `moon update`。
2. 运行下面的命令，直接从这份 README 提取字符图。

   ```sh
   moon run --target native cmd/cellnib -- markdown README.md -o _build/readme
   ```

3. 用浏览器打开 `_build/readme/README-1.svg`。画布应为 **208 × 64**，内容与上图一致，README 保持原样。

### 在浏览器里修改同一张图

在仓库根目录运行 `moon run tools/build-demo.mbtx`。首次构建需要联网，之后可以用浏览器离线打开 [`demo/index.html`](demo/index.html)。选择「中文流程图」，把“输入”换成“采集”，即可看到 SVG 预览同步更新。点击「下载 SVG」保存结果。

### 0.17.0 新增的双向只读高亮

在同一个 Playground 里选择「Markdown 多图块」，用第二张图的 `A--->B` 试一下。

1. **从原稿找到图元**　在「Markdown 来源」第 12 行点击末尾的 `B`。第二张 SVG 的黄色选框会框住 `B`。
2. **从图元找到原稿**　先在同一行点 `A`，再点第二张 SVG 里的 `B`。原稿高亮会从 `A` 切回第 12 行的 `B`，即原 Markdown 文档的 UTF-16 列区间 `[5, 6)`（从 0 计数）。

在单图模式下，也可以点击「图元与来源」列表定位原稿。高亮只用于查看，下载的 SVG 仅包含图形本身。

### 0.18.0 只读图元视图与样式扩展

库接口在保留 `Scene::element_views()` 的基础上增加了图元的标记、虚线、填充、CSS class、文字内容和保守包围盒命中查询。渲染方可以用 `Settings::with_custom_styles` 追加 class 规则，规则会在 `# Legend:` 样式之后输出。样式名只接受字母、数字、下划线和短横线组成的 CSS class 名称。

## MoonBit 在这里做了什么

| MoonBit 能力 | 在 CellNib 中的用法 |
| --- | --- |
| 同一份源码编译到多个后端 | Native 用于命令行和本地 HTTP 服务，JavaScript 用于网页和 Node.js，Wasm 和 Wasm GC 也运行同一套核心测试。 |
| 直接导出 JavaScript 函数 | [浏览器模块](browser/export.mbt) 提供 `toSvg` 等入口，网页无需另行加载 Wasm 二进制文件。 |
| 枚举、模式匹配与只读数组 | 解析一次得到 `Scene`，调用方可区分六类图元、读取位置和来源，再以不同尺寸导出 SVG。 |
| 字符串按 UTF-16 码元索引 | [图元来源](source_span.mbt)的列号可直接用于 JavaScript 的行内 `slice`，中文和表情无需换算为 UTF-8 字节位置。 |
| 标准库异步 I/O | [原生命令行工具](cmd/cellnib/main.mbt) 处理文件和管道，同一程序可启动[本地 HTTP 服务](docs/http.md)。 |

在 MoonBit 项目中添加模块并在 `moon.pkg` 导入 `"lampclaw/cellnib"`，即可使用库接口。

```moonbit
fn diagram() -> String {
  let scene = @cellnib.parse("A --> B")
  scene.to_svg()
}
```

[可运行的图元查询示例](scene.mbt.md) · [命令行与批量转换](docs/cli.md) · [Markdown 提取](docs/markdown.md) · [JSON 与 JavaScript SDK](docs/json.md)

## 与 Svgbob 的异同

两者都能识别框线、分支、跨线、箭头、圆和圆弧，支持 Legend 样式、批量导出和 HTTP 渲染。以下比较以 [Svgbob 0.7.6 源码](docs/upstream.md) 为准。

| 使用场景 | Svgbob | CellNib |
| --- | --- | --- |
| [组合字符排版](verification/README.md#中文排版与框线) | `e` 加组合重音 U+0301 后接 `-->`，箭杆从 x=16 开始 | 默认将两者排在同一列，箭杆从 x=8 开始 |
| 文档构建 | 可通过 mdBook 等外部集成使用 | 库和 CLI 内置 `bob`、`svgbob` 围栏提取，保留正文，按图块生成独立 SVG |
| 编辑器与插件 | 公开 Rust 缓冲区、原始片段和 Sauron 节点 | 提供只读网格、图元、UTF-16 来源区间、版本化 JSON 和带 TypeScript 类型的 JS SDK |
| 适用边界 | 已有 Rust 工具链或依赖底层可变缓冲区的项目可直接复用 | 适合 MoonBit 和 Web 项目，未复刻全部 Rust 底层接口，不能由图元反向改写原稿 |

### 选择文字排版方式

新图默认按显示列处理中文、表情和代码标识符。例如 `a_b` 保留为一个标签，旧图模式会把下划线画成线段。按下表选择迁移方式。

| 模式 | CLI 选项 | 与 Rust 整图像素一致 |
| --- | --- | ---: |
| [默认排版](verification/upstream-report.md) | 无 | 10/14 |
| [旧图兼容](verification/svgbob-text-report.md) | `--svgbob` | 14/14 |
| [严格元素兼容](verification/svgbob-strict-elements-report.md) | `--svgbob-strict-elements` | 14/14 |

默认模式下 `demo`、`example`、`long` 和 `merge` 有差异。普通兼容模式省略了 `long.bob` 中 35 条重叠实线，严格模式保留它们。结果限于固定样本和相同栅格环境。三种模式下，四个 MoonBit 后端各自在同一模式内输出的 SVG 均逐字节一致。

## 验收结果

| 检查 | 结果 |
| --- | --- |
| [Google Comprehensive Rust 课程图](verification/course-report.md) | 28/28 逐像素一致，去重后 24/24 |
| [圆与圆弧](verification/circles-report.md) · [字符与连线](verification/strokes-report.md) | 250/250 · 202/202 |
| [四后端测试](verification/README.md#本地回归与方框样例) | Native 225/225 · JS 220/220 · Wasm 219/219 · Wasm GC 219/219 |
| [CLI](verification/README.md#原生命令行工具) · [HTTP](verification/README.md#本地-http-服务) | 各 96 组样例与模式组合 |
| [Chromium 实际下载](verification/README.md#浏览器实际下载) | 桌面和两种手机视口共 48 份 SVG |

运行 `moon test --target all --deny-warn` 复核四后端测试，JavaScript 后端需要 Node.js。[详细复核步骤](verification/README.md) · [图元来源覆盖率](verification/provenance-report.md) · [固定上游主线对照](verification/upstream-master-strict-elements-report.md)

## 来源与授权

CellNib 沿用 Svgbob 的 [Apache-2.0 许可证](LICENSE)，保留原作者声明 `Copyright 2016 Jovansonlee B. Cesar`。课程字符图、参考 SVG 和演示中的课程示例按 CC BY 4.0 提供。[课程署名与许可证](verification/course/README.md) · [演示组件声明](demo/NOTICE)
