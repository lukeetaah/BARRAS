# Informe de validación — 2026-12-02

## Alcance e Identidad

Se inspeccionó el directorio activo (`BARRAS`), el estado Git y las instrucciones (`AGENTS.md`). Se confirmó que el workspace contiene únicamente **BARRAS** y no se modificó ni mezcló ningún archivo de LABURANTE ni de proyectos externos.

## Comprobaciones Ejecutadas

### 1. Revisión Estática (`python work/verify_barras_static.py`)
- **Archivos obligatorios y documentación del comité:** 13 documentos bajo `docs/` + `AGENTS.md`, `README.md`, `project.godot`, `export_presets.cfg`, `icon.svg`, `scenes/main.tscn`, `scenes/benchmark.tscn` — **OK**.
- **Scripts GDScript:** 17 archivos `.gd` verificados (delimitadores balanceados, indentación con tabuladores, `class_name` únicos, rutas `preload("res://...")` válidas, sin casts `as <Enum>`, sin conexiones rotas a métodos locales, sin sombreado de `floor()`, sin referencias de red ni LABURANTE) — **OK**.
- **Presupuesto de facciones y combate:** las 8 facciones en `scripts/core/game_state.gd` suman **35 puntos** cada una; cadenas `AttackSpec` consistentes — **OK**.

### 2. Validación en Motor Real Godot 4.7.2 y Exports Nativos (GitHub Actions run `46911905685`, commit `3f13fdb`)
- **Motor utilizado:** `Godot Engine v4.7.2.stable.official.ed1daf0bf` + export templates `4.7.2.stable` verificados por SHA-512.
- **Importación y arranque headless:** `--import`, `--quit` (`scenes/main.tscn`) y `scenes/benchmark.tscn --quit` completaron con **0 errores de parser o carga de scripts**.
- **Export Windows Desktop (`--export-release "Windows Desktop"`):** generado `outputs/BARRAS-windows-x64/BARRAS.exe` (`109,147,648` bytes) + `BARRAS.pck` (`156,060` bytes).
- **Export Android Debug (`--export-debug "Android"`):** generado `outputs/BARRAS-android-debug-apk/BARRAS_debug.apk` (`57,753,484` bytes), firmado con debug keystore y verificado con `aapt2 dump permissions` sin `android.permission.INTERNET`.

## Lo Que Sigue Pendiente (Requiere Hardware Real)

- **Ejecución gráfica interactiva en Windows y Android:** los binarios `.exe` y `.apk` fueron compilados y empaquetados por Godot 4.7.2 headless, pero aún **no** fueron ejecutados en pantalla con GPU real ni probados manualmente en dispositivo físico Android (multitouch con dos pulgares, pausa/reanudación, lectura en `16:9` / `20:9`).
- **Benchmark Mobile vs Compatibility:** `scenes/benchmark.tscn` aún requiere corrida en dispositivo Android gama baja/media y PC para decidir definitivamente `gl_compatibility` vs `mobile` (`ADR-001`).
- **Estabilidad térmica y batería:** requiere corrida sostenida de al menos 20 minutos en hardware Android real.
- **Firma de producción Android e iOS:** el APK actual es `debug`-signed para pruebas locales; un release de tienda requiere keystore propio del usuario, e iOS requiere macOS + Xcode.

## Conclusión

La base de BARRAS compila limpia en **Godot 4.7.2 estable** y cuenta con builds nativos reproducibles de **Windows (`.exe`)** y **Android (`.apk` offline)**. El vertical slice completo de 10–15 minutos y los claims de FPS/batería/temperatura quedan supeditados a las pruebas reales en PC y teléfonos Android documentadas en `docs/QA_CHECKLIST.md` y `docs/BENCHMARK_PROTOCOL.md`.

## Actualización de trabajo — 2026-12-03

