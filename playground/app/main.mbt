///|
using @html {text}

///|
fn masthead() -> @rabbita.Html {
  @html.header(
    attrs=@css.attrs(@styles.masthead),
    @html.div(
      attrs=@css.attrs_many([
        @styles.wrap.to_compiled(),
        @styles.brand.to_compiled(),
      ]),
      [
        @html.span(
          attrs=@html.Attrs::build().aria_hidden("true"),
          @svg.svg(width=34, height=26, view_box="0 0 34 26", [
            @svg.path(
              d="M22 15v7H2V3h20v7 M15 12.5h16 M26 7.5l5 5-5 5",
              fill="none",
              stroke="currentColor",
              stroke_width=2,
            ),
          ]),
        ),
        text("CellNib"),
      ],
    ),
  )
}

///|
fn toolbar(
  emit : @rabbita.Emit[Msg],
  example : Example,
  url : String?,
  mode : Mode,
  svgbob_text : Bool,
) -> @rabbita.Html {
  let layout = if mode is DiagramMode {
    @html.button(
      type_="button",
      on_click=emit(ToggleLayout),
      attrs=@css.attrs(@styles.reset),
      text(if svgbob_text { "Svgbob 排版" } else { "默认排版" }),
    )
  } else {
    @html.nothing
  }
  let download = match (mode, url) {
    (DiagramMode, Some(href)) =>
      @html.a(
        id="download",
        href~,
        download="cellnib.svg",
        escape=true,
        attrs=@css.attrs(@styles.download),
        text("下载 SVG"),
      )
    _ => @html.nothing
  }
  @html.div(attrs=@css.attrs(@styles.toolbar), [
    @html.div(attrs=@css.attrs(@styles.examples), [
      @html.button(
        type_="button",
        on_click=emit(SetMode(DiagramMode)),
        attrs=@css.attrs(@styles.reset),
        text(
          if mode is DiagramMode {
            "字符图 · 当前"
          } else {
            "字符图"
          },
        ),
      ),
      @html.button(
        type_="button",
        on_click=emit(SetMode(MarkdownMode)),
        attrs=@css.attrs(@styles.reset),
        text(
          if mode is MarkdownMode {
            "Markdown · 当前"
          } else {
            "Markdown"
          },
        ),
      ),
    ]),
    @html.div(attrs=@css.attrs(@styles.examples), [
      @html.label(for_="example", text("示例")),
      @html.select(
        id="example",
        attrs=@css.attrs(@styles.picker),
        on_change=emit.map(value => Choose(value)),
        examples.map(entry => {
          let (item, id, title) = entry
          @html.option(value=id, selected=example == item, text(title))
        }),
      ),
    ]),
    layout,
    download,
  ])
}

///|
fn editor(emit : @rabbita.Emit[Msg], source : String) -> @rabbita.Html {
  @html.section(
    attrs=@css.attrs(
      @styles.panel,
      base=@html.Attrs::build().aria_labelledby("source-label"),
    ),
    [
      @html.div(attrs=@css.attrs(@styles.panelHead), [
        @html.label(
          id="source-label",
          for_="source",
          attrs=@css.attrs(@styles.panelTitle),
          text("字符输入"),
        ),
        @html.button(
          id="reset",
          type_="button",
          on_click=emit(Reset),
          attrs=@css.attrs(@styles.reset),
          text("重置示例"),
        ),
      ]),
      @html.textarea(
        id="source",
        value=source,
        wrap="off",
        on_input=emit.map(value => Edit(value)),
        attrs=@css.attrs_many(
          [@styles.canvas.to_compiled(), @styles.editor.to_compiled()],
          base=@html.Attrs::build()
            .spellcheck(false)
            .autocapitalize("off")
            .autocomplete("off"),
        ),
        @html.nothing,
      ),
    ],
  )
}

