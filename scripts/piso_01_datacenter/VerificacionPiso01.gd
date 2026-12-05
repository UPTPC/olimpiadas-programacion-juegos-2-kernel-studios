extends Node
## Suite automatizada de verificación para el módulo Piso 1 (Eliel).
## Valida SimulacionSalaDataCenter, SalaDataCenter, EspacioEquipo, CuartoTecnicoAnexo y DemoPiso01.

func _ready() -> void:
	print("============================================================")
	print(" VERIFICACIÓN PISO 1 DATA CENTER — RAMA SERVEN (ELIEL)")
	print("============================================================")

	GestorGuardado.reiniciar_partida()

	# 1. Verificar carga e instanciación de demo_piso_01.tscn y sala_datacenter.tscn
	var escena_demo: PackedScene = load("res://escenas/piso_01_datacenter/demo_piso_01.tscn") as PackedScene
	assert(escena_demo != null, "Error: No se pudo cargar demo_piso_01.tscn")
	var instancia_demo: Control = escena_demo.instantiate() as Control
	assert(instancia_demo != null, "Error: No se pudo instanciar DemoPiso01")
	add_child(instancia_demo)

	var sala_nodo: SalaDataCenter = instancia_demo.get_node("ContenedorMundo/SalaDataCenter") as SalaDataCenter
	assert(sala_nodo != null, "Error: Falta SalaDataCenter en demo_piso_01.tscn")

	# 2. Verificar clic activo en PC #1 (activa) y rechazo en PC #2 (vacía)
	var creditos_antes: float = GestorEconomia.creditos
	var ganancia_pc0: float = SimulacionSalaDataCenter.ejecutar_clic_pc(0, 0)
	assert(ganancia_pc0 > 0.0, "Error: PC #1 debía generar ganancia por clic")
	assert(is_equal_approx(GestorEconomia.creditos, creditos_antes + ganancia_pc0), "Error: No sumó créditos en GestorEconomia")
	assert(is_equal_approx(SimulacionSalaDataCenter.ejecutar_clic_pc(0, 1), 0.0), "Error: PC vacía no debe generar clic")

	# 3. Verificar rechazo de compra sin fondos suficientes
	GestorEconomia.creditos = 10.0
	assert(not SimulacionSalaDataCenter.intentar_mejorar_slot(0, "rack", 0), "Error: Permitió comprar Rack sin fondos")

	# 4. Comprar 4 PCs y 4 Racks para provocar sobrecarga eléctrica y sobrecalentamiento
	GestorEconomia.agregar_creditos(500000.0)
	for i: int in range(1, GestorSalas.MAX_PCS_POR_SALA):
		assert(SimulacionSalaDataCenter.intentar_mejorar_slot(0, "pc", i), "Error: Falló compra de PC %d" % i)
	for j: int in range(GestorSalas.MAX_RACKS_POR_SALA):
		assert(SimulacionSalaDataCenter.intentar_mejorar_slot(0, "rack", j), "Error: Falló compra de Rack %d" % j)

	var resumen_falla: Dictionary = SimulacionSalaDataCenter.obtener_resumen_sala(GestorSalas.salas[0])
	assert(bool(resumen_falla["sobrecarga_electrica"]), "Error: Debía detectar sobrecarga eléctrica (1160W > 600W)")
	assert(bool(resumen_falla["sobrecalentamiento"]), "Error: Debía detectar sobrecalentamiento (> 45°C)")
	assert(bool(resumen_falla["penalizada"]), "Error: Sala debía estar penalizada")
	assert(is_equal_approx(float(resumen_falla["eficiencia"]), 0.5), "Error: Eficiencia debía ser 0.5")

	# 5. Mejorar UPS y Clima en Cuarto Técnico Anexo hasta resolver la penalización
	for _k: int in range(3):
		assert(SimulacionSalaDataCenter.intentar_mejorar_cuarto_tecnico(0, "ups"), "Error: Falló mejora UPS")
	for _m: int in range(12):
		assert(SimulacionSalaDataCenter.intentar_mejorar_cuarto_tecnico(0, "clima"), "Error: Falló mejora Clima")

	var resumen_optimo: Dictionary = SimulacionSalaDataCenter.obtener_resumen_sala(GestorSalas.salas[0])
	assert(not bool(resumen_optimo["penalizada"]), "Error: Cuarto técnico mejorado debía eliminar penalización")
	assert(is_equal_approx(float(resumen_optimo["eficiencia"]), 1.0), "Error: Eficiencia debía volver a 1.0")

	# 6. Verificar evolución visual de los 3 Hitos de Sala (1-3, 4-7, 8+)
	assert(UtilidadesJuego.obtener_hito_visual(int(GestorSalas.salas[0]["nivel"])) == 1, "Error: Debe iniciar en Hito 1")
	for _n: int in range(3):
		assert(SimulacionSalaDataCenter.intentar_mejorar_nivel_sala(0), "Error: Falló subir sala a Hito 2")
	assert(UtilidadesJuego.obtener_hito_visual(int(GestorSalas.salas[0]["nivel"])) == 2, "Error: Nv.4 debe ser Hito 2")
	for _p: int in range(4):
		assert(SimulacionSalaDataCenter.intentar_mejorar_nivel_sala(0), "Error: Falló subir sala a Hito 3")
	assert(UtilidadesJuego.obtener_hito_visual(int(GestorSalas.salas[0]["nivel"])) == 3, "Error: Nv.8 debe ser Hito 3")

	# 7. Verificar desbloqueo de Sala B (nace en Nivel 1 con 1 PC inicial) y cambio de sala
	assert(GestorSalas.desbloquear_nueva_sala(), "Error: Falló desbloquear Sala B")
	assert(GestorSalas.salas.size() == 2, "Error: Deben existir 2 salas")
	assert(int(GestorSalas.salas[1]["nivel"]) == 1, "Error: Sala B debe iniciar en Nivel 1")
	assert((GestorSalas.salas[1]["pcs"] as Array) == [1, 0, 0, 0], "Error: Sala B debe iniciar con 1 PC")
	GestorSalas.seleccionar_sala(1)
	assert(sala_nodo.indice_sala == 1, "Error: SalaDataCenter no siguió el cambio a Sala B")

	instancia_demo.queue_free()
	GestorGuardado.reiniciar_partida()
	print("✅ VERIFICACIÓN PISO 1 SUPERADA AL 100%")
	print("============================================================")
	get_tree().quit(0)
