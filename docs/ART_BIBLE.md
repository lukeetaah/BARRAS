# BARRAS — Biblia de arte y audio

## Dirección visual

- **Identidad:** realismo estilizado de acción urbana argentina; cámara 3/4 cercana, siluetas adultas legibles y contraste suficiente para jugar de noche.
- **Espacio:** calle de entrada, pasillos, talleres, cancha cercada, veredas, patios, chapas, ladrillo, hormigón, cables, carteles pintados y autos viejos.
- **Paleta:** azul petróleo nocturno, ámbar de sodio, gris cemento, verde gastado de almacén, negro de sombra y rojo de señalización.
- **Canchita:** piso verde apagado con variación de polvo, líneas de cal, alambrado verde, postes, pelota blanca y cuatro chicos civiles animados. La lectura comunica juego y refugio, no combate.
- **Personajes:** proporciones adultas sobrias, ropa cotidiana, caras simplificadas pero diferenciadas, poses de amenaza legibles y materiales compartidos por familia visual.

## Texturas procedurales

Todo se genera dentro del motor y se cachea al construir el barrio. Hay familias para asfalto mojado, cemento, ladrillo, chapa oxidada, pintura, pasto, cal, alambrado y pelota. Las variaciones usan ruido determinista, roughness y height de baja resolución para dar grano sin depender de descargas.

No se utilizan logos, tipografías, música, personajes, escenas ni assets de propiedades externas. La ambientación es una composición original y ficticia.

## Rendimiento

- Materiales y `StyleBox` compartidos; ninguna creación por frame.
- Geometría procedural reutilizable y perfiles ECO/BALANCEADO/ALTO.
- La degradación reduce sombras, partículas y escala interna, pero conserva colisiones, respuesta de entrada, lectura de ataques y protección de la canchita.
- La oclusión de cámara atenúa fachadas que bloqueen al jugador.

## Audio offline

`ProceduralAudio` sintetiza impactos, pasos, pelota, persiana, conexión eléctrica, alerta y ambiente urbano en memoria. No hay cuentas, telemetría, servicios de red ni archivos de audio externos.
