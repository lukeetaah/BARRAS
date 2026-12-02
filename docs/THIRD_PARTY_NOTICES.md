# BARRAS — Third-Party Notices (`THIRD_PARTY_NOTICES.md`)

## Estado Actual de Dependencias y Assets

Al **2026-12-02**, el proyecto **BARRAS** no incluye ni distribuye assets externos, plugins de terceros, SDKs publicitarios, librerías de red ni paquetes descargados:

- **Geometría y escenarios:** 100% procedural en GDScript (`BoxMesh`, `CylinderMesh`, `CapsuleMesh`).
- **Materiales y UI:** `StandardMaterial3D` y estilos `StyleBoxFlat` generados en código sin texturas externas.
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
| *(Ninguno incorporado actualmente)* | — | — | — | — | — |
