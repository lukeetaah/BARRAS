# BARRAS — checklist de QA y exportación

## Verificaciones sin motor

- [x] El checkout remoto coincide con `https://github.com/lukeetaah/BARRAS.git`.
- [x] Se preservaron los cambios locales preexistentes.
- [x] El verificador estático pasa sobre scripts, escenas, referencias, clases y documentos.
- [x] El smoke gameplay de Godot 4.7.2 valida 5v5, pared de selección, nombre/plantel, saque, pausa/reloj, táctica, marcador/gol y reinicio (run `47722828435`).
- [x] El smoke gameplay valida rueda del mouse, click izquierdo/derecho y que PASE/PATEAR suelten la pelota al accionarlos consecutivamente (run `47722828435`).
- [x] Smoke ampliado en `work/qa_football_smoke.gd`: pared y nombre personalizados, menú 390×844 y HUD 960×540, carga visible hasta que el partido está listo, límites durante saque/pausa, pase autoasistido, aim retenido/cancelado, recuperación, cambio contextual y marcador (run `47722828435`).
- [x] Smoke local Godot 4.7.2: selección con click en compañero, presión contextual sobre rival, retención de control manual, asignación de presión de IA, un solo perseguidor de pelota suelta y frenado al tomar jugador (2026-12-07).
- [x] Smoke local Godot 4.7.2: click izquierdo/derecho sobre espacio libre del campo ejecuta pase/remate; rueda, cambio de control, botones táctiles, saque, gol y reinicio siguen funcionando (2026-12-07). La llamada sintética valida el router y la lógica; no sustituye la interacción manual del navegador.
- [x] Smoke local Godot 4.7.2 (2026-12-07): pelota fuera por lateral y línea de fondo vuelve al campo con lateral, saque de arco o córner según último toque; el saque retoma con el equipo correcto.
- [x] Smoke Godot 4.7.2 local (2026-12-07): windup, quite limpio, fallo por ángulo inválido, intercepción suelta, recuperación de movimiento y escudo con teclado/móvil; código de salida 0.
- [x] Smoke local Godot 4.7.2 (2026-12-07): los rivales sólo pasan a un compañero propio, penalizan carriles tapados y la defensa vuelve a calcular al mejor jugador cada 0,34 s, con protección breve para una selección manual.
- [x] Smoke narrativo local Godot 4.7.2 (2026-12-08): arranque de `GameRoot`, nueva partida, llegada a la canchita, decisión jugar/mirar, instancia del partido 5 contra 5 y retorno al conflicto del alambrado (`work/qa_story_smoke.gd`).
- [x] Smoke local Godot 4.7.2 (2026-12-08): la nueva partida crea la intro narrativa, permite completarla y conserva el flujo de barrio/partido (`work/qa_story_smoke.gd`).
- [x] Smoke local Godot 4.7.2 (2026-12-08): auto detenido, avance, reversa y pivotes de dirección independientes; `work/qa_vehicle_smoke.gd`.
- [x] Producción `barras-chi.vercel.app` tras commit `402ff0f`: raíz, HTML, JS, PCK y WASM responden HTTP 200; el PCK servido (434860 bytes) coincide con el export local (SHA-256 `31e5adb7562cebc5574f7bcb900bb20f637caa9b85d6d157a337977c70059848`). CI build/export `47742370471` y Static QA `47742370646` exitosos.
- [x] El loader Web suprime el menú contextual del navegador en fase de captura; el click derecho sigue entrando al juego para rematar. Static QA comprueba que el guard se inyecta antes de Godot.
- [x] Producción tras `5ff0130`: `/` y `/web/index.html` incluyen el guard; HTML, JS, PCK y WASM responden HTTP 200. CI Static QA `47743492509` y build/export Godot `47743492445` exitosos.
- [x] Producción tras `938e5db`: raíz, HTML, JS, PCK y WASM responden HTTP 200; el PCK servido (433932 bytes) coincide con `web/index.pck` (SHA-256 `A5F5B2EC6D6F206789B0CE2ED95311966AFF37EC9BEC55E2A68C3B2D79959AFB`). CI Static QA y build/export Godot 4.7.2 concluyeron exitosos; navegador interactivo no disponible en esta sesión.
- [x] Producción tras `ca8d7dd`: la raíz narrativa, HTML, JS, PCK y WASM responden HTTP 200; el PCK servido (436412 bytes) coincide con `web/index.pck` (SHA-256 `DD27E6402B5C5E4938570E971A6A1667A602E9460EC80EADA199832A2A8D9553`). CI Static QA y build/export Godot 4.7.2 concluyeron exitosos.
- [x] Producción tras `8ab4d73`: raíz, `/web/index.html`, `/web/index.pck` y `/web/index.wasm` responden HTTP 200; el PCK servido (445376 bytes) coincide con `web/index.pck` (SHA-256 `2FD93DB8C0A04F2C03E25473E6EC294C90B7A26CB62053EF1ABE3979FF848B32`). CI Static QA y Build & Export Godot 4.7.2 `48066130331` concluyeron exitosos.
- [x] No hay permisos Android de Internet ni archivos de servicios externos agregados.
- [x] `scenes/main.tscn` referencia la escena de fútbol y sus recursos existen.