///|
fn preview(
  emit : @rabbita.Emit[Msg],
  scene : @cellnib.Scene,
  url : String,
  selected : Int32?,
) -> @rabbita.Html {
  let (width, height) = scene.canvas_size()
  @html.section(
    attrs=@css.attrs(
      @styles.panel,
      base=@html.Attrs::build().aria_labelledby("preview-label"),
    ),
    [
      @html.div(attrs=@css.attrs(@styles.panelHead), [
        @html.h2(
          id="preview-label",
          attrs=@css.attrs(@styles.panelTitle),
          text("SVG 预览"),
        ),
        @html.output(
          id="dimensions",
          for_="source",
          attrs=@css.attrs(
            @styles.dimensions,
            base=@html.Attrs::build().aria_live("off"),
          ),
          text("\{width} × \{height}"),
        ),
      ]),
      @html.div(
        attrs=@css.attrs_many([
          @styles.canvas.to_compiled(),
          @styles.preview.to_compiled(),
        ]),
        @html.div(
          attrs=@html.Attrs::build()
            .style("position", "relative")
            .style("display", "inline-block")
            .style("max-width", "100%")
            .style("width", "\{width * 5 / 2}px")
            .style("height", "\{height * 5 / 2}px")
            .style("pointer-events", "none"),
          [
            @html.img(
              id="image",
              src=url,
              alt="当前字符图的渲染结果",
              width=width * 5 / 2,
              attrs=@css.attrs(@styles.image),
            ),
            element_overlay(
              emit,
              scene.element_views(),
              width,
              height,
              selected,
              None,
            ),
          ],
        ),
      ),
    ],
  )
}

///|
/// Keep element inspection read-only. Selecting an item only changes which
/// source lines are marked in the inspector below the preview.
fn element_kind(element : @cellnib.Element) -> String {
  match element {
    Line(_, _, ..) => "line"
    Arc(_, _, ..) => "arc"
    Rectangle(_, ..) => "rectangle"
    Circle(_, ..) => "circle"
    Polygon(_) => "polygon"
    Text(_, _, ..) => "text"
  }
}

///|
fn source_lines(
  emit : @rabbita.Emit[Msg],
  source : String,
  spans : ReadOnlyArray[@cellnib.SourceSpan],
) -> @rabbita.Html {
  let lines = []
  for line_number, line in source.split("\n") {
    let highlighted = spans.any(span => {
      let line_index = line_number + 1
      line_index >= span.start_line && line_index <= span.end_line
    })
    let prefix = if highlighted { "▶ " } else { "  " }
    let tokens = []
    let mut column = 0
    for ch in line {
      let width = if ch.to_int() > 0xFFFF { 2 } else { 1 }
      let source_column = column
      let selected = spans.any(span => {
        span.contains(line_number + 1, source_column)
      })
      let attrs = @html.Attrs::build()
        .on_click(_ => emit(InspectSource(line_number + 1, source_column)))
        .style("cursor", "pointer")
        .style(
          "background-color",
          if selected {
            "rgba(255, 214, 102, 0.45)"
          } else {
            "transparent"
          },
        )
      tokens.push(@html.span(attrs~, text(String::from_array([ch]))))
      column += width
    }
    lines.push(
      @html.div(
        attrs=@html.Attrs::build()
          .style("white-space", "pre")
          .style("font-family", "inherit"),
        [text(prefix + "\{line_number + 1}: "), @html.span(tokens)],
      ),
    )
  }
  @html.div(attrs=@css.attrs(@styles.editor), lines)
}

///|
fn parse_element_index(value : String) -> Int32? {
  Some(@string.parse_int(value)) catch {
    _ => None
  }
}

///|
/// Render transparent hit targets over the immutable SVG preview.
fn element_overlay(
  emit : @rabbita.Emit[Msg],
  views : ReadOnlyArray[@cellnib.ElementView],
  width : Int32,
  height : Int32,
  selected : Int32?,
  block : Int32?,
) -> @rabbita.Html {
  let targets = []
  for view in views {
    let bounds = view.bounds()
    let x = bounds.min_x().to_int()
    let y = bounds.min_y().to_int()
    let w = bounds.width().to_int().max(1)
    let h = bounds.height().to_int().max(1)
    let index = view.index()
    let attrs = @svg.Attrs::build()
      .data_set("element-index", index.to_string())
      .style("cursor", "pointer")
      .pointer_events("all")
    targets.push(
      @svg.rect(
        id="element-{index}",
        x~,
        y~,
        width=w,
        height=h,
        fill="transparent",
        stroke=if selected == Some(index) { "#f59e0b" } else { "transparent" },
        stroke_width=2,
        attrs~,
      ),
    )
  }
  let overlay_id = match block {
    Some(block_index) => "element-overlay-\{block_index}"
    None => "element-overlay"
  }
  @html.div(
    attrs=@html.Attrs::build()
      .style("position", "absolute")
      .style("inset", "0")
      .style("width", "100%")
      .style("height", "100%")
      .style("pointer-events", "none")
      .on_click(event => {
        let target = event.target().to_element()
        let index = match target {
          Some(element) =>
            match element.closest("[data-element-index]") {
              Some(hit) =>
                match hit.get_attribute("data-element-index") {
                  Some(value) => parse_element_index(value)
                  None => None
                }
              None => None
            }
          None => None
        }
        match index {
          Some(index) =>
            match block {
              Some(block_index) => emit(InspectBlock(block_index, index))
              None => emit(Inspect(Some(index)))
            }
          None => emit(Inspect(None))
        }
      }),
    @svg.svg(
      id=overlay_id,
      width=width * 5 / 2,
      height=height * 5 / 2,
      view_box="0 0 {width} {height}",
      style=["position:absolute", "inset:0", "width:100%", "height:100%"],
      attrs=@svg.Attrs::build().pointer_events("none"),
      targets,
    ),
  )
}

