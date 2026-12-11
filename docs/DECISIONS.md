# BARRAS — Architecture Decision Records (`DECISIONS.md`)

Registro oficial de decisiones del Director Ejecutivo frente a hallazgos y objeciones del Auditor QA Hostil y especialistas.

### ADR-037: La percepción sensorial pertenece al lugar, no a un filtro de videojuego
- **Contexto:** La apertura aislaba la historia en nueve tarjetas negras y una carga web con cancha, pelota y marca. El primer contacto mostraba las convenciones del juego antes que Barracas y Nico.
- **Decisión:** Entrar directamente desde el menú a la llegada en primera persona, con Mara y los controles explicados en la escena; sostener el menú con una cámara a altura humana junto a la estación. La carga web evoca el parabrisas, la cuadra, la luz de sodio y el ruido del tren, sin balón animado ni cartel de juego. El pase de pigmento conserva los colores y la luz del entorno, dejando apenas grano neutro en BALANCED y un poco más en HIGH; ECO lo apaga. La sinestesia curada se expresa como recuerdos sensoriales breves y situados, no como distorsión cromática constante.
- **Efecto:** Desaparece el salto desde el texto negro al control y la primera imagen ya pertenece al mismo lugar que la historia. El shader sigue siendo un pase liviano, sin copia del framebuffer, texturas externas ni conexiones de red.

### ADR-032: La canchita como capítulo jugable de la aventura
- **Contexto:** El repositorio ya contenía una aventura urbana con memoria, diálogos, exploración, combate, guardado y finales, pero `scenes/main.tscn` arrancaba directamente en el menú de fútbol. El fútbol y la historia se sentían como dos productos separados.
- **Decisión:** La escena principal pasa a `GameRoot`, que conserva la aventura narrativa y su flujo de consecuencias. Al llegar a la canchita en el acto de presentación, el protagonista recibe una decisión contextual: entrar a jugar la previa o quedarse junto al alambrado. La primera opción instancia el `FootballMatch` existente con plantel fijo del barrio y equipos ficticios; al salir, la memoria registra la escena y dispara el conflicto del alambrado. La segunda opción continúa directamente hacia ese conflicto. El partido mantiene su arquitectura de pelota, pases, remates, defensa, controles móviles y modo offline. La integración se cubre con smoke dedicado de historia y 5 contra 5.

### ADR-031: Entradas comprometidas y protección de pelota
- **Contexto:** El quite robaba la pelota inmediatamente por proximidad y la carga podía desplazar al rival sin preparación ni recuperación. Esto no recompensaba orientación, distancia, timing o atributos y hacía trivial presionar.
- **Decisión:** Las entradas normal y agresiva tienen preparación, ventana de impacto y recuperación; su alcance y probabilidad consideran dirección corporal, distancia, velocidad, grit del defensor y control del portador. La agresiva gana alcance y potencia a cambio de más riesgo disciplinario. Una entrada fallida no cambia la posesión y permite que el rival conserve la pelota. Con pelota propia, mantener la acción de carga protege el balón hacia el lado opuesto al marcador cercano; en móvil, mantener PASE activa el mismo escudo y un toque breve sigue pasando. La intercepción de pelota suelta reutiliza la orden de quite. Se conservan movimiento, colisiones, selección y los dos botones táctiles.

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
- **Contexto:** Tras probar el primer `.exe`, el usuario reportó sensación prototípica, personajes rígidos, movilidad dura y ausencia de soporte funcional de mouse. Se priorizó la calidad real del `.exe`, la identidad urbana argentina, las elecciones claras y el soporte completo de mouse antes de continuar iterando el `.apk`.
- **Decisión:** Mantener intacta la capa compartida (`InputRouter`, `MobileControls`, `PerformanceProfile`) para no romper portabilidad Android, pero concentrar los builds automáticos de push en el `.exe` de Windows (dejando el export Android bajo disparo manual `workflow_dispatch`) hasta alcanzar una experiencia sólida en escritorio.

