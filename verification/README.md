# 复现方框箭头参考图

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

默认设置下，画布为 104 × 64，文字为 `Cell`。四条框边围出左上角 (4, 8)、右下角 (60, 40) 的矩形。箭杆从右侧边框上的 (60, 24) 水平延伸至 (88, 24)，箭尖位于 (96, 24)。复现 Rust 基线时比对完整文件，验收 MoonBit 实现时比对这些可见图元和文字。[首轮开发目标](../docs/development.md)
