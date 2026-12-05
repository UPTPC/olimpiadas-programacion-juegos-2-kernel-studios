class_name SalaDataCenter
extends Node2D
## Escena lógica y visual isométrica 2.5D de una sala del Piso 1 (Data Center).
## Instanciable para Sala A..F; se sincroniza con GestorSalas y GestorEconomia sin duplicar estado.

signal sala_penalizada_cambiada(penalizada: bool)
signal produccion_local_calculada(produccion_ps: float)

const H_ANCHO_PISO: float = 315.0
const H_ALTO_PISO: float = 158.0
const ORIGEN_ISO_Y: float = -185.0
const ALTURA_PARED: float = 128.0

@export var seguir_sala_actual_global: bool = true
@export_range(0, 5) var indice_sala: int = 0

var _penalizada_actual: bool = false
var _slots_pc: Array[EspacioEquipo] = []
var _slots_rack: Array[EspacioEquipo] = []

@onready var contenedor_pcs: Node2D = $ContenedorPCs
@onready var contenedor_racks: Node2D = $ContenedorRacks
@onready var cuarto_tecnico: CuartoTecnicoAnexo = $CuartoTecnico
@onready var etiqueta_titulo_sala: Label = $EtiquetaTituloSala
@onready var etiqueta_alerta: Label = $EtiquetaAlerta
@onready var boton_mejorar_sala: Button = $BotonMejorarSala


func _ready() -> void:
	if seguir_sala_actual_global:
		indice_sala = GestorSalas.indice_sala_actual

	_recolectar_y_conectar_slots()

	if cuarto_tecnico != null:
		cuarto_tecnico.mejora_sistema_solicitada.connect(_on_mejora_sistema_solicitada)
	if boton_mejorar_sala != null:
		boton_mejorar_sala.pressed.connect(_on_boton_mejorar_sala_pressed)

	GestorSalas.sala_seleccionada_cambiada.connect(_on_sala_seleccionada_cambiada)
	GestorSalas.sala_actualizada.connect(_on_sala_actualizada)
	GestorEconomia.economia_actualizada.connect(_on_economia_actualizada)

	refrescar_vista()


## Configura explícitamente el índice de sala (0=Sala A .. 5=Sala F) y refresca la vista.
func configurar_sala(nuevo_indice: int) -> void:
	seguir_sala_actual_global = false
	indice_sala = UtilidadesJuego.sanear_entero(nuevo_indice, 0, GestorSalas.MAX_SALAS - 1)
	refrescar_vista()


## Sincroniza todos los slots, cuarto técnico, hitos visuales y métricas con GestorSalas.
func refrescar_vista() -> void:
	if indice_sala < 0 or indice_sala >= GestorSalas.salas.size():
		return

	var sala: Dictionary = GestorSalas.salas[indice_sala]
	var resumen: Dictionary = SimulacionSalaDataCenter.obtener_resumen_sala(sala)
	var penalizada: bool = bool(resumen.get("penalizada", false))
	var bono_contrato: float = float(resumen.get("bono_contrato", 1.0))
	var creditos_actuales: float = GestorEconomia.creditos

	var nivel_sala: int = UtilidadesJuego.sanear_entero(int(sala.get("nivel", 1)), 1, SimulacionSalaDataCenter.MAX_NIVEL_SALA)
	var hito_sala: int = UtilidadesJuego.obtener_hito_visual(nivel_sala)
	var nombre_hito: String = SimulacionSalaDataCenter.obtener_nombre_hito(nivel_sala)
	var nombre_sala: String = str(sala.get("nombre", "Sala A"))
	var rango: String = str(sala.get("rango_contrato", "D"))
	var cliente: String = str(sala.get("cliente", "Startup Local"))

	if etiqueta_titulo_sala != null:
		etiqueta_titulo_sala.text = "%s · Nv.%d (%s · Hito %d) | %s [%s]" % [
			nombre_sala,
			nivel_sala,
			nombre_hito,
			hito_sala,
			cliente,
			rango,
		]

	if etiqueta_alerta != null:
		etiqueta_alerta.visible = penalizada
		if penalizada:
			var motivos: Array[String] = []
			if bool(resumen.get("sobrecarga_electrica", false)):
				motivos.append("SOBRECARGA UPS")
			if bool(resumen.get("sobrecalentamiento", false)):
				motivos.append("EXCESO DE CALOR")
			etiqueta_alerta.text = "ALERTA (%s): Eficiencia al 50%%" % " + ".join(motivos)

	if boton_mejorar_sala != null:
		if nivel_sala >= SimulacionSalaDataCenter.MAX_NIVEL_SALA:
			boton_mejorar_sala.text = "Sala Nv. MÁX"
			boton_mejorar_sala.disabled = true
		else:
			var costo_sala: float = SimulacionSalaDataCenter.calcular_costo_nivel_sala(nivel_sala)
			boton_mejorar_sala.text = "Subir Sala Nv.%d (%s)" % [
				nivel_sala + 1,
				UtilidadesJuego.formatear_dinero(costo_sala),
			]
			boton_mejorar_sala.disabled = creditos_actuales < costo_sala

	var pcs: Array = sala.get("pcs", [1, 0, 0, 0]) as Array
	for i: int in range(mini(_slots_pc.size(), pcs.size())):
		_slots_pc[i].actualizar_estado(int(pcs[i]), creditos_actuales, penalizada, bono_contrato)

	var racks: Array = sala.get("racks", [0, 0, 0, 0]) as Array
	for i: int in range(mini(_slots_rack.size(), racks.size())):
		_slots_rack[i].actualizar_estado(int(racks[i]), creditos_actuales, penalizada, bono_contrato)

	if cuarto_tecnico != null:
		cuarto_tecnico.actualizar_estado(sala, creditos_actuales)

	if penalizada != _penalizada_actual:
		_penalizada_actual = penalizada
		sala_penalizada_cambiada.emit(penalizada)

	produccion_local_calculada.emit(float(resumen.get("produccion_ps", 0.0)))
	queue_redraw()