### ADR-009: Iluminación Noir legible en SDR (`gl_compatibility`)
- **Contexto:** La versión `v3` bajó `ambient_light_energy` a `0.24`, usó `TONE_MAPPER_ACES` y niebla `0.022`, aplastando los negros y oscureciendo en exceso la calle en monitores SDR.
- **Decisión:** Cambiar a `TONE_MAPPER_FILMIC` (`exposure >= 1.28`), subir luz ambiental (`0.62`), sumar luz de relleno direccional sin sombras (`0.38`), reducir niebla (`0.008`), desactivar sombras direccionales en `BALANCED` (manteniendo sombras de contacto + reflectores de estadio siempre encendidos) y elevar el piso de albedo de asfalto/ladrillo por encima de `0.14`.

### ADR-010: VFX en pool sin asignaciones y HUD de combate legible
- **Contexto:** Los golpes sin chispas, ondas ni medidores arcade restaban impacto y legibilidad.
- **Decisión:** Preasignar pools fijos para chispas 3D (`CombatVfxPool`), proyectiles parabólicos deflectables (`ProjectilePool`) y estilos cacheados en `HudOverlay` (barras de Salud, Aguante, Mística, Combo y Boss) con `MOUSE_FILTER_IGNORE`.

### ADR-011: Claridad diegética de combate y bloqueo modal estricto
- **Contexto:** El auditor hostil detectó bug en rebind de teclas, fugas de `ESC` en diálogos/pantalla final, cámara del menú detrás de edificios y puntería por mouse secuestrando ataques WASD.
- **Decisión:** Corregir orden de emisión/meta en rebind, bloquear `ESC` en modales finales, ubicar cámara del menú dentro de la calle iluminada, exigir movimiento reciente del mouse para apuntar con cursor y marcar golpes rompe-guardia con telegrafía emisiva diferenciada.

### ADR-012: Upgrade de Desktop a `forward_plus` + Estética urbana propia
- **Contexto:** Tras probar `v4`, el usuario rechazó el look de primitivas simples tipo Roblox/Minecraft y exigió exprimir el máximo del motor Godot 4.7.2 con una identidad visual genuinamente novedosa y vistosa.
- **Decisión:** Activar `forward_plus` en escritorio (`renderer/rendering_method="forward_plus"`) conservando `gl_compatibility` en móvil (`ADR-001` mobile-safe) mientras `PerformanceProfile` regula `MSAA_4X`, `SSR` (reflejos reales en charcos), `SSAO`, `SSIL` y `Volumetric Fog`. Reemplazar cajas/esferas por mallas esculpidas vía `SurfaceTool` (`MeshSculptor`), 8 shaders `.gdshader` propios (cel-shading gráfico con halftone de cómic, contorno de tinta, ondas de lluvia en pavimento mojado, fachadas con profundidad de ventana, trapos ondeando al viento y cielo tormentoso) y `GPUParticles3D` de lluvia, chispas y humo.

### ADR-013: PBR realista liviano sin tildes en gama baja
- **Contexto:** El combo `forward_plus` + `MSAA_4X` + `SSR` + `SSAO` + `SSIL` + `VolumetricFog` + ruido FBM por píxel y contornos cartoon `next_pass` consumía demasiada GPU en equipos de bajos recursos y daba aspecto caricaturesco en vez de realismo urbano.
- **Decisión:** Volver a `gl_compatibility` con `FXAA` y texturas PBR `256x256` pre-horneadas al inicio (cero bucles FBM pesados por píxel), reflejo especular analítico de charcos mojados, proporciones adultas realistas (`1:7.5`) sin cajas en rostro ni torso, faroles curvos y props biselados/orgánicos para 60 FPS fluidos en hardware modesto.

