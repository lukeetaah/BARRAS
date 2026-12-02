# Informe de validación — 2026-12-02

## Alcance e Identidad

Se inspeccionó el directorio activo (`BARRAS`), el estado de Git (no es un repositorio Git), las instrucciones previas (`AGENTS.md`) y el entorno local. Se confirmó que el workspace corresponde únicamente a **BARRAS** y no se modificó ni mezcló ningún archivo de LABURANTE ni de proyectos externos.

## Comprobaciones Ejecutadas

Verificación estática ejecutada mediante `python work/verify_barras_static.py` tras la última edición:

- **Archivos obligatorios y documentación del comité:** 13 documentos bajo `docs/` + `AGENTS.md`, `README.md`, `project.godot`, `export_presets.cfg`, `scenes/main.tscn`, `scenes/benchmark.tscn` — **OK**.
- **Scripts GDScript:** 17 archivos `.gd` verificados con paréntesis/corchetes/llaves balanceados, indentación consistente con tabuladores, `class_name` únicos, rutas `preload("res://...")` válidas, sin casts `as <Enum>`, sin conexiones rotas a métodos locales, sin sombreado de `floor()` ni referencias prohibidas de red/LABURANTE — **OK**.
- **Combate y UI responsiva:** Cadenas de `AttackSpec` consistentes (`light_1..3`, `heavy_1`, `counter`, `throw`, `improvised`, `ground_finisher`) y paneles modales contenidos en `CenterContainer` + `ScrollContainer` con márgenes `safe_area` — **OK**.
- **Escenas `.tscn`:** `scenes/main.tscn` y `scenes/benchmark.tscn` apuntan a scripts existentes — **OK**.
- **Presupuesto de facciones:** Las 8 facciones ficticias en `scripts/core/game_state.gd` suman exactamente **35 puntos** cada una — **OK**.
- **Configuración de proyecto y export offline:** `project.godot` declara `config/name="BARRAS"`, `window/stretch/aspect="expand"`, `emulate_mouse_from_touch=false` y renderer provisional `gl_compatibility`; `export_presets.cfg` prepara presets Windows Desktop y Android con `permissions/internet=false` y `permissions/access_network_state=false` — **OK**.

## Bloqueadores de Entorno (Lo Que No Pudo Ejecutarse)

Al 2026-12-02, siguen ausentes en PATH y en el entorno inspeccionado:
- **Godot 4.7.2 estable** (binario del editor/CLI y export templates oficiales).
- **Java/JDK, Android SDK, `adb` y Gradle**.
- **MSBuild** y entorno macOS/Xcode (para iOS).

Por consiguiente:
- No se ejecutaron `scenes/main.tscn` ni `scenes/benchmark.tscn` dentro de Godot 4.7.2.
- No se comparó en hardware real el rendimiento entre los renderers `mobile` y `gl_compatibility`.
- No se generaron binarios `.apk` (Android) ni `.exe` (Windows).
- No se declara completado ni validado el vertical slice de 10–15 minutos, ni se afirman métricas de FPS, batería o estabilidad térmica de 20 minutos.

## Conclusión

La fundación modular completa de BARRAS y la documentación del comité quedaron integradas y aprobadas en revisión estática con 0 errores. El siguiente paso imprescindible es instalar Godot 4.7.2 estable + export templates (y el toolchain Android/JDK cuando se busque el APK) para ejecutar `docs/QA_CHECKLIST.md` y `docs/BENCHMARK_PROTOCOL.md`.
