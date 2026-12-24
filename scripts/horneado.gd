extends RefCounted

## Guarda en disco los cálculos de carga que siempre dan lo mismo: relieve de la ciudad y las
## islas, distancia a las calles, máscaras de suelo y profundidad del mar.
##
## Cada archivo lleva un sello con el contenido de los scripts que trazan el terreno y con los
## datos que salieron de ajustes.cfg. Si algo de eso cambia, el sello ya no coincide y se vuelve
## a calcular. Borrar la carpeta user://horneado/ no rompe nada.

const CARPETA := "user://horneado/"
const FUENTES := ["res://scripts/city_grid.gd", "res://scripts/street_plan.gd", "res://scripts/street_layouts.gd",
	"res://scripts/isla.gd", "res://scripts/volcan.gd", "res://scripts/costa.gd", "res://scripts/cardenillo.gd", "res://scripts/ensanche.gd", "res://scripts/gran_plata.gd", "res://scripts/rasante_roque.gd", "res://scripts/presa.gd",
	"res://assets/isla_cardenillo/relieve.bin", "res://assets/isla_cardenillo/lugares.json"]

static var _sello := ""


## `datos` es lo que el terreno recibe ya resuelto: calles, explanadas, túnel y tamaño
static func sellar(datos: Array) -> void:
	var resumen := HashingContext.new()
	resumen.start(HashingContext.HASH_SHA256)
	for ruta: String in FUENTES + Ciudad.fuentes():
		var texto := FileAccess.get_file_as_bytes(ruta)
		if texto.is_empty():
			# Sin el código a la vista no hay forma de saber si cambió: mejor calcular
			_sello = ""
			return
		resumen.update(texto)
	resumen.update(var_to_bytes(datos))
	resumen.update(str(Engine.get_version_info().string).to_utf8_buffer())
	_sello = resumen.finish().hex_encode()


## `fuente` es el script que hace este cálculo, si no está entre los del terreno
static func _firma(fuente: String) -> String:
	return _sello + (FileAccess.get_md5(fuente) if fuente != "" else "")


## Lo guardado, o un arreglo vacío si no existe o ya no corresponde
static func leer(nombre: String, fuente := "") -> Array:
	if _sello == "":
		return []
	var ruta := CARPETA + nombre + ".bin"
	if not FileAccess.file_exists(ruta):
		return []
	var archivo := FileAccess.open_compressed(ruta, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if archivo == null:
		return []
	var firma: Variant = archivo.get_var()
	if not firma is String or firma != _firma(fuente):
		return []
	var datos: Variant = archivo.get_var()
	return datos if datos is Array else []


## Escribe aparte y renombra al final: si el juego se cierra a medias no queda un archivo cortado
static func guardar(nombre: String, datos: Array, fuente := "") -> void:
	if _sello == "":
		return
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var ruta := CARPETA + nombre + ".bin"
	var archivo := FileAccess.open_compressed(ruta + ".tmp", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if archivo == null:
		push_warning("No se pudo guardar " + ruta)
		return
	archivo.store_var(_firma(fuente))
	archivo.store_var(datos)
	archivo.close()
	DirAccess.rename_absolute(ruta + ".tmp", ruta)


## Sin sello: quien lo usa guarda su propia firma adentro y decide si todavía sirve
static func leer_libre(nombre: String) -> Array:
	var ruta := CARPETA + nombre + ".bin"
	if not FileAccess.file_exists(ruta):
		return []
	var archivo := FileAccess.open_compressed(ruta, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if archivo == null:
		return []
	var datos: Variant = archivo.get_var()
	return datos if datos is Array else []


static func guardar_libre(nombre: String, datos: Array) -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var ruta := CARPETA + nombre + ".bin"
	var archivo := FileAccess.open_compressed(ruta + ".tmp", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if archivo == null:
		push_warning("No se pudo guardar " + ruta)
		return
	archivo.store_var(datos)
	archivo.close()
	DirAccess.rename_absolute(ruta + ".tmp", ruta)
