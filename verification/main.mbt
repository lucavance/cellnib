///|
#cfg(target="js")
const FirstArg : Int32 = 2

///|
#cfg(not(target="js"))
const FirstArg : Int32 = 1

///|
fn main {
  let args = @env.args()
  guard args.length() == FirstArg + 1 else {
    println("Usage: moon run verification -- '<diagram text>'")
    @env.exit(2)
  }
  println(@cellnib.to_svg(args[FirstArg]))
}
