class_name SimulacionSalaDataCenter
extends RefCounted
## Lógica pura y helpers centralizados para el Piso 1 (Data Center) — Principio DRY.
## Todas las operaciones económicas y de sala pasan por GestorEconomia, GestorSalas y UtilidadesJuego.

const MAX_NIVEL_EQUIPO: int = 10
const MAX_NIVEL_SALA: int = 10
const MAX_NIVEL_CUARTO_TECNICO: int = 250

const COSTO_BASE_PC: float = 120.0
const FACTOR_COSTO_PC: float = 1.65
const COSTO_BASE_RACK: float = 420.0
const FACTOR_COSTO_RACK: float = 1.75
const COSTO_BASE_UPS: float = 250.0
const FACTOR_COSTO_UPS: float = 1.4
const COSTO_BASE_CLIMA: float = 220.0
const FACTOR_COSTO_CLIMA: float = 1.35
const COSTO_BASE_NIVEL_SALA: float = 500.0
const FACTOR_COSTO_NIVEL_SALA: float = 1.9

const GANANCIA_CLIC_BASE_PC: float = 5.0
const FACTOR_CLIC_PC: float = 1.35

const PALETAS_HITO: Dictionary = {
	1: {
		"nombre": "Casero / Provisional",
		"pared_izq": Color(0.28, 0.25, 0.24, 1.0),
		"pared_der": Color(0.22, 0.20, 0.19, 1.0),
		"piso": Color(0.18, 0.19, 0.21, 1.0),
		"borde": Color(0.48, 0.42, 0.36, 1.0),
		"acento": Color(0.95, 0.68, 0.28, 1.0),
		"equipo_base": Color(0.55, 0.48, 0.40, 1.0),
		"equipo_luz": Color(0.35, 0.85, 0.45, 1.0),
	},
	2: {
		"nombre": "Profesional",
		"pared_izq": Color(0.15, 0.21, 0.30, 1.0),
		"pared_der": Color(0.11, 0.16, 0.24, 1.0),
		"piso": Color(0.12, 0.17, 0.25, 1.0),
		"borde": Color(0.28, 0.56, 0.82, 1.0),
		"acento": Color(0.25, 0.72, 1.0, 1.0),
		"equipo_base": Color(0.24, 0.31, 0.42, 1.0),
		"equipo_luz": Color(0.25, 0.80, 1.0, 1.0),
	},
	3: {
		"nombre": "Industrial",
		"pared_izq": Color(0.10, 0.12, 0.18, 1.0),
		"pared_der": Color(0.07, 0.09, 0.14, 1.0),
		"piso": Color(0.08, 0.11, 0.17, 1.0),
		"borde": Color(0.18, 0.92, 0.86, 1.0),
		"acento": Color(0.18, 0.96, 0.84, 1.0),
		"equipo_base": Color(0.16, 0.20, 0.28, 1.0),
		"equipo_luz": Color(1.0, 0.82, 0.24, 1.0),
	},
}


## Calcula el costo para instalar (nivel_actual == 0) o mejorar una PC / Servidor Base.
static func calcular_costo_pc(nivel_actual: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel_actual, 0, MAX_NIVEL_EQUIPO)
	return UtilidadesJuego.calcular_costo_escalado(COSTO_BASE_PC, nivel_saneado + 1, FACTOR_COSTO_PC)


## Calcula el costo para instalar (nivel_actual == 0) o mejorar un Rack Principal.
static func calcular_costo_rack(nivel_actual: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel_actual, 0, MAX_NIVEL_EQUIPO)
	return UtilidadesJuego.calcular_costo_escalado(COSTO_BASE_RACK, nivel_saneado + 1, FACTOR_COSTO_RACK)


## Calcula el costo de mejora del sistema eléctrico UPS.
static func calcular_costo_ups(nivel_actual: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel_actual, 1, MAX_NIVEL_CUARTO_TECNICO)
	return UtilidadesJuego.calcular_costo_escalado(COSTO_BASE_UPS, nivel_saneado, FACTOR_COSTO_UPS)


## Calcula el costo de mejora del sistema de refrigeración / clima.
static func calcular_costo_clima(nivel_actual: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel_actual, 1, MAX_NIVEL_CUARTO_TECNICO)
	return UtilidadesJuego.calcular_costo_escalado(COSTO_BASE_CLIMA, nivel_saneado, FACTOR_COSTO_CLIMA)


## Calcula el costo de evolución estructural de la sala (desbloquea hitos visuales de paredes).
static func calcular_costo_nivel_sala(nivel_actual: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel_actual, 1, MAX_NIVEL_SALA)
	return UtilidadesJuego.calcular_costo_escalado(COSTO_BASE_NIVEL_SALA, nivel_saneado, FACTOR_COSTO_NIVEL_SALA)


## Calcula la producción base por segundo de una PC según su nivel.
static func calcular_produccion_pc(nivel: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel, 0, MAX_NIVEL_EQUIPO)
	if nivel_saneado <= 0:
		return 0.0
	return UtilidadesJuego.calcular_produccion_escalada(GestorSalas.PRODUCCION_BASE_PC, nivel_saneado)


