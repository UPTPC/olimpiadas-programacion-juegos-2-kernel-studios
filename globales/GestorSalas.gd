extends Node
## Autoload encargado de la gestión de salas (máximo 6), slots 4x4 (PCs/Racks) y contratos.
## Se apoya en UtilidadesJuego y GestorEconomia cumpliendo SANEAMIENTO_DATOS.md y principio DRY.

signal sala_seleccionada_cambiada(indice_sala: int)
signal sala_actualizada(indice_sala: int)
signal nueva_sala_desbloqueada(indice_sala: int, nombre_sala: String)
signal contrato_asignado(indice_sala: int, rango: String, empresa_cliente: String)

const MAX_SALAS: int = 6
const MAX_PCS_POR_SALA: int = 4
const MAX_RACKS_POR_SALA: int = 4
const COSTO_BASE_NUEVA_SALA: float = 2500.0
const RANGOS_CONTRATO: Array[String] = ["D", "C", "B", "A", "S"]
const NOMBRES_SALAS: Array[String] = ["Sala A", "Sala B", "Sala C", "Sala D", "Sala E", "Sala F"]

const BONOS_CONTRATO: Dictionary = {
	"D": 1.0,
	"C": 1.25,
	"B": 1.6,
	"A": 2.1,
	"S": 3.0,
}

const WATTS_BASE_SALA: float = 40.0
const WATTS_POR_PC: float = 100.0
const WATTS_POR_RACK: float = 180.0
const CAPACIDAD_BASE_UPS: float = 600.0
const CAPACIDAD_POR_NIVEL_UPS: float = 350.0
const TEMP_BASE_SALA: float = 22.2
const FACTOR_CALOR_WATT: float = 0.05
const ENFRIAMIENTO_POR_CLIMA: float = 2.5
const TEMP_UMBRAL_SOBRECALENTAMIENTO: float = 45.0
const PENALIZACION_FALLA: float = 0.5
const PRODUCCION_BASE_PC: float = 2.0
const PRODUCCION_BASE_RACK: float = 6.5

var salas: Array[Dictionary] = []
var indice_sala_actual: int = 0


func _ready() -> void:
	salas.clear()
	salas.append(_crear_sala_por_defecto(0))
	indice_sala_actual = 0
	recalcular_metricas_globales()


## Devuelve una copia o referencia segura de la sala actualmente seleccionada.
func obtener_sala_actual() -> Dictionary:
	if indice_sala_actual < 0 or indice_sala_actual >= salas.size():
		return {}
	return salas[indice_sala_actual]


## Cambia la sala activa si el índice es válido y notifica a la interfaz.
func seleccionar_sala(indice: int) -> void:
	if indice < 0 or indice >= salas.size():
		return
	if indice_sala_actual == indice:
		return
	indice_sala_actual = indice
	sala_seleccionada_cambiada.emit(indice_sala_actual)


## Indica si aún quedan salas por desbloquear dentro del límite MAX_SALAS.
func puede_desbloquear_mas_salas() -> bool:
	return salas.size() < MAX_SALAS


## Calcula el costo de la siguiente sala o devuelve -1.0 si se alcanzó MAX_SALAS.
func calcular_costo_siguiente_sala() -> float:
	if not puede_desbloquear_mas_salas():
		return -1.0
	return UtilidadesJuego.calcular_costo_escalado(COSTO_BASE_NUEVA_SALA, salas.size() + 1, 2.5)


## Desbloquea la siguiente sala en Nivel 1 cobrando créditos mediante GestorEconomia.
func desbloquear_nueva_sala() -> bool:
	if not puede_desbloquear_mas_salas():
		return false
	var costo: float = calcular_costo_siguiente_sala()
	if costo < 0.0:
		return false
	var nuevo_id: int = salas.size()
	var nombre_nuevo: String = NOMBRES_SALAS[nuevo_id]
	if not GestorEconomia.gastar_creditos(costo, "sala", nombre_nuevo):
		return false
	var nueva_sala: Dictionary = _crear_sala_por_defecto(nuevo_id)
	salas.append(nueva_sala)
	recalcular_metricas_globales()
	nueva_sala_desbloqueada.emit(nuevo_id, nombre_nuevo)
	return true


## Asigna un contrato validado por rango a la sala indicada.
func asignar_contrato(indice_sala: int, rango: String, empresa_cliente: String) -> bool:
	if indice_sala < 0 or indice_sala >= salas.size():
		return false
	if not RANGOS_CONTRATO.has(rango):
		return false
	var cliente_limpio: String = empresa_cliente.strip_edges()
	if cliente_limpio.is_empty():
		cliente_limpio = "Cliente Corporativo"
	salas[indice_sala]["rango_contrato"] = rango
	salas[indice_sala]["cliente"] = cliente_limpio
	recalcular_metricas_globales()
	contrato_asignado.emit(indice_sala, rango, cliente_limpio)
	sala_actualizada.emit(indice_sala)
	return true


