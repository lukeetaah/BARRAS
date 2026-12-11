# BARRAS — arquitectura técnica vigente

## Capas

`scenes/main.tscn` arranca `FootballMatch`. La lógica nueva está aislada en `scripts/football/` para que el beat 'em up heredado pueda seguir auditándose sin mezclarse con la simulación de fútbol.

| Módulo | Responsabilidad |
|---|---|
| `FootballMatch` | ciclo del partido, goles, reloj, IA, reinicio y coordinación |
| `FootballBall` | cuerpo físico, rebotes, fricción, velocidad y posesión |
| `FootballPlayer` | locomoción, orientación, resistencia, acciones y animación |
| `FootballTeam` | identidad, dirección de ataque, formación y jugadores |
| `FootballInputRouter` | acciones de teclado/gamepad y punto de extensión táctil |
| `FootballCamera` | encuadre de pelota y jugador seleccionado |
| `FootballHud` | marcador, reloj, resistencia, estilo, controles y estado |

## Física y autoridad local

La primera entrega usa una simulación local determinista simple. La pelota no es un `RigidBody3D`: es un `CharacterBody3D` con integración explícita para mantener el control de rebotes y permitir una futura capa de sincronización. Las colisiones de jugadores y alambrado se mantienen separadas de la detección de gol.

## Rendimiento

La exportación Web usa Compatibility/WebGL 2 como renderer principal. Los materiales compartidos se cachean en `FootballMatch`; la geometría procedural de la cancha y las visuales de jugador se construyen una sola vez. No se degrada la velocidad de simulación para mejorar calidad visual.

## Entrada y plataformas

`FootballInputRouter` separa acciones futbolísticas de `InputRouter`, que pertenece al slice heredado. Teclado, flechas y gamepad comparten acciones; el remapeo se expone en el router y la futura interfaz táctil puede conectarse sin alterar la simulación.

## Red: límite explícito

El pedido original propone WebRTC/WebSocket. La regla local de este checkout exige funcionamiento 100% offline y prohíbe servicios de red, por lo que no se agrega señalización ni transporte P2P. La futura implementación deberá registrarse en `DECISIONS.md` y cambiar formalmente esa restricción antes de introducir permisos, servidores o dependencias externas.

## ASCII Reality Engine (diseño experimental)

La auditoría y arquitectura del renderer basado en caracteres viven en [`docs/ASCII_REALITY_ENGINE.md`](ASCII_REALITY_ENGINE.md). ARE es un renderer opt-in, desacoplado de `FootballMatch`, y no reemplaza todavía la escena principal.

La decisión inicial combina un campo compacto de profundidad/material/iluminación con un atlas de glifos e instancing GPU compatible con WebGL 2. La conversión de un framebuffer 3D a ASCII queda sólo como referencia de benchmark: no es la representación final del producto. La simulación, la entrada, la física y el balance continúan siendo autoridades independientes de la densidad visual.
