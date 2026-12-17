// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob_cli/src/main.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Parse options with MoonBit and expose both text modes.

///|
fn command() -> @argparse.Command {
  fn style(name : String, about : String) -> @argparse.OptionArg {
    @argparse.OptionArg(name, long=name, about~, global=true)
  }
  @argparse.Command(
    "cellnib",
    version="0.3.0",
    about="Render a UTF-8 character diagram as SVG.",
    positionals=[
      @argparse.PositionArg(
        "file",
        about="Read a file, or - for stdin (default)",
      ),
    ],
    flags=[
      @argparse.FlagArg(
        "svgbob",
        long="svgbob",
        global=true,
        about="Use Svgbob text layout",
      ),
    ],
    options=[
      @argparse.OptionArg(
        "inline",
        short='s',
        long="inline",
        allow_hyphen_values=true,
        conflicts_with=["file"],
        about="Render text directly, expanding literal \\n",
      ),
      @argparse.OptionArg(
        "output",
        short='o',
        long="output",
        about="Write a file, or - for stdout (default)",
      ),
      style("scale", "Multiply geometry by a positive factor (default 1)"),
      style("font-family", "CSS font family"),
      style("font-size", "Positive integer font size in pixels"),
      style("stroke-width", "Positive stroke width in pixels"),
      style("stroke-color", "Line and text color"),
      style("fill-color", "Solid shape color"),
      style("background", "Backdrop color"),
    ],
    subcommands=[
      @argparse.Command(
        "build",
        about="Convert all .bob files in one directory to SVG.",
        options=[
          @argparse.OptionArg(
            "input",
            short='i',
            long="input",
            about="Directory or 'dir/*.bob' (default '.')",
          ),
          @argparse.OptionArg(
            "outdir",
            short='o',
            long="outdir",
            about="Output directory (default beside inputs)",
          ),
        ],
      ),
    ],
  )
}

///|
fn value(args : @argparse.Matches, name : String) -> String? {
  match args.values.get(name) {
    Some([arg]) => Some(arg)
    _ => None
  }
}

///|
fn positive(
  args : @argparse.Matches,
  name : String,
  fallback : Double,
) -> Double raise {
  guard value(args, name) is Some(raw) else { return fallback }
  if (Some(@string.parse_double(raw)) catch { _ => None }) is Some(n) &&
    n.is_finite() &&
    n > 0.0 {
    return n
  }
  raise Failure("--\{name} requires a positive finite number")
}

///|
fn settings(args : @argparse.Matches) -> @diagram.Settings raise {
  let defaults = @diagram.Settings::default()
  let scale = defaults.scale * positive(args, "scale", 1.0)
  // Leave enough range for every Int32 coordinate in the scene.
  guard (scale * @int.MAX_VALUE.to_double()).is_finite() else {
    raise Failure("--scale is too large")
  }
  let font_size = match value(args, "font-size") {
    None => defaults.font_size
    Some(raw) => {
      guard (Some(@string.parse_int(raw)) catch { _ => None }) is Some(n) &&
        n > 0 else {
        raise Failure("--font-size requires a positive integer")
      }
      n
    }
  }
  {
    ..defaults,
    scale,
    font_size,
    stroke_width: positive(args, "stroke-width", defaults.stroke_width),
    font_family: value(args, "font-family").unwrap_or(defaults.font_family),
    stroke_color: value(args, "stroke-color").unwrap_or(defaults.stroke_color),
    fill_color: value(args, "fill-color").unwrap_or(defaults.fill_color),
    background: value(args, "background").unwrap_or(defaults.background),
  }
}

///|
fn renderer(args : @argparse.Matches) -> Renderer raise {
  if args.subcommand is Some(_) &&
    (
      value(args, "file") != None ||
      value(args, "inline") != None ||
      value(args, "output") != None
    ) {
    raise Failure("build takes its own -i and -o options after the subcommand")
  }
  {
    settings: settings(args),
    svgbob_text: args.flags.get("svgbob").unwrap_or(false),
  }
}
