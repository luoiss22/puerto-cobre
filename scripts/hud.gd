class_name GameHud
extends CanvasLayer

signal pause_requested
signal reset_requested

const CREAM := Color("fff0d4")
const MINT := Color("9ce8c9")
const BODY_FONT: Font = preload("res://assets/fonts/barlow.ttf")
const TITLE_FONT: Font = preload("res://assets/fonts/barlow-condensed.ttf")

var _speed: Label
var _mode: Label
var _controls: Label
var _prompt: Label
var _notice: Label
var _pause_overlay: ColorRect
var _resume_button: Button
var _hints: PanelContainer
var _notice_tween: Tween
var _hints_tween: Tween
var _was_driving: bool = true


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var brand := _label("PUERTO COBRE", 38, CREAM, TITLE_FONT)
	_place(brand, root, Vector2(24.0, 18.0), Vector2(340.0, 65.0))
	var district := _label("EL MALECÓN   /   18:42", 16, MINT)
	_place(district, root, Vector2(26.0, 65.0), Vector2(340.0, 91.0))
	var edition := _label("EDICIÓN PERSONAL PARA LUIS", 14, Color("eadfc1"))
	edition.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(edition)
	edition.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	edition.offset_left = -340.0
	edition.offset_right = -24.0
	edition.offset_top = 26.0
	edition.offset_bottom = 55.0
	var hints := PanelContainer.new()
	_hints = hints
	root.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hints.offset_left = 24.0
	hints.offset_top = -109.0
	hints.offset_right = 600.0
	hints.offset_bottom = -24.0
	hints.add_theme_stylebox_override("panel", _panel_style())
	_controls = _label("", 17, CREAM)
	hints.add_child(_controls)
	var speed_panel := VBoxContainer.new()
	root.add_child(speed_panel)
	speed_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	speed_panel.offset_left = -190.0
	speed_panel.offset_top = -170.0
	speed_panel.offset_right = -26.0
	speed_panel.offset_bottom = -24.0
	_mode = _label("A PIE", 18, MINT, TITLE_FONT)
	_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_panel.add_child(_mode)
	_speed = _label("0", 76, CREAM, TITLE_FONT)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_panel.add_child(_speed)
	var unit := _label("KM/H", 14, CREAM)
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_panel.add_child(unit)
	_prompt = _label("", 21, CREAM, TITLE_FONT)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -260.0
	_prompt.offset_right = 260.0
	_prompt.offset_top = -182.0
	_prompt.offset_bottom = -145.0
	_notice = _label("", 24, MINT, TITLE_FONT)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_notice)
	_notice.anchor_left = 0.5
	_notice.anchor_right = 0.5
	_notice.offset_left = -400.0
	_notice.offset_right = 400.0
	_notice.offset_top = 110.0
	_notice.offset_bottom = 150.0
	_build_pause(root)


func _build_pause(root: Control) -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0.035, 0.075, 0.10, 0.92)
	root.add_child(_pause_overlay)
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_pause_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 20)
	menu.custom_minimum_size = Vector2(460.0, 0.0)
	center.add_child(menu)
	var title := _label("CIUDAD EN PAUSA", 52, CREAM, TITLE_FONT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(title)
	var help := _label("WASD  Mover / conducir    ·    Ratón  Mirar\nE  Subir / bajar    ·    Shift  Correr / acelerar\nEspacio  Saltar / frenar    ·    R  Recuperar\nEsc o P  Pausar", 18, CREAM)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(help)
	_resume_button = _button("CONTINUAR", menu)
	_resume_button.pressed.connect(func() -> void: pause_requested.emit())
	var reset := _button("VOLVER AL INICIO", menu)
	reset.pressed.connect(func() -> void: reset_requested.emit())
	_pause_overlay.hide()


func update_status(driving: bool, speed_kmh: float, prompt: String, vehicle_title: String) -> void:
	_speed.text = str(roundi(speed_kmh))
	_mode.text = vehicle_title
	_prompt.text = prompt
	if driving == _was_driving:
		return
	_was_driving = driving
	_flash(_hints, 9.0)
	_controls.text = "WASD  Conducir     SHIFT  Acelerar     ESPACIO  Freno de mano\nRATÓN  Mirar     E  Bajar     R  Recuperar     ESC  Pausa" if driving else "WASD  Mover     SHIFT  Correr     ESPACIO  Saltar\nRATÓN  Mirar     E  Subir     R  Recuperar     ESC  Pausa"


func show_notice(text: String) -> void:
	_notice.text = text
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_tween = _fade_after(_notice, 2.6)


func _flash(control: Control, hold: float) -> void:
	if _hints_tween != null:
		_hints_tween.kill()
	_hints_tween = _fade_after(control, hold)


func _fade_after(control: Control, hold: float) -> Tween:
	control.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(hold)
	tween.tween_property(control, "modulate:a", 0.0, 0.8)
	return tween


func show_pause(paused: bool) -> void:
	_pause_overlay.visible = paused
	if not paused:
		_flash(_hints, 5.0)
	if paused:
		_resume_button.grab_focus()


func _label(text: String, size: int, color: Color, font: Font = BODY_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.1, 0.12, 0.75))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _place(control: Control, parent: Control, start: Vector2, end: Vector2) -> void:
	parent.add_child(control)
	control.position = start
	control.size = end - start


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.14, 0.18, 0.83)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	style.border_width_left = 3
	style.border_color = MINT
	return style


func _button(text: String, parent: Control) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 54.0
	button.add_theme_font_override("font", BODY_FONT)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_stylebox_override("normal", _panel_style())
	var hover := _panel_style()
	hover.bg_color = Color("346458")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	parent.add_child(button)
	return button
