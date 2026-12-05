class_name EspacioEquipo
extends Node2D
## Nodo interactivo de un slot isométrico (PC / Servidor Base o Rack Principal).
## Evoluciona visualmente en 3 hitos (Nv 1-3, Nv 4-7, Nv 8+) y soporta clic/tap directo.

signal clic_activo_solicitado(tipo_slot: String, indice_slot: int)
signal mejora_solicitada(tipo_slot: String, indice_slot: int)

@export_enum("pc", "rack") var tipo_slot: String = "pc"
@export_range(0, 3) var indice_slot: int = 0

var nivel_actual: int = 0
var sala_penalizada: bool = false
var _pulso_led: float = 0.0
var _escala_animada: float = 1.0

@onready var boton_interaccion: Button = $BotonInteraccion
@onready var boton_mejorar: Button = $BotonMejorar
@onready var etiqueta_estado: Label = $EtiquetaEstado


func _ready() -> void:
	_pulso_led = float(indice_slot) * 1.15
	if boton_interaccion != null:
		boton_interaccion.pressed.connect(_on_boton_interaccion_pressed)
	if boton_mejorar != null:
		boton_mejorar.pressed.connect(_on_boton_mejorar_pressed)
	_actualizar_textos(0.0)
	queue_redraw()


func _process(delta: float) -> void:
	if nivel_actual > 0:
		_pulso_led += delta * (4.0 if not sala_penalizada else 9.0)
		queue_redraw()


## Actualiza el estado visual, nivel, producción y costo de mejora del slot.
func actualizar_estado(nuevo_nivel: int, creditos_disponibles: float, penalizada: bool, bono_contrato: float = 1.0) -> void:
	var nivel_previo: int = nivel_actual
	nivel_actual = UtilidadesJuego.sanear_entero(nuevo_nivel, 0, SimulacionSalaDataCenter.MAX_NIVEL_EQUIPO)
	sala_penalizada = penalizada

	if nivel_actual > nivel_previo and nivel_previo >= 0:
		_animar_rebote(1.14)

	var produccion_ps: float = (
		SimulacionSalaDataCenter.calcular_produccion_pc(nivel_actual)
		if tipo_slot == "pc"
		else SimulacionSalaDataCenter.calcular_produccion_rack(nivel_actual)
	) * bono_contrato * (GestorSalas.PENALIZACION_FALLA if sala_penalizada else 1.0)

	_actualizar_textos(produccion_ps)
	_actualizar_botones_costo(creditos_disponibles)
	queue_redraw()


## Muestra un texto flotante (+$) y un rebote al recibir clic/tap en una PC activa.
func mostrar_feedback_clic(ganancia: float) -> void:
	_animar_rebote(1.12)
	var etiqueta_flotante: Label = Label.new()
	etiqueta_flotante.text = "+%s" % UtilidadesJuego.formatear_dinero(ganancia)
	etiqueta_flotante.add_theme_font_size_override("font_size", 14)
	etiqueta_flotante.add_theme_color_override(
		"font_color",
		Color(1.0, 0.45, 0.35, 1.0) if sala_penalizada else Color(0.45, 1.0, 0.62, 1.0)
	)
	etiqueta_flotante.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.1, 0.95))
	etiqueta_flotante.add_theme_constant_override("outline_size", 3)
	etiqueta_flotante.position = Vector2(-24.0, -68.0)
	etiqueta_flotante.z_index = 20
	add_child(etiqueta_flotante)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(etiqueta_flotante, "position:y", -104.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(etiqueta_flotante, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(etiqueta_flotante.queue_free)


func _draw() -> void:
	var hito: int = UtilidadesJuego.obtener_hito_visual(maxi(1, nivel_actual))
	var paleta: Dictionary = SimulacionSalaDataCenter.obtener_paleta_hito(maxi(1, nivel_actual))

	# Base isométrica del slot
	var base_iso: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, -20.0),
		Vector2(40.0, 0.0),
		Vector2(0.0, 20.0),
		Vector2(-40.0, 0.0),
	])

	if nivel_actual <= 0:
		draw_colored_polygon(base_iso, Color(0.14, 0.18, 0.24, 0.55))
		_dibujar_contorno_cerrado(base_iso, Color(0.38, 0.52, 0.68, 0.75), 1.5)
		draw_line(Vector2(-10.0, 0.0), Vector2(10.0, 0.0), Color(0.55, 0.75, 0.95, 0.8), 2.0)
		draw_line(Vector2(0.0, -6.0), Vector2(0.0, 6.0), Color(0.55, 0.75, 0.95, 0.8), 2.0)
		return

	var color_pad: Color = (paleta["piso"] as Color).lightened(0.14)
	var color_borde: Color = Color(0.95, 0.30, 0.25, 0.95) if sala_penalizada else (paleta["acento"] as Color)
	draw_colored_polygon(base_iso, color_pad)
	_dibujar_contorno_cerrado(base_iso, color_borde, 1.8)

	if tipo_slot == "pc":
		_dibujar_pc_isometrica(hito, paleta)
	else:
		_dibujar_rack_isometrico(hito, paleta)


