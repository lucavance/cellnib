# CellNib

A MoonBit port of Svgbob for rendering ASCII diagrams as SVG.

CellNib 将字符图渲染为 SVG。本地模块 `lampclaw/cellnib` 的开发版本为 `0.1.0`。根包函数 `to_svg(input : String) -> String` 支持横线、竖线、直角边框、交点、向右箭头和文字。可以直接把多行文本交给渲染器。

```moonbit
fn diagram() -> String {
  @cellnib.to_svg("+------+\n| Cell +--->\n+------+")
}
```

![CellNib 渲染的带文字方框和右向箭头](verification/fixtures/box-arrow.cellnib.svg)

从仓库根目录运行以下命令，可以检查库、测试两种后端，并生成样例 SVG。

```sh
moon check
moon test --target js
moon test --target native
moon run --target native verification -- "$(cat verification/fixtures/box-arrow.bob)"
```

几何兼容范围以 ASCII 网格和 Svgbob 的默认尺寸为准。渲染使用 MoonBit 核心库，黑盒测试用 XML 解析器读取参考图。更多方向的箭头、圆角和浏览器 ES 模块列入后续开发。[Rust 参考图](verification/fixtures/box-arrow.svg) · [验证说明](verification/README.md) · [开发路线](docs/development.md)

## 来源与授权

本项目是 Svgbob 0.7.6 的独立 MoonBit 移植，沿用 Apache-2.0。上游版权声明为 `Copyright 2016 Jovansonlee B. Cesar`。直接移植的文件按来源指引注明对应的 Rust 路径和修改内容。[LICENSE](LICENSE) · [来源指引](docs/upstream.md) · [Svgbob 上游](https://github.com/ivanceras/svgbob)
