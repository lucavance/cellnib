///|
/// JavaScript entry point for the same renderer used by MoonBit callers.
#export_name("toSvg")
pub fn to_svg(input : String) -> String {
  @cellnib.to_svg(input)
}

///|
/// Render with explicit legacy-layout and strict compatibility switches.
#export_name("toSvgWithModes")
pub fn to_svg_with_modes(
  input : String,
  svgbob_text : Bool?,
  strict_elements : Bool?,
) -> String {
  @cellnib.parse(
    input,
    svgbob_text=svgbob_text.unwrap_or(false),
    strict_elements=strict_elements.unwrap_or(false),
  ).to_svg()
}

///|
/// Serialize a parsed scene as cellnib.scene.v1 JSON.
#export_name("parseJson")
pub fn parse_json(input : String, svgbob_text : Bool?) -> String {
  @cellnib.parse(input, svgbob_text=svgbob_text.unwrap_or(false)).to_json()
}

///|
/// Serialize a scene with explicit layout and strict compatibility switches.
#export_name("parseJsonWithModes")
pub fn parse_json_with_modes(
  input : String,
  svgbob_text : Bool?,
  strict_elements : Bool?,
) -> String {
  @cellnib.parse(
    input,
    svgbob_text=svgbob_text.unwrap_or(false),
    strict_elements=strict_elements.unwrap_or(false),
  ).to_json()
}

///|
/// Serialize a scene using the legacy Svgbob text layout.
#export_name("parseJsonWithSvgbobText")
pub fn parse_json_with_svgbob_text(input : String) -> String {
  @cellnib.parse(input, svgbob_text=true).to_json()
}

///|
/// Serialize a parsed Markdown document as cellnib.markdown.v1 JSON.
#export_name("parseMarkdownJson")
pub fn parse_markdown_json(input : String) -> String {
  @cellnib.parse_markdown(input).to_json() catch {
    err => {
      let message = err.to_string()
      let escaped = @json.Json::string(message).stringify()
      "{\"schema\":\"cellnib.markdown.v1\",\"error\":\{escaped}}"
    }
  }
}
