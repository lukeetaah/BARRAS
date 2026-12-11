# BARRAS — Auditoría y arquitectura del ASCII Reality Engine

**Estado:** diseño técnico inicial, sin integración en la escena principal.

**Fecha:** 2026-12-11.

Este documento es la puerta de entrada de ARE (*ASCII Reality Engine*). Describe qué existe, qué se conserva, qué se aísla y qué debe demostrarse antes de reemplazar cualquier visual del vertical slice de fútbol.

## 1. Resultado de la auditoría

La base actual es un vertical slice offline de fútbol 5 contra 5 sobre Godot 4.7.2, con exportación Web versionada y una capa narrativa urbana que ya puede instanciar el partido. La verificación estática ejecutada en este checkout pasó con **35 scripts GDScript, 13 documentos, 2 escenas, 8 facciones y 0 errores**.

La auditoría también encontró estos límites relevantes:

| Área | Evidencia actual | Consecuencia para ARE |
|---|---|---|
| Escena principal | `scenes/main.tscn` arranca `GameRoot`; la ruta narrativa puede crear `FootballMatch` | ARE no debe convertirse en el nuevo punto de entrada todavía |
| Simulación | `scripts/football/` separa pelota, jugadores, equipos, cámara, HUD e input | Es la fuente de estado que ARE puede observar sin tocar reglas ni colisiones |
| Visual actual | Geometría 3D procedural, `MeshInstance3D`, `StandardMaterial3D` y shaders espaciales | Es reutilizable como referencia de escala/iluminación, pero no cumple la representación final basada en caracteres |
| Rendimiento | `PerformanceProfile` ya cambia costos reales y mide proceso/física; el benchmark compara Compatibility/Mobile | ARE debe reutilizar los perfiles y agregar métricas de glifos, sin ocultar su costo detrás de un cap de FPS |
| Web | Renderer `gl_compatibility`, preset Web y loader estático offline | La primera implementación debe limitarse a APIs compatibles con WebGL 2; no depender de compute shaders ni DOM por carácter |
| Materiales | La creación de materiales de juego se cachea por familia/estado | ARE debe usar paletas y atlas compartidos, nunca un recurso por carácter |
| QA | Existen smokes de fútbol, historia, cámara, vehículo y benchmark; faltan pruebas visuales ARE | El prototipo tendrá su propia escena y smoke, sin modificar los smokes del partido |
| Red/telemetría | No hay runtime online autorizado; el verificador bloquea referencias de red | El renderer y sus métricas deben funcionar localmente y no enviar datos |

No se encontró un renderer ASCII, un atlas de glifos ni un buffer de caracteres en el checkout auditado. Por eso la integración del producto queda deliberadamente pendiente: todavía no existe evidencia para afirmar calidad visual, estabilidad WebGL 2, recuperación de contexto o rendimiento móvil de ARE.

## 2. Matriz de integración

| Sistema existente | Decisión | Motivo y límite |
|---|---|---|
| `FootballMatch`, `FootballBall`, `FootballPlayer`, `FootballTeam` | **Conservar** | La física, la posesión, los goles, la IA y el balance son independientes de la densidad visual |
| `FootballInputRouter`, `InputRouter`, interfaz táctil/desktop | **Conservar y adaptar mediante señales** | ARE observa selección, posesión, cámara y eventos; no captura ni duplica la entrada |
| `PerformanceProfile` | **Conservar y extender** | Debe gobernar densidad, actualización incremental y efectos visuales, nunca velocidad de simulación |
| `FootballCamera` y cámara narrativa | **Conservar** | ARE recibe transformada, proyección y movimiento; la cámara no se duplica dentro del renderer |
| `GameRoot` y flujo barrial | **Conservar** | El barrio y el partido siguen siendo el producto actual mientras ARE se valida en una escena aparte |
| `PortenoMaterials`, shaders espaciales y mallas procedurales | **Adaptar** | Pueden aportar paletas, siluetas y parámetros de material; no serán la salida final de la demo ARE |
| `scenes/benchmark.tscn` y `benchmark_scene.gd` | **Adaptar** | Se agrega una carga de glifos comparable, conservando el benchmark existente para no mezclar conclusiones |
| Meshes visibles del juego actual | **Reemplazar sólo en la demo ARE** | El prototipo debe demostrar que la imagen final sale de caracteres; no se elimina la ruta 3D existente |
| WebRTC, WebSocket, analytics, SDKs o servicios externos | **No incorporar** | Contradice la política offline del checkout |

## 3. Comparación de alternativas de renderizado