## Recalcula consumo, capacidad, temperatura y producción total para GestorEconomia.
func recalcular_metricas_globales() -> void:
	var produccion_total_ps: float = 0.0
	for i: int in range(salas.size()):
		var sala: Dictionary = salas[i]
		_actualizar_metricas_sala(sala)
		produccion_total_ps += _calcular_produccion_sala(sala)
	GestorEconomia.establecer_ingresos_base_ps(UtilidadesJuego.sanear_flotante(produccion_total_ps, 0.0))


## Exporta el estado completo de las salas saneado para guardado JSON.
func exportar_estado() -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	for i: int in range(mini(salas.size(), MAX_SALAS)):
		var sala: Dictionary = salas[i]
		resultado.append({
			"id": i,
			"nombre": NOMBRES_SALAS[i],
			"nivel": UtilidadesJuego.sanear_entero(int(sala.get("nivel", 1)), 1),
			"rango_contrato": str(sala.get("rango_contrato", "D")),
			"cliente": str(sala.get("cliente", "Startup Local")),
			"pcs": (sala.get("pcs", [1, 0, 0, 0]) as Array).duplicate(),
			"racks": (sala.get("racks", [0, 0, 0, 0]) as Array).duplicate(),
			"nivel_ups": UtilidadesJuego.sanear_entero(int(sala.get("nivel_ups", 1)), 1),
			"nivel_clima": UtilidadesJuego.sanear_entero(int(sala.get("nivel_clima", 1)), 1),
			"consumo_watts": UtilidadesJuego.sanear_flotante(float(sala.get("consumo_watts", 140.0)), 0.0),
			"capacidad_watts": UtilidadesJuego.sanear_flotante(float(sala.get("capacidad_watts", CAPACIDAD_BASE_UPS)), 0.0),
			"temperatura_c": UtilidadesJuego.sanear_flotante(float(sala.get("temperatura_c", TEMP_BASE_SALA)), 10.0, 120.0),
		})
	return resultado


## Restaura y sanea las salas desde datos cargados, garantizando tope MAX_SALAS y slots 4x4.
func cargar_estado(datos_salas: Array) -> void:
	salas.clear()
	var cantidad: int = mini(datos_salas.size(), MAX_SALAS)
	for i: int in range(cantidad):
		var item: Variant = datos_salas[i]
		if item is Dictionary:
			salas.append(_sanear_diccionario_sala(item as Dictionary, i))
	if salas.is_empty():
		salas.append(_crear_sala_por_defecto(0))
	indice_sala_actual = UtilidadesJuego.sanear_entero(indice_sala_actual, 0, salas.size() - 1)
	recalcular_metricas_globales()
	sala_seleccionada_cambiada.emit(indice_sala_actual)
	for i: int in range(salas.size()):
		sala_actualizada.emit(i)


func _crear_sala_por_defecto(id_sala: int) -> Dictionary:
	var idx: int = UtilidadesJuego.sanear_entero(id_sala, 0, MAX_SALAS - 1)
	var pcs_iniciales: Array[int] = [1, 0, 0, 0]
	var racks_iniciales: Array[int] = [0, 0, 0, 0]
	return {
		"id": idx,
		"nombre": NOMBRES_SALAS[idx],
		"nivel": 1,
		"rango_contrato": "D",
		"cliente": "Startup Local",
		"pcs": pcs_iniciales,
		"racks": racks_iniciales,
		"nivel_ups": 1,
		"nivel_clima": 1,
		"consumo_watts": 140.0,
		"capacidad_watts": CAPACIDAD_BASE_UPS,
		"temperatura_c": TEMP_BASE_SALA,
	}