### ADR-014: Acción urbana original e historia única sin copyright
- **Contexto:** El usuario exigió elevar la experiencia con acción urbana, sigilo y combate espectacular, manteniendo una identidad argentina original libre de referencias con copyright y una historia única atrapante.
- **Decisión:**
  1. Eliminar toda alusión a hinchadas o marcas reales: reemplazar el catálogo por 8 facciones argentinas ficticias nuevas bajo la historia **"La Noche del Apagón"** (*Mateo "El Zurdo" Páez*, *Don Roque*, *La Flaca Vera*, *Los Cuervos del Riachuelo* y *Dante "El Fierro" Kranevitter*).
  2. **Cámara de acción:** bajar y acercar la cámara de tercera persona (`56°` FOV, auto-encuadre en Lock-On, kick de FOV en `Z-Dash`).
  3. **Sigilo de acción urbana:** añadir agachado (`C`), conos de visión proyectados en el suelo, medidor de sigilo y **Takedown Silencioso** desde la espalda.
  4. **Combate espectacular:** añadir **Z-Dash** hacia el objetivo fijado, **Aura de Mística** visible en el personaje, knockback con choque contra autos/paredes y Súper `ESTALLIDO DEL BAJO`.

### ADR-015: Mapa abierto de 4 barrios porteños, radar de distrito y vida urbana
- **Contexto:** Un único pasillo de 40 metros seguía percibiéndose pequeño y lineal frente a la escala prometida.
- **Decisión:** Expandir el mundo a un mapa abierto de `110m × 64m` dividido en 4 barrios conectados, con edificios de 3 pisos, carteles `Label3D` legibles, tren estacionado, semáforos activos, cancha de fútbol 5, agua animada, transeúntes de vereda, radar circular en tiempo real y banners de cambio de barrio.

### ADR-016: Movilidad y combate (Apta Todo Público)
- **Contexto:** El usuario pidió una experiencia entretenida para público amplio, con salto, autos y combate espectacular, sin copyright y apta para todo público.
- **Decisión:** Incorporar doble salto (`Espacio`), combate cuerpo a cuerpo y dos autos manejables (`E`), evitando herramientas flotantes o desplazamientos mágicos que rompan la lectura urbana.

### ADR-017: Exploración significativa y enganche ético inspirado en acción urbana
- **Contexto:** El mapa abierto tenía escala, pero el objetivo principal podía convertirlo en un corredor entre combates. Se toma como referencia de alto nivel la combinación de combate contextual, barrios con identidad, vehículos y encuentros opcionales que popularizó el género de acción urbana; no se copian personajes, diálogos, nombres, assets ni escenas de ninguna obra externa.
- **Decisión:** Añadir cuatro `HISTORIAS DE ESQUINA`, una por distrito, como desvíos optativos visibles en el espacio. Cada hallazgo queda guardado en `CITY_MEMORY`, aparece en el expediente local y entrega una recompensa transparente de información, perfil de conducta y Mística. No hay rachas diarias, FOMO, compras, cajas de botín, telemetría ni ajuste secreto de daño/dificultad. El enganche buscado proviene de curiosidad, dominio del combate, lectura del barrio y consecuencias persistentes.

### ADR-018: Recorrido de la calle a la canchita con protección civil
- **Contexto:** La ruta debía sentirse armada y explorable: empezar en la calle, llegar a una cancha con chicos jugando, resolver el cruce con el hermano mayor de uno de ellos y continuar con situaciones de barrio inspiradas respetuosamente en Villa 1-11-14.
- **Decisión:** Construir una secuencia por etapas en `CITY_MEMORY`: calle, talleres, canchita, hermano mayor, resolución comunitaria y salida. Los chicos son civiles no seleccionables y la cancha es una zona protegida; el rival adulto aparece afuera del alambrado. El barrio es ficticio, sin logos ni referencias de obras externas. Las texturas de asfalto, cemento, ladrillo, pasto, alambrado y pelota se generan proceduralmente y se cachean.

