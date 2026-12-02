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
