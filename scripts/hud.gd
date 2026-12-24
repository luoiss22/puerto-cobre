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
	# El mapa tapa toda la pantalla: mientras está abierto no hace falta dibujar la ciudad
	_city_map.visibility_changed.connect(func() -> void:
		if is_inside_tree():
			get_viewport().disable_3d = _city_map.is_visible_in_tree())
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


## Aire que queda bajo el agua; llena no se dibuja
func update_air(value: float) -> void:
	if _vitals.air != value:
		_vitals.air = value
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


## El relieve del mapa se calcula en un hilo mientras se juega
func prepare_map() -> void:
	_city_map.start_relief()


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
	var air := 1.0

	func _draw() -> void:
		_bar(Rect2(0.0, 0.0, size.x, 12.0), health, Color("e25b4d"))
		_bar(Rect2(0.0, 19.0, size.x, 9.0), armor, Color("6fa8dc"))
		# Bajo el agua el aire toma el lugar de la resistencia
		if stamina < 1.0 and air >= 1.0:
			_bar(Rect2(0.0, 34.0, size.x, 6.0), stamina, Color("ff997e") if tired else MINT)
		if air < 1.0:
			_bar(Rect2(0.0, 34.0, size.x, 6.0), air, Color("ff6b5e") if air < 0.25 else Color("8fe3ff"))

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
	## con las flechas y C lo vuelve a centrar en ti. zoom 1 muestra la bahía completa.
	var full := false
	var zoom := 1.0
	var focus := Vector2.ZERO
	var _dragging := false
	## Lo que no cambia al moverse (relieve, manzanas, calles) son miles de trazos. Se dibuja una sola
	## vez en dos hojas del mundo entero, una para ver de lejos y otra de cerca, y al recorrer el
	## mapa solo se mueve la imagen. Muy de cerca se agrega un recorte dibujado a la medida.
	const SHEET_PX := [1600.0, 4096.0]
	var _sheets: Array = []
	var _sheet_rect := Rect2()
	var _baking := false
	var _detail: SubViewport
	var _detail_rect := Rect2()
	var _detail_scale := 0.0
	## Solo en los dibujantes de hojas: el mapa del que cuelgan, qué parte del mundo y a qué escala
	var _owner_map: CityMap
	var _pen_rect := Rect2()
	var _pen_scale := 1.0
	var _names: Array = []
	var _names_zoom := 0.0
	var _ramps: Array = []
	var _pan := Vector2.ZERO
	## Píxeles por segundo al recorrerlo con las flechas o la palanca, recién empujadas y a fondo
	const PAN_START := 900.0
	const PAN_FULL := 2600.0
	signal closed

	func _ready() -> void:
		if _owner_map == null:
			clip_contents = true
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _new_pen(px: Vector2i, rect: Rect2, pixels_per_meter: float) -> SubViewport:
		var port := SubViewport.new()
		port.size = px
		port.disable_3d = true
		port.render_target_update_mode = SubViewport.UPDATE_ONCE
		var pen := CityMap.new()
		pen._owner_map = self
		pen._pen_rect = rect
		pen._pen_scale = pixels_per_meter
		pen.size = Vector2(px)
		port.add_child(pen)
		add_child(port)
		return port

	func _bake_sheets() -> void:
		if _baking:
			return
		_baking = true
		var made := []
		_sheet_rect = _world().grow(40.0)
		for side: float in SHEET_PX:
			var pixels_per_meter := side / maxf(_sheet_rect.size.x, _sheet_rect.size.y)
			var port := _new_pen(Vector2i((_sheet_rect.size * pixels_per_meter).ceil()), _sheet_rect, pixels_per_meter)
			port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var image := port.get_texture().get_image()
			port.queue_free()
			image.generate_mipmaps()
			made.append([ImageTexture.create_from_image(image), pixels_per_meter])
		_sheets = made
		_baking = false
		queue_redraw()

	## Más cerca que la hoja grande: un recorte con margen alrededor de la vista. Se repite solo cuando
	## la vista se sale de él
	func _refresh_detail() -> void:
		if _sheets.is_empty():
			return
		var pixels_per_meter := _fit() * zoom
		if pixels_per_meter < float(_sheets[-1][1]) * 1.2:
			return
		var view := _view()
		var seen := Rect2(_to_world(view.position), view.size / pixels_per_meter)
		if _detail != null and _detail_scale == pixels_per_meter and _detail_rect.encloses(seen.intersection(_sheet_rect)):
			return
		var px := Vector2i((view.size * 1.7).ceil())
		var center := seen.get_center() + _pan.limit_length(1.0) * seen.size * 0.28
		_detail_rect = Rect2(center - Vector2(px) * 0.5 / pixels_per_meter, Vector2(px) / pixels_per_meter)
		_detail_scale = pixels_per_meter
		if _detail == null:
			_detail = _new_pen(px, _detail_rect, pixels_per_meter)
		var pen := _detail.get_child(0) as CityMap
		_detail.size = px
		pen.size = Vector2(px)
		pen._pen_rect = _detail_rect
		pen._pen_scale = pixels_per_meter
		pen.queue_redraw()
		_detail.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()

	func open_at(where: Vector3) -> void:
		zoom = 2.4
		focus = Vector2(where.x, where.z)
		_place_offset = 0
		_show_brasa = Volcan.enabled and Volcan.AREA.has_point(focus)
		_clamp_focus()
		queue_redraw()

	func _world() -> Rect2:
		var limit := CityGrid.half_extent() + CityGrid.PITCH * 0.5
		var world := Rect2(-limit, -limit, limit * 2.0, limit * 2.0)
		if Costa.activa():
			world = world.grow(70.0)
		if Isla.enabled:
			world = world.merge(Rect2(Isla.BOUNDS.position.x + 340.0, -limit, Isla.BOUNDS.end.x - 1.0 - Isla.BOUNDS.position.x - 340.0, limit * 2.0))
		if Volcan.enabled:
			world = world.merge(Volcan.AREA.grow(30.0))
		if Cardenillo.enabled:
			world = world.merge(Cardenillo.AREA.grow(30.0))
		if Ensanche.enabled:
			world = world.merge(Rect2(-1700, -850, 1190, 1330))
		if GranPlata.enabled:
			world = world.merge(Rect2(1480, -2030, 4200, 3920))
		return world

	func _fit() -> float:
		var world := _world()
		# A pantalla completa el mapa cabe entre las dos franjas de la clave
		var room := Vector2(size.x - PANEL * 2.0, size.y - 40.0) if full else size
		return minf(room.x / world.size.x, room.y / world.size.y)

	func _clamp_focus() -> void:
		# El mapa no se sale de la vista: de lejos queda centrado, de cerca llega hasta la orilla
		var world := _world()
		var half := Vector2(size.x - PANEL * 2.0, size.y - 40.0) * 0.5 / (_fit() * zoom)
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
			if button.pressed and button.position.x >= size.x - PANEL:
				_dragging = false
				_place_input(button)
				accept_event()
				return
			if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom_at(1.3, button.position)
			elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_at(1.0 / 1.3, button.position)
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
		if not full:
			return
		if not _baking and _take_relief():
			# Si el relieve ya estaba en disco las hojas se hacen durante la carga; si no, al abrir
			_sheets.clear()
			if is_visible_in_tree() or Time.get_ticks_msec() - _asked_at < 25000:
				_bake_sheets()
		if not is_visible_in_tree():
			return
		if _sheets.is_empty():
			_bake_sheets()
		_refresh_detail()
		var move := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		move = (move + Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.15)).limit_length(1.0)
		if move == Vector2.ZERO:
			_pan = Vector2.ZERO
			return
		# Arranca ya rápido y toma vuelo si se deja puesto; Shift lo duplica
		var top := PAN_FULL * (2.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		if _pan == Vector2.ZERO:
			_pan = move * PAN_START
		_pan = _pan.move_toward(move * top, (top - PAN_START) * 2.2 * delta)
		focus += _pan * delta / (_fit() * zoom)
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

	# --- Diseño del mapa ------------------------------------------------------------------
	# Carta de las dos islas: relieve sombreado con curvas de nivel, mar con profundidad,
	# calles con borde y su nombre, pines numerados, rosa de los vientos y escala

	const PANEL := 250.0
	const INK := Color("102027")
	const PAPER := Color("0b1a20")
	const ROAD_CASE := Color("2b2f2e")
	const AVENUE := Color("f2cf86")
	const STREET := Color("f3ede2")
	const LANE := Color("d9d1c3")
	const BRIDGE := Color("e8a54a")
	## Nombres de las avenidas de la cuadrícula, de norte a sur y de poniente a oriente
	const NAMES_EW := ["Av. Fundidores", "Calle Abasolo", "Av. Independencia", "Calle Madero", "Av. del Cobre", "Calle Zaragoza", "Av. Revolución", "Calle Matamoros", "Av. Costera", "Calle Victoria", "Calle Galeana", "Av. Morelos", "Calle Allende", "Calle Bravo", "Av. Pacífico", "Calle Ocampo", "Calle Aldama"]
	const NAMES_NS := ["Calle Hidalgo", "Av. Minera", "Calle Guerrero", "Calle Negrete", "Av. Juárez", "Calle Rayón", "Calle Iturbide", "Av. del Puerto", "Calle Mina", "Calle Colón", "Av. Reforma", "Calle Degollado", "Calle Ramos", "Av. Obregón", "Calle Pino", "Calle Allende Sur", "Calle Libertad"]
	const NAMES_ISLA := ["Calle de la Plata", "Av. del Faro", "Calle del Estrecho", "Calle de las Gaviotas", "Av. de los Muelles", "Calle del Ancla", "Calle Bruma", "Calle del Vigía", "Av. Mirador"]
	var _relief: ImageTexture
	var _relief_rect := Rect2()

	## La vista del mapa: entre las dos franjas de la clave
	func _view() -> Rect2:
		return Rect2(PANEL, 0.0, maxf(1.0, size.x - PANEL * 2.0), size.y)

	## Relieve: una imagen de 2 m por píxel de todo el mundo. La calcula un hilo al empezar la partida
	## y se guarda en disco, así el mapa ya la tiene lista cuando se abre
	const Horneado := preload("res://scripts/horneado.gd")
	var _heights := PackedFloat32Array()
	var _relief_data := PackedByteArray()
	var _relief_size := Vector2i.ZERO
	var _relief_task := -1
	var _asked_at := 0
	var _stop_relief := false

	## Metros por punto del relieve. Con la Isla Amurallada el mapa es el triple de grande y va más abierto
	func _cell() -> float:
		return 3.0 if GranPlata.enabled else 2.0

	func start_relief() -> void:
		if _relief != null or _relief_task >= 0:
			return
		_relief_rect = _world().grow(40.0)
		_relief_size = Vector2i(_relief_rect.size / _cell())
		_asked_at = Time.get_ticks_msec()
		_relief_task = WorkerThreadPool.add_task(_bake_relief)

	func _bake_relief() -> void:
		var w := _relief_size.x
		var h := _relief_size.y
		var saved := Horneado.leer("relieve_mapa", "res://scripts/hud.gd")
		if saved.size() == 2 and saved[0] == _relief_size:
			_relief_data = saved[1]
			return
		_heights.resize(w * h)
		_relief_data.resize(w * h * 3)
		for y in h:
			if _stop_relief:
				return
			for x in w:
				var at := _relief_rect.position + Vector2(x + 0.5, y + 0.5) * _cell()
				_heights[y * w + x] = CityGrid.ground_y(at.x, at.y)
		for y in h:
			if _stop_relief:
				return
			_color_row(y)
		_heights = PackedFloat32Array()
		Horneado.guardar("relieve_mapa", [_relief_size, _relief_data], "res://scripts/hud.gd")

	## Verdadero en el cuadro en que el relieve queda listo
	func _take_relief() -> bool:
		if _relief_task < 0 or not WorkerThreadPool.is_task_completed(_relief_task):
			return false
		WorkerThreadPool.wait_for_task_completion(_relief_task)
		_relief_task = -1
		var image := Image.create_from_data(_relief_size.x, _relief_size.y, false, Image.FORMAT_RGB8, _relief_data)
		image.generate_mipmaps()
		_relief = ImageTexture.create_from_image(image)
		_relief_data = PackedByteArray()
		return true

	func _exit_tree() -> void:
		_stop_relief = true
		if _relief_task >= 0:
			WorkerThreadPool.wait_for_task_completion(_relief_task)
			_relief_task = -1

	func _color_row(y: int) -> void:
		var w := _relief_size.x
		var h := _relief_size.y
		var cell := _cell()
		var light := Vector3(-0.55, 0.7, -0.45).normalized()
		var sea := Isla.SEA_Y + 0.05
		var z := _relief_rect.position.y + (y + 0.5) * cell
		for x in w:
			var k := y * w + x
			var e := _heights[k]
			# El fondo del Dren del Cobre está bajo el nivel del mar, pero va seco
			var seco := StreetLayouts.DREN_SECO.has_point(Vector2(_relief_rect.position.x + (x + 0.5) * cell, z))
			var c: Color
			var dulce := Presa.agua(Vector2(_relief_rect.position.x + (x + 0.5) * cell, z))
			if dulce > e:
				c = Color("3f8f9a").lerp(Color("1d4f60"), clampf((dulce - e) / 9.0, 0.0, 1.0))
			elif e < sea and not seco:
				# Mar: más oscuro con la profundidad, con agua baja clara junto a la costa
				var depth := clampf((sea - e) / 14.0, 0.0, 1.0)
				c = Color("3b8e93").lerp(Color("123744"), sqrt(depth))
			else:
				var left := _heights[k - 1] if x > 0 else e
				var right := _heights[k + 1] if x < w - 1 else e
				var up := _heights[k - w] if y > 0 else e
				var down := _heights[k + w] if y < h - 1 else e
				var normal := Vector3((left - right) / (2.0 * cell), 1.0, (up - down) / (2.0 * cell)).normalized()
				var shade := clampf(0.55 + 0.6 * normal.dot(light), 0.55, 1.22)
				var t := clampf((e - sea) / 70.0, 0.0, 1.0)
				var ground := Color("dcc99c")
				if e > sea + 1.4:
					ground = Color("a3b483").lerp(Color("7f9a62"), smoothstep(0.0, 0.35, t)).lerp(Color("b39a6c"), smoothstep(0.35, 0.8, t)).lerp(Color("e4dac6"), smoothstep(0.8, 1.0, t))
				c = Color(ground.r * shade, ground.g * shade, ground.b * shade)
				# Curvas de nivel cada 8 m y la línea de costa
				var band := floori(e / 8.0)
				if band != floori(right / 8.0) or band != floori(down / 8.0):
					c = c.darkened(0.16)
				if seco and e < sea + 1.0:
					c = Color(0.62, 0.6, 0.55) * shade
				elif not seco and (right < sea or down < sea or left < sea or up < sea):
					c = Color("23464a")
			_relief_data[k * 3] = int(clampf(c.r, 0.0, 1.0) * 255.0)
			_relief_data[k * 3 + 1] = int(clampf(c.g, 0.0, 1.0) * 255.0)
			_relief_data[k * 3 + 2] = int(clampf(c.b, 0.0, 1.0) * 255.0)

	## Los números siguen el orden de la guía; la lista va en la franja derecha
	func _places(to_map: Callable, view: Rect2, font: Font) -> void:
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
			var a: Vector2 = to_map.call(low.x, low.y)
			var b: Vector2 = to_map.call(high.x, high.y)
			draw_line(a, b, INK, 4.0, true)
			draw_dashed_line(a, b, Color("ffbc66"), 2.0, 6.0)
			draw_circle(b, 3.4, Color("ffbc66"))
		if CityGrid.half_extent() > StreetLayouts.MALL.x:
			places["Galerías Cobre"] = StreetLayouts.MALL
		if StreetPlan.FABRIL in StreetPlan.active:
			places["Puente del Pacífico"] = StreetLayouts.dren_axis(Vector2(StreetLayouts.BRIDGE_X, -290))
		if StreetPlan.CERRO in StreetPlan.active:
			places["Mirador de la Cantera"] = StreetLayouts.MIRADOR_CANTERA
		if StreetPlan.FABRIL in StreetPlan.active:
			places["Refinería Norte"] = StreetLayouts.REFINERY
		if StreetPlan.COAST in StreetPlan.active:
			places["Crucero Reina del Cobre"] = StreetLayouts.CRUISE
		if Isla.enabled:
			places["Plaza del Estrecho"] = Vector2(890.0, -26.0)
			places["Observatorio del Mirador"] = Isla.SUMMIT
			places["Faro de Isla Plata"] = Isla.LIGHTHOUSE
			places.merge(Isla.PLACES)
		if _show_brasa:
			_place_offset = places.size()
			_show_brasa = false
		places.merge(Volcan.places())
		places.merge(Cardenillo.places())
		for site: Vector2 in StreetLayouts.SIGHTS:
			if maxf(absf(site.x), absf(site.y)) < CityGrid.half_extent() and StreetPlan.zone(site) == StreetPlan.GRID:
				places[StreetLayouts.SIGHTS[site]] = site
		# Al final, para que los demás conserven su número
		places.merge(Ensanche.places())
		places.merge(GranPlata.places())
		var number := 0
		var spots: Array = []
		for title: String in places:
			number += 1
			var p: Vector2 = places[title]
			spots.append([to_map.call(p.x, p.y), number, title, p])
		# Pines en el mapa, dentro de la vista
		for item: Array in spots:
			var spot: Vector2 = item[0]
			if view.grow(-6.0).has_point(spot):
				_pin(spot, int(item[1]), font)
		_place_list = spots

	const PLACE_Y := 108.0
	const ROW_HEIGHT := 21.0
	var _place_list: Array = []
	var _place_offset := 0
	var _show_brasa := false

	func _place_room() -> int:
		return maxi(1, floori((size.y - PLACE_Y - 65.0) / ROW_HEIGHT))

	func _place_input(button: InputEventMouseButton) -> void:
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				_place_offset += 3 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -3
				_place_offset = clampi(_place_offset, 0, maxi(0, _place_list.size() - _place_room()))
			MOUSE_BUTTON_LEFT:
				var row := floori((button.position.y - PLACE_Y) / ROW_HEIGHT + 0.5)
				if row < 0 or row >= _place_room() or row + _place_offset >= _place_list.size():
					return
				focus = _place_list[row + _place_offset][3]
				zoom = maxf(zoom, 4.6)
				_clamp_focus()
		queue_redraw()

	func _draw_place_list(font: Font) -> void:
		var x := size.x - PANEL + 18.0
		var total := _place_list.size()
		var room := _place_room()
		_place_offset = clampi(_place_offset, 0, maxi(0, total - room))
		var last := mini(total, _place_offset + room)
		var title := "LUGARES"
		if total > room:
			title += "     %d–%d / %d" % [_place_offset + 1, last, total]
		_section_title(Vector2(x, 86), title, font)
		var hint := "Rueda para recorrer · Clic para ubicar" if total > room else "Clic para ubicar"
		draw_string(GameHud.BODY_FONT, Vector2(x, size.y - 55), hint, HORIZONTAL_ALIGNMENT_LEFT, PANEL - 28.0, 12, GameHud.MINT)
		for i in range(_place_offset, last):
			var item: Array = _place_list[i]
			var n: int = item[1]
			var at := Vector2(x + 9.0, PLACE_Y + (i - _place_offset) * ROW_HEIGHT)
			_place_number(at, n, font)
			draw_string(GameHud.BODY_FONT, at + Vector2(16, 5), String(item[2]), HORIZONTAL_ALIGNMENT_LEFT, PANEL - 54.0, 13, GameHud.CREAM)

	func _pin(spot: Vector2, number: int, font: Font) -> void:
		var head := spot + Vector2(0.0, -15.0)
		draw_circle(spot + Vector2(1.5, 1.5), 3.0, Color(0, 0, 0, 0.35))
		draw_colored_polygon(PackedVector2Array([spot, head + Vector2(-7.5, 3.0), head + Vector2(7.5, 3.0)]), INK)
		draw_circle(head, 10.0, INK)
		draw_circle(head, 8.4, Color("ffbc66"))
		draw_colored_polygon(PackedVector2Array([spot + Vector2(0, -2.5), head + Vector2(-6.0, 4.5), head + Vector2(6.0, 4.5)]), Color("ffbc66"))
		draw_string(font, head + Vector2(-8, 4.5), str(number), HORIZONTAL_ALIGNMENT_CENTER, 16, 11 if number >= 10 else 13, INK)

	## Lava y cráter de Isla Brasa sobre el relieve: las coladas se ensanchan hacia el mar
	func _draw_lava(to_map: Callable) -> void:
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
		var hot := PackedVector2Array()
		for at in Volcan.rio:
			if Volcan.shore(at) > -8.0:
				hot.append(to_map.call(at.x, at.y))
		if hot.size() > 1:
			draw_polyline(hot, Color("ff6a26"), maxf(2.0, 9.0 * scale_px), true)
		var crater := PackedVector2Array()
		for i in 25:
			var at := Volcan.VENT + Vector2.from_angle(TAU * i / 24.0) * Volcan.RIM_R
			crater.append(to_map.call(at.x, at.y))
		draw_colored_polygon(crater, Color("2d2522"))
		draw_polyline(crater, Color("b9653f"), 2.0, true)

	func _place_number(spot: Vector2, number: int, font: Font) -> void:
		draw_circle(spot, 8.5, INK)
		draw_circle(spot, 7.2, Color("ffbc66"))
		draw_string(font, spot + Vector2(-7, 4), str(number), HORIZONTAL_ALIGNMENT_CENTER, 14, 11 if number >= 10 else 12, INK)

	func _section_title(at: Vector2, title: String, font: Font) -> void:
		draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffbc66"))
		draw_line(at + Vector2(0, 6), at + Vector2(PANEL - 36.0, 6), Color(1.0, 0.74, 0.4, 0.35), 1.0)

	func _draw_legend(font: Font) -> void:
		var x := 18.0
		var top := 214.0
		_section_title(Vector2(x, top), "SÍMBOLOS", font)
		for i in LEGEND.size():
			var item: Array = LEGEND[i]
			var spot := Vector2(x + 9.0, top + 24.0 + i * 22.0)
			_draw_icon(String(item[0]), spot)
			draw_string(GameHud.BODY_FONT, spot + Vector2(16.0, 5.0), String(item[1]), HORIZONTAL_ALIGNMENT_LEFT, PANEL - 54.0, 13, GameHud.CREAM)
		# Tipos de calle
		var y := top + 34.0 + LEGEND.size() * 22.0
		var kinds := [[AVENUE, 6.0, "Avenida"], [STREET, 4.0, "Calle"], [BRIDGE, 6.0, "Puente"]]
		for item: Array in kinds:
			draw_line(Vector2(x, y), Vector2(x + 18, y), ROAD_CASE, float(item[1]) + 2.5)
			draw_line(Vector2(x, y), Vector2(x + 18, y), item[0], float(item[1]))
			draw_string(GameHud.BODY_FONT, Vector2(x + 25, y + 5), String(item[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GameHud.CREAM)
			y += 21.0
		draw_dashed_line(Vector2(x, y), Vector2(x + 18, y), Color("c9b48f"), 2.0, 3.0)
		draw_string(GameHud.BODY_FONT, Vector2(x + 25, y + 5), "Escalinata", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GameHud.CREAM)

	func _label(font: Font, at: Vector2, text: String, px: int, color: Color, outline := 4, spacing := 0.0) -> void:
		if spacing > 0.0:
			# Letras separadas, como en los mapas impresos
			var total := 0.0
			for ch in text:
				total += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + spacing
			var x := at.x - (total - spacing) * 0.5
			for ch in text:
				draw_string_outline(font, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0.04, 0.09, 0.1, 0.85))
				draw_string(font, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
				x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + spacing
			return
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string_outline(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0.04, 0.09, 0.1, 0.85))
		draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

	## Avenidas principales: una de cada tres líneas de la cuadrícula y las avenidas de los barrios
	func _is_avenue(a: Vector2, b: Vector2) -> bool:
		var mid := (a + b) * 0.5
		if StreetPlan.zone(mid) != StreetPlan.GRID or (Isla.enabled and mid.x > Isla.BRIDGE_END.x - 10.0):
			return true
		var d := (b - a).abs()
		var line := mid.x if d.x < d.y else mid.y
		return posmod(roundi(line / CityGrid.PITCH), 3) == 0

	## Nombre de una calle de la cuadrícula o de la isla, o "" si es de un barrio con trazo propio
	func _street_name(a: Vector2, b: Vector2) -> String:
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var straight_x := absf(a.x - b.x) < maxf(0.5, length * 0.05)
		var straight_z := absf(a.y - b.y) < maxf(0.5, length * 0.05)
		if not (straight_x or straight_z):
			return ""
		if Isla.enabled and mid.x > Isla.BRIDGE_END.x - 10.0:
			var key := roundi((mid.x if straight_x else mid.y) / 37.0)
			return NAMES_ISLA[posmod(key * 3 + (0 if straight_x else 1), NAMES_ISLA.size())]
		if StreetPlan.zone(mid) != StreetPlan.GRID:
			return ""
		var index := roundi((mid.x if straight_x else mid.y) / CityGrid.PITCH) + 8
		return NAMES_NS[posmod(index, NAMES_NS.size())] if straight_x else NAMES_EW[posmod(index, NAMES_EW.size())]

	func _draw_compass(at: Vector2, font: Font) -> void:
		draw_circle(at, 30.0, Color(0.04, 0.09, 0.1, 0.72))
		draw_arc(at, 30.0, 0.0, TAU, 40, Color(1.0, 0.94, 0.83, 0.6), 1.5, true)
		draw_arc(at, 24.0, 0.0, TAU, 40, Color(1.0, 0.94, 0.83, 0.25), 1.0, true)
		for i in 8:
			var dir := Vector2.from_angle(TAU * i / 8.0 - PI * 0.5)
			var long := 22.0 if i % 2 == 0 else 12.0
			var side := Vector2(-dir.y, dir.x) * (5.0 if i % 2 == 0 else 3.0)
			var tip := at + dir * long
			var color := Color("ffbc66") if i == 0 else GameHud.CREAM
			draw_colored_polygon(PackedVector2Array([tip, at + side, at - side]), color if i % 2 == 0 else Color(1.0, 0.94, 0.83, 0.55))
		draw_string(font, at + Vector2(-5, -36), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffbc66"))

	func _draw_scale(at: Vector2, meters_per_px: float, font: Font) -> void:
		var length := 25.0
		for nice: float in [25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0]:
			length = nice
			if nice / meters_per_px >= 70.0:
				break
		var px := length / meters_per_px
		draw_rect(Rect2(at + Vector2(-8, -24), Vector2(px + 16, 38)), Color(0.04, 0.09, 0.1, 0.72))
		for i in 4:
			var piece := Rect2(at + Vector2(px * i / 4.0, 0), Vector2(px / 4.0, 6))
			draw_rect(piece, GameHud.CREAM if i % 2 == 0 else INK)
		draw_rect(Rect2(at, Vector2(px, 6)), GameHud.CREAM, false, 1.0)
		draw_string(font, at + Vector2(0, -6), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GameHud.CREAM)
		var label := "%d m" % int(length) if length < 1000.0 else "1 km"
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, at + Vector2(px - w, -6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GameHud.CREAM)

	func _draw() -> void:
		if _owner_map != null:
			_draw_base()
		else:
			_draw_front()

	func _draw_base() -> void:
		var limit := CityGrid.half_extent() + CityGrid.PITCH * 0.5
		var world := _owner_map._world()
		var scale_factor := _pen_scale
		var near := _pen_rect.grow(40.0)
		_relief = _owner_map._relief
		_relief_rect = _owner_map._relief_rect
		var origin := -(_pen_rect.position + Vector2(limit, limit)) * scale_factor
		var to_map := func(x: float, z: float) -> Vector2: return origin + Vector2(x + limit, z + limit) * scale_factor
		var sea := world.grow(3000.0)
		draw_rect(Rect2(to_map.call(sea.position.x, sea.position.y), sea.size * scale_factor), Color("123744"))
		# Relieve y mar
		if _relief != null:
			draw_texture_rect(_relief, Rect2(to_map.call(_relief_rect.position.x, _relief_rect.position.y), _relief_rect.size * scale_factor), false)
		else:
			draw_rect(Rect2(to_map.call(-limit, -limit), Vector2(limit, limit) * 2.0 * scale_factor), Color("a3b483"))
		# Retícula de coordenadas cada 200 m
		var grid_color := Color(1.0, 0.95, 0.85, 0.07)
		var x0 := floorf(world.position.x / 200.0) * 200.0
		while x0 <= world.end.x:
			draw_line(to_map.call(x0, world.position.y - 60.0), to_map.call(x0, world.end.y + 60.0), grid_color, 1.0)
			x0 += 200.0
		var z0 := floorf(world.position.y / 200.0) * 200.0
		while z0 <= world.end.y:
			draw_line(to_map.call(world.position.x - 60.0, z0), to_map.call(world.end.x + 60.0, z0), grid_color, 1.0)
			z0 += 200.0
		# Barrios: un velo de su color sobre el relieve
		for id in StreetPlan.active:
			var bounds: Rect2 = StreetPlan.area(id)
			var tint := StreetPlan.area_color(id)
			tint.a = 0.26
			if id == Volcan.ZONE:
				# La isla ya sale en el relieve; la lava y el cráter van encima, más abajo
				continue
			if Ensanche.AREAS.has(id) or GranPlata.AREAS.has(id):
				continue
			if id >= Isla.DISTRITO:
				var rect := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)])
				for piece in Geometry2D.intersect_polygons(rect, Isla.outline()):
					var shape := PackedVector2Array()
					for at in piece:
						shape.append(to_map.call(at.x, at.y))
					draw_colored_polygon(shape, tint)
				continue
			draw_rect(Rect2(to_map.call(bounds.position.x, bounds.position.y), bounds.size * scale_factor), tint)
		if Volcan.enabled:
			_draw_lava(to_map)
		# Manzanas de la cuadrícula: construidas, parques y plazas
		var block := CityGrid.BLOCK_SIZE * scale_factor
		for center: Vector2 in CityGrid.block_centers():
			if StreetPlan.zone(center) != StreetPlan.GRID or not near.has_point(center):
				continue
			var color := Color("c7b393")
			if CityGrid.is_park(center):
				color = Color("6f9a57")
			elif CityGrid.special_kind(center) != "":
				color = Color("d8c39a")
			var r := Rect2(to_map.call(center.x, center.y) - Vector2(block, block) * 0.5, Vector2(block, block))
			draw_rect(r, color)
			draw_rect(r, Color(0.2, 0.17, 0.13, 0.5), false, 1.0)
		# Calles: primero el borde de todas y luego el relleno, para que los cruces queden limpios
		var widths := PackedFloat32Array()
		var shown := PackedInt32Array()
		for index in StreetPlan.segments.size():
			widths.append(maxf(2.2, StreetPlan.half_widths[index] * 2.0 * scale_factor))
			var line := StreetPlan.segments[index]
			if near.intersects(Rect2(minf(line.x, line.z), minf(line.y, line.w), absf(line.x - line.z) + 0.1, absf(line.y - line.w) + 0.1)):
				shown.append(index)
		for index in shown:
			var edge := StreetPlan.segments[index]
			var a: Vector2 = to_map.call(edge.x, edge.y)
			var b: Vector2 = to_map.call(edge.z, edge.w)
			draw_line(a, b, ROAD_CASE, widths[index] + 2.6, true)
			draw_circle(a, (widths[index] + 2.6) * 0.5, ROAD_CASE)
			draw_circle(b, (widths[index] + 2.6) * 0.5, ROAD_CASE)
		for index in shown:
			var edge := StreetPlan.segments[index]
			var a: Vector2 = to_map.call(edge.x, edge.y)
			var b: Vector2 = to_map.call(edge.z, edge.w)
			var half := StreetPlan.half_widths[index]
			var fill := STREET if half >= StreetPlan.CALLE else LANE
			if half >= StreetPlan.AVENIDA and _is_avenue(Vector2(edge.x, edge.y), Vector2(edge.z, edge.w)):
				fill = AVENUE
			if StreetPlan.flags[index] & StreetPlan.DECK:
				fill = BRIDGE
			elif StreetPlan.flags[index] & StreetPlan.SUNKEN:
				fill = fill.darkened(0.25)
			draw_line(a, b, fill, widths[index], true)
			draw_circle(a, widths[index] * 0.5, fill)
			draw_circle(b, widths[index] * 0.5, fill)
		var flights: Array = StreetPlan.stairs.duplicate()
		if Isla.enabled:
			flights.append_array(Isla.stairs)
		for flight: Array in flights:
			var from: Vector2 = flight[0]
			var to: Vector2 = flight[1]
			draw_dashed_line(to_map.call(from.x, from.y), to_map.call(to.x, to.y), Color("8a6a3e"), 2.0, 3.0)
		# Los tres muros, con el hueco de sus puertas
		if Muralla.activa():
			for muro in 3:
				var linea: PackedVector2Array = Muralla.trazo(muro)["puntos"]
				var cuarto := GranPlata.VUELTA / 4
				for k in 4:
					var trozo := PackedVector2Array()
					for i in range(cuarto * k + 12, cuarto * (k + 1) - 11, 12):
						trozo.append(to_map.call(linea[i].x, linea[i].y))
					var grueso := maxf(3.0, 46.0 * scale_factor)
					draw_polyline(trozo, ROAD_CASE, grueso + 2.0, true)
					draw_polyline(trozo, Color("aeb0ad"), grueso, true)
		# Puentes a la isla, con su nombre
		if Isla.enabled:
			for row: float in Isla.BRIDGE_ROWS:
				var start: Vector2 = to_map.call(Isla.BRIDGE_START.x, row)
				var end: Vector2 = to_map.call(Isla.BRIDGE_END.x, row)
				var wide := maxf(4.0, 14.0 * scale_factor)
				draw_line(start, end, ROAD_CASE, wide + 3.0, true)
				draw_line(start, end, BRIDGE, wide, true)
				var count := int(start.distance_to(end) / 18.0)
				for k in count:
					var at := start.lerp(end, (k + 0.5) / count)
					draw_line(at + Vector2(0, -wide * 0.5 - 2.0), at + Vector2(0, wide * 0.5 + 2.0), ROAD_CASE, 1.0)
	## Nombres de calle que caben a este acercamiento: [punto medio, ángulo, nombre, ancho en píxeles]
	func _list_names(scale_factor: float) -> void:
		_names_zoom = zoom
		_names.clear()
		if zoom < 2.2:
			return
		# El nombre se repite cada tanto a lo largo de la calle, para encontrarlo sin buscar
		var written := {}
		for index in StreetPlan.segments.size():
			var edge := StreetPlan.segments[index]
			var a := Vector2(edge.x, edge.y)
			var b := Vector2(edge.z, edge.w)
			var name := _street_name(a, b)
			if name == "":
				continue
			var middle := (a + b) * 0.5
			var near := false
			for spot: Vector2 in written.get(name, []):
				if spot.distance_to(middle) * scale_factor < 380.0:
					near = true
					break
			if near:
				continue
			var w := GameHud.BODY_FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			if a.distance_to(b) * scale_factor < w + 24.0:
				continue
			if not written.has(name):
				written[name] = []
			written[name].append(middle)
			if b.x < a.x or (absf(b.x - a.x) < 0.5 and b.y < a.y):
				var swap := a
				a = b
				b = swap
			_names.append([middle, (b - a).angle(), name, w])

	func _draw_labels(to_map: Callable, view: Rect2, scale_factor: float, font: Font) -> void:
		var limit := CityGrid.half_extent() + CityGrid.PITCH * 0.5
		if _names_zoom != zoom:
			_list_names(scale_factor)
		var room := view.grow(40.0)
		for item: Array in _names:
			var at: Vector2 = to_map.call(item[0].x, item[0].y)
			if not room.has_point(at):
				continue
			draw_set_transform(at, item[1])
			draw_string_outline(GameHud.BODY_FONT, Vector2(-float(item[3]) * 0.5, 4), item[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(1.0, 0.97, 0.9, 0.85))
			draw_string(GameHud.BODY_FONT, Vector2(-float(item[3]) * 0.5, 4), item[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("3a3024"))
		draw_set_transform(Vector2.ZERO)
		room = view.grow_individual(150.0, 20.0, 150.0, 30.0)
		var put := func(at: Vector2, text: String, px: int, color: Color, outline: int, spacing: float) -> void:
			if room.has_point(at):
				_label(font, at, text, px, color, outline, spacing)
		if Isla.enabled:
			for row: float in Isla.BRIDGE_ROWS:
				put.call(to_map.call((Isla.BRIDGE_START.x + Isla.BRIDGE_END.x) * 0.5, row) + Vector2(0, -maxf(4.0, 14.0 * scale_factor) - 6.0), Isla.bridge_name(row), 12, Color("ffdc98"), 3, 0.0)
		if Volcan.enabled:
			if zoom >= 3.0:
				for title: String in Volcan.ramales:
					var center: Vector2 = Volcan.sites[title][0]
					put.call(to_map.call(center.x, center.y) + Vector2(0, 14), title.to_upper(), 13, GameHud.CREAM, 4, 0.0)
			var names := Volcan.labels()
			for name: String in names:
				put.call(to_map.call(names[name].x, names[name].y), name, 12, GameHud.CREAM, 4, 0.0)
		var size_area := 14 if zoom < 3.0 else 17
		var nuevos := Ensanche.labels()
		nuevos.merge(GranPlata.labels())
		for name: String in nuevos:
			put.call(to_map.call(nuevos[name].x, nuevos[name].y), name, size_area, GameHud.CREAM, 4, 1.5)
		for id in StreetPlan.active:
			if id == Volcan.ZONE or Ensanche.AREAS.has(id) or GranPlata.AREAS.has(id):
				continue
			var center := StreetPlan.area(id).get_center()
			put.call(to_map.call(center.x, center.y) + Vector2(0, 5), StreetPlan.area_name(id), size_area, GameHud.CREAM, 4, 1.5)
		if Volcan.enabled:
			put.call(to_map.call(Volcan.CENTER.x, Volcan.AREA.end.y + 26.0), Volcan.NAME, size_area, GameHud.CREAM, 4, 1.5)
		var labels := LABELS
		if StreetPlan.active.size() == 5:
			labels = {"LA LOMA": Vector2(-0.82, 0.6), "EL MALECÓN": Vector2(0.89, 0.65),
				"LA ADUANA": Vector2(0,-1.1), "BARRIO COBRE": Vector2(0.62,0.9), "CENTRO": Vector2(0.16,0.15)}
		elif StreetPlan.active.size() >= 10:
			labels = {"EL MALECÓN": Vector2(0.52, 0.86), "LA ADUANA": Vector2(-0.45, -1.12),
				"CENTRO": Vector2(-0.02, 0.18)}
		var side := limit * 2.0 * scale_factor
		var city_origin: Vector2 = to_map.call(-limit, -limit)
		for name: String in labels:
			var where: Vector2 = labels[name]
			put.call(city_origin + Vector2(side, side) * 0.5 + where * side * 0.36 + Vector2(0, 5), name, 16, GameHud.MINT, 4, 2.0)
		# Las dos islas con su nombre grande
		var big: Dictionary = {"PUERTO COBRE": Vector2(330.0, -610.0) if Ensanche.enabled else Vector2(0.0, -limit - 16.0)}
		if Isla.enabled:
			big["ISLA PLATA"] = Vector2(Isla.CENTER.x + 60.0, -330.0)
		if GranPlata.enabled:
			big["ISLA AMURALLADA"] = GranPlata.CENTRO + Vector2(0.0, 420.0)
		for name: String in big:
			put.call(to_map.call(big[name].x, big[name].y), name, int(clampf(13.0 * zoom, 20.0, 42.0)), GameHud.CREAM, 6, clampf(2.0 * zoom, 3.0, 9.0))

	func _draw_front() -> void:
		var limit := CityGrid.half_extent() + CityGrid.PITCH * 0.5
		var view := _view()
		var scale_factor := _fit() * zoom
		var origin := size * 0.5 - (focus + Vector2(limit, limit)) * scale_factor
		var to_map := func(x: float, z: float) -> Vector2: return origin + Vector2(x + limit, z + limit) * scale_factor
		var font: Font = GameHud.TITLE_FONT
		draw_rect(Rect2(Vector2.ZERO, size), Color("123744"))
		if not _sheets.is_empty():
			var sheet: Array = _sheets[0] if scale_factor < float(_sheets[0][1]) * 1.25 else _sheets[-1]
			draw_texture_rect(sheet[0], Rect2(to_map.call(_sheet_rect.position.x, _sheet_rect.position.y), _sheet_rect.size * scale_factor), false)
			if _detail != null and _detail_scale == scale_factor:
				draw_texture_rect(_detail.get_texture(), Rect2(to_map.call(_detail_rect.position.x, _detail_rect.position.y), _detail_rect.size * scale_factor), false)
		_draw_labels(to_map, view, scale_factor, font)
		# Íconos del radar
		for blip: Dictionary in blips:
			var place: Vector3 = blip["position"]
			var spot: Vector2 = to_map.call(place.x, place.z)
			if not view.has_point(spot):
				continue
			var kind := String(blip["kind"])
			if kind in ["delivery", "race", "helipad", "shop", "suspect", "paint"]:
				_draw_icon(kind, spot)
		if Ajustes.valor("mapa", "rampas"):
			if _ramps.is_empty():
				_ramps = RAMPS.spots()
			for spot: Array in _ramps:
				var start: Vector3 = spot[0]
				var out: Vector3 = spot[1]
				var at: Vector2 = to_map.call(start.x - out.x * 4.5, start.z - out.z * 4.5)
				if view.has_point(at):
					_draw_ramp(at, Vector2(out.x, out.z))
		_places(to_map, view, font)
		# Tú, con un halo para encontrarte rápido
		var direction := heading.normalized() if heading.length_squared() > 0.01 else Vector2(0.0, -1.0)
		var normal := Vector2(-direction.y, direction.x)
		var me: Vector2 = to_map.call(player.x, player.z)
		draw_circle(me, 20.0, Color(1.0, 0.86, 0.55, 0.2))
		draw_arc(me, 20.0, 0.0, TAU, 36, Color(1.0, 0.86, 0.55, 0.85), 2.0, true)
		draw_colored_polygon(PackedVector2Array([me + direction * 13.0, me - direction * 8.0 + normal * 8.0, me - direction * 3.5, me - direction * 8.0 - normal * 8.0]), INK)
		draw_colored_polygon(PackedVector2Array([me + direction * 11.0, me - direction * 6.5 + normal * 6.5, me - direction * 2.5, me - direction * 6.5 - normal * 6.5]), GameHud.CREAM)
		# Rosa de los vientos, escala y marco de la vista
		_draw_compass(Vector2(view.end.x - 52.0, size.y - 92.0), font)
		_draw_scale(Vector2(view.position.x + 26.0, size.y - 66.0), 1.0 / scale_factor, font)
		draw_rect(view.grow(-8.0), Color(1.0, 0.94, 0.83, 0.35), false, 1.5)
		# Franjas de la clave
		for x: float in [0.0, size.x - PANEL]:
			draw_rect(Rect2(x, 0, PANEL, size.y), PAPER)
		draw_line(Vector2(PANEL, 0), Vector2(PANEL, size.y), Color(1.0, 0.74, 0.4, 0.4), 2.0)
		draw_line(Vector2(size.x - PANEL, 0), Vector2(size.x - PANEL, size.y), Color(1.0, 0.74, 0.4, 0.4), 2.0)
		draw_string(font, Vector2(18, 46), "PUERTO COBRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, GameHud.CREAM)
		var subtitle := "carta de la bahía"
		if Isla.enabled:
			subtitle = "e Isla Plata  ·  carta de la bahía"
		if Volcan.enabled:
			subtitle = "Isla Plata e Isla Brasa  ·  carta de la bahía"
		draw_string(font, Vector2(18, 70), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.94, 0.83, 0.65))
		_section_title(Vector2(18, 110), "ESTÁS EN", font)
		var here := StreetPlan.area_name(StreetPlan.zone(Vector2(player.x, player.z)))
		if here == "" or Ensanche.contains(Vector2(player.x, player.z)) or GranPlata.contains(Vector2(player.x, player.z)):
			here = CityGrid.district(player)
		if Volcan.enabled and Volcan.AREA.has_point(Vector2(player.x, player.z)):
			here = Volcan.district(Vector2(player.x, player.z))
		elif Isla.enabled and player.x > Isla.BRIDGE_START.x and player.x < Isla.BRIDGE_END.x:
			here = Isla.bridge_name(player.z)
		draw_string(font, Vector2(18, 140), here.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, PANEL - 36.0, 21, GameHud.MINT)
		var land := "Puerto Cobre" if player.x < (Isla.BRIDGE_START.x if Isla.enabled else INF) else "Isla Plata"
		if Volcan.enabled and Volcan.AREA.has_point(Vector2(player.x, player.z)):
			land = "Isla Brasa"
		elif StreetPlan.zone(Vector2(player.x, player.z)) == Cardenillo.ZONE:
			land = "Isla Cardenillo"
		draw_string(GameHud.BODY_FONT, Vector2(18, 164), land, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.94, 0.83, 0.6))
		_draw_legend(font)
		_draw_place_list(font)
		var hint := "Rueda o + / -  acercar   ·   Arrastra o flechas  mover (Shift más rápido)   ·   C  centrar en ti   ·   Z  menú   ·   Espacio  seguir"
		var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_rect(Rect2(Vector2(size.x * 0.5 - hw * 0.5 - 14, size.y - 38), Vector2(hw + 28, 28)), Color(0.04, 0.09, 0.1, 0.9))
		draw_rect(Rect2(Vector2(size.x * 0.5 - hw * 0.5 - 14, size.y - 38), Vector2(hw + 28, 28)), Color(1.0, 0.74, 0.4, 0.4), false, 1.0)
		draw_string(font, Vector2(size.x * 0.5 - hw * 0.5, size.y - 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GameHud.CREAM)
