///|
#derive(Eq)
priv enum Example {
  MoveBefore
  MoveAfter
  FfiBoundary
  ChineseFlow
  Box
  Pipeline
  Branch
  ArcProgress
  SignalCrossing
  MarkdownGuide
}

///|
let examples : Array[(Example, String, String)] = [
  (MoveBefore, "move-before", "课程栈堆图 · 移动前"),
  (MoveAfter, "move-after", "课程栈堆图 · 移动后"),
  (FfiBoundary, "ffi-boundary", "课程 FFI · Unicode 框线"),
  (ChineseFlow, "chinese-flow", "中文流程图"),
  (Box, "box", "方框与箭头"),
  (Pipeline, "pipeline", "处理流程"),
  (Branch, "branch", "分支连线"),
  (ArcProgress, "arc-progress", "圆弧进度图"),
  (SignalCrossing, "signal-crossing", "跨线与连接点"),
  (MarkdownGuide, "markdown-guide", "Markdown 多图块"),
]

///|
/// The workbench can inspect a single diagram or every diagram fence.
#derive(Eq)
priv enum Mode {
  DiagramMode
  MarkdownMode
}

///|
fn Example::source(self : Example) -> String {
  match self {
    MoveBefore => move_before
    MoveAfter => move_after
    FfiBoundary => ffi_boundary
    ChineseFlow => chinese_flow
    ArcProgress => arc_progress
    SignalCrossing => signal_crossing
    MarkdownGuide =>
      (
        #|# Markdown 图块
        #|
        #|下面是两个独立的图块。
        #|
        #|```bob
        #|+---+    +---+
        #|| A +---> B |
        #|+---+    +---+
        #|```
        #|
        #|```svgbob legacy
        #|A--->B
        #|```
        #|
      )
    Box => box_input
    Pipeline =>
      (
        #|+-----+    +------+    +-----+
        #|| Src +--->| Core +--->| SVG |
        #|+-----+    +------+    +-----+
      )
    Branch =>
      (
        #|         +----> A
        #|         |
        #|Start ---+
        #|         |
        #|         +----> B
      )
  }
}

///|
#derive(Eq)
priv struct Model {
  example : Example
  source : String
  mode : Mode
  svgbob_text : Bool
  selected_element : Int32?
}

///|
priv enum Msg {
  Edit(String)
  Choose(String)
  Reset
  SetMode(Mode)
  Inspect(Int32?)
  InspectSource(Int32, Int32)
  ToggleLayout
}

///|
fn Model::from_example(example : Example) -> Model {
  {
    example,
    source: example.source(),
    mode: if example is MarkdownGuide {
      MarkdownMode
    } else {
      DiagramMode
    },
    svgbob_text: false,
    selected_element: None,
  }
}

///|
fn update(model : Model, message : Msg) -> Model {
  match message {
    Edit(source) => { ..model, source, selected_element: None, }
    Choose(id) => {
      for (item, key, _) in examples {
        if key == id {
          return Model::from_example(item)
        }
      }
      model
    }
    Reset => Model::from_example(model.example)
    SetMode(mode) => { ..model, mode, selected_element: None, }
    Inspect(index) => { ..model, selected_element: index, }
    InspectSource(line, column) => {
      let scene = @cellnib.parse(model.source, svgbob_text=model.svgbob_text)
      let indices = scene.elements_at_source(line, column)
      {
        ..model,
        selected_element: if indices.length() > 0 {
          Some(indices[0])
        } else {
          None
        },
      }
    }
    ToggleLayout =>
      { ..model, svgbob_text: !model.svgbob_text, selected_element: None, }
  }
}