## Smoke test con Godot 4.7.2

- [x] Abrir/importar `scenes/main.tscn` sin errores de parser o tipado en GitHub Actions run `47722828435`.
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
- [x] Aplicar loader visual BARRAS y porcentaje real a la exportación web.
- [x] Producción `barras-chi.vercel.app`: HTML, JS, PCK (424284 bytes) y WASM responden HTTP 200; la raíz redirige a la exportación nueva.
- [x] Chrome headless de escritorio sobre producción: menú visible tras la carga, overlay retirado y sin errores JavaScript.
- [x] Push de producción `cbe4055`: CI Godot 4.7.2 build/export exitoso (`47739777326`); el PCK local y el servido por `barras-chi.vercel.app` coinciden (431996 bytes, SHA-256 `050d43c30d702e0adcc40a1f77d1233abbaeef2fd7237b31b072151b309c259a`); raíz, HTML, JS, PCK y WASM responden HTTP 200.
- [ ] Probar Edge de escritorio y controles manuales de teclado/mouse en navegador.
- [ ] Verificar en Chrome de escritorio que un click de mouse real cambia de jugador, marca al rival y pasa/remata en espacio libre antes de publicar este cambio.
- [ ] Probar Firefox y Chrome Android.
- [ ] Confirmar fullscreen, controles de teclado/gamepad y ausencia de errores de consola.
- [ ] En navegador, probar pelota fuera y recepción/pase rival con control manual; el smoke local no sustituye esta comprobación interactiva.
- [ ] No declarar funcionamiento online: la conectividad está bloqueada por la regla offline del repositorio.

## Rendimiento

- [x] Perfil headless reproducible en Compatibility con Godot 4.7.2: después de la optimización selectiva, 301 frames, `TIME_PROCESS` medio 1.847 ms, p95 3.816 ms; frame time p99 16.737 ms y máximo 16.874 ms en este ensayo; memoria estática 57.64 MB. Comparativa del mismo escenario antes/después: 3.777 → 1.847 ms medio y 13.688 → 3.816 ms p95.
- [ ] Ejecutar benchmark en Compatibility con hardware y versión exactos.
- [ ] Medir FPS, frame time p95/p99, memoria y observaciones térmicas en hardware/navegador real.
- [ ] No afirmar estabilidad térmica o 60 FPS sin medición reproducible.

## Mapa offline de Barracas — 2026-12-08

