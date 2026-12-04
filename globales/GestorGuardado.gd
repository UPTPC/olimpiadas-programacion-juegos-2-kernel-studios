extends Node
## Autoload encargado de la persistencia JSON, respaldo automático y validación de esquema.
## Cumple estrictamente SANEAMIENTO_DATOS.md y principio DRY delegando saneamiento a cada gestor.

signal partida_guardada(exito: bool)
signal partida_cargada(exito: bool)

const RUTA_GUARDADO: String = "user://byte_empire_save.json"
const RUTA_RESPALDO: String = "user://byte_empire_save.bak"
const VERSION_ESQUEMA: int = 1
const INTERVALO_AUTOGUARDADO: float = 30.0

var _tiempo_autoguardado: float = 0.0


func _ready() -> void:
	if FileAccess.file_exists(RUTA_GUARDADO) or FileAccess.file_exists(RUTA_RESPALDO):
		if not cargar_partida():
			guardar_partida()
	else:
		guardar_partida()


func _process(delta: float) -> void:
	_tiempo_autoguardado += delta
	if _tiempo_autoguardado >= INTERVALO_AUTOGUARDADO:
		_tiempo_autoguardado = 0.0
		guardar_partida()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		guardar_partida()


## Guarda el estado actual en JSON creando primero un respaldo si el archivo previo es válido.
func guardar_partida() -> bool:
	var datos: Dictionary = {
		"schema_version": VERSION_ESQUEMA,
		"timestamp_unix": int(Time.get_unix_time_from_system()),
		"economia": GestorEconomia.exportar_estado(),
		"salas": GestorSalas.exportar_estado(),
	}

	if FileAccess.file_exists(RUTA_GUARDADO):
		var previo: Dictionary = _leer_y_validar_archivo(RUTA_GUARDADO)
		if not previo.is_empty():
			var contenido_previo: String = FileAccess.get_file_as_string(RUTA_GUARDADO)
			_escribir_archivo(RUTA_RESPALDO, contenido_previo)

	var json_texto: String = JSON.stringify(datos, "\t")
	var exito: bool = _escribir_archivo(RUTA_GUARDADO, json_texto)
	partida_guardada.emit(exito)
	return exito


## Carga la partida desde JSON o desde el respaldo si el archivo principal está corrupto.
func cargar_partida() -> bool:
	var datos: Dictionary = _leer_y_validar_archivo(RUTA_GUARDADO)
	if datos.is_empty():
		datos = _leer_y_validar_archivo(RUTA_RESPALDO)

	if datos.is_empty():
		partida_cargada.emit(false)
		return false

	datos = _migrar_esquema(datos)
	GestorEconomia.cargar_estado(datos["economia"] as Dictionary)
	GestorSalas.cargar_estado(datos["salas"] as Array)
	_tiempo_autoguardado = 0.0
	partida_cargada.emit(true)
	return true


## Elimina los archivos de guardado y reinicia economía y salas a sus valores por defecto.
func reiniciar_partida() -> void:
	_eliminar_archivo_usuario(RUTA_GUARDADO)
	_eliminar_archivo_usuario(RUTA_RESPALDO)
	GestorEconomia.cargar_estado({})
	GestorSalas.cargar_estado([])
	_tiempo_autoguardado = 0.0
	guardar_partida()


func _leer_y_validar_archivo(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var contenido: String = FileAccess.get_file_as_string(ruta)
	if contenido.strip_edges().is_empty():
		return {}
	var parseado: Variant = JSON.parse_string(contenido)
	if not (parseado is Dictionary):
		return {}
	var datos: Dictionary = parseado as Dictionary
	if not (datos.get("economia") is Dictionary) or not (datos.get("salas") is Array):
		return {}
	return datos


func _migrar_esquema(datos: Dictionary) -> Dictionary:
	var raw_version: Variant = datos.get("schema_version", 0)
	var version: int = int(raw_version) if (raw_version is int or raw_version is float) else 0
	if version < VERSION_ESQUEMA:
		datos["schema_version"] = VERSION_ESQUEMA
	return datos


func _escribir_archivo(ruta: String, contenido: String) -> bool:
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return false
	archivo.store_string(contenido)
	archivo.close()
	return true


func _eliminar_archivo_usuario(ruta: String) -> void:
	if not FileAccess.file_exists(ruta):
		return
	var dir: DirAccess = DirAccess.open("user://")
	if dir != null:
		dir.remove(ruta.get_file())
