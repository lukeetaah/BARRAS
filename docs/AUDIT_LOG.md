# BARRAS — Audit Log (`AUDIT_LOG.md`)

Registro de auditoría técnica, de diseño y QA hostil sobre `BARRAS`.

## Auditoría 2026-12-02 (Comité de 3 Especialistas y Verificación Post-Integración)

| ID | Sev | Área | Hallazgo Original | Estado Actual | Referencia |
|---|---|---|---|---|---|
| AUD-001 | **P0** | Entrada | `InputRouter` no leía teclado/gamepad en `_unhandled_input` | **Corregido en código** (pendiente validación Godot 4.7.2) | `scripts/core/input_router.gd` |
| AUD-002 | **P0** | Combate IA | `EnemyController` no atacaba jamás al jugador | **Corregido en código** (FSM con `WINDUP`, `ATTACK`, `RECOVER` y tokens) | `scripts/actors/enemy_controller.gd` |
| AUD-003 | **P0** | Combate | `enemies.erase()` durante iteración saltaba enemigos | **Corregido en código** (`enemies.duplicate()` en snapshot) | `scripts/core/game_root.gd` |
| AUD-004 | **P0** | Memoria/GPU | `StandardMaterial3D.new()` en cada tick de física | **Corregido en código** (materiales cacheados/compartidos) | `player_controller.gd`, `enemy_controller.gd`, `neighborhood_builder.gd` |
| AUD-005 | **P0** | Móvil | Joystick pegado ante pausa/foco perdido o `touch.canceled` | **Corregido en código** (`reset_inputs()` en pausa/foco/cancel) | `scripts/ui/mobile_controls.gd` |
| AUD-006 | **P1** | Física IA | `move_and_slide()` bloqueado en timer de 160 ms y apilamiento | **Corregido en código** (`move_and_slide()` cada tick + `collision_mask = 1 \| 2` + separación) | `scripts/actors/enemy_controller.gd` |
| AUD-007 | **P1** | Movimiento | Esquiva invertida 180°, sin gravedad y respawn flotando | **Corregido en código** (`+basis.z`, gravedad `24.0`, respawn `y=0.05`) | `scripts/actors/player_controller.gd` |
| AUD-008 | **P1** | Móvil/UI | `emulate_mouse_from_touch` activo; sin safe areas ni `expand` | **Corregido en código** (`project.godot`, safe areas en `MobileControls` y `HudOverlay`) | `project.godot`, `mobile_controls.gd`, `hud_overlay.gd` |
| AUD-009 | **P1** | Rendimiento | `PerformanceProfile` solo cambiaba `max_fps` y medía `delta` | **Corregido en código** (`scaling_3d_scale`, sombras, partículas, `TIME_PROCESS+TIME_PHYSICS_PROCESS`) | `scripts/core/performance_profile.gd` |
| AUD-010 | **P1** | Benchmark | `_renderer_label()` erróneo, sin animación, materiales sin compartir ni exportación | **Corregido en código** (`RenderingServer.get_current_rendering_method()`, rig articulado, alfa, JSON) | `scripts/benchmark/benchmark_scene.gd` |
| AUD-011 | **P1** | Persistencia | Sin guardado local ni protección contra corrupción | **Corregido en código** (`save.tmp` + SHA-256 + `.bak`) | `scripts/core/save_system.gd` |
| AUD-012 | **P1** | Entorno/Audio | Sin coliders, sin oclusión, sin narrativa/zonas ni audio | **Corregido en código** (2 zonas, testigos, `CameraRig` oclusión, `ProceduralAudio`) | `neighborhood_builder.gd`, `camera_rig.gd`, `procedural_audio.gd` |
| AUD-013 | **P0** *(Env)* | Motor/Toolchains | Godot 4.7.2, Java, Android SDK, ADB, Gradle y MSBuild no están instalados | **Bloqueador externo activo** | `docs/VALIDATION_REPORT.md` |
