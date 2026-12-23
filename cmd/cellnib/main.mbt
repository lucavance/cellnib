// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob_cli/src/main.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Native streams, atomic file replacement and batch builds.

///|
priv struct Renderer {
  settings : @diagram.Settings
  svgbob_text : Bool
  strict_elements : Bool
}

///|
fn Renderer::svg(self : Renderer, input : String) -> String {
  self.svg_mode(input, self.svgbob_text)
}

///|
fn Renderer::svg_mode(
  self : Renderer,
  input : String,
  svgbob_text : Bool,
) -> String {
  @diagram.parse(input, svgbob_text~, strict_elements=self.strict_elements).to_svg(
    settings=self.settings,
  )
}

///|
async fn read_input(path : String) -> String {
  let bytes = if path == "-" {
    @stdio.stdin.read_all()
  } else {
    @fs.read_binary(path)
  }
  @utf8.decode(bytes) catch {
    _ => raise Failure("\{path} is not valid UTF-8")
  }
}

///|
/// Publish only a fully written SVG. A new inode also protects hard-linked inputs.
async fn write_svg(path : String, svg : String, input : String?) -> Unit {
  if path == "-" {
    @stdio.stdout.write(@utf8.encode(svg))
    return
  }
  let existing = Some(@fs.kind(path, follow_symlink=false)) catch {
    @os_error.OsError(NotFound, ..) => None
    err => raise err
  }
  if existing is Some(kind) {
    guard kind == Regular else {
      raise Failure("expected a regular output file: \{path}")
    }
    if input is Some(source) &&
      source != "-" &&
      @fs.realpath(source) == @fs.realpath(path) {
      raise Failure("refusing to overwrite input: \{source}")
    }
  }
  guard @env.rand(12) is Some(nonce) else {
    raise Failure("cannot generate a temporary file name")
  }
  let dir = @path.Path(path).dirname()
  let tmp = (dir / @path.Path(".cellnib-\{@hex.encode(nonce)}.tmp")).to_string()
  let file = @fs.create(tmp, allow_existing=false)
  defer @fs.remove(tmp, allow_missing=true)
  {
    defer file.close()
    file.write(@utf8.encode(svg))
  }
  @fs.rename(tmp, path)
}

///|
async fn Renderer::build(self : Renderer, args : @argparse.Matches) -> Unit {
  let pattern = @path.Path(value(args, "input").unwrap_or("."))
  let dir = if pattern.basename() == "*.bob" {
    pattern.dirname()
  } else {
    pattern
  }
  let out = @path.Path(value(args, "outdir").unwrap_or(dir.to_string()))
  let mut count = 0
  for name in @fs.readdir(dir.to_string(), sort=true) {
    guard name.strip_suffix(".bob") is Some(stem) && !stem.is_empty() else {
      continue
    }
    let input = (dir / @path.Path(name)).to_string()
    guard @fs.kind(input, follow_symlink=false) == Regular else { continue }
    let svg = self.svg(read_input(input))
    if count == 0 {
      @fs.mkdir(out.to_string(), recursive=true, allow_existing=true)
    }
    let output = (out / @path.Path("\{stem}.svg")).to_string()
    write_svg(output, svg, Some(input))
    count += 1
  }
  if count == 0 {
    raise Failure("no .bob files in \{dir}")
  }
}

///|
/// Render every supported fenced diagram in a Markdown file to a separate,
/// atomically written SVG. The Markdown source is never rewritten.
async fn Renderer::markdown(self : Renderer, args : @argparse.Matches) -> Unit {
  let input = value(args, "input").unwrap_or("")
  guard !input.is_empty() else {
    raise Failure("markdown requires an input file")
  }
  let document = @diagram.parse_markdown(read_input(input))
  guard !document.blocks.is_empty() else {
    raise Failure("no bob or svgbob fences in \{input}")
  }
  let source_path = @path.Path(input)
  let basename = source_path.basename().to_owned()
  let stem = basename.strip_suffix(".md").unwrap_or(basename[:]).to_owned()
  let out = @path.Path(
    value(args, "outdir").unwrap_or(
      (source_path.dirname() / @path.Path(stem + ".cellnib")).to_string(),
    ),
  )
  let rendered = []
  for block in document.blocks {
    let legacy = self.svgbob_text ||
      block.language is @diagram.MarkdownLanguage::Svgbob
    let svg = self.svg_mode(block.input(), legacy)
    rendered.push((block.index, svg))
  }
  // Render into a sibling staging directory first. This keeps an existing
  // output directory untouched when file creation or rendering fails midway,
  // and gives the commit phase a complete, deterministic set of files.
  let parent = out.dirname()
  @fs.mkdir(parent.to_string(), recursive=true, allow_existing=true)
  guard @env.rand(12) is Some(nonce) else {
    raise Failure("cannot generate a temporary Markdown output directory")
  }
  let staging = (parent /
  @path.Path(".cellnib-\{out.basename()}-\{@hex.encode(nonce)}.tmp")).to_string()
  @fs.mkdir(staging, recursive=false, allow_existing=false)
  defer @fs.remove(staging, recursive=true, allow_missing=true)
  for (index, svg) in rendered {
    let target = @path.Path(staging) / @path.Path("\{stem}-\{index + 1}.svg")
    write_svg(target.to_string(), svg, None)
  }
  // Validate every destination before replacing any of them. The final rename
  // is atomic per file and never exposes a partially written SVG.
  @fs.mkdir(out.to_string(), recursive=true, allow_existing=true)
  for block in document.blocks {
    let target = (out / @path.Path("\{stem}-\{block.index + 1}.svg")).to_string()
    let existing = Some(@fs.kind(target, follow_symlink=false)) catch {
      @os_error.OsError(NotFound, ..) => None
      err => raise err
    }
    if existing is Some(kind) {
      guard kind == Regular else {
        raise Failure("expected a regular output file: {target}")
      }
    }
  }
  for block in document.blocks {
    let staged = (@path.Path(staging) /
    @path.Path("\{stem}-\{block.index + 1}.svg")).to_string()
    let target = (out / @path.Path("\{stem}-\{block.index + 1}.svg")).to_string()
    @fs.rename(staged, target)
  }
}

///|
async fn Renderer::run(self : Renderer, args : @argparse.Matches) -> Unit {
  match args.subcommand {
    Some(("serve", options)) => {
      let port = listen_port(value(options, "port"), @env.get_env_var("PORT")) catch {
        err => {
          report(err, 2)
          return
        }
      }
      return self.serve(port)
    }
    Some(("build", batch)) => return self.build(batch)
    Some(("markdown", markdown)) => return self.markdown(markdown)
    _ => ()
  }
  let file = value(args, "file")
  let input = match value(args, "inline") {
    Some(text) => text.replace_all(old="\\n", new="\n")
    None => read_input(file.unwrap_or("-"))
  }
  write_svg(value(args, "output").unwrap_or("-"), self.svg(input), file)
}

///|
async fn report(err : Error, code : Int32) -> Unit {
  let message = match err {
    Failure(msg) => msg
    _ => err.to_string()
  }
  @stdio.stderr.write(@utf8.encode("cellnib: \{message}\n"))
  @env.exit(code)
}

///|
async fn main {
  match command().parse_outcome(argv=@env.args()[1:]) {
    Help(text) | Version(text) => println(text)
    Failed(err) => report(err, 2)
    Parsed(args) => {
      let renderer = renderer(args) catch {
        err => {
          report(err, 2)
          return
        }
      }
      renderer.run(args) catch {
        err => report(err, 1)
      }
    }
  }
}
