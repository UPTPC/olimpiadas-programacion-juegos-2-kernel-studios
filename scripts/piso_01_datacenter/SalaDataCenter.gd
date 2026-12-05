class_name SalaDataCenter
extends Node2D
## Escena lógica y visual isométrica 2.5D de una sala del Piso 1 (Data Center).
## Instanciable para Sala A..F; incluye flujo animado de energía/datos y 3 hitos visuales.

signal sala_penalizada_cambiada(penalizada: bool)
signal produccion_local_calculada(produccion_ps: float)

const H_ANCHO_PISO: float = 315.0
const H_ALTO_PISO: float = 158.0
const ORIGEN_ISO_Y: float = -185.0
const ALTURA_PARED: float = 128.0

@export var seguir_sala_actual_global: bool = true
@export_range(0, 5) var indice_sala: int = 0

var _penalizada_actual: bool = false
var _hito_actual: int = 1
var _fase_flujo: float = 0.0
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
		_estilizar_boton_sala()

	GestorSalas.sala_seleccionada_cambiada.connect(_on_sala_seleccionada_cambiada)
	GestorSalas.sala_actualizada.connect(_on_sala_actualizada)
	GestorEconomia.economia_actualizada.connect(_on_economia_actualizada)

	refrescar_vista()


func _process(delta: float) -> void:
	var velocidad: float = 0.55 if _penalizada_actual else 1.25
	_fase_flujo = fmod(_fase_flujo + delta * velocidad, 1.0)
	queue_redraw()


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
	if hito_sala != _hito_actual:
		_hito_actual = hito_sala
		_animar_transicion_hito()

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

	# Sombra proyectada de toda la plataforma
	var sombra_piso: PackedVector2Array = PackedVector2Array([
		v_arriba + Vector2(0.0, 14.0),
		v_derecha + Vector2(8.0, 14.0),
		v_abajo + Vector2(0.0, 16.0),
		v_izquierda + Vector2(-8.0, 14.0),
	])
	draw_colored_polygon(sombra_piso, Color(0.01, 0.02, 0.04, 0.6))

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

	# Panel de telemetría animado en pared izquierda
	_dibujar_telemetria_pared(v_izquierda, v_arriba, paleta["acento"] as Color)

	# Detalles arquitectónicos según Hito Visual (1: provisional, 2: pro, 3: industrial)
	var color_acento: Color = paleta["acento"] as Color
	if hito == 1:
		draw_line(v_izquierda + Vector2(20.0, -48.0), v_arriba + Vector2(-10.0, -56.0), Color(0.45, 0.40, 0.34, 0.9), 3.0)
	elif hito == 2:
		draw_line(v_izquierda + Vector2(12.0, -ALTURA_PARED * 0.75), v_arriba + Vector2(-6.0, -ALTURA_PARED * 0.75), color_acento, 2.6)
		draw_line(v_arriba + Vector2(6.0, -ALTURA_PARED * 0.75), v_derecha + Vector2(-12.0, -ALTURA_PARED * 0.75), color_acento, 2.6)
	else:
		draw_line(v_izquierda + Vector2(8.0, -ALTURA_PARED * 0.85), v_arriba + Vector2(0.0, -ALTURA_PARED * 0.85), color_acento, 3.2)
		draw_line(v_arriba + Vector2(0.0, -ALTURA_PARED * 0.85), v_derecha + Vector2(-8.0, -ALTURA_PARED * 0.85), color_acento, 3.2)
		draw_line(v_izquierda + Vector2(8.0, -24.0), v_arriba + Vector2(0.0, -24.0), color_acento * Color(1, 1, 1, 0.5), 2.2)
		draw_line(v_arriba + Vector2(0.0, -24.0), v_derecha + Vector2(-8.0, -24.0), color_acento * Color(1, 1, 1, 0.5), 2.2)

	# Piso isométrico y cuadrícula técnica
	var piso: PackedVector2Array = PackedVector2Array([v_arriba, v_derecha, v_abajo, v_izquierda])
	draw_colored_polygon(piso, paleta["piso"] as Color)

	var color_grid: Color = (paleta["borde"] as Color) * Color(1.0, 1.0, 1.0, 0.25 if hito == 1 else 0.42)
	for paso: int in range(1, 5):
		var t: float = float(paso) / 5.0
		draw_line(v_arriba.lerp(v_derecha, t), v_izquierda.lerp(v_abajo, t), color_grid, 1.0)
		draw_line(v_arriba.lerp(v_izquierda, t), v_derecha.lerp(v_abajo, t), color_grid, 1.0)

	# Pasillo central de datos animado entre Racks y PCs
	var inicio_pasillo: Vector2 = v_arriba.lerp(v_abajo, 0.12)
	var fin_pasillo: Vector2 = v_arriba.lerp(v_abajo, 0.88)
	draw_line(inicio_pasillo, fin_pasillo, color_acento * Color(1, 1, 1, 0.35), 2.0)
	_dibujar_paquetes_flujo(inicio_pasillo, fin_pasillo, color_acento, 3)

	# Contorno principal del piso con pulso de alerta si está penalizada
	var pulso_alerta: float = 0.65 + 0.35 * sin(_fase_flujo * TAU * 2.0)
	var color_borde_piso: Color = (
		Color(1.0, 0.28, 0.24, pulso_alerta)
		if _penalizada_actual
		else (paleta["borde"] as Color)
	)
	for i: int in range(piso.size()):
		draw_line(piso[i], piso[(i + 1) % piso.size()], color_borde_piso, 2.5 if _penalizada_actual else 2.2)

	# Conductos animados de energía y enfriamiento hacia el Cuarto Técnico Anexo
	var c_energia: Color = Color(0.95, 0.74, 0.22, 0.88)
	var c_clima: Color = Color(0.24, 0.88, 0.92, 0.88)
	draw_line(Vector2(-70.0, 96.0), Vector2(-70.0, 178.0), c_energia * Color(1, 1, 1, 0.45), 4.0)
	draw_line(Vector2(70.0, 96.0), Vector2(70.0, 178.0), c_clima * Color(1, 1, 1, 0.45), 4.0)
	_dibujar_paquetes_flujo(Vector2(-70.0, 178.0), Vector2(-70.0, 96.0), c_energia, 2)
	_dibujar_paquetes_flujo(Vector2(70.0, 178.0), Vector2(70.0, 96.0), c_clima, 2)


