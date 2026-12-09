# 验证 CellNib 的渲染结果

## 28 张课程图

在仓库根目录运行下面的命令，重新生成逐图报告。脚本需要 Moon、uvx 和 Cairo 动态库。首次运行会下载固定版本的 CairoSVG 与 PyPNG，执行比较时使用同一台机器的字体。Git 已保存原始字符图和相应的 Rust 参考 SVG。[逐图报告](course-report.md) · [输入来源与生成方法](course/README.md)

```sh
moon run tools/check-course.mbtx
```

`0.3.0` 对应源码 `bc6c13b`，通过 27/28 个图块，按原稿去重为 23/24。修复提交 `ec6b553` 通过 **28/28** 个图块、**24/24** 份不同原稿。去重依据为完整字符原稿，包括空格和换行。一个原稿的所有出现位置都通过，才计为一份通过。成对的渲染结果保存在 `_build/course-check/`。移动前、移动后、Unicode FFI 和 Box 链表四张图另有四后端整图测试，核对画布、文字坐标和图元。[课程回归测试](../course_test.mbt)

## 本地回归与方框样例

从仓库根目录运行黑盒测试。构建工具将仓库里的输入和 Rust 参考 SVG 编入测试包，在 JavaScript、Native、Wasm 和 Wasm GC 上运行同一组测试，用 XML 解析器读取输出并核对几何元素。首次运行时 Moon 获取测试依赖 `marianoguerra/xml@0.2.2`。渲染库本身只使用 MoonBit 核心库。

```sh
moon check
moon test --target all
moon run --target wasm verification -- "$(cat verification/fixtures/box-arrow.bob)" > _build/box-arrow.svg
cmp _build/box-arrow.svg verification/fixtures/box-arrow.cellnib.svg
```

`0.3.0` 在四个后端各通过 31 项测试，源码 `ec6b553` 各通过 37 项。最后两条命令将 Wasm 后端生成的 SVG 与仓库中的 CellNib 输出逐字节比对。将 `--target wasm` 依次换成 `wasm-gc`、`js` 和 `native`，重复最后两条命令即可复核其他后端。Moon 用 `moonrun` 执行两个 Wasm 目标，用 Node.js 执行 JavaScript 目标。[CellNib 输出](fixtures/box-arrow.cellnib.svg) · [Rust 输出](fixtures/box-arrow.svg)

要用自己编辑过的图做同样的核对，可以从离线演示下载 SVG，再与各后端的输出比较。[核对浏览器导出与本地构建](../README.md#核对浏览器导出与本地构建)

从 0.3.0 源码构建演示后，浏览器断网打开 `index.html`，可以切换六个示例，编辑、重置并下载 SVG。实际用于逐字节比对的五份下载包括移动前、移动后、把 `s1` 改成 `s9` 的移动前图、原始 FFI 图，以及把 `~` 改成 `-` 的 FFI 图。五份均与 JavaScript 的 `toSvg` 和四个后端 CLI 的 SVG 正文一致。命令行末尾另加一个换行。

要复核最新的 Box 链表图，在源码提交 `ec6b553` 执行 `moon run tools/build-demo.mbtx`，断网打开 `demo/index.html`，将 Box 原稿完整粘贴到编辑框。画布应为 696 × 176，下载文件应为 6,000 字节，SHA-256 为 `8a647af1d54eb018d3f39844d85b72243fef6106fe4e179480a142ad69c6ea02`。将下载文件保存为 `_build/box-list.download.svg` 后，可运行以下命令对照四个后端。[Box 原稿](course/smart-pointers--box-2.bob)

```sh
for backend in js native wasm wasm-gc; do
  moon run --target "$backend" verification -- "$(cat verification/course/smart-pointers--box-2.bob)" > "_build/box-list.$backend.svg" || exit 1
  (cat _build/box-list.download.svg && printf '\n') | cmp - "_build/box-list.$backend.svg" || exit 1
done
```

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