func _dibujar_pc_isometrica(hito: int, paleta: Dictionary) -> void:
	var color_base: Color = paleta["equipo_base"] as Color
	var brillo_led: float = 0.55 + 0.45 * sin(_pulso_led)
	var color_luz: Color = Color(1.0, 0.25, 0.2, brillo_led) if sala_penalizada else (paleta["equipo_luz"] as Color)
	color_luz.a = brillo_led

	# Mesa / chasis isométrico
	var altura_mesa: float = 14.0 if hito == 1 else (18.0 if hito == 2 else 21.0)
	_dibujar_prisma_isometrico(Vector2(0.0, -2.0), 22.0, 11.0, altura_mesa, color_base)

	# Torre / servidor base lateral
	var altura_torre: float = 16.0 if hito == 1 else (22.0 if hito == 2 else 28.0)
	_dibujar_prisma_isometrico(Vector2(14.0, -altura_mesa - 1.0), 7.0, 5.0, altura_torre, color_base.darkened(0.2))
	draw_circle(Vector2(14.0, -altura_mesa - altura_torre + 6.0), 2.4, color_luz)

	# Monitores según hito visual (1=1 monitor, 2=2 monitores, 3=3 pantallas holográficas)
	var y_pantalla: float = -altura_mesa - 6.0
	if hito == 1:
		_dibujar_monitor(Vector2(-4.0, y_pantalla), 14.0, 11.0, color_luz)
	elif hito == 2:
		_dibujar_monitor(Vector2(-10.0, y_pantalla + 2.0), 12.0, 11.0, color_luz)
		_dibujar_monitor(Vector2(3.0, y_pantalla - 2.0), 12.0, 11.0, color_luz)
	else:
		_dibujar_monitor(Vector2(-14.0, y_pantalla + 3.0), 11.0, 12.0, color_luz)
		_dibujar_monitor(Vector2(-2.0, y_pantalla - 1.0), 13.0, 13.0, color_luz)
		_dibujar_monitor(Vector2(10.0, y_pantalla - 4.0), 10.0, 11.0, Color(0.25, 0.95, 1.0, brillo_led))


func _dibujar_rack_isometrico(hito: int, paleta: Dictionary) -> void:
	var color_base: Color = (paleta["equipo_base"] as Color).darkened(0.15)
	var brillo_led: float = 0.5 + 0.5 * sin(_pulso_led)
	var color_luz: Color = Color(1.0, 0.25, 0.2, 1.0) if sala_penalizada else (paleta["equipo_luz"] as Color)

	var altura_rack: float = 34.0 if hito == 1 else (46.0 if hito == 2 else 56.0)
	_dibujar_prisma_isometrico(Vector2(0.0, 0.0), 18.0, 10.0, altura_rack, color_base)

	# Bandejas y LEDs frontales según hito
	var cantidad_bandejas: int = 2 if hito == 1 else (4 if hito == 2 else 6)
	for i: int in range(cantidad_bandejas):
		var y_bandeja: float = -8.0 - float(i) * ((altura_rack - 12.0) / float(cantidad_bandejas))
		var parpadeo: float = 0.45 + 0.55 * absf(sin(_pulso_led + float(i) * 0.9))
		var c_led: Color = color_luz
		c_led.a = parpadeo
		draw_line(Vector2(-11.0, y_bandeja + 3.0), Vector2(-2.0, y_bandeja + 7.0), Color(0.08, 0.1, 0.14, 0.9), 2.5)
		draw_circle(Vector2(-9.0, y_bandeja + 4.0), 1.8, c_led)
		if hito >= 2:
			draw_circle(Vector2(-4.0, y_bandeja + 6.5), 1.6, Color(0.3, 0.95, 0.6, parpadeo))

	if hito == 3:
		# Conducto de refrigeración líquida lateral en Hito Industrial
		var c_neon: Color = Color(0.18, 0.96, 0.90, 0.65 + 0.35 * brillo_led)
		draw_line(Vector2(12.0, -6.0), Vector2(12.0, -altura_rack + 2.0), c_neon, 2.5)