| Alternativa | Uso | Ventaja | Riesgo | Decisión |
|---|---|---|---|---|
| A. WebGL 2 con shaders personalizados | Atlas, iluminación por celda y composición de glifos | Control directo y portable | Sin compute/SSBO; hay que diseñar buffers simples | **Base del renderer** |
| B. Atlas de glifos + instancing | Una instancia por celda activa, sin objetos de script por carácter | Cumple la premisa, reduce draw calls y evita DOM | Presupuesto de instancias y empaquetado de atributos | **Ruta principal** |
| C. Buffer 3D de baja resolución convertido por shader | Referencia de calidad/performance | Profundidad e iluminación fáciles de obtener | Es un filtro ASCII, no la representación fundamental solicitada | **Sólo benchmark comparativo; no producto** |
| D. Campo híbrido de profundidad/normal/material | Campo compacto que decide visibilidad y apariencia antes de dibujar glifos | Oclusión, luz, sombra y materiales coherentes | Más trabajo de extracción y validación temporal | **Parte del diseño principal** |
| E. Renderizado por celdas con actualización incremental | Reutilizar celdas estables y actualizar sólo regiones sucias | Reduce CPU y tráfico de datos | Requiere seguimiento temporal y cuidado contra parpadeo | **Optimización obligatoria** |

La elección inicial es **B + D + E sobre WebGL 2**, con la simulación y la extracción separadas del dibujo. C no se usa como salida final aunque produzca una imagen atractiva.

## 4. Arquitectura por capas

```text
Simulación BARRAS (física/IA/input/cámara)
                  │ señales y snapshots tipados
                  ▼
ARE Scene Extractor ── objetos visibles, siluetas, material, movimiento
                  │
                  ▼
ARE Field Builder ── profundidad, prioridad, normal, luz, sombra, AO
                  │        Packed*Array reutilizable; regiones sucias
                  ▼
ARE Glyph Selector ── densidad/orientación/luminosidad/material → glyph_id
                  │
                  ▼
ARE Glyph Buffer ── datos SoA compactos, sin un objeto por carácter
                  │
                  ▼
GPU Glyph Renderer ── atlas ASCII + instancing + blending/depth estable
                  │
                  ▼
Pantalla WebGL 2 / Godot Compatibility
```

### 4.1 Contrato de un glifo

El contrato lógico de cada unidad debe incluir, como mínimo:

- `position_x`, `position_y` y `depth`;
- `color_rgba`, `alpha`, `scale_x`, `scale_y` y `rotation`;
- `light_intensity`, `shadow_factor`, `material_id` y `glyph_id`;
- `object_id`, `motion_phase` y `depth_priority`.

La implementación no usará `Dictionary` ni `Node2D` por carácter. El buffer será *structure of arrays* con `PackedFloat32Array`, `PackedInt32Array` o una representación equivalente validada en Godot 4.7.2. El renderer podrá empaquetar esos campos en transform, color e instancia custom; el formato final se fija sólo después de medir el prototipo.

### 4.2 Visibilidad, profundidad e iluminación

La física puede seguir siendo vectorial y 3D. Lo que cambia es la salida visible:

1. El extractor recibe una instantánea de objetos visibles, no crea nodos por glifo.
2. El *field builder* proyecta siluetas analíticas o máscaras de objetos a una grilla de celdas.
3. Cada celda conserva al candidato con menor profundidad y mayor prioridad, resolviendo oclusión sin depender del orden accidental de llamadas.
4. La normal aproximada, la luz direccional, la luz ambiente, la sombra de contacto y el AO alimentan una luminancia estable.
5. El selector consulta una LUT por `material_id × luminancia × orientación × movimiento` para elegir el símbolo. La elección no debe ser aleatoria por frame.
6. La pelota, los jugadores, el alambrado, el pasto y las tribunas se expresan como siluetas y capas de caracteres; los proxies 3D invisibles sólo sirven para física, navegación o extracción.

La sombra de la pelota será una mancha de celdas con caracteres de baja densidad y alpha reducido; no un disco 3D visible. La lluvia, el polvo y el humo serán partículas del mismo buffer o pools de glifos, no sistemas que agreguen geometría visible paralela.

### 4.3 Atlas y selección de caracteres

El atlas debe contener un subconjunto estable del alfabeto ASCII, números y símbolos de densidad graduada. La primera versión debe cubrir, como mínimo, letras mayúsculas/minúsculas, dígitos y `@#$%&*+=<>/\\|{}[]()!?;:.,^~_`.

El atlas será un recurso local y determinista, generado o empaquetado sin descargas. La fuente de glifos se registra como parte del proyecto; no se incorpora una licencia externa sin actualizar `docs/THIRD_PARTY_NOTICES.md`.

La selección inicial combinará:

- densidad visual del glifo;
- orientación dominante de la normal o del movimiento;
- luminancia y contraste del material;
- estabilidad temporal de la celda;
- prioridad narrativa para marcas, pelota y jugador controlado.

