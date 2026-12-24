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
        [
          @html.option(
            value="move-before",
            selected=example == MoveBefore,
            text("课程栈堆图 · 移动前"),
          ),
          @html.option(
            value="move-after",
            selected=example == MoveAfter,
            text("课程栈堆图 · 移动后"),
          ),
          @html.option(
            value="ffi-boundary",
            selected=example == FfiBoundary,
            text("课程 FFI · Unicode 框线"),
          ),
          @html.option(
            value="chinese-flow",
            selected=example == ChineseFlow,
            text("中文流程图"),
          ),
          @html.option(
            value="box",
            selected=example == Box,
            text("方框与箭头"),
          ),
          @html.option(
            value="pipeline",
            selected=example == Pipeline,
            text("处理流程"),
          ),
          @html.option(
            value="branch",
            selected=example == Branch,
            text("分支连线"),
          ),
          @html.option(
            value="arc-progress",
            selected=example == ArcProgress,
            text("圆弧进度图"),
          ),
          @html.option(
            value="signal-crossing",
            selected=example == SignalCrossing,
            text("跨线与连接点"),
          ),
          @html.option(
            value="markdown-guide",
            selected=example == MarkdownGuide,
            text("Markdown 多图块"),
          ),
        ],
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
fn preview(width : Int32, height : Int32, url : String) -> @rabbita.Html {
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
        @html.img(
          id="image",
          src=url,
          alt="当前字符图的渲染结果",
          width=width * 5 / 2,
          attrs=@css.attrs(@styles.image),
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
    lines.push(
      @html.button(
        type_="button",
        on_click=emit(InspectSource(line_number + 1, 0)),
        attrs=@css.attrs(@styles.editor),
        text(prefix + "\{line_number + 1}: " + line.to_owned()),
      ),
    )
  }
  @html.div(attrs=@css.attrs(@styles.editor), lines)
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
fn markdown_cards(document : @cellnib.MarkdownDocument) -> @rabbita.Html {
  let cards = []
  for block in document.blocks {
    let legacy = block.language is @cellnib.MarkdownLanguage::Svgbob
    let scene = @cellnib.parse(block.input(), svgbob_text=legacy)
    let svg = scene.to_svg()
    let url = "data:image/svg+xml;base64," + @base64.encode(@utf8.encode(svg))
    let language = if legacy { "svgbob" } else { "bob" }
    cards.push(
      @html.section(attrs=@css.attrs(@styles.panel), [
        @html.h3(
          attrs=@css.attrs(@styles.panelTitle),
          text(
            "图块 \{block.index + 1} · \{language} · \{scene.width} × \{scene.height}",
          ),
        ),
        @html.img(
          src=url,
          alt="Markdown 图块 \{block.index + 1}",
          width=scene.width * 5 / 2,
          attrs=@css.attrs(@styles.image),
        ),
        @html.a(
          href=url,
          download="cellnib-block-\{block.index + 1}.svg",
          escape=true,
          attrs=@css.attrs(@styles.download),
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
) -> @rabbita.Html raise {
  let document = @cellnib.parse_markdown(source)
  @html.div(attrs=@css.attrs(@styles.workbench), [
    editor(emit, source),
    markdown_cards(document),
    markdown_inspector(emit, source, document),
  ])
}

///|
fn markdown_inspector(
  emit : @rabbita.Emit[Msg],
  source : String,
  document : @cellnib.MarkdownDocument,
) -> @rabbita.Html {
  let rows = []
  for block in document.blocks {
    let spans = ReadOnlyArray::from_array([block.span])
    rows.push(
      @html.div(attrs=@css.attrs(@styles.examples), [
        text(
          "图块 \{block.index + 1} · \{if block.language is @cellnib.MarkdownLanguage::Bob { "bob" } else { "svgbob" }} · \{block.span.start_line}–\{block.span.end_line}",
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
      let svg = scene.to_svg()
      let url = "data:image/svg+xml;base64," + @base64.encode(@utf8.encode(svg))
      (
        Some(url),
        @html.div(attrs=@css.attrs(@styles.workbench), [
          editor(emit, model.source),
          preview(scene.width, scene.height, url),
          inspector(emit, model.source, scene, model.selected_element),
        ]),
      )
    }
    MarkdownMode => {
      let content = markdown_content(emit, model.source) catch {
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
