class_name GameHUD
extends CanvasLayer
## Everything on screen that isn't the world: paper condition, subtitles,
## title cards, toasts, pause menu, performance overlay, end-of-chapter card.
## Plain, quiet typography — the world should do the talking.

signal resume_pressed
signal restart_pressed
signal quit_pressed
signal quality_changed(level: int)
signal sound_toggled(on: bool)
signal benchmark_pressed
signal play_pressed
signal replay_pressed
signal skip_pressed
signal continue_pressed
signal camera_pressed
signal option_changed(key: String, value: String)
signal chapter_pressed(number: int)
signal next_pressed
signal daily_pressed
signal paper_pressed
signal run_pressed
signal boat_changed
signal controls_changed(mode: String)
signal music_toggled(on: bool)

var controls: TouchControls
var fade: ColorRect
var vignette: TextureRect
var paper_bar: Control
var _paper_fill: ColorRect
var _paper_label: Label
var subtitle: Label
var title_big: Label
var title_small: Label
var toast: Label
var perf: Label
var pause_btn: Button
var pause_panel: PanelContainer
var end_panel: PanelContainer
var end_body: Label
var menu_panel: VBoxContainer
var skip_btn: Button
var crayon_label: Label
var caps_label: Label
var shop_panel: PanelContainer
var shop_btn: Button
var _shop_list: VBoxContainer
var _shop_wallet: Label
var settings_panel: PanelContainer
var _ctl_cards := {}
var _music_icon: IconButton
var _sound_icon: IconButton
var music_on := true
var _shop_from_pause := false
var chapters_panel: PanelContainer
var _chapters_list: VBoxContainer
var _quality_btn: Button
var _sound_btn: Button
var _perf_btn: Button
var cam_btn: Button
var continue_btn: Button
var play_btn: Button
var chapter_btn: Button
var next_btn: Button
var end_heading: Label
var daily_btn: Button
var paper_btn: Button
var bank_label: Label
var run_btn: Button
var _chapter := 1
## chapter number -> its name, for the menu
const CHAPTERS := {1: "Chapter 1 — The Gutters", 2: "Chapter 2 — The Kestrel", 3: "Chapter 3 — Homecoming", 4: "Chapter 4 — The Regatta", 5: "Chapter 5 — The Lamp", 6: "Chapter 6 — The Drowned Village", 7: "Chapter 7 — The Last Light"}
var _hull_fill: ColorRect
var _progress_fill: ColorRect
var _progress_mark: ColorRect
var progress_bar: Control
var wind_arrow: Control
var _wind_v := Vector2.ZERO
var _option_btns := {}     # key -> [Button, ...] showing that option
var options := {"difficulty": "normal", "weather": "changing", "time": "evening", "camera": "chase"}
const OPTION_VALUES := {
	"difficulty": ["easy", "normal", "hard"],
	"weather": ["changing", "drizzle", "rain", "storm", "clearing"],
	"time": ["evening", "night"],
}
const OPTION_LABELS := {
	"difficulty": {"easy": "Gentle", "normal": "Normal", "hard": "Hard"},
	"weather": {"changing": "Changing", "drizzle": "Drizzle", "rain": "Steady rain", "storm": "Storm", "clearing": "Rain stopping"},
	"time": {"evening": "Evening", "night": "Night"},
}
const OPTION_TITLES := {"difficulty": "Challenge", "weather": "Weather", "time": "Time"}

var quality := 1
var sound_on := true
var show_perf := false
var _sub_t := 0.0
var _toast_t := 0.0
var _title_t := 0.0
var _title_hold := 0.0

