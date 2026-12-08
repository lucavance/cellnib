///|
/// JavaScript entry point for the same renderer used by MoonBit callers.
#export_name("toSvg")
pub fn to_svg(input : String) -> String {
  @cellnib.to_svg(input)
}
