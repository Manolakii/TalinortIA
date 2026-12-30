# Propuesta: Stage 2, Ciudades Flotantes de Uwey

*2026-12-30. Aprobada por el grupo, con los cambios de abajo. Está programado solo el prototipo de 2 plataformas; el GDD no cambió.*

## Lo que decidió el grupo (2026-12-30)

Donde el resto del documento diga otra cosa, vale esto.

- **Naves.** El puente se prueba en el prototipo.
- **Toma de la torre:** sí, corta y salteable. Va a ser la primera cinemática del juego.
- **Valles Antiguos:** el jardín flotante. Así no hace falta otro escenario.
- **Viaje:** 5 segundos, no de 6 a 8. Se cambia en `data/stage2/prototype.tres`.
- **Salas:** se arranca con 4 por escenario (12 en total, no 24) y después se suman.
- **Nombres de los escenarios:** se ven en el camino. Los de acá son provisorios.
- **Fps del Stage 1:** se arreglan antes de hacer el Stage 2.

## Cómo salió el prototipo (2026-12-30)

Medido con 4 jugadores y 13 enemigos, a 1080p en Alta, con una RTX 4060.

| Qué había que cumplir | Resultado |
| --- | --- |
| 1. El viaje no tiene cortes | En vuelo, ningún cuadro pasa de 17 ms. Al llegar hay uno de 25 ms, cuando aparecen todos los enemigos juntos |
| 2. 60 fps con 4 jugadores | Viaje: 320 de promedio. Peleas: 160 a 173, con peores momentos de 87 a 114 |
| 3. Online, todos ven lo mismo | Sí, con 2 y con 3 bots en la misma compu: mismas etapas y mismo viento, a menos de 0,1 s |
| 4. No aburre ni molesta | Lo tiene que decir el grupo jugando |

**Lo que el prototipo no prueba:** sus plataformas son formas simples. Una sala del Stage 1 tarda entre 54 y 405 ms en armarse de una vez, y durante un viaje eso sería un corte bien visible. Las del Stage 2 se tienen que armar de a pedacitos desde el principio, como las de acá.

**Un límite para más adelante:** online, las posiciones llegan hasta 163 m del centro del mundo. El prototipo entra con 3 viajes. Un stage entero va a tener que volver a centrar el mundo cada tanto; el mejor momento es en pleno vuelo.

**Cómo leerla:** lo marcado con **[GDD]** ya estaba decidido o anotado en el GDD. Lo marcado con **[grupo]** es lo que pidieron ahora. Todo lo demás es idea mía y se puede cambiar.

## La idea en corto

- Cada sala es una **plataforma que flota** en la ciudad, con vacío alrededor. **[grupo]**
- Al limpiarla no aparecen puertas: llegan **dos naves o dos puentes**, cada uno con su premio. **[grupo]**
- Se viaja a la plataforma siguiente **sin pantalla de carga**, viendo la ciudad abajo. **[grupo]**
- La **torre de Fadied** está cada vez más cerca, hasta que el 2-4 se pelea en la cima.
- Cada escenario tiene **una sorpresa propia**: viento, pedazos que caen y una pelea arriba de una nave. **[grupo]**

Lo que propongo hacer primero no es el stage, sino un **prototipo de 2 plataformas**. El viaje es lo único que no sabemos si va a andar bien, y todo lo demás depende de eso.

## Cómo es una sala

```
              (la torre asoma por acá)
   [nave: Objeto]                 [nave: Élite]
        ||                             ||
   +----  ------------------------------  ----+
   |                                          |  baranda baja
   |     cajas         kiosco                 |
   |                                             <- hueco: por acá te podés caer
   |            centro despejado              |
   |                                             <- hueco
   |     antena                    cajas      |
   +-------------------  ---------------------+
                        ||
                  acá los deja la nave
```

- **Tamaño:** como las salas de ahora. La cámara, el tamaño de los personajes y el ritmo de pelea no cambian.
- **Bordes:** barandas bajas en casi todo el contorno, con algunos huecos. No propongo bordes abiertos en todos lados, porque un enemigo que se cae al vacío muere: con empujarlos alcanzaría para ganar cualquier sala.
- **Caerse:** igual que hoy. Perdés 15% de la vida, volvés al borde y no te mata, salvo que ya estés en 1.
- **Refuerzos enemigos:** llegan en naves chicas que atracan en el borde. Se mantiene la regla de que nunca aparecen de la nada. **[GDD]**
- **Colores:** blanco y celeste tecnológico. **[GDD]**

## El viaje entre plataformas

1. Cae el último enemigo y cada uno elige su premio, como hoy.
2. Dos naves atracan en el norte. Arriba de cada una flota el mismo ícono de las puertas nuevas: Objeto, Oro, Objeto sorpresa o Élite, con los mismos porcentajes.
3. Alguien elige una con el botón de usar. Los demás suben solos con un saltito, así nadie espera a nadie. Es la misma regla que las puertas.
4. La nave despega y vuela **unos 6 a 8 segundos**. La plataforma vieja queda atrás y la nueva se acerca. Se puede caminar por la cubierta.
5. Atraca, bajan y empieza la pelea.

