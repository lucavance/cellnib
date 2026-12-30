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
  selected_block : Int32?
}

///|
priv enum Msg {
  Edit(String)
  Choose(String)
  Reset
  SetMode(Mode)
  Inspect(Int32?)
  InspectBlock(Int32, Int32)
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
    selected_block: None,
  }
}

///|
fn Model::inspect_source(self : Model, line : Int32, column : Int32) -> Model {
  if self.mode is MarkdownMode {
    let document = @cellnib.parse_markdown(self.source) catch {
      _ => return { ..self, selected_element: None, selected_block: None, }
    }
    for block in document.blocks {
      guard block.body_span.start_line <= line &&
        line <= block.body_span.end_line else {
        continue
      }
      let local_line = line - block.body_span.start_line + 1
      let indices = block.scene().elements_at_source(local_line, column)
      return {
        ..self,
        selected_block: Some(block.index),
        selected_element: if indices.length() > 0 {
          Some(indices[0])
        } else {
          None
        },
      }
    }
    return { ..self, selected_element: None, selected_block: None, }
  }
  let scene = @cellnib.parse(self.source, svgbob_text=self.svgbob_text)
  let indices = scene.elements_at_source(line, column)
  {
    ..self,
    selected_block: None,
    selected_element: if indices.length() > 0 {
      Some(indices[0])
    } else {
      None
    },
  }
}

///|

///|
fn update(model : Model, message : Msg) -> Model {
  match message {
    Edit(source) =>
      { ..model, source, selected_element: None, selected_block: None, }
    Choose(id) => {
      for (item, key, _) in examples {
        if key == id {
          return Model::from_example(item)
        }
      }
      model
    }
    Reset => Model::from_example(model.example)
    SetMode(mode) =>
      { ..model, mode, selected_element: None, selected_block: None, }
    Inspect(index) =>
      { ..model, selected_element: index, selected_block: None, }
    InspectBlock(block, index) =>
      { ..model, selected_element: Some(index), selected_block: Some(block), }
    InspectSource(line, column) => model.inspect_source(line, column)
    ToggleLayout =>
      {
        ..model,
        svgbob_text: !model.svgbob_text,
        selected_element: None,
        selected_block: None,
      }
  }
}