///|
fn inspector(
  emit : @rabbita.Emit[Msg],
  source : String,
  scene : @cellnib.Scene,
  selected : Int32?,
) -> @rabbita.Html {
  let annotated = scene.annotated_elements()
  let entries = []
  for index, item in annotated {
    let marker = if selected == Some(index) { "● " } else { "○ " }
    entries.push(
      @html.button(
        type_="button",
        on_click=emit(Inspect(Some(index))),
        attrs=@css.attrs(@styles.reset),
        [text("\{marker}\{index + 1}. \{element_kind(item.element)}")],
      ),
    )
  }
  let spans = match selected {
    Some(index) if index >= 0 && index < annotated.length() =>
      annotated[index].spans
    _ => []
  }
  @html.section(attrs=@css.attrs(@styles.panel), [
    @html.div(attrs=@css.attrs(@styles.panelHead), [
      @html.h2(attrs=@css.attrs(@styles.panelTitle), text("图元与来源")),
      text("\{annotated.length()} 个图元"),
    ]),
    @html.div(attrs=@css.attrs(@styles.examples), entries),
    source_lines(emit, source, spans),
  ])
}

///|
fn scene_url(scene : @cellnib.Scene) -> String {
  "data:image/svg+xml;base64," + @base64.encode(@utf8.encode(scene.to_svg()))
}

///|
fn block_label(block : @cellnib.MarkdownBlock) -> String {
  let language = if block.language is @cellnib.MarkdownLanguage::Bob {
    "bob"
  } else {
    "svgbob"
  }
  "图块 \{block.index + 1} · \{language}"
}

///|
fn markdown_cards(
  emit : @rabbita.Emit[Msg],
  document : @cellnib.MarkdownDocument,
  selected_block : Int32?,
  selected_element : Int32?,
) -> @rabbita.Html {
  let cards = []
  for block in document.blocks {
    let scene = block.scene()
    let url = scene_url(scene)
    let selected = if selected_block == Some(block.index) {
      selected_element
    } else {
      None
    }
    let (width, height) = scene.canvas_size()
    cards.push(
      @html.section(attrs=@css.attrs(@styles.panel), [
        @html.h3(
          attrs=@css.attrs(@styles.panelTitle),
          text("\{block_label(block)} · \{scene.width} × \{scene.height}"),
        ),
        @html.div(
          attrs=@html.Attrs::build()
            .style("position", "relative")
            .style("display", "inline-block")
            .style("max-width", "100%")
            .style("width", "\{width * 5 / 2}px")
            .style("height", "\{height * 5 / 2}px"),
          [
            @html.img(
              src=url,
              alt="Markdown 图块 \{block.index + 1}",
              width=width * 5 / 2,
              attrs=@css.attrs(@styles.image),
            ),
            element_overlay(
              emit,
              scene.element_views(),
              width,
              height,
              selected,
              Some(block.index),
            ),
          ],
        ),
        @html.a(
          href=url,
          download="cellnib-block-\{block.index + 1}.svg",
          escape=true,
          attrs=@css.attrs(
            @styles.download,
            base=@html.Attrs::build().style("display", "inline-block"),
          ),
          text("下载图块 SVG"),
        ),
      ]),
    )
  }
  @html.div(attrs=@css.attrs(@styles.workbench), cards)
}

///|
fn markdown_content(
  emit : @rabbita.Emit[Msg],
  source : String,
  selected_block : Int32?,
  selected_element : Int32?,
) -> @rabbita.Html raise {
  let document = @cellnib.parse_markdown(source)
  @html.div(attrs=@css.attrs(@styles.workbench), [
    editor(emit, source),
    markdown_cards(emit, document, selected_block, selected_element),
    markdown_inspector(emit, source, document, selected_block, selected_element),
  ])
}

