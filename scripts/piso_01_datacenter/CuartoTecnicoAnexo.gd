class_name CuartoTecnicoAnexo
extends Node2D
## Cuarto Técnico Anexo de cada sala: gestiona UPS (capacidad en Watts) y Clima (refrigeración).
## Incluye barras dinámicas de carga/temperatura, ventilador rotativo y ondas de flujo de aire.

signal mejora_sistema_solicitada(sistema: String)

var nivel_ups: int = 1
var nivel_clima: int = 1
var consumo_watts: float = 140.0
var capacidad_watts: float = GestorSalas.CAPACIDAD_BASE_UPS
var temperatura_c: float = GestorSalas.TEMP_BASE_SALA
var _angulo_ventilador: float = 0.0
var _fase_ondas: float = 0.0

@onready var etiqueta_ups: Label = $EtiquetaUPS
@onready var etiqueta_clima: Label = $EtiquetaClima
@onready var boton_ups: Button = $BotonMejorarUPS
@onready var boton_clima: Button = $BotonMejorarClima


func _ready() -> void:
	if boton_ups != null:
		boton_ups.pressed.connect(_on_boton_ups_pressed)
		_estilizar_boton(boton_ups, Color(0.95, 0.72, 0.25, 0.85))
	if boton_clima != null:
		boton_clima.pressed.connect(_on_boton_clima_pressed)
		_estilizar_boton(boton_clima, Color(0.24, 0.88, 0.92, 0.85))
	queue_redraw()


func _process(delta: float) -> void:
	var velocidad_giro: float = 2.8 + float(nivel_clima) * 0.9
	_angulo_ventilador = fmod(_angulo_ventilador + delta * velocidad_giro, TAU)
	_fase_ondas = fmod(_fase_ondas + delta * 2.2, 1.0)
	queue_redraw()


## Sincroniza los valores del Cuarto Técnico Anexo con el estado de la sala.
func actualizar_estado(sala: Dictionary, creditos_disponibles: float) -> void:
	nivel_ups = UtilidadesJuego.sanear_entero(int(sala.get("nivel_ups", 1)), 1, SimulacionSalaDataCenter.MAX_NIVEL_CUARTO_TECNICO)
	nivel_clima = UtilidadesJuego.sanear_entero(int(sala.get("nivel_clima", 1)), 1, SimulacionSalaDataCenter.MAX_NIVEL_CUARTO_TECNICO)
	consumo_watts = UtilidadesJuego.sanear_flotante(float(sala.get("consumo_watts", 140.0)), 0.0)
	capacidad_watts = UtilidadesJuego.sanear_flotante(float(sala.get("capacidad_watts", GestorSalas.CAPACIDAD_BASE_UPS)), 0.0)
	temperatura_c = UtilidadesJuego.sanear_flotante(float(sala.get("temperatura_c", GestorSalas.TEMP_BASE_SALA)), 10.0, 120.0)

	var sobrecarga: bool = consumo_watts > capacidad_watts
	var sobrecalentamiento: bool = temperatura_c > GestorSalas.TEMP_UMBRAL_SOBRECALENTAMIENTO

	if etiqueta_ups != null:
		var estado_elec: String = " [SOBRECARGA]" if sobrecarga else ""
		etiqueta_ups.text = "UPS Nv.%d%s\n%s" % [
			nivel_ups,
			estado_elec,
			UtilidadesJuego.formatear_watts(consumo_watts, capacidad_watts),
		]
		etiqueta_ups.add_theme_color_override(
			"font_color",
			Color(1.0, 0.36, 0.32, 1.0) if sobrecarga else Color(0.84, 0.94, 1.0, 1.0)
		)

	if etiqueta_clima != null:
		var estado_temp: String = " [CALOR]" if sobrecalentamiento else ""
		etiqueta_clima.text = "Clima Nv.%d%s\n%s" % [
			nivel_clima,
			estado_temp,
			UtilidadesJuego.formatear_temperatura(temperatura_c),
		]
		etiqueta_clima.add_theme_color_override(
			"font_color",
			Color(1.0, 0.48, 0.25, 1.0) if sobrecalentamiento else Color(0.70, 0.96, 0.88, 1.0)
		)

	_actualizar_boton_sistema(boton_ups, nivel_ups, SimulacionSalaDataCenter.calcular_costo_ups(nivel_ups), creditos_disponibles)
	_actualizar_boton_sistema(boton_clima, nivel_clima, SimulacionSalaDataCenter.calcular_costo_clima(nivel_clima), creditos_disponibles)
	queue_redraw()


func _draw() -> void:
	var sobrecarga: bool = consumo_watts > capacidad_watts
	var sobrecalentamiento: bool = temperatura_c > GestorSalas.TEMP_UMBRAL_SOBRECALENTAMIENTO

	# Sombra + Plataforma del Cuarto Técnico Anexo
	draw_rect(Rect2(-246.0, -40.0, 500.0, 96.0), Color(0.02, 0.03, 0.05, 0.55))
	var panel: Rect2 = Rect2(-250.0, -44.0, 500.0, 96.0)
	draw_rect(panel, Color(0.07, 0.11, 0.17, 0.95))
	var color_borde: Color = Color(0.95, 0.30, 0.25, 0.95) if (sobrecarga or sobrecalentamiento) else Color(0.24, 0.58, 0.84, 0.88)
	draw_rect(panel, color_borde, false, 2.0)

	# Divisor central sutil
	draw_line(Vector2(0.0, -34.0), Vector2(0.0, 42.0), Color(0.22, 0.34, 0.48, 0.55), 1.5)

	_dibujar_modulo_ups(Vector2(-212.0, -2.0), sobrecarga)
	_dibujar_modulo_clima(Vector2(38.0, -2.0), sobrecalentamiento)


