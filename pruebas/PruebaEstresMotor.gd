extends Node
## Suite automatizada de simulación de jugador y prueba de estrés para Byte Empire.
## Valida UtilidadesJuego, GestorEconomia, GestorSalas, GestorGuardado y ControladorPrincipal.

const CICLOS_ESTRES: int = 10000
const CICLOS_JSON: int = 500
const UMBRAL_FRAME_MS: float = 16.6


func _ready() -> void:
	print("============================================================")
	print(" INICIO SUITE DE PRUEBAS Y ESTRÉS — BYTE EMPIRE (KERNEL STUDIO)")
	print("============================================================")
	_ejecutar_fase_1_simulacion_jugador()
	_ejecutar_fase_2_estres_masivo()
	GestorGuardado.reiniciar_partida()
	print("✅ TODAS LAS PRUEBAS SUPERADAS")
	print("============================================================")
	get_tree().quit(0)


func _ejecutar_fase_1_simulacion_jugador() -> void:
	print("[FASE 1] Simulación de jugador real (30 min acelerados)...")
	GestorGuardado.reiniciar_partida()

	# Verificar escena principal responsive
	var escena_principal: PackedScene = load("res://escenas/principal/juego_principal.tscn") as PackedScene
	assert(escena_principal != null, "Error: No se pudo cargar juego_principal.tscn")

	# Verificar estado inicial limpio
	assert(is_equal_approx(GestorEconomia.creditos, 350.0), "Error: Créditos iniciales incorrectos")
	assert(GestorEconomia.gemas == 5, "Error: Gemas iniciales incorrectas")
	assert(GestorSalas.salas.size() == 1, "Error: Debe iniciar con 1 sala (Sala A)")

	# Activar boost temporal y Pase de Fundador
	var ingresos_sin_bono: float = GestorEconomia.obtener_ingresos_efectivos_ps()
	GestorEconomia.activar_pase_fundador()
	GestorEconomia.activar_boost_temporal(2.0, 60.0)
	var ingresos_con_bono: float = GestorEconomia.obtener_ingresos_efectivos_ps()
	assert(ingresos_con_bono > ingresos_sin_bono * 2.4, "Error: Boost + Pase de Fundador no aplicados")

	# Simular 30 minutos (1800 s) en pasos discretos de 10 s
	for _paso: int in range(180):
		GestorEconomia._process(10.0)

	assert(GestorEconomia.tiempo_boost_restante <= 0.0, "Error: El boost temporal debía expirar")
	assert(is_equal_approx(GestorEconomia.multiplicador_boost, 1.0), "Error: Multiplicador boost no restaurado")
	assert(GestorEconomia.creditos > 350.0, "Error: No se acumularon ingresos pasivos")

	# Intento deliberado de compras sin fondos suficientes
	var creditos_previos: float = GestorEconomia.creditos
	var gemas_previas: int = GestorEconomia.gemas
	assert(not GestorEconomia.gastar_creditos(999999999.0, "prueba", "sin_fondos"), "Error: Permitió gastar sin créditos")
	assert(not GestorEconomia.gastar_gemas(999999, "prueba", "sin_gemas"), "Error: Permitió gastar sin gemas")
	assert(is_equal_approx(GestorEconomia.creditos, creditos_previos), "Error: Alteró créditos tras rechazo")
	assert(GestorEconomia.gemas == gemas_previas, "Error: Alteró gemas tras rechazo")

	# Desbloqueo progresivo de las 6 salas (Sala A hasta Sala F)
	GestorEconomia.agregar_creditos(10000000.0)
	while GestorSalas.puede_desbloquear_mas_salas():
		var desbloqueada: bool = GestorSalas.desbloquear_nueva_sala()
		assert(desbloqueada, "Error: Falló el desbloqueo de sala dentro del límite")
	assert(GestorSalas.salas.size() == GestorSalas.MAX_SALAS, "Error: No alcanzó las 6 salas")

	# Intento de desbloquear 7ma sala
	assert(not GestorSalas.puede_desbloquear_mas_salas(), "Error: Permitió superar MAX_SALAS")
	assert(is_equal_approx(GestorSalas.calcular_costo_siguiente_sala(), -1.0), "Error: Costo de 7ma sala debía ser -1.0")
	assert(not GestorSalas.desbloquear_nueva_sala(), "Error: Desbloqueó una 7ma sala")

	# Asignación de contratos de Rango D a S y recálculo global
	var rangos: Array[String] = GestorSalas.RANGOS_CONTRATO
	for i: int in range(GestorSalas.salas.size()):
		var rango: String = rangos[i % rangos.size()]
		assert(GestorSalas.asignar_contrato(i, rango, "Corp_%s" % rango), "Error: Falló asignar_contrato")
	GestorSalas.recalcular_metricas_globales()
	assert(GestorEconomia.ingresos_base_ps > 2.0, "Error: Ingresos base no escalaron con 6 salas y contratos")

	# Guardado, alteración en memoria y restauración desde JSON
	var creditos_esperados: float = GestorEconomia.creditos
	var gemas_esperadas: int = GestorEconomia.gemas
	var salas_esperadas: int = GestorSalas.salas.size()
	var rango_sala_5_esperado: String = str(GestorSalas.salas[5]["rango_contrato"])

	assert(GestorGuardado.guardar_partida(), "Error: Falló guardar_partida()")
	GestorEconomia.creditos = 1.0
	GestorEconomia.gemas = 0
	GestorSalas.salas.clear()
	assert(GestorGuardado.cargar_partida(), "Error: Falló cargar_partida()")

	assert(is_equal_approx(GestorEconomia.creditos, creditos_esperados), "Error: Créditos restaurados no coinciden")
	assert(GestorEconomia.gemas == gemas_esperadas, "Error: Gemas restauradas no coinciden")
	assert(GestorSalas.salas.size() == salas_esperadas, "Error: Cantidad de salas restauradas no coincide")
	assert(str(GestorSalas.salas[5]["rango_contrato"]) == rango_sala_5_esperado, "Error: Contrato restaurado no coincide")
	print("[FASE 1] OK — Flujo completo de jugador y persistencia JSON validados.")