- [x] `work/build_barracas_map.py` prepara el entorno de Estación Hipólito Yrigoyen con 34 líneas viales oficiales, 8 huellas OSM y 3 polígonos OSM de plaza, juego infantil y cancha; el JSON resultante ocupa menos de 5 KB.
- [x] `BarracasMapLayer` combina el callejero, los edificios y los espacios públicos en tres mallas; los smoke narrativos comprueban que la geometría se carga sin red.
- [x] Créditos del juego y `docs/THIRD_PARTY_NOTICES.md` atribuyen BA Data (CC-BY-2.5-AR) y OpenStreetMap (ODbL 1.0). Las fuentes originales no se distribuyen dentro del paquete del juego.
- [x] Perfil local Godot 4.7.2 Compatibility: armado inicial ~0.95 s; ~58.7 MB de memoria estática; 301 muestras, tiempo total de frame p95 ~16.7 ms, p99 ~16.85 ms y máximo ~31.4 ms en este runner. `TIME_PROCESS` p95 ~17.0 ms y 44 muestras >8 ms. Es una medición headless, no una prueba Firefox/Web o móvil.
- [ ] Repetir perfil en navegador Web exportado y Firefox; investigar los picos de proceso internos reportados aunque el tiempo de frame p95 headless se mantuvo alrededor del cap de 60 Hz.

## Estado de entorno

Godot 4.7.2 y sus plantillas Web se instalaron temporalmente para esta validación. Importación, arranque, benchmark headless, smoke 5v5, smoke narrativo, smoke de vehículos y exportación Web local terminaron con código 0; CI Build & Export `48066130331` y Static QA para `8ab4d73` finalizaron correctamente. Producción entrega el mismo PCK que la fuente y las rutas Web críticas responden HTTP 200. Quedan pendientes Edge/Firefox/Android físicos, interacción manual en navegador y benchmark en hardware real.

## Publicación de prueba — 2026-12-08

- [x] Static QA tras reconstruir la apertura narrativa: 33 scripts GDScript, 13 documentos, 2 escenas y 8 facciones; 0 errores.
- [x] Smoke Godot 4.7.2: historia completa hasta el partido final 5v5 y vuelta al menú; smoke de fútbol (5v5, IA, pases, reanudaciones, defensa, apuntado, táctil, pausas, táctica y goles); smoke de conducción (detenido, avance, reversa y giro). Los tres comandos terminaron con código 0.
- [x] Export Web regenerado desde la fuente con Godot 4.7.2; `web/index.pck` mide 446704 bytes y el HTML declara ese tamaño.
- [x] Push `0a73f48`; Static QA `48075031522` y Build & Export Godot 4.7.2 `48075031515` concluyeron exitosos.
- [x] Producción `barras-chi.vercel.app`: raíz, HTML, JS, PCK y WASM responden HTTP 200. PCK publicado/local: 446704 bytes, SHA-256 `82581AEFC89EC2261995FB9C90E6541CD5F5612993D54D3E4EF7BBD2AC08123F` en ambos.
- [ ] La interacción manual en navegador, pruebas Firefox/Android y perfil de hardware real siguen pendientes; los smokes de motor no sustituyen esas pruebas.
- [ ] El smoke de fútbol imprime una advertencia de tres instancias ObjectDB al cerrar, aunque termina con código 0; investigar antes de la siguiente ronda de limpieza.

## Control en primera persona e inicio guiado — 2026-12-08