const QUALITY_NAMES := ["Low", "Medium", "High"]


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	vignette = TextureRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.05, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.05, 0.07, 0.09, 0.0))
	gr.add_point(0.55, Color(0.05, 0.07, 0.09, 0.0))
	gr.set_color(gr.get_point_count() - 1, Color(0.05, 0.07, 0.09, 0.85))
	g.gradient = gr
	vignette.texture = g
	vignette.modulate.a = 0.0
	root.add_child(vignette)

	controls = TouchControls.new()
	root.add_child(controls)

	paper_bar = Control.new()
	paper_bar.position = Vector2(22, 20)
	paper_bar.size = Vector2(150, 34)
	paper_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(paper_bar)
	# the wet gauge: a round tank that fills as the boat soaks, the boat
	# goes down when it's full
	wet_gauge = Control.new()
	wet_gauge.size = Vector2(58, 58)
	wet_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wet_gauge.draw.connect(_draw_wet_gauge)
	paper_bar.add_child(wet_gauge)
	_paper_label = _label("WET  0%", 12, Color(1, 1, 1, 0.85))
	_paper_label.position = Vector2(68, 2)
	paper_bar.add_child(_paper_label)
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.16)
	track.position = Vector2(68, 21)
	track.size = Vector2(110, 5)
	paper_bar.add_child(track)
	_paper_fill = ColorRect.new()
	_paper_fill.color = Color(0.45, 0.7, 0.95, 0.9)
	_paper_fill.position = Vector2(68, 21)
	_paper_fill.size = Vector2(0, 5)
	paper_bar.add_child(_paper_fill)
	var hl := _label("HULL", 11, Color(1, 1, 1, 0.7))
	hl.position = Vector2(68, 30)
	paper_bar.add_child(hl)
	var htrack := ColorRect.new()
	htrack.color = Color(1, 1, 1, 0.16)
	htrack.position = Vector2(68, 48)
	htrack.size = Vector2(110, 5)
	paper_bar.add_child(htrack)
	_hull_fill = ColorRect.new()
	_hull_fill.color = Color(0.95, 0.94, 0.88, 0.9)
	_hull_fill.position = Vector2(68, 48)
	_hull_fill.size = Vector2(110, 5)
	paper_bar.add_child(_hull_fill)
	paper_bar.size = Vector2(180, 60)

	# the journey: Mira's door to the harbour, along the middle of the water
	progress_bar = Control.new()
	progress_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	progress_bar.anchor_left = 0.3
	progress_bar.anchor_right = 0.7
	progress_bar.offset_top = 64
	progress_bar.offset_bottom = 74
	progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(progress_bar)
	var ptrack := ColorRect.new()
	ptrack.color = Color(1, 1, 1, 0.14)
	ptrack.set_anchors_preset(Control.PRESET_FULL_RECT)
	ptrack.offset_top = 4
	ptrack.offset_bottom = -3
	ptrack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_bar.add_child(ptrack)
	_progress_fill = ColorRect.new()
	_progress_fill.color = Color(1.0, 0.82, 0.3, 0.85)
	_progress_fill.anchor_bottom = 1.0
	_progress_fill.offset_top = 4
	_progress_fill.offset_bottom = -3
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_bar.add_child(_progress_fill)
	_progress_mark = ColorRect.new()
	_progress_mark.color = Color(1, 1, 1, 0.9)
	_progress_mark.size = Vector2(3, 10)
	_progress_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_bar.add_child(_progress_mark)

	wind_arrow = Control.new()
	wind_arrow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wind_arrow.offset_left = -200
	wind_arrow.offset_right = -152
	wind_arrow.offset_top = 16
	wind_arrow.offset_bottom = 64
	wind_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind_arrow.draw.connect(_draw_wind)
	root.add_child(wind_arrow)

	crayon_label = _label("", 13, Color(1, 1, 1, 0.75))
	crayon_label.position = Vector2(22, 86)
	root.add_child(crayon_label)
	caps_label = _label("", 13, Color(1.0, 0.86, 0.5, 0.9))
	caps_label.position = Vector2(22, 104)
	root.add_child(caps_label)

	subtitle = _label("", 22, Color(1, 1, 1, 0.95))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.anchor_left = 0.12
	subtitle.anchor_right = 0.88
	subtitle.offset_left = 0
	subtitle.offset_right = 0
	subtitle.offset_top = -120
	subtitle.offset_bottom = -40
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	root.add_child(subtitle)

	title_big = _label("", 46, Color(1, 1, 1, 0.95))
	title_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_big.set_anchors_preset(Control.PRESET_CENTER)
	title_big.anchor_left = 0.0
	title_big.anchor_right = 1.0
	title_big.offset_left = 0
	title_big.offset_right = 0
	title_big.offset_top = -60
	title_big.offset_bottom = 0
	root.add_child(title_big)
	title_small = _label("", 20, Color(1, 1, 1, 0.8))
	title_small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_small.set_anchors_preset(Control.PRESET_CENTER)
	title_small.anchor_left = 0.0
	title_small.anchor_right = 1.0
	title_small.offset_left = 0
	title_small.offset_right = 0
	title_small.offset_top = 4
	title_small.offset_bottom = 40
	root.add_child(title_small)

	toast = _label("", 16, Color(1, 1, 1, 0.85))
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.anchor_left = 0.2
	toast.anchor_right = 0.8
	toast.offset_left = 0
	toast.offset_right = 0
	# under the route bar, never on top of it
	toast.offset_top = 82
	toast.offset_bottom = 110
	root.add_child(toast)

	perf = _label("", 12, Color(0.8, 1, 0.8, 0.85))
	perf.position = Vector2(22, 106)
	perf.visible = false
	root.add_child(perf)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	pause_btn = _button("II", 18)
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -76
	pause_btn.offset_right = -20
	pause_btn.offset_top = 16
	pause_btn.offset_bottom = 64
	pause_btn.pressed.connect(func(): show_pause(true))
	root.add_child(pause_btn)

	cam_btn = _button("◎", 18)
	cam_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cam_btn.offset_left = -140
	cam_btn.offset_right = -84
	cam_btn.offset_top = 16
	cam_btn.offset_bottom = 64
	cam_btn.tooltip_text = "Camera"
	cam_btn.pressed.connect(func(): camera_pressed.emit())
	root.add_child(cam_btn)

	skip_btn = _button("Skip  ›", 15)
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -130
	skip_btn.offset_right = -20
	skip_btn.offset_top = -64
	skip_btn.offset_bottom = -20
	skip_btn.pressed.connect(func(): skip_pressed.emit())
	skip_btn.visible = false
	root.add_child(skip_btn)

	# the pause popup: how to steer (pictures), resume, music and sound,
	# the shop, quit; the rest of the settings one step further in
	pause_panel = _panel(root)
	var pv := pause_panel.get_child(0) as VBoxContainer
	pv.add_child(_heading("Paused"))
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 10)
	for spec: Array in [["stick", "Joystick"], ["buttons", "Buttons"], ["tilt", "Tilt (gyro)"]]:
		var col := VBoxContainer.new()
		var card := IconButton.new()
		card.kind = spec[0]
		card.custom_minimum_size = Vector2(96, 70)
		card.add_theme_stylebox_override("normal", _style(0.35))
		card.add_theme_stylebox_override("hover", _style(0.5))
		card.add_theme_stylebox_override("pressed", _style(0.6))
		card.add_theme_stylebox_override("focus", _style(0.35))
		card.focus_mode = Control.FOCUS_NONE
		var m: String = spec[0]
		card.pressed.connect(func(): set_controls(m, true))
		col.add_child(card)
		var lb := _label(String(spec[1]), 12, Color(1, 1, 1, 0.8))
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(lb)
		cards.add_child(col)
		_ctl_cards[m] = card
	pv.add_child(cards)
	pv.add_child(_menu_button("Resume", func(): show_pause(false); resume_pressed.emit()))
	var icons := HBoxContainer.new()
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override("separation", 16)
	_music_icon = IconButton.new()
	_music_icon.kind = "music"
	_sound_icon = IconButton.new()
	_sound_icon.kind = "sound"
	for ib: IconButton in [_music_icon, _sound_icon]:
		ib.custom_minimum_size = Vector2(64, 56)
		ib.add_theme_stylebox_override("normal", _style(0.35))
		ib.add_theme_stylebox_override("hover", _style(0.5))
		ib.add_theme_stylebox_override("pressed", _style(0.6))
		ib.add_theme_stylebox_override("focus", _style(0.35))
		ib.focus_mode = Control.FOCUS_NONE
		icons.add_child(ib)
	_music_icon.tooltip_text = "Music"
	_sound_icon.tooltip_text = "Sound"
	_music_icon.pressed.connect(func(): set_music(not music_on, true))
	_sound_icon.pressed.connect(func(): set_sound(not sound_on, true))
	pv.add_child(icons)
	var shop_p := _menu_button("Shop — boats", func(): _shop_from_pause = true; pause_panel.visible = false; show_shop(true))
	shop_p.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	pv.add_child(shop_p)
	pv.add_child(_menu_button("Settings  ›", func(): pause_panel.visible = false; settings_panel.visible = true))
	pv.add_child(_menu_button("Quit to title", func(): show_pause(false); quit_pressed.emit()))
	pause_panel.visible = false

	settings_panel = _panel(root)
	var stv := settings_panel.get_child(0) as VBoxContainer
	stv.add_child(_heading("Settings"))
	stv.add_child(_menu_button("Restart from last checkpoint", func(): settings_panel.visible = false; show_pause(false); restart_pressed.emit()))
	stv.add_child(_option_button("difficulty"))
	stv.add_child(_option_button("weather"))
	stv.add_child(_option_button("time"))
	_quality_btn = _menu_button("", func(): set_quality((quality + 1) % 3, true))
	stv.add_child(_quality_btn)
	_sound_btn = _menu_button("", func(): set_sound(not sound_on, true))
	stv.add_child(_sound_btn)
	_perf_btn = _menu_button("", func(): set_perf(not show_perf))
	stv.add_child(_perf_btn)
	stv.add_child(_menu_button("Run performance test", func(): settings_panel.visible = false; show_pause(false); benchmark_pressed.emit()))
	stv.add_child(_menu_button("Back", func(): settings_panel.visible = false; pause_panel.visible = true))
	settings_panel.visible = false

	end_panel = _panel(root)
	var ev := end_panel.get_child(0) as VBoxContainer
	end_heading = _heading("Chapter 1 — The Gutters")
	ev.add_child(end_heading)
	end_body = _label("", 17, Color(1, 1, 1, 0.9))
	end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(end_body)
	next_btn = _menu_button("Next chapter", func(): end_panel.visible = false; next_pressed.emit())
	ev.add_child(next_btn)
	ev.add_child(_menu_button("Play again", func(): end_panel.visible = false; replay_pressed.emit()))
	ev.add_child(_menu_button("Title screen", func(): end_panel.visible = false; quit_pressed.emit()))
	end_panel.visible = false

	# title menu: the journey on the left, settings on the right
	menu_panel = VBoxContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.anchor_left = 0.5
	menu_panel.anchor_right = 0.5
	menu_panel.offset_left = -290
	menu_panel.offset_right = 290
	menu_panel.offset_top = 30
	menu_panel.offset_bottom = 330
	menu_panel.add_theme_constant_override("separation", 8)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	menu_panel.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size.x = 284
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size.x = 284
	cols.add_child(right)
	continue_btn = _menu_button("Continue", func(): continue_pressed.emit())
	left.add_child(continue_btn)
	play_btn = _menu_button("New journey  —  Chapter 1", func(): play_pressed.emit())
	left.add_child(play_btn)
	chapter_btn = _menu_button("Chapters  ›", func(): show_chapters(true))
	left.add_child(chapter_btn)
	daily_btn = _menu_button("Daily challenge", func(): daily_pressed.emit())
	daily_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	left.add_child(daily_btn)
	run_btn = _menu_button("Paper Run — endless", func(): run_pressed.emit())
	run_btn.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	left.add_child(run_btn)
	paper_btn = _menu_button("Boat paper", func(): paper_pressed.emit())
	left.add_child(paper_btn)
	shop_btn = _menu_button("Boats  ›", func(): show_shop(true))
	shop_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	left.add_child(shop_btn)
	right.add_child(_option_button("difficulty"))
	right.add_child(_option_button("weather"))
	right.add_child(_option_button("time"))
	var mq := _menu_button("", func(): set_quality((quality + 1) % 3, true))
	right.add_child(mq)
	bank_label = _label("", 14, Color(1, 1, 1, 0.8))
	bank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_panel.add_child(bank_label)
	quality_changed.connect(func(_l): mq.text = "Quality: %s" % QUALITY_NAMES[quality])
	menu_panel.visible = false
	root.add_child(menu_panel)

	# chapter select: every chapter, with how you did in it
	chapters_panel = _panel(root)
	var cv := chapters_panel.get_child(0) as VBoxContainer
	cv.add_child(_heading("Chapters"))
	_chapters_list = VBoxContainer.new()
	_chapters_list.add_theme_constant_override("separation", 6)
	var ch_scroll := ScrollContainer.new()
	ch_scroll.custom_minimum_size = Vector2(560, 400)
	ch_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ch_scroll.add_child(_chapters_list)
	cv.add_child(ch_scroll)
	cv.add_child(_menu_button("Back", func(): show_chapters(false)))
	chapters_panel.visible = false

	# the boat shop: bottle caps buy new boats
	shop_panel = _panel(root)
	var sv := shop_panel.get_child(0) as VBoxContainer
	sv.add_child(_heading("Boats"))
	_shop_wallet = _label("", 15, Color(1.0, 0.86, 0.5))
	_shop_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(_shop_wallet)
	_shop_list = VBoxContainer.new()
	_shop_list.add_theme_constant_override("separation", 8)
	var shop_scroll := ScrollContainer.new()
	shop_scroll.custom_minimum_size = Vector2(560, 380)
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_scroll.add_child(_shop_list)
	sv.add_child(shop_scroll)
	sv.add_child(_menu_button("Back", func(): show_shop(false)))
	shop_panel.visible = false
	set_quality(quality, false)
	mq.text = "Quality: %s" % QUALITY_NAMES[quality]
	set_sound(sound_on, false)
	set_perf(false)
	set_play_ui(false)


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, alpha)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	return sb


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _style(0.45))
	b.add_theme_stylebox_override("hover", _style(0.6))
	b.add_theme_stylebox_override("pressed", _style(0.75))
	b.add_theme_stylebox_override("focus", _style(0.45))
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	b.focus_mode = Control.FOCUS_NONE
	return b