### ADR-019: Combate cuerpo a cuerpo como lenguaje principal
- **Contexto:** La entrada de mouse izquierdo alimentaba a la vez el golpe y un disparo a distancia; además, el gancho podía activarse sin un objetivo contextual y el mapa mostraba cápsulas de armamento que desviaban la lectura urbana.
- **Decisión:** Reservar Click Izq para la piña y Click Der para el golpe pesado. Eliminar por completo el gancho de desplazamiento, las cápsulas de armas y los proyectiles del jugador desde la entrada de combate. Mantener el pool de proyectiles únicamente para amenazas ya existentes del mundo y verificar que el combate principal no dependa de ellas.

### ADR-020: Thriller social porteño de 2005 con barras ficticias
- **Contexto:** El tono anterior era demasiado aventurero y liviano para la nueva dirección: una noche áspera, analógica y socialmente reconocible, con historias turbias y rivalidades de barra.
- **Decisión:** Reencuadrar la ficción en Buenos Aires, 2005, usando locutorios, teléfonos públicos, radios de kiosco, Polaroids, apagones y barras inventadas. Incorporar una historia opcional sobre la muerte de un rival y dos respuestas persistentes —exponer la evidencia o guardarla para evitar otra vendetta—. La obra mantiene nombres, personajes, escenas, música, logos y assets propios; no replica ninguna serie, juego o película.

### ADR-021: Realismo visual de escritorio sin degradar Android
- **Contexto:** La build seguía usando `gl_compatibility` en Windows, desactivaba sombras en `BALANCED` y construía a los personajes con albedo plano. El resultado era una lectura de juguete, aunque el mapa tuviera más contenido.
- **Decisión:** Usar `forward_plus` en escritorio y mantener `gl_compatibility` en Android mediante el override móvil. Habilitar sombras direccionales y oclusión ambiental en los perfiles de escritorio, con SSR/SSIL sólo en `HIGH`. Reemplazar el color plano de personajes por texturas procedurales cacheadas de tela, denim, piel, goma, pelo y metal; añadir planos faciales mínimos, cuello y bordes biselados en props. No cambiar colisiones, balance ni la arquitectura compartida de entrada/UI/perfil.

### ADR-022: Compatibility como renderer primario para el vertical slice Web
- **Contexto:** El producto solicitado pasa a ser una aplicación WebGL 2 jugable desde navegador. La configuración previa priorizaba Forward+ de escritorio y no tenía preset Web.
- **Decisión:** Cambiar el renderer primario a `gl_compatibility`, agregar el preset `Web` y conservar el preset Windows/Android sin borrar exportaciones existentes. La decisión final de calidad visual queda sujeta a una prueba real en navegador y hardware.

### ADR-023: Slice de fútbol aislado y red diferida por la restricción offline
- **Contexto:** La reconversión exige una pelota y un partido jugable, mientras que la instrucción local prohíbe servicios de red, telemetría y permisos de Internet.
- **Decisión:** Arrancar `main.tscn` con `FootballMatch` y separar la lógica en `scripts/football/`. Implementar primero el partido local 5 contra 5; no agregar WebRTC, WebSocket, señalización ni falsos estados online. Cualquier habilitación futura de salas privadas requiere una nueva decisión registrada y revisión de `AGENTS.md`.

### ADR-024: Vertical slice de partido completo antes del multiplayer
- **Contexto:** El primer prototipo web iniciaba directamente la cancha y tenía una IA de persecución simple; no alcanzaba una experiencia de juego completa ni daba control claro del saque, la selección de equipo o las consecuencias de las entradas.
- **Decisión:** Convertir `main.tscn` en un flujo de menú → selección de equipo → partido → regreso al menú. Mantener una arquitectura offline común para teclado/gamepad, con roles de arquero, defensor, extremo, creador y delantero. Los compañeros priorizan apoyos y líneas de pase; el rival asigna presión y coberturas. Las acciones de traba, remate especial y gambeta se expresan como eventos de lectura clara, mientras que las cargas y quites pueden producir faltas, amarillas y expulsiones con reanudación de tiro libre. El multiplayer queda explícitamente después de este vertical slice y requiere una nueva decisión que revise la restricción offline.

