///|
#cfg(target="js")
const FirstArg : Int32 = 2

///|
#cfg(not(target="js"))
const FirstArg : Int32 = 1

///|
fn main {
  let args = @env.args()
  if args.length() == FirstArg + 2 && args[FirstArg] == "--svgbob" {
    println(@cellnib.to_svg_with_svgbob_text(args[FirstArg + 1]))
    return
  }
  guard args.length() == FirstArg + 1 else {
    println("Usage: moon run verification -- [--svgbob] '<diagram text>'")
    @env.exit(2)
  }
  println(@cellnib.to_svg(args[FirstArg]))
}
