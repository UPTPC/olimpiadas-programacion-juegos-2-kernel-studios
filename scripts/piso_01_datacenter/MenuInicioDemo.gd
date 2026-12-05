extends Control
## Pantalla de inicio básica para acceder a la demo local del Piso 1 desde F5 (juego_principal.tscn).

const RUTA_DEMO_PISO_1: String = "res://escenas/piso_01_datacenter/demo_piso_01.tscn"

@onready var tarjeta: PanelContainer = $Centro/Tarjeta
@onready var boton_jugar: Button = $Centro/Tarjeta/Margen/VBox/BotonJugar
@onready var boton_reiniciar: Button = $Centro/Tarjeta/Margen/VBox/BotonReiniciar
@onready var boton_salir: Button = $Centro/Tarjeta/Margen/VBox/BotonSalir
@onready var etiqueta_estado: Label = $Centro/Tarjeta/Margen/VBox/EtiquetaEstado


func _ready() -> void:
	_aplicar_estilo()
	if boton_jugar != null:
		boton_jugar.pressed.connect(_on_jugar_pressed)
	if boton_reiniciar != null:
		boton_reiniciar.pressed.connect(_on_reiniciar_pressed)
	if boton_salir != null:
		boton_salir.pressed.connect(_on_salir_pressed)


func _aplicar_estilo() -> void:
	if tarjeta != null:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.10, 0.16, 0.96)
		sb.border_color = Color(0.24, 0.72, 0.96, 0.9)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(14)
		tarjeta.add_theme_stylebox_override("panel", sb)

	_estilizar_boton(boton_jugar, Color(0.24, 0.92, 0.75, 1.0))
	_estilizar_boton(boton_reiniciar, Color(0.95, 0.76, 0.28, 0.9))
	_estilizar_boton(boton_salir, Color(0.95, 0.40, 0.36, 0.9))


func _estilizar_boton(boton: Button, borde: Color) -> void:
	if boton == null:
		return
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.11, 0.17, 0.27, 0.95)
	normal.border_color = borde
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.26, 0.40, 1.0)
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", hover)
	boton.add_theme_stylebox_override("pressed", hover)


func _on_jugar_pressed() -> void:
	get_tree().change_scene_to_file(RUTA_DEMO_PISO_1)


func _on_reiniciar_pressed() -> void:
	GestorGuardado.reiniciar_partida()
	if etiqueta_estado != null:
		etiqueta_estado.text = "Partida reiniciada. Listo para jugar."


func _on_salir_pressed() -> void:
	get_tree().quit(0)
