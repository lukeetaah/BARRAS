# BARRAS — Art Bible & Audio Direction

## 1. Dirección Visual

- **Estética:** Realismo estilizado de thriller urbano argentino nocturno. Siluetas legibles desde cámara elevada 3/4, contrastes limpios y lectura espacial inmediata de rutas de escape, sombras y amenazas. Sin estética cyberpunk genérica ni copias de propiedades protegidas.
- **Paleta oficial BARRAS:**
  - **Azul petróleo (`#122B36`)**: cielo nocturno, asfalto húmedo, identidad de *La Guardia del Relámpago*.
  - **Ámbar vapor de sodio (`#D98A2B`)**: faroles viales, conos de patrulla, foco del protagonista (`#D8A34B`).
  - **Gris hormigón sucio (`#4B5254` / `#62686A`)**: muro del terraplén ferroviario, veredas altas, pilotes y cajones.
  - **Verde fluorescente deslavado (`#6B9E78`)**: tubo parpadeante del quiosco de chapa, derrame interior bajo la persiana, arquetipos veloces.
  - **Negro profundo (`#080B0E`)**: nichos ciegos de sigilo bajo el andén, lecho de vías, hendijas de persianas.
  - **Rojo señal (`#C93B2B`)**: LED de caja térmica, cartel de *SALIDA*, precinto de la *Planilla 74*, telegrafía de ataque enemigo.

## 2. Presupuesto Gráfico Mobile-First

- **Luces:** Máximo `1` `DirectionalLight3D` tenue lunar/urbana + hasta `3` luces puntuales/spot locales por zona (`SpotLight3D` sodio / `OmniLight3D` tubo verde y salida roja), sin iluminación global en tiempo real, sin SSR ni post-proceso de pantalla completa.
- **Materiales y geometría:** Geometría procedural compartida y materiales cacheados por familia visual (`SharedMaterials`), evitando asignaciones por frame.
- **Personajes legibles desde arriba:** Cada actor combina cápsula base + torso/campera (`BoxMesh`) + banda de facción/visera frontal para distinguir al instante hacia dónde mira y a qué arquetipo pertenece sin depender de texturas pesadas.
- **Oclusión de cámara:** Los muros y volúmenes al sur (`+Z`) que se interpongan entre la cámara oblicua y el jugador atenúan su visibilidad mediante transparencia controlada o perfil bajo en muros frontales para no tapar nunca golpes ni rutas de salida.
- **Coherencia en todos los perfiles:** En `ECO` se desactivan sombras dinámicas y se reduce la densidad de partículas y resolución interna, manteniendo intactos los colores de lectura, la silueta de personajes y las señales de ataque.

## 3. Dirección Sonora Procedural (Offline / Sin Assets Externos)

Mientras no existan grabaciones o muestras CC0 verificadas, el motor sintetiza en memoria RAM mediante GDScript puro (`ProceduralAudio`, máximo 4 voces simultáneas, `< 2 ms` de inicialización):

1. **Impacto seco / pesado:** Barrido descendente grave (`115 Hz -> 42 Hz`) con transitorio amortiguado para piñas, contraataques y choques contra pared.
2. **Esquive / desplazamiento:** Ruido filtrado ascendente (`220 Hz -> 580 Hz`) breve.
3. **Click mecánico de pista / térmica:** Pulso corto (`1200 Hz`, `25 ms`) al recoger la *Planilla 74*, cortar la térmica o abrir un postigo.
4. **Pulso de tensión / alerta:** Intervalo grave de segunda menor (`73 Hz + 78 Hz`) cuando un rival entra en alerta o telegrafía ataque peligroso.