func _draw() -> void:
	var sala: Dictionary = (
		GestorSalas.salas[indice_sala]
		if indice_sala >= 0 and indice_sala < GestorSalas.salas.size()
		else {}
	)
	var nivel_sala: int = UtilidadesJuego.sanear_entero(int(sala.get("nivel", 1)), 1, SimulacionSalaDataCenter.MAX_NIVEL_SALA)
	var hito: int = UtilidadesJuego.obtener_hito_visual(nivel_sala)
	var paleta: Dictionary = SimulacionSalaDataCenter.obtener_paleta_hito(nivel_sala)

	var v_arriba: Vector2 = Vector2(0.0, ORIGEN_ISO_Y)
	var v_derecha: Vector2 = Vector2(H_ANCHO_PISO, ORIGEN_ISO_Y + H_ALTO_PISO)
	var v_abajo: Vector2 = Vector2(0.0, ORIGEN_ISO_Y + H_ALTO_PISO * 2.0)
	var v_izquierda: Vector2 = Vector2(-H_ANCHO_PISO, ORIGEN_ISO_Y + H_ALTO_PISO)

	var desplazamiento_pared: Vector2 = Vector2(0.0, -ALTURA_PARED)

	# Paredes traseras isométricas
	var pared_izq: PackedVector2Array = PackedVector2Array([
		v_izquierda,
		v_arriba,
		v_arriba + desplazamiento_pared,
		v_izquierda + desplazamiento_pared,
	])
	var pared_der: PackedVector2Array = PackedVector2Array([
		v_arriba,
		v_derecha,
		v_derecha + desplazamiento_pared,
		v_arriba + desplazamiento_pared,
	])
	draw_colored_polygon(pared_izq, paleta["pared_izq"] as Color)
	draw_colored_polygon(pared_der, paleta["pared_der"] as Color)

	# Detalles arquitectónicos en paredes según Hito Visual (1: provisional, 2: pro, 3: industrial)
	var color_acento: Color = paleta["acento"] as Color
	if hito == 1:
		# Tubería/cableado provisional expuesto
		draw_line(v_izquierda + Vector2(20.0, -48.0), v_arriba + Vector2(-10.0, -56.0), Color(0.45, 0.40, 0.34, 0.9), 3.0)
	elif hito == 2:
		# Paneles acústicos + franja LED profesional
		draw_line(v_izquierda + Vector2(12.0, -ALTURA_PARED * 0.72), v_arriba + Vector2(-6.0, -ALTURA_PARED * 0.72), color_acento, 2.5)
		draw_line(v_arriba + Vector2(6.0, -ALTURA_PARED * 0.72), v_derecha + Vector2(-12.0, -ALTURA_PARED * 0.72), color_acento, 2.5)
	else:
		# Iluminación industrial doble neón y refuerzos verticales
		draw_line(v_izquierda + Vector2(8.0, -ALTURA_PARED * 0.85), v_arriba + Vector2(0.0, -ALTURA_PARED * 0.85), color_acento, 3.0)
		draw_line(v_arriba + Vector2(0.0, -ALTURA_PARED * 0.85), v_derecha + Vector2(-8.0, -ALTURA_PARED * 0.85), color_acento, 3.0)
		draw_line(v_izquierda + Vector2(8.0, -24.0), v_arriba + Vector2(0.0, -24.0), color_acento * Color(1, 1, 1, 0.45), 2.0)
		draw_line(v_arriba + Vector2(0.0, -24.0), v_derecha + Vector2(-8.0, -24.0), color_acento * Color(1, 1, 1, 0.45), 2.0)

	# Piso isométrico y cuadrícula técnica
	var piso: PackedVector2Array = PackedVector2Array([v_arriba, v_derecha, v_abajo, v_izquierda])
	draw_colored_polygon(piso, paleta["piso"] as Color)

	var color_grid: Color = (paleta["borde"] as Color) * Color(1.0, 1.0, 1.0, 0.25 if hito == 1 else 0.42)
	for paso: int in range(1, 5):
		var t: float = float(paso) / 5.0
		var a1: Vector2 = v_arriba.lerp(v_derecha, t)
		var b1: Vector2 = v_izquierda.lerp(v_abajo, t)
		draw_line(a1, b1, color_grid, 1.0)
		var a2: Vector2 = v_arriba.lerp(v_izquierda, t)
		var b2: Vector2 = v_derecha.lerp(v_abajo, t)
		draw_line(a2, b2, color_grid, 1.0)

	# Contorno principal del piso
	var color_borde_piso: Color = Color(0.95, 0.30, 0.25, 0.95) if _penalizada_actual else (paleta["borde"] as Color)
	for i: int in range(piso.size()):
		draw_line(piso[i], piso[(i + 1) % piso.size()], color_borde_piso, 2.2)

	# Conductos de energía y enfriamiento hacia el Cuarto Técnico Anexo
	draw_line(Vector2(-70.0, 96.0), Vector2(-70.0, 170.0), Color(0.95, 0.72, 0.22, 0.8), 3.0)
	draw_line(Vector2(70.0, 96.0), Vector2(70.0, 170.0), Color(0.24, 0.88, 0.92, 0.8), 3.0)


