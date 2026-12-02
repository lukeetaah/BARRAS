# BARRAS — Architecture Decision Records (`DECISIONS.md`)

Registro oficial de decisiones del Director Ejecutivo frente a hallazgos y objeciones del Auditor QA Hostil y especialistas.

---

### ADR-001: Renderer provisional `gl_compatibility` hasta completar benchmark en hardware
- **Contexto:** Directiva Sección 4 exige comparar `mobile` vs `gl_compatibility` antes de fijar renderer definitivo. Godot 4.7.2 no está disponible en este entorno.
- **Objeción QA:** No usar el benchmark actual (cápsulas rígidas, materiales sin compartir y `_renderer_label()` erróneo) para decidir renderer.
- **Decisión:** Mantener `gl_compatibility` como valor inicial conservador en `project.godot`, corregir primero `scenes/benchmark.tscn` para que use `RenderingServer.get_current_rendering_method()`, materiales compartidos, esqueletos/partes animadas, `CharacterBody3D`, partículas con alfa y exportación CSV/JSON, y aplazar la elección definitiva hasta ejecutar el protocolo en Godot 4.7.2 + Android/Windows reales.

### ADR-002: `PerformanceProfile` debe modificar costos reales de GPU/CPU, no solo `Engine.max_fps`
- **Contexto:** La versión previa dejaba `BALANCED` y `HIGH` idénticos (`60 FPS`) y medía `delta` (incluyendo el sleep de `max_fps`), volviendo inalcanzable o inválida la adaptación.
- **Objeción QA:** Un perfil `ECO` a 30 FPS con sombras completas y escala 1.0 sigue quemando GPU en gama baja; medir `delta` confunde limitación de FPS con cuello de botella.
- **Decisión:** Aceptada íntegramente. `PerformanceProfile` ajusta `viewport.scaling_3d_scale`, `shadow_enabled`, `directional_shadow_mode` / distancia, densidad de partículas y cadencia de IA lejana, midiendo `Performance.TIME_PROCESS + TIME_PHYSICS_PROCESS`. Nunca modifica colisiones ni balance.

### ADR-003: `stretch/aspect="expand"` + Safe Areas en lugar de `"keep"`
- **Contexto:** `project.godot` usaba `canvas_items` sin `aspect`, heredando `"keep"` (letterbox en celulares modernos `20:9`).
- **Objeción QA:** En pantallas anchas aparecen franjas negras y botones fijos invaden la zona de gesto del sistema.
- **Decisión:** Aceptada. Se fija `window/stretch/aspect="expand"` en `project.godot` y tanto `HudOverlay` como `MobileControls` aplican márgenes calculados desde `DisplayServer.get_display_safe_area()`.

### ADR-004: Separación de entrada táctil y escritorio (`emulate_mouse_from_touch = false`)
- **Contexto:** `MobileControls` aceptaba eventos táctiles y de mouse simultáneamente, arriesgando doble disparo en Android y dejando botones táctiles siempre activos en Windows.
- **Objeción QA:** Falla pruebas multitouch reales y viola la separación de interfaz por plataforma.
- **Decisión:** Aceptada. Se desactiva `emulate_mouse_from_touch` en `project.godot`. `MobileControls` se muestra automáticamente cuando `DisplayServer.is_touchscreen_available()` es verdadero o mediante interruptor explícito de prueba (`F9` / Ajustes), soportando multitouch simultáneo por `touch.index` y limpieza total al pausar.

### ADR-005: Persistencia local atómica y verificada contra corrupción (`SaveSystem`)
- **Contexto:** No existía guardado local para preferencias, `PLAYER_SIGNATURE`, `CITY_MEMORY` ni checkpoints.
- **Objeción QA:** Un cierre abrupto de Android durante escritura puede corromper un JSON único.
- **Decisión:** Aceptada. `SaveSystem` escribe primero a `save.tmp`, verifica longitud y hash SHA-256 embebido en envelope versionado (`schema_version = 1`), respalda el archivo válido previo en `save.bak` y promueve atómicamente, con recuperación automática desde `.bak` si el principal falla.

### ADR-006: Audio procedural en RAM como base temporal verificable
- **Contexto:** No hay archivos `.wav`/`.ogg` licenciados en el repo ni herramientas externas instaladas.
- **Decisión:** Generar `AudioStreamWAV` PCM16 determinísticos en RAM al iniciar (`ProceduralAudio`) para impactos, esquives, pistas y zumbido urbano con tope de voces, manteniendo `THIRD_PARTY_NOTICES.md` en cero dependencias hasta incorporar recursos CC0 auditados.

### ADR-007: `PLAYER_SIGNATURE` estrictamente no manipulativo
- **Contexto:** Necesidad de adaptar encuentros y narrativa sin trampas de balance.
- **Decisión:** `PLAYER_SIGNATURE` solo informa composición táctica, diálogo de testigos y visibilidad de rutas en `CITY_MEMORY`. Se prohíbe alterar daño, salud máxima o precisión por perfil.

### ADR-008: Foco iterativo en `.exe` Windows antes de retomar `.apk` Android
- **Contexto:** Tras probar el primer `.exe`, el usuario reportó sensación prototípica ("cutre"), personajes tipo cápsula ("minions"), movilidad rígida y ausencia de soporte funcional de mouse. Pidió priorizar primero la calidad real del `.exe` (estética porteña realista tipo GTA IV / The Warriors, identidad de hinchada, elecciones claras y soporte completo de mouse) antes de continuar iterando el `.apk`.
- **Decisión:** Mantener intacta la capa compartida (`InputRouter`, `MobileControls`, `PerformanceProfile`) para no romper portabilidad Android, pero concentrar los builds automáticos de push en el `.exe` de Windows (dejando el export Android bajo disparo manual `workflow_dispatch`) hasta alcanzar una experiencia sólida en escritorio.