func _dibujar_telemetria_pared(v_izq: Vector2, v_arr: Vector2, color_acento: Color) -> void:
	var centro: Vector2 = v_izq.lerp(v_arr, 0.52) + Vector2(0.0, -ALTURA_PARED * 0.46)
	var fondo: PackedVector2Array = PackedVector2Array([
		centro + Vector2(-28.0, -8.0),
		centro + Vector2(28.0, -34.0),
		centro + Vector2(28.0, -6.0),
		centro + Vector2(-28.0, 20.0),
	])
	draw_colored_polygon(fondo, Color(0.05, 0.08, 0.13, 0.92))
	for i: int in range(4):
		var t: float = float(i + 1) / 5.0
		var base_bar: Vector2 = (centro + Vector2(-24.0, 14.0)).lerp(centro + Vector2(24.0, -10.0), t)
		var altura_bar: float = 8.0 + 10.0 * absf(sin(_fase_flujo * TAU + float(i) * 1.1))
		var c_bar: Color = Color(1.0, 0.3, 0.25, 0.95) if _penalizada_actual else color_acento
		draw_line(base_bar, base_bar + Vector2(0.0, -altura_bar), c_bar, 3.2)


func _dibujar_paquetes_flujo(desde: Vector2, hasta: Vector2, color: Color, cantidad: int) -> void:
	for i: int in range(cantidad):
		var t: float = fmod(_fase_flujo + float(i) / float(cantidad), 1.0)
		var pos: Vector2 = desde.lerp(hasta, t)
		draw_circle(pos, 3.2, color)
		draw_circle(pos, 5.5, color * Color(1, 1, 1, 0.28))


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


func _estilizar_boton_sala() -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.20, 0.34, 0.95)
	normal.border_color = Color(0.32, 0.72, 1.0, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.18, 0.30, 0.48, 1.0)
	var disabled_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.08, 0.10, 0.15, 0.75)
	disabled_sb.border_color = Color(0.24, 0.28, 0.34, 0.5)
	boton_mejorar_sala.add_theme_stylebox_override("normal", normal)
	boton_mejorar_sala.add_theme_stylebox_override("hover", hover)
	boton_mejorar_sala.add_theme_stylebox_override("pressed", hover)
	boton_mejorar_sala.add_theme_stylebox_override("disabled", disabled_sb)


func _animar_transicion_hito() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.03, 1.03), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
