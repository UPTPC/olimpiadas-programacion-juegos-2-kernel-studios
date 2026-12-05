extends Control
## Controlador de la escena demo interactiva del Piso 1 (Eliel).
## Incluye estilizado tech oscuro y controles de prueba rápida sin tocar Core ni UI oficial.

const ANCHO_REFERENCIA: float = 720.0
const ALTO_REFERENCIA: float = 1280.0

@onready var contenedor_mundo: Node2D = $ContenedorMundo
@onready var sala_datacenter: SalaDataCenter = $ContenedorMundo/SalaDataCenter

@onready var panel_superior: PanelContainer = $PanelSuperior
@onready var panel_inferior: PanelContainer = $PanelInferior
@onready var etiqueta_creditos: Label = $PanelSuperior/Margen/VBox/FilaPrincipal/EtiquetaCreditos
@onready var etiqueta_ingresos: Label = $PanelSuperior/Margen/VBox/FilaPrincipal/EtiquetaIngresos
@onready var etiqueta_energia: Label = $PanelSuperior/Margen/VBox/FilaTecnica/EtiquetaEnergia
@onready var etiqueta_clima: Label = $PanelSuperior/Margen/VBox/FilaTecnica/EtiquetaClima
@onready var etiqueta_estado_demo: Label = $PanelInferior/Margen/VBox/EtiquetaFeedback

@onready var contenedor_botones_salas: HBoxContainer = $PanelInferior/Margen/VBox/FilaSalas
@onready var boton_desbloquear_sala: Button = $PanelInferior/Margen/VBox/FilaAcciones/BotonDesbloquearSala
@onready var boton_ciclar_contrato: Button = $PanelInferior/Margen/VBox/FilaAcciones/BotonCiclarContrato
@onready var boton_inyectar_test: Button = $PanelInferior/Margen/VBox/FilaPruebas/BotonInyectarTest
@onready var boton_simular_minuto: Button = $PanelInferior/Margen/VBox/FilaPruebas/BotonSimularMinuto
@onready var boton_reiniciar_demo: Button = $PanelInferior/Margen/VBox/FilaPruebas/BotonReiniciarDemo


func _ready() -> void:
	get_viewport().size_changed.connect(_actualizar_layout_responsive)
	_actualizar_layout_responsive()
	_aplicar_estilo_paneles()

	GestorEconomia.economia_actualizada.connect(_on_economia_actualizada)
	GestorEconomia.compra_realizada.connect(_on_compra_realizada)
	GestorEconomia.fondos_insuficientes.connect(_on_fondos_insuficientes)
	GestorSalas.sala_seleccionada_cambiada.connect(_on_sala_cambiada)
	GestorSalas.sala_actualizada.connect(_on_sala_cambiada)
	GestorSalas.nueva_sala_desbloqueada.connect(_on_nueva_sala_desbloqueada)

	if boton_desbloquear_sala != null:
		boton_desbloquear_sala.pressed.connect(_on_boton_desbloquear_sala_pressed)
		_estilizar_boton_demo(boton_desbloquear_sala, Color(0.32, 0.82, 1.0, 0.9))
	if boton_ciclar_contrato != null:
		boton_ciclar_contrato.pressed.connect(_on_boton_ciclar_contrato_pressed)
		_estilizar_boton_demo(boton_ciclar_contrato, Color(0.58, 0.72, 1.0, 0.9))
	if boton_inyectar_test != null:
		boton_inyectar_test.pressed.connect(_on_boton_inyectar_test_pressed)
		_estilizar_boton_demo(boton_inyectar_test, Color(0.35, 0.95, 0.62, 0.85))
	if boton_simular_minuto != null:
		boton_simular_minuto.pressed.connect(_on_boton_simular_minuto_pressed)
		_estilizar_boton_demo(boton_simular_minuto, Color(0.95, 0.80, 0.28, 0.85))
	if boton_reiniciar_demo != null:
		boton_reiniciar_demo.pressed.connect(_on_boton_reiniciar_demo_pressed)
		_estilizar_boton_demo(boton_reiniciar_demo, Color(0.96, 0.42, 0.36, 0.85))

	_reconstruir_selector_salas()
	_actualizar_panel_superior()


