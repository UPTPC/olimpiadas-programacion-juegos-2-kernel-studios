# Protocolo de Ahorro de Tokens y Eficiencia con IA

Este documento define las reglas obligatorias para **Luis, Eliel y Félix** al trabajar con asistentes de IA o IDEs agénticos en **Byte Empire**.

---

## 1. Reglas de Oro para Prompts y Contexto
1. **Ediciones quirúrgicas, nunca regenerar archivos completos:**
   - Prohibido pedir "reescribe todo el script" si solo se cambia una función o señal.
   - Solicitar parches puntuales indicando archivo, función y cambio exacto.
2. **Prohibido leer fuera de tu rol o archivos pesados:**
   - No adjuntar ni pedir a la IA que explore carpetas ajenas a tu rol (ver mapa en `AGENTS.md`).
   - Prohibido leer o indexar binarios, assets gráficos/audio, archivos `.import`, ni la carpeta oculta `.godot/`.
3. **Consulta mínima de contexto antes de preguntar:**
   - Antes de pedir explicaciones sobre estructura, reglas o estado del proyecto, leer únicamente:
     1. `AGENTS.md`
     2. Las **últimas 10 líneas** de `BITACORA.md`
4. **Una tarea por prompt:**
   - Evitar mezclar múltiples módulos en una sola petición. Si un cambio afecta otro rol, documentar la señal requerida en lugar de editar el otro módulo.
5. **Respuestas directas:**
   - Pedir a la IA código GDScript tipado y listo para pegar o parchear, sin resúmenes largos ni explicaciones redundantes.

---

## 2. Plantilla Corta de Prompt Estándar (Eliel y Félix)
Copiar y completar solo los campos necesarios al iniciar una tarea:

```text
Rol: [Eliel - Salas/Pisos | Félix - UI/UX/Balance]
Objetivo: [Qué función, escena o ajuste necesito en 1 línea]
Archivo(s): [Ruta exacta dentro de mi carpeta]
Señales/Autoloads involucrados: [Ej. GestorEconomia.creditos_cambiados]
Restricción: Edita solo la función indicada, usa tipado estático GDScript y respeta AGENTS.md.
```

### Ejemplo rápido
```text
Rol: Eliel - Salas/Pisos
Objetivo: Limitar a máximo 4 PCs por sala al comprar un equipo nuevo.
Archivo(s): scripts/piso_01_datacenter/sala_datacenter.gd
Señales/Autoloads involucrados: GestorSalas.sala_actualizada
Restricción: Edita solo `agregar_pc()`, tipado estático y validación según SANEAMIENTO_DATOS.md.
```
