class_name UtilidadesJuego
extends RefCounted
## Utilidades matemáticas, de saneamiento y formateo centralizadas (principio DRY).
## Todas las funciones son estáticas para evitar duplicación entre Autoloads, salas e interfaz.

const SUFIJOS_DINERO: Array[String] = ["", "K", "M", "B", "T"]


## Sanea un valor flotante evitando NaN, INF y fuera de rango [minimo, maximo].
static func sanear_flotante(valor: float, minimo: float = 0.0, maximo: float = 1e15) -> float:
	if is_nan(valor) or is_inf(valor):
		return minimo
	return clampf(valor, minimo, maximo)


## Sanea un valor entero dentro del rango [minimo, maximo].
static func sanear_entero(valor: int, minimo: int = 0, maximo: int = 999999999) -> int:
	return clampi(valor, minimo, maximo)


## Calcula el costo escalado por nivel con redondeo a 2 decimales y saneamiento.
static func calcular_costo_escalado(costo_base: float, nivel_actual: int, factor: float = 2.5) -> float:
	var base_saneada: float = sanear_flotante(costo_base, 0.0)
	var factor_saneado: float = sanear_flotante(factor, 0.0, 1000.0)
	var exponente: int = maxi(0, nivel_actual - 1)
	var resultado: float = sanear_flotante(base_saneada * pow(factor_saneado, float(exponente)))
	return snappedf(resultado, 0.01)


## Calcula la producción escalada por nivel aplicando saneamiento.
static func calcular_produccion_escalada(produccion_base: float, nivel_actual: int, factor: float = 1.35) -> float:
	var base_saneada: float = sanear_flotante(produccion_base, 0.0)
	var factor_saneado: float = sanear_flotante(factor, 0.0, 1000.0)
	var exponente: int = maxi(0, nivel_actual - 1)
	return sanear_flotante(base_saneada * pow(factor_saneado, float(exponente)))


## Devuelve el hito visual según nivel: 1 (niveles 1-3), 2 (niveles 4-7), 3 (nivel 8+).
static func obtener_hito_visual(nivel: int) -> int:
	var nivel_saneado: int = sanear_entero(nivel, 1)
	if nivel_saneado <= 3:
		return 1
	if nivel_saneado <= 7:
		return 2
	return 3


## Formatea dinero de forma compacta con prefijo '$' y sufijos K, M, B, T.
static func formatear_dinero(cantidad: float) -> String:
	var valor: float = sanear_flotante(cantidad, 0.0)
	if valor < 1000.0:
		return "$%d" % int(round(valor))
	var indice: int = 0
	while valor >= 1000.0 and indice < SUFIJOS_DINERO.size() - 1:
		valor /= 1000.0
		indice += 1
	return "$%.2f%s" % [valor, SUFIJOS_DINERO[indice]]


## Formatea consumo y capacidad eléctrica como "consumo / capacidad W".
static func formatear_watts(consumo: float, capacidad: float) -> String:
	var consumo_saneado: int = int(round(sanear_flotante(consumo, 0.0)))
	var capacidad_saneada: int = int(round(sanear_flotante(capacidad, 0.0)))
	return "%d / %d W" % [consumo_saneado, capacidad_saneada]


## Formatea temperatura en grados Celsius saneada entre 10.0 y 120.0.
static func formatear_temperatura(celsius: float) -> String:
	var temp_saneada: float = sanear_flotante(celsius, 10.0, 120.0)
	return "%.1f °C" % temp_saneada