func _menu_button(text: String, cb: Callable) -> Button:
	var b := _button(text, 17)
	b.custom_minimum_size = Vector2(280, 46)
	b.pressed.connect(cb)
	return b


func _option_button(key: String) -> Button:
	var b := _menu_button("", func(): _cycle_option(key))
	if not _option_btns.has(key):
		_option_btns[key] = []
	_option_btns[key].append(b)
	_refresh_option(key)
	return b


func _cycle_option(key: String) -> void:
	var vals: Array = OPTION_VALUES[key]
	set_option(key, vals[(vals.find(options[key]) + 1) % vals.size()], true)


func set_option(key: String, value: String, emit := false) -> void:
	options[key] = value
	_refresh_option(key)
	if emit:
		option_changed.emit(key, value)


func _refresh_option(key: String) -> void:
	if not _option_btns.has(key):
		return
	for b: Button in _option_btns[key]:
		b.text = "%s: %s" % [OPTION_TITLES[key], OPTION_LABELS[key].get(options[key], options[key])]


func _heading(text: String) -> Label:
	var l := _label(text, 24, Color(1, 1, 1, 0.95))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _panel(root: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(0.82))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	root.add_child(p)
	return p


# ------------------------------------------------------------------ state

## Name the menus after the chapter being played.
## Daily challenge, boat paper and the star bank on the title menu.
func refresh_rewards() -> void:
	var c := Rewards.daily()
	var st := Rewards.streak()
	var done := Rewards.daily_done_today()
	daily_btn.text = ("✓ Daily done" if done else "Daily: %s" % c.text) + "  ·  Ch %d" % c.chapter
	daily_btn.tooltip_text = "Streak: %d day%s" % [st, "" if st == 1 else "s"]
	var rb := int(SaveGame.get_value("record", "run_best", 0))
	run_btn.text = "Paper Run — endless" + ("   ·   best %d" % rb if rb > 0 else "")
	var p := Rewards.paper()
	paper_btn.text = "Boat paper: %s  ›" % p.name
	shop_btn.text = "Boats: %s   ·   %d caps  ›" % [Rewards.boat().name, Rewards.caps()]
	var nx := Rewards.next_locked()
	var t := "★ %d lucky stars banked" % Rewards.bank()
	if st > 0:
		t += "   ·   streak %d day%s" % [st, "" if st == 1 else "s"]
	if not nx.is_empty():
		t += "   ·   next paper, %s, at %d" % [nx.name, nx.cost]
	bank_label.text = t


