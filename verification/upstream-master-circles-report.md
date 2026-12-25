# Svgbob master 圆与圆弧对照

通过 250/250 条记录，按原稿去重通过 226/226 份。每份原稿独立渲染，核对四后端 SVG 字节、Rust 与 CellNib 的画布、圆心和半径或圆弧路径，以及 CairoSVG 2.9.1 的栅格结果。重复原稿共享同一份实测结果。[上游原稿](https://github.com/ivanceras/svgbob/blob/6d00ad9b1b091eb08f0a149cc58d1abf24a30859/crates/svgbob/test_data/circles_generated.bob) · [复现步骤](README.md#圆与圆弧专项)

| 类型 | 通过 | 记录数 |
| --- | ---: | ---: |
| 整圆 | 22 | 22 |
| 四分之一圆弧 | 76 | 76 |
| 半圆弧 | 76 | 76 |
| 四分之三圆弧 | 76 | 76 |
