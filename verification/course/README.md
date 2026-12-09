# Comprehensive Rust 课程样例

这 28 个 `.bob` 文件按英文课程源码顺序取自 20 份 Markdown。`index.tsv` 每行依次为样例名、课程路径、首行行号和原文版权声明。相邻的 `.svg` 是用 Rust Svgbob 0.7.6 默认设置生成的验证参考图。[课程固定版本](https://github.com/google/comprehensive-rust/tree/fe9f54e3e164901c5ada65b8daa39f7e2eba56ca/src)

课程原文版权归 Google LLC 等原作者，年份和署名见索引。字符图按原文保留空格与换行，SVG 是其渲染版本。两者按 CC BY 4.0 分发。[完整许可](LICENSE-CC-BY)

从仓库根目录重新提取时，将下列两个参数替换成上述提交的课程检出目录和 Svgbob 0.7.6 可执行文件路径。

```sh
moon run tools/import-course.mbtx /path/to/comprehensive-rust /path/to/svgbob_cli
```
