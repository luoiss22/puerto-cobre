extends Node
## Dinero del jugador. Se guarda en el mismo archivo que los récords para que
## lo ganado en el taxi y las entregas siga ahí la próxima vez que abras el juego.

const RECORD_PATH := "user://puerto_cobre_record.cfg"

signal changed(money: int, delta: int)

var money := 0


func _ready() -> void:
	money = Ajustes.entero("cartera", "dinero_inicial")
	var record := ConfigFile.new()
	if record.load(RECORD_PATH) == OK and record.has_section_key("cartera", "dinero"):
		money = int(record.get_value("cartera", "dinero", money))


func add(amount: int) -> void:
	if amount <= 0:
		return
	money += amount
	_save()
	changed.emit(money, amount)


## Cobra lo que alcance y devuelve cuánto se cobró de verdad
func take(amount: int) -> int:
	var charged := mini(maxi(amount, 0), money)
	if charged <= 0:
		return 0
	money -= charged
	_save()
	changed.emit(money, -charged)
	return charged


func can_pay(amount: int) -> bool:
	return money >= amount


func _save() -> void:
	var record := ConfigFile.new()
	record.load(RECORD_PATH)
	record.set_value("cartera", "dinero", money)
	if record.save(RECORD_PATH) != OK:
		push_warning("No se pudo guardar el dinero en " + RECORD_PATH)
