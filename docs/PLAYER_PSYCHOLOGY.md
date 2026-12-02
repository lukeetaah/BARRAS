# BARRAS — Player Psychology, `PLAYER_SIGNATURE` & `CITY_MEMORY`

## 1. Principios Éticos y de Diseño

- El enganche nace del **flow**, la **maestría**, la **curiosidad narrativa**, la **tensión espacial** y las **consecuencias reales**.
- **Prohibido:** rachas diarias artificiales, FOMO, grindeo forzado, cajas de botín, telemetría externa, envío de perfiles o manipulación oculta de daño, vida o puntería enemiga para engañar al jugador.
- Todos los datos se almacenan exclusivamente en el dispositivo local.

## 2. Sistema `PLAYER_SIGNATURE`

`PLAYER_SIGNATURE` observa comportamiento real en partida sobre seis ejes normalizados (`0.0..1.0`) con decaimiento gradual para reflejar cambios de estilo entre encuentros:

1. **`aggression` (Agresión):** proporción de golpes pesados, finishers y choques contra entorno frente a pausas o retiradas.
2. **`technique` (Técnica):** uso efectivo de bloqueos, parries, contraataques y combos limpios frente a golpes al aire.
3. **`evasion` (Evasión):** esquives oportunos, uso de nichos oscuros y escapes exitosos sin ser derribado.
4. **`leadership` (Liderazgo):** coordinación con el aliado, interposición defensiva y resolución sin dejar al grupo disperso.
5. **`awareness` (Lectura del entorno):** inspección de pistas, corte de térmicas, señuelos de persiana y uso de proyecciones contra obstáculos.
6. **`survival` (Supervivencia):** manejo de aguante, retirada táctica cuando baja la salud y aprovechamiento de zonas seguras.

### Perfiles Dinámicos (basados en confianza)

- **THE CHARGER (El Aplanador):** alta `aggression` — rivales mantienen distancia inicial antes de cerrar en pinza; testigos responden con cautela o desafío.
- **THE TECHNICIAN (El Técnico):** alta `technique` — rivales amagan menos al bulto y rotan flancos con mayor disciplina posicional.
- **THE GHOST (La Sombra):** alta `evasion` — patrullas barren conos de linterna/luz hacia los nichos oscuros; postigos secundarios quedan accesibles.
- **THE LEADER (El Referente):** alta `leadership` — el aliado coordina flancos con mayor iniciativa y surgen líneas de diálogo de respaldo.
- **THE OPPORTUNIST (El Buscavidas):** alta `awareness` — los rivales investigan señuelos sonoros más tiempo y aparecen observaciones sobre puntos débiles del entorno.
- **THE SURVIVOR (El Superviviente):** alta `survival` — el entorno ofrece lecturas claras de retirada y el patio reconoce la cautela de Nico.

*Regla dura:* El perfil **nunca** altera secretamente el daño, la vida máxima ni la precisión matemática de golpes. Solo modula composición táctica, diálogo, reacciones de facción y alternativas de ruta.

## 3. Sistema `CITY_MEMORY`

`CITY_MEMORY` registra hechos visibles y verificables entre zonas y checkpoints:

- **Estado eléctrico del Pasaje:** cortar la térmica del quiosco oscurece Zona A y activa iluminación de emergencia **rojo señal** en el acceso de Zona B.
- **Trato al campana / rivales:** interrogar y dejar ir al campana reduce la vigilancia en el patio; noquear con ruido refuerza el portón con un guardia extra y hace que Mili se resguarde en la boletería.
- **Acceso físico:** cruzar por sigilo deja el *Postigo del Andén* destrabado; forzar el choque deja el candado marcado y comentarios distintos de testigos.
- **Reputación de facciones y rumores:** cada acción visible actualiza un resumen legible en el expediente local del barrio.
