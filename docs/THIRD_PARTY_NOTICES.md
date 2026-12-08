# BARRAS — Third-Party Notices (`THIRD_PARTY_NOTICES.md`)

## Estado Actual de Dependencias y Assets

Al **2026-12-08**, BARRAS sigue sin incluir SDKs publicitarios, telemetría, cuentas, plugins ni servicios de red en tiempo de ejecución. El paquete Web incluye un mapa vectorial recortado y simplificado de Barracas, con atribución en Créditos y datos de licencia aquí:

- **Geometría y escenarios:** procedural en GDScript, más la geometría local documentada debajo.
- **Materiales y UI:** `StandardMaterial3D` y estilos `StyleBoxFlat` generados en código.
- **Audio:** Síntesis PCM16 en memoria RAM mediante GDScript (`AudioStreamWAV`).
- **Motor:** Godot Engine 4.x (licencia MIT; distribuido externamente por el usuario al compilar/exportar).

## Protocolo Obligatorio Antes de Incorporar Recursos Futuros

Antes de agregar cualquier modelo, textura, fuente o sonido de Kenney, Quaternius, Poly Haven, colecciones CC0 o repositorios abiertos:

1. Verificar URL exacta de origen y fecha de descarga.
2. Verificar licencia específica del recurso (no asumir que código y arte en un mismo repositorio comparten licencia).
3. Confirmar compatibilidad comercial offline sin atribución conflictiva o cumplimiento exacto de `CC-BY` / `MIT` / `CC0`.
4. Registrar en la tabla inferior el archivo, origen, licencia, derechos comerciales, atribución requerida y modificaciones realizadas.

| Recurso / Archivo | Fuente | Licencia | Uso Comercial | Atribución | Modificaciones |
|---|---|---|---|---|---|
| Mapa vectorial de Barracas (`data/maps/barracas_station.json`) | [Buenos Aires Data — Calles](https://data.buenosaires.gob.ar/dataset/juqdkmgo-30), recurso `Callejero (GeoJson)`; metadatos y archivo consultados el 2026-12-08 | [CC-BY-2.5-AR](https://creativecommons.org/licenses/by/2.5/ar/) para las calles | Permitido con atribución conforme a la licencia | `Calles: BA Data / Buenos Aires Ciudad, CC-BY-2.5-AR`, con enlace al dataset en Créditos y este aviso | 34 geometrías de calles de Barracas recortadas y simplificadas para el entorno de Estación Hipólito Yrigoyen, convertidas a malla 3D local. No se sirven tiles. |
| Mapa vectorial de Barracas (`data/maps/barracas_station.json`) | [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), extracto API `https://api.openstreetmap.org/api/0.6/map`, consultado el 2026-12-08 | [Open Database License 1.0 (ODbL)](https://opendatacommons.org/licenses/odbl/1-0/) para huellas de edificios y ferrocarril | Permitido bajo ODbL y sus condiciones de atribución y share-alike | `© OpenStreetMap contributors — ODbL 1.0`, con enlace al aviso OSM en Créditos y este aviso | Ocho huellas de edificios y geometría ferroviaria recortadas/simplificadas, reproyectadas y renderizadas como malla local; sin consultas de red en el juego. El JSON distribuido conserva la atribución y las licencias de ambas capas. |
