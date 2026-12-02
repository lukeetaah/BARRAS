# BARRAS — Game Design Document (Vertical Slice Foundation)

## 1. Identidad y Premisa Narrativa ("La Noche del Trapo Robado")

- **Género:** Beat 'em up 3D top-down / Acción urbana / Thriller de barra argentina.
- **Idioma:** Español argentino (rioplatense vivo, callejero y directo).
- **Protagonista:** **Nico "El Tano"**, referente joven de *La Guardia del Relámpago*, acompañado por **Rama**.
- **Incidente disparador:** A las 00:15 hs, tras perder el clásico sobre la hora y un corte de luz en la salida, alguien golpea por la espalda al viejo **Tío Sosa** y vende el **Trapo Mayor ("EL RELÁMPAGO NO SE MANCHA")**. **El Carnicero Ríos** manda un audio acusando a Nico frente a toda la tribuna para quedarse con el mando.
- **Testigos y Actores Clave:**
  1. **Cacho "Rengo" Benítez** (cuidacoches de esquina): sabe dónde tiraron el bolso del Trapo y quién pagó el corte de luz.
  2. **Mili Pereyra** (boletería del club): grabó con su celular el momento en que el Carnicero Ríos entregó el bolso.
  3. **El Turco Maidana** (bufetero frente a la tribuna) y **El Carnicero Ríos** (mini-boss en el patio).
- **Cuatro Finales Jugables Desbloqueables:**
  1. **Final 1 — El Nuevo Capo de la Tribuna:** Recuperar el Trapo Mayor y tumbar al Carnicero Ríos mano a mano bajo las bengalas.
  2. **Final 2 — La Cama del Siglo:** Conseguir el video de Mili y exponer al Carnicero ante la tribuna sin regalar sangre.
  3. **Final 3 — Fantasma del Bajo:** Cortar la térmica, recuperar el Trapo con `0` KOs y desaparecer en la noche.
  4. **Final 4 — Traidor Quemado:** Caer en pelea o escapar sin pruebas ni Trapo.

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

## 4. Sistema de Combate y Movimiento (Estilo Contra × Street Fighter)

### Movimiento y Estamina
- **Caminar / Correr:** `6.2 m/s` base con giro inmediato hacia la entrada o hacia el puntero del mouse si hubo puntería reciente (`1.8s`).
- **Sprint (`Shift` / botón `CORRER` o empuje sostenido del joystick > 88%):** `8.8 m/s`.
- **Esquive (`Espacio` / `ESQUIVE`):** `14.0 m/s` con cancelación instantánea de recovery de ataque (`dodge-cancel`) y ventana de invulnerabilidad.
- **Mística / Súper (`R` / `AVALANCHA`):** barra `0..100` que se carga al conectar combos, hacer parry o desviar proyectiles; con `100` habilita `super_aoe` (4.60m, 360°, quiebre de guardia y juggle aéreo).

### Frame Data Base (referencia 60 Hz)

| Ataque | Startup | Activo | Recovery | Daño | Alcance | Semi-ángulo | Hit-stop | Empuje | Launch Y | Notas |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `light_1` | 0.04s | 0.08s | 0.10s | 11 | 2.05m | 72° | 0.045s | 3.0 | 0.0 | Encadena a `light_2` / `heavy_1` |
| `light_2` | 0.04s | 0.08s | 0.11s | 13 | 2.15m | 74° | 0.050s | 3.6 | 0.0 | Encadena a `launcher` |
| `launcher` | 0.07s | 0.12s | 0.18s | 22 | 2.30m | 75° | 0.090s | 3.4 | 7.4 | Rompe guardia; eleva al rival (juggle) |
| `heavy_1` | 0.13s | 0.12s | 0.22s | 26 | 2.40m | 65° | 0.095s | 9.5 | 3.6 | Rompe guardia; aturde y empuja |
| `counter` | 0.04s | 0.12s | 0.18s | 30 | 2.35m | 80° | 0.100s | 9.0 | 5.2 | Tras parry (`0.18s`) |
| `throw` | 0.10s | 0.15s | 0.20s | 15 | 1.60m | 65° | 0.065s | 11.5 | 2.0 | Sobre rival aturdido; choque contra pared/prop añade daño |
| `improvised` | 0.09s | 0.12s | 0.20s | 28 | 2.65m | 85° | 0.095s | 10.5 | 4.2 | Objeto de calle o desvío de proyectiles en arco |
| `ground_finisher` | 0.12s | 0.14s | 0.24s | 34 | 1.95m | 75° | 0.110s | 6.5 | 0.0 | Remate sobre rival caído |
| `super_aoe` | 0.06s | 0.14s | 0.24s | 42 | 4.60m | 180° | 0.135s | 11.0 | 8.0 | Súper `AVALANCHA` (`100` de Mística) |

