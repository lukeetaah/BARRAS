# BARRAS

**BARRAS** es un beat 'em up 3D top-down y thriller psicológico urbano argentino, offline-first, diseñado nativamente para Android (controles táctiles de dos pulgares, zonas seguras, perfiles térmicos) y Windows (teclado, mouse, gamepad) sobre una única arquitectura compartida en Godot 4.7.2 y GDScript tipado.

## Documentación del Comité

- [AGENTS.md](AGENTS.md) — Reglas permanentes de alcance, seguridad y calidad.
- [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) — Premisa (*La Última Llamada*, Buenos Aires 2005), combate, rutas, y las 8 barras ficticias (35 pts).
- [docs/ART_BIBLE.md](docs/ART_BIBLE.md) — Paleta BARRAS, presupuesto visual mobile-first y audio procedural.
- [docs/PLAYER_PSYCHOLOGY.md](docs/PLAYER_PSYCHOLOGY.md) — `PLAYER_SIGNATURE`, `CITY_MEMORY` y ética no manipulativa.
- [docs/MOBILE_PERFORMANCE.md](docs/MOBILE_PERFORMANCE.md) — Perfiles `ECO`/`BALANCEADO`/`ALTO`, multitouch y protocolo térmico.
- [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md) — Módulos, guardado atómico y arquitectura compartida.
- [docs/DECISIONS.md](docs/DECISIONS.md) — Registro de decisiones y adjudicaciones ante QA hostil.
- [docs/AUDIT_LOG.md](docs/AUDIT_LOG.md) & [docs/QA_CHECKLIST.md](docs/QA_CHECKLIST.md) — Auditoría y checklist de verificación.
- [docs/BENCHMARK_PROTOCOL.md](docs/BENCHMARK_PROTOCOL.md) & [docs/VALIDATION_REPORT.md](docs/VALIDATION_REPORT.md) — Benchmark Mobile vs Compatibility y evidencia verificable.
- [docs/PLAYTEST_LOG.md](docs/PLAYTEST_LOG.md) & [docs/THIRD_PARTY_NOTICES.md](docs/THIRD_PARTY_NOTICES.md) — Sesiones reales y licencias (cero dependencias externas).

## Estado Verificable

- **Motor objetivo:** Godot 4.7.2 estable (`gl_compatibility` provisional en `project.godot` hasta validar benchmark).
- **Bloqueadores de entorno:** Godot 4.7.2, Java/JDK, Android SDK/`adb`, Gradle y export templates no están instalados en este host, por lo que no se ejecutó el runtime, el benchmark ni los exports nativos.
- **Alcance honesto:** La base provee la fundación modular del vertical slice (menú, entrada unificada, cámara con oclusión, combate completo, Director de Combate, aliado, 2 zonas conectadas, `PLAYER_SIGNATURE`, `CITY_MEMORY`, guardado atómico, audio procedural y benchmark corregido). El vertical slice completo de 10–15 minutos y los exports firmados quedan sujetos a validación con el motor y hardware disponibles.
