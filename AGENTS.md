# BARRAS — instrucciones locales

## Alcance

Este checkout contiene únicamente BARRAS. No modificar, importar ni mezclar archivos de LABURANTE u otros proyectos.

## Reglas de trabajo

- Mantener el proyecto 100% offline y sin telemetría, cuentas, SDK publicitarios, analytics ni servicios de red.
- Usar Godot 4.7.2 estable cuando esté instalado y GDScript estricto y tipado en todo código nuevo o modificado.
- Compartir una única arquitectura de gameplay entre Android y Windows; separar entrada (`InputRouter`), interfaz táctil/desktop, cámara/oclusión y perfiles de rendimiento (`PerformanceProfile`).
- No instanciar materiales, `StyleBox` ni recursos por frame; cachear materiales por estado o compartirlos por familia visual.
- No sacrificar jamás precisión de colisiones, tasa de respuesta de entrada ni balance de combate al degradar calidad gráfica.
- Inspeccionar antes de modificar y preservar los archivos existentes.
- No afirmar que un renderer, export, estabilidad térmica o medición de rendimiento fue validado sin evidencia reproducible en hardware/motor real.
- Ejecutar primero las verificaciones documentadas en `docs/QA_CHECKLIST.md`.
- No usar comandos destructivos, reset, merge, push, publicación ni despliegue sin autorización explícita del usuario.

## Gobernanza del comité y documentación

- Toda decisión arquitectónica o desacuerdo con QA se registra en `docs/DECISIONS.md`.
- Todo hallazgo de auditoría P0/P1/P2/P3 y su estado se registra en `docs/AUDIT_LOG.md`.
- Toda licencia externa futura debe verificarse y registrarse en `docs/THIRD_PARTY_NOTICES.md` antes de integrarse.

## Criterio de integración

Cada hito debe dejar el proyecto en un estado legible y ejecutable cuando Godot 4.7.2 esté disponible. Los sistemas esenciales funcionan sin assets externos mediante geometría procedural y audio sintetizado en memoria para que la validación técnica no dependa de descargas.

## Dirección vigente del producto

La escena principal de esta reconversión es un vertical slice de fútbol 5 contra 5. La pelota, el control, los goles y la lectura del partido tienen prioridad sobre el beat 'em up heredado. La capa `scripts/football/` debe mantenerse modular, tipada y separada de los sistemas antiguos. El preset Web es un destino de exportación adicional; la restricción offline continúa vigente y no autoriza red, cuentas ni telemetría.
