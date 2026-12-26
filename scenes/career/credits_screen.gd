extends Control

# Everyone whose work is in the game, read from CREDITS.md so the two agree.
signal closed

const Style := preload("res://scenes/career/style.gd")
const Page := preload("res://scenes/career/settings_screen.gd")

var text := RichTextLabel.new()
var back := Button.new()


func _ready() -> void:
	name = "Credits"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column: VBoxContainer = Page.frame(self, "Credits")
	text.custom_minimum_size = Vector2(1040, 450)
	text.bbcode_enabled = true
	text.focus_mode = Control.FOCUS_ALL
	text.add_theme_font_size_override("normal_font_size", 19)
	text.add_theme_font_size_override("bold_font_size", 27)
	text.add_theme_color_override("default_color", Style.WHITE)
	text.add_theme_font_override("normal_font", Style.font(450))
	text.add_theme_font_override("bold_font", Style.font(700, 85))
	text.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	text.text = render(FileAccess.get_file_as_string("res://CREDITS.md"))
	text.meta_clicked.connect(func(link: Variant) -> void: OS.shell_open(str(link)))
	column.add_child(text)
	Page.button(column, back, "Back", close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hide()


# The small part of Markdown that CREDITS.md uses.
static func render(source: String) -> String:
	var links := RegEx.create_from_string("\\[((?:\\\\.|[^\\]\\\\])+)\\]\\((https?://[^)]+)\\)")
	var code := RegEx.create_from_string("`[^`]+`")
	var lines: Array[String] = []
	var header := false
	for line in source.split("\n"):
		if line.begins_with("# ") or "SOURCE.md" in line:
			continue
		if line.begins_with("|"):
			var cells: Array = Array(line.trim_prefix("|").trim_suffix("|").split("|")).map(func(cell: String) -> String: return cell.strip_edges())
			if cells.all(func(cell: String) -> bool: return cell.begins_with("---")):
				# The row above was the table's heading, which the list doesn't need.
				lines.pop_back()
				header = false
				continue
			var licence: String = cells.pop_back()
			var maker: String = cells.pop_back()
			line = "%s\n[color=#fbf6ecb0]        %s  ·  %s[/color]" % ["  ·  ".join(cells), maker, licence]
		line = links.sub(line, "[url=$2]$1[/url]", true)
		line = code.sub(line, "", true).replace("\\[", "[lb]").replace("\\]", "[rb]")
		if line.begins_with("## "):
			line = "[b][color=#ffc046]%s[/color][/b]" % line.trim_prefix("## ")
		if line.is_empty() and (lines.is_empty() or lines[-1].is_empty()):
			continue
		lines.append(line)
	return "\n".join(lines)


func open() -> void:
	show()
	text.scroll_to_line(0)
	back.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	# Up and down, or the stick, scroll while Back keeps the focus.
	var push := Input.get_axis(&"ui_up", &"ui_down")
	if absf(push) > 0.1:
		text.get_v_scroll_bar().value += push * 620.0 * delta


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"game_pause")):
		close()
		get_viewport().set_input_as_handled()
