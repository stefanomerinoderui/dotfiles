# Barra de Quickshell

Port de `waybar/.config/waybar` (mismos módulos, orden y colores).

## Uso

```sh
stow quickshell        # desde ~/dotfiles
qs                     # arranca la barra
```

Probar sin enlazar: `qs -p ~/dotfiles/quickshell/.config/quickshell`.

Como servicio (`systemd-user/.config/systemd/user/quickshell.service`, entra en conflicto con waybar):

```sh
stow --no-folding systemd-user
systemctl --user daemon-reload
systemctl --user disable --now waybar.service
systemctl --user enable --now quickshell.service
```

## Bandeja del sistema

Los íconos quedan ocultos en el menú desplegable (gota con una flecha, que cuelga de la bandeja y abre un panel con la misma
forma al pasarle el mouse por encima). Clic derecho sobre un
ícono y «Fijar» para verlo siempre. Los fijados se guardan en
`tray.json`, dentro del directorio de estado de Quickshell.

## Conectividad

Clic en el indicador de red: panel estilo ajustes rápidos de Android. Cada botón
enciende o apaga; la flecha (o clic derecho) abre su submenú para conectar,
desconectar, olvidar y editar. El de Wi-Fi tiene además un botón para volver a
buscar redes, y la contraseña se puede mostrar. Para emparejar se abre `blueman-manager`.

## Reproductores

La píldora muestra arriba el avance de la pista.
Clic en la píldora: pausa. Clic derecho: panel con todos los reproductores, cada
uno con carátula, controles, línea de tiempo y volumen (el del audio de la app).

El panel pone primero lo que suena y, dentro de cada grupo, lo último que cambió.
La tarjeta de lo que suena tiene de fondo manchas de color en movimiento (con los
colores de la carátula) y un ecualizador decorativo.

Un navegador publica un solo reproductor: las demás pestañas que suenan aparecen
como tarjetas con volumen solamente (y en la píldora si son lo único que suena). Si la app retira la duración, se recuerda la
última y la posición se estima.

## Animaciones

Los menús aparecen bajando desde la barra, y los botones, interruptores,
workspaces (incluso al aparecer y desaparecer) y la gota de la bandeja hacen
transiciones. Las duraciones están en
`services/Theme.qml` (`animFast`, `animNormal`).

## Estructura

- `shell.qml`, `Bar.qml`: una barra por cada salida configurada.
- `services/`: tema, opciones (`Settings.qml`) y estado compartido.
- `components/`: piezas visuales reutilizables.
- `modules/`: un módulo de la barra por archivo.

## Diferencias con Waybar

- El reloj usa la zona horaria del sistema (sin `tz_up`/`tz_down`).
- La temperatura se busca por nombre de sensor (`coretemp`), no por índice `hwmonN`.
- Ocultar/mostrar: `qs ipc call bar toggle` en lugar de `pkill -SIGUSR1 waybar`.
- Recargar no hace falta: Quickshell recarga solo al guardar un archivo.