### ADR-025: El equipo se construye desde el barrio y el partido tiene estados explícitos
- **Contexto:** La primera versión de la selección tenía identidad visual, pero no convertía a los nombres del barrio en decisiones del partido; además, pausa, saque, gol y tiro libre compartían una bandera ambigua.
- **Decisión:** El menú exige cinco jugadores elegidos entre nueve perfiles barriales, permite nombrar la barra y muestra los no seleccionados como reservas sentadas al costado de la cancha. Cada perfil aporta velocidad, control, temple y lectura para modular su rol. El partido separa pausa de `match_running` y congela jugadores/pelota durante saque, gol y pelota parada, evitando reanudaciones o acciones fantasma.

### ADR-026: Controles contextuales con asistencia de posesión, sin acciones fantasma
- **Contexto:** La pelota podía quedar bajo control de un compañero distinto del seleccionado; en móvil no hay rueda física para corregirlo, los botones de acción se entendían igual durante fases detenidas, soltar el joystick borraba el apuntado y el menú quedaba ilegible al girar el teléfono.
- **Decisión:** Durante juego activo, el control sigue al portador propio, al defensor de campo más próximo ante posesión rival y al jugador más cercano cuando la pelota queda libre. Los dos botones móviles cambian sus etiquetas y acción con la posesión: PASE/PATEAR, CARGAR/QUITAR o RECUPERAR/CAMBIAR. RECUPERAR guía al jugador hasta que toma la pelota; movimiento manual cancela esa asistencia. El aim táctil sobrevive brevemente a levantar el dedo. Durante pausas y reanudaciones, los botones muestran el estado y quedan deshabilitados. El cambio automático no pisa selecciones manuales mientras no cambie la posesión.

### ADR-028: Identidad premium de club y carga web con progreso real
- **Contexto:** El menú y la pantalla inicial de Godot no presentaban identidad propia y la carga estándar no explicaba qué se preparaba. El producto debe seguir siendo offline y funcionar con arte integrado.
- **Decisión:** Adoptar una identidad editorial de club social porteño, paleta nocturna de cancha, escudos tipográficos y retratos vectoriales propios. El partido informa sus etapas al crear luz, cancha, planteles, pelota, tribunas y saque. La exportación web reemplaza el splash genérico con HTML/CSS ligero, sin recursos remotos, y muestra el progreso reportado por Godot. El bundle estático servido por Vercel se genera desde la fuente con Godot 4.7.2; el juego no realiza llamadas de red.

### ADR-027: Posesión legible y pase asistido al compañero
- **Contexto:** El pase automático tenía un objetivo calculado, pero la dirección del portador siempre prevalecía; además, teclado/mouse dependían del jugador seleccionado aunque otro compañero llevara la pelota. En importación limpia, el menú también dependía del orden de registro global de `FootballMatch`.
- **Decisión:** Las acciones de pase/remate resuelven primero al portador real del equipo. Sin dirección explícita, el pase se dirige al compañero elegible y anticipa su movimiento; con puntero o vector táctil, prevalece la intención del usuario. Los botones ejecutan la orden directamente, muestran feedback breve en el HUD y conservan las comprobaciones de fase/posesión. El frontend mantiene el partido como `Node` y conecta sus puntos de entrada sin depender del caché de clases globales de Godot.

### ADR-029: Selección contextual con puntero y asistencia de presión
- **Contexto:** El control se reasignaba al cambiar la posesión y podía ignorar la elección del usuario; además, la captura de eventos 3D impedía que algunos clicks llegaran de forma fiable a la lógica de pase/selección. Al tomar un jugador de la IA, su inercia podía conservar una carrera no solicitada.
- **Decisión:** Procesar los clicks de campo en la fase de entrada que precede a la interfaz 3D y dejar pasar los botones visibles del HUD. Un click sobre compañero cambia el control; sobre rival asigna la mejor marca y ordena presión; sobre campo libre ejecuta pase/remate según el botón o una carrera corta sin pelota. La elección manual tiene una ventana de protección de 1,25 s. La IA excluye al jugador controlado al asignar presión y un solo compañero persigue la pelota suelta. Al tomar control se limpia la velocidad heredada; el anillo de hover comparte material cacheado. No se altera el balance de faltas ni colisiones para mejorar calidad gráfica.

