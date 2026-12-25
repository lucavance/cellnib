# 上游版本与来源

Svgbob 基线为标签 `0.7.6`，提交为 `04a9d85c4b1879051f205e9e434e058864c3d36f`。单独克隆 CellNib 后也可以获取此版本并复核输出。[固定版本的源码](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f) · [复现命令](../verification/README.md)

升级兼容轨固定 Svgbob master 提交 `6d00ad9b1b091eb08f0a149cc58d1abf24a30859`。该提交与 `0.7.6` 的渲染源文件相同，仅增加了 `example.bob` 中的 Unicode 垂直线样例。运行 `moon run tools/check-upstream.mbtx -- --master`，结果写入独立的 `verification/upstream-master-report.md`。圆弧和字符线段专项分别写入 `verification/upstream-master-circles-report.md` 与 `verification/upstream-master-strokes-report.md`。固定基线报告仍以 `0.7.6` 为准。

### 核对与更新

1. `moon run tools/check-upstream.mbtx -- --check-latest` 通过 `git ls-remote` 查询上游 `0.7.6` 标签及 master 分支。任一引用缺失或提交号不一致都会失败。指定 `SVGBOB_SOURCE` 时只查询该来源，可用本地镜像检查脚本。
2. `moon run tools/check-upstream.mbtx -- --refresh-report` 从已缓存的 master 完整仓库比较两个固定提交，生成[文件差异报告](../verification/upstream-refresh-report.md)。该命令离线运行，不更新源码或提交号。
3. 发现主线变化后先审查库源码、测试及依赖的变动。在独立副本中验证新提交，再同步脚本中的 `MasterPin`、本文档和升级轨报告。保留原有 `LegacyPin` 和对应报告。检查脚本会拒绝提交号不同的缓存。
4. 对升级轨分别运行 `--master`、`--master --svgbob-text`、`--master --svgbob-text --strict-elements`，对照[默认](../verification/upstream-master-report.md)、[兼容](../verification/upstream-master-svgbob-text-report.md)、[严格](../verification/upstream-master-strict-elements-report.md)三份独立结果。运行 `--master --circles` 和 `--master --strokes` 时，分别核对[圆弧](../verification/upstream-master-circles-report.md)与[字符线段](../verification/upstream-master-strokes-report.md)报告。若变动涉及识别规则，另跑 `--master --internal-tests`。

默认入口的几何回归单独运行 `moon run tools/check-upstream.mbtx -- --default-geometry`。它把文字排版差异从线段、圆弧、矩形和端点的几何比较中分离，便于升级兼容轨持续追踪。

### 移植对应关系

| 查找内容 | 固定版本的入口 |
| --- | --- |
| 字符与图元查询 | 参考 [CellBuffer](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer/cell_buffer.rs) 和 [FragmentBuffer](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer/fragment_buffer.rs)。CellNib 通过 [Scene](../scene.mbt.md) 提供只读网格和合并后的可见图元。`Scene::annotated_elements()` 提供只读 UTF-16 来源区间。可变缓冲区和原始片段留在实现内部。 |
| 默认 SVG 渲染 | `to_svg` 读取文本，创建 `CellBuffer` 并将节点序列化为 SVG。[库入口](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/lib.rs) |
| 字符邻域与图元 | 字符、邻接关系和几何图元由这两个模块处理。[buffer](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/buffer) · [map](https://github.com/ivanceras/svgbob/tree/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/map) |
| 整圆与圆弧 | [上游轮廓与象限](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob/src/map/circle_map.rs) 对应 [CellNib 轮廓](../circle_templates.mbt) 和[圆弧](../arcs.mbt)。[进度图原稿](../verification/fixtures/arc-progress.bob) 将直径 8 的四种轮廓并排，加上百分比、中文及 Legend 样式。 |
| 参考 CLI | [CellNib CLI](cli.md) 沿用文件与标准输入、`-s`、`-o`、样式参数和 `build` 子命令，增加 `--svgbob`、`--svgbob-strict-elements` 和 `markdown` 子命令。目录构建只处理当前层的 `.bob`，成功返回 0，失败时区分参数和读写错误。[main.rs](https://github.com/ivanceras/svgbob/blob/04a9d85c4b1879051f205e9e434e058864c3d36f/crates/svgbob_cli/src/main.rs) |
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