func _dibujar_modulo_ups(centro: Vector2, sobrecarga: bool) -> void:
	var hito: int = UtilidadesJuego.obtener_hito_visual(nivel_ups)
	var paleta: Dictionary = SimulacionSalaDataCenter.obtener_paleta_hito(nivel_ups)
	var caja: Rect2 = Rect2(centro - Vector2(22.0, 26.0), Vector2(44.0, 52.0))
	draw_rect(caja, (paleta["equipo_base"] as Color).darkened(0.22))
	var borde: Color = Color(1.0, 0.28, 0.25, 1.0) if sobrecarga else Color(0.95, 0.76, 0.25, 1.0)
	draw_rect(caja, borde, false, 1.8)

	# Barra de carga eléctrica con gradiente por uso
	var ratio: float = clampf(consumo_watts / maxf(1.0, capacidad_watts), 0.0, 1.0)
	var barra_fondo: Rect2 = Rect2(centro + Vector2(-15.0, -16.0), Vector2(30.0, 9.0))
	draw_rect(barra_fondo, Color(0.04, 0.06, 0.10, 1.0))
	var color_carga: Color = (
		Color(0.96, 0.28, 0.25, 1.0) if sobrecarga
		else (Color(0.96, 0.74, 0.24, 1.0) if ratio > 0.75 else Color(0.28, 0.94, 0.56, 1.0))
	)
	draw_rect(Rect2(barra_fondo.position, Vector2(barra_fondo.size.x * ratio, barra_fondo.size.y)), color_carga)

	# Celdas de batería según hito + pulso eléctrico
	for i: int in range(hito + 1):
		var y_celda: float = centro.y + 2.0 + float(i) * 6.5
		var c_celda: Color = borde
		c_celda.a = 0.55 + 0.45 * absf(sin(_fase_ondas * TAU + float(i)))
		draw_line(Vector2(centro.x - 14.0, y_celda), Vector2(centro.x + 14.0, y_celda), c_celda, 2.2)


func _dibujar_modulo_clima(centro: Vector2, sobrecalentamiento: bool) -> void:
	var paleta: Dictionary = SimulacionSalaDataCenter.obtener_paleta_hito(nivel_clima)
	var caja: Rect2 = Rect2(centro - Vector2(22.0, 26.0), Vector2(44.0, 52.0))
	draw_rect(caja, (paleta["equipo_base"] as Color).darkened(0.22))
	var borde: Color = Color(1.0, 0.45, 0.22, 1.0) if sobrecalentamiento else Color(0.28, 0.92, 0.90, 1.0)
	draw_rect(caja, borde, false, 1.8)

	# Ventilador rotativo
	draw_circle(centro, 15.0, Color(0.05, 0.08, 0.12, 1.0))
	for i: int in range(4):
		var ang: float = _angulo_ventilador + float(i) * (PI * 0.5)
		var punta: Vector2 = centro + Vector2(cos(ang), sin(ang)) * 12.5
		draw_line(centro, punta, borde, 2.8)
	draw_circle(centro, 3.4, Color(0.92, 0.97, 1.0, 1.0))

	# Onda de aire frío/caliente ascendente
	var y_onda: float = centro.y - 16.0 - _fase_ondas * 10.0
	var c_onda: Color = borde
	c_onda.a = 1.0 - _fase_ondas
	draw_arc(Vector2(centro.x, y_onda), 10.0, PI * 1.15, PI * 1.85, 8, c_onda, 1.6)


func _actualizar_boton_sistema(boton: Button, nivel: int, costo: float, creditos_disponibles: float) -> void:
	if boton == null:
		return
	if nivel >= SimulacionSalaDataCenter.MAX_NIVEL_CUARTO_TECNICO:
		boton.text = "MÁX"
		boton.disabled = true
		return
	boton.text = "Mejorar %s" % UtilidadesJuego.formatear_dinero(costo)
	boton.disabled = creditos_disponibles < costo


func _estilizar_boton(boton: Button, color_acento: Color) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.17, 0.26, 0.95)
	normal.border_color = color_acento
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.25, 0.38, 0.98)

	var disabled_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.07, 0.09, 0.13, 0.70)
	disabled_sb.border_color = Color(0.24, 0.28, 0.34, 0.5)

	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", hover)
	boton.add_theme_stylebox_override("pressed", hover)
	boton.add_theme_stylebox_override("disabled", disabled_sb)


func _on_boton_ups_pressed() -> void:
	mejora_sistema_solicitada.emit("ups")


func _on_boton_clima_pressed() -> void:
	mejora_sistema_solicitada.emit("clima")
