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
      "# Markdown 图块\n\n" +
      "下面是两个独立的图块。\n\n" +
      String::from_array(['\u{60}', '\u{60}', '\u{60}']) +
      "bob\n+---+    +---+\n| A +---> B |\n+---+    +---+\n" +
      String::from_array(['\u{60}', '\u{60}', '\u{60}']) +
      "\n\n" +
      String::from_array(['\u{60}', '\u{60}', '\u{60}']) +
      "svgbob legacy\nA--->B\n" +
      String::from_array(['\u{60}', '\u{60}', '\u{60}']) +
      "\n"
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
    Choose("move-before") => Model::from_example(MoveBefore)
    Choose("move-after") => Model::from_example(MoveAfter)
    Choose("chinese-flow") => Model::from_example(ChineseFlow)
    Choose("ffi-boundary") => Model::from_example(FfiBoundary)
    Choose("box") => Model::from_example(Box)
    Choose("pipeline") => Model::from_example(Pipeline)
    Choose("branch") => Model::from_example(Branch)
    Choose("arc-progress") => Model::from_example(ArcProgress)
    Choose("signal-crossing") => Model::from_example(SignalCrossing)
    Choose("markdown-guide") => Model::from_example(MarkdownGuide)
    Choose(_) => model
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