func show_shop(on: bool) -> void:
	shop_panel.visible = on
	if _shop_from_pause:
		pause_panel.visible = not on
		if not on:
			_shop_from_pause = false
	else:
		menu_panel.visible = not on
	if on:
		_fill_shop()


func show_chapters(on: bool) -> void:
	chapters_panel.visible = on
	menu_panel.visible = not on
	if on:
		_fill_chapters()


func _fill_chapters() -> void:
	for c in _chapters_list.get_children():
		c.queue_free()
	var done := int(SaveGame.get_value("record", "chapters", 0))
	if Rewards.story_finished():
		var fin := _label("The story is finished. Play any chapter again, or sail Nell's letter (in Boats).", 13, Color(1.0, 0.86, 0.5))
		fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fin.custom_minimum_size.x = 540
		_chapters_list.add_child(fin)
	for n: int in CHAPTERS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.custom_minimum_size.x = 380
		info.add_child(_label(String(CHAPTERS[n]), 17, Color(1, 1, 1, 0.95)))
		var bits: Array[String] = []
		if done >= n:
			bits.append("✓ finished")
		var suf := "" if n == 1 else "_%d" % n     # Chapter 1 saved its records before there were others
		var bt: float = SaveGame.get_value("record", "best_time" + suf, 0.0)
		if bt > 0.0:
			bits.append("best %d:%02d" % [int(bt) / 60, int(bt) % 60])
		var sb := int(SaveGame.get_value("record", "stars_best" + suf, 0))
		if sb > 0:
			bits.append("★ %d" % sb)
		if n == _chapter:
			bits.append("you are here")
		info.add_child(_label("   ·   ".join(bits) if not bits.is_empty() else "not played yet", 12, Color(1, 1, 1, 0.65)))
		row.add_child(info)
		var btn := _button("Play" if n != _chapter else "Here", 15)
		btn.custom_minimum_size = Vector2(130, 44)
		btn.disabled = n == _chapter
		var num := n
		btn.pressed.connect(func():
			chapters_panel.visible = false
			chapter_pressed.emit(num))
		row.add_child(btn)
		_chapters_list.add_child(row)


