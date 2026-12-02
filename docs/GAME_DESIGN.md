# BARRAS — Game Design Document (Vertical Slice Foundation)

## 1. Identidad y Premisa Narrativa ("Noche de Suspensión")

- **Género:** Beat 'em up 3D top-down / Acción urbana / Thriller psicológico.
- **Idioma:** Español argentino (rioplatense natural, sobrio y cotidiano).
- **Protagonista:** **Nico "Tano" Verón**, ex juvenil de club de barrio convertido en sereno nocturno del **Club Social El Relámpago**.
- **Incidente disparador:** A las 23:25, durante una fecha nocturna caliente, el partido se suspende en el minuto 74 tras un corte eléctrico sospechoso y una gresca en el bajo vías. Al volver la luz de emergencia, falta el manojo de llaves de servicio de Nico y la caja de recaudación del portón norte aparece forzada.
- **Evidencia central:** **El Tubo de la Planilla 74** — un cilindro de aluminio abollado con la planilla sellada y el ticket térmico del molinete, tirado junto a la caja de térmicas del pasaje. El sello horario demuestra que cambiaron el candado del portón *antes* del apagón.
- **Testigos poco confiables (Vertical Slice):**
  1. **El Turco Maidana** (bufetero del club): culpa al transformador municipal para ocultar que destrabó la persiana lateral para un flete fuera de libro.
  2. **Mili Pereyra** (fotógrafa barrial): jura haber visto una campera azul petróleo arrojar el tubo junto a las vías, pero su flash falló y confunde la voz salvo que Nico la calme sin acorralarla.
  3. **Cacho "Rengo" Benítez** (cuidacoches): cambia la cantidad de gente que vio ("tres... no, cinco de verde") para no nombrar a la cuadrilla que le paga la esquina.

## 2. Espacio del Vertical Slice

Dos zonas conectadas sin pantallas de carga:

1. **Zona A — Pasaje del Andén (`x: -12..+12, z: -10..+8`):**
   - Muro escalonado del terraplén ferroviario al norte con 3 nichos oscuros para ocultamiento.
   - Quiosco de chapa al sur con tubo fluorescente verde deslavado y **Caja de Térmicas** interactuable (`E` / `APAGAR`) que apaga las luces de la cuadra.
   - Cortina metálica floja interactuable (`E` / `GOLPEAR REJA`) como señuelo acústico.
   - Evidencia **Planilla 74** sobre cajones junto a la alcantarilla.
   - Dos salidas hacia Zona B: **Portón de Rejas** (enfrentamiento / llaves) y **Postigo del Andén** (cruce lateral por sigilo o destrabe).
2. **Zona B — Patio Lateral del Club Social El Relámpago (`x: +12..+28, z: -8..+8`):**
   - Canchita de cemento marcada, alero de chapa, boletería donde espera **Mili Pereyra** y un aliado opcional (**Rama**, utilero del club) que asiste si la situación escala o se lo llama.
   - **Salida de Emergencia** (luz rojo señal) para cerrar la secuencia tras resolver el encuentro o escapar con la evidencia.

## 3. Enfoques de Misión (Múltiples Rutas)

1. **Sigilo y Rastrillaje (0 KOs):** Cortar la térmica del quiosco, moverse por los nichos oscuros del muro fuera de los conos visuales de patrulla, recoger el *Tubo de la Planilla 74*, destrabar el *Postigo del Andén* y alcanzar la salida del patio.
2. **Apriete y Careo (Combate / Interrogatorio):** Quebrar la postura del campana o forzarlo a arrodillarse, usar `interact` (`E` / `APRETAR`) para interrogarlo, obtener información del candado y abrir paso por el *Portón de Rejas*.
3. **Distracción de Esquina (Híbrido):** Golpear o accionar la persiana floja para atraer a la patrulla hacia el charco de luz ámbar y cruzar por detrás o dividir al grupo.

Huir hacia zonas seguras o alcanzar una salida válida es siempre una decisión táctica legítima, nunca una derrota automática.

## 4. Sistema de Combate y Movimiento

### Movimiento y Estamina
- **Caminar / Correr:** `4.2 m/s` base con giro suavizado hacia el vector de entrada.
- **Sprint (`Shift` / botón `CORRER` o empuje sostenido del joystick > 88%):** `6.2 m/s`, consume `18/s` de aguante (`0..100`). Regenera `24/s` tras `0.75s` sin gasto; si llega a `0`, entra en fatiga breve hasta recuperar `20` puntos (nunca bloquea caminar ni escapar).
- **Esquive (`Espacio` / `ESQUIVE`):** `22` de aguante, impulso direccional hacia el movimiento o frente (`+basis.z`), `0.36s` totales con ventana de invulnerabilidad (`0.04s–0.24s`).