### ADR-030: Reanudaciones automáticas y defensa contextual continua
- **Contexto:** La pelota podía abandonar el campo sin que hubiera reanudación; los pases rivales dependían de una elección de receptor sin considerar líneas de intercepción, y la selección defensiva se calculaba solo cuando cambiaba la posesión. El apuntado de mouse/táctil tampoco estaba explicado con precisión durante el partido.
- **Decisión:** Registrar el último jugador que tocó la pelota. Al salir por un lateral, línea de fondo o arco, recolocarla dentro del campo y asignar saque lateral, saque de arco o córner al equipo que corresponda; tras una pausa breve, un jugador de ese equipo reanuda automáticamente. Los pases de IA solo eligen jugadores de su equipo y penalizan carriles cerrados. Mientras el rival tiene la posesión o la pelota está suelta, recalcular cada 0,34 s quién llega mejor, respetando la selección manual durante 0,85 s. Explicar en HUD que el mouse apunta a espacio libre y que el stick táctil conserva brevemente la dirección al soltarlo.

### ADR-031: Apertura narrativa, menú de club y optimización medida
- **Contexto:** La aventura necesitaba una entrada con identidad propia y la escena urbana recalculaba proximidades, prompts, radar y estado de HUD en cada frame aunque esos datos no fueran de alta frecuencia. La conducción también requería una prueba reproducible de la cinemática de ruedas.
- **Decisión:** Integrar una apertura de nueve pantallas negras con texto original, avance por teclado/click y salto explícito antes de una nueva partida; sumar Créditos funcionales al menú principal; mantener la simulación y el input a frecuencia completa, pero actualizar la capa de proximidades/HUD/radar a 20 Hz. Las ruedas se animan con `ω = v / r`, sin giro en reposo, con signo de reversa y pivotes de dirección sólo en el eje delantero. La optimización se acepta sólo acompañada por perfil reproducible y smoke específico, sin capar FPS ni quitar mecánicas.

### ADR-032: La pertenencia a la barra como conflicto humano y no como fantasía de poder
- **Contexto:** El jugador pidió que BARRAS trate de la vida alrededor de una barra brava ficticia: lealtad, presión, amistades, reputación, ausencias y el atractivo/peligro de pertenecer. La versión previa usaba la barra principalmente como excusa para pelear y su partido no tenía consecuencia narrativa persistente.
- **Decisión:** Reescribir la apertura alrededor de Nico, ex integrante de La Guardia del Tablón, que vuelve porque su hermano fue culpado por el apagón del club antes de la final barrial. Rama representa el lazo de grupo; Mara, el cuidado del club; Turco, la versión conveniente. Los encuentros ofrecen elección entre sostener la lealtad automática o escuchar y verificar. La pelea tiene consecuencias sociales explícitas, y el resultado del partido final se guarda en `CityMemory` y cambia el cierre. Se mantienen facciones y personajes ficticios, sin convertir el juego en instrucciones operativas para violencia real.

### ADR-033: Varios motores en producción de contenido, un único runtime jugable
- **Contexto:** Se pidió combinar Unity, Godot y otros motores para superar la calidad actual sin perjudicar rendimiento, funcionamiento, ni el requisito de que el juego sea offline.
- **Decisión:** Mantener un solo motor dentro de la aplicación distribuida —Godot para el vertical slice actual— y evaluar Unity y otras herramientas como entornos de autoría, prototipado o procesamiento fuera de la partida. Los resultados sólo entran mediante assets/builds portables revisados y medidos. No incrustar runtimes ni renderizadores de varios motores en la misma sesión de juego: duplicaría carga, memoria, inicialización y puntos de fallo en Web. Antes de cambiar el runtime se exige una comparación reproducible de la misma escena, controles y plataforma, además de verificar compatibilidad, exportación offline y licencias.

