# Paleta de Colores del Sistema

Tema global: **Tokyo Night (Night)** (variante oscura `night`).

Fuentes oficiales de la paleta:
- [folke/tokyonight.nvim → tokyonight_night.lua](https://github.com/folke/tokyonight.nvim/blob/main/extras/lua/tokyonight_night.lua)
- [enkia/tokyo-night-vscode-theme](https://github.com/enkia/tokyo-night-vscode-theme)

Si un color no está en esta tabla, no se usa. Si necesitás un color nuevo,
sale de esta paleta o no entra.

---

## Paleta oficial (Tokyo Night — Core + Extended UI)

### Fondos

| Token             | Hex       | Rol                                          |
|-------------------|-----------|----------------------------------------------|
| `Terminal Black`  | `#15161e` | Texto sobre acentos, sombras (picom), cierre |
| `Background`      | `#1a1b26` | Fondo base (ventanas, barra, terminal)       |
| `Status/Sidebar`  | `#1f2335` | Superficie intermedia (filas rofi, estados)  |
| `Line Highlight`  | `#292e42` | Superficie elevada (paneles, inputs, bordes) |
| `Selection`       | `#283457` | Selección de texto, modos i3                 |
| `Border / Subtle` | `#3b4261` | Separadores, barra vacía                     |

### Frentes

| Token            | Hex       | Rol                                    |
|------------------|-----------|----------------------------------------|
| `Foreground`     | `#c0caf5` | Texto principal / cursor               |
| `Terminal White` | `#a9b1d6` | Texto secundario (`unfocused`)         |
| `Git Modified`   | `#6183bb` | Nivel intermedio UI (señal Wi-Fi)      |
| `Comment`        | `#565f89` | Texto deshabilitado / placeholder      |

### Acentos y estados

| Token              | Hex       | Rol semántico en el sistema                    |
|--------------------|-----------|------------------------------------------------|
| `Terminal Blue`    | `#7aa2f7` | **Acento estructural** (foco, bordes, volumen) |
| `Terminal Magenta` | `#bb9af7` | **Selección de menú** / modos                  |
| `Terminal Cyan`    | `#7dcfff` | Resaltado / indicador volumen / carga          |
| `Info`             | `#0db9d7` | Nivel alto / informativo                       |
| `Terminal Red`     | `#f7768e` | Urgente / destructivo                          |
| `Error`            | `#db4b4b` | Error crítico                                  |
| `Warning`          | `#e0af68` | Advertencia (terminal/sintaxis)                |
| `Terminal Green`   | `#9ece6a` | Verde ANSI (terminal/sintaxis)                 |
| `Git Added`        | `#449dab` | Diff agregado                                  |
| `Git Deleted`      | `#914c54` | Diff eliminado                                 |

---

## Sistema semántico

Un solo acento por superficie. Los acentos de UI siguen la identidad fría de Tokyo Night:

- **`Terminal Blue` (`#7aa2f7`)** → estructura y foco: borde de ventana enfocada (i3, kitty),
  borde de ventanas rofi, prompt de powermenu, workspace activo y relleno de volumen en polybar.
- **`Terminal Magenta` (`#bb9af7`)** → selección: elemento seleccionado en rofi (`warm-minimal`
  y `powermenu`), modos de i3 en polybar.
- **`Terminal Cyan` (`#7dcfff`)** → resaltado e indicador: puntero de volumen y batería cargando en polybar.
- **`Terminal Red` (`#f7768e`)** → urgencia y acciones destructivas: icono apagar, mute, batería baja,
  ventana urgente.

Reglas de aplicación:

0. Convención de nombres unificada: cada app define una sola capa de variables
   con nombres de rol (`accent`, `select`, `urgent`, `bg`, `bg-alt`, `bg-dim`...),
   documentadas con su token oficial. El cuerpo nunca usa hex crudos ni expone
   tokens sin uso.
1. Texto sobre cualquier acento = `#15161e` (`Terminal Black`, nunca blanco ni `fg`).
2. Sin negro puro: las sombras se tiñen con `#15161e` (picom `shadow-color`).
3. Esquinas rectas en todo el sistema (radio 0 en rofi, `border pixel` en i3).
4. Estados de fondo usan superficies frías (`#15161e`, `#1f2335`, `#283457`),
   sin fondos cálidos/marrones ni verdes/amarillos en la UI.
5. Texto deshabilitado = `#565f89` (`Comment`), secundario = `#a9b1d6` (`Terminal White`).

---

## Mapa por aplicación

| App                  | Archivo                                            | Tokens |
|----------------------|----------------------------------------------------|--------|
| i3                   | `src/.config/i3/config` (bloque TOKYO NIGHT)       | `$bg`(`#1a1b26`) `$bg-alt`(`#292e42`) `$bg-dim`(`#15161e`) `$fg`(`#c0caf5`) `$comment`(`#565f89`) `$fg-dim`(`#a9b1d6`) `$accent`(`#7aa2f7`) `$urgent`(`#f7768e`) |
| Polybar              | `src/.config/polybar/config.ini` `[colors]`        | `bg`(`#1a1b26`) `bg-alt`(`#292e42`) `bg-active`(`#3b4261`) `bg-dim`(`#15161e`) `bg-visual`(`#283457`) `bg-red`(`#1f2335`), `fg`/`grey0-2`, `accent`/`select`/`cyan`/`teal`(`#0db9d7`)/`urgent` |
| Rofi (launcher)      | `src/.config/rofi/themes/warm-minimal.rasi`        | `bg`(`#1a1b26`) `bg-alt`(`#1f2335`) `bg2`(`#292e42`) `accent`(`#7aa2f7`) `select`(`#bb9af7`) `urgent`(`#f7768e`) |
| Rofi (powermenu)     | `src/.config/rofi/themes/powermenu.rasi`           | `bg`(`#1a1b26`) `bg-alt`(`#292e42`) `accent`(`#7aa2f7`) `select`(`#bb9af7`) `urgent`(`#f7768e`) |
| Kitty                | `src/.config/kitty/current-theme.conf`             | upstream oficial `tokyonight_night.conf` |
| Picom                | `src/.config/picom/picom.conf`                     | `shadow-color` = `#15161e` |

---

## Cómo aplicar cambios

- i3: `i3-msg reload`
- polybar: `~/.config/polybar/launch.sh`
- rofi: automático (lee el tema en cada ejecución)
- picom: `i3-msg restart`
- kitty: `ctrl+shift+f5` o reabrir