func _recolectar_y_conectar_slots() -> void:
	_slots_pc.clear()
	_slots_rack.clear()

	if contenedor_pcs != null:
		for hijo: Node in contenedor_pcs.get_children():
			if hijo is EspacioEquipo:
				var slot_pc: EspacioEquipo = hijo as EspacioEquipo
				slot_pc.tipo_slot = "pc"
				slot_pc.indice_slot = _slots_pc.size()
				slot_pc.clic_activo_solicitado.connect(_on_slot_clic_activo)
				slot_pc.mejora_solicitada.connect(_on_slot_mejora_solicitada)
				_slots_pc.append(slot_pc)

	if contenedor_racks != null:
		for hijo: Node in contenedor_racks.get_children():
			if hijo is EspacioEquipo:
				var slot_rack: EspacioEquipo = hijo as EspacioEquipo
				slot_rack.tipo_slot = "rack"
				slot_rack.indice_slot = _slots_rack.size()
				slot_rack.clic_activo_solicitado.connect(_on_slot_clic_activo)
				slot_rack.mejora_solicitada.connect(_on_slot_mejora_solicitada)
				_slots_rack.append(slot_rack)


func _on_slot_clic_activo(tipo_slot: String, indice_slot: int) -> void:
	if tipo_slot != "pc":
		return
	var ganancia: float = SimulacionSalaDataCenter.ejecutar_clic_pc(indice_sala, indice_slot)
	if ganancia > 0.0 and indice_slot >= 0 and indice_slot < _slots_pc.size():
		_slots_pc[indice_slot].mostrar_feedback_clic(ganancia)


func _on_slot_mejora_solicitada(tipo_slot: String, indice_slot: int) -> void:
	SimulacionSalaDataCenter.intentar_mejorar_slot(indice_sala, tipo_slot, indice_slot)


func _on_mejora_sistema_solicitada(sistema: String) -> void:
	SimulacionSalaDataCenter.intentar_mejorar_cuarto_tecnico(indice_sala, sistema)


func _on_boton_mejorar_sala_pressed() -> void:
	SimulacionSalaDataCenter.intentar_mejorar_nivel_sala(indice_sala)


func _on_sala_seleccionada_cambiada(nuevo_indice: int) -> void:
	if seguir_sala_actual_global:
		indice_sala = nuevo_indice
		refrescar_vista()


func _on_sala_actualizada(indice_actualizado: int) -> void:
	if indice_actualizado == indice_sala:
		refrescar_vista()


func _on_economia_actualizada(_creditos: float, _gemas: int, _ingresos_ps: float) -> void:
	refrescar_vista()
