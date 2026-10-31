# Paleta de Colores del Sistema

Tema global: **Everforest Dark Hard** (fondo `hard`, modo `dark`).

Fuente oficial de la paleta:
[sainnhe/everforest → palette.md](https://github.com/sainnhe/everforest/blob/master/palette.md)

Si un color no está en esta tabla, no se usa. Si necesitás un color nuevo,
sale de esta paleta o no entra.

---

## Paleta oficial (Dark Hard)

### Fondos

| Token     | Hex       | Rol                                    |
|-----------|-----------|----------------------------------------|
| `bg_dim`  | `#1E2326` | Texto sobre acentos, sombras (picom)   |
| `bg0`     | `#272E33` | Fondo base (ventanas, barra)           |
| `bg1`     | `#2E383C` | Superficie elevada (paneles, inputs)   |
| `bg2`     | `#374145` | Alternancia / hover sutil              |
| `bg3`     | `#414B50` | Separadores, elementos vacíos          |
| `bg4`     | `#495156` | —                                      |
| `bg5`     | `#4F5B58` | —                                      |

### Fondos de color

| Token       | Hex       | Uso                          |
|-------------|-----------|------------------------------|
| `bg_red`    | `#493B40` | Fondo de estados de error    |
| `bg_yellow` | `#45443C` | Fondo de advertencias        |
| `bg_green`  | `#3C4841` | Fondo de estados positivos   |
| `bg_blue`   | `#384B55` | Fondo informativo            |
| `bg_purple` | `#463F48` | —                            |
| `bg_visual` | `#4C3743` | Selección de texto           |

### Frentes

| Token   | Hex       | Rol                                    |
|---------|-----------|----------------------------------------|
| `fg`    | `#D3C6AA` | Texto principal                        |
| `grey0` | `#7A8478` | Texto deshabilitado / placeholder      |
| `grey1` | `#859289` | Texto secundario / bordes UI           |
| `grey2` | `#9DA9A0` | Texto terciario                        |

### Acentos

| Token    | Hex       | Rol semántico en el sistema            |
|----------|-----------|----------------------------------------|
| `red`    | `#E67E80` | Urgente / destructivo                  |
| `orange` | `#E69875` | Advertencia media                      |
| `yellow` | `#DBBC7F` | Advertencia leve                       |
| `green`  | `#A7C080` | **Selección de menú** (`statusline1`)  |
| `aqua`   | `#83C092` | **Acento estructural** (foco, bordes)  |
| `blue`   | `#7FBBB3` | Informativo                            |
| `purple` | `#D699B6` | Reservado                              |

---

## Sistema semántico

Un solo acento por superficie. Los acentos tienen significado fijo:

- **`aqua`** → estructura y foco: borde de ventana enfocada (i3), borde de
  ventanas rofi, indicador de volumen.
- **`green`** → selección: elemento seleccionado en listas rofi, workspace
  activo en polybar, batería cargando.
- **`red`** → urgencia y acciones destructivas: apagar, mute, batería baja,
  ventana urgente.

Reglas de aplicación:

0. Convención de nombres unificada con Rofi (`warm-minimal.rasi`): cada app
   define una sola capa de variables con nombres de rol (`accent`, `select`,
   `urgent`, `bg`, `bg-alt`...), cada una documentada con su token oficial
   entre paréntesis. El cuerpo nunca usa hex crudos ni expone tokens sin uso.
1. Texto sobre cualquier acento = `bg_dim` (nunca blanco ni `fg`).
2. Sin negro puro: las sombras se tiñen con `bg_dim` (picom `shadow-color`).
3. Esquinas rectas en todo el sistema (radio 0 en rofi, `border pixel` en i3).
4. Estados de fondo usan los fondos de color (`bg_red`, `bg_yellow`, ...),
   no el acento saturado.
5. Texto deshabilitado = `grey0`, secundario = `grey1`. Nunca bajar opacidad
   del texto para jerarquía.

---

## Mapa por aplicación

| App                  | Archivo                                          | Tokens                              |
|----------------------|--------------------------------------------------|-------------------------------------|
| i3                   | `src/i3/.config/i3/config` (bloque EVERFOREST)   | convencion semantica rofi: `$bg` `$bg-alt` `$bg-dim` `$fg` `$grey0` `$grey1` `$accent`(aqua) `$urgent`(red) |
| Polybar              | `src/polybar/.config/polybar/config.ini` `[colors]` | convencion rofi: `bg` `bg-alt` `bg-active` `bg-dim`, `fg`, `grey0-2`, `accent`(aqua) `select`(green) `warn`(orange) `soft-warn`(yellow) `urgent`(red) |
| Rofi (launcher)      | `src/rofi/.config/rofi/themes/warm-minimal.rasi` | `accent`=aqua, `select`=green       |
| Rofi (powermenu)     | `src/rofi/.config/rofi/themes/powermenu.rasi`    | `accent`=aqua, `select`=green       |
| Kitty                | `src/kitty/.config/kitty/current-theme.conf`     | mapeo oficial ANSI + UI (ver abajo) |
| Picom                | `src/picom/.config/picom/picom.conf`             | `shadow-color` = `bg_dim`           |

### i3 — estados de ventana

| Estado            | Borde   | Fondo  | Texto   |
|-------------------|---------|--------|---------|
| focused           | `aqua`  | `bg0`  | `fg`    |
| focused_inactive  | `bg1`   | `bg1`  | `fg`    |
| unfocused         | `bg1`   | `bg1`  | `grey1` |
| urgent            | `red`   | `red`  | `bg-dim`|

### Polybar — alternancia de módulos

Los módulos alternan fondo `bg0` / `bg1` (izquierda a derecha:
`bg0 → bg1 → bg1 → bg0 → bg1 → bg-red`). Estados:
workspace activo = `aqua` + texto `bg-dim`; urgente = `red`;
mute/batería baja = texto `red` sobre `bg-red`.

### Rofi

- Launcher (`warm-minimal`): selección de teclado = `green`; entrada activa
  (ventana enfocada) = `aqua`; urgente = `red`; filas alternan `bg1`/`bg2`.
- Powermenu: chip de uptime y selección = `green`; botón apagar = `red`;
  borde de ventana = `aqua`.

### Kitty

Mapeado desde la fuente oficial (`colors/everforest.vim`, sección
`Terminal:`, variante hard/dark). Cero colores fuera de paleta.

| Elemento               | Color                          | Origen oficial                  |
|------------------------|--------------------------------|---------------------------------|
| Selección              | `fg` sobre `bg_visual`         | grupo `Visual`                  |
| Borde activo           | `aqua`                         | semántica del sistema (foco)    |
| Borde inactivo         | `bg5`                          | `VertSplit`                     |
| Borde de bell          | `orange`                       | `WarningMsg`                    |
| Tab activa             | `bg0` sobre `green`            | `TabLineSel` = `statusline1`    |
| Tab inactiva           | `grey2` sobre `bg3`            | `TabLine`                       |
| Barra de tabs          | `bg1`                          | `TabLineFill`                   |
| Cursor                 | `fg` sobre `bg1`               | —                               |
| URLs                   | `blue`                         | `TSURI`                         |

Colores ANSI (idénticos a `g:terminal_color_*` del oficial):

| Slot              | Token    |
|-------------------|----------|
| `color0`/`color8` | `bg3`    |
| `color1`/`color9` | `red`    |
| `color2`/`color10`| `green`  |
| `color3`/`color11`| `yellow` |
| `color4`/`color12`| `blue`   |
| `color5`/`color13`| `purple` |
| `color6`/`color14`| `aqua`   |
| `color7`/`color15`| `fg`     |

---

## Cómo cambiar un color

1. Editá el token en la app (ver mapa de arriba). Los nombres coinciden con
   la paleta oficial a propósito.
2. Los cambios se aplican al instante porque todo el sistema son symlinks
   de GNU Stow a este repo:
   - i3: `i3-msg reload`
   - polybar: `~/.config/polybar/launch.sh`
   - rofi: automático (lee el tema en cada ejecución)
   - kitty: `ctrl+shift+f5` o reabrir
3. Actualizá este archivo si cambia el rol semántico de un color.
