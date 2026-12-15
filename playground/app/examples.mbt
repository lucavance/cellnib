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
}

///|
priv enum Msg {
  Edit(String)
  Choose(String)
  Reset
}

///|
fn Model::from_example(example : Example) -> Model {
  { example, source: example.source(), }
}

///|
fn update(model : Model, message : Msg) -> Model {
  match message {
    Edit(source) => { ..model, source, }
    Choose("move-before") => Model::from_example(MoveBefore)
    Choose("move-after") => Model::from_example(MoveAfter)
    Choose("chinese-flow") => Model::from_example(ChineseFlow)
    Choose("ffi-boundary") => Model::from_example(FfiBoundary)
    Choose("box") => Model::from_example(Box)
    Choose("pipeline") => Model::from_example(Pipeline)
    Choose("branch") => Model::from_example(Branch)
    Choose("arc-progress") => Model::from_example(ArcProgress)
    Choose("signal-crossing") => Model::from_example(SignalCrossing)
    Choose(_) => model
    Reset => Model::from_example(model.example)
  }
}
