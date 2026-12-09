# CellNib

A MoonBit port of Svgbob for rendering ASCII diagrams as SVG.

CellNib 将字符图渲染为 SVG。**MoonBit 可以把同一份渲染核心编译为 JavaScript、原生代码（Native）、Wasm 和 Wasm GC。** 浏览器中的离线编辑器、Node.js 文档脚本和原生构建工具可以共用这套渲染规则。[各后端的调用方式](#渲染后端)

参赛候选版为 `lampclaw/cellnib@0.2.0`。`to_svg(input : String) -> String` 接收多行字符图。渲染器支持正交连线、四向箭头、圆角、竖向虚线、空心指针端点和双引号文字。

```moonbit
fn diagram() -> String {
  @cellnib.to_svg("+------+\n| Cell +--->\n+------+")
}
```

![CellNib 渲染的带文字方框和右向箭头](verification/fixtures/box-arrow.cellnib.svg)

浏览器默认打开 Google《Comprehensive Rust》移动前的栈堆图。把 `s1` 改成 `s9`，预览和下载都会更新。切换到移动后图，可以看到 `s2` 指向同一段堆内存。示例菜单也保留了方框、流程和分支。两张栈堆图都与 Rust 参考图逐像素一致，完整课程样例集通过 8/28。[离线演示源码](playground/app/main.mbt) · [逐图对照报告](verification/course-report.md)

### 渲染后端

Rust 版 Svgbob 的在线编辑器会加载单独的 Wasm 模块，CellNib 的网页调用方可以直接导入编译生成的 JavaScript。Typograms 也适合用 JavaScript 在网页里绘图。如果还要在 MoonBit 原生工具中生成同一张图，CellNib 可作为库直接编入可执行文件，省去运行 JavaScript 的步骤。[Svgbob 在线编辑器](https://ivanceras.github.io/svgbob-editor/) · [Typograms 用法](https://google.github.io/typograms/)

| 后端 | 调用方式 |
| --- | --- |
| JavaScript | Rabbita 离线编辑器直接运行编译后的 JavaScript。运行 `moon build --target js --release browser` 可生成 ES 模块，网页和 Node.js 构建脚本都可导入 `toSvg` 并传入字符图文本。[JavaScript 接口](browser/export.mbt) |
| Native | MoonBit 文档构建工具可直接调用 `@cellnib.to_svg`。仓库里的 `verification` 命令接受多行字符图，将 SVG 写到标准输出。[本地渲染入口](verification/main.mbt) |
| Wasm、Wasm GC | 使用 MoonBit 的 `moonrun` 在两个后端运行渲染核心。两者生成的方框箭头样例均与 JavaScript、Native 的输出逐字节一致。[复核步骤](verification/README.md) |

从仓库根目录运行以下命令，可以检查库、在四个后端运行同一组测试，并在本地生成样例 SVG。

```sh
moon check
moon test --target all
moon run --target native verification -- "$(cat verification/fixtures/box-arrow.bob)"
```

几何兼容范围以 ASCII 网格和 Svgbob 的默认尺寸为准。渲染使用 MoonBit 核心库，黑盒测试用 XML 解析器读取参考图。Unicode 框线、全角字符宽度及部分复杂连接仍有差异。[Rust 参考图](verification/fixtures/box-arrow.svg) · [验证说明](verification/README.md) · [开发路线](docs/development.md)

### 打开或构建浏览器演示

从源码构建时，在仓库根目录运行下列命令。首次构建需要获取 MoonBit 依赖。完成后用浏览器打开 `demo/index.html`。

```sh
moon run tools/build-demo.mbtx
```

Rabbita 0.17.2 负责页面、输入事件与状态更新。编辑器调用本地 `@cellnib.render`，一次取得 SVG 和画布尺寸。MoonStyle 0.4.0 从 MoonBit 样式声明生成 CSS。两个依赖都在独立的 `playground` 模块中。[页面和交互](playground/app/main.mbt) · [示例与状态](playground/app/examples.mbt) · [样式](playground/styles/styles.mbt)

构建生成的 JavaScript 和 CSS 位于 `demo/`，打开 `demo/index.html` 即可离线编辑和下载 SVG。

### 核对浏览器导出与本地构建

1. 在 CellNib 源码仓库根目录运行 `moon check`，生成 `_build/` 目录。
2. 打开离线演示，选择方框与箭头示例，把框内的 `Cell` 改成 `Moon`，保持连线原样。点击“下载 SVG”，将下载的 `cellnib.svg` 保存到 `_build/`。
3. 在仓库根目录运行以下命令。第一条命令在同一份样例上替换文字，用 Native 后端生成 SVG。第二条命令给网页文件补上命令行输出所带的末尾换行，然后逐字节比较。

```sh
moon run --target native verification -- "$(sed 's/Cell/Moon/' verification/fixtures/box-arrow.bob)" > _build/box-arrow.cli.svg
(cat _build/cellnib.svg && printf '\n') | cmp - _build/box-arrow.cli.svg
```

`cmp` 成功时无输出，退出码为 0。把 `--target native` 换成 `--target js`、`--target wasm` 或 `--target wasm-gc`，重复最后两条命令即可用同一份网页下载文件复核其他后端。

## 来源与授权

本项目是 Svgbob 0.7.6 的独立 MoonBit 移植，沿用 Apache-2.0。上游版权声明为 `Copyright 2016 Jovansonlee B. Cesar`。课程字符图、参考 SVG 及演示中的两幅示例按 CC BY 4.0 提供。逐图来源与作者见课程索引。[课程署名与许可证](verification/course/README.md)

直接移植的文件按来源指引注明对应的 Rust 路径和修改内容。[LICENSE](LICENSE) · [来源指引](docs/upstream.md) · [Svgbob 上游](https://github.com/ivanceras/svgbob)
