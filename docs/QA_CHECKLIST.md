# BARRAS — checklist de QA y exportación

## Verificaciones sin motor

- [x] El checkout remoto coincide con `https://github.com/lukeetaah/BARRAS.git`.
- [x] Se preservaron los cambios locales preexistentes.
- [x] El verificador estático pasa sobre scripts, escenas, referencias, clases y documentos.
- [x] El smoke gameplay de Godot 4.7.2 valida 5v5, pared de selección, nombre/plantel, saque, pausa/reloj, táctica, marcador/gol y reinicio (run `47671553549`).
- [x] El smoke gameplay valida rueda del mouse, click izquierdo/derecho y que PASE/PATEAR suelten la pelota al accionarlos consecutivamente (run `47671553549`).
- [ ] Smoke ampliado en `work/qa_football_smoke.gd`: pared y nombre personalizados, hit testing táctil, menú 390×844 y HUD 960×540, carga visible hasta completar la preparación, límite de acciones durante saque/pausa, pase autoasistido al compañero, aim retenido/cancelado, captura de pelota por detrás, cambio contextual defensivo, recuperación asistida y marcador (pendiente CI con Godot 4.7.2 tras push).
- [x] No hay permisos Android de Internet ni archivos de servicios externos agregados.
- [x] `scenes/main.tscn` referencia la escena de fútbol y sus recursos existen.

## Smoke test con Godot 4.7.2

- [x] Abrir/importar `scenes/main.tscn` sin errores de parser o tipado en GitHub Actions run `47654974689`.
- [ ] Ver cancha, arcos, alambrado, tribunas y dos equipos 5 contra 5.
- [ ] Mover con WASD, flechas y gamepad; cambiar jugador con E.
- [ ] Recuperar la pelota, pasar con J, rematar con K, filtrar con L y jugar largo con I.
- [ ] Ejecutar gambeta, quite, carga, sprint y consumo/recuperación de resistencia.
- [ ] Confirmar IA de compañeros, rivales y arquero.
- [ ] Convertir un gol, observar marcador/reloj y reiniciar con ENTER o botón.
- [ ] Probar 16:9 y 20:9; revisar que el HUD no invada safe areas.
- [ ] Probar orientación vertical real en Android; el ajuste del menú preserva el lienzo 16:9 y no sustituye una prueba de ergonomía táctil en vertical.

## Web

- [x] Exportar `Web` a `outputs/web/index.html` con Godot 4.7.2 y templates instalados en GitHub Actions run `47654974689`.
- [x] Exportar el Web actualizado con controles de mouse/mobile en GitHub Actions run `47671553549`.
- [x] Exportar el bundle Web con Godot 4.7.2 desde el estado actual y aplicar el loader ilustrado; PCK actualizado de 399772 a 424284 bytes.
- [ ] Aplicar loader visual BARRAS y porcentaje real a la exportación web.
- [ ] Confirmar en Vercel el build desde fuente con Godot 4.7.2 y verificar la URL de producción en escritorio y móvil.
- [ ] Abrir la exportación en Chrome y Edge de escritorio.
- [ ] Probar Firefox y Chrome Android.
- [ ] Confirmar fullscreen, controles de teclado/gamepad y ausencia de errores de consola.
- [ ] No declarar funcionamiento online: la conectividad está bloqueada por la regla offline del repositorio.

## Rendimiento

- [ ] Ejecutar benchmark en Compatibility con hardware y versión exactos.
- [ ] Medir FPS, frame time p95/p99, memoria y observaciones térmicas.
- [ ] No afirmar estabilidad térmica o 60 FPS sin medición reproducible.

## Estado de entorno

Godot 4.7.2 y sus plantillas Web se instalaron temporalmente para esta validación. Importación, arranque, benchmark headless, smoke 5v5 y exportación Web local terminaron con código 0. Chrome headless solicitó la página, JS, WASM y PCK con HTTP 200; falta confirmar que el menú de juego aparezca y probar navegador/hardware real. La CI anterior falló por una expectativa textual del smoke ya relajada; esperar el resultado del commit final.
