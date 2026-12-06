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
| AUD-014 | **P0** | Iluminación SDR | ACES + ambiente `0.24` + niebla `0.022` + sombras `BALANCED` oscurecían la calle | **Corregido en código** (`FILMIC`, ambiente `0.62`, torres de estadio, tachos con fuego) | `neighborhood_builder.gd`, `porteno_materials.gd` |
| AUD-015 | **P0** | UI / Input | Rebind emitía antes de `set_meta`; `ESC` rompía diálogos y pantalla final | **Corregido en código** (meta previa, cancelación `ESC`, lock modal) | `hud_overlay.gd`, `game_root.gd` |
| AUD-016 | **P0** | HUD / Intuitividad | Muro de texto arriba a la izquierda sin barras de combate ni barra del rival principal | **Corregido en código** (barras Salud/Aguante/Mística/Combo/Boss + banners) | `hud_overlay.gd` |
| AUD-017 | **P0** | Cámara | Cámara del menú quedaba detrás de `EdificioQuiosco` y oclusión ignoraba ancho de muros | **Corregido en código** (cámara dentro de calle + chequeo de extensión) | `camera_rig.gd` |
| AUD-018 | **P1** | Combate / VFX | Pickups poco visibles, sin launcher/juggle, sin proyectiles ni chispas | **Corregido en código** (`CombatVfxPool`, `ProjectilePool`, `launcher`, `AVALANCHA`, `BOTELLERO`) | `combat_vfx_pool.gd`, `projectile_pool.gd` |
| AUD-019 | **P0** | Combate / Input | Click izquierdo emitía golpe y disparo de proyectiles al mismo tiempo; Click derecho activaba un gancho sin contexto | **Corregido en código**: Click Izq piña, Click Der pesado; se eliminó por completo el gancho de desplazamiento, las cápsulas y la emisión de proyectiles del jugador | `input_router.gd`, `player_controller.gd`, `game_root.gd` |
| AUD-020 | **P1** | Dirección / Narrativa | La premisa tenía tono de aventura genérica y no anclaba la época ni las consecuencias de una rivalidad de barras | **Corregido en código y documentación**: Buenos Aires 2005, barras ficticias, locutorio, Polaroid de un rival asesinado y decisión persistente sobre la evidencia | `game_state.gd`, `city_memory.gd`, `neighborhood_builder.gd`, `game_root.gd` |
| AUD-021 | **P1** | Render / Arte | Escritorio en `gl_compatibility`, sombras apagadas en `BALANCED` y personajes con albedo plano daban apariencia de juguete | **Histórico; supersedido por ADR-022** para priorizar Web Compatibility | `project.godot`, `docs/DECISIONS.md` |

## Auditoría de reconversión a fútbol — 2026-12-06

| ID | Sev | Área | Hallazgo | Estado | Referencia |
|---|---|---|---|---|---|
| AUD-022 | **P0** | Producto | La escena principal todavía arrancaba el beat 'em up y no existía una pelota jugable | **Corregido en fuente**: `FootballMatch` arranca desde `main.tscn`, con pelota, campo y dos equipos | `scenes/main.tscn`, `scripts/football/football_match.gd` |
| AUD-023 | **P0** | Gameplay | No había partido 5 contra 5, goles, control, pases ni remates | **Implementado; importación/arranque headless validados en CI Godot 4.7.2; playtest gráfico pendiente** | `scripts/football/football_ball.gd`, `football_player.gd`, `football_team.gd` |
| AUD-024 | **P1** | IA | No existían roles de compañero, rival y arquero para fútbol | **Implementado en versión inicial; pendiente playtest y balance** | `scripts/football/football_match.gd` |
| AUD-025 | **P1** | Web | No había preset de exportación Web ni renderer Compatibility primario | **Corregido y exportación Web validada en CI Godot 4.7.2; prueba interactiva de navegador pendiente** | `project.godot`, `export_presets.cfg`, `docs/VALIDATION_REPORT.md` |
| AUD-026 | **P0** | Online | El pedido requiere red, pero las instrucciones locales prohíben servicios de red y permisos online | **Bloqueado por gobernanza, documentado como pendiente; no se simula** | `docs/DECISIONS.md`, `docs/TECHNICAL_ARCHITECTURE.md` |
| AUD-027 | **P0** | Flujo Web | La escena iniciaba el partido sin menú, selección de equipo ni regreso al flujo principal | **Corregido en fuente; pendiente prueba gráfica Web en CI/navegador** | `scenes/main.tscn`, `scripts/football/football_frontend.gd`, `football_hud.gd` |
| AUD-028 | **P1** | IA / Gameplay | Compañeros y rivales perseguían la pelota sin roles, apoyos ni decisiones de pase | **Corregido en fuente con roles, presión, coberturas y decisiones temporizadas; pendiente balance en playtest** | `scripts/football/football_match.gd`, `football_player.gd` |
| AUD-029 | **P1** | Reglas / Contacto | Las entradas no tenían consecuencias reglamentarias ni reanudación de juego | **Corregido en fuente con faltas, amarillas, rojas y tiro libre offline; pendiente prueba manual de balance** | `scripts/football/football_match.gd`, `football_player.gd` |
| AUD-030 | **P1** | Decisiones | El usuario podía ejecutar acciones, pero no cambiar el plan colectivo durante el partido | **Corregido en fuente con TAB: equilibrio, presión alta y contraataque; el plan modifica apoyos y amplitud de la IA** | `scripts/football/football_match.gd`, `football_hud.gd` |
| AUD-031 | **P0** | Flujo de selección | El menú mostraba una selección de jugadores incompleta: al llegar a cinco no había forma clara de reemplazar, y el nombre podía pisarse al cambiar de equipo | **Corregido en fuente: selección toggle 0–5, inicio bloqueado hasta completar 5 y nombre propio preservado** | `scripts/football/football_frontend.gd` |
| AUD-032 | **P1** | Banca / identidad | El barrio elegido no tenía presencia en la escena del partido | **Corregido en fuente: reservas visibles sentadas junto al alambrado con nombre y rol** | `scripts/football/football_match.gd` |
| AUD-033 | **P0** | Estado de partido | ESC compartía `match_running` con saque, gol y tiro libre; podía convertir una pausa en una reanudación accidental | **Corregido en fuente: pausa independiente y simulación congelada por fase** | `scripts/football/football_match.gd`, `football_player.gd`, `football_ball.gd` |
| AUD-034 | **P1** | Disciplina | La tarjeta roja directa estaba definida pero no era alcanzable desde entradas de alta velocidad | **Corregido en fuente: entrada a destiempo de alta velocidad puede producir roja directa, con cambio automático de jugador** | `scripts/football/football_match.gd` |
| AUD-035 | **P1** | Controles | Los botones de acción no cubrían todas las acciones en gamepad y el HUD no explicaba el plan táctico | **Corregido en fuente: D-pad, botón Back, pausa y etiqueta de plan; pendiente prueba física del dispositivo** | `scripts/football/football_input_router.gd`, `football_hud.gd` |
# Auditoría de interfaz adaptable — 2026-12-06

- **P2 — Posición de acciones fuera del viewport al cambiar tamaño:** los botones PASE, PATEAR, REINICIAR y VOLVER AL MENÚ usaban coordenadas absolutas de 1280×720. En ventanas más pequeñas podían quedar cortados. Se anclaron los botones de borde inferior al borde inferior derecho y la ayuda al borde inferior izquierdo. El smoke QA incorpora una comprobación de contención en 960×540; pendiente ejecutar con Godot 4.7.2 CI porque este entorno no resuelve GitHub y no tiene Godot instalado.
