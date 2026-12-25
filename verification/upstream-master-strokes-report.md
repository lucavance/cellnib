# Svgbob master 字符与连线对照

通过 202/202 份原稿。Unicode 单字符取自[上游映射表](https://github.com/ivanceras/svgbob/blob/6d00ad9b1b091eb08f0a149cc58d1abf24a30859/crates/svgbob/src/map/unicode_map.rs)，按字符去重。组合原稿单独计数。Svgbob 文字与触点组调用 `to_svg_with_svgbob_text`，其余各组调用 `to_svg`。每份原稿均检查四后端 SVG 字节，并与 Rust 对照画布、可见图元和 CairoSVG 2.9.1 栅格像素。[复现步骤](README.md#字符与连线专项)

| 类型 | 通过 | 输入数 |
| --- | ---: | ---: |
| Unicode 单字符 | 93 | 93 |
| 斜边、曲边与点划线 | 5 | 5 |
| 特殊线段与轮廓 | 10 | 10 |
| 箭头与端点 | 24 | 24 |
| 双线与混合框线 | 8 | 8 |
| 跨线、节点与复合图形 | 30 | 30 |
| 组合曲边与接点 | 14 | 14 |
| Svgbob 文字与触点 | 18 | 18 |