func _dibujar_monitor(centro: Vector2, ancho: float, alto: float, color_pantalla: Color) -> void:
	var marco: Rect2 = Rect2(centro - Vector2(ancho * 0.5, alto), Vector2(ancho, alto))
	draw_rect(marco, Color(0.08, 0.10, 0.14, 1.0))
	var pantalla: Rect2 = Rect2(marco.position + Vector2(1.5, 1.5), marco.size - Vector2(3.0, 3.0))
	draw_rect(pantalla, color_pantalla)


func _dibujar_prisma_isometrico(origen: Vector2, hx: float, hy: float, altura: float, color_top: Color) -> void:
	var top: PackedVector2Array = PackedVector2Array([
		origen + Vector2(0.0, -altura - hy),
		origen + Vector2(hx, -altura),
		origen + Vector2(0.0, -altura + hy),
		origen + Vector2(-hx, -altura),
	])
	var cara_izq: PackedVector2Array = PackedVector2Array([
		origen + Vector2(-hx, -altura),
		origen + Vector2(0.0, -altura + hy),
		origen + Vector2(0.0, hy),
		origen + Vector2(-hx, 0.0),
	])
	var cara_der: PackedVector2Array = PackedVector2Array([
		origen + Vector2(0.0, -altura + hy),
		origen + Vector2(hx, -altura),
		origen + Vector2(hx, 0.0),
		origen + Vector2(0.0, hy),
	])
	draw_colored_polygon(cara_izq, color_top.darkened(0.22))
	draw_colored_polygon(cara_der, color_top.darkened(0.38))
	draw_colored_polygon(top, color_top.lightened(0.08))
	_dibujar_contorno_cerrado(top, color_top.lightened(0.25), 1.0)


func _dibujar_contorno_cerrado(puntos: PackedVector2Array, color: Color, grosor: float) -> void:
	for i: int in range(puntos.size()):
		var siguiente: int = (i + 1) % puntos.size()
		draw_line(puntos[i], puntos[siguiente], color, grosor)


func _actualizar_textos(produccion_ps: float) -> void:
	if etiqueta_estado == null:
		return
	var nombre_tipo: String = "PC" if tipo_slot == "pc" else "Rack"
	if nivel_actual <= 0:
		etiqueta_estado.text = "%s #%d\nVacío" % [nombre_tipo, indice_slot + 1]
	else:
		etiqueta_estado.text = "%s #%d · Nv.%d\n+%s/s" % [
			nombre_tipo,
			indice_slot + 1,
			nivel_actual,
			UtilidadesJuego.formatear_dinero(produccion_ps),
		]


func _actualizar_botones_costo(creditos_disponibles: float) -> void:
	if boton_mejorar == null:
		return
	if nivel_actual >= SimulacionSalaDataCenter.MAX_NIVEL_EQUIPO:
		boton_mejorar.text = "MÁX"
		boton_mejorar.disabled = true
		return

	var costo: float = (
		SimulacionSalaDataCenter.calcular_costo_pc(nivel_actual)
		if tipo_slot == "pc"
		else SimulacionSalaDataCenter.calcular_costo_rack(nivel_actual)
	)
	var accion: String = "Comprar" if nivel_actual == 0 else "Mej."
	boton_mejorar.text = "%s %s" % [accion, UtilidadesJuego.formatear_dinero(costo)]
	boton_mejorar.disabled = creditos_disponibles < costo


func _animar_rebote(pico: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(pico, pico), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _on_boton_interaccion_pressed() -> void:
	if nivel_actual <= 0:
		mejora_solicitada.emit(tipo_slot, indice_slot)
	elif tipo_slot == "pc":
		clic_activo_solicitado.emit(tipo_slot, indice_slot)
	else:
		_animar_rebote(1.06)


func _on_boton_mejorar_pressed() -> void:
	mejora_solicitada.emit(tipo_slot, indice_slot)
