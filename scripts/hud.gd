extends CanvasLayer

var location_label: Label
var subtitle: Label
var prompt: Label
var dialogue: PanelContainer
var text_label: Label
var speaker_label: Label
var page_label: Label
var dimmer: ColorRect
var pages: PackedStringArray = []
var page_index := 0
var open := false

func _ready() -> void:
	var base := Control.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var header := VBoxContainer.new()
	header.position = Vector2(35, 24)
	base.add_child(header)
	subtitle = label("H O E N N   /   V E R K E N N I N G", 13, Color("e4d393"))
	header.add_child(subtitle)
	location_label = label("Littleroot Town", 28, Color("fff9e7"))
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia"])
	location_label.add_theme_font_override("font", serif)
	header.add_child(location_label)
	var footer := PanelContainer.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 24
	footer.offset_right = -24
	footer.offset_top = -57
	footer.offset_bottom = -20
	footer.add_theme_stylebox_override("panel", panel_style(Color(0.06, 0.13, 0.11, 0.80), 10, 14))
	base.add_child(footer)
	var controls := label("WASD / pijlen   Lopen        Shift   Rennen        E / spatie   Praten        Tab   Overzicht        F11   Volledig scherm", 15, Color("eee9d5"))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(controls)
	prompt = label("", 16, Color("fff4c8"))
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -250
	prompt.offset_right = 250
	prompt.offset_top = -97
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base.add_child(prompt)
	dialogue = PanelContainer.new()
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue.offset_left = 160
	dialogue.offset_right = -160
	dialogue.offset_top = -265
	dialogue.offset_bottom = -86
	dialogue.add_theme_stylebox_override("panel", panel_style(Color("f6f0d9"), 12, 25))
	base.add_child(dialogue)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	dialogue.add_child(column)
	speaker_label = label("LITTLEROOT", 14, Color("51755b"))
	column.add_child(speaker_label)
	text_label = label("", 23, Color("293c35"))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(text_label)
	page_label = label("E / spatie   Verder", 13, Color("728071"))
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(page_label)
	dialogue.hide()
	dimmer = ColorRect.new()
	dimmer.color = Color(0.04, 0.08, 0.06, 0.0)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.add_child(dimmer)

func set_location(map_name: String) -> void:
	var titles := {"LittlerootTown": "Littleroot Town", "LittlerootTown_BrendansHouse_1F": "Brendan's huis",
		"LittlerootTown_BrendansHouse_2F": "Brendan's kamer", "LittlerootTown_MaysHouse_1F": "May's huis",
		"LittlerootTown_MaysHouse_2F": "May's kamer", "LittlerootTown_ProfessorBirchsLab": "Professor Birch's lab"}
	location_label.text = titles.get(map_name, map_name)

func say(text: String, speaker: String = "LITTLEROOT") -> void:
	pages = text.split("\n\n")
	page_index = 0
	speaker_label.text = speaker
	open = true
	dialogue.show()
	prompt.text = ""
	show_page()

func advance() -> void:
	page_index += 1
	if page_index >= pages.size():
		open = false
		dialogue.hide()
	else:
		show_page()

func show_page() -> void:
	text_label.text = pages[page_index]
	page_label.text = "E / spatie   " + ("Sluiten" if page_index == pages.size() - 1 else "Verder")

static func label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0.03, 0.07, 0.04, 0.35) if color.get_luminance() > 0.4 else Color.TRANSPARENT)
	node.add_theme_constant_override("shadow_offset_y", 1)
	return node

static func panel_style(color: Color, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	style.shadow_color = Color(0, 0.03, 0.02, 0.22)
	style.shadow_size = 7
	return style