### Bloqueo, Contraataque, Proyección y Director de Combate
- **Bloqueo (`L` / `Mouse Derecho` / botón `CUBRIR`):** Mitiga daño frontal y dentro de los `0.18s` previos al impacto dispara **Parry** (`0` daño, recarga aguante, aturde al atacante y habilita `counter`).
- **Director de Combate y Proyectiles:** Limita los atacantes simultáneos, dispara señales de combo y estado de jefe (`HUD` estilo Street Fighter) y coordina tres arquetipos rivales en escena: puntero cuerpo a cuerpo, tirador en arco (`BOTELLERO`) cuyos botellazos pueden devolverse con golpe/esquive, y choque pesado (`BRUISER` / mini-boss).
- **Asistencia de Aliado:** **Rama** sigue a Nico con formación holgada, cubre la espalda cuando hay flanqueadores en `WINDUP` y respeta el límite de combate para no robarle agencia al jugador.

## 5. Ocho Facciones Ficticias (Presupuesto Inicial Exacto = 35 Puntos)

Escala `1..10` en **Impacto / Agilidad / Resistencia / Técnica / Cohesión** (suma = `35`):

| Facción | Territorio | Acento Visual | Imp | Agi | Res | Téc | Coh | Total |
|---|---|---|---:|---:|---:|---:|---:|---:|
| **La Guardia del Relámpago** *(Jugable)* | Club Social El Relámpago | Verde petróleo `#0f766e` + ámbar `#f59e0b` | 8 | 5 | 9 | 6 | 7 | **35** |
| **Los Borrachos del Tablón Sur** | Pasaje del Tablón y bajo vías | Blanco hueso `#f4f4f5` + banda roja `#dc2626` | 6 | 9 | 6 | 8 | 6 | **35** |
| **La Doce del Docke** | Dársena sur y patio del clásico | Azul `#1d4ed8` + oro `#facc15` | 9 | 4 | 9 | 6 | 7 | **35** |
| **Talleres del Sur** | Galpones mecánicos Av. Pavón | Rojo señal `#c93b2b` + negro `#1a1d1f` | 10 | 4 | 9 | 7 | 5 | **35** |
| **Barra del Puente** | Bajada del viaducto y corralón | Rojo oscuro `#b8332a` + hormigón `#5c6468` | 9 | 5 | 7 | 5 | 9 | **35** |
| **Los Nocturnos de la Feria** | Playón del mercado | Ámbar gastado `#e09f3e` + petróleo `#223843` | 5 | 10 | 5 | 7 | 8 | **35** |
| **Consorcio de la Ribera** | Depósitos portuarios | Petróleo profundo `#0e2430` + verde `#7d9b76` | 7 | 6 | 7 | 9 | 6 | **35** |
| **Los Sin Camiseta** | Monoblocks y canchita | Gris hormigón `#788082` + rojo `#d1493b` | 6 | 7 | 8 | 4 | 10 | **35** |

En el vertical slice activo participan **La Guardia del Relámpago** (jugador + **Rama**) frente a patrullas referenciales de **Los Borrachos del Tablón Sur** (punteros ágiles y *Tirabengalas del Tablón* en arco) y fuerza de choque de **La Doce del Docke** junto a **El Carnicero Ríos** en el patio del club.