- Se incorporaron cuatro `HISTORIAS DE ESQUINA` optativas, una por distrito, con persistencia local en `CITY_MEMORY`, registro en el expediente y recompensas explícitas de Mística/perfil.
- `python work/verify_barras_static.py` volvió a pasar: 24 GDScript, 13 documentos, 0 errores.
- Se descargaron y verificaron con SHA-512 los binarios y templates oficiales de Godot `4.7.2.stable.official.ed1daf0bf`.
- Export Windows nuevo: `outputs/BARRAS-win64-v10/BARRAS.exe` + `BARRAS.pck`, generado el 2026-12-03 con `--export-release "Windows Desktop"`.
- Smoke test del nuevo `BARRAS.exe --headless --quit`: código de salida `0`. `python work/verify_barras_static.py`: 24 GDScript, 13 documentos, 0 errores.
- El arranque emite únicamente la advertencia esperable de que screen-space AA no está disponible en `gl_compatibility`; no se alteran colisiones, balance ni entrada.

## Actualización de trabajo — 2026-12-03 — Recorrido de la canchita y build v11

- Se reemplazó la premisa anterior por el recorrido original **La Vuelta de la Canchita**: calle de entrada, talleres y pasillos, canchita protegida con cuatro chicos civiles, cruce fuera del alambrado con el hermano mayor y resolución comunitaria posterior.
- Se añadieron pelota, alambrado, superficie de cancha con textura procedural PBR, waypoint por etapa, memoria persistente de cancha/hermano mayor/resolución y finales coherentes con esas decisiones.
- Se limpiaron las referencias visibles heredadas de otras franquicias; la ambientación, HUD, nombres y materiales quedan propios y offline.
- `python work/verify_barras_static.py`: **PASSED**, 24 GDScript, 13 documentos, 0 errores. `git diff --check`: **PASSED**.
- Godot `4.7.2.stable.official.ed1daf0bf`: importación `0`, arranque headless `0`.
- Export Windows nuevo: `outputs/BARRAS-win64-v11/BARRAS.exe` (`109,147,648` bytes) + `BARRAS.pck` (`311,452` bytes), generado con `--export-release "Windows Desktop"`.
- Smoke test de `BARRAS.exe --headless --quit`: código `0`. La única salida relevante es la advertencia conocida de screen-space AA en `gl_compatibility`; no se declara validación de GPU o hardware físico.

## Actualización de trabajo — 2026-12-03 — Combate limpio y tono 2005

- Se corrigió el bug de entrada que hacía que Click Izq golpeara y disparara proyectiles simultáneamente. El jugador ya no emite proyectiles desde el mouse ni desde `_step_ranged_fire`; Click Der quedó reservado al golpe pesado.
- El gancho `G` dejó de tener fallback aéreo: sólo puede activarse ante un rival aturdido cercano y si la colisión encuentra ese objetivo.
- Se retiraron las cápsulas de armas a distancia del mapa y se acercó/bajó la cámara para una lectura de calle más física. La iluminación se ajustó a un contraste nocturno sobrio, con menos bloom y niebla.
- Se reencuadró la ficción como **La Última Llamada**, Buenos Aires 2005: barras inventadas, locutorio, teléfono público, radio de kiosco, Polaroid de un rival asesinado y una decisión persistente sobre exponer o guardar la evidencia.
- `python work/verify_barras_static.py`: **PASSED**, 24 GDScript, 13 documentos, 0 errores. `git diff --check`: **PASSED**.
- No se generó un `.exe` nuevo en esta pasada: el ejecutable Godot 4.7.2 no está instalado/disponible en el host actual. El último build verificable sigue siendo `outputs/BARRAS-win64-v11/BARRAS.exe`; no se presenta como si incluyera estos cambios de fuente.

## Actualización de trabajo — 2026-12-03 — Build v12

- Rama temporal de build: `codex/barras-v12-build`.
- Commit remoto: `75f1e892bc490a679d6863ab12130a61a2b928a4`.
- GitHub Actions run `47206935309`: **success** con Godot `4.7.2.stable.official.ed1daf0bf`; importación, arranque y exportación Windows completados.
- Artifact remoto verificado: `BARRAS-windows-x64`, SHA-256 `6dda03e0560e750bfca16912b68b7ef06294e543b1218f65b25568f2665ec0a3`.
- Build local descargado: `outputs/BARRAS-win64-v12/BARRAS.exe` (`109,147,648` bytes) + `BARRAS.pck` (`311,004` bytes).
- Smoke test local del ejecutable: `RUN_EXIT=0`. QA estática: **PASSED**, 24 GDScript, 13 documentos, 0 errores. No se declara validación gráfica/GPU por este smoke test.