func _ejecutar_fase_2_estres_masivo() -> void:
	print("[FASE 2] Iniciando prueba de estrés (%d ciclos + %d ciclos JSON)..." % [CICLOS_ESTRES, CICLOS_JSON])
	var mem_inicial_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	var t_inicio_usec: int = Time.get_ticks_usec()

	var valores_extremos: Array[float] = [NAN, INF, -INF, -999999.0, 1e18]

	for i: int in range(CICLOS_ESTRES):
		GestorEconomia.agregar_creditos(25.5)
		GestorEconomia.gastar_creditos(10.0, "estres", "ciclo")
		if i % 10 == 0:
			GestorSalas.recalcular_metricas_globales()

		var extremo: float = valores_extremos[i % valores_extremos.size()]
		var saneado: float = UtilidadesJuego.sanear_flotante(extremo, 0.0, 1e15)
		assert(not is_nan(saneado) and not is_inf(saneado), "Error: sanear_flotante dejó NaN/INF")
		assert(saneado >= 0.0 and saneado <= 1e15, "Error: sanear_flotante fuera de rango")

		var entero_saneado: int = UtilidadesJuego.sanear_entero(-500 + i, 0, 999999999)
		assert(entero_saneado >= 0 and entero_saneado <= 999999999, "Error: sanear_entero fuera de rango")

		if i < CICLOS_JSON:
			var payload: Dictionary = {
				"schema_version": GestorGuardado.VERSION_ESQUEMA,
				"economia": GestorEconomia.exportar_estado(),
				"salas": GestorSalas.exportar_estado(),
			}
			var texto_json: String = JSON.stringify(payload)
			var parseado: Variant = JSON.parse_string(texto_json)
			assert(parseado is Dictionary, "Error: JSON corrupto en prueba de estrés")
			var dict_parseado: Dictionary = parseado as Dictionary
			GestorEconomia.cargar_estado(dict_parseado["economia"] as Dictionary)
			GestorSalas.cargar_estado(dict_parseado["salas"] as Array)

	var t_fin_usec: int = Time.get_ticks_usec()
	var mem_final_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC)

	var tiempo_total_ms: float = float(t_fin_usec - t_inicio_usec) / 1000.0
	var promedio_ciclo_ms: float = tiempo_total_ms / float(CICLOS_ESTRES)
	var mem_inicial_mb: float = mem_inicial_bytes / (1024.0 * 1024.0)
	var mem_final_mb: float = mem_final_bytes / (1024.0 * 1024.0)
	var delta_mem_kb: float = (mem_final_bytes - mem_inicial_bytes) / 1024.0

	print("------------------------------------------------------------")
	print(" REPORTE DE RENDIMIENTO Y MEMORIA (FASE 2)")
	print(" - Ciclos totales ejecutados : %d (%d JSON)" % [CICLOS_ESTRES, CICLOS_JSON])
	print(" - Tiempo total simulación   : %.3f ms" % tiempo_total_ms)
	print(" - Promedio por ciclo        : %.5f ms" % promedio_ciclo_ms)
	if promedio_ciclo_ms > UMBRAL_FRAME_MS:
		print(" - ALERTA CUELLO DE BOTELLA : Promedio por ciclo supera %.1f ms (60 FPS)" % UMBRAL_FRAME_MS)
	else:
		print(" - Cuello de botella         : Ninguno (< %.1f ms por ciclo / 60 FPS)" % UMBRAL_FRAME_MS)
	print(" - Memoria estática inicial  : %.3f MB" % mem_inicial_mb)
	print(" - Memoria estática final    : %.3f MB (delta: %.2f KB)" % [mem_final_mb, delta_mem_kb])
	print("------------------------------------------------------------")