- [x] `work/qa_camera_movement_smoke.gd`: sentido del mouse, WASD relativo al frente, rumbo de personaje/auto, ocultamiento del cuerpo, tablero al conducir y seguimiento amortiguado; Godot 4.7.2 terminó con código 0.
- [x] `work/qa_story_smoke.gd`: arranque desde estación en auto, waypoint al kiosco, desembarco, waypoint de llegada a pie, historia interactiva de Don Beto y avance a la canchita; Godot 4.7.2 terminó con código 0.
- [x] Smokes de fútbol y vehículo vuelven a pasar después del cambio de locomoción/cámara.
- [x] Static QA local: 33 scripts GDScript, 13 documentos, 2 escenas y 8 facciones; 0 errores. `git diff --check` limpio.
- [x] Export Web regenerado con Godot 4.7.2; `web/index.pck` mide 451744 bytes, SHA-256 `E3921EA7FBF4180B2F5904E822A52AE53E308B273085DE2BD97F1E22C258753E`; el HTML declara el tamaño correcto.
- [x] Publicación a producción `49fb477`; Static QA `48080197854` y Build & Export Godot 4.7.2 `48080197808` exitosos.
- [x] `barras-chi.vercel.app`: raíz, HTML, JS, PCK y WASM responden HTTP 200; PCK publicado/local coinciden (451744 bytes, SHA-256 `E3921EA7FBF4180B2F5904E822A52AE53E308B273085DE2BD97F1E22C258753E`).
- [ ] Interacción visual manual en navegador y evaluación de la suavidad en hardware real aún pendientes.

## Acabado pictórico y eco de historia — 2026-12-08

- [x] Shader CanvasItem tipado/importado en Godot 4.7.2 Compatibility; veladura sin sampler de pantalla, copia de backbuffer ni assets externos.
- [x] Smoke narrativo confirma filtro activo en BALANCED, desactivado en ECO y la decisión de Don Beto visible en el epílogo.
- [x] Smokes de cámara, historia, fútbol y vehículos pasan con la nueva capa; Static QA local: 34 scripts GDScript, 13 documentos, 2 escenas y 8 facciones; 0 errores.
- [x] Comparativa headless 241 muestras por estado, con BALANCED al 72%: capa visible media de proceso 1.799 ms / p95 2.022 ms; capa apagada 1.590 ms / p95 1.630 ms; memoria estática ~57.2 MB. El overhead medido fue ~0.21 ms promedio en este runner; no mide costo GPU ni sustituye hardware/navegador.
- [x] Export Web regenerado con Godot 4.7.2; `web/index.pck` mide 454816 bytes, SHA-256 `B7C9BEA2A7829B1106D8146B518FBAF6C1935A376D95BD30A3E081D49BBED975`; tamaño declarado en HTML correcto.
- [x] Push de producción `25ed5b5`; Static QA `48083370420` y Build & Export Godot 4.7.2 `48083370670` exitosos.
- [x] `barras-chi.vercel.app`: raíz, HTML, JS, PCK y WASM responden HTTP 200; PCK remoto/local idénticos (454816 bytes; SHA-256 `B7C9BEA2A7829B1106D8146B518FBAF6C1935A376D95BD30A3E081D49BBED975`).
- [ ] Inspección visual manual y medición del costo GPU en hardware/browser siguen pendientes; control de navegador Windows no disponible en esta sesión.

## Publicación de Barracas real — 2026-12-08

- [x] Push a producción `02effb1`; CI Static QA `48101470756` y Build & Export Godot 4.7.2 `48101471380` exitosos.
- [x] Producción `barras-chi.vercel.app`: raíz, `/web/index.html`, `/web/index.js`, `/web/index.wasm` HTTP 200. PCK publicado y local idénticos: 465864 bytes, SHA-256 `64FDEB9FB5648539E6E56CF0F8892BD4FEF18F71CB56A8D335281FD5BB6C95CA`.
- [x] Los smokes locales de historia/mapa, cámara, fútbol 5v5 y conducción pasan con Godot 4.7.2; el smoke narrativo cubre los polígonos locales y la activación de rivales lejanos al acercarse.
- [ ] Firefox, navegador interactivo y teléfono no pudieron probarse en esta sesión. El perfil headless no certifica ausencia de freezes en navegador físico.

## Apertura sensorial y carga Web — 2026-12-08