## Calcula la producción base por segundo de un Rack según su nivel.
static func calcular_produccion_rack(nivel: int) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel, 0, MAX_NIVEL_EQUIPO)
	if nivel_saneado <= 0:
		return 0.0
	return UtilidadesJuego.calcular_produccion_escalada(GestorSalas.PRODUCCION_BASE_RACK, nivel_saneado)


## Calcula la ganancia activa por clic/tap sobre una PC operativa.
static func calcular_ganancia_clic_pc(nivel: int, bono_contrato: float = 1.0, penalizada: bool = false) -> float:
	var nivel_saneado: int = UtilidadesJuego.sanear_entero(nivel, 0, MAX_NIVEL_EQUIPO)
	if nivel_saneado <= 0:
		return 0.0
	var base: float = UtilidadesJuego.calcular_produccion_escalada(GANANCIA_CLIC_BASE_PC, nivel_saneado, FACTOR_CLIC_PC)
	var factor_penalizacion: float = GestorSalas.PENALIZACION_FALLA if penalizada else 1.0
	return UtilidadesJuego.sanear_flotante(base * bono_contrato * factor_penalizacion, 0.0)


## Devuelve las métricas completas de una sala (producción efectiva, eficiencia y alertas).
static func obtener_resumen_sala(sala: Dictionary) -> Dictionary:
	if sala.is_empty():
		return {
			"produccion_ps": 0.0,
			"consumo_watts": 0.0,
			"capacidad_watts": GestorSalas.CAPACIDAD_BASE_UPS,
			"temperatura_c": GestorSalas.TEMP_BASE_SALA,
			"sobrecarga_electrica": false,
			"sobrecalentamiento": false,
			"penalizada": false,
			"eficiencia": 1.0,
			"bono_contrato": 1.0,
		}

	var produccion: float = 0.0
	var pcs: Array = sala.get("pcs", []) as Array
	for nivel_pc: Variant in pcs:
		if nivel_pc is int or nivel_pc is float:
			produccion += calcular_produccion_pc(int(nivel_pc))

	var racks: Array = sala.get("racks", []) as Array
	for nivel_rack: Variant in racks:
		if nivel_rack is int or nivel_rack is float:
			produccion += calcular_produccion_rack(int(nivel_rack))

	var rango: String = str(sala.get("rango_contrato", "D"))
	var bono_contrato: float = float(GestorSalas.BONOS_CONTRATO.get(rango, 1.0))
	produccion *= bono_contrato

	var consumo: float = UtilidadesJuego.sanear_flotante(float(sala.get("consumo_watts", 0.0)), 0.0)
	var capacidad: float = UtilidadesJuego.sanear_flotante(float(sala.get("capacidad_watts", GestorSalas.CAPACIDAD_BASE_UPS)), 0.0)
	var temperatura: float = UtilidadesJuego.sanear_flotante(float(sala.get("temperatura_c", GestorSalas.TEMP_BASE_SALA)), 10.0, 120.0)

	var sobrecarga: bool = consumo > capacidad
	var sobrecalentamiento: bool = temperatura > GestorSalas.TEMP_UMBRAL_SOBRECALENTAMIENTO
	var penalizada: bool = sobrecarga or sobrecalentamiento
	var eficiencia: float = GestorSalas.PENALIZACION_FALLA if penalizada else 1.0
	produccion = UtilidadesJuego.sanear_flotante(produccion * eficiencia, 0.0)

	return {
		"produccion_ps": produccion,
		"consumo_watts": consumo,
		"capacidad_watts": capacidad,
		"temperatura_c": temperatura,
		"sobrecarga_electrica": sobrecarga,
		"sobrecalentamiento": sobrecalentamiento,
		"penalizada": penalizada,
		"eficiencia": eficiencia,
		"bono_contrato": bono_contrato,
	}


## Devuelve la paleta de colores correspondiente al hito visual (1, 2 o 3).
static func obtener_paleta_hito(nivel: int) -> Dictionary:
	var hito: int = UtilidadesJuego.obtener_hito_visual(nivel)
	return PALETAS_HITO.get(hito, PALETAS_HITO[1]) as Dictionary


## Devuelve la etiqueta legible del hito visual según nivel.
static func obtener_nombre_hito(nivel: int) -> String:
	var paleta: Dictionary = obtener_paleta_hito(nivel)
	return str(paleta.get("nombre", "Casero / Provisional"))


