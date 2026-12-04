extends Node
## Autoload encargado de la economía de doble moneda, ingresos pasivos y monetización.
## Toda validación numérica se delega a UtilidadesJuego cumpliendo SANEAMIENTO_DATOS.md.

signal economia_actualizada(creditos: float, gemas: int, ingresos_ps: float)
signal compra_realizada(tipo_item: String, identificador: String, costo: float)
signal fondos_insuficientes(moneda: String, faltante: float)
signal boost_temporal_cambiado(activo: bool, multiplicador: float, segundos_restantes: float)

const INTERVALO_NOTIFICACION_UI: float = 0.25
const BONO_PASE_FUNDADOR: float = 0.25

var creditos: float = 350.0
var gemas: int = 5
var ingresos_base_ps: float = 2.0
var multiplicador_global: float = 1.0
var multiplicador_boost: float = 1.0
var tiempo_boost_restante: float = 0.0
var pase_fundador_activo: bool = false

var _temporizador_ui: float = 0.0
var _ultimo_credito_notificado: int = -1


func _ready() -> void:
	_ultimo_credito_notificado = int(floor(creditos))
	_emitir_economia()


func _process(delta: float) -> void:
	var cambio_boost_expirado: bool = false
	if tiempo_boost_restante > 0.0:
		tiempo_boost_restante = UtilidadesJuego.sanear_flotante(tiempo_boost_restante - delta, 0.0)
		if tiempo_boost_restante <= 0.0:
			tiempo_boost_restante = 0.0
			multiplicador_boost = 1.0
			cambio_boost_expirado = true
			boost_temporal_cambiado.emit(false, multiplicador_boost, 0.0)

	var ingresos_ps: float = obtener_ingresos_efectivos_ps()
	if ingresos_ps > 0.0:
		creditos = UtilidadesJuego.sanear_flotante(creditos + ingresos_ps * delta)

	_temporizador_ui += delta
	var credito_entero_actual: int = int(floor(creditos))
	if cambio_boost_expirado or (_temporizador_ui >= INTERVALO_NOTIFICACION_UI and credito_entero_actual != _ultimo_credito_notificado):
		_temporizador_ui = 0.0
		_emitir_economia()


## Devuelve los ingresos efectivos por segundo saneados.
func obtener_ingresos_efectivos_ps() -> float:
	return UtilidadesJuego.sanear_flotante(ingresos_base_ps * multiplicador_global * multiplicador_boost)


## Agrega créditos de forma segura y notifica a la interfaz.
func agregar_creditos(cantidad: float) -> void:
	var monto: float = UtilidadesJuego.sanear_flotante(cantidad, 0.0)
	if monto <= 0.0:
		return
	creditos = UtilidadesJuego.sanear_flotante(creditos + monto)
	_emitir_economia()


## Intenta gastar créditos; emite fondos_insuficientes o compra_realizada según el resultado.
func gastar_creditos(cantidad: float, tipo_item: String = "", identificador: String = "") -> bool:
	var costo: float = UtilidadesJuego.sanear_flotante(cantidad, 0.0)
	if costo <= 0.0:
		return false
	if creditos < costo:
		var faltante: float = UtilidadesJuego.sanear_flotante(costo - creditos)
		fondos_insuficientes.emit("creditos", faltante)
		return false
	creditos = UtilidadesJuego.sanear_flotante(creditos - costo)
	_emitir_economia()
	compra_realizada.emit(tipo_item, identificador, costo)
	return true


## Agrega gemas (moneda premium) de forma segura y notifica a la interfaz.
func agregar_gemas(cantidad: int) -> void:
	var monto: int = UtilidadesJuego.sanear_entero(cantidad, 0)
	if monto <= 0:
		return
	gemas = UtilidadesJuego.sanear_entero(gemas + monto, 0)
	_emitir_economia()


## Intenta gastar gemas; emite fondos_insuficientes o compra_realizada según el resultado.
func gastar_gemas(cantidad: int, tipo_item: String = "", identificador: String = "") -> bool:
	var costo: int = UtilidadesJuego.sanear_entero(cantidad, 0)
	if costo <= 0:
		return false
	if gemas < costo:
		var faltante: float = float(UtilidadesJuego.sanear_entero(costo - gemas, 0))
		fondos_insuficientes.emit("gemas", faltante)
		return false
	gemas = UtilidadesJuego.sanear_entero(gemas - costo, 0)
	_emitir_economia()
	compra_realizada.emit(tipo_item, identificador, float(costo))
	return true


