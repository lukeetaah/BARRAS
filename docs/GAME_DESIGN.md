# BARRAS — Diseño de juego: La Última Llamada

## Identidad

BARRAS es un thriller de acción urbana 3D, offline y original, ambientado en Buenos Aires durante 2005. El barrio es ficticio y está construido con respeto a partir de rutinas, materiales y tensiones reales de la ciudad: veredas rotas, talleres, pasillos, canchitas, locutorios, teléfonos públicos, radios de kiosco y noches de apagón. La referencia a Villa 1-11-14 funciona como contexto social, nunca como caricatura ni como mapa literal.

La historia sigue a Nico, un pibe que vuelve a la cuadra cuando un favor menor se mezcla con una disputa entre barras ficticias. No busca ser un héroe ni conquistar un territorio: quiere atravesar la noche sin que la cancha, los vecinos y un testigo terminen pagando una deuda ajena. Hay peleas, amenazas, vendettas y asesinatos dentro de la ficción, pero cada muerte deja una marca narrativa, un rumor, un testigo o una decisión; no se presenta la violencia como premio vacío.

El enganche es ético: curiosidad, dominio del combate, exploración y consecuencias visibles. No hay compras, cajas de botín, rachas diarias, FOMO, telemetría ni dificultad manipulada en secreto.

## Recorrido narrativo

1. **La llamada.** Nico sale de un locutorio después de recibir una dirección en un papel. La calle está húmeda, hay un apagón parcial y una radio de kiosco repite que un rival no volvió a casa.
2. **La primera cuadra.** La ruta pasa por persianas, talleres y pasillos. Un campana decide si lo deja avanzar; una térmica, un teléfono público y un atajo por el taller permiten observar, hablar o pelear.
3. **La canchita.** El camino desemboca en una cancha cercada. Cuatro chicos juegan y siguen siendo civiles protegidos: no son enemigos, no reciben daño y el combate no puede seleccionarlos.
4. **El hermano mayor.** La pelota rueda hasta el alambrado y aparece el hermano mayor de uno de los chicos. El duelo ocurre afuera de la cancha, con un rival adulto, legible y acotado. La escena se sostiene con puesta en escena, silencios y tensión, no con proyectiles arcade.
5. **La placa sin nombre.** En un desvío hay una Polaroid del Pampa, un rival muerto en una emboscada el año anterior. Nico puede hacer circular la prueba o guardarla para no encender otra vendetta. El barrio recuerda ambas decisiones.
6. **La luz y la deuda.** Un corte de luz, una vecina del taller y un referente de la barra exponen quién usa el conflicto para cobrar favores. Resolver la conexión, interrogar, perdonar o seguir de largo cambia reputación y diálogos.
7. **La salida.** La última llamada se completa en un teléfono público. Nico sale con la cancha abierta, con una prueba que puede costarle caro o con una deuda que decidió no heredar.

## Mapa realmente explorable

El mundo es un bloque continuo de aproximadamente `110m × 64m`, con cuatro sectores conectados sin pantallas de carga: calle de entrada, talleres y pasillos, canchita del barrio y zona de salida junto a la señal. La ruta narrativa es clara, pero cada sector ofrece desvíos físicos: locutorio, banco de radio, mural, tribuna vacía, taller, autos, sombra, agua, alambrado y objetos con historia. El radar acompaña; no reemplaza la exploración.

Los colisionadores son reales y la cámara atenúa obstáculos que taparían al personaje. Fachadas, persianas, cables, alambrados, veredas, charcos, carteles y cajones se construyen con geometría y texturas procedurales cacheadas, sin descargas ni servicios externos.

## Combate y tensión

- Click izquierdo: piña y cadena ligera. Click derecho: golpe pesado. `G`: gancho contextual sólo contra un rival aturdido y validado por colisión.
- Caminar, correr, esquivar, cubrirse, hacer parry, encadenar golpes, lanzar rivales contra el entorno y usar objetos improvisados.
- Director de combate con cupos, lectura de intenciones, rendición y reposicionamiento; no se apilan enemigos en un único punto.
- El jugador no dispara bolas ni proyectiles desde el mouse. Las amenazas a distancia, cuando aparecen, pertenecen a una situación del mundo y no al lenguaje principal del personaje.
- La cancha es una zona de protección. El conflicto queda afuera del alambrado y los chicos nunca son objetivos.

## Arte y audio

El look busca realismo urbano argentino de 2005: cámara tercera persona cercana, luz de sodio, asfalto mojado, cemento gastado, ladrillo visto, chapa, carteles pintados, cables, locutorios y colores de almacén. La referencia es histórica y de género, no una copia de una serie, película o juego: no se usan personajes, diálogos, escenas, logos, música, interfaz ni assets de obras externas.

Las texturas nacen en el motor: ruido de cemento, variación de ladrillo, pintura descascarada, barro, metal oxidado, pasto de cancha, cal, papel fotográfico y goma de pelota. El audio se sintetiza en memoria, sin red ni archivos de terceros.

## Finales

- **La cancha sigue abierta:** se vence al hermano mayor y se protege a los chicos.
- **La cuadra responde:** además del cruce, Nico deja segura la conexión y acepta la responsabilidad comunitaria.
- **La prueba queda:** la Polaroid circula y el barrio conoce la emboscada, aunque la reputación de Nico queda expuesta.
- **Camino interrumpido:** Nico cae o abandona la ruta antes de cerrar la deuda de la noche.
