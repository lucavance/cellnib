# 读取 CellNib 字符网格与图元

在 `moon.pkg` 的 `import` 块中加入 `"lampclaw/cellnib"`。用 `@cellnib.parse` 识别一次原稿，就能读取原始字符、检查绘制结果，并按不同设置多次导出 SVG。

## 从图中提取标签

文档工具可以直接读取 `Text` 中未经 XML 转义的文字。下面把标签和基线起点放入索引。图元按绘制顺序排列，做阅读顺序索引时可按需要另行排序。

```mbt check
///|
test "index diagram labels" {
  let drawing = @cellnib.parse("+------+\n| Cell +--->\n+------+")
  let labels = []
  for element in drawing.elements {
    if element is Text(anchor, label, ..) {
      labels.push((label, anchor.x, anchor.y))
    }
  }
  assert_eq(labels, [("Cell", 18.0, 28.0)])
  assert_eq((drawing.width, drawing.height), (104, 64))
}
```

画布原点在左上角，横坐标向右，纵坐标向下。默认一列宽 8、一行高 16。坐标和半径以默认像素为单位，斜向端点的多边形顶点可以带小数。画布尺寸包含留白，不能用最长行列数直接推算。

| 图元 | 可读取的数据 |
| --- | --- |
| `Line` | 起终点、虚线标志和终点标记。标记可为小空心圆 `Open`、大空心圆 `Large` 或实心圆 `Filled` |
| `Arc` | 起终点、半径、SVG 大弧标志 `large` 和扫描方向 `sweep` |
| `Rectangle` | 左上角、宽高、圆角半径、虚线与填充标志、用户样式类 |
| `Circle` | 圆心、半径、填充标志、用户样式类 |
| `Polygon` | 按绘制次序排列的顶点，包括箭头和菱形 |
| `Text` | 基线起点、文字内容、是否保留字面空格 |

`elements` 只包含识别和合并后的可见图元。闭合矩形的四条边已合并，绑定到轮廓的标签进入 `classes`。`legend` 按原始顺序给出类名和 CSS 声明体。背景、样式表和 SVG 定义由导出步骤添加。

## 定位原稿字符

`grid.cell(列, 行)` 从零开始计数。空格、宽字符的第二列、越界三种情况有不同的返回值。原稿中的引号和已参与图形识别的符号仍可查询。

```mbt check
///|
test "look up a wide label" {
  let grid = @cellnib.parse("中 A\n-->").grid
  assert_eq(grid.row_count, 2)
  assert_eq(grid.line(0), Some("中 A"))
  assert_eq(grid.columns(0), Some(4))
  assert_true(grid.cell(0, 0) is Some(Glyph("中", width=2)))
  assert_true(grid.cell(1, 0) is Some(Continuation))
  assert_true(grid.cell(2, 0) is Some(Glyph(" ", width=1)))
  assert_true(grid.cell(4, 0) is None)
}
```

每行保留自己的长度和末尾空格。最后一个换行结束该行，空输入有零行。`# Legend:` 样式段不计入网格。默认模式将零宽组合字符附在前一个字符上，行首没有基字符的组合符只在原始行中保留。

## 一次解析，多次导出

```mbt check
///|
test "export a preview and a full-size drawing" {
  let drawing = @cellnib.parse("-->")
  let small = { ..@cellnib.Settings::default(), scale: 4.0, }
  let preview = drawing.to_svg(settings=small)
  let full = drawing.to_svg(width=120.0, height=48.0)
  assert_true(preview.contains("x2=\"8\""))
  assert_true(full.contains("x2=\"16\""))
  assert_eq(drawing.to_svg(), @cellnib.to_svg("-->"))
}
```

`settings.scale` 表示导出时每列的像素宽度，几何坐标乘以 `scale / 8`。单独指定 `width` 或 `height` 只改变视口，未指定的一边按比例自动计算。字体大小和笔画宽度由各自的设置控制。

迁移旧稿时使用 `@cellnib.parse(input, svgbob_text=true)`，它与 `to_svg_with_svgbob_text` 采用相同的文字合并、线段分段和绘制顺序。两种模式都返回只读结果，图元可通过 `Scene::annotated_elements` 读取只读源区间，但仍没有反向编辑能力。

## 读取图元视图和扩展样式

`element_views()` 在绘制顺序中返回只读图元视图。视图提供图元类型、边界、来源区间、标记、虚线、填充、class、文字内容和包围盒命中查询。

```moonbit nocheck
///|
let scene = @cellnib.parse("--o")

///|
let arrow = scene.element_views()[0]

///|
let has_marker = arrow.marker() is Some(@cellnib.Open)

///|
let hit = arrow.contains(4.0, 8.0)

///|
let styles = ReadOnlyArray::from_array([("accent", "stroke: purple;")])

///|
let settings = @cellnib.Settings::default().with_custom_styles(styles)

///|
let svg = scene.to_svg(settings~)
```

追加样式使用单个 CSS class 名称，规则在图中的 `# Legend:` 规则之后输出。图元命中查询使用保守包围盒，适合来源检查器和预览选择。