## Actualiza los ingresos base por segundo calculados por las salas/pisos.
func establecer_ingresos_base_ps(nuevo_valor: float) -> void:
	ingresos_base_ps = UtilidadesJuego.sanear_flotante(nuevo_valor, 0.0)
	_emitir_economia()


## Activa un multiplicador temporal (tienda o anuncios recompensados).
func activar_boost_temporal(multiplicador: float, duracion_segundos: float) -> void:
	var mult_saneado: float = UtilidadesJuego.sanear_flotante(multiplicador, 1.0, 100.0)
	var duracion_saneada: float = UtilidadesJuego.sanear_flotante(duracion_segundos, 0.0, 86400.0)
	if duracion_saneada <= 0.0:
		return
	multiplicador_boost = mult_saneado
	tiempo_boost_restante = duracion_saneada
	boost_temporal_cambiado.emit(true, multiplicador_boost, tiempo_boost_restante)
	_emitir_economia()


## Activa el Pase de Fundador aplicando un bono permanente de +25% a multiplicador_global.
func activar_pase_fundador() -> void:
	if pase_fundador_activo:
		return
	pase_fundador_activo = true
	multiplicador_global = UtilidadesJuego.sanear_flotante(multiplicador_global + BONO_PASE_FUNDADOR, 1.0, 1000.0)
	_emitir_economia()


## Exporta el estado económico saneado para persistencia JSON.
func exportar_estado() -> Dictionary:
	return {
		"creditos": UtilidadesJuego.sanear_flotante(creditos, 0.0),
		"gemas": UtilidadesJuego.sanear_entero(gemas, 0),
		"ingresos_base_ps": UtilidadesJuego.sanear_flotante(ingresos_base_ps, 0.0),
		"multiplicador_global": UtilidadesJuego.sanear_flotante(multiplicador_global, 1.0, 1000.0),
		"multiplicador_boost": UtilidadesJuego.sanear_flotante(multiplicador_boost, 1.0, 100.0),
		"tiempo_boost_restante": UtilidadesJuego.sanear_flotante(tiempo_boost_restante, 0.0, 86400.0),
		"pase_fundador_activo": pase_fundador_activo,
	}


## Restaura el estado económico aplicando validación defensiva de tipos y saneamiento.
func cargar_estado(datos: Dictionary) -> void:
	var raw_creditos: Variant = datos.get("creditos", 350.0)
	creditos = UtilidadesJuego.sanear_flotante(float(raw_creditos) if (raw_creditos is float or raw_creditos is int) else 350.0, 0.0)

	var raw_gemas: Variant = datos.get("gemas", 5)
	gemas = UtilidadesJuego.sanear_entero(int(raw_gemas) if (raw_gemas is int or raw_gemas is float) else 5, 0)

	var raw_ingresos: Variant = datos.get("ingresos_base_ps", 2.0)
	ingresos_base_ps = UtilidadesJuego.sanear_flotante(float(raw_ingresos) if (raw_ingresos is float or raw_ingresos is int) else 2.0, 0.0)

	var raw_pase: Variant = datos.get("pase_fundador_activo", false)
	pase_fundador_activo = raw_pase if raw_pase is bool else false

	var mult_minimo: float = 1.0 + (BONO_PASE_FUNDADOR if pase_fundador_activo else 0.0)
	var raw_mult_global: Variant = datos.get("multiplicador_global", mult_minimo)
	multiplicador_global = UtilidadesJuego.sanear_flotante(float(raw_mult_global) if (raw_mult_global is float or raw_mult_global is int) else mult_minimo, mult_minimo, 1000.0)

	var raw_tiempo_boost: Variant = datos.get("tiempo_boost_restante", 0.0)
	tiempo_boost_restante = UtilidadesJuego.sanear_flotante(float(raw_tiempo_boost) if (raw_tiempo_boost is float or raw_tiempo_boost is int) else 0.0, 0.0, 86400.0)

	var raw_mult_boost: Variant = datos.get("multiplicador_boost", 1.0)
	if tiempo_boost_restante > 0.0:
		multiplicador_boost = UtilidadesJuego.sanear_flotante(float(raw_mult_boost) if (raw_mult_boost is float or raw_mult_boost is int) else 1.0, 1.0, 100.0)
	else:
		multiplicador_boost = 1.0

	boost_temporal_cambiado.emit(tiempo_boost_restante > 0.0, multiplicador_boost, tiempo_boost_restante)
	_emitir_economia()


func _emitir_economia() -> void:
	_ultimo_credito_notificado = int(floor(creditos))
	economia_actualizada.emit(creditos, gemas, obtener_ingresos_efectivos_ps())
