class_name GameHud
extends CanvasLayer

signal pause_requested
signal reset_requested
signal profile_requested

const CREAM := Color("fff0d4")
const MINT := Color("9ce8c9")
const BODY_FONT: Font = preload("res://assets/fonts/barlow.ttf")
const TITLE_FONT: Font = preload("res://assets/fonts/barlow-condensed.ttf")

var _speed: Label
var _unit: Label
var _parking: Label
var _mode: Label
var _speed_panel: VBoxContainer
var _prompt: Label
var _notice: Label
var _notice_tween: Tween
var _big: Label
var _hurt: ColorRect
var _stars: StarRow
var _vitals: VitalBars
var _radar: Radar
var _pause_overlay: ColorRect
var _profile_button: Button
var _fps_button: Button
var _fps_label: Label
var _fps_elapsed := 0.0
var _restart_error: Label
var _resume_button: Button
var _weapon: Label
var _crosshair: Label
var _target_marker: Label
var _route: Label
var _arrest: Label
var _district: Label
var _city_map: CityMap
var _pause_menu: Control
var _help: Label
var _map_button: Button
var _district_banner: Label
var _district_name := ""
var _district_tween: Tween
var _money: Label
var _records: Label
var _money_change: Label
var _money_tween: Tween


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_hurt = ColorRect.new()
	_hurt.color = Color(0.75, 0.05, 0.03, 0.0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hurt)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var brand := _label("PUERTO COBRE", 27, CREAM, TITLE_FONT)
	_place(brand, root, Vector2(24.0, 18.0), Vector2(340.0, 65.0))
	_district = _label("CENTRO", 16, MINT)
	_place(_district, root, Vector2(26.0, 52.0), Vector2(340.0, 76.0))
	_district_banner = _label("", 34, CREAM, TITLE_FONT)
	_district_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_district_banner.add_theme_constant_override("outline_size", 8)
	_district_banner.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.12, 0.8))
	root.add_child(_district_banner)
	_district_banner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_district_banner.offset_left = -520.0
	_district_banner.offset_right = -30.0
	_district_banner.offset_top = -200.0
	_district_banner.offset_bottom = -156.0
	_district_banner.modulate.a = 0.0
	_fps_label = _label("", 16, CREAM, TITLE_FONT)
	_place(_fps_label, root, Vector2(26.0, 93.0), Vector2(340.0, 119.0))
	_fps_label.hide()
	_route = _label("", 22, Color("ffd36c"), TITLE_FONT)
	_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_route, root, Vector2(345.0, 23.0), Vector2(935.0, 58.0))
	_arrest = _label("", 22, Color("ff997e"), TITLE_FONT)
	_arrest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_arrest, root, Vector2(345.0, 62.0), Vector2(935.0, 97.0))
	set_process(false)
	_stars = StarRow.new()
	_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_stars)
	_stars.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_stars.offset_left = -240.0
	_stars.offset_right = -24.0
	_stars.hide()
	_stars.offset_top = 100.0
	_stars.offset_bottom = 136.0
	_vitals = VitalBars.new()
	_vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_vitals)
	_vitals.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_vitals.offset_left = -202.0
	_vitals.offset_right = -26.0
	_vitals.offset_top = 28.0
	_vitals.offset_bottom = 68.0
	_weapon = _label("", 19, CREAM, TITLE_FONT)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_weapon)
	_weapon.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_weapon.offset_left = -300.0
	_weapon.offset_right = -26.0
	_weapon.offset_top = 71.0
	_weapon.offset_bottom = 99.0
	_money = _label("$0", 22, MINT, TITLE_FONT)
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_money)
	_money.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_money.offset_left = -300.0
	_money.offset_right = -26.0
	_money.offset_top = 138.0
	_money.offset_bottom = 166.0
	_money_change = _label("", 18, MINT, TITLE_FONT)
	_money_change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_money_change)
	_money_change.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_money_change.offset_left = -300.0
	_money_change.offset_right = -26.0
	_money_change.offset_top = 166.0
	_money_change.offset_bottom = 190.0
	_money_change.modulate.a = 0.0
	_crosshair = _label("+", 32, CREAM)
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -20.0
	_crosshair.offset_right = 20.0
	_crosshair.offset_top = -24.0
	_crosshair.offset_bottom = 24.0
	_crosshair.hide()
	_target_marker = _label("▼", 26, Color("f2ce69"))
	_target_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_target_marker)
	_target_marker.size = Vector2(32.0, 36.0)
	_target_marker.hide()
	_radar = Radar.new()
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_radar)
	_radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_radar.offset_left = 28.0
	_radar.offset_right = 180.0
	_radar.offset_top = -180.0
	_radar.offset_bottom = -28.0
	_speed_panel = VBoxContainer.new()
	root.add_child(_speed_panel)
	_speed_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_speed_panel.offset_left = -190.0
	_speed_panel.offset_top = -170.0
	_speed_panel.offset_right = -26.0
	_speed_panel.offset_bottom = -24.0
	_mode = _label("A PIE", 18, MINT, TITLE_FONT)
	_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_panel.add_child(_mode)
	_speed = _label("0", 76, CREAM, TITLE_FONT)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_panel.add_child(_speed)
	_unit = _label("KM/H", 14, CREAM)
	_unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_panel.add_child(_unit)
	_parking = _label("", 22, MINT, TITLE_FONT)
	_parking.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_parking)
	_parking.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_parking.offset_left = -300.0
	_parking.offset_right = -26.0
	_parking.offset_top = -210.0
	_parking.offset_bottom = -176.0
	_prompt = _label("", 21, CREAM, TITLE_FONT)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -260.0
	_prompt.offset_right = 260.0
	_prompt.offset_top = -76.0
	_prompt.offset_bottom = -38.0
	_notice = _label("", 24, MINT, TITLE_FONT)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_notice)
	_notice.anchor_left = 0.5
	_notice.anchor_right = 0.5
	_notice.offset_left = -400.0
	_notice.offset_right = 400.0
	_notice.offset_top = 110.0
	_notice.offset_bottom = 150.0
	_big = _label("", 110, Color("e8c15a"), TITLE_FONT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.add_theme_constant_override("outline_size", 14)
	_big.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	root.add_child(_big)
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	menu.add_theme_constant_override("separation", 14)
	menu.custom_minimum_size = Vector2(460.0, 0.0)
	center.add_child(menu)
	var title := _label("CIUDAD EN PAUSA", 52, CREAM, TITLE_FONT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(title)
	var help := _label("\n".join([
		"A PIE     Flechas  Mover   ·   Shift derecho  Paso lento   ·   A  Saltar",
		"Mantén Z para correr o pulsa Z varias veces para ahorrar energía",
		"1  Puños   ·   Mantén X para combinar golpes   ·   Z + flechas + X  Golpear corriendo",
		"F  Golpe rápido   ·   W  Fijar   ·   Num 4 / 6  Cambiar arma u objetivo",
		"2–5  Equipar   ·   X  Disparar   ·   W + Num 2  Mira libre   ·   A / Z  Zoom al apuntar",
		"",
		"COCHE     S  Subir o bajar   ·   S en marcha para saltar",
		"Flechas  Girar   ·   Z  Acelerar   ·   A  Frenar o retroceder   ·   W  Freno de mano",
		"Num 2  Claxon o sirena   ·   Num 4 / 6  Radio   ·   Num 8  Entrega (taxi en el taxi, vigilante en patrulla; cancela la carrera)",
		"",
		"Q + flechas  Mirar   ·   Q  Centrar   ·   C  Distancia   ·   V  Ver atrás   ·   R  Recuperar",
		"Espacio / Esc  Pausa   ·   Z / Enter  Confirmar",
	]), 18, CREAM)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(help)
	_help = help
	_pause_menu = center
	_city_map = CityMap.new()
	_city_map.full = true
	_city_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_city_map.focus_mode = Control.FOCUS_ALL
	_city_map.hide()
	_pause_overlay.add_child(_city_map)
	_city_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_city_map.closed.connect(_toggle_map)
	_records = _label("", 17, MINT)
	_records.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(_records)
	_resume_button = _button("CONTINUAR", menu)
	_resume_button.pressed.connect(func() -> void: pause_requested.emit())
	_map_button = _button("VER MAPA", menu)
	_map_button.pressed.connect(_toggle_map)
	var video_row := HBoxContainer.new()
	video_row.add_theme_constant_override("separation", 10)
	menu.add_child(video_row)
	_profile_button = _button("F4    GRÁFICOS", video_row)
	_profile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_button.pressed.connect(func() -> void: profile_requested.emit())
	_fps_button = _button("F3    MOSTRAR FPS", video_row)
	_fps_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fps_button.pressed.connect(toggle_fps)
	var reset := _button("REINICIAR PARTIDA", menu)
	reset.pressed.connect(func() -> void: reset_requested.emit())
	_restart_error = _label("No se pudo reiniciar. Puedes continuar la partida actual", 17, CREAM)
	_restart_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_restart_error.hide()
	menu.add_child(_restart_error)
	_pause_overlay.hide()


func show_profile() -> void:
	_profile_button.text = "F4    " + Ajustes.PROFILE_NAMES[Ajustes.profile].to_upper()
	_fps_elapsed = 0.5


func toggle_fps() -> void:
	_fps_label.visible = not _fps_label.visible
	_fps_button.text = "F3    OCULTAR FPS" if _fps_label.visible else "F3    MOSTRAR FPS"
	_fps_elapsed = 0.5
	set_process(_fps_label.visible)


func _process(delta: float) -> void:
	_fps_elapsed += delta
	if _fps_elapsed >= 0.5:
		_fps_elapsed = 0.0
		var profile: String = Ajustes.PROFILE_NAMES[Ajustes.profile].to_upper()
		_fps_label.text = "%d FPS    /    %s" % [Engine.get_frames_per_second(), profile]


func update_status(driving: bool, speed_kmh: float, prompt: String, vehicle_title: String) -> void:
	var speed_text := str(roundi(speed_kmh))
	if _speed.text != speed_text:
		_speed.text = speed_text
	if _mode.text != vehicle_title:
		_mode.text = vehicle_title
	if _prompt.text != prompt:
		_prompt.text = prompt
	_speed_panel.visible = driving


func update_parking(reversing: bool, gap: float, gear: int) -> void:
	var unit_text := "KM/H"
	if reversing:
		unit_text = "REVERSA    KM/H"
	elif gear > 0:
		unit_text = "D%d    KM/H" % gear
	if _unit.text != unit_text:
		_unit.text = unit_text
	if not is_finite(gap):
		_parking.hide()
		return
	var distance := "ALTO" if gap < 0.3 else "%.1f m" % gap
	var warning := "ATRÁS    " + distance
	if _parking.text != warning:
		_parking.text = warning
		_parking.add_theme_color_override("font_color", Color("ff7968") if gap < 0.7 else Color("ffce78") if gap < 1.6 else MINT)
	_parking.show()


func update_vitals(health: float, max_health: float, armor: float, max_armor: float, hurt: float) -> void:
	var health_ratio := health / maxf(1.0, max_health)
	var armor_ratio := armor / maxf(1.0, max_armor)
	if _vitals.health != health_ratio or _vitals.armor != armor_ratio:
		_vitals.health = health_ratio
		_vitals.armor = armor_ratio
		_vitals.queue_redraw()
	var hurt_alpha := clampf(hurt, 0.0, 0.35) * 0.9
	if _hurt.color.a != hurt_alpha:
		_hurt.color.a = hurt_alpha


func update_stamina(value: float, tired: bool, on_foot: bool) -> void:
	var ratio := value if on_foot else 1.0
	if _vitals.stamina != ratio or _vitals.tired != tired:
		_vitals.stamina = ratio
		_vitals.tired = tired
		_vitals.queue_redraw()


func show_route(status: String) -> void:
	if _route.text != status:
		_route.text = status


func update_arrest(ratio: float) -> void:
	var warning := "ARRESTO   %d%%" % roundi(ratio * 100.0) if ratio > 0.0 else ""
	if _arrest.text != warning:
		_arrest.text = warning


func update_wanted(stars: int, flashing: bool) -> void:
	_stars.visible = stars > 0
	if _stars.stars != stars or _stars.flashing != flashing:
		_stars.stars = stars
		_stars.flashing = flashing
		_stars.queue_redraw()


func update_radar(center: Vector3, right_axis: Vector2, forward_axis: Vector2, heading: Vector2, blips: Array) -> void:
	if _radar.center_position.x != center.x or _radar.center_position.z != center.z or _radar.right_axis != right_axis or _radar.forward_axis != forward_axis or _radar.heading != heading or _radar.blips != blips:
		_radar.center_position = center
		_radar.right_axis = right_axis
		_radar.forward_axis = forward_axis
		_radar.heading = heading
		_radar.blips = blips
		_radar.queue_redraw()


# Muestra el barrio en la esquina y lo anuncia unos segundos al cambiar
## Sospechoso del vigilante: rombo rojo con borde oscuro
static func draw_suspect(canvas: CanvasItem, spot: Vector2) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([spot + Vector2(0, -9), spot + Vector2(9, 0), spot + Vector2(0, 9), spot + Vector2(-9, 0)]), Color("243136"))
	canvas.draw_colored_polygon(PackedVector2Array([spot + Vector2(0, -6.5), spot + Vector2(6.5, 0), spot + Vector2(0, 6.5), spot + Vector2(-6.5, 0)]), Color("ff4d3d"))


## Armería en el radar y el mapa: cuadro verde con una mira
static func draw_shop(canvas: CanvasItem, spot: Vector2) -> void:
	canvas.draw_rect(Rect2(spot - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color("243136"))
	canvas.draw_rect(Rect2(spot - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Color("1f7a6a"))
	canvas.draw_arc(spot, 3.2, 0.0, TAU, 12, Color("f4ead6"), 1.4)
	canvas.draw_line(spot - Vector2(5.0, 0.0), spot + Vector2(5.0, 0.0), Color("f4ead6"), 1.2)
	canvas.draw_line(spot - Vector2(0.0, 5.0), spot + Vector2(0.0, 5.0), Color("f4ead6"), 1.2)


## Círculo con H para el helicóptero pilotable en el radar y el mapa
static func draw_helipad(canvas: CanvasItem, spot: Vector2) -> void:
	canvas.draw_circle(spot, 7.5, Color("243136"))
	canvas.draw_circle(spot, 5.8, Color("f2c230"))
	var ink := Color("243136")
	canvas.draw_line(spot + Vector2(-2.4, -3.4), spot + Vector2(-2.4, 3.4), ink, 1.6)
	canvas.draw_line(spot + Vector2(2.4, -3.4), spot + Vector2(2.4, 3.4), ink, 1.6)
	canvas.draw_line(spot + Vector2(-2.4, 0.0), spot + Vector2(2.4, 0.0), ink, 1.6)


## Bandera a cuadros para la salida de la carrera en el radar y el mapa
static func draw_flag(canvas: CanvasItem, spot: Vector2) -> void:
	canvas.draw_rect(Rect2(spot - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color("243136"))
	for row in 2:
		for column in 2:
			var light := (row + column) % 2 == 0
			canvas.draw_rect(Rect2(spot - Vector2(5.0, 5.0) + Vector2(column * 5.0, row * 5.0), Vector2(5.0, 5.0)), Color("f4ead6") if light else Color("1c2326"))


func update_money(money: int, delta: int) -> void:
	_money.text = "$" + _thousands(money)
	if delta == 0:
		return
	_money_change.text = ("+$" if delta > 0 else "-$") + _thousands(absi(delta))
	_money_change.add_theme_color_override("font_color", MINT if delta > 0 else Color("ff8a7a"))
	if _money_tween != null:
		_money_tween.kill()
	_money_change.modulate.a = 1.0
	_money_tween = create_tween()
	_money_tween.tween_interval(2.2)
	_money_tween.tween_property(_money_change, "modulate:a", 0.0, 0.8)


func _thousands(value: int) -> String:
	var digits := str(value)
	var grouped := ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return digits + grouped


func update_district(district: String) -> void:
	if district == _district_name:
		return
	var first := _district_name == ""
	_district_name = district
	_district.text = district
	if first:
		return
	_district_banner.text = district
	if _district_tween:
		_district_tween.kill()
	_district_tween = create_tween()
	_district_tween.tween_property(_district_banner, "modulate:a", 1.0, 0.35)
	_district_tween.tween_interval(2.4)
	_district_tween.tween_property(_district_banner, "modulate:a", 0.0, 0.8)


func show_big_message(text: String) -> void:
	if _big.text != text:
		_big.text = text


func show_notice(text: String, duration: float) -> void:
	if _notice_tween:
		_notice_tween.kill()
	_notice.text = text
	_notice.modulate.a = 1.0
	_notice_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	var fade := minf(0.8, duration)
	_notice_tween.tween_interval(duration - fade)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, fade)


func show_restart_error() -> void:
	_restart_error.show()


func show_pause(paused: bool) -> void:
	_restart_error.hide()
	_pause_overlay.visible = paused
	if paused:
		_city_map.player = _radar.center_position
		_city_map.heading = _radar.heading
		_city_map.blips = _radar.blips
		_city_map.queue_redraw()
		_records.text = _records_text()
		# Al pausar se abre el mapa, como en los juegos de mundo abierto; Z lleva al menú
		_show_map(true)


func _records_text() -> String:
	var record := ConfigFile.new()
	if record.load("user://puerto_cobre_record.cfg") != OK:
		return ""
	var parts: Array[String] = []
	var level := int(record.get_value("entregas", "mejor_nivel", 0))
	if level > 0:
		parts.append("Entregas: ruta %d" % level)
	var shift := int(record.get_value("taxi", "mejor_turno", 0))
	if shift > 0:
		parts.append("Taxi: $%s en un turno" % _thousands(shift))
	var jump := float(record.get_value("saltos", "mejor_distancia", 0.0))
	if jump > 0.0:
		parts.append("Salto: %d m" % roundi(jump))
	var race := float(record.get_value("carrera", "mejor_tiempo", 0.0))
	if race > 0.0:
		parts.append("Carrera: %d:%04.1f" % [floori(race) / 60, fmod(race, 60.0)])
	var vigilante := int(record.get_value("vigilante", "mejor_nivel", 0))
	if vigilante > 0:
		parts.append("Vigilante: nivel %d" % vigilante)
	return "" if parts.is_empty() else "RÉCORDS   ·   " + "   ·   ".join(parts)


## El mapa ocupa toda la pantalla; Z o Retroceso regresa al menú de pausa
func _toggle_map() -> void:
	_show_map(not _city_map.visible)


func _show_map(open: bool) -> void:
	_city_map.visible = open
	_pause_menu.visible = not open
	if open:
		_city_map.open_at(_radar.center_position)
		_city_map.grab_focus()
	else:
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


func update_weapon(inventory: WeaponInventory, camera: Camera3D) -> void:
	var equipped := inventory.active_weapon()
	if equipped == "punos":
		_weapon.text = "PUÑOS    ·    %d / 3" % inventory.combo_step if inventory.punch_progress >= 0.0 else "PUÑOS    ·    X  GOLPEAR"
	else:
		_weapon.text = String(WeaponInventory.TITLES[equipped]) + "  " + inventory.ammo_text()
	var enabled := not inventory.player.is_dead and not inventory.player.controls_locked
	_crosshair.visible = enabled and inventory.zoom_enabled() and not is_instance_valid(inventory.auto_target)
	_target_marker.hide()
	if enabled and is_instance_valid(inventory.auto_target):
		var point := inventory.target_point(inventory.auto_target) + Vector3.UP * 1.0
		if not camera.is_position_behind(point):
			var screen := camera.unproject_position(point)
			_target_marker.visible = camera.get_viewport().get_visible_rect().has_point(screen)
			_target_marker.position = screen - Vector2(16.0, 36.0)
			_target_marker.text = "◎" if inventory.targeting else "▼"
			_target_marker.add_theme_color_override("font_color", MINT if inventory.targeting else Color("f2ce69"))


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


class StarRow extends Control:
	var stars: int = 0
	var flashing: bool = false
	var _time: float = 0.0

	func _process(delta: float) -> void:
		var was_lit := fmod(_time, 0.6) < 0.38
		_time += delta
		if flashing and stars > 0 and was_lit != (fmod(_time, 0.6) < 0.38):
			queue_redraw()

	func _draw() -> void:
		var radius := minf(size.y * 0.5, size.x / 13.8)
		var spacing := radius * 2.3
		for index in range(6):
			var center := Vector2(size.x - radius - float(5 - index) * spacing, size.y * 0.5)
			var points := PackedVector2Array()
			for corner in range(10):
				var reach := radius if corner % 2 == 0 else radius * 0.45
				var angle := -PI * 0.5 + float(corner) * PI / 5.0
				points.append(center + Vector2(cos(angle), sin(angle)) * reach)
			var lit := index < stars and (not flashing or fmod(_time, 0.6) < 0.38)
			draw_colored_polygon(points, Color("f1d36b") if lit else Color(0.05, 0.1, 0.12, 0.5))
			var outline := points.duplicate()
			outline.append(points[0])
			draw_polyline(outline, Color(0.1, 0.12, 0.12, 0.9) if lit else Color(0.95, 0.9, 0.8, 0.35), 2.0, true)


class VitalBars extends Control:
	var health: float = 1.0
	var armor: float = 0.0
	var stamina := 1.0
	var tired := false

	func _draw() -> void:
		_bar(Rect2(0.0, 0.0, size.x, 12.0), health, Color("e25b4d"))
		_bar(Rect2(0.0, 19.0, size.x, 9.0), armor, Color("6fa8dc"))
		if stamina < 1.0:
			_bar(Rect2(0.0, 34.0, size.x, 6.0), stamina, Color("ff997e") if tired else MINT)

	func _bar(rect: Rect2, ratio: float, color: Color) -> void:
		draw_rect(rect.grow(2.0), Color(0.05, 0.1, 0.12, 0.8))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)


class Radar extends Control:
	const RANGE := 92.0
	var center_position: Vector3 = Vector3.ZERO
	var right_axis: Vector2 = Vector2.RIGHT
	var forward_axis: Vector2 = Vector2(0.0, -1.0)
	var heading: Vector2 = Vector2(0.0, -1.0)
	var blips: Array = []
	var _time: float = 0.0

	func _process(delta: float) -> void:
		var previous_time := _time
		_time += delta
		for blip: Dictionary in blips:
			if blip["kind"] == "car":
				var phase := float(blip.get("phase", 0.0))
				if (fmod(previous_time + phase, 0.5) < 0.25) != (fmod(_time + phase, 0.5) < 0.25):
					queue_redraw()
					break

	func _to_screen(world: Vector3, scale_factor: float) -> Vector2:
		var relative := Vector2(world.x - center_position.x, world.z - center_position.z)
		return Vector2(relative.dot(right_axis), -relative.dot(forward_axis)) * scale_factor

	func _clip(a: Vector2, b: Vector2, radius: float) -> PackedVector2Array:
		var d := b - a
		var qa := d.dot(d)
		var qb := 2.0 * a.dot(d)
		var qc := a.dot(a) - radius * radius
		var disc := qb * qb - 4.0 * qa * qc
		if qa < 0.0001 or disc <= 0.0:
			return PackedVector2Array()
		var root := sqrt(disc)
		var t0 := maxf(0.0, (-qb - root) / (2.0 * qa))
		var t1 := minf(1.0, (-qb + root) / (2.0 * qa))
		if t0 >= t1:
			return PackedVector2Array()
		return PackedVector2Array([a + d * t0, a + d * t1])

	func _draw() -> void:
		var radius := size.x * 0.5
		var middle := size * 0.5
		var scale_factor := radius / RANGE
		draw_circle(middle, radius, Color(0.05, 0.12, 0.15, 0.82))
		var center := Vector2(center_position.x, center_position.z)
		var edges := StreetPlan.nearby(center, RANGE)
		var widths := StreetPlan.nearby_widths(center, RANGE)
		for index in edges.size():
			var edge := edges[index]
			var a := Vector3(edge.x, 0.0, edge.y)
			var b := Vector3(edge.z, 0.0, edge.w)
			var clipped := _clip(_to_screen(a, scale_factor), _to_screen(b, scale_factor), radius - 3.0)
			if clipped.size() == 2:
				# Callejones y calles angostas se ven más delgados que las avenidas
				draw_line(middle + clipped[0], middle + clipped[1], Color(0.42, 0.5, 0.52), maxf(2.0, widths[index] * 2.0 * scale_factor), true)
		for blip: Dictionary in blips:
			var spot := _to_screen(blip["position"], scale_factor)
			if spot.length() > radius - 7.0:
				if blip["kind"] not in ["car", "officer", "heli", "delivery"] and not blip.get("edge", false):
					continue
				spot = spot.normalized() * (radius - 7.0)
			spot += middle
			match String(blip["kind"]):
				"delivery":
					draw_circle(spot, 7.0, Color("243136"))
					draw_circle(spot, 5.0, Color("ffd36c"))
				"race":
					GameHud.draw_flag(self, spot)
				"helipad":
					GameHud.draw_helipad(self, spot)
				"shop":
					GameHud.draw_shop(self, spot)
				"suspect":
					GameHud.draw_suspect(self, spot)
				"paint":
					draw_rect(Rect2(spot - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color("243136"))
					draw_rect(Rect2(spot - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Color("e05aa8"))
					draw_rect(Rect2(spot - Vector2(2.0, 5.0), Vector2(4.0, 10.0)), Color("fff0d4"))
				"car":
					var red := fmod(_time + float(blip.get("phase", 0.0)), 0.5) < 0.25
					draw_circle(spot, 5.0, Color(0.95, 0.2, 0.15) if red else Color(0.25, 0.5, 1.0))
				"patrol":
					draw_circle(spot, 4.0, Color(0.25, 0.5, 1.0))
				"officer":
					draw_circle(spot, 3.0, Color(0.4, 0.62, 1.0))
				"heli":
					draw_rect(Rect2(spot - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), Color(0.95, 0.35, 0.2))
					draw_rect(Rect2(spot - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), Color(1.0, 1.0, 1.0, 0.8), false, 1.5)
				"vida":
					draw_rect(Rect2(spot - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.45, 0.9, 0.5))
				"blindaje":
					draw_rect(Rect2(spot - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.45, 0.7, 1.0))
				"subfusil", "escopeta", "rifle":
					draw_rect(Rect2(spot - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color("c48ce3"))
				"municion":
					draw_circle(spot, 4.0, Color("efc865"))
		var direction := Vector2(heading.dot(right_axis), -heading.dot(forward_axis)).normalized()
		if direction.length_squared() < 0.5:
			direction = Vector2(0.0, -1.0)
		var side := Vector2(-direction.y, direction.x)
		draw_colored_polygon(PackedVector2Array([middle + direction * 9.0, middle - direction * 6.0 + side * 6.0, middle - direction * 3.0, middle - direction * 6.0 - side * 6.0]), CREAM)
		draw_arc(middle, radius - 1.0, 0.0, TAU, 64, MINT, 2.0, true)


# Mapa de toda la ciudad en la pantalla de pausa, con el norte arriba
class CityMap extends Control:
	const LABELS := {"EL MALECÓN": Vector2(0.78, 0.5), "LA LOMA": Vector2(-0.78, 0.5), "LA ADUANA": Vector2(0.0, -0.72), "BARRIO COBRE": Vector2(0.0, 0.72), "CENTRO": Vector2(0.0, 0.0)}
	const RAMPS := preload("res://scripts/stunt_ramps.gd")
	const LEGEND := [["paint", "Taller de pintura"], ["shop", "Armería Cobre"], ["race", "Salida de carrera"], ["helipad", "Helicóptero"], ["ramp", "Rampa de salto"], ["delivery", "Destino"], ["suspect", "Sospechoso"], ["me", "Tú"]]
	var player := Vector3.ZERO
	var heading := Vector2(0.0, -1.0)
	var blips: Array = []
	## Mapa de pausa a pantalla completa: se acerca con la rueda o +/-, se mueve arrastrando o
	## con las flechas y C lo vuelve a centrar en ti. zoom 1 muestra las dos islas completas.
	var full := false
	var zoom := 1.0
	var focus := Vector2.ZERO
	var _dragging := false
	signal closed

	func open_at(where: Vector3) -> void:
		zoom = 2.4
		focus = Vector2(where.x, where.z)
		_clamp_focus()
		queue_redraw()

	func _world() -> Rect2:
		var limit := CityGrid.half_extent() + CityGrid.PITCH * 0.5
		var world := Rect2(-limit, -limit, limit * 2.0, limit * 2.0)
		if Isla.enabled:
			world = world.merge(Rect2(Isla.BOUNDS.position.x + 340.0, -limit, Isla.BOUNDS.end.x - 1.0 - Isla.BOUNDS.position.x - 340.0, limit * 2.0))
		if Volcan.enabled:
			world = world.merge(Volcan.AREA.grow(30.0))
		return world

	func _fit() -> float:
		var world := _world()
		# A pantalla completa el mapa cabe entre las dos franjas de la clave
		var room := Vector2(size.x - 492.0, size.y - 70.0) if full else size
		return minf(room.x / world.size.x, room.y / world.size.y)

	func _clamp_focus() -> void:
		# El mapa no se sale de la vista: de lejos queda centrado, de cerca llega hasta la orilla
		var world := _world()
		var half := Vector2(size.x - 492.0, size.y - 70.0) * 0.5 / (_fit() * zoom)
		for axis in 2:
			var low := world.position[axis] + half[axis]
			var high := world.end[axis] - half[axis]
			focus[axis] = (low + high) * 0.5 if low > high else clampf(focus[axis], low, high)

	func _zoom_at(factor: float, screen: Vector2) -> void:
		var before := _to_world(screen)
		zoom = clampf(zoom * factor, 1.0, 10.0)
		var after := _to_world(screen)
		focus += before - after
		_clamp_focus()
		queue_redraw()

	func _to_world(screen: Vector2) -> Vector2:
		return focus + (screen - size * 0.5) / (_fit() * zoom)

	func _gui_input(event: InputEvent) -> void:
		if not full:
			return
		if event is InputEventMouseButton:
			var button := event as InputEventMouseButton
			if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom_at(1.18, button.position)
			elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_at(1.0 / 1.18, button.position)
			elif button.button_index == MOUSE_BUTTON_LEFT:
				_dragging = button.pressed
			accept_event()
		elif event is InputEventMouseMotion and _dragging:
			focus -= (event as InputEventMouseMotion).relative / (_fit() * zoom)
			_clamp_focus()
			queue_redraw()
			accept_event()

	func _unhandled_key_input(event: InputEvent) -> void:
		if not full or not is_visible_in_tree():
			return
		var key := event as InputEventKey
		if key == null or not key.pressed:
			return
		match key.physical_keycode:
			KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP, KEY_E:
				_zoom_at(1.3, size * 0.5)
			KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN, KEY_Q:
				_zoom_at(1.0 / 1.3, size * 0.5)
			KEY_C:
				focus = Vector2(player.x, player.z)
				_clamp_focus()
				queue_redraw()
			KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z, KEY_M:
				closed.emit()
			_:
				return
		get_viewport().set_input_as_handled()

	func _process(delta: float) -> void:
		if not full or not is_visible_in_tree():
			return
		var move := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
		if move != Vector2.ZERO:
			focus += move.normalized() * 520.0 * delta / zoom
			_clamp_focus()
			queue_redraw()

	func _draw_ramp(spot: Vector2, out: Vector2) -> void:
		var along := out.normalized()
		var across := Vector2(-along.y, along.x)
		draw_colored_polygon(PackedVector2Array([spot + along * 9.0, spot - along * 7.0 + across * 8.0, spot - along * 7.0 - across * 8.0]), Color("243136"))
		draw_colored_polygon(PackedVector2Array([spot + along * 6.0, spot - along * 5.0 + across * 5.5, spot - along * 5.0 - across * 5.5]), Color("f2c230"))

	func _draw_icon(kind: String, spot: Vector2) -> void:
		match kind:
			"paint":
				draw_rect(Rect2(spot - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color("243136"))
				draw_rect(Rect2(spot - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Color("e05aa8"))
			"shop":
				GameHud.draw_shop(self, spot)
			"race":
				GameHud.draw_flag(self, spot)
			"helipad":
				GameHud.draw_helipad(self, spot)
			"ramp":
				_draw_ramp(spot, Vector2(0.0, -1.0))
			"delivery":
				draw_circle(spot, 7.0, Color("243136"))
				draw_circle(spot, 5.0, Color("ffd36c"))
			"suspect":
				GameHud.draw_suspect(self, spot)
			"me":
				draw_colored_polygon(PackedVector2Array([spot + Vector2(0.0, -11.0), spot + Vector2(7.0, 7.0), spot + Vector2(0.0, 3.0), spot + Vector2(-7.0, 7.0)]), GameHud.CREAM)

	## Los números siguen el orden de la guía. La clave ocupa ambos márgenes.
	func _places(to_map: Callable, origin: Vector2, font: Font) -> void:
		var places := {}
		var tower := get_tree().get_first_node_in_group("torre_cobre") as Node3D
		if tower != null:
			var pad := tower.global_position + MegaTower.PAD_OFFSET
			places["Torre Cobre · H"] = Vector2(pad.x, pad.z)
		if StreetPlan.COAST in StreetPlan.active:
			places["Gran Noria"] = StreetLayouts.WHEEL
			places["Casino Imperial"] = StreetLayouts.CASINO
		if StreetPlan.CERRO in StreetPlan.active:
			var low := StreetLayouts.CABLE_LOW
			var high := StreetLayouts.CABLE_HIGH
			places["Teleférico"] = low
			draw_line(to_map.call(low.x, low.y), to_map.call(high.x, high.y), Color("ffbc66"), 2.0, true)
			draw_circle(to_map.call(high.x, high.y), 3.4, Color("ffbc66"))
		if CityGrid.half_extent() > StreetLayouts.MALL.x:
			places["Galerías Cobre"] = StreetLayouts.MALL
		if StreetPlan.FABRIL in StreetPlan.active:
			places["Puente del Pacífico"] = StreetLayouts.dren_axis(Vector2(StreetLayouts.BRIDGE_X, -290))
		if StreetPlan.CERRO in StreetPlan.active:
			places["Cristo del Puerto"] = StreetLayouts.CHRIST
		if StreetPlan.FABRIL in StreetPlan.active:
			places["Refinería Norte"] = StreetLayouts.REFINERY
		if StreetPlan.COAST in StreetPlan.active:
			places["Crucero Reina del Cobre"] = StreetLayouts.CRUISE
		if Isla.enabled:
			places["Plaza del Estrecho"] = Vector2(890.0, -26.0)
			places["Observatorio del Mirador"] = Isla.SUMMIT
			places["Faro de Isla Plata"] = Isla.LIGHTHOUSE
		for title: String in Volcan.places():
			places[title] = Volcan.places()[title]
		for site: Vector2 in StreetLayouts.SIGHTS:
			if maxf(absf(site.x), absf(site.y)) < CityGrid.half_extent() and StreetPlan.zone(site) == StreetPlan.GRID:
				places[StreetLayouts.SIGHTS[site]] = site
		var number := 0
		for title: String in places:
			number += 1
			var p: Vector2 = places[title]
			var spot: Vector2 = to_map.call(p.x, p.y)
			if origin.x >= 120.0:
				var row := Vector2(14, origin.y + 16 + LEGEND.size() * 22 + (number - 1) * 22)
				if number > 5:
					row = Vector2(size.x - origin.x + 19, origin.y + 16 + (number - 6) * 22)
				_place_number(row, number, font)
				draw_string(font, row + Vector2(14, 5), title, HORIZONTAL_ALIGNMENT_LEFT, origin.x - 30.0, 14, GameHud.CREAM)
			_place_number(spot, number, font)

	## Isla Brasa en el mapa: costa, coladas de lava, cafetales y la cima, con curvas de nivel
	func _draw_volcano(to_map: Callable) -> void:
		var shore := PackedVector2Array()
		for at in Volcan.outline():
			shore.append(to_map.call(at.x, at.y))
		draw_colored_polygon(shore, Color(Volcan.MAP_COLOR))
		# Coladas de lava, más anchas cuanto más cerca del mar
		var scale_px := (to_map.call(1.0, 0.0) as Vector2).x - (to_map.call(0.0, 0.0) as Vector2).x
		for flow in Volcan.flows():
			var total := 0.0
			for i in range(1, flow.size()):
				total += flow[i - 1].distance_to(flow[i])
			var walked := 0.0
			for i in range(1, flow.size()):
				var piece := flow[i - 1].distance_to(flow[i])
				var pieces := ceili(piece / 12.0)
				for k in pieces:
					var from := flow[i - 1].lerp(flow[i], float(k) / pieces)
					var to := flow[i - 1].lerp(flow[i], float(k + 1) / pieces)
					# Solo sobre tierra: en el mapa la colada termina en la costa
					if Volcan.shore(to) < 0.0:
						continue
					var t := (walked + piece * (k + 1) / pieces) / total
					var width := lerpf(Volcan.FLOW_HALF.x, Volcan.FLOW_HALF.y, t * t) * 1.25 * scale_px
					var a: Vector2 = to_map.call(from.x, from.y)
					var b: Vector2 = to_map.call(to.x, to.y)
					draw_line(a, b, Color("231d1b"), maxf(2.0, width), true)
					draw_circle(b, maxf(1.0, width * 0.5), Color("231d1b"))
				walked += piece
		for level: float in [30.0, 70.0, 110.0, 150.0]:
			var line := PackedVector2Array()
			for i in 73:
				var dir := Vector2.from_angle(TAU * i / 72.0)
				var lo := Volcan.RIM_R + 4.0
				var hi := 700.0
				for _step in 14:
					var mid := (lo + hi) * 0.5
					if Volcan.cone(Volcan.VENT + dir * mid, false) + Volcan.PLAIN > level:
						lo = mid
					else:
						hi = mid
				line.append(to_map.call(Volcan.VENT.x + dir.x * lo, Volcan.VENT.y + dir.y * lo))
			draw_polyline(line, Color(0.78, 0.66, 0.5, 0.35), 1.0, true)
		var crater := PackedVector2Array()
		for i in 25:
			var at := Volcan.VENT + Vector2.from_angle(TAU * i / 24.0) * Volcan.RIM_R
			crater.append(to_map.call(at.x, at.y))
		draw_colored_polygon(crater, Color("2d2522"))
		draw_polyline(crater, Color("b9653f"), 2.0, true)

	func _place_number(spot: Vector2, number: int, font: Font) -> void:
		draw_circle(spot, 8.5, Color("142c35"))
		draw_circle(spot, 7.0, Color("ffbc66"))
		draw_string(font, spot + Vector2(-7, 4), str(number), HORIZONTAL_ALIGNMENT_CENTER, 14, 11 if number >= 10 else 12, Color("142c35"))

	func _draw_legend(origin: Vector2, font: Font) -> void:
		if origin.x < 120.0:
			return
		var row := 22.0
		var top := origin.y + 8.0
		for i in LEGEND.size():
			var item: Array = LEGEND[i]
			var spot := Vector2(14.0, top + i * row + 8.0)
			_draw_icon(String(item[0]), spot)
			draw_string(font, spot + Vector2(14.0, 5.0), String(item[1]), HORIZONTAL_ALIGNMENT_LEFT, origin.x - 32.0, 14, GameHud.CREAM)

	func _draw() -> void:
		var limit := CityGrid.half_extent() + CityGrid.PITCH * 0.5
		# Con Isla Plata el mapa se alarga hacia el oriente para mostrar el estrecho y la isla
		var world := _world()
		var scale_factor := _fit()
		var origin := Vector2((size.x - world.size.x * scale_factor) * 0.5, (size.y - world.size.y * scale_factor) * 0.5)
		# La clave va a los lados del mapa; a pantalla completa, en dos franjas fijas
		var key_origin := origin
		if full:
			scale_factor *= zoom
			origin = size * 0.5 - (focus + Vector2(limit, limit)) * scale_factor
			key_origin = Vector2(250.0, 76.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.24, 0.3))
		var side := limit * 2.0 * scale_factor
		var to_map := func(x: float, z: float) -> Vector2: return origin + Vector2(x + limit, z + limit) * scale_factor
		if Isla.enabled:
			draw_rect(Rect2(origin, world.size * scale_factor), Color(0.13, 0.3, 0.36, 0.95))
			var coast := PackedVector2Array()
			for at in Isla.outline():
				coast.append(to_map.call(at.x, at.y))
			draw_colored_polygon(coast, Color(0.36, 0.42, 0.4, 0.95))
		if Volcan.enabled:
			var shore := PackedVector2Array()
			for at in Volcan.outline():
				shore.append(to_map.call(at.x, at.y))
			draw_colored_polygon(shore, Color(0.36, 0.42, 0.4, 0.95))
		draw_rect(Rect2(origin, Vector2(side, side)), Color(0.42, 0.5, 0.52, 0.95))
		var block := CityGrid.BLOCK_SIZE * scale_factor
		for center: Vector2 in CityGrid.block_centers():
			var color := Color("4d6d47") if CityGrid.is_park(center) else Color("1d3238")
			if CityGrid.special_kind(center) != "":
				color = Color("6b5a3e")
			draw_rect(Rect2(to_map.call(center.x, center.y) - Vector2(block, block) * 0.5, Vector2(block, block)), color)
		for id in StreetPlan.active:
			var bounds: Rect2 = StreetPlan.area(id)
			var corner: Vector2 = to_map.call(bounds.position.x, bounds.position.y)
			if id == Volcan.ZONE:
				_draw_volcano(to_map)
				continue
			if id >= Isla.DISTRITO:
				# Los barrios de la isla se recortan con la costa
				var rect := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)])
				for piece in Geometry2D.intersect_polygons(rect, Isla.outline()):
					var shape := PackedVector2Array()
					for at in piece:
						shape.append(to_map.call(at.x, at.y))
					draw_colored_polygon(shape, StreetPlan.area_color(id))
				continue
			draw_rect(Rect2(corner, bounds.size * scale_factor), StreetPlan.area_color(id))
		for index in StreetPlan.segments.size():
			var edge := StreetPlan.segments[index]
			var a: Vector2 = to_map.call(edge.x, edge.y)
			var b: Vector2 = to_map.call(edge.z, edge.w)
			var half := StreetPlan.half_widths[index]
			var tone := Color("5b6d70") if StreetPlan.flags[index] & StreetPlan.SUNKEN else Color("76898b")
			if StreetPlan.flags[index] & StreetPlan.DECK:
				tone = Color("a3b2a8")
			draw_line(a, b, tone, maxf(1.5, half * 2.0 * scale_factor), true)
			draw_circle(a, maxf(0.75, half * scale_factor), tone)
		var flights: Array = StreetPlan.stairs.duplicate()
		if Isla.enabled:
			flights.append_array(Isla.stairs)
		for flight: Array in flights:
			var from: Vector2 = flight[0]
			var to: Vector2 = flight[1]
			draw_dashed_line(to_map.call(from.x, from.y), to_map.call(to.x, to.y), Color("c9b48f"), 1.5, 3.0)
		var font: Font = GameHud.TITLE_FONT
		if Isla.enabled:
			for row: float in Isla.BRIDGE_ROWS:
				var start: Vector2 = to_map.call(Isla.BRIDGE_START.x, row)
				var end: Vector2 = to_map.call(Isla.BRIDGE_END.x, row)
				draw_line(start, end, Color("ffc66e"), 2.5, true)
				var label := Isla.bridge_name(row)
				var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
				var pos := (start + end) * 0.5 - Vector2(w * 0.5, 5)
				draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color("182827"))
				draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffdc98"))
		for name: String in Volcan.labels():
			var spot: Vector2 = Volcan.labels()[name]
			var at: Vector2 = to_map.call(spot.x, spot.y)
			var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string_outline(font, at + Vector2(-w * 0.5, 4.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("182827"))
			draw_string(font, at + Vector2(-w * 0.5, 4.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GameHud.CREAM)
		for id in StreetPlan.active:
			if id == Volcan.ZONE:
				continue
			var bounds: Rect2 = StreetPlan.area(id)
			var label: String = StreetPlan.area_name(id)
			var center := bounds.get_center()
			var at: Vector2 = to_map.call(center.x, center.y)
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var pos := at + Vector2(-w * 0.5, 4.0)
			draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("182827"))
			draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GameHud.CREAM)
		var labels := LABELS
		if StreetPlan.active.size() == 5:
			labels = {"LA LOMA": Vector2(-0.82, 0.6), "EL MALECÓN": Vector2(0.89, 0.65),
				"LA ADUANA": Vector2(0,-1.1), "BARRIO COBRE": Vector2(0.62,0.9), "CENTRO": Vector2(0.16,0.15)}
		elif StreetPlan.active.size() >= 10:
			# Los barrios con trazo propio ya llevan su nombre; solo se rotula la cuadrícula que queda
			labels = {"EL MALECÓN": Vector2(0.52, 0.86), "LA ADUANA": Vector2(-0.45, -1.12),
				"CENTRO": Vector2(-0.02, 0.18)}
		for name: String in labels:
			var where: Vector2 = labels[name]
			var at: Vector2 = origin + Vector2(side, side) * 0.5 + where * side * 0.36
			var width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string_outline(font, at - Vector2(width * 0.5, -5.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0.05, 0.1, 0.12, 0.9))
			draw_string(font, at - Vector2(width * 0.5, -5.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GameHud.MINT)
		for blip: Dictionary in blips:
			var place: Vector3 = blip["position"]
			var spot: Vector2 = to_map.call(place.x, place.z)
			match String(blip["kind"]):
				"delivery":
					draw_circle(spot, 7.0, Color("243136"))
					draw_circle(spot, 5.0, Color("ffd36c"))
				"race":
					GameHud.draw_flag(self, spot)
				"helipad":
					GameHud.draw_helipad(self, spot)
				"shop":
					GameHud.draw_shop(self, spot)
				"suspect":
					GameHud.draw_suspect(self, spot)
				"paint":
					draw_rect(Rect2(spot - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color("243136"))
					draw_rect(Rect2(spot - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Color("e05aa8"))
		if Ajustes.valor("mapa", "rampas"):
			for spot: Array in RAMPS.spots():
				var start: Vector3 = spot[0]
				var out: Vector3 = spot[1]
				_draw_ramp(to_map.call(start.x - out.x * 4.5, start.z - out.z * 4.5), Vector2(out.x, out.z))
		var direction := heading.normalized() if heading.length_squared() > 0.01 else Vector2(0.0, -1.0)
		var normal := Vector2(-direction.y, direction.x)
		var me: Vector2 = to_map.call(player.x, player.z)
		if full:
			# Las dos islas con su nombre grande, como en un mapa impreso
			var big: Dictionary = {"PUERTO COBRE": Vector2(0.0, -limit + 40.0)}
			if Isla.enabled:
				big["ISLA PLATA"] = Vector2(Isla.CENTER.x + 60.0, -330.0)
			if Volcan.enabled:
				big[Volcan.NAME] = Vector2(Volcan.CENTER.x, Volcan.AREA.end.y + 26.0)
			for name: String in big:
				var at: Vector2 = to_map.call(big[name].x, big[name].y)
				var size_px := int(clampf(14.0 * zoom, 18.0, 40.0))
				var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
				draw_string_outline(font, at - Vector2(w * 0.5, 0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 6, Color(0.05, 0.1, 0.12, 0.85))
				draw_string(font, at - Vector2(w * 0.5, 0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, GameHud.CREAM)
			# Tu posición con un halo para encontrarla rápido
			draw_circle(me, 18.0, Color(1.0, 0.86, 0.55, 0.22))
			draw_arc(me, 18.0, 0.0, TAU, 32, Color(1.0, 0.86, 0.55, 0.8), 2.0, true)
		draw_colored_polygon(PackedVector2Array([me + direction * 11.0, me - direction * 7.0 + normal * 7.0, me - direction * 3.0, me - direction * 7.0 - normal * 7.0]), GameHud.CREAM)
		if not full:
			draw_rect(Rect2(origin, world.size * scale_factor), GameHud.MINT, false, 2.0)
		else:
			draw_rect(Rect2(0, 0, 236, size.y), Color(0.035, 0.075, 0.1, 0.88))
			draw_rect(Rect2(size.x - 236, 0, 236, size.y), Color(0.035, 0.075, 0.1, 0.88))
			draw_string(font, Vector2(14, 44), "MAPA", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, GameHud.CREAM)
			var hint := "Rueda o + / -  acercar   ·   Arrastra o flechas  mover   ·   C  centrar en ti   ·   Z  menú   ·   Espacio  seguir"
			var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_rect(Rect2(Vector2(size.x * 0.5 - hw * 0.5 - 12, size.y - 36), Vector2(hw + 24, 26)), Color(0.035, 0.075, 0.1, 0.88))
			draw_string(font, Vector2(size.x * 0.5 - hw * 0.5, size.y - 17), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GameHud.CREAM)
		_draw_legend(key_origin, font)
		_places(to_map, key_origin, font)
