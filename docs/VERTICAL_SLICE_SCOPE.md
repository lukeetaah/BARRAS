# Primer vertical slice — alcance controlado

## Lo que debe sentirse

Una noche pesada en el **Pasaje del Andén** y el **Patio Lateral del Club Social El Relámpago** tras un partido suspendido al minuto 74: Nico "Tano" Verón entra con el apagón recién ocurrido, lee el espacio sin tutoriales largos, decide si infiltrarse cortando la térmica o abrirse paso a las piñas junto a Rama, recupera el **Tubo de la Planilla 74**, confronta testimonios contradictorios y alcanza una salida válida.

## Hito actual (Fundación de Vertical Slice)

La base incluye los sistemas modulares completos en GDScript tipado para:
- Menú principal, pausa, ajustes gráficos/controles/remapeo y HUD responsivo con áreas seguras.
- Entrada unificada escritorio/gamepad/multitouch (`InputRouter` + `MobileControls`).
- Cámara 3D top-down oblicua con zoom y atenuación de oclusión.
- Combate completo (combos de 3 golpes, golpe pesado, bloqueo, parry/contraataque, esquiva direccional, proyección contra paredes/rivales, hit-stop y aguante/sprint).
- Director de Combate con tokens, 2 arquetipos rivales diferenciados + aliado **Rama**, estados de rendición e interrogatorio.
- Dos zonas conectadas (**Pasaje del Andén** y **Patio del Club**), testigos, pista central, corte de térmica, señuelo de persiana, `PLAYER_SIGNATURE`, `CITY_MEMORY`, `SaveSystem` atómico y audio procedural en memoria.

## Alcance honesto (Pendiente para declarar 10–15 min completos y validados)

- Ejecución real, depuración y smoke test en **Godot 4.7.2 estable** (no instalado en este host).
- Expansión de encuentros, diálogos y pulido de ritmo hasta cubrir una corrida completa cronometrada de 10–15 minutos.
- Pruebas multitouch físicas en Android, benchmark Mobile vs Compatibility y prueba térmica sostenida de 20 minutos.
- Generación y verificación en dispositivo/PC de exports nativos Android (APK) y Windows (EXE).
