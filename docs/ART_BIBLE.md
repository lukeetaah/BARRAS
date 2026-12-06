# BARRAS — biblia visual vigente

## Dirección

Fútbol de potrero argentino, de noche, con materiales sobrios y señales de uso. La cancha tiene que sentirse construida por el barrio: hormigón, pintura gastada, alambrado, tribunas bajas, trapos originales y luz cálida contra un cielo azul petróleo.

## Paleta

- azul petróleo para cielo, interfaz y sombras;
- ámbar para líneas de lectura, luces y acentos;
- hormigón gris verdoso para tribunas y estructuras;
- verde gastado para superficie y alambrado;
- rojo señal para diferenciar a La Vuelta.

## Procedural y reutilización

El slice usa geometría procedural y reutiliza la biblioteca de materiales porteños y el `HumanoidRig` existente. Las mallas y materiales se crean una vez al construir la escena; no se instancian recursos pesados por frame. No se incorporan logos, camisetas, cantos ni assets protegidos.

## Cámara y legibilidad

La cámara es elevada y deportiva: sigue el jugador seleccionado y la pelota, ajusta el encuadre cuando se separan y mantiene las líneas de la cancha visibles. El campo abierto evita oclusiones que escondan la jugada.

## Audio

El sistema procedural existente queda disponible para una próxima capa de silbato, golpe de pelota, rebote y ambiente. No se declara audio Web validado hasta ejecutarlo en Godot y navegador reales.
