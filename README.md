# BARRAS

BARRAS es un juego de fútbol arcade 3D de potrero: dos barras ficticias disputan un partido 5 contra 5 en una canchita barrial procedural. La pelota, el control orientado y la respuesta de los jugadores son el centro del producto.

## Estado actual

La rama `feat/barras-football-web` contiene un vertical slice offline jugable, construido sobre Godot 4.7.2 y GDScript tipado:

- pantalla inicial con pared 2D de jugadores del barrio, siluetas, selección directa de cinco, nombre propio de la barra, reservas sentadas junto a la cancha, rival automático y regreso al menú;
- cancha nocturna procedural con líneas, arcos, alambrado, tribunas y materiales porteños reutilizados;
- dos equipos de cinco, arquero, roles de campo, apoyos de compañeros, presión rival y decisiones de pase/remate;
- pelota con velocidad, gravedad, fricción, rebote, control contextual, pases, remates, curva y una aceleración de jugador deliberadamente menos instantánea;
- cambio de jugador, sprint, pase filtrado, pase largo, gambeta, quite, carga, traba y remate especial, con plan táctico modificable en vivo;
- saque con cuenta regresiva y pitazo, marcador, reloj, resistencia, estilo, faltas, amarillas, rojas, tiro libre, pausa y reinicio;
- preset Web con renderer Compatibility, además de conservar los presets nativos existentes.

Godot 4.7.2 se instaló temporalmente para validación local. El verificador estático y el smoke 5v5 del motor pasan; la importación devuelve código 0 aunque este entorno limita la escritura de registros y preferencias del editor. La interacción manual del navegador, otros navegadores, dispositivos móviles y rendimiento en hardware físico todavía requieren verificación propia.

## Controles

En desktop, WASD o flechas mueven al jugador; SHIFT corre. Para apuntar, poné el cursor sobre un espacio libre de la cancha y hacé click izquierdo para pasar hacia ese punto o derecho para rematar allí; la rueda cambia de jugador. Click sobre un compañero lo selecciona y sobre un rival activa presión. El HUD lo recuerda durante el partido. También siguen disponibles J/K, pase filtrado/largo, gambeta, quite, carga, traba, remate especial, TAB tácticas, E cambio, ENTER reinicio y ESC pausa. En mobile, arrastrá el stick izquierdo hacia donde querés mover y apuntar, soltalo y tocá PASE o PATEAR; el apuntado queda guardado brevemente.

## Arquitectura

La nueva capa vive en `scripts/football/` y no mezcla la lógica del beat 'em up anterior:

- `FootballMatch`: ciclo del partido, reglas simples, marcador, IA y reinicio.
- `FootballBall`: física y posesión contextual de la pelota.
- `FootballPlayer`: locomoción, resistencia, acciones y visual procedural.
- `FootballTeam`: identidad, formación y lista de jugadores.
- `FootballInputRouter`: acciones de teclado/gamepad, separadas de la interfaz táctil.
- `FootballCamera` y `FootballHud`: cámara deportiva, lectura del campo y HUD.

Los sistemas urbanos y de personajes existentes se conservan para reutilización posterior. No se incorporaron assets externos, cuentas, telemetría, publicidad ni servicios de red. La conectividad online con amigos queda como trabajo posterior sujeto a una decisión que cambie la regla offline del repositorio; no se presenta como implementada.

## Documentación y verificación

- [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) — núcleo futbolístico y alcance.
- [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md) — módulos y límites.
- [docs/ASCII_REALITY_ENGINE.md](docs/ASCII_REALITY_ENGINE.md) — auditoría y arquitectura del renderer experimental basado en caracteres.
- [docs/ART_BIBLE.md](docs/ART_BIBLE.md) — cancha, paleta y presupuesto visual.
- [docs/QA_CHECKLIST.md](docs/QA_CHECKLIST.md) — pruebas ejecutables y pendientes.
- [docs/AUDIT_LOG.md](docs/AUDIT_LOG.md) — hallazgos y estado.
- [docs/DECISIONS.md](docs/DECISIONS.md) — decisiones de arquitectura.
- [docs/VALIDATION_REPORT.md](docs/VALIDATION_REPORT.md) — evidencia real, sin inferencias.

Verificación disponible sin Godot:

```text
python work/verify_barras_static.py
```
