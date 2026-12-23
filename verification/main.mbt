///|
#cfg(target="js")
const FirstArg : Int32 = 2

///|
#cfg(not(target="js"))
const FirstArg : Int32 = 1

///|
fn main {
  let args = @env.args()
  if args.length() == FirstArg + 2 && args[FirstArg] == "--provenance" {
    check_provenance(args[FirstArg + 1])
    return
  }
  if args.length() == FirstArg + 2 &&
    args[FirstArg] is ("--benchmark" | "--benchmark-large") {
    benchmark(
      args[FirstArg + 1],
      if args[FirstArg] == "--benchmark" {
        20
      } else {
        2
      },
    )
    return
  }
  if args.length() == FirstArg + 2 && args[FirstArg] == "--svgbob" {
    println(@cellnib.to_svg_with_svgbob_text(args[FirstArg + 1]))
    return
  }
  if args.length() == FirstArg + 3 &&
    args[FirstArg] == "--svgbob" &&
    args[FirstArg + 1] == "--strict-elements" {
    println(
      @cellnib.to_svg_with_svgbob_text(args[FirstArg + 2], strict_elements=true),
    )
    return
  }
  guard args.length() == FirstArg + 1 else {
    println(
      "Usage: moon run verification -- [--svgbob [--strict-elements]] '<diagram text>'",
    )
    @env.exit(2)
  }
  println(@cellnib.to_svg(args[FirstArg]))
}

///|
fn benchmark(source : String, iterations : Int32) -> Unit {
  let markdown = "before\n```bob\n" + source + "\n```\nafter\n"
  let measure = (name : String, action : () -> Unit) => {
    let samples = []
    for _ in 0..<5 {
      let started = @bench.monotonic_clock_start()
      for _ in 0..<iterations {
        action()
      }
      samples.push(
        (@bench.monotonic_clock_end(started) / iterations.to_double() / 1000.0).to_string(),
      )
    }
    println("core_\{name}_ms=\{samples.join(",")}")
  }
  measure("parse", () => ignore(@cellnib.parse(source)))
  measure("svg", () => ignore(@cellnib.to_svg(source)))
  measure("annotate", () => ignore(@cellnib.parse(source).annotated_elements()))
  let parsed = @cellnib.parse(source)
  measure("mapping", () => ignore(parsed.annotated_elements()))
  measure("json", () => ignore(@cellnib.parse(source).to_json()))
  measure("markdown", () => ignore(try! @cellnib.parse_markdown(markdown)))
}
