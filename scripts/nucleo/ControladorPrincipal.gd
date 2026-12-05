extends Control
## Controlador de la escena raíz responsive (PC/Web horizontal y Móvil vertical).
## Centraliza la detección de orientación y garantiza la inicialización de los Autoloads.

signal orientacion_cambiada(es_horizontal: bool, tamano_viewport: Vector2)

const ANCHO_REFERENCIA: float = 720.0
const ALTO_REFERENCIA: float = 1280.0

const RUTA_MENU_DEMO: String = "res://escenas/piso_01_datacenter/menu_inicio_demo.tscn"

@onready var contenedor_mundo: Node2D = $ContenedorMundo
@onready var capa_hud: CanvasLayer = $CapaHUD


func _ready() -> void:
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_actualizar_layout_responsive()
	GestorSalas.recalcular_metricas_globales()
	GestorSalas.sala_actualizada.emit(GestorSalas.indice_sala_actual)
	if contenedor_mundo.get_child_count() == 0 and capa_hud != null and capa_hud.get_child_count() == 0:
		if ResourceLoader.exists(RUTA_MENU_DEMO):
			var escena_menu: PackedScene = load(RUTA_MENU_DEMO) as PackedScene
			if escena_menu != null:
				capa_hud.add_child(escena_menu.instantiate())


func _on_viewport_size_changed() -> void:
	_actualizar_layout_responsive()


func _actualizar_layout_responsive() -> void:
	var tamano_viewport: Vector2 = get_viewport_rect().size
	if tamano_viewport.x <= 0.0 or tamano_viewport.y <= 0.0:
		return

	var es_horizontal: bool = tamano_viewport.x > tamano_viewport.y
	if contenedor_mundo != null:
		contenedor_mundo.position = tamano_viewport * 0.5
		var factor_escala: float = minf(
			tamano_viewport.x / ANCHO_REFERENCIA,
			tamano_viewport.y / ALTO_REFERENCIA
		)
		var escala_saneada: float = UtilidadesJuego.sanear_flotante(factor_escala, 0.25, 4.0)
		contenedor_mundo.scale = Vector2(escala_saneada, escala_saneada)

	orientacion_cambiada.emit(es_horizontal, tamano_viewport)