## Actualización de trabajo — 2026-12-03 — Pase visual de realismo urbano

- Se cambió el renderer de escritorio a `forward_plus`; Android conserva `gl_compatibility` mediante el override móvil.
- `PerformanceProfile` ahora habilita sombras direccionales y SSAO en escritorio, y reserva SSR/SSIL para `ALTO`; no se alteran colisiones, controles ni balance.
- Se añadieron microtexturas procedurales cacheadas para tela, denim, piel, goma, pelo y metal; se bajó la saturación plástica, se oscureció el calzado civil y se agregaron orejas, nariz y cuello a los rigs.
- Los props visuales con volumen usan bordes biselados cuando el tamaño lo permite y la cámara quedó más baja/cercana para que el barrio se lea como espacio 3D, no como tablero.
- `python work/verify_barras_static.py` y `git diff --check` quedan pendientes de ejecutar con este pase; no se declara aún un `.exe` que incluya estos cambios.

## Actualización de trabajo — 2026-12-06 — Primer slice de fútbol

- Se creó la rama local solicitada `feat/barras-football-web`.
- Se inspeccionó el remoto y coincide con `https://github.com/lukeetaah/BARRAS.git`.
- Se preservaron los cambios locales preexistentes; no se ejecutaron reset, merge, commit, push ni despliegue.
- `scenes/main.tscn` ahora arranca `FootballMatch`, con módulos nuevos en `scripts/football/` para pelota, jugador, equipo, input, cámara y HUD.
- Se agregó preset `Web` a `outputs/web/index.html` y se fijó Compatibility como renderer primario para el objetivo WebGL 2.
- `python work/verify_barras_static.py`: **PASSED**, 31 GDScript, 13 documentos, 0 errores.
- `git diff --check`: **PASSED**.
- Godot 4.7.2 no está instalado en este host: no se declara parser/runtime, exportación Web, navegador, FPS, estabilidad térmica ni funcionamiento online verificados.
- La red P2P queda pendiente y explícitamente bloqueada por la regla offline del repositorio; no se agregaron WebRTC, WebSocket, señalización, cuentas ni permisos de Internet.

## Actualización de trabajo — 2026-12-06 — CI Web final

- GitHub Actions run `47654974689` sobre `eab621e` terminó en **success** con Godot `4.7.2.stable.official`.
- La importación y validación de scripts/escenas completó correctamente.
- La exportación `Web` completó correctamente y el artefacto remoto `BARRAS-web` quedó disponible, con digest SHA-256 `393de642ba3ebd8193def4287fabeb9619f74e00242ab8b0edf86c1654ecd722`.
- El preset Web usa `outputs/web/index.html`, renderer Compatibility/WebGL 2 y soporte de hilos desactivado para el objetivo browser.
- No se declara aún prueba interactiva en Chrome/Edge/Firefox ni GPU/hardware real: el CI verificó el pipeline de exportación, no el playtest gráfico de un navegador.

## Actualización de trabajo — 2026-12-06 — Jugabilidad de barrio y publicación final

- El comité de diseño/QA detectó y se corrigió la selección incompleta de plantel, la pausa ambigua, la selección de expulsados, la roja directa inalcanzable, la falta de disciplina visible y el envío excesivo de archivos a Vercel.
- El menú permite nombrar la barra, elegir cinco de nueve jugadores del barrio con arquera obligatoria y muestra las reservas sentadas al costado de la cancha. El plan táctico, los roles, la calidad de control/decisión, las faltas y la física de curva quedan en la misma capa offline.
- GitHub Actions run `47668553972` sobre `2d33534` terminó en **success** con Godot `4.7.2.stable.official`; el artefacto `BARRAS-web` fue `15995188877` y su `index.pck` mide `395516` bytes.
- Se publicó producción con Vercel deployment `dpl_Es3Pc6QiVg5HW9fo5K3Maq5HAajQ` y alias `https://barras-chi.vercel.app`.
- Verificación HTTP posterior: `/web/index.html` respondió `200`, `/web/index.pck` respondió `200`, y el tamaño servido/declarado coincidió en `395516` bytes.
- Esto confirma compilación, exportación y entrega del bundle; no se presenta como sustituto de un playtest gráfico interactivo en cada navegador o hardware físico.
