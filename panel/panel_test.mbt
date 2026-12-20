///|
fn render(panel : &@rich.Renderable, width~ : Int32 = 50) -> String raise {
  let file = @rich.StringIO()
  let console = @rich.Console(
    file~,
    width~,
    color_system=Some("truecolor"),
    force_terminal=true,
    legacy_windows=false,
    environ={},
  )
  console.print(panel)
  file.getvalue()
}

///|
test "panel basics" {
  assert_eq(
    render(@panel.Panel("Hello, World", padding=[2, 4])),
    "╭────────────────────────────────────────────────╮\n│                                                │\n│                                                │\n│    Hello, World                                │\n│                                                │\n│                                                │\n╰────────────────────────────────────────────────╯\n",
  )
  assert_eq(
    render(@panel.Panel::fit("Hello, World", title="Title", subtitle="sub")),
    "╭─── Title ────╮\n│ Hello, World │\n╰──── sub ─────╯\n",
  )
}
