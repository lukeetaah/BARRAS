# BARRAS — Audit Log (`AUDIT_LOG.md`)

Registro de auditoría técnica, de diseño y QA hostil sobre `BARRAS`.

## Auditoría 2026-12-02 (Comité de 3 Especialistas y Verificación Post-Integración)

| ID | Sev | Área | Hallazgo Original | Estado Actual | Referencia |
|---|---|---|---|---|---|
| AUD-001 | **P0** | Entrada | `InputRouter` no leía teclado/gamepad en `_unhandled_input` | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `scripts/core/input_router.gd` |
| AUD-002 | **P0** | Combate IA | `EnemyController` no atacaba jamás al jugador | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `scripts/actors/enemy_controller.gd` |
| AUD-003 | **P0** | Combate | `enemies.erase()` durante iteración saltaba enemigos | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `scripts/core/game_root.gd` |
| AUD-004 | **P0** | Memoria/GPU | `StandardMaterial3D.new()` en cada tick de física | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `player_controller.gd`, `enemy_controller.gd`, `neighborhood_builder.gd` |
| AUD-005 | **P0** | Móvil | Joystick pegado ante pausa/foco perdido o `touch.canceled` | **Validado parse/boot Godot 4.7.2** (pendiente prueba física Android) | `scripts/ui/mobile_controls.gd` |
| AUD-006 | **P1** | Física IA | `move_and_slide()` bloqueado en timer de 160 ms y apilamiento | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `scripts/actors/enemy_controller.gd` |
| AUD-007 | **P1** | Movimiento | Esquiva invertida 180°, sin gravedad y respawn flotando | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `scripts/actors/player_controller.gd` |
| AUD-008 | **P1** | Móvil/UI | `emulate_mouse_from_touch` activo; sin safe areas ni `expand` | **Validado parse/boot Godot 4.7.2** (pendiente prueba física Android) | `project.godot`, `mobile_controls.gd`, `hud_overlay.gd` |
| AUD-009 | **P1** | Rendimiento | `PerformanceProfile` solo cambiaba `max_fps` y medía `delta` | **Validado parse/boot Godot 4.7.2** (pendiente benchmark hardware) | `scripts/core/performance_profile.gd` |
| AUD-010 | **P1** | Benchmark | `_renderer_label()` erróneo, sin animación, materiales sin compartir ni exportación | **Validado parse/boot Godot 4.7.2** (pendiente benchmark hardware) | `scripts/benchmark/benchmark_scene.gd` |
| AUD-011 | **P1** | Persistencia | Sin guardado local ni protección contra corrupción | **Validado parse/boot Godot 4.7.2** (pendiente prueba de juego) | `scripts/core/save_system.gd` |
| AUD-012 | **P1** | Entorno/Audio | Sin coliders, sin oclusión, sin narrativa/zonas ni audio | **Validado parse/boot Godot 4.7.2** (pendiente prueba manual) | `neighborhood_builder.gd`, `camera_rig.gd`, `procedural_audio.gd` |
| AUD-013 | **P0** *(Env)* | Motor/Toolchains | Godot 4.7.2, Java, Android SDK, ADB, Gradle y MSBuild no están instalados en el host Windows local | **Parcialmente mitigado vía CI Godot 4.7.2** (parser/escenas validados y exports `.exe`/`.apk` generados en `46911905685`; ejecución gráfica/hardware sigue pendiente) | `docs/VALIDATION_REPORT.md` |
