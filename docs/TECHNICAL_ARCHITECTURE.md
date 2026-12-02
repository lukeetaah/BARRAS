# BARRAS — arquitectura técnica

## Decisión de Renderer y Postura Provisional

La base usa una escena 3D nativa de Godot 4.7.2 con gameplay compartido para Android y Windows. `project.godot` mantiene `gl_compatibility` como valor inicial conservador (`ADR-001`) hasta ejecutar la comparativa controlada contra `mobile` en hardware real usando `scenes/benchmark.tscn`.

`scenes/benchmark.tscn` detecta el renderer activo mediante `RenderingServer.get_current_rendering_method()` (soportando `--rendering-method mobile` y `--rendering-method gl_compatibility`), mide FPS, frame time promedio, percentiles p95/p99/máximo, trabajo real de CPU (`TIME_PROCESS + TIME_PHYSICS_PROCESS`), memoria estática y objetos de renderizado, y exporta un reporte JSON/CSV en `user://benchmarks/`. GPU, temperatura y batería requieren herramientas del sistema y no se infieren desde código.

## Separación Modular de Sistemas

- `scripts/core/game_state.gd`: `FactionSpec` (presupuesto exacto de 35 puntos para las 8 facciones), `AttackSpec` (frame data, alcance, ángulo, hit-stop, ruptura de guardia) y definiciones de datos sin estado mutable global oculto.
- `scripts/core/input_router.gd`: abstracción única para teclado (WASD + flechas + acciones), mouse (opcional bloqueo/ataque), gamepad y multitouch. Soporta `action_pressed`, `action_released`, `is_action_held()`, remapeo local, detección automática de dispositivo activo y `reset_all()`.
- `scripts/core/performance_profile.gd`: perfiles `ECO`, `BALANCEADO` y `ALTO` con cambios reales sobre `Engine.max_fps`, `viewport.scaling_3d_scale`, sombras direccionales (apagadas / 2 splits / 4 splits y distancia máxima), multiplicador de partículas y cadencia de IA distante. Observa `TIME_PROCESS + TIME_PHYSICS_PROCESS` con histéresis sostenida.
- `scripts/core/save_system.gd`: guardado local versionado (`schema_version = 1`) en `user://barras_save.json`, con escritura atómica (`save.tmp` -> verificación SHA-256 -> backup `.bak` -> reemplazo) y recuperación automática ante corrupción. Guarda preferencias, configuración táctil, `PLAYER_SIGNATURE`, `CITY_MEMORY` y checkpoint de zona.
- `scripts/core/player_signature.gd`: `PLAYER_SIGNATURE`, seguimiento local no manipulativo de 6 ejes (`aggression`, `technique`, `evasion`, `leadership`, `awareness`, `survival`) y cálculo dinámico con confianza de los 6 perfiles.
- `scripts/core/city_memory.gd`: `CITY_MEMORY`, registro de decisiones visibles (térmica cortada, trato al campana, ruta usada, evidencia recuperada, rumores y reputación por facción).
- `scripts/core/combat_director.gd`: gestor de tokens de ataque (máx. 2 simultáneos), asignación de anillos interno/externo, asistencia suave de puntería (`target_assist`) y coordinación de patrulla/alerta.
- `scripts/core/camera_rig.gd`: cámara 3D top-down oblicua con seguimiento suavizado, zoom configurable, encuadre dinámico y atenuación de muros/volúmenes que obstruyan la línea de visión hacia el jugador.
- `scripts/actors/player_controller.gd`: movimiento con gravedad, sprint con aguante, esquiva direccional con i-frames, bloqueo/parry/contraataque, cadena de combos con buffer de entrada, proyección (`throw`) y detección de zona oscura/sigilo.
- `scripts/actors/enemy_controller.gd`: máquina de estados completa (`IDLE`, `OBSERVE`, `APPROACH`, `CIRCLE`, `FLANK`, `WINDUP`, `ATTACK`, `RECOVER`, `DEFEND`, `RETREAT`, `STUNNED`, `SURRENDERED`, `THROWN`, `DEFEATED`) con colisión entre actores, separación física en cada tick y materiales cacheados.
- `scripts/actors/ally_controller.gd`: compañero **Rama**, formación dinámica, protección de espalda ante flanqueadores en `WINDUP`, reacción a peligro y memoria de evento.
- `scripts/audio/procedural_audio.gd`: síntesis PCM16 en memoria RAM (sin archivos externos) con límite de voces para golpes, esquive, click de pistas/térmica y alerta urbana.
- `scripts/ui/mobile_controls.gd`: joystick virtual y botones multitouch por `touch.index`, zonas seguras (`DisplayServer.get_display_safe_area()`), soporte zurdo, opacidad/tamaño/deadzone ajustables y limpieza ante `touch.canceled` o pausa/foco perdido.
- `scripts/ui/hud_overlay.gd`: menú principal, pausa, ajustes gráficos/controles/remapeo, HUD legible en español argentino, prompts dinámicos por dispositivo activo y panel de expediente (`PLAYER_SIGNATURE` / `CITY_MEMORY`).
- `scripts/world/neighborhood_builder.gd`: construcción modular de **Zona A (Pasaje del Andén)** y **Zona B (Patio Lateral del Club Social El Relámpago)** con coliders reales, nichos de sigilo, testigos poco confiables, pistas interactuables y rutas de escape.
- `scripts/core/game_root.gd`: coordinador de escena principal, ciclo de partida, pausas y conexión de módulos.
- `scripts/benchmark/benchmark_scene.gd`: benchmark repetible con personajes articulados animados, física, luces/sombras, partículas con transparencia, cámara móvil, fases cronometradas y salida JSON/CSV.

## Decisiones Aplazadas

- No se habilita Forward+ ni se fija `mobile` vs `gl_compatibility` sin mediciones reales en Godot 4.7.2 y hardware representativo.
- No se declara estabilidad térmica ni autonomía de batería hasta completar pruebas sostenidas de 20 minutos en Android real.
- No se agregan dependencias de red, cuentas, telemetría ni assets externos sin auditoría previa en `docs/THIRD_PARTY_NOTICES.md`.