func _sanear_diccionario_sala(raw: Dictionary, indice: int) -> Dictionary:
	var sala: Dictionary = _crear_sala_por_defecto(indice)
	var raw_nivel: Variant = raw.get("nivel", 1)
	sala["nivel"] = UtilidadesJuego.sanear_entero(int(raw_nivel) if (raw_nivel is int or raw_nivel is float) else 1, 1)

	var raw_rango: Variant = raw.get("rango_contrato", "D")
	var rango_str: String = str(raw_rango) if raw_rango is String else "D"
	sala["rango_contrato"] = rango_str if RANGOS_CONTRATO.has(rango_str) else "D"

	var raw_cliente: Variant = raw.get("cliente", "Startup Local")
	var cliente_str: String = str(raw_cliente).strip_edges() if raw_cliente is String else "Startup Local"
	sala["cliente"] = cliente_str if not cliente_str.is_empty() else "Startup Local"

	sala["pcs"] = _sanear_slots(raw.get("pcs", [1, 0, 0, 0]), MAX_PCS_POR_SALA, indice == 0)
	sala["racks"] = _sanear_slots(raw.get("racks", [0, 0, 0, 0]), MAX_RACKS_POR_SALA, false)

	var raw_ups: Variant = raw.get("nivel_ups", 1)
	sala["nivel_ups"] = UtilidadesJuego.sanear_entero(int(raw_ups) if (raw_ups is int or raw_ups is float) else 1, 1)

	var raw_clima: Variant = raw.get("nivel_clima", 1)
	sala["nivel_clima"] = UtilidadesJuego.sanear_entero(int(raw_clima) if (raw_clima is int or raw_clima is float) else 1, 1)

	_actualizar_metricas_sala(sala)
	return sala


func _sanear_slots(raw_slots: Variant, tamanio: int, garantizar_primero: bool) -> Array[int]:
	var resultado: Array[int] = []
	resultado.resize(tamanio)
	resultado.fill(0)
	if raw_slots is Array:
		var arr: Array = raw_slots as Array
		for i: int in range(mini(arr.size(), tamanio)):
			var val: Variant = arr[i]
			if val is int or val is float:
				resultado[i] = UtilidadesJuego.sanear_entero(int(val), 0)
	if garantizar_primero and resultado[0] < 1:
		resultado[0] = 1
	return resultado


func _actualizar_metricas_sala(sala: Dictionary) -> void:
	var suma_pcs: int = _sumar_niveles(sala.get("pcs", []) as Array)
	var suma_racks: int = _sumar_niveles(sala.get("racks", []) as Array)
	var nivel_ups: int = UtilidadesJuego.sanear_entero(int(sala.get("nivel_ups", 1)), 1)
	var nivel_clima: int = UtilidadesJuego.sanear_entero(int(sala.get("nivel_clima", 1)), 1)

	var consumo: float = UtilidadesJuego.sanear_flotante(
		WATTS_BASE_SALA + float(suma_pcs) * WATTS_POR_PC + float(suma_racks) * WATTS_POR_RACK,
		0.0
	)
	var capacidad: float = UtilidadesJuego.sanear_flotante(
		CAPACIDAD_BASE_UPS + float(nivel_ups - 1) * CAPACIDAD_POR_NIVEL_UPS,
		0.0
	)
	var exceso_calor: float = maxf(0.0, (consumo - (WATTS_BASE_SALA + WATTS_POR_PC)) * FACTOR_CALOR_WATT)
	var temperatura: float = UtilidadesJuego.sanear_flotante(
		TEMP_BASE_SALA + exceso_calor - float(nivel_clima - 1) * ENFRIAMIENTO_POR_CLIMA,
		10.0,
		120.0
	)

	sala["consumo_watts"] = consumo
	sala["capacidad_watts"] = capacidad
	sala["temperatura_c"] = temperatura


func _calcular_produccion_sala(sala: Dictionary) -> float:
	var produccion: float = 0.0
	for nivel_pc: int in (sala.get("pcs", []) as Array):
		if nivel_pc > 0:
			produccion += UtilidadesJuego.calcular_produccion_escalada(PRODUCCION_BASE_PC, nivel_pc)
	for nivel_rack: int in (sala.get("racks", []) as Array):
		if nivel_rack > 0:
			produccion += UtilidadesJuego.calcular_produccion_escalada(PRODUCCION_BASE_RACK, nivel_rack)

	var rango: String = str(sala.get("rango_contrato", "D"))
	var bono_rango: float = float(BONOS_CONTRATO.get(rango, 1.0))
	produccion *= bono_rango

	var consumo: float = float(sala.get("consumo_watts", 0.0))
	var capacidad: float = float(sala.get("capacidad_watts", CAPACIDAD_BASE_UPS))
	var temperatura: float = float(sala.get("temperatura_c", TEMP_BASE_SALA))
	if consumo > capacidad or temperatura > TEMP_UMBRAL_SOBRECALENTAMIENTO:
		produccion *= PENALIZACION_FALLA

	return UtilidadesJuego.sanear_flotante(produccion, 0.0)


func _sumar_niveles(slots: Array) -> int:
	var total: int = 0
	for nivel_slot: Variant in slots:
		if nivel_slot is int or nivel_slot is float:
			total += UtilidadesJuego.sanear_entero(int(nivel_slot), 0)
	return total
