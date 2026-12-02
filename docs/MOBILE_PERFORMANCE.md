# BARRAS — Mobile Performance, Thermal & Control Budget

## 1. Filosofía

El rendimiento es parte del diseño base. El objetivo es frame pacing estable, baja temperatura sostenida y mínimo consumo de batería sin degradar respuesta táctil ni precisión de combate.

## 2. Matriz Real de Perfiles (`PerformanceProfile`)

| Perfil | FPS Objetivo | Escala 3D (`scaling_3d_scale`) | Sombras Direccionales | Distancia Sombras | Partículas | Frecuencia IA Lejana |
|---|---:|---:|---|---:|---:|---:|
| **LOW / ECO** | 30 | `0.75` | Desactivadas (`shadow_enabled = false`) | N/A | `35%` | `0.32s` |
| **BALANCED** | 60 | `0.90` | 2 splits (`SHADOW_PARALLEL_2_SPLITS`) | `24 m` | `70%` | `0.20s` |
| **HIGH** | 60 (o techo desktop) | `1.00` | 4 splits (`SHADOW_PARALLEL_4_SPLITS`) | `34 m` | `100%` | `0.16s` |

- **Regla de no-regresión:** Ningún perfil altera `MOVE_SPEED`, alcances de golpe, ventanas de parry, daño, vida ni colisiones.
- **Medición de carga real:** La adaptación automática observa `Performance.get_monitor(Performance.TIME_PROCESS)` y `TIME_PHYSICS_PROCESS` (trabajo real de CPU/motor) en lugar de `delta`, porque `delta` incluye el tiempo de espera de `Engine.max_fps` (`33.3 ms` en `ECO`).
- **Histéresis:** Solo ajusta hacia abajo tras promedio sostenido (`>= 8 s` por encima del presupuesto del perfil) y nunca oscila cuadro a cuadro.

## 3. Controles Móviles de Primera Categoría (`MobileControls`)

- **Orientación:** Landscape por defecto.
- **Zonas seguras:** Todo el HUD y controles respetan `DisplayServer.get_display_safe_area()` para evitar recortes por notch, cámara frontal y gestos de sistema de Android.
- **Aspect ratio:** `window/stretch/aspect="expand"` para eliminar barras negras en pantallas `19.5:9`, `20:9` y `21:9`.
- **Multitouch real:**
  - `input_devices/pointing/emulate_mouse_from_touch=false` para impedir disparos duplicados en Android.
  - Seguimiento independiente por `touch.index` para joystick izquierdo y botones derechos (`PIÑA`, `PESADO`, `ESQUIVE`, `CUBRIR`, `CORRER`, `VER/APRETAR`).
  - Limpieza obligatoria de estados al recibir `touch.canceled`, `NOTIFICATION_APPLICATION_PAUSED` o pérdida de foco (`NOTIFICATION_APPLICATION_FOCUS_OUT`).
- **Personalización:** Tamaño/posición ajustable del joystick, zona muerta configurable, opacidad de botones, modo zurdo (`left_handed`), asistencia de puntería suave (`target_assist`) y auto-sprint opcional por empuje exterior del joystick.

## 4. Política Offline y Privacidad de Export Android

- No se solicitan permisos `android.permission.INTERNET`, `ACCESS_NETWORK_STATE`, ni SDKs de publicidad o analítica.
- La estabilidad térmica y consumo de batería no se declaran hasta completar al menos una corrida sostenida de **20 minutos** en hardware Android real (gama baja y media), registrando FPS, frame-time p95/p99, memoria estática y temperatura externa.