## 5. Actualización temporal y perfiles

ARE debe conservar una copia de la última celda aceptada. Para evitar parpadeo:

- un glifo no cambia por una diferencia de luminancia menor al umbral del perfil;
- la celda conserva identidad de objeto cuando el objeto se desplaza;
- la selección puede usar un período mínimo y una transición de alpha;
- el movimiento rápido puede habilitar una variante de símbolo, pero no ruido aleatorio;
- al cambiar de perfil se reconstruye el buffer de forma explícita y se mide el costo.

Presupuestos iniciales de diseño, **no validados todavía en hardware**:

| Perfil | Grilla inicial | Actualización | Objetivo de uso |
|---|---:|---|---|
| `ULTRA` | 320×180 | todas las celdas sucias por frame | captura y escritorio capaz |
| `BALANCED` | 240×135 | regiones sucias + prioridad de juego | experiencia Web de referencia |
| `ECO` | 160×90 | regiones sucias, sombra simplificada | escritorio modesto |
| `MOBILE` | 128×72 | regiones sucias y frecuencia visual adaptativa | teléfonos modestos |

Estos perfiles no pueden cambiar la frecuencia de física, la autoridad de la pelota, las ventanas de entrada, las colisiones ni el balance. Deben registrar resolución efectiva, celdas activas, celdas actualizadas, tiempo de extracción, tiempo de selección, instancias dibujadas, memoria estática, `TIME_PROCESS`, `TIME_PHYSICS_PROCESS` y frame time p95/p99.

## 6. Compatibilidad WebGL 2 y recuperación

La primera implementación apunta a Godot 4.7.2 `gl_compatibility` y debe evitar dependencias de WebGPU, compute shaders, buffers estructurados no portables y manipulación masiva del DOM. La ruta de dibujo preferida es una malla/atlas compartido con instancing; la API exacta (`MultiMesh` 2D/3D o una variante equivalente) se decide en el prototipo y se documenta con evidencia.

El estado canónico vive en buffers CPU reutilizables. Si se pierde o invalida un recurso GPU, el renderer debe:

1. detener el envío de instancias sin tocar la simulación;
2. recrear atlas, shader, malla y buffer de instancias;
3. reconstruir desde el último snapshot, sin re-simular el partido;
4. informar el evento en el HUD técnico local;
5. reanudar con el mismo perfil y registrar el tiempo de recuperación.

La recuperación, Firefox, Safari, Android, iOS y el costo real de GPU son **pendientes de prueba**. No se consideran validados por compilar o por ejecutar un smoke headless.

## 7. Superficie de módulos propuesta

La siguiente capa se implementará sólo después de aprobar este diseño:

| Módulo propuesto | Responsabilidad | Dependencia permitida |
|---|---|---|
| `scripts/are/are_scene_snapshot.gd` | contrato tipado de objetos visibles | datos de simulación y cámara |
| `scripts/are/are_field_buffer.gd` | grilla SoA, profundidad y regiones sucias | `Packed*Array` |
| `scripts/are/are_material_palette.gd` | materiales ASCII y LUT de glifos | recursos locales |
| `scripts/are/are_glyph_atlas.gd` | atlas determinista y metadatos | sin red |
| `scripts/are/are_renderer.gd` | extracción, actualización y draw instanciado | Godot Compatibility |
| `scripts/are/are_demo.gd` | pelota, plano, luz, sombra, figura y cámara | sólo ARE + física mínima |
| `scenes/are_demo.tscn` | escena independiente de validación | no reemplaza `main.tscn` |

El nombre y la firma final de cada API quedan sujetos a la primera compilación limpia en Godot 4.7.2; este documento no pretende inventar una validación de APIs que el entorno actual no puede ejecutar.

## 8. Puerta de entrada de la fase 2

No se integrará ARE al partido hasta que una escena independiente demuestre, en el mismo checkout:

1. pelota con volumen, movimiento y sombra de contacto de caracteres;
2. plano con perspectiva, profundidad, luz direccional y oclusión;
3. figura humana reconocible con movimiento continuo;
4. color por carácter y al menos tres materiales distinguibles;
5. cámara móvil sin parpadeo visible en una secuencia repetible;
6. perfiles `ULTRA/BALANCED/ECO/MOBILE` con métricas registradas;
7. comparación contra el benchmark de referencia, sin confundir promedio de FPS con estabilidad;
8. ejecución Web local sin red, sin DOM por carácter y sin cambiar la simulación futbolística;
9. smoke estático y smoke Godot dedicados a `are_demo.tscn`;
10. inspección visual manual en Godot y navegador disponible, dejando explícitos los dispositivos no probados.

Hasta cumplir esa puerta, la ruta visual actual de BARRAS sigue siendo la ruta del producto y el diseño ARE se considera experimental.