func _fill_shop() -> void:
	for c in _shop_list.get_children():
		c.queue_free()
	_shop_wallet.text = "Bottle caps: %d   —   pick them up off the water on any run" % Rewards.caps()
	var cur := Rewards.boat()
	var owned := Rewards.owned_boats()
	for b: Dictionary in Rewards.BOATS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.custom_minimum_size.x = 380
		info.add_child(_label(String(b.name), 17, Color(1, 1, 1, 0.95)))
		var d := _label(String(b.desc), 12, Color(1, 1, 1, 0.7))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(d)
		row.add_child(info)
		var label := ""
		var avail := Rewards.boat_available(b)
		if not avail:
			label = "After the story"
		elif cur.id == b.id:
			label = "Sailing"
		elif owned.has(b.id):
			label = "Sail it"
		else:
			label = "%d caps" % int(b.cost)
		var id: String = b.id
		var btn := _button(label, 15)
		btn.custom_minimum_size = Vector2(130, 44)
		btn.disabled = not avail or cur.id == b.id or (not owned.has(b.id) and Rewards.caps() < int(b.cost))
		btn.pressed.connect(func():
			if Rewards.buy_boat(id):
				boat_changed.emit()
				flash("Now sailing: " + String(Rewards.boat().name), 2.0)
			_fill_shop()
			refresh_rewards())
		row.add_child(btn)
		_shop_list.add_child(row)