### Frame Data Base (referencia 60 Hz)

| Ataque | Startup | Activo | Recovery | Daño | Alcance | Semi-ángulo | Hit-stop | Empuje | Notas |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `light_1` | 0.08s | 0.10s | 0.16s | 10 | 1.85m | 65° | 0.040s | 2.6 | Encadena a `light_2` / `heavy_1` |
| `light_2` | 0.08s | 0.10s | 0.18s | 12 | 1.90m | 65° | 0.045s | 3.0 | Encadena a `light_3` / `heavy_1` |
| `light_3` | 0.11s | 0.12s | 0.26s | 18 | 2.10m | 70° | 0.070s | 6.5 | Derriba / quiebra postura |
| `heavy_1` | 0.22s | 0.14s | 0.34s | 24 | 2.25m | 55° | 0.085s | 9.0 | Rompe guardia; aturde |
| `counter` | 0.06s | 0.12s | 0.22s | 28 | 2.20m | 75° | 0.095s | 8.5 | Tras parry (`0.18s`) |
| `throw` | 0.12s | 0.16s | 0.24s | 14 | 1.45m | 60° | 0.060s | 10.5 | Sobre rival aturdido; choque contra pared/prop añade +14 |

### Bloqueo, Contraataque, Proyección y Director de Combate
- **Bloqueo (`L` / `Mouse Derecho` / botón `CUBRIR`):** Reduce movimiento a `55%`, mitiga `75%` del daño frontal a cambio de aguante (`14`). Bloquear dentro de los `0.18s` previos al impacto dispara **Parry** (`0` daño, `+15` aguante, aturde al atacante `1.0s` y habilita `counter`).
- **Director de Combate:** Limita los atacantes simultáneos (máximo `2` tokens activos), asigna anillos interno/externo y coordina estados de IA: `IDLE`, `OBSERVE`, `APPROACH`, `CIRCLE`, `FLANK`, `WINDUP`, `ATTACK`, `RECOVER`, `DEFEND`, `RETREAT`, `STUNNED`, `SURRENDERED`, `DEFEATED`.
- **Asistencia de Aliado:** **Rama** sigue a Nico con formación holgada, cubre la espalda cuando hay flanqueadores en `WINDUP` y respeta el límite de combate para no robarle agencia al jugador.

## 5. Ocho Facciones Ficticias (Presupuesto Inicial Exacto = 35 Puntos)

Escala `1..10` en **Impacto / Agilidad / Resistencia / Técnica / Cohesión** (suma = `35`):

| Facción | Territorio | Acento Visual | Imp | Agi | Res | Téc | Coh | Total |
|---|---|---|---:|---:|---:|---:|---:|---:|
| **Los del Andén** | Pasaje ferroviario y bajo vías | Ámbar sodio `#D9822B` + cemento `#3E4A4D` | 6 | 9 | 6 | 8 | 6 | **35** |
| **La Guardia del Relámpago** *(Jugable)* | Club Social El Relámpago | Azul petróleo `#143642` + hueso `#E8DFCA` | 8 | 5 | 9 | 6 | 7 | **35** |
| **Talleres del Sur** | Galpones mecánicos Av. Pavón | Rojo señal `#C93B2B` + negro `#1A1D1F` | 10 | 4 | 9 | 7 | 5 | **35** |
| **Los de la Usina** | Subestación eléctrica y zanjas | Verde fluorescente `#6B9E78` + negro `#111518` | 5 | 8 | 5 | 10 | 7 | **35** |
| **Barra del Puente** | Bajada del viaducto y corralón | Rojo oscuro `#B8332A` + hormigón `#5C6468` | 9 | 5 | 7 | 5 | 9 | **35** |
| **Los Nocturnos de la Feria** | Playón del mercado | Ámbar gastado `#E09F3E` + petróleo `#223843` | 5 | 10 | 5 | 7 | 8 | **35** |
| **Consorcio de la Ribera** | Depósitos portuarios | Petróleo profundo `#0E2430` + verde `#7D9B76` | 7 | 6 | 7 | 9 | 6 | **35** |
| **Los Sin Camiseta** | Monoblocks y canchita | Gris hormigón `#788082` + rojo `#D1493B` | 6 | 7 | 8 | 4 | 10 | **35** |

En el vertical slice activo participan **La Guardia del Relámpago** (jugador + aliado) frente a dos arquetipos rivales diferenciados: **Puntero de Andén** (rápido, bajo aplomo, inspirado en *Los del Andén*) y **Choque de Usina / Guardia** (resistente, pesado, obliga a romper guardia, contragolpear o proyectar contra la pared).