///|
fn markdown_source_spans(
  block : @cellnib.MarkdownBlock,
  selected_block : Int32?,
  selected_element : Int32?,
) -> ReadOnlyArray[@cellnib.SourceSpan] {
  guard selected_block == Some(block.index) else {
    return ReadOnlyArray::from_array([block.span])
  }
  guard selected_element is Some(index) else {
    return ReadOnlyArray::from_array([block.span])
  }
  let annotated = block.scene().annotated_elements()
  guard index >= 0 && index < annotated.length() else {
    return ReadOnlyArray::from_array([block.span])
  }
  let offset = block.body_span.start_line - 1
  annotated[index].spans.map(span => span.translate_lines(offset))
}

///|

///|
fn markdown_inspector(
  emit : @rabbita.Emit[Msg],
  source : String,
  document : @cellnib.MarkdownDocument,
  selected_block : Int32?,
  selected_element : Int32?,
) -> @rabbita.Html {
  let rows = []
  for block in document.blocks {
    let spans = markdown_source_spans(block, selected_block, selected_element)
    rows.push(
      @html.div(attrs=@css.attrs(@styles.examples), [
        text(
          "\{block_label(block)} · \{block.span.start_line}–\{block.span.end_line}",
        ),
        source_lines(emit, source, spans),
      ]),
    )
  }
  @html.section(attrs=@css.attrs(@styles.panel), [
    @html.div(attrs=@css.attrs(@styles.panelHead), [
      @html.h2(attrs=@css.attrs(@styles.panelTitle), text("Markdown 来源")),
      text("\{document.blocks.length()} 个图块"),
    ]),
    @html.div(attrs=@css.attrs(@styles.examples), rows),
  ])
}

///|
fn view(emit : @rabbita.Emit[Msg], model : Model) -> @rabbita.Html {
  let (url, content) = match model.mode {
    DiagramMode => {
      let scene = @cellnib.parse(model.source, svgbob_text=model.svgbob_text)
      let url = scene_url(scene)
      (
        Some(url),
        @html.div(attrs=@css.attrs(@styles.workbench), [
          editor(emit, model.source),
          preview(emit, scene, url, model.selected_element),
          inspector(emit, model.source, scene, model.selected_element),
        ]),
      )
    }
    MarkdownMode => {
      let content = markdown_content(
        emit,
        model.source,
        model.selected_block,
        model.selected_element,
      ) catch {
        err =>
          @html.div([
            editor(emit, model.source),
            @html.div(attrs=@css.attrs(@styles.panel), [
              text("Markdown 解析失败：\{err}"),
            ]),
          ])
      }
      (None, content)
    }
  }

  @html.div([
    masthead(),
    @html.main_(
      attrs=@css.attrs_many([
        @styles.wrap.to_compiled(),
        @styles.main.to_compiled(),
      ]),
      [
        @html.h1(attrs=@css.attrs(@styles.title), text("字符图编辑器")),
        @html.p(attrs=@css.attrs(@styles.hint), [
          text(
            match model.example {
              MoveBefore | MoveAfter =>
                "修改栈上的 s1，或切换移动前后两个示例，观察指针的连接。"
              ChineseFlow =>
                "把“输入”改成“采集”，观察框边和箭头的位置。"
              FfiBoundary =>
                "把两个 C 方框之间的 ~ 换成 -，观察双向箭头从虚线变为实线。"
              Box =>
                "试着把 Cell 改成 Moon，看看图里的文字怎样变化。"
              ArcProgress => "任务进度从 25% 到全部完成。"
              SignalCrossing =>
                "输入信号在圆点处分到 TX 和 LOG。时钟线跨过输入线，单独通往 SYNC。"
              Pipeline | Branch =>
                "编辑左侧的字符图，右侧预览会同步更新。"
              MarkdownGuide =>
                "Markdown 图块按顺序渲染，图块来源行保持只读高亮。"
            },
          ),
        ]),
        toolbar(emit, model.example, url, model.mode, model.svgbob_text),
        content,
        @html.footer(attrs=@css.attrs(@styles.footer), [
          @html.a(
            href="LICENSE",
            escape=true,
            attrs=@css.attrs(@styles.credit),
            text("Apache-2.0 许可证"),
          ),
          @html.a(
            href="NOTICE",
            escape=true,
            attrs=@css.attrs(@styles.credit),
            text("组件声明"),
          ),
        ]),
      ],
    ),
  ])
}

///|
fn root() -> @rabbita.Val[@rabbita.Html] {
  let (model, emit) = @rabbita.create_pure_state(
    Model::from_example(MoveBefore),
    update~,
  )
  model.view(model => view(emit, model))
}

///|
fn main {
  if @dom.document().get_body() is Some(body) {
    body.set_attribute("class", @runtime.props([@styles.page]).class_name)
  }
  @rabbita.new(root).mount("app")
}