## The chapter the title screen's chapter button goes to: the next one,
## round to the first.
func _other_chapter() -> int:
	return _chapter % CHAPTERS.size() + 1


func set_chapter(n: int, title_text: String) -> void:
	_chapter = n
	end_heading.text = title_text
	play_btn.text = "New journey  —  Chapter %d" % n
	chapter_btn.text = "Chapters  ›"
	next_btn.visible = CHAPTERS.has(n + 1)


func set_play_ui(on: bool) -> void:
	paper_bar.visible = on
	crayon_label.visible = on
	caps_label.visible = on
	pause_btn.visible = on
	cam_btn.visible = on
	progress_bar.visible = on
	wind_arrow.visible = on
	controls.enabled = on
	controls.reset()


func set_quality(level: int, emit := false) -> void:
	quality = level
	_quality_btn.text = "Quality: %s" % QUALITY_NAMES[level]
	if emit:
		quality_changed.emit(level)


func set_controls(m: String, emit := false) -> void:
	controls.set_mode(m)
	for k: String in _ctl_cards:
		(_ctl_cards[k] as IconButton).selected = k == m
	if emit:
		controls_changed.emit(m)
		flash({"stick": "Steer with the joystick (left side)", "buttons": "Steer with the ◀ ▶ buttons",
			"tilt": "Tilt the phone to steer — held as it is now is straight ahead"}[m], 2.5)