- [x] Godot 4.7.2 smoke narrativo: partida nueva entra sin intersticial, el recuerdo de Nico queda en el diálogo del tren, y se conservan llegada en auto, ruta, diálogos y partido final 5v5; las acciones repetidas no superponen menús ni partidos.
- [x] Smokes Godot 4.7.2 de cámara, fútbol 5v5 y vehículo tras el cambio del punto de vista inicial.
- [x] Loader exportado evoca la llegada a Barracas, conserva progreso real y no incluye cancha/pelota/marca prominente.
- [x] Smoke confirma que BALANCED mantiene el tratamiento neutro y ECO lo elimina. Inspección visual manual y costo GPU siguen pendientes.
- [x] Export Web Godot 4.7.2 y Static QA; CI Static QA `48107318390` y Build & Export `48107318333` exitosos. PCK servido en producción: 465400 bytes, SHA-256 `B12A80543D996ED70CD17DA424D89D4A6CBF8C2AFBB96A7CAB3B514B1E329DE1`, igual al PCK local.
- [ ] Probar Firefox y controles manuales del navegador en hardware real.

## Encuadre de llegada — 2026-12-08

- [x] Captura del motor Godot 4.7.2 Compatibility a 1280×720: el inicio muestra la calzada y el kiosco sobre la ruta; no queda frente a la pared de la estación. Se redujeron cabina y diálogo en pantalla.
- [x] `work/qa_story_smoke.gd` comprueba el punto de inicio sobre la calle y que al avanzar se sale del auto en el kiosco.
- [x] Static QA `48114222671`, build/export Godot 4.7.2 `48114222679`; producción devuelve HTTP 200 en raíz, HTML, JS, WASM y PCK. PCK servido/local: 466760 bytes, SHA-256 `FCA8B2B7D57445D40B7FE321AC5CC2C4ED3033077FF78BBFC8D13633E94463FC`.
- [ ] Firefox/Web y comprobación interactiva real siguen pendientes; esta captura se tomó con Godot nativo en Intel UHD 620, no en navegador.

## ASCII Reality Engine — puerta de prototipo

- [x] Auditoría inicial y matriz `CONSERVAR / ADAPTAR / REEMPLAZAR` registradas en `docs/ASCII_REALITY_ENGINE.md`.
- [x] Decisión de usar ARE como renderer opt-in de glifos, no como filtro ASCII, registrada en `docs/DECISIONS.md`.
- [x] Crear `scenes/are_demo.tscn`, shader de campo, atlas ASCII local y módulos tipados de buffer/renderer.
- [ ] Demostrar pelota, plano, figura, profundidad, luz, sombra, materiales y cámara con salida exclusivamente de caracteres en Godot/Web.
- [x] Agregar `work/qa_are_smoke.gd` y su ejecución al workflow de Godot 4.7.2; falta ejecutarlo en un entorno con el motor instalado.
- [ ] Medir perfiles `ULTRA`, `BALANCED`, `ECO` y `MOBILE`, incluyendo frame time p95/p99, memoria, instancias y celdas actualizadas.
- [ ] Ejecutar la demo en Godot 4.7.2, WebGL 2 y dispositivos reales disponibles; no inferir GPU, estabilidad térmica o recuperación de contexto desde el smoke headless.

## Loading System 2.0 — inicialización honesta

- [x] El loader interno ya no usa porcentajes por temporizador: informa etapas reales y sólo completa la última etapa al emitir `match_ready`.
- [x] `LoadingTracker` registra duración por etapa, tiempo total, advertencias de demora y errores locales sin telemetría.
- [x] La exportación Web limita la descarga medible a 96% y muestra estado indeterminado mientras Godot inicializa el motor; no declara 100% durante esa transición.
- [x] `work/qa_loading_smoke.gd` cubre orden de etapas, diagnóstico y condición de ready; queda pendiente ejecutarlo con Godot 4.7.2 real.
- [ ] Repetir en primera visita, cacheada, conexión lenta, Chrome, Firefox, Safari y móvil; comprobar WebGL ausente, error de recurso y pérdida de contexto.