func _actualizar_layout_responsive() -> void:
	var tamano_viewport: Vector2 = get_viewport_rect().size
	if tamano_viewport.x <= 0.0 or tamano_viewport.y <= 0.0:
		return
	if contenedor_mundo != null:
		contenedor_mundo.position = Vector2(tamano_viewport.x * 0.5, tamano_viewport.y * 0.47)
		var factor_escala: float = minf(
			tamano_viewport.x / ANCHO_REFERENCIA,
			tamano_viewport.y / ALTO_REFERENCIA
		)
		var escala_saneada: float = UtilidadesJuego.sanear_flotante(factor_escala, 0.3, 3.0)
		contenedor_mundo.scale = Vector2(escala_saneada, escala_saneada)


func _reconstruir_selector_salas() -> void:
	if contenedor_botones_salas == null:
		return
	for hijo: Node in contenedor_botones_salas.get_children():
		hijo.queue_free()

	for i: int in range(GestorSalas.salas.size()):
		var btn: Button = Button.new()
		btn.text = GestorSalas.NOMBRES_SALAS[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var es_actual: bool = (i == GestorSalas.indice_sala_actual)
		btn.disabled = es_actual
		_estilizar_boton_demo(btn, Color(0.24, 0.92, 0.88, 1.0) if es_actual else Color(0.32, 0.55, 0.80, 0.8))
		btn.pressed.connect(_on_seleccionar_sala_pressed.bind(i))
		contenedor_botones_salas.add_child(btn)


func _actualizar_panel_superior() -> void:
	var creditos: float = GestorEconomia.creditos
	var ingresos_ps: float = GestorEconomia.obtener_ingresos_efectivos_ps()
	var sala: Dictionary = GestorSalas.obtener_sala_actual()
	var resumen: Dictionary = SimulacionSalaDataCenter.obtener_resumen_sala(sala)

	if etiqueta_creditos != null:
		etiqueta_creditos.text = "Créditos: %s  |  Gemas: %d" % [
			UtilidadesJuego.formatear_dinero(creditos),
			GestorEconomia.gemas,
		]
	if etiqueta_ingresos != null:
		etiqueta_ingresos.text = "+%s/s" % UtilidadesJuego.formatear_dinero(ingresos_ps)
	if etiqueta_energia != null:
		etiqueta_energia.text = "Energía: %s" % UtilidadesJuego.formatear_watts(
			float(resumen.get("consumo_watts", 0.0)),
			float(resumen.get("capacidad_watts", 600.0))
		)
	if etiqueta_clima != null:
		var efic_pct: int = int(round(float(resumen.get("eficiencia", 1.0)) * 100.0))
		etiqueta_clima.text = "Temp: %s | Efic: %d%%" % [
			UtilidadesJuego.formatear_temperatura(float(resumen.get("temperatura_c", 22.2))),
			efic_pct,
		]

	if boton_desbloquear_sala != null:
		if GestorSalas.puede_desbloquear_mas_salas():
			var costo_sala: float = GestorSalas.calcular_costo_siguiente_sala()
			boton_desbloquear_sala.text = "+ Nueva Sala (%s)" % UtilidadesJuego.formatear_dinero(costo_sala)
			boton_desbloquear_sala.disabled = creditos < costo_sala
		else:
			boton_desbloquear_sala.text = "Máx. Salas (6/6)"
			boton_desbloquear_sala.disabled = true

	if boton_ciclar_contrato != null and not sala.is_empty():
		boton_ciclar_contrato.text = "Contrato: Rango %s (x%.2f)" % [
			str(sala.get("rango_contrato", "D")),
			float(resumen.get("bono_contrato", 1.0)),
		]


func _aplicar_estilo_paneles() -> void:
	for panel: PanelContainer in [panel_superior, panel_inferior]:
		if panel == null:
			continue
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.10, 0.16, 0.94)
		sb.border_color = Color(0.22, 0.56, 0.85, 0.85)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(12)
		panel.add_theme_stylebox_override("panel", sb)