func set_music(on: bool, emit := false) -> void:
	music_on = on
	_music_icon.on = on
	if emit:
		music_toggled.emit(on)


func set_sound(on: bool, emit := false) -> void:
	sound_on = on
	_sound_icon.on = on
	_sound_btn.text = "Sound: %s" % ("On" if on else "Off")
	if emit:
		sound_toggled.emit(on)


func set_perf(on: bool) -> void:
	show_perf = on
	perf.visible = on
	_perf_btn.text = "Performance overlay: %s" % ("On" if on else "Off")


func show_pause(on: bool) -> void:
	pause_panel.visible = on
	if not on:
		settings_panel.visible = false
		if _shop_from_pause:
			_shop_from_pause = false
			shop_panel.visible = false
	get_tree().paused = on
	controls.reset()


func set_paper(wet: float) -> void:
	_wet = clampf(wet, 0.0, 1.0)
	_paper_fill.size.x = 110.0 * _wet
	var c := Color(0.45, 0.7, 0.95).lerp(Color(0.95, 0.3, 0.2), smoothstep(0.55, 0.9, _wet))
	_paper_fill.color = Color(c, 0.9)
	_paper_label.text = "WET  %d%%%s" % [int(round(_wet * 100.0)), "   — sinking soon!" if _wet > 0.8 else ""]
	_paper_label.modulate = Color(1, 0.55, 0.45) if _wet > 0.8 else Color.WHITE
	wet_gauge.queue_redraw()
	vignette.modulate.a = clampf((wet - 0.55) * 2.2, 0.0, 0.9)


var wet_gauge: Control
var _wet := 0.0


## The tank: water rising inside a ring as the boat soaks; a red line at
## the top where it sinks; it pulses red when nearly full.
func _draw_wet_gauge() -> void:
	var g := wet_gauge
	var c := g.size * 0.5
	var r := 26.0
	var t := Time.get_ticks_msec() / 1000.0
	g.draw_circle(c, r, Color(0.05, 0.08, 0.12, 0.55))
	# the water: vertical strips from the wavy surface down to the rim
	var level := c.y + r - 2.0 * r * _wet
	var col := Color(0.35, 0.65, 0.95, 0.9).lerp(Color(0.95, 0.3, 0.2, 0.95), smoothstep(0.55, 0.9, _wet))
	if _wet > 0.8:
		col = col.lerp(Color(1, 1, 1, 1), 0.25 * (0.5 + 0.5 * sin(t * 9.0)))
	if _wet > 0.01:
		var x := c.x - r + 1.0
		while x < c.x + r - 0.5:
			var dx := x - c.x
			var lim := sqrt(maxf(r * r - dx * dx, 0.0)) - 1.0
			var top := maxf(level + sin(t * 3.0 + x * 0.35) * 1.3, c.y - lim)
			if top < c.y + lim:
				g.draw_line(Vector2(x, top), Vector2(x, c.y + lim), col, 2.0)
			x += 2.0
	# the sink line and the rim
	g.draw_line(Vector2(c.x - 13.0, c.y - r + 4.0), Vector2(c.x + 13.0, c.y - r + 4.0), Color(1.0, 0.35, 0.3, 0.9), 2.0)
	g.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 2.0, true)
	# a little paper boat on the waterline
	var by := clampf(level, c.y - r + 6.0, c.y + r - 4.0)
	var hull := PackedVector2Array([Vector2(c.x - 9, by - 3), Vector2(c.x + 9, by - 3), Vector2(c.x + 5, by + 2), Vector2(c.x - 5, by + 2)])
	g.draw_colored_polygon(hull, Color(1.0, 0.84, 0.25))
	g.draw_colored_polygon(PackedVector2Array([Vector2(c.x - 3, by - 3), Vector2(c.x, by - 10), Vector2(c.x + 3, by - 3)]), Color(1.0, 0.9, 0.45))


