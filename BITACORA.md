# Bitácora Cronológica — Byte Empire

Registro compacto de avances por fecha, rama, responsable, cambios y estado de compilación.
> **Regla de eficiencia:** Consultar solo las últimas 10 líneas antes de iniciar una sesión con IA.

---

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Verificación y Estrés: creación de `pruebas/PruebaEstresMotor.gd` y `pruebas/prueba_estres_motor.tscn` (Fase 1: simulación de jugador real de 30 min, 6 salas, contratos D–S, compras rechazadas y persistencia JSON; Fase 2: 10,000 ciclos de estrés con `NAN`/`INF`/extremos y 500 ciclos JSON).
  - Resultados reales en Godot 4.7.2 (`--headless`): `453.481 ms` totales (`0.04535 ms/ciclo`, sin cuellos de botella < `16.6 ms`), memoria estática `24.173 MB` -> `24.179 MB` (`+6.07 KB`), `✅ TODAS LAS PRUEBAS SUPERADAS`.
- **Estado:** Suite de pruebas superada al 100%; lista la rama `luis` para revisión y push manual.

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Paso 6 (Escena raíz responsive): creación de `scripts/nucleo/ControladorPrincipal.gd` y `escenas/principal/juego_principal.tscn` (`FondoBase`, `ContenedorMundo` para Eliel y `CapaHUD` capa 10 para Félix), configurada como `run/main_scene` en `project.godot`.
- **Estado:** Arquitectura base del Día 1 completada y verificada en Godot 4.7.2 (`godot --headless --quit` sin errores). Listo para integración de Eliel y Félix.

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Paso 5 (Persistencia JSON): creación de `globales/GestorGuardado.gd` con guardado en `user://byte_empire_save.json`, respaldo `.bak`, migración de esquema (`VERSION_ESQUEMA = 1`), autoguardado cada 30 s, guardado en cierre/pausa móvil y registro como Autoload en `project.godot`.
- **Estado:** `GestorGuardado` verificado sin errores ni advertencias en Godot 4.7.2; pendiente Paso 6 (Escena raíz responsive e integración).

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Paso 4 (Salas y Contratos): creación de `globales/GestorSalas.gd` con límite de 6 salas (`Sala A` a `Sala F`), slots 4x4 (PCs/Racks), contratos por rango (`D` a `S`), recálculo de métricas eléctricas/térmicas/producción y registro como Autoload en `project.godot`.
- **Estado:** `GestorSalas` verificado sin errores ni advertencias en Godot 4.7.2; pendiente Paso 5 (`GestorGuardado.gd`).

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Paso 3 (Economía y Monetización): creación de `globales/GestorEconomia.gd` con doble moneda (`creditos`, `gemas`), ingresos pasivos en `_process`, *boosts* temporales, Pase de Fundador (+25%), señales oficiales y registro como Autoload en `project.godot`.
- **Estado:** `GestorEconomia` verificado sin errores ni advertencias en Godot 4.7.2; pendiente Paso 4 (`GestorSalas.gd`).

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Paso 2 (Utilidades DRY): creación de `scripts/nucleo/UtilidadesJuego.gd` (`class_name UtilidadesJuego`) con funciones estáticas de saneamiento (`sanear_flotante`, `sanear_entero`), fórmulas escaladas (`calcular_costo_escalado`, `calcular_produccion_escalada`, `obtener_hito_visual`) y formateo compacto para UI (`formatear_dinero`, `formatear_watts`, `formatear_temperatura`).
- **Estado:** `UtilidadesJuego.gd` verificado sin errores ni advertencias en Godot 4.7.2; pendiente Paso 3 (`GestorEconomia.gd`).

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Paso 1 (Arquitectura base): creación de estructura de directorios en español con `.gitkeep`, configuración responsive/Compatibility en `project.godot` (720x1280, `canvas_items`, `expand`, filtro `Nearest`), `.gitignore`, `.gitattributes` (`LF`) y verificación de `LICENSE` (GNU GPL v3.0).
- **Estado:** Proyecto base listo para abrir en Godot 4.7.2; pendiente Paso 2 (Autoloads del núcleo).

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Actualización de `AGENTS.md` y `README.md` con el mapa explícito de ramas (`main`, `luis`, `eliel`, `felix`), regla de commits atómicos (`Conventional Commits` en español), principio DRY y declaración de uso ético de IA bajo **GNU GPL v3.0**.
- **Estado:** Gobernanza actualizada; sin archivos `.gd` pendientes de compilación.

### [2026-12-04] | Rama: `luis` | Responsable: Luis
- **Cambios:**
  - Creación de la rama de trabajo `luis` a partir de `avance`.
  - Documentación maestra inicial en raíz: `AGENTS.md`, `AHORRO_TOKENS.md`, `SANEAMIENTO_DATOS.md`, `BITACORA.md` y actualización ejecutiva de `README.md`.
  - Definición de arquitectura base, mapa de propiedad de carpetas por rol y gobernanza bajo licencia **GNU GPL v3.0**.
- **Estado:** Documentación base lista; pendiente inicialización de `project.godot` y Autoloads en Godot 4.7.2.