**El truco:** la nave casi no se mueve; lo que se mueve es la ciudad alrededor. Mientras tanto, el juego arma la sala nueva de a pedacitos. Online, si alguien tiene una compu más lenta, la nave vuela un poco más hasta que todos estén listos.

**Naves o puentes:** propongo que las naves sean lo normal. El puente se arma con luz después de elegirlo, y se cruza caminando. Es más corto, pero muestra menos la ciudad. En el prototipo hay uno de cada uno, para decidir jugando.

## La torre de Fadied

**Hay un problema con la cámara.** Mira tan hacia abajo que nunca se ve el horizonte. Hice la cuenta: el borde de arriba de la pantalla llega a unos 14 metros al norte del grupo. Más allá de eso solo se ve lo que está **por debajo** del piso. Una torre alta a lo lejos no entraría en cuadro.

Como la cámara está decidida y no se toca **[GDD]**, propongo mostrar la torre así:

| Escenario | Cómo se nota la torre |
| --- | --- |
| 2-1 | Se ve su base, allá abajo, y cada tanto su sombra pasa por la plataforma |
| 2-2 | El cuerpo de la torre ocupa el borde norte, con ventanas y carteles. Un reflector barre el piso (es adorno, no hace daño) |
| 2-3 | Están al lado: la pared de la torre es el fondo de la sala |
| 2-4 | Están en la cima, con toda la ciudad abajo |

**Opcional:** al empezar cada escenario, una toma de 2 o 3 segundos en la que la cámara se levanta y muestra la torre entera. Sería solo una presentación, sin jugar, y se podría saltear. Aun así toca una regla decidida, por eso lo tienen que aprobar ustedes.

## Los escenarios

Tres salas por escenario y el boss, como en el Stage 1. **[GDD]** Los nombres son provisorios: en los documentos no hay.

### 2-1 "Los Muelles": viento

- **Lugar:** la entrada de los mercaderes, con grúas, contenedores y naves de carga.
- **Sorpresa:** cada tanto hay una ráfaga. Primero avisa 1,5 s: flamean las banderas, silba el viento y se ven rayas de aire en el piso. Después empuja 3 s hacia un lado.
- **Cómo se juega:** empuja a todos, también a los enemigos. Sirve para tirarlos por un hueco. La esquiva y los golpes no se frenan, y detrás de un contenedor no empuja.

### 2-2 "El Mercado": pedazos que caen

- **Lugar:** puestos, carteles luminosos y pasarelas viejas, mal mantenidas.
- **Sorpresa:** durante la pelea se desprenden partes del piso. Cada una tiembla y se marca 2 s antes de caer. La sala termina con menos lugar que al principio.
- **Límites:** nunca cae más de un tercio de la sala, nunca el centro y nunca queda alguien aislado.
- **Ojo:** el desafío "El barranco", con piedras que se derrumbaban, no les convenció y lo sacamos en noviembre. Por eso acá no hay que ir saltando entre plataformas: solo correrse a tiempo.

### 2-3 "El Convoy": pelea sobre una nave

- **Lugar:** la zona de seguridad de Fadied, pegada a la torre.
- **Sorpresa:** una de las tres salas es la cubierta de una nave de carga en movimiento, con la ciudad pasando abajo. Los enemigos la abordan desde naves chicas, por los dos costados.
- **Un momento especial:** cada tanto la nave esquiva un edificio. Avisa y se inclina, y todos se deslizan un poco hacia un costado. Usa lo mismo que el viento del 2-1.

### 2-4 La cima: Fadied

El boss ya está pensado en el GDD: 14.000 de vida y tres fases (los generadores del escudo, La Cobranza y la torre que se cae por partes). **[GDD]** No propongo cambios. La tercera fase usa los pedazos que caen del 2-2, así que llegan sabiendo cómo funciona.

### Los Valles Antiguos

El GDD pide una sala pacífica, con una fuente que cura y algo de lore. **[GDD]** Propongo que sea un **jardín flotante**: un pedazo de los Valles que los mercaderes arrancaron y se llevaron de adorno. El Maestro tendría bastante para decir sobre eso.

## Los enemigos

Son los cinco que ya están en el GDD, con su vida y su daño. **[GDD]** Propongo presentarlos de a poco:

| Enemigo | 2-1 | 2-2 | 2-3 | De dónde se parte |
| --- | --- | --- | --- | --- |
| Guardia con escudo | Sí | Sí | Sí | Los élites blindados ya reciben menos daño de frente |
| Dron de seguridad | Sí | Sí | Sí | Casi todo nuevo: es el primero que vuela |
| Francotirador Uwey | – | Sí | Sí | El Tirador Agucci y los avisos que ya hay |
| Ingeniero | – | Sí | Sí | Las torretas de Pipo |
| Cobrador de Deudas | – | – | Sí | Nuevo; la bolsa de oro sale del Cobrador Agucci |

La tabla fina, con cuántos hay por pelea, la haría como la del Stage 1: se las muestro antes de programarla.

## Qué se reusa y qué es nuevo

