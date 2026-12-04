# Saneamiento, Validación y Persistencia de Datos

Este documento define el contrato oficial de datos de **Byte Empire** para prevenir corrupción de partidas, valores inválidos (`NaN`, `INF`, negativos) y desincronización entre economía, salas y persistencia.

---

## 1. Esquema Oficial de Guardado JSON
- **Ruta:** `user://byte_empire_save.json`
- **Versión actual:** `schema_version: 1`
- **Propósito de `schema_version`:** Permitir migraciones automáticas y seguras al cargar partidas de versiones anteriores sin perder el progreso del jugador.

```json
{
  "schema_version": 1,
  "ultima_actualizacion_unix": 0,
  "economia": {
    "creditos": 0.0,
    "gemas": 0
  },
  "energia": {
    "watts_consumidos": 0.0,
    "watts_capacidad": 100.0,
    "temperatura_celsius": 24.0
  },
  "pisos": {
    "piso_01_datacenter": {
      "desbloqueado": true,
      "salas": [
        {
          "id": "sala_01",
          "nivel": 1,
          "pcs": 1,
          "racks": 0
        }
      ]
    }
  }
}
```

---

## 2. Reglas de Saneamiento por Autoload

### A. `GestorEconomia`
1. **Separación estricta de monedas:**
   - `creditos` (`float`): moneda blanda obtenida por producción de salas/pisos.
   - `gemas` (`int`): moneda premium reservada para aceleradores, tienda y recompensas verificadas. Nunca mezclar ni convertir automáticamente sin pasar por función validada.
2. **Validación numérica obligatoria (Clamping):**
   - Antes de asignar o sumar `creditos`, verificar `!is_nan(valor) and !is_inf(valor)` y aplicar `max(0.0, valor)`.
   - Antes de asignar o sumar `gemas`, castear a `int` y aplicar `max(0, valor)`.
3. **Integridad en compras y recompensas:**
   - Toda compra debe validar `cantidad > 0` y saldo suficiente antes de descontar.
   - Las recompensas deben pasar por métodos dedicados del Autoload (nunca modificar variables de saldo directamente desde la UI).

### B. `GestorSalas`
1. **Límites estrictos por sala:**
   - `pcs`: entero en rango `[0, 4]` (`MAX_PCS_POR_SALA = 4`).
   - `racks`: entero en rango `[0, 4]` (`MAX_RACKS_POR_SALA = 4`).
   - `nivel`: entero `>= 1` (`clampi(nivel, 1, MAX_NIVEL_SALA)`).
2. **Saneamiento térmico y eléctrico:**
   - `watts_consumidos`: `float >= 0.0`, sin `NaN` ni `INF`.
   - `watts_capacidad`: `float >= 0.0`, sin `NaN` ni `INF`.
   - `temperatura_celsius`: `float >= 0.0` (clamp al rango operativo definido por balance, sin `NaN` ni `INF`).

### C. `GestorGuardado`
1. **Validación al leer JSON:**
   - Verificar que el archivo exista, sea JSON válido (`JSON.parse_string`) y que el resultado sea `Dictionary`.
   - Si el archivo está corrupto, vacío o manipulado, hacer **fallback seguro** a la estructura por defecto (`schema_version: 1`) sin cerrar ni bloquear el juego.
2. **Claves faltantes y tipos incorrectos:**
   - Usar lectura defensiva (`datos.get("clave", valor_por_defecto)`) y validar el tipo (`typeof(...)`) de cada campo antes de aplicarlo.
3. **Migración de esquema:**
   - Si `schema_version < 1` o no existe, ejecutar función de migración secuencial antes de entregar los datos a `GestorEconomia` y `GestorSalas`.
4. **Sanear antes de guardar y después de cargar:**
   - Aplicar las reglas de clamping y límites tanto al serializar como al deserializar.