func _estilizar_boton_demo(boton: Button, color_acento: Color) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.11, 0.16, 0.25, 0.95)
	normal.border_color = color_acento
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(7)
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.25, 0.38, 1.0)

	var disabled_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.08, 0.11, 0.16, 0.75)
	disabled_sb.border_color = color_acento * Color(1, 1, 1, 0.4)

	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", hover)
	boton.add_theme_stylebox_override("pressed", hover)
	boton.add_theme_stylebox_override("disabled", disabled_sb)


func _on_seleccionar_sala_pressed(indice: int) -> void:
	GestorSalas.seleccionar_sala(indice)


func _on_boton_desbloquear_sala_pressed() -> void:
	GestorSalas.desbloquear_nueva_sala()


func _on_boton_ciclar_contrato_pressed() -> void:
	var sala: Dictionary = GestorSalas.obtener_sala_actual()
	if sala.is_empty():
		return
	var rango_actual: String = str(sala.get("rango_contrato", "D"))
	var idx_rango: int = GestorSalas.RANGOS_CONTRATO.find(rango_actual)
	var siguiente_idx: int = (idx_rango + 1) % GestorSalas.RANGOS_CONTRATO.size()
	var siguiente_rango: String = GestorSalas.RANGOS_CONTRATO[siguiente_idx]
	var clientes_demo: Dictionary = {
		"D": "Startup Local",
		"C": "Estudio Indie",
		"B": "Fintech Regional",
		"A": "Nube Corporativa",
		"S": "HyperScale Global",
	}
	GestorSalas.asignar_contrato(
		GestorSalas.indice_sala_actual,
		siguiente_rango,
		str(clientes_demo.get(siguiente_rango, "Cliente Demo"))
	)


func _on_boton_inyectar_test_pressed() -> void:
	GestorEconomia.agregar_creditos(5000.0)
	_mostrar_feedback("Prueba local: +$5.00K acreditados en GestorEconomia.", Color(0.45, 0.92, 1.0, 1.0))


func _on_boton_simular_minuto_pressed() -> void:
	var ganancia: float = GestorEconomia.obtener_ingresos_efectivos_ps() * 60.0
	GestorEconomia.agregar_creditos(ganancia)
	_mostrar_feedback(
		"Simulación +60s: +%s producidos pasivamente." % UtilidadesJuego.formatear_dinero(ganancia),
		Color(0.95, 0.85, 0.35, 1.0)
	)


func _on_boton_reiniciar_demo_pressed() -> void:
	GestorGuardado.reiniciar_partida()
	_reconstruir_selector_salas()
	_actualizar_panel_superior()
	_mostrar_feedback("Partida local reiniciada a Sala A (Nivel 1, 1 PC).", Color(0.95, 0.85, 0.45, 1.0))


func _on_economia_actualizada(_creditos: float, _gemas: int, _ingresos_ps: float) -> void:
	_actualizar_panel_superior()


func _on_sala_cambiada(_indice: int) -> void:
	_reconstruir_selector_salas()
	_actualizar_panel_superior()


func _on_nueva_sala_desbloqueada(_indice: int, nombre_sala: String) -> void:
	_reconstruir_selector_salas()
	_actualizar_panel_superior()
	_mostrar_feedback("Desbloqueada %s en Nivel 1 con 1 PC inicial." % nombre_sala, Color(0.45, 1.0, 0.62, 1.0))


func _on_compra_realizada(tipo_item: String, identificador: String, costo: float) -> void:
	_mostrar_feedback(
		"Compra OK [%s]: %s (-%s)" % [tipo_item, identificador, UtilidadesJuego.formatear_dinero(costo)],
		Color(0.45, 1.0, 0.62, 1.0)
	)


func _on_fondos_insuficientes(moneda: String, faltante: float) -> void:
	_mostrar_feedback(
		"Fondos insuficientes (%s): faltan %s" % [moneda, UtilidadesJuego.formatear_dinero(faltante)],
		Color(1.0, 0.42, 0.35, 1.0)
	)


func _mostrar_feedback(texto: String, color: Color) -> void:
	if etiqueta_estado_demo == null:
		return
	etiqueta_estado_demo.text = texto
	etiqueta_estado_demo.add_theme_color_override("font_color", color)