| Se reusa casi igual | Hay que adaptarlo | Es nuevo |
| --- | --- | --- |
| Personajes, objetos, mejoras, reliquias y tienda | Armar la sala: hoy se hace de golpe, detrás de una pantalla negra | Las naves, los puentes de luz y el viaje |
| Oleadas, élites y aguante | Las puertas: mismos premios e íconos, pero sobre una nave | El viento, los pedazos que caen y la cubierta en movimiento |
| Premios de las puertas y sus porcentajes | El borde de la sala: hoy es una pared, acá es vacío con barandas | Los 5 enemigos, con sus modelos |
| Salas sin repetir y salas espejadas | Lo que hoy da por hecho que el boss es el Gronk Gigante | Fadied y su arena |
| Caída al vacío, y enemigos que esquivan los huecos | La lluvia y la noche, con otra luz | Las piezas de la ciudad: pisos, kioscos, grúas y la torre |
| Estilo cómic, efectos y transparencia de lo que tapa | El modo online: el viaje y las sorpresas tienen que pasar igual en todas las compus | Unas 24 salas (8 por escenario) |
| Oro por stage: la tabla del GDD ya lo tiene | La nave de Birig Bamba, que hoy dice "próximamente" | Música con sintetizadores **[GDD]** y sonidos |

Los desafíos (carreta, presos, laberinto, estampida) son de Talinorthland. Varios necesitarían una versión de Uwey, o se arranca con los que sirven en cualquier lado.

## Los riesgos

| Riesgo | Por qué preocupa | Qué haría |
| --- | --- | --- |
| **Tirones durante el viaje** | Hoy la pantalla negra esconde el armado de la sala. Sin ella, cualquier corte se ve | Armarla de a poco durante el vuelo. Es lo primero que mide el prototipo |
| **Fps** | Durante el viaje hay dos plataformas a la vez, más la ciudad. En la sala más pesada del Stage 1, los peores momentos ya bajan a unos 58 | Ciudad de fondo muy simple y sin sombras, y borrar la plataforma vieja apenas sale de cuadro |
| **Online** | El viento y los pedazos que caen tienen que coincidir en todas las compus | Los decide el que creó la partida, como las estampidas. Se prueba con los bots |
| **Que el viento moleste** | Lo más importante es que se sienta bien moverse | Que sea suave, con aviso, y que nunca frene la esquiva. Si no gusta, se saca |
| **Que empujar al vacío sea lo único que conviene** | Champaka y otros empujan mucho | Pocos huecos, y que los enemigos grandes no se caigan |
| **Que no se lean los colores** | Piso blanco y celeste, con P1 azul y avisos con borde blanco | Piso más gris y apagado que el fondo. Se prueba con capturas, como en el Stage 1 |
| **El modelo de Fadied** | El archivo que tenemos es una nube de puntos: sirve de referencia, pero no se puede animar | Conseguir el mismo modelo como malla (.glb, .fbx u .obj) o hacerlo de nuevo |
| **Es mucho contenido** | Suma 9 salas y un boss a cada partida | Ir por partes, cada una jugable, con su OK |

## El prototipo: 2 plataformas

Una escena de prueba aparte, que no toca el juego.

**Qué tiene:**
- La **plataforma A**, con barandas, huecos y una pelea corta con enemigos del Stage 1.
- Al limpiarla, **una nave a la izquierda y un puente de luz a la derecha**. Los dos llevan a la plataforma B, para comparar.
- La **plataforma B**, con otra forma, otra pelea y una ráfaga de viento.
- Ciudad abajo y la torre hecha con formas simples.
- Funciona solo, en la misma pantalla y online.

**Qué no tiene:** enemigos nuevos, modelos finales, premios de verdad ni a Fadied.

**Cuándo diría que salió bien:**
1. El viaje no tiene ningún corte que se note.
2. Se mantienen 60 fps con 4 jugadores, también durante el viaje.
3. Online, los dos bots ven lo mismo de principio a fin.
4. Lo juegan ustedes, el viaje no les aburre la quinta vez y el viento no les molesta.

Si el punto 1 no sale, hay un plan B: que las nubes tapen la pantalla un instante a mitad del vuelo.

**Después del prototipo, en este orden:**
1. El 2-1 completo, con sus dos enemigos.
2. El 2-2, con otros dos enemigos y los pedazos que caen.
3. El 2-3, con el Cobrador de Deudas y la pelea sobre la nave.
4. Fadied.

## Lo que tienen que decidir ustedes

1. **¿Naves, puentes o los dos?** Mi idea: naves, y el puente solo si gusta en el prototipo.
2. **¿Va la toma de presentación de la torre?** Es la única vez que se movería la cámara. Mi idea: sí, corta y salteable.
3. **¿Cómo se llaman los tres escenarios?** Los míos son provisorios.
4. **¿Los Valles Antiguos como jardín flotante**, o prefieren bajar al planeta?
5. **¿Quién consigue el modelo de Fadied?** No frena el prototipo, pero sí el 2-4.
6. **¿Tienen dibujos o ideas** para los cinco enemigos y las naves?

Para arrancar el prototipo alcanza con la primera.
