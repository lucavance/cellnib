///|
pub fn registry() -> @css.Registry {
  let ink = @css.rgb(27, 48, 40)
  let muted = @css.rgb(77, 98, 85)
  let paper = @css.rgb(246, 246, 240)
  let white = @css.rgb(255, 255, 255)
  let accent = @css.rgb(39, 87, 65)
  let line = @css.border_side(
    width=Some(@css.px(1).as_line_width()),
    style=Some(LineStyleSolid),
    color=Some(@css.rgb(204, 211, 198)),
  )
  let compact = @css.min_width(@css.px(355)).and_when(
    @css.max_width(@css.px(1160)),
  )
  let small = @css.max_width(@css.px(880))
  let narrow = @css.max_width(@css.px(355))
  let sans = "Inter, system-ui, sans-serif"
  let mono = "IBM Plex Mono, DejaVu Sans Mono, Consolas, monospace"
  let centered = @css.Alignment::AlignmentCenter
  let spread = @css.Alignment::AlignmentSpaceBetween
  let flex = @css.Display::Flex
  let border_box = @css.BoxSizing::BoxSizingBorderBox
  let zero_track = @css.track_length(@css.zero().as_length_percentage())
  let dot = Some(@css.math_length_percentage(@css.px(1).as_length_percentage()))
  let tile = @css.px(16).as_length_percentage()
  @css.registry("lampclaw/cellnib-playground", [
    @css.rule("page")
    .margin(@css.zero())
    .min_height(@css.vh(100))
    .font_family(sans)
    .color(ink)
    .background_color(paper),
    @css.rule("wrap")
    .box_sizing(border_box)
    .width(@css.percent(100))
    .max_width(@css.px(1340))
    .margin_inline(@css.auto())
    .padding_inline(@css.vw(5))
    .padding_inline(@css.px(16), when=small),
    @css.rule("masthead").border_bottom(line),
    @css.rule("brand")
    .display(flex)
    .align_items(centered)
    .gap(@css.px(12))
    .height(@css.px(72))
    .height(@css.px(56), when=small)
    .font_weight(700)
    .font_size(@css.px(22)),
    @css.rule("main")
    .padding_top(@css.px(55))
    .padding_top(@css.px(30), when=small)
    .padding_bottom(@css.px(36)),
    @css.rule("title")
    .margin(@css.zero())
    .font_size(@css.px(56))
    .font_size(@css.px(34), when=small)
    .font_weight(650)
    .line_height(1.15),
    @css.rule("hint")
    .margin_top(@css.px(12))
    .margin_bottom(@css.zero())
    .line_height(1.65)
    .color(muted),
    @css.rule("toolbar")
    .display(flex)
    .flex_wrap(@css.FlexWrap::FlexWrapWrap)
    .align_items(centered)
    .justify_content(spread)
    .gap(@css.px(12))
    .margin_top(@css.px(29))
    .margin_bottom(@css.px(15)),
    @css.rule("examples")
    .display(flex)
    .flex_wrap(@css.FlexWrap::FlexWrapWrap)
    .align_items(centered)
    .gap(@css.px(10))
    .font_size(@css.px(14)),
    @css.rule("picker")
    .width(@css.px(136), when=narrow)
    .padding_block(@css.px(6))
    .padding_inline(@css.px(8))
    .background_color(white)
    .border(line)
    .border_radius(@css.px(5))
    .font_family(sans)
    .font_size(@css.px(14))
    .color(ink),
    @css.rule("download")
    .padding_block(@css.px(9))
    .padding_inline(@css.px(16))
    .padding_inline(@css.px(9), when=narrow)
    .background_color(accent)
    .background_color(@css.rgb(24, 62, 44), when=@css.hover)
    .color(white)
    .border_radius(@css.px(6))
    .text_decoration_line(@css.TextDecorationLine::TextDecorationLineNone)
    .font_weight(600)
    .font_size(@css.px(14)),
    @css.rule("workbench")
    .display(@css.Display::Grid)
    .gap(@css.px(15))
    .grid_template_columns(
      @css.grid_tracks([
        @css.minmax(zero_track, @css.fr(0.9)),
        @css.minmax(zero_track, @css.fr(1.1)),
      ]),
    )
    .grid_template_columns(
      @css.grid_tracks([@css.minmax(zero_track, @css.fr(1.0))]),
      when=small,
    ),
    @css.rule("panel")
    .min_width(@css.zero())
    .overflow(@css.Overflow::Hidden)
    .background_color(white)
    .border(line)
    .border_radius(@css.px(10)),
    @css.rule("panelHead")
    .display(flex)
    .align_items(centered)
    .justify_content(spread)
    .height(@css.px(52))
    .padding_inline(@css.px(18))
    .border_bottom(line),
    @css.rule("panelTitle")
    .margin(@css.zero())
    .font_size(@css.px(15))
    .font_weight(650),
    @css.rule("reset")
    .background_color(@css.transparent())
    .border_width(@css.zero())
    .color(muted)
    .font_family(sans)
    .font_size(@css.px(13))
    .cursor(@css.Cursor::Pointer)
    .text_decoration_line(
      @css.TextDecorationLine::TextDecorationLineUnderline,
      when=@css.hover,
    ),
    @css.rule("dimensions")
    .font_family(mono)
    .font_size(@css.px(12))
    .color(muted),
    @css.rule("canvas")
    .box_sizing(border_box)
    .height(@css.vh(36))
    .min_height(@css.px(280))
    .max_height(@css.px(440))
    .min_height(@css.px(190), when=small)
    .height(@css.px(220), when=small),
    @css.rule("editor")
    .display(@css.Display::Block)
    .width(@css.percent(100))
    .padding(@css.px(16))
    .padding(@css.px(10), when=compact)
    .padding(@css.px(8), when=narrow)
    .background_color(@css.rgb(28, 44, 38))
    .color(@css.rgb(226, 246, 216))
    .caret_color(@css.rgb(196, 246, 141))
    .border_width(@css.zero())
    .resize(@css.ResizeMode::ResizeModeNone)
    .font_family(mono)
    .font_size(@css.px(17))
    .font_size(@css.px(13), when=compact)
    .font_size(@css.px(11), when=narrow)
    .line_height(1.45),
    @css.rule("sourceLines")
    .box_sizing(border_box)
    .overflow_x(@css.Overflow::Auto),
    @css.rule("preview")
    .display(@css.Display::Grid)
    .place_items(@css.PlaceItems::Center)
    .grid_template_columns(
      @css.grid_tracks([@css.minmax(zero_track, @css.fr(1.0))]),
    )
    .grid_template_rows(
      @css.grid_tracks([@css.minmax(zero_track, @css.fr(1.0))]),
    )
    .padding(@css.px(22))
    .padding(@css.px(10), when=small)
    .overflow(@css.Overflow::Hidden)
    .background_color(@css.rgb(237, 241, 232))
    .background_image(
      @css.radial_gradient([
        @css.color_stop(@css.rgb(199, 207, 194), position=dot),
        @css.color_stop(@css.transparent(), position=dot),
      ]),
    )
    .background_size(@css.background_size(tile, tile)),
    @css.rule("footer")
    .display(flex)
    .flex_wrap(@css.FlexWrap::FlexWrapWrap)
    .gap(@css.px(18))
    .margin_top(@css.px(25))
    .font_size(@css.px(12)),
    @css.rule("credit").color(muted),
  ])
}
