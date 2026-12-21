# 上游版本与来源

Svgbob 基线为标签 `0.7.6`，提交为 `04a9d85c4b1879051f205e9e434e058864c3d36f`。单独克隆 CellNib 后也可以获取此版本并复核输出。[固定版本的源码](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f) · [复现命令](../verification/README.md)

升级兼容轨固定 Svgbob master 提交 `6d00ad9b1b091eb08f0a149cc58d1abf24a30859`。当前主线与 `0.7.6` 的渲染源文件相同，仅增加了 `example.bob` 中的 Unicode 垂直线样例。运行 `moon run tools/check-upstream.mbtx -- --master`，结果写入独立的 `verification/upstream-master-report.md`。固定基线报告仍以 `0.7.6` 为准。

| 查找内容 | 固定版本的入口 |
| --- | --- |
| 字符与图元查询 | 参考 [CellBuffer](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer/cell_buffer.rs) 和 [FragmentBuffer](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer/fragment_buffer.rs)。CellNib 通过 [Scene](../scene.mbt.md) 提供只读网格和合并后的可见图元。上游可变缓冲区、原始片段和源区间未公开。 |
| 默认 SVG 渲染 | `to_svg` 读取文本，创建 `CellBuffer` 并将节点序列化为 SVG。[库入口](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/lib.rs) |
| 字符邻域与图元 | 字符、邻接关系和几何图元由这两个模块处理。[buffer](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer) · [map](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/map) |
| 整圆与圆弧 | [上游轮廓与象限](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/map/circle_map.rs) 对应 [CellNib 轮廓](../circle_templates.mbt) 和[圆弧](../arcs.mbt)。[进度图原稿](../verification/fixtures/arc-progress.bob) 将直径 8 的四种轮廓并排，加上百分比、中文及 Legend 样式。 |
| 参考 CLI | [CellNib CLI](cli.md) 沿用文件与标准输入、`-s`、`-o`、样式参数和 `build` 子命令，增加 `--svgbob`。目录构建只处理当前层的 `.bob`，成功返回 0，失败时区分参数和读写错误。[main.rs](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob_cli/src/main.rs) |
| HTTP 服务 | [svgbob_server](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob_server/src/main.rs) 用 GET 返回版本、POST 渲染根路径收到的原文。[CellNib](http.md) 保留这两个入口和 `PORT`，仅绑定回环地址，增加缩放、兼容模式和请求体上限。 |
| 行为样例 | 基础形状测试给出图元坐标，可用上游输入扩展覆盖面。[基础形状测试](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/tests/simple_shapes.rs) · [上游输入集](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/test_data) |

## 移植时的署名

移植工程的 LICENSE 逐字复制自该标签，保留 `Copyright 2016 Jovansonlee B. Cesar`。发布源码或构建产物时随包附上完整许可证，保留与采用部分相关的既有声明。[上游许可证](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/LICENSE) · [CellNib 许可证](../LICENSE)

对直接翻译或改编的文件，在文件头填写实际源路径、移植者、年份和改动。若合并了多个文件，列出对应来源。

```moonbit
// SPDX-License-Identifier: Apache-2.0
// Ported from <Rust source path> in Svgbob 0.7.6.
// Original work: Copyright 2016 Jovansonlee B. Cesar.
// Changes: <describe the port or adaptation> by <name or team>, <year>.
```