func set_hull(damage: float) -> void:
	var cond := clampf(1.0 - damage, 0.0, 1.0)
	_hull_fill.size.x = 150.0 * cond
	var c := Color(0.95, 0.94, 0.88).lerp(Color(0.85, 0.35, 0.25), clampf(damage * 1.5, 0.0, 1.0))
	_hull_fill.color = Color(c, 0.9)


## Journey along the middle of the water, 0..1, and the last checkpoint.
func set_progress(t: float, checkpoint_t: float) -> void:
	var w := progress_bar.size.x
	_progress_fill.offset_left = 0
	_progress_fill.offset_right = w * clampf(t, 0.0, 1.0)
	_progress_fill.anchor_right = 0.0
	_progress_mark.position = Vector2(w * clampf(checkpoint_t, 0.0, 1.0) - 1.0, 0)


## Wind the boat feels, already turned into screen space (x right, y down), m/s.
func set_wind(screen_v: Vector2) -> void:
	_wind_v = screen_v
	wind_arrow.queue_redraw()


func _draw_wind() -> void:
	var c := Vector2(24, 24)
	wind_arrow.draw_arc(c, 21, 0, TAU, 32, Color(1, 1, 1, 0.25), 1.5)
	var sp := _wind_v.length()
	if sp < 0.05:
		return
	var dir := _wind_v.normalized()
	var l := clampf(sp / 5.0, 0.25, 1.0) * 18.0
	var col := Color(1, 1, 1, 0.85).lerp(Color(1.0, 0.55, 0.35, 0.95), clampf((sp - 2.0) / 3.0, 0.0, 1.0))
	wind_arrow.draw_line(c - dir * l, c + dir * l, col, 2.5)
	wind_arrow.draw_line(c + dir * l, c + dir * l - dir.rotated(0.5) * 7.0, col, 2.5)
	wind_arrow.draw_line(c + dir * l, c + dir * l - dir.rotated(-0.5) * 7.0, col, 2.5)


func say(text: String, seconds := 4.0) -> void:
	subtitle.text = text
	_sub_t = seconds
	subtitle.modulate.a = 1.0


func title(big: String, small := "", hold := 3.0) -> void:
	title_big.text = big
	title_small.text = small
	_title_t = 0.0
	_title_hold = hold


func flash(text: String, seconds := 2.5) -> void:
	toast.text = text
	_toast_t = seconds


func show_end(body: String) -> void:
	end_body.text = body
	end_panel.visible = true
	set_play_ui(false)


func _process(dt: float) -> void:
	if _sub_t > 0.0:
		_sub_t -= dt
		subtitle.modulate.a = clampf(_sub_t * 2.0, 0.0, 1.0)
	if _toast_t > 0.0:
		_toast_t -= dt
		toast.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
	else:
		toast.modulate.a = 0.0
	if _title_hold > 0.0:
		_title_t += dt
		var a := clampf(_title_t * 1.2, 0.0, 1.0) * clampf((_title_hold - _title_t) * 1.2, 0.0, 1.0)
		title_big.modulate.a = a
		title_small.modulate.a = a
		if _title_t > _title_hold:
			_title_hold = 0.0
	else:
		title_big.modulate.a = 0.0
		title_small.modulate.a = 0.0
	if show_perf:
		perf.text = "%d fps  %.1f ms\n%d draw calls  %dk tris" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)]


func fade_to(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, seconds)
