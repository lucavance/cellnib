# CellNib

A MoonBit port of Svgbob for rendering ASCII diagrams as SVG.

CellNib 计划将字符网格中的文字和连接线渲染为 SVG，供 MoonBit 文档工具和浏览器编辑器调用。当前已准备 Rust 参考图和开发路线，第一轮开发从方框、文字和水平箭头开始。[输入](verification/fixtures/box-arrow.bob) · [Rust 参考输出](verification/fixtures/box-arrow.svg) · [开发路线](docs/development.md)

## 来源与授权

本项目是 Svgbob 0.7.6 的独立 MoonBit 移植，沿用 Apache-2.0。上游版权声明为 `Copyright 2016 Jovansonlee B. Cesar`。直接移植的文件按来源指引注明对应的 Rust 路径和修改内容。[LICENSE](LICENSE) · [来源指引](docs/upstream.md) · [Svgbob 上游](https://github.com/ivanceras/svgbob)