## Intenta comprar o mejorar un slot (PC o Rack) de la sala usando GestorEconomia y GestorSalas.
static func intentar_mejorar_slot(indice_sala: int, tipo_slot: String, indice_slot: int) -> bool:
	if not _es_indice_sala_valido(indice_sala):
		return false
	var sala: Dictionary = GestorSalas.salas[indice_sala]
	var es_pc: bool = (tipo_slot == "pc")
	var clave: String = "pcs" if es_pc else "racks"
	var limite: int = GestorSalas.MAX_PCS_POR_SALA if es_pc else GestorSalas.MAX_RACKS_POR_SALA
	if indice_slot < 0 or indice_slot >= limite:
		return false

	var slots: Array = sala.get(clave, []) as Array
	if indice_slot >= slots.size():
		return false

	var nivel_actual: int = UtilidadesJuego.sanear_entero(int(slots[indice_slot]), 0, MAX_NIVEL_EQUIPO)
	if nivel_actual >= MAX_NIVEL_EQUIPO:
		return false

	var costo: float = calcular_costo_pc(nivel_actual) if es_pc else calcular_costo_rack(nivel_actual)
	var identificador: String = "sala_%d_%s_%d_nv%d" % [indice_sala, tipo_slot, indice_slot, nivel_actual + 1]
	if not GestorEconomia.gastar_creditos(costo, tipo_slot, identificador):
		return false

	slots[indice_slot] = UtilidadesJuego.sanear_entero(nivel_actual + 1, 1, MAX_NIVEL_EQUIPO)
	GestorSalas.recalcular_metricas_globales()
	GestorSalas.sala_actualizada.emit(indice_sala)
	return true


## Intenta mejorar el UPS o Clima del Cuarto Técnico Anexo usando GestorEconomia y GestorSalas.
static func intentar_mejorar_cuarto_tecnico(indice_sala: int, sistema: String) -> bool:
	if not _es_indice_sala_valido(indice_sala):
		return false
	if sistema != "ups" and sistema != "clima":
		return false

	var sala: Dictionary = GestorSalas.salas[indice_sala]
	var clave: String = "nivel_ups" if sistema == "ups" else "nivel_clima"
	var nivel_actual: int = UtilidadesJuego.sanear_entero(int(sala.get(clave, 1)), 1, MAX_NIVEL_CUARTO_TECNICO)
	if nivel_actual >= MAX_NIVEL_CUARTO_TECNICO:
		return false

	var costo: float = calcular_costo_ups(nivel_actual) if sistema == "ups" else calcular_costo_clima(nivel_actual)
	var identificador: String = "sala_%d_%s_nv%d" % [indice_sala, sistema, nivel_actual + 1]
	if not GestorEconomia.gastar_creditos(costo, sistema, identificador):
		return false

	sala[clave] = UtilidadesJuego.sanear_entero(nivel_actual + 1, 1, MAX_NIVEL_CUARTO_TECNICO)
	GestorSalas.recalcular_metricas_globales()
	GestorSalas.sala_actualizada.emit(indice_sala)
	return true


## Intenta mejorar el nivel estructural de la sala (cambia hito visual de paredes 1-3, 4-7, 8+).
static func intentar_mejorar_nivel_sala(indice_sala: int) -> bool:
	if not _es_indice_sala_valido(indice_sala):
		return false
	var sala: Dictionary = GestorSalas.salas[indice_sala]
	var nivel_actual: int = UtilidadesJuego.sanear_entero(int(sala.get("nivel", 1)), 1, MAX_NIVEL_SALA)
	if nivel_actual >= MAX_NIVEL_SALA:
		return false

	var costo: float = calcular_costo_nivel_sala(nivel_actual)
	var identificador: String = "sala_%d_nivel_%d" % [indice_sala, nivel_actual + 1]
	if not GestorEconomia.gastar_creditos(costo, "nivel_sala", identificador):
		return false

	sala["nivel"] = UtilidadesJuego.sanear_entero(nivel_actual + 1, 1, MAX_NIVEL_SALA)
	GestorSalas.recalcular_metricas_globales()
	GestorSalas.sala_actualizada.emit(indice_sala)
	return true


## Ejecuta un clic/tap activo sobre una PC operativa y acredita créditos en GestorEconomia.
static func ejecutar_clic_pc(indice_sala: int, indice_slot: int) -> float:
	if not _es_indice_sala_valido(indice_sala):
		return 0.0
	var sala: Dictionary = GestorSalas.salas[indice_sala]
	var pcs: Array = sala.get("pcs", []) as Array
	if indice_slot < 0 or indice_slot >= pcs.size():
		return 0.0

	var nivel_pc: int = UtilidadesJuego.sanear_entero(int(pcs[indice_slot]), 0, MAX_NIVEL_EQUIPO)
	if nivel_pc <= 0:
		return 0.0

	var resumen: Dictionary = obtener_resumen_sala(sala)
	var ganancia: float = calcular_ganancia_clic_pc(
		nivel_pc,
		float(resumen.get("bono_contrato", 1.0)),
		bool(resumen.get("penalizada", false))
	)
	if ganancia > 0.0:
		GestorEconomia.agregar_creditos(ganancia)
	return ganancia


static func _es_indice_sala_valido(indice_sala: int) -> bool:
	return indice_sala >= 0 and indice_sala < GestorSalas.salas.size()