### ADR-034: Cámara estable, locomoción relativa a la vista e inicio guiado
- **Contexto:** En primera persona el eje vertical de entrada se interpretaba con el signo opuesto al de WASD/stick; el mouse invertía giro y cabeceo, y el encuadre podía arrancar con otro rumbo que el auto. La cámara seguía los saltos del rig del protagonista y el modelo propio se veía desde dentro. La ruta empezaba al borde del barrio sin enseñar controles ni separar el viaje del tramo a pie.
- **Decisión:** Interpretar arriba como avance y mouse derecha/abajo como giro derecha/mirada abajo. Al cambiar de objetivo, alinear cámara a la dirección física del auto (+X) o del personaje (+Z); suavizar sólo la posición de cámara y ocultar el rig propio. Dejar respiración y pasos sutiles en el viewmodel, no en la cámara. Iniciar el viaje en la estación, enseñar manejo, hacer desembarcar en el kiosco, enseñar caminata/interacción y marcar el siguiente objetivo con un haz de mundo. Mantener las historias de esquina como desvíos optativos ligados a lugares concretos.

### ADR-035: Acabado acuarelado medido por perfil y memoria narrativa visible
- **Contexto:** Se pidió una imagen pictórica de alto impacto con consumo acotado, una historia cuyas elecciones se recuerden y una participación intuitiva en Web/móvil. Incrustar varios motores o aplicar filtros costosos de varias muestras aumentaría latencia y carga.
- **Decisión:** Mantener Godot Compatibility como único runtime y agregar una veladura CanvasItem de papel/pigmento, con grano determinista, sin lectura de pantalla, copia del backbuffer ni texturas nuevas; se habilita en BALANCED/HIGH y se elimina en ECO. No se promete GPU cero: el 3D y la capa transparente requieren renderizado, y su costo debe medirse en dispositivos reales. La elección del kiosco vuelve a aparecer en el epílogo. La estabilidad visual/costo queda sujeta a prueba manual en navegador y hardware.
### ADR-035: Barracas geográfico, recortado y empaquetado offline
- **Contexto:** El barrio genérico no daba referencias espaciales reconocibles. El juego debe seguir cargando sin internet, usar un motor común compatible con Web y no sumar nodos/colliders por cada segmento vial.
- **Decisión:** Fijar la escena en Barracas alrededor de la estación Hipólito Yrigoyen. Preparar una base vectorial compacta desde las calles oficiales BA Data (CC-BY-2.5-AR) y las huellas, ferrocarril, plaza y cancha de OpenStreetMap (ODbL), con licencias registradas antes de integrarlos. Renderizar calles, manzanas y espacios públicos en tres mallas combinadas, conservar colisiones existentes y no efectuar solicitudes de red durante el juego. Los datos fuente se descargan sólo al ejecutar el constructor de desarrollo; el juego distribuye el recorte local.
- **Efecto:** Los trazados y la escala del entorno responden al lugar real sin tiles ni servicios. Créditos atribuye ambas fuentes. El paquete combinado conserva metadatos y debe distribuirse bajo las condiciones share-alike aplicables a la capa OSM.

### ADR-036: Prioridad al tiempo de carga, no sólo al promedio de frames
- **Contexto:** Un promedio bajo durante la partida puede ocultar el tirón inicial al crear escenario, texturas y geometría, especialmente en Web.
- **Decisión:** Registrar el tiempo sincrónico de construcción inicial en el perfil de historia y probar la reactivación de rivales lejanos cuando Nico se acerca. En Web se reduce a la mitad el elenco ambiental de fondo y sus rigs se actualizan a 20 Hz; la física de juego, colisiones, controles, árbitro e IA del partido conservan su cadencia. El smoke de historia comprueba las tres mallas locales y el despertar de un rival por distancia. Mantener el renderer Compatibility. Las mediciones headless se informan como tales y no se presentan como prueba de navegador o teléfono.

