# Byte Empire

Videojuego de gestión y simulación empresarial (**Tycoon**) en perspectiva isométrica 2.5D desarrollado por **Kernel Studio** en **Godot Engine 4.7.2** para **Web** y **Android** (Olimpiadas de Programación de Juegos 2027).

El jugador comienza en un cuarto provisional y escala su corporación tecnológica hasta consolidar un edificio de 4 pisos operativos:
1. **Piso 1 — Data Center:** Infraestructura, servidores, PCs, racks, consumo eléctrico (Watts) y control térmico.
2. **Piso 2 — Software:** Desarrollo de aplicaciones, servicios y plataformas digitales.
3. **Piso 3 — Hardware y Robótica:** Diseño, ensamblaje y automatización física.
4. **Piso 4 — I+D e Inteligencia Artificial:** Investigación avanzada y sistemas autónomos de alto rendimiento.

---

## Equipo — Kernel Studio
- **Luis Jiménez** (`@luisjimenez31377-tech`) — Capitán / Core, Autoloads, Persistencia y Monetización
- **Eliel Serven** (`@Tech-Flow-404`) — Backend / Lógica de Pisos y Salas
- **Félix Bracho** (`@felixbracho771-lgtm`) — UI/UX, Balance y QA

---

## Estructura de Carpetas
```text
├── AGENTS.md                   # Reglas obligatorias para equipo e IA
├── AHORRO_TOKENS.md            # Protocolo de eficiencia de prompts
├── SANEAMIENTO_DATOS.md        # Esquema JSON y validación de datos
├── BITACORA.md                 # Registro cronológico de avances
├── LICENSE                     # Licencia GNU GPL v3.0
├── project.godot               # Configuración Godot 4.7.2 (Compatibility 720x1280)
├── globales/                   # Autoloads (GestorEconomia, GestorSalas, GestorGuardado)
├── scripts/
│   ├── nucleo/                 # Lógica central y monetización (Luis)
│   ├── piso_01_datacenter/     # Lógica de salas y pisos (Eliel)
│   └── interfaz/               # Scripts de UI/UX (Félix)
├── escenas/
│   ├── principal/              # Escena raíz y navegación (Luis)
│   ├── piso_01_datacenter/     # Escenas de pisos/salas (Eliel)
│   └── interfaz/               # Pantallas, HUD y menús (Félix)
├── recursos/                   # Recursos de datos y balance (Félix)
└── recursos_graficos/          # Sprites, iconos y fuentes libres (Félix)
```

---

## Cómo Abrir en Godot 4.7.2
1. Clonar el repositorio:
   ```bash
   git clone https://github.com/UPTPC/olimpiadas-programacion-juegos-2-kernel-studios.git
   cd olimpiadas-programacion-juegos-2-kernel-studios
   ```
2. Abrir **Godot Engine 4.7.2**, seleccionar **Importar** y elegir `project.godot` en la raíz del proyecto.
3. Verificar que el renderizador esté en modo **`Compatibility`** y la resolución base en **`720x1280`** (vertical).

---

## Flujo de Ramas, Commits Atómicos y Reglas de Competencia
| Rama | Responsable | Alcance |
| :--- | :--- | :--- |
| `main` | Equipo / Capitán | Producción y evaluación; solo merges 100% estables y probados |
| `luis` | **Luis** | Capitán, Core, Autoloads, monetización e integración |
| `eliel` | **Eliel** | Backend, simulación de salas, cuarto técnico y pisos 2–4 |
| `felix` | **Felix** | UI/UX, balance de datos `.tres`, recursos visuales y QA |

- **Ramas auxiliares de competencia:** `avance` (integración de equipo) y `produccion` (despliegues en tiempo real).
- **Commits atómicos (`Conventional Commits` en español):** Cada módulo, archivo o actualización funcional en la rama activa debe quedar registrada en un commit atómico (ej. `docs(gobernanza): ...`, `feat(economia): ...`).
- **Principio DRY:** Cero código repetitivo; priorizar funciones utilitarias centralizadas y comunicación por señales.
- **Uso ético de IA y propiedad intelectual:** Todo código asistido por IA y cada asset (audio, imagen, fuente) debe ser propio o compatible con **GNU GPL v3.0**.

---

## Licencia
Este proyecto se distribuye bajo la licencia **GNU General Public License v3.0 (GNU GPL v3.0)**. Consulta el archivo [LICENSE](LICENSE) para más detalles.
