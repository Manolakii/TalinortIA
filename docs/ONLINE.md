# Jugar online: cada uno en su compu

Desde el 2026-12-30. El modo en la misma pantalla sigue igual que siempre.

## Cómo se juega

**Sin Godot:** `TalinortIA_prueba.zip` (se arma con `tools/exportar.sh`). Se descomprime y se abre `TalinortIA.exe`. Todos tienen que tener el mismo .zip.

1. Todos necesitan **la misma versión del juego**. Si alguien tiene otra, la sala de espera avisa.
2. Uno entra a **Jugar online → Crear una partida**. Arriba aparece un código, por ejemplo `K7PQ2-9XMRT`. Con **C** se copia.
3. Los demás van a **Jugar online**, pegan el código y tocan **Unirse**. Si están en la misma casa, la partida aparece sola en la lista.
4. Cada uno elige personaje. Arranca el que creó la partida, cuando están todos listos.

El código es la dirección de internet del que crea la partida: pasalo solo a tus amigos.

**Si a alguien no le entra:** a los pocos segundos ve su propio código en la pantalla. Se lo pasa al que creó la partida, que lo copia y aprieta **V**. Con eso los dos routers dejan pasar.

**Si tampoco entra así**, hay dos salidas:
- El que crea la partida abre en su router el puerto **24850 UDP** hacia su compu.
- Todos instalan una red privada gratis (Radmin VPN o Tailscale) y usan la IP que les da ese programa en lugar del código.

La primera vez, Windows pregunta si deja pasar el programa por el firewall: hay que decir que sí.

## Qué cambia respecto de la misma pantalla

| | Misma pantalla | Online |
|---|---|---|
| Cámara | Una para todos | Cada uno la suya. Una flecha del color del amigo muestra para dónde está |
| Control | Un teclado como máximo | Cada uno con lo que quiera |
| Pausa | Para a todos | Abre tu menú, pero el juego sigue |
| Elegir mejora | Todos en la misma pantalla | Cada uno en la suya; se sigue cuando eligieron todos |
| McoinIA, mejoras y logros | Los de esa compu | Los de cada uno, en su compu |
| Puerta | La que elija cualquiera | La que elija el primero |

- **Si alguien se desconecta**, los demás siguen y esa persona no puede volver a entrar.
- **Si se va el que creó la partida**, se termina para todos. Cada uno cobra la McoinIA de lo que jugó.
- Nadie entra con la partida empezada.

## Quién decide qué (para el que toque el código)

- **Tu personaje lo maneja tu compu.** Moverte, pegar y esquivar es inmediato, tengas la demora que tengas.
- **Si un ataque te pega o no, lo decide tu pantalla.** Si ahí lo esquivaste, lo esquivaste.
- **Los enemigos los mueve el anfitrión.** Los demás los ven con un pequeño atraso. Un golpe tuyo se ve al instante y se le avisa al anfitrión.
- **Las salas se arman iguales en todas**, con la misma semilla. No se manda la sala, solo lo que pasa en ella.

| Archivo (`scripts/net/`) | Qué hace |
|---|---|
| `net.gd` (autoload `Net`) | Crear, unirse, sala de espera, desconexiones. `Net.online` en false = modo de siempre |
| `net_link.gd`, `stun.gd`, `join_code.gd` | Llegar a la otra compu: código, puerto del router, partidas de la misma red |
| `net_players.gd` | Los personajes de los demás (30 veces por segundo) y sus acciones |
| `net_enemies.gd` | Los enemigos (20 veces por segundo), sus ataques y los golpes que reciben |
| `net_room.gd` | Cofres, puertas, eventos, esperar a los demás |
| `net_overlay.gd`, `ally_arrows.gd` | Avisos, demora y flechas |

**Al agregar algo nuevo al juego:**
- **Una cosa que se usa** (puerta, cofre): `Net.room.do(self, &"abrir")`, con el método anotado en `NET_METHODS`. Decide el anfitrión.
- **Algo que decide el juego** (terminó la oleada): `Net.room.order(...)`. En las demás compus no hace nada hasta que llega el aviso.
- **Una habilidad**: se llama con `act(...)` en el kit, así las demás compus la repiten.
- **El azar de una sala** sale de `RunState.room_rng(...)`, nunca de `randi()`: si no, cada compu arma una sala distinta.
- Si cambia lo que se mandan, subir `Net.PROTOCOL`.

## Cómo se prueba sin juntar gente

`tools/net_bot.gd` abre el juego y juega solo. Se abren dos o más a la vez y `tools/net_compare.py` compara lo que vio cada uno. `tools/net_bad_line.py` simula internet malo.

```
Godot --headless --path . -s tools/net_bot.gd -- host out=a.jsonl players=2
Godot --headless --path . -s tools/net_bot.gd -- join out=b.jsonl char=tali
python tools/net_compare.py a.jsonl b.jsonl
```

Los bots no escriben el progreso ni los ajustes guardados.
