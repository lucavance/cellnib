# 验证 CellNib 的渲染结果

本仓库使用 [`toolchain.json`](../toolchain.json) 固定 MoonBit 工具链。开始验证前可运行
`moon run tools/check-toolchain.mbtx`，再运行
`MOON_REGISTRY_API=1 moon run tools/check-dependencies.mbtx` 检查 registry 依赖状态。
依赖出现新版本时只记录报告，当前 manifest 不会自动改写。

## 本地 HTTP 服务

在源码根目录运行 `moon run tools/check-http.mbtx`。[脚本](../tools/check-http.mbtx)安装临时可执行文件，通过 `serve --port 0` 启动本机服务，读取系统实际分配的地址，完成验收后停止服务并清理临时目录。

- 比较 28 份课程原稿和 4 份本地样例在默认、兼容及严格模式下的 HTTP 响应和 CLI 输出。另测严格模式下的单次请求切换与恢复。预期 96/96 组逐字节一致。
- 检查版本、响应类型、空输入、非法 UTF-8、路由和查询参数错误。16 个并发请求交替使用两种渲染设置，逐个核对输出。
- 验证声明长度超限时提前返回 413、合法的 `100 Continue` 握手，以及分块传输正好 128 KiB 和超过 1 字节的边界。

[用 curl 手动复核](../docs/http.md#启动和调用)

## 原生命令行工具

在源码根目录运行以下命令，无需安装 Rust、Node.js 或图像比较工具。

```sh
moon test cmd/cellnib --target native --deny-warn
moon run tools/check-cli.mbtx
```

第一条检查两种排版方式和样式参数。第二条将 [cellnib](../cmd/cellnib/main.mbt) 和 [verification](main.mbt) 编译安装到临时目录。后者直接调用库函数，脚本会去掉它用 `println` 追加的一个换行，保留 SVG 的全部正文，再与正式命令的标准输出和批量文件比较。

[验收脚本](../tools/check-cli.mbtx) 使用 28 份课程原稿和 4 份本地样例。默认、兼容及严格模式合计 96 组，每组都检查单图和目录输出。另测管道、空输入、内联换行、中文路径、参数错误、非法 UTF-8 和原稿保护。成功时显示 `96 sample/mode pairs` 和 `CLI streams, flags, errors and output protection passed`。临时目录会自动清理。[日常用法](../docs/cli.md)

## 底层公开接口

在源码根目录运行以下命令。前三条分别检查原始网格、图元与导出、文档中的示例。最后一条包含全部测试和公开函数的文档示例。

```sh
moon test cell_grid_test.mbt --target all --deny-warn
moon test scene_test.mbt --target all --deny-warn
moon test scene.mbt.md --target all --deny-warn
moon test --target all --deny-warn
```

[网格测试](../cell_grid_test.mbt)覆盖原始行、宽字符续列、引号和越界。[图元测试](../scene_test.mbt)在两种模式下逐项核对可见 SVG 节点和公开图元，保留绘制顺序。另行验证箭头坐标、Legend 归属、文字转义和同一场景多次缩放导出。[使用示例](../scene.mbt.md)

## 图元来源

运行 `moon run tools/check-provenance.mbtx` 检查 28 份课程输入和 4 份本地样例。已运行过固定上游对照时，可再运行 `moon run tools/check-provenance.mbtx -- --upstream`，加入缓存中的 8 份 Svgbob 0.7.6 原稿并更新[逐类报告](provenance-report.md)。三种模式独立计数，课程图含重复引用。零分母代表该类型没有出现。

检查依据为原始输入和公开的图元序列。区间必须非空、按行列排序且相邻区间已合并，不能越界或拆分代理对。按区间提取的文字必须能还原标签。任意图元缺少来源会导致这组固定样例的检查失败。单元测试另外核对箭头、双线框、圆角、平行斜线、组合符和跨列文字的具体归属。[来源测试](../source_span_test.mbt)

## 上游样例与四后端

在仓库根目录执行 `moon run tools/check-upstream.mbtx`。需要 Moon、Node.js、Rust/Cargo、Git、uvx 和 Cairo。首次运行会将 Svgbob 0.7.6 克隆到 `_build/upstream-check/`，核对提交号后在副本中构建参考程序。如果已有该标签的本地 Git 仓库，可在首次运行时设置 `SVGBOB_SOURCE=../svgbob`。[上游报告](upstream-report.md) · [验收脚本](../tools/check-upstream.mbtx)

默认模式还可以单独运行 `moon run tools/check-upstream.mbtx -- --default-geometry`。该门禁忽略文字图元，审计线段、圆弧、矩形和端点等非文字几何，结果写入[默认几何报告](default-geometry-report.md)。`demo.bob`、`example.bob` 和 `long.bob` 的差异来自默认文字列规则，报告会保留其计数，纯几何样例仍按失败处理。升级兼容轨使用 `--master --default-geometry`，结果写入 `upstream-master-default-geometry-report.md`。

升级兼容轨使用 `moon run tools/check-upstream.mbtx -- --master`，固定 master 提交为 `6d00ad9b1b091eb08f0a149cc58d1abf24a30859`，报告写入 [upstream-master-report.md](upstream-master-report.md)，不会覆盖 `0.7.6` 报告。添加 `--svgbob-text` 可生成[升级轨兼容报告](upstream-master-svgbob-text-report.md)，再加 `--strict-elements` 可生成[严格报告](upstream-master-strict-elements-report.md)。`--master --circles` 和 `--master --strokes` 分别生成[圆弧报告](upstream-master-circles-report.md)与[字符线段报告](upstream-master-strokes-report.md)。固定提交之间的[文件差异](upstream-refresh-report.md)可用 `--refresh-report` 离线复核。[更新流程](../docs/upstream.md#核对与更新)

14 个输入直接读取固定源码，包含全部八个 `.bob` 综合样例、五个基础图形和一个样式测试。每个输入先核对四后端输出的 SVG 字节，再比较 Rust 与 Native 的画布和 RGB 像素。高图按 2048 像素分条，用同一坐标下的 RGB 三个通道比较，每个有差异的像素只计一次，同时记录首个差异坐标。所有 14 份原稿都要求画布尺寸与 Rust 相同，五个基础样例、styling、`circles.bob`、`circles_generated.bob`、`simple.bob` 和 `circuits.bob` 还要求整图像素一致。脚本也会逐项对照 `circuits.bob` 的全部可见图元和 `merge.bob` 的所有非文字图元，保留重复项。`merge.bob` 的整图对照仍包含文字。后端分歧、门槛退化或执行失败均返回非零状态。缓存齐全时可设置 `UV_OFFLINE=1` 离线使用固定版本的栅格工具。

兼容模式使用同一组原稿，另行运行 `moon run tools/check-upstream.mbtx -- --svgbob-text`，生成[兼容模式报告](svgbob-text-report.md)。默认报告与兼容报告互不覆盖。两种报告最后一列分别统计只出现在 Rust 和只出现在 CellNib 的可见图元数量。对照时保留文字、样式类和重复项，忽略 XML 节点排列顺序。像素对照会捕获绘制顺序对画面的影响。

兼容模式要求 14 份画布与整图像素全部相同。另有 13 份要求可见图元逐项相同。`long.bob` 中，Rust 会在矩形和框线已有的笔画上重复输出实线。该图允许 Rust 一侧多出最多 35 条普通实线。每条线必须完整落在 CellNib 已输出的直角矩形的一条边上，其他差异均会使检查失败。完整 SVG 字节一致是同一模式下四个 MoonBit 后端之间的要求。

`moon run tools/check-upstream.mbtx -- --svgbob-text --strict-elements` 使用[严格模式](svgbob-strict-elements-report.md)单独检查全部 14 份输入。所有图元、文字、样式类和重复项必须匹配，`long.bob` 也没有豁免。重放逻辑按共享框线字符的笔画归属判断，普通兼容模式保持原有输出。

`moon run tools/check-upstream.mbtx -- --internal-tests` 运行固定版 Rust 库单元测试，以及[25 个 MoonBit 对应用例](../upstream_internal_wbtest.mbt)的四后端测试。`test_span.rs` 涵盖连通分组、坐标和形状，`test_circle_map.rs` 涵盖半径和方向。Rust `test_circle1` 的 11 个中间分组由 Rust 原断言验证，CellNib 在分组前已提取整圆，检查最终圆心、半径及图元个数。两条命令均可加 `--master` 切换到固定主线。

单独检查字符图时，在源码根目录运行以下命令。第一条显示完整标识符，第二条按上游规则将下划线画成基线。

```sh
moon run --target native verification -- 'a_b'
moon run --target native verification -- --svgbob 'a_b'
```

## 字符与连线专项

在源码根目录执行 `moon run tools/check-upstream.mbtx -- --strokes`，环境和固定提交与上游对照一致。脚本从 Svgbob 0.7.6 的 `src/map/unicode_map.rs` 提取全部 93 个不同字符，逐个渲染，再单独测试特殊线段、轮廓、箭头、端点与混合框线。本轮在原有 170 份输入上增加 14 份组合曲边与接点、18 份兼容模式下的文字和触点输入，共 202 份。最后 18 份调用 `to_svg_with_svgbob_text`，其余调用 `to_svg`。每份输入先核对四后端 SVG 字节，再和 Rust 对照画布、可见图元的几何与样式类、整图像素。单个字符通过不代表所有邻接组合都通过。[分类报告](strokes-report.md)

任一输入不一致会使脚本返回非零状态。详细输入与失败原因位于 `_build/upstream-check/strokes.tsv`。三种上游对照共用工作目录，请依次执行。若本机默认的 Rust 工具链缺少 Cargo，可在已安装 stable 的环境下用 `RUSTUP_TOOLCHAIN=stable` 指定本次构建的工具链。

兼容性边界包括代码标识符与空格。CellNib 会保留 `foo_bar` 和 `fn()` 中的标点。引号文字的空格保留在 SVG 正文中，默认用 `white-space: pre` 排版，关闭内嵌 CSS 时使用 `xml:space="preserve"`。不同 SVG 阅读器对空格的排版可能不同。[文字测试](../edge_strokes_test.mbt) · [设置测试](../settings_test.mbt)

## 圆与圆弧专项

在源码根目录执行 `moon run tools/check-upstream.mbtx -- --circles`。环境和固定提交与上游对照相同。脚本按 `circles_generated.bob` 的分节、直径行和空行分隔 250 条输入，保留每行缩进。不同直径有时对应相同原稿，例如直径 4 和 5 的右上四分之一弧。每份原稿在四个后端独立生成 SVG，与固定版 Rust CLI 的实际输出对照。相同输入复用一次结果。[分类报告](circles-report.md)

脚本先核对四后端字节和画布，随后检查唯一可见的圆或弧的几何属性，最后逐像素比较。任一环节出现差异都会返回非零状态。每条记录的上游起始行、类型、标注直径、Rust 与 CellNib 几何数据和结果保存在 `_build/upstream-check/circles.tsv`。

## 28 张课程图

在仓库根目录运行下面的命令，重新生成逐图报告。脚本需要 Moon、uvx 和 Cairo 动态库。首次运行会下载固定版本的 CairoSVG 与 PyPNG，执行比较时使用同一台机器的字体。Git 已保存原始字符图和相应的 Rust 参考 SVG。[逐图报告](course-report.md) · [输入来源与生成方法](course/README.md)

```sh
moon run tools/check-course.mbtx
```

中文排版功能提交 `27a48cb` 通过 **28/28** 个图块、**24/24** 份不同原稿。`0.3.0` 初次候选提交 `bc6c13b` 为 27/28，随后 `ec6b553` 修复了最后一张 Box 链表图。去重依据为完整字符原稿，包括空格和换行。一个原稿的所有出现位置都通过，才计为一份通过。成对的渲染结果保存在 `_build/course-check/`。移动前、移动后、Unicode FFI 和 Box 链表四张图另有四后端整图测试，核对画布、文字坐标和图元。[课程回归测试](../course_test.mbt)

## 本地回归与方框样例

从仓库根目录运行黑盒测试。构建工具将仓库里的输入和 Rust 参考 SVG 编入测试包，在 JavaScript、Native、Wasm 和 Wasm GC 上运行同一组测试，用 XML 解析器读取输出并核对几何元素。渲染核心使用纯 MoonBit 字宽库 `moonbit-community/unicodewidth@0.2.1`，回归测试用 `marianoguerra/xml@0.2.2` 读取 SVG。首次运行需要联网获取依赖。

课程原稿和参考 SVG 的嵌入规则位于 [`fixtures/moon.pkg`](fixtures/moon.pkg)。生成的
`*_generated.mbt` 文件与原始验证资源同目录，根包测试通过测试目标别名读取这些常量。

```sh
moon check --target all --deny-warn --no-mbti
moon test --target all --deny-warn
moon run --target wasm verification -- "$(cat verification/fixtures/box-arrow.bob)" > _build/box-arrow.svg
cmp _build/box-arrow.svg verification/fixtures/box-arrow.cellnib.svg
```

四个后端运行相同的渲染、排版、样式与坐标测试。最后两条命令将 Wasm 后端生成的 SVG 与仓库中的 CellNib 输出逐字节比对。将 `--target wasm` 依次换成 `wasm-gc`、`js` 和 `native`，重复最后两条命令即可复核其他后端。Moon 用 `moonrun` 执行两个 Wasm 目标，用 Node.js 执行 JavaScript 目标。[CellNib 输出](fixtures/box-arrow.cellnib.svg) · [Rust 输出](fixtures/box-arrow.svg)

要用自己编辑过的图做同样的核对，可以从离线演示下载 SVG，再与各后端的输出比较。[核对浏览器导出与本地构建](../README.md#核对浏览器导出与本地构建)

当前演示可切换九个示例。课程图的浏览器复核覆盖五份下载，包括移动前、移动后、把 `s1` 改成 `s9` 的移动前图、原始 FFI 图，以及把 `~` 改成 `-` 的 FFI 图。五份均与 JavaScript 的 `toSvg` 和四个后端 CLI 的 SVG 正文一致。验证程序末尾另加一个换行。

要复核 Box 链表图，在源码根目录执行 `moon run tools/build-demo.mbtx`，断网打开 `demo/index.html`，将 Box 原稿完整粘贴到编辑框。画布应为 696 × 176，下载的 SVG 应与下方四个后端的输出正文逐字节一致。将下载文件保存为 `_build/box-list.download.svg` 后，可运行以下命令对照四个后端。[Box 原稿](course/smart-pointers--box-2.bob)

```sh
for backend in js native wasm wasm-gc; do
  moon run --target "$backend" verification -- "$(cat verification/course/smart-pointers--box-2.bob)" > "_build/box-list.$backend.svg" || exit 1
  (cat _build/box-list.download.svg && printf '\n') | cmp - "_build/box-list.$backend.svg" || exit 1
done
```

## 浏览器实际下载

```sh
moon run tools/build-demo.mbtx
moon build --target js --release browser
node tools/check-sdk.mjs
node tools/check-browser.mjs --required
```

使用支持内置 WebSocket 的 Node.js 和系统 Chrome 或 Chromium。可用 `CHROME_BIN` 指定可执行文件。省略 `--required` 且系统未安装浏览器时脚本会显示跳过。脚本使用临时用户目录和回环 HTTP 服务，通过 DevTools Protocol 模拟桌面点击和移动端触摸，不依赖 npm 包。

每个视口实际下载 16 份文件，包括 9 个字符图示例、2 份编辑结果及其重置结果、2 个 Markdown 图块和 1 个含 `a_b` 的兼容图块。三个视口共 48 份。每次使用单独的空目录，校验文件名、预览内容及落盘字节。普通图使用 JavaScript `toSvg` 对照，`svgbob` 围栏使用 Native 兼容入口对照。另检查只读来源选择、排版切换和未闭合围栏的报错与恢复。

## 跨线与连接点

在源码根目录运行 `moon run tools/build-demo.mbtx` 后打开 `demo/index.html`，选择「跨线与连接点」。[字符原稿](fixtures/signal-crossing.bob)同时用于编辑器和连线专项。默认画布为 264 × 160，输入线在 (84, 56) 处分支，时钟线在 (124, 56) 附近以半径 12 的圆弧跨过输入线。将 `)` 改为 `(`，确认弧线反向、两条线路去向不变。重置后，原稿和 SVG 应恢复。

## 圆弧进度图

1. 运行 `moon run tools/build-demo.mbtx`，断网打开 `demo/index.html`，选择「圆弧进度图」。原稿与四后端测试共用[同一份文件](fixtures/arc-progress.bob)。
2. 核对画布为 328 × 128。三条路径从正上方顺时针转过 90°、180° 和 270°。最右侧整圆的圆心为 (284, 40)，四个图形的半径都是 32 像素。只有整圆带有 Legend 的 `a` 类。[坐标与样式测试](../arc_progress_test.mbt)
3. 下载原图，把「完成」改成「达标」，把 `#ccfbf1` 改成 `#fef3c7` 并下载。重置示例后再下载一次。首尾文件应完全一致。中间一份应保留三条弧线及所有坐标，只改变文字和填色。

早期手工复核使用断网 Chromium 在 1366 × 768、390 × 844 和 320 × 720 三种视口下分别下载九个示例。对「跨线与连接点」和「圆弧进度图」分别在编辑后、重置后各下载一次。每种视口 13 份，共 39 份下载，正文均与相同输入的 `toSvg` 及四后端验证程序输出一致。原始进度图在 CairoSVG 2.9.1 下也与 Svgbob 0.7.6 的栅格图逐字节一致。

## 中文排版与框线

三份最短输入核对箭杆起点。每列宽 8 像素。用 `moon run --target native verification -- '中-->'` 可以查看 SVG 中的 `line` 坐标。[回归样例](../display_test.mbt)

| 输入 | CellNib 箭杆起点 x | Svgbob 0.7.6 箭杆起点 x |
| --- | ---: | ---: |
| `中-->` | 16 | 16 |
| `"中"-->` | 32 | 40 |
| `e` + U+0301 + `-->` | 8 | 16 |

CellNib 保留引号在原稿中各占的一列。最后一行的重音符保留在 SVG 文字中，与 `e` 共占一列。这两项是与 Rust 基线有意保留的排版差异。

1. 在源码仓库运行 `moon run tools/build-demo.mbtx`。构建完成后断网，用浏览器打开 `demo/index.html`。
2. 选择「中文流程图」，预览显示 208 × 64。点击“下载 SVG”，再把「输入」改成「采集」并下载。点击“重置”后再次下载。
3. 将原稿和重置图逐字节比较，再将改字后的下载与相同输入经 `toSvg` 及四后端验证程序 生成的 SVG 正文比较。三组对照都应相等。原稿在 CairoSVG 2.9.1 下也与 Rust 参考结果逐像素一致。[流程图原稿](fixtures/chinese-flow.bob) · [JavaScript 导出](../browser/export.mbt)

## 重新生成 Rust 参考图

从 CellNib 仓库根目录运行以下命令。需要 Git、Rust 和 Cargo，首次构建时会下载依赖。上游标签中的三个工作区包在 Cargo.lock 里仍记为 0.7.5，因此在临时副本中让 Cargo 更新锁文件。若本机已有 Svgbob 的 Git 仓库，也可以用其路径替换克隆 URL。[输入文件](fixtures/box-arrow.bob) · [参考 SVG](fixtures/box-arrow.svg)

```sh
(
  set -eu
  ref_dir=$(mktemp -d)
  trap 'rm -rf "$ref_dir"' EXIT
  git clone --quiet --branch 0.7.6 --depth 1 https://github.com/ivanceras/svgbob.git "$ref_dir/svgbob"
  test "$(git -C "$ref_dir/svgbob" rev-parse HEAD)" = 04a9d85c4b1879051f205e9e434e058864c3d36f
  cargo run --quiet --manifest-path "$ref_dir/svgbob/Cargo.toml" -p svgbob_cli -- \
    verification/fixtures/box-arrow.bob -o "$ref_dir/box-arrow.svg"
  cmp verification/fixtures/box-arrow.svg "$ref_dir/box-arrow.svg"
)
```

`cmp` 成功时退出码为 0。该参考 SVG 的 SHA-256 为 `d8b0e93849797b8d7ab3d013e80cff115a79658c8b93121f27bf7a7a51331dbb`。

## MoonBit 渲染的验收点

默认设置下，画布为 104 × 64，文字为 `Cell`。四条框边围出左上角 (4, 8)、右下角 (60, 40) 的矩形。箭杆从右侧边框上的 (60, 24) 水平延伸至 (88, 24)，箭尖位于 (96, 24)。复现 Rust 基线时比对完整文件，验收 MoonBit 实现时比对可见图元和文字，允许节点分组、属性顺序及缩进不同。[首轮测试](../render_test.mbt)

如果比较的是用不同 SVG 路径绘制的等效图形，可以将两份 SVG 在同一环境下栅格化。这张样例在 CairoSVG 2.9.1 下生成的 PNG 已逐字节核对一致。使用已安装的同版本 `cairosvg` 可复核。

```sh
image_dir=$(mktemp -d)
cairosvg verification/fixtures/box-arrow.svg -o "$image_dir/rust.png"
cairosvg verification/fixtures/box-arrow.cellnib.svg -o "$image_dir/cellnib.png"
cmp "$image_dir/rust.png" "$image_dir/cellnib.png"
```
