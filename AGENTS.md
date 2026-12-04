ANTES DE EJECUTAR CUALQUIER TAREA, LEE ESTE ARCHIVO Y `AHORRO_TOKENS.md`

# Reglas Maestras del Proyecto — Byte Empire

## 1. Contexto Técnico
- **Proyecto:** Byte Empire (Tycoon / simulación empresarial isométrica 2.5D)
- **Equipo:** Kernel Studio
- **Motor:** Godot Engine 4.7.2
- **Renderizado:** `Compatibility`
- **Resolución base:** `720x1280` (orientación vertical; soporte objetivo para **Web** y **Android**)
- **Idioma del repositorio:** Carpeta raíz, escenas, scripts y documentación en **español**
- **Licencia:** **GNU GPL v3.0** (ver `LICENSE`)

---

## 2. Mapa Estricto de Propiedad de Archivos
Para evitar conflictos de fusión en Git, cada integrante trabaja exclusivamente dentro de sus rutas asignadas:

| Integrante | Rol | Rutas y archivos asignados |
| :--- | :--- | :--- |
| **Luis** (`@luisjimenez31377-tech`) | Capitán / Core y Monetización | `globales/`, `scripts/nucleo/`, `escenas/principal/`, `project.godot`, `LICENSE`, `*.md` en raíz |
| **Eliel** (`@Tech-Flow-404`) | Backend / Lógica de Pisos y Salas | `escenas/piso_01_datacenter/` (y futuros pisos 2–4), `scripts/piso_01_datacenter/` |
| **Félix** (`@felixbracho771-lgtm`) | UI/UX, Balance y QA | `escenas/interfaz/`, `scripts/interfaz/`, `recursos/`, `recursos_graficos/` |

---

## 3. Reglas de Git y Flujo de Ramas
1. **Aislamiento de roles:** Nadie modifica carpetas ni archivos fuera de su rol sin autorización explícita del Capitán (Luis).
2. **Rama base de desarrollo:** Todo desarrollo parte de la rama `luis` (integración hacia `avance` y despliegue en `produccion`).
3. **Protección de `main`:** La rama `main` solo se actualiza cuando un hito está 100% estable, compilado y probado.
4. **Commits claros:** Mensajes cortos y descriptivos en español indicando el módulo afectado (ej. `feat(datacenter): lógica de racks`).
5. **Propiedad intelectual:** Prohibido subir recursos gráficos, tipografías o audios de terceros sin licencia libre compatible con GNU GPL v3.0.

---

## 4. Estándar de Código GDScript
Todo script nuevo o editado debe cumplir sin excepción:

1. **Tipado estático obligatorio** en variables, parámetros y retornos:
   ```gdscript
   var creditos: float = 0.0
   var nivel_sala: int = 1

   func sumar_creditos(cantidad: float) -> void:
       pass
   ```
2. **Convenciones de nombres:**
   - Variables, funciones, señales y archivos `.gd`/`.tscn`: `snake_case` en español (ej. `calcular_consumo_watts()`, `sala_actualizada`).
   - Clases (`class_name`) y nodos principales: `PascalCase` en español (ej. `GestorEconomia`, `SalaDataCenter`).
   - Constantes: `MAYUSCULAS_CON_GUIONES` (ej. `MAX_PCS_POR_SALA`).
3. **Comunicación desacoplada:**
   - Prohibido acoplar nodos mediante rutas frágiles (`get_node("../../...")`) entre sistemas distintos.
   - Toda comunicación entre UI, Salas y Núcleo se realiza mediante **señales oficiales** emitidas por los Autoloads (`GestorEconomia`, `GestorSalas`, `GestorGuardado`).
4. **Integridad de datos:** Cualquier modificación de economía, energía o guardado debe respetar las reglas de `SANEAMIENTO_DATOS.md`.