### ADR-037: Abrir el recorrido sobre la calle y priorizar la escena sobre la cabina
- **Contexto:** La primera captura mostraba sobre todo pavimento vacío o estructuras de estación demasiado cercanas; el tablero y el subtítulo largo quitaban espacio a la cuadra que la historia invita a recorrer.
- **Decisión:** Colocar el auto inicial en la calzada de Hipólito Yrigoyen, con el kiosco, los vecinos y el tránsito en el eje de avance. Encuadrar el menú desde el borde de la vereda, con vista diagonal a la cuadra, y reducir el volante/tablero de primer plano. Comprimir el primer diálogo a una sola idea sensorial más la instrucción narrativa. Mantener el movimiento y la velocidad actuales.
- **Efecto:** La apertura debe mostrar el destino desde el primer instante y conservar la alusión al amarillo del silbido y al hierro mojado, sin cubrir tanta imagen ni añadir efectos persistentes.

### ADR-038: ARE como renderer opt-in de glifos, no como filtro ASCII
- **Contexto:** El rediseño solicita que los caracteres sean la representación fundamental, con profundidad, luz, sombras, materiales y rendimiento WebGL 2. El checkout actual es un vertical slice 3D de fútbol funcional, pero no contiene un subsistema ASCII. Reemplazarlo masivamente antes de medir pondría en riesgo la jugabilidad y violaría el criterio local de integración legible y ejecutable.
- **Decisión:** Diseñar e implementar primero una escena independiente `are_demo.tscn`. Su ruta principal será un campo compacto de profundidad/normal/material/luz que selecciona glifos de un atlas local y los dibuja mediante instancing GPU, con actualizaciones incrementales y buffers tipados. La conversión de un framebuffer 3D a caracteres se conserva únicamente como comparación de benchmark y no como salida del producto. `FootballMatch`, `InputRouter`, cámara, `PerformanceProfile`, física, colisiones y balance permanecen fuera del renderer.
- **Criterio de avance:** ARE no se integra en `main.tscn` ni reemplaza visuales del fútbol hasta demostrar pelota, plano, figura, sombra, oclusión, perfiles, estabilidad temporal, exportación Web offline y métricas reproducibles en la escena de demostración. Las pruebas de navegador, móvil, recuperación de contexto y GPU real seguirán marcadas como pendientes hasta ejecutarse en esos entornos.

### ADR-039: Loading System 2.0 basado en etapas reales
- **Contexto:** El loader interno mostraba hitos porcentuales manuales y el frontend forzaba 100% antes de ocultarse. La construcción de escenario, planteles, pelota, cámara y HUD podía seguir ocupando el hilo principal, dejando una espera silenciosa posterior al 100%. El loader Web además podía mostrar 100% al terminar la descarga aunque Godot todavía no hubiera inicializado el runtime.
- **Decisión:** Introducir `LoadingTracker` como fuente local de diagnóstico. Cada etapa se inicia y completa alrededor de una operación real; la UI muestra etapa `N/M`, duración y estado indeterminado durante trabajo no medible. `match_ready` sólo se emite después de completar la verificación de dependencias. La descarga Web se limita visualmente a 96% y el tramo de inicialización no se presenta como porcentaje medible. Se agregan watchdogs de advertencia, botón seguro de retorno al menú y smoke dedicado.
- **Límite:** La instrumentación no puede interrumpir una llamada síncrona que aún no devuelve control al hilo principal. La descomposición adicional de operaciones pesadas y la confirmación del freeze requieren Godot 4.7.2, navegador y hardware reales; no se declaran resueltas por el smoke estático.
