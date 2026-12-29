# 从 Markdown 提取字符图

CellNib 可以读取 Markdown 中的 `bob` 和 `svgbob` 代码围栏，并为每个图块生成独立 SVG。原 Markdown 文件保持不变。

## 命令行

```sh
cellnib markdown guide.md -o guide-assets
```

没有指定 `-o` 时，`guide.md` 的输出目录为同级的 `guide.cellnib`。图块按出现顺序命名，例如 `guide-1.svg` 和 `guide-2.svg`。命令复用普通渲染选项，也可以使用 `--svgbob` 强制采用旧图文字排版。

````markdown
正文

```bob theme=dark
+----+
| Box|
+----+
```
````

支持至少三个反引号组成的围栏，前面允许空格和制表符。关闭围栏的反引号数至少与开始围栏相同。信息字符串的第一个 token 必须是小写 `bob` 或 `svgbob`，其余 token 作为属性保留。普通语言围栏会原样保留。正文、图块缩进、CRLF 和文件末尾换行都由解析器保留，渲染时只把图块输入的换行规范化为 LF。

## 库接口

```moonbit
let document = @cellnib.parse_markdown(markdown)
for block in document.blocks {
  println(block.to_svg())
}
```

`block.scene()` 按围栏语言选择默认或旧图排版。`MarkdownDocument.parts` 由原文 `Text` 片段和 `Diagram` 图块组成。`MarkdownBlock.raw` 是完整围栏，`body` 是图块正文，`span` 和 `body_span` 使用一基行号、零基 UTF-16 列号以及半开范围。

未闭合的 `bob` 或 `svgbob` 围栏会报告起始行号。命令在所有图块解析和渲染成功后才写入输出文件。
