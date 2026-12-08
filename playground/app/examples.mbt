///|
#derive(Eq)
priv enum Example {
  Box
  Pipeline
  Branch
}

///|
fn Example::source(self : Example) -> String {
  match self {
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
    Choose("box") => Model::from_example(Box)
    Choose("pipeline") => Model::from_example(Pipeline)
    Choose("branch") => Model::from_example(Branch)
    Choose(_) => model
    Reset => Model::from_example(model.example)
  }
}
