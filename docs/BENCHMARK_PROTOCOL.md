# Protocolo de benchmark renderer

## Escena representativa

`scenes/benchmark.tscn` genera una carga controlada y comparable entre `gl_compatibility` y `mobile`:
- Jugador + 24 combatientes articulados animados (`AnimationPlayer` / partes móviles y `CharacterBody3D` con colisión ligera).
- Entorno urbano con geometría compartida, props con colisión, materiales cacheados por familia visual y sombras configuradas según perfil.
- Iluminación mixta acotada (1 direccional + luces locales representativas del pasaje).
- Partículas con transparencia (`StandardMaterial3D` alpha-blended) + ráfagas periódicas de impacto de combate.
- Cámara 3D top-down oblicua en movimiento suave + overlay HUD mínimo para medir costo realista de overdraw UI.

## Procedimiento

1. Ejecutar con Godot 4.7.2 estable en `gl_compatibility`:
   - `godot --path . scenes/benchmark.tscn --rendering-method gl_compatibility -- --phase-warmup=60 --phase-sample=300`
2. Repetir la misma corrida forzando `mobile` sin cambiar resolución, cantidad de actores ni perfil:
   - `godot --path . scenes/benchmark.tscn --rendering-method mobile -- --phase-warmup=60 --phase-sample=300`
3. Repetir en dispositivo Android representativo de gama baja y gama media, más una corrida en Windows (iGPU/dGPU).
4. Recoger los archivos JSON/CSV generados en `user://benchmarks/` con FPS promedio, frame time medio, p95, p99, máximo, tiempo de CPU (`process + physics`), memoria estática y objetos dibujados.
5. Para validar estabilidad térmica (`--thermal-minutes=20`), correr al menos 20 minutos sostenidos en hardware móvil real registrando temperatura externa y consumo de batería con herramientas del dispositivo. Nunca extrapolar resultados entre dispositivos.

## Evidencia disponible ahora

No hay muestras: el entorno auditado al 2026-12-02 no dispone de Godot 4.7.2, Android SDK, Java, Gradle ni dispositivos conectados. Por eso no se selecciona definitivamente un renderer ni se publican cifras.

## Criterio de decisión

Elegir la configuración que entregue mejor frame pacing sostenido (p95/p99 más bajos y estables), menor calentamiento y mayor compatibilidad de hardware sin perder legibilidad artística. Documentar la elección final en `docs/DECISIONS.md` y `docs/TECHNICAL_ARCHITECTURE.md`.
