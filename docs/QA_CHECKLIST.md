# BARRAS — checklist de QA y exportación

## Antes de ejecutar

- [ ] Confirmar que el proyecto abierto se llama BARRAS y que `project.godot` es el de este workspace.
- [ ] Confirmar Godot 4.7.2 estable; no mezclar builds sin registrar la versión.
- [ ] Revisar que no se hayan importado archivos de LABURANTE ni permisos de red/telemetría.

## Smoke test del slice

- [ ] Abrir `scenes/main.tscn` sin errores de parser o tipado en Godot 4.7.2.
- [ ] Verificar menú principal, cambio de perfil gráfico (`ECO`/`BALANCEADO`/`ALTO`), remapeo y guardado/carga (`SaveSystem`).
- [ ] Mover al jugador con WASD, flechas y gamepad; comprobar cambio dinámico de prompts en HUD.
- [ ] Comprobar combo ligero (`J`), pesado (`K`), bloqueo/parry (`L`), esquiva (`Espacio`), sprint (`Shift`), proyección e interacción (`E`).
- [ ] Comprobar que los enemigos telegrafían, atacan respetando el límite de tokens del Director de Combate y no se apilan en un punto.
- [ ] Comprobar la asistencia del aliado **Rama** y las rutas alternativas (corte de térmica + sigilo por nichos vs careo/interrogatorio vs salida).
- [ ] Comprobar joystick y botones con multitouch físico en Android dentro de safe areas; mouse no cuenta como validación multitouch.
- [ ] Pausar/perder foco en Android y verificar que no queden entradas táctiles pegadas.
- [ ] Verificar oclusión de cámara en muros frontales y lectura en `16:9` y `20:9`.
- [ ] Recorrer los cuatro distritos y descubrir las cuatro `HISTORIAS DE ESQUINA`; confirmar que cada una entrega una recompensa visible, se registra en el expediente y no reaparece tras guardar/cargar.

## Benchmark

- [ ] Ejecutar `scenes/benchmark.tscn` en `gl_compatibility` y `mobile` con `--phase-warmup=60 --phase-sample=300`.
- [ ] Registrar FPS, frame time medio/p95/p99, memoria y observaciones de GPU/temperatura/batería con hardware y versión exactos.
- [ ] Realizar prueba sostenida de 20 minutos en Android antes de afirmar estabilidad térmica.

## Exports

- [ ] Windows: instalar Godot 4.7.2 + export templates y probar `export_presets.cfg` generando build nativo verificable.
- [ ] Android: instalar JDK 17, Android SDK/Build-Tools/Platform-Tools (`adb`), Gradle y templates; verificar ausencia de `INTERNET` y probar APK en dispositivo físico.
- [ ] iOS: requiere macOS y Xcode; no declarar export desde Windows.
- [ ] Registrar artefactos y comandos exactos en `docs/VALIDATION_REPORT.md`.

## Estado actual

Al 2026-12-02, la revisión estática/arquitectónica está actualizada sobre los módulos del repositorio, pero las casillas de ejecución en Godot 4.7.2, benchmark y exportación nativa siguen bloqueadas por falta de motor y toolchains en este host.
