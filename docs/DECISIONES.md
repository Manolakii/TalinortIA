# Registro de decisiones

Cada vez que cambie una decisión de diseño o técnica, se anota acá con la fecha.

| Fecha | Decisión |
| --- | --- |
| 2026-11-12 | Motor Godot 4.7 con GDScript, renderer Forward+ |
| 2026-11-12 | Cooperativo local de 1 a 4 jugadores, sin online por ahora (para jugar a distancia, Remote Play Together) |
| 2026-11-12 | Cámara frontal 3/4 (55°, FOV de 30 a 35), no isométrica rotada |
| 2026-11-12 | Estilo visual estilizado semirrealista (opción B) |
| 2026-11-12 | Colores de jugador: P1 azul, P2 rojo, P3 verde lima, P4 amarillo. Avisos de ataque en naranja |
| 2026-11-12 | Primera versión: Tali, Croco, Agucci, y el Maestro con Stewie; Birig Bamba y el Stage 1 completo |
| 2026-11-12 | Mejoras de personaje (1 de 3) en algunas salas, en las de élite y en los cofres de evento. Objeto genérico (1 de 3) al terminar cada escenario |
| 2026-11-12 | Escenarios X-1 a X-3 con varias salas (propuesta: 3), X-4 solo boss |
| 2026-11-12 | Quinto autoload `GameSettings`: presets de calidad (bajo, medio, alto) y flags de debug |
| 2026-11-12 | Los 70 a 80 px del GDD se miden como silueta en pantalla (alto proyectado más la profundidad del cuerpo vista desde arriba). Referencia: 1,8 m de alto y 0,35 m de profundidad, 75 px a 1080p (datos ajustables en `data/camera_config.tres`). Con eso la cámara queda a ~34 m y se ven unos 34 × 24 m de piso; alejada al máximo, el personaje mide ~67 px |
| 2026-11-12 | Cámara: encuadra el centro de la caja que contiene a todos los jugadores (pies y cabeza), con márgenes de 70 px arriba y a los costados y 150 px abajo (lugar para los paneles del HUD). Al llegar al borde, el jugador se desliza por él o se frena |
| 2026-11-12 | Interpolación de física activada, para que el movimiento se vea suave en monitores de más de 60 Hz |
| 2026-11-12 | Pantalla de unión: Enter o A para unirse, izquierda/derecha para elegir personaje, A (o Enter) para confirmar, B (o Esc) para salir, Start (o Enter con todos listos) para arrancar |
| 2026-11-12 | El golpe común se repite solo mientras se mantiene el botón |
| 2026-11-12 | Maestro y Stewie: el botón de definitiva siempre hace el Cambio. El Relevo Total (con la barra llena) se lanza con Y/Triángulo + RB/R1 en joystick, y con R en teclado |
| 2026-11-12 | Al caer, el jugador se arrastra solo, despacio, hacia sus compañeros |
| 2026-11-12 | El aura de Furia de Tali es rojo-ocre (el naranja queda reservado para los avisos enemigos) |
| 2026-11-12 | Mientras se desarrolla, todas las dificultades están desbloqueadas con el flag de debug `unlock_all_difficulties` de `GameSettings` |
| 2026-11-12 | Tests de lógica pura con GUT (Godot Unit Test, licencia MIT), instalado en `addons/gut` desde la Fase 0 |
| 2026-11-12 | El grupo deja a criterio de Claude el resto de los detalles de diseño que falten; cada uno se anota acá cuando se decide y se puede cambiar después |
| 2026-11-13 | Tali: la barra de Furia se llena rápido al recibir daño y un poco más lento con el daño que hace (antes era solo al recibir). Al 100% entra en Furia sola |
| 2026-11-13 | Barra de definitiva (todos los personajes): se llena más rápido con el daño recibido que con el hecho. Valores por personaje en `data/characters/` |
| 2026-11-13 | Tropezón: distancia corta (2,8 m en 0,3 s), 2 cargas con 4 s de recarga cada una. La Embestida de Furia usa las mismas cargas |
| 2026-11-13 | Llamado Salvaje: pájaros 45%, bichos 45%, Gronk 10% |
| 2026-11-13 | Combate: los golpes buscan objetivos por forma (círculo, abanico, línea) sobre los Hurtbox, sin áreas de física. Es más simple, exacto y testeable |
| 2026-11-13 | Hitstop por personaje (solo el que pega y el que recibe se congelan un instante), no global: con 4 jugadores, un congelado global cortaría todo el tiempo. Valores en `data/combat_config.tres` |
| 2026-11-13 | Buffer de input de 0,15 s. La esquiva corta cualquier acción. La habilidad fuerte y la definitiva cortan la recuperación del golpe común (una vez que el golpe conectó) |
| 2026-11-13 | Modo prueba hasta la Fase 4: si un jugador cae, se levanta solo a los 1,5 s |
| 2026-11-13 | Barra de definitiva de todos: 0,04 por punto de daño hecho y 0,35 por punto recibido (se ajusta por personaje en `data/characters/`) |
| 2026-11-13 | Talinorteano cegado: 3,2 m/s, ataca a 1,7 m, golpe en abanico de 2 m y 100°, 0,9 s de recuperación, empuja 4 m/s. Lleva una venda violeta (lo ciega la sombra) |
| 2026-11-13 | Tali, Furia: 0,8 por punto de daño recibido y 0,12 por punto hecho. En Furia el cuerpo crece 30%. Resaca: 50% de velocidad |
| 2026-11-13 | Tali, Piedrazo: piedra a 20 m/s, alcance 13 m, desvío de ±8°, empuje leve. El Tiro de Suerte (10%) es aparte del crítico base: si sale, siempre es crítico y aturde 1 s |
| 2026-11-13 | Tali, Llamado Salvaje: pájaros a 6 m, área de 3,5 m, 40 de daño y 3 s de ceguera (los ciegos deambulan y no atacan). Bichos: línea de 10 m, 25 de daño y empuje fuerte. Gronk: línea de 16 m, 120 de daño y 1,5 s de aturdimiento |
| 2026-11-13 | Tali, Zarpazos: alcance 2,4 m en abanico de 120°; el tercero aturde 0,5 s y levanta. Aplastón: salto de hasta 7 m en 0,45 s, área de 3 m. Embestida: 5 m, sin daño, tira al piso 1 s |
| 2026-11-13 | Tali, definitiva. Rugido: empuja y asusta 2 s a todo lo que está a 5 m. Revoleo: agarra al más grande a 4 m, lo tira 8 m (60 de daño al lanzado y 60 en 2,5 m a los demás). Si no hay a quién revolear, no gasta la barra |
| 2026-11-13 | Números de daño: blanco al pegarle a enemigos; crítico más grande, blanco cálido y con "!"; rojo claro al recibir; celeste para lo que se esquiva ("¡Se resbaló!", "¡De casualidad!"). Ninguno usa dorado, amarillo ni naranja |
| 2026-11-13 | Los enemigos eligen objetivo entre todo lo del lado de los jugadores: jugadores, el compañero del dúo y el señuelo del Croco (que atrae más). Agucci oculto por la Noche no cuenta |
| 2026-11-13 | Croco, Arma Adaptativa: escopeta hasta 4,5 m, pistola hasta 10 m, rifle más lejos. "Enemigo apuntado" = el más cercano a la mira en un cono de 25°, hasta 26 m. Sin enemigo apuntado, el arma queda en el modo que estaba |
| 2026-11-13 | Croco: escopeta abanico de 32° y 7 m; pistola 15 m; rifle 26 m con 0,08 s entre balas. Tiro por Contrato: 26 m de largo; si lo seguís manteniendo, sale solo a los 3 s. Su bonus (+0,2% por muerte) se guarda por jugador en RunState para toda la partida |
| 2026-11-13 | Croco, Ruta de Escape: voltereta de 4,2 m en 0,3 s, 2 cargas con 4 s de recarga. El rastro dura 2 s y da +30% de velocidad por 1,5 s a los aliados (no al Croco). Riel: sigue a la mira a 50°/s, 24 m de largo, el Croco se mueve al 25% |
| 2026-11-13 | Agucci: cada golpe común que conecta baja 1,5 de Hambre; cerca de Tali (6 m) baja 3 por segundo. Disolverse (4,5 m, 2 cargas, 4 s) no suma Hambre. Paso de Sombra: kunai de 12 m; hay 4 s para reactivar y viajar hasta él |
| 2026-11-13 | Agucci, Noche: la sombra repite cada golpe 0,12 s después; si no ataca durante 0,6 s, los enemigos lo pierden de vista. La sala se tiñe de violeta |
| 2026-11-13 | Agucci, Posesión: +60% de daño y +40% de velocidad; camina sola al enemigo más cercano y ataca en área (2,2 m, 30 cada 0,5 s, 20% de robo de vida). Sin enemigos, le saca 2% de la vida máxima por segundo. Mordida de Sombra: 5 m, 2 cortes de 35, CD 3 s (se reinicia si mata). Abrazo: 5 m, 40 de daño en 1 s, CD 4 s |
| 2026-11-13 | Maestro y Stewie: el compañero (IA) sigue al jugador y ataca a lo último que golpeó el jugador; si se aleja más de 10 m vuelve, y a más de 18 m aparece al lado. En el Cambio se intercambian los lugares: tomás el control donde estaba el otro. El caído se levanta a los 15 s con 50% de vida |
| 2026-11-13 | Maestro: Bastonazo de 9 m, carga completa en 1 s. Garrocha: 4,5 m en 0,4 s, invulnerable todo el salto. Stewie: Cabezazo de 1,6 m; Refugio bloquea todo 2 s; Rodar 4 m. Relevo Total base: Forma Ancestral (Stewie el doble de grande, +50% de daño y de vida) o Lección del Maestro (Stewie copia golpes, Refugio y Rodar) |
| 2026-11-13 | Números de daño: los golpes seguidos al mismo objetivo se escalonan hacia arriba, y el daño continuo (Riel, Abrazo) se suma en un solo número cada 0,3 s |
| 2026-11-13 | Croco (pedido del grupo): la pistola cubre de 4,5 a 14 m (antes hasta 10) y su alcance sube a 18 m. Para cambiar de modo hay que pasarse 1,5 m del límite (así no cambia ida y vuelta) |
| 2026-11-13 | Arreglo: al terminar cualquier movimiento rápido (esquiva, Paso de Sombra, Aplastón, Mordida...) la velocidad queda como mucho en la de caminar. Antes Agucci seguía patinando ~7 m después de viajar al kunai |
| 2026-11-13 | Dúo (pedido del grupo, la IA moría enseguida): mientras lo maneja la IA recibe 40% menos de daño y los enemigos prefieren a los jugadores; esquiva los avisos naranjas (Stewie con Refugio o rodando, el Maestro con la garrocha, usando sus cargas); con menos de 40% de vida se repliega al lado del jugador y se recupera (3% por segundo sin enemigos a 4 m) hasta el 70%; solo ataca lo que el jugador golpeó si está a 6 m del jugador |
| 2026-11-13 | Croco (segunda prueba del grupo): pistola hasta 11 m con margen de 1 m (rifle desde ~12 m). La pistola pasa a ser tipo revólver: 34 de daño a 1,6 tiros/s, con empuje leve (antes 16 a 3,2). Actualizado en KITS_MVP y GDD |
| 2026-11-13 | Agucci (pedido del grupo, el Hambre casi no subía): cada golpe común baja 0,3 de Hambre (antes 1,5) y Disolverse suma +6 |
| 2026-11-13 | Dúo, IA con habilidades: el Maestro tira el Bastonazo (carga de 0,6 s, 96 de daño) si le pega a 2 o más en línea o a un objetivo fuera de alcance; Stewie rueda hacia el objetivo si está a más de 4 m, guardando una carga para esquivar |
| 2026-11-13 | Fase 3: la pantalla de unión arranca una sala de combate (3 oleadas, se gana o se pierde). La sala de prueba con enemigos infinitos sigue en `scenes/rooms/test_room_talinorthland.tscn` (F6). En la sala de combate quien cae no se levanta solo (revivir llega en la Fase 4); si caen todos, se pierde |
| 2026-11-13 | Oleadas como texto editable en `data/rooms/` ("id:cantidad:élites"). Sala de prueba: 6 + 6 + 6 enemigos con 1 jugador en Normal (~18 por sala, en línea con los ~22 de oro por sala del GDD). Las cantidades escalan solas por jugador; los élites no |
| 2026-11-13 | Dificultad: se elige en la pantalla de unión con E o X. Hasta que exista el progreso entre partidas, Normal y Difícil se desbloquean solo con el flag de debug |
| 2026-11-13 | Hondero: se queda a 8 m, tira cada 2,4 s con 0,35 s de preparación; la piedra vuela 1 s hacia donde va el objetivo y pega en un círculo de 1,3 m |
| 2026-11-13 | Soldado Agucci: 2,6 m/s; desde 5 m hace un aviso de 0,7 s y un dash de 4,5 m (rectángulo de 1,4 m de ancho) |
| 2026-11-13 | Tirador Agucci: se mueve de costado a ~8 m; cada 2,2 s, aviso en abanico de 0,5 s y 3 balas de 6 (abanico de 24°, 15 m/s). Los enemigos de distancia retroceden al 60% de su velocidad, para que se los pueda alcanzar |
| 2026-11-13 | Chamán de la Sombra: se queda a ~10 m. Su zona de sombra (3,5 m) lastima 4 por segundo. Acelera a los cegados (Talinorteanos y Honderos) a 10 m. Al morir aturde 3 s a los cegados cercanos y el 35% despierta y huye |
| 2026-11-13 | Gronk: 3 m/s; desde 13 m, aviso de 0,9 s y carga a 16 m/s hasta 14 m (el aviso se corta en la pared). Atropella jugadores y enemigos (25). Si choca contra una pared o roca, queda aturdido 2 s |
| 2026-11-13 | Élites: el afijo se ve escrito encima. Blindado = recibe 50% de frente (abanico de 140°); Veloz = +40%; Sombrío = charcos de 1,4 m que duran 4 s y ralentizan 40%; Explosivo = al morir, aviso de 0,8 s y explosión de 3 m (20 de daño) |
| 2026-11-13 | Recompensa del Croco: solo si el Croco está en el equipo, el primer élite de cada sala lleva el rombo dorado. Si lo mata el Croco, cobra 30 de oro (por ahora directo; con las monedas de la Fase 5, "suelta" el oro) |
| 2026-11-13 | La IA del compañero del dúo esquiva cualquier aviso naranja (también piedras, cargas y explosiones) |
| 2026-11-13 | Difícil, pedido del grupo ("tiene que ser difícil de verdad"): vida ×1,5 y daño ×1,7 (antes ×1,25 y ×1,4), 30% más enemigos, 15% más rápidos, avisos 20% más cortos, atacan 25% más seguido y 1 élite extra por oleada. Fácil, para compensar: 15% menos enemigos, 10% más lentos, avisos 15% más largos. Todo en `data/difficulty.tres`. Actualizado en el GDD |
| 2026-11-13 | Agucci, pedido del grupo (un poquito menos fuerte): +0,7% de daño por punto de Hambre (antes 1%) y Posesión ×1,4 (antes ×1,6). Actualizado en KITS_MVP |
| 2026-11-13 | Arreglo Agucci: el kunai se clava al chocar con paredes o rocas (no las atraviesa), y el viaje por la sombra atraviesa obstáculos y siempre llega al kunai. Antes una roca lo frenaba y el corte pegaba igual sin moverse |
| 2026-11-13 | Arreglo Chamán: el aura llega a 18 m y al morir afecta a los cegados a 24 m (antes 10 m: los cegados que peleaban con los jugadores quedaban afuera y "no pasaba nada"). Al morir se ve: anillo violeta, "¡Se rompió la sombra!", y cada cegado dice "¿Eh?" o "¡Desperté!". Los aturdidos se tambalean más |
| 2026-11-13 | IA del dúo, más inteligente: sale de las zonas de sombra; elige objetivo con prioridad (el que está por pegarle al jugador, lo que golpea el jugador, el que lo ataca a él, el que está encima del jugador) y lo mantiene 0,8 s; rodea al objetivo para pegarle del otro lado; no se aleja más de 7 m (para no perder el Vínculo) |
| 2026-11-13 | Croco, opción A elegida por el grupo: el modo del arma se elige al empezar a disparar y queda trabado mientras siga disparando; se destraba si suelta el disparo 0,3 s o muere el enemigo trabado (y ahí se reevalúa, con el +30% si cambia). Aros tenues en el piso (4,5 m y 11 m, color del jugador) muestran dónde cambia cada arma y se ilumina la zona actual; un aro blanco marca al enemigo apuntado (más fuerte cuando está trabado). El cartel con el nombre del arma sale como mucho cada 0,6 s. Actualizado en KITS_MVP |
| 2026-11-13 | Agucci (aclaración del grupo): el caso era tirar el kunai limpio y después esconderse detrás de una roca. El viaje por la sombra atraviesa obstáculos y siempre llega al kunai |
| 2026-11-13 | Croco: los aros de alcance pasan a ser más discretos (más finos y transparentes), pedido del grupo |
| 2026-11-13 | Agucci: Disolverse y el Paso de Sombra atraviesan rocas pero no las paredes de la sala. Para eso las rocas usan una capa de física propia ("obstacles", capa 10). Si al reaparecer queda dentro de una roca, sale al lugar libre más cercano |
| 2026-11-13 | Maestro y Stewie: en el Cambio ya no se intercambian los lugares (la cámara saltaba y confundía). El que entra cae donde estabas vos y el que sale pasa a donde estaba el otro. La entrada pega en área: 40 de daño en 2,6 m, empuja y deja tambaleando 0,4 s |
| 2026-11-13 | Fase 3 aprobada por el grupo |
| 2026-11-13 | Fase 4, revivir: el caído espera 25/19/13/8 s (+10 s en Fácil, sale de `data/difficulty.tres`) y se arrastra él mismo, despacio (1,2 m/s), hacia donde quiera. Un compañero lo levanta manteniendo E/X 5 s a menos de 1,8 m; mientras lo hace no se mueve ni ataca, y el tiempo del caído se frena. Si suelta, el progreso baja. Se levanta con 40% de vida y 1,5 s invulnerable. Valores en `data/revive_config.tres` |
| 2026-11-13 | Las caídas se cuentan por jugador en la partida (cuando existan los stages, se reinician por stage). Si se acaba el tiempo, queda afuera (sale de la cámara) hasta Birig Bamba. Jugando solo, si caés se termina |
| 2026-11-13 | Dúo: si cayeron los dos y el compañero se levanta a los 15 s, levanta también al jugador |
| 2026-11-13 | HUD: un panel por jugador abajo con retrato (iniciales), nombre, oro, vida, barra propia (Furia naranja que se pone roja; Hambre con la marca de fin de Lucidez; chips del arma del Croco; mini retratos y Relevo Total del dúo) y 3 huecos de habilidad con el número encima del ícono. Arriba, el nombre de la sala, la dificultad y la oleada. El panel se vuelve semitransparente si un personaje pasa por detrás. Barritas de vida sobre jugadores y enemigos cuando reciben daño (los élites siempre). Los nombres aparecen al empezar la sala y al revivir |
| 2026-11-13 | Paredes y rocas que tapan a un personaje se vuelven semitransparentes, y el personaje tapado se ve como silueta de su color con su etiqueta (P1 a P4) |
| 2026-11-13 | Arreglos (reportados por el grupo jugando con el Maestro): el editor no resolvía `player.revive` desde otros scripts (referencia circular); ahora el jugador tiene funciones simples (`is_downed()`, `complete_revive()`...). Y la IA del dúo ya no se rompe cuando el enemigo que estaba atacando muere y se borra |
| 2026-11-13 | IA del dúo "normal" (pedido del grupo: ni idiota, ni débil, ni fuerte): mientras es IA recibe 60% menos de daño y los enemigos prefieren mucho más a los jugadores; pelea cerca del jugador (lo que esté a 4,5 m de él); pega con más calma (×1,35 entre golpes) y se mueve un poquito de costado entre golpe y golpe; usa el Bastonazo cuando conviene y Stewie ya no se tira rodando a los enemigos; fuera de pelea se recupera 2% por segundo |
| 2026-11-13 | Arreglo dúo (reportado por el grupo, "no puede morir nunca"): si caen los dos, el reloj de 15 s del compañero se frena y el jugador queda caído como cualquier otro (lo levantan los compañeros; solo, se termina). El compañero ya no levanta al jugador |
| 2026-11-13 | Arreglo Agucci (fuera del mapa): el kunai se frena midiendo a ras del piso (la pared sur es bajita y le pasaba por arriba) y el viaje por la sombra nunca termina del otro lado de una pared. Red de seguridad en la sala: jugadores, compañeros y enemigos que queden fuera vuelven adentro |
| 2026-11-13 | IA del dúo, más movimiento (pedido del grupo, estilo Marvel Ultimate Alliance): entre golpe y golpe gira alrededor del enemigo y se acerca y aleja un poco (60% de su velocidad); sin pelea da vueltas alrededor del jugador a 3 m |
| 2026-11-13 | Revivir (el grupo no podía porque los enemigos lo cortaban): mientras levantás no te empujan, un corte de hasta 0,5 s no hace perder progreso y el radio pasa a 2,3 m. Sobre el caído se ve un círculo con su cara (iniciales en el color del jugador) que se llena mientras lo levantan, un aro fino con el tiempo que le queda y la cuenta regresiva abajo |
| 2026-11-13 | Revivir: mantener 3,8 s (antes 5 s; pedido del grupo, con 5 s te pegaban demasiado mientras revivías). Actualizado en GDD y PLAN |
| 2026-11-13 | Fase 4 aprobada por el grupo |
| 2026-11-13 | Fase 5, estadísticas: los 12 objetos genéricos del GDD en `data/items/generic_items.tres`. Se suman (no se multiplican) con los topes del GDD (cooldowns -40%, daño recibido -30%, robo de vida 10%). El Reloj Uwey afecta las habilidades (no la esquiva); los Guantes de Gronk, los tiempos del golpe común |
| 2026-11-13 | Mejoras de personaje: 6 por personaje (las 3 del GDD + 3 nuevas, para que "1 de 3" tenga variedad) en `data/upgrades/character_upgrades.tres`. Nuevas, a revisar por el grupo: Tali +20 de vida, Zarpazos +25% de alcance, Furia +2 s; Croco bonus por cambio +45%, Contrato carga en 1 s, +1 carga de Ruta; Agucci Lucidez hasta 40, Noche +3 s, UZI +2 balas. El Kunai envenenado hace 10 por segundo durante 3 s; el Señuelo con sorpresa explota con 30 en 2,5 m |
| 2026-11-13 | Sendas del dúo: 18 (3 Sendas × 3 huecos × 2 cuerpos), nivel 1 y 2; cada hueco toma una sola Senda. Datos listos; los efectos se implementan en el paso siguiente |
| 2026-11-13 | Efectos de las Sendas (números a revisar por el grupo; nivel 2 = ×1,5). Stewie: Caparazonazo ×1,4 de daño, empuja fuerte, ×1,4 más lento; Mordiscos el doble de rápidos y cada tercero crítico; Burbuja escupe agua a 7 m (daña y cura 5 al aliado que cruza). Fortaleza: Refugio que atrae enemigos y devuelve 30% de lo que bloquea; Caparazón Bala rebota en hasta 5 enemigos (30); Manantial cura 6 por segundo en 3 m durante 5 s. Rodar Blindado empuja, Rodar Filoso hace 20, Estela acelera y cura. Maestro: Golpe Guía marca 4 s (+15% de daño de los demás); Bastón Danzante suma 2 golpes giratorios; Bastón Nublado ralentiza 20%. Bendición: escudo de 30 y +20% de daño por 6 s; Torbellino 2 s pegando 12 cada 0,25 s; Niebla de los Valles: zona de 4 m por 5 s, lentos y 30% de fallar. Garrocha al Rescate: escudo de 25 al aliado cerca; Garrocha Caída: 30 en área; Garrocha de Niebla: nube 4 s que oculta a los aliados. Con una Senda en la habilidad fuerte, la habilidad cambia (no se suma al Bastonazo o al Refugio) |
| 2026-11-13 | Escudos: se gastan antes que la vida y no se acumulan (queda el más grande). Formas de Stewie: cada Senda tomada cuenta (3 = Joven, 6 = Sabia); el cuerpo de Stewie crece aunque esté como compañero |
| 2026-11-13 | Oro individual: cada fuente suelta monedas para cada jugador por separado (común: 40% tirado por jugador). Las monedas son doradas con brillo y un canto del color del aro de su dueño; saltan al caer, vuelan al dueño cuando pasa a menos de 2,6 m, y al terminar la sala las que quedan vuelan solas (no se pierde oro). Montos grandes se reparten en monedas de hasta 5. El multiplicador de oro (Moneda con agujero) se aplica al soltar. Las tablas por stage están en `data/economy.tres` |
| 2026-11-13 | Vasijas: se rompen de un golpe de cualquier ataque, pero el apuntado, el imán y las IA no las buscan. Cofres: se abren con Interactuar (E / X) cerca, con un cartel "Abrir". Hasta que haya plantillas de sala, la sala de prueba tiene 6 vasijas y un cofre, y la de combate 6 vasijas |
| 2026-11-13 | Vasijas (pedido del grupo: se llenaba de oro): no siempre tienen oro; 50% de chance, tirado por cada jugador (`vase_drop_chance` en `data/economy.tres`) |
| 2026-11-13 | Mejora nueva del dúo (idea del grupo): "Ojo para las vasijas". Sin enemigos cerca, el compañero va solo a romper las vasijas que están a menos de 9 m del jugador, y lo dice en voz alta (frases distintas para el Maestro y para Stewie). Cuenta como mejora para que Stewie crezca, igual que las Sendas |
| 2026-11-13 | Vasijas, cambio contra el GDD (pedido del grupo): el oro de una vasija es solo del jugador que la rompe (si la rompe el compañero del dúo, del jugador del dúo; si no se sabe, del más cercano). El resto de las fuentes siguen soltando para cada uno por separado. Chance de oro: 50% por vasija |
| 2026-11-13 | Oro de enemigos comunes: si salen más enemigos que la base (más jugadores, dificultad o escenario avanzado), cada uno suelta oro con menos chance, para que el oro de cada jugador quede como en el GDD (unos 22 por sala de combate) sin importar cuántos juegan |
| 2026-11-13 | Recorrido del Stage 1 (`scenes/run/stage_run.tscn`, ahora arranca desde la pantalla de unión): 1-1 Llanuras Gronk, 1-2 Ruinas de Ciudad Derrumbe, 1-3 Bosque Tuerto, 3 salas cada uno. Cada sala usa una de 4 plantillas (`scenes/rooms/templates/`: claro, ruinas, pedregal y cráter; se editan en Godot moviendo rocas y marcadores) y se puebla con la semilla de la partida. Los jugadores entran por el sur y las puertas salen en el norte. La vida, el oro, los objetos y las mejoras pasan de sala a sala. Al final del 1-3 hay un cartel de victoria, hasta que exista el Gronk Gigante (Fase 7) |
| 2026-11-13 | Puertas: pesos Combate 40, Combate + mejora 20, Élite 15, Tesoro 10, Mimics 8, Colonia de presos 7 (en `data/rooms/stage1.tres`). Las dos puertas son siempre de tipos distintos. Se entra con E / X al lado de la puerta. Mejora 1 de 3 en "Combate + mejora", Élite y cofres de evento. Al cerrar cada escenario: 30 de oro para cada uno y objeto 1 de 3. Los escenarios avanzados traen 15% más enemigos comunes por escenario |
| 2026-11-13 | Elegir 1 de 3: cada jugador en su panel, arriba de su panel del HUD (W/S o cruceta para moverse, Enter/E o A/X para elegir). Mientras elige no se mueve. Si no le queda ninguna mejora, recibe 25 de oro. Una Senda tomada por segunda vez se muestra como "(nivel 2)" |
| 2026-11-13 | Tesoro: cofre y todas las vasijas de la plantilla; 40% de chance de un guardia (un soldado élite y dos cegados), con el cofre cerrado hasta matarlo |
| 2026-11-13 | Evento Mimics: tres cofres, uno es mimic (420 de vida, muerde por 20 con aviso). Se puede abrir uno solo (los otros se hunden). La pista del mimic es una por sala: respira (la tapa se mueve despacio) o tiene marcas de dientes. Si elegís bien: oro de cofre y mejora. Si sale el mimic: al matarlo, el mismo premio |
| 2026-11-13 | Evento Colonia de presos: 4 jaulas que se abren manteniendo E / X 1,5 s, mientras atacan 3 oleadas de Aguccis. Cada preso liberado da 6 de oro a cada uno. Los que siguen en la jaula al terminar la pelea se los llevan. Al final, cofre de evento (oro y mejora), y si salvaron a todos, también un objeto 1 de 3 |
| 2026-11-13 | Cabaña del General Pipo: el acertijo aparece una vez por partida en la sala 1 o 2 del 1-3 (Bosque Tuerto), al terminarla. Un cartel pregunta "¿Qué le sacó el ojo al General?" y hay tres tótems: una piedra (correcta, por el lore), una flecha y un Gronk. Se toca uno con E / X y hay una sola oportunidad. Si se acierta, aparece una tercera puerta a la Cabaña. Es una sala extra (no cuenta como sala del escenario). Pipo habla cuando te acercás, los echa con humor y deja una torreta aliada (10 por tiro, 2 por segundo, 12 m) para la sala siguiente. Como Pipo no es jugable en el MVP, nunca sale el easter egg |
| 2026-11-13 | Al entrar a cada sala especial aparece un cartel arriba que explica qué hacer, y al abrirse las puertas queda un aviso fijo para ir hacia arriba (las cosas del norte quedan fuera de cámara al entrar) |
| 2026-11-13 | Arreglo (reportado por el grupo jugando con el Agucci): las acciones programadas (veneno del kunai, Eco de la Noche, golpes del compañero del dúo...) ya no se ejecutan si el enemigo o nodo que usan se borró. Valía para todos los personajes |
| 2026-11-13 | Honguitos que curan (pedido del grupo, no había forma de curarse): 30% de chance por vasija, curan 20. Los agarra cualquiera que pase por encima y no tenga la vida llena. Verde agua |
| 2026-11-13 | Tali (pedido del grupo): si entra en Furia con la definitiva, la Furia dura 8 s más (18 s), como premio por usarla. Actualizado en KITS_MVP |
| 2026-11-13 | Agucci, segundo ajuste (pedido del grupo, sigue muy fuerte): cortes 17/17/21 (antes 20/20/24), patada 12, UZI 5 balas de 5, corte de Paso de Sombra 90 (antes 110) y +0,5% de daño por punto de Hambre (antes 0,7%). Daño por segundo de ~77 a ~65. Actualizado en KITS_MVP |
| 2026-11-13 | Más mejoras (pedido del grupo: al final no quedaba qué elegir). 12 por personaje y 21 para el dúo (18 Sendas y 3 propias). Algunas de estadística se pueden tomar varias veces, y en el panel se ven como "(x2)". Tali: Suerte norteana (idea del grupo: el Gronk del Llamado sale 3 veces más seguido), Rugido profundo (asusta 4 s), Aplastón sísmico (+40% de área), Bronca acumulada (Furia +25% más rápido), Resaca leve (Agotado 1,5 s), Brazo de Talinorteano (+10% de daño, x3); Cuero de Talinorteano ahora x3. Croco: Gatillo fácil (+10% de velocidad de ataque, x3), Ojo de mercenario (+6% de crítico, x2), Riel recargado (+1,5 s), Contrato letal (+30%), Ráfaga extra (4 balas), Chaleco de cuero (-6% de daño recibido, x2). Agucci: Filo de Gucci (+20% de daño crítico, x2), Paso apurado (Paso de Sombra -25% de cooldown), Sombra dócil (la Posesión drena la mitad), Pies ligeros (+7% de velocidad, x2), Sed de sombra (+2% de robo de vida, x2), Kunai lejano (+50% de alcance). Dúo: Té de los Valles (+15 de vida a los dos, x2) y Bastón templado (+8% de daño, x3) |
| 2026-11-13 | Salas, cambio contra la propuesta del GDD (pedido del grupo: el Tesoro daba casi lo mismo que un combate sin pelear, y "Combate" no tenía sentido frente a "Combate + mejora"). Ahora las puertas muestran el PREMIO, no la sala: Mejora (1 de 3), Oro (25 a 35 para cada uno) o Curación (40% de la vida y levanta a los caídos). Siempre dos premios distintos (pesos 50/30/20). Lo que hay adentro es sorpresa: Combate 60%, Élite 20%, Mimics 10%, Colonia de presos 10% (no se repite el mismo evento seguido, y la primera sala de cada escenario no es élite). Élite y eventos dan su premio además del de la puerta (élite: mejora extra; evento: su cofre). Se respeta lo decidido de que la mejora se ve en la puerta |
| 2026-11-13 | Tesoro escondido: en el 35% de las salas hay una roca agrietada con grietas doradas que laten. Se rompe con 3 golpes (el apuntado no la busca) y abre un pasaje a una sala de Tesoro extra, que no cuenta como sala del escenario. La puerta del pasaje aparece donde estaba la roca cuando termina la sala. Nunca en la última sala del stage |
| 2026-11-13 | IA enemiga más natural (pedido del grupo): los cuerpo a cuerpo (Talinorteano cegado, Soldado Agucci y el Mimic) zigzaguean al acercarse; después de pegar a veces retroceden un paso, a veces rodean al jugador y a veces vuelven a la carga; a veces encadenan un segundo golpe con aviso más corto (65%). Chances en cada `data/enemies/*.tres` (cegado: atrás 25%, rodear 35%, combo 20%; soldado: 35/40/15; mimic: 15/25/35). Turnos: como mucho 2 atacan a la vez al mismo jugador (3 en Difícil, en `data/difficulty.tres`); el resto lo rodea esperando. Los élites no esperan turno. Medido con bots: Normal queda tan difícil como antes |
| 2026-11-13 | Agucci (pedido del grupo: con el básico pegaba muchísimas veces): el combo arranca flojo y sube, cortes 9/12/16, patada 20, UZI 5 de 5. Lo fuerte está al final; cortarlo seguido no rinde. Actualizado en KITS_MVP |
| 2026-11-13 | Relevo Total del dúo (pedido del grupo: era inútil porque el compañero pegaba al aire): al lanzarlo, el compañero salta al lado del jugador con un golpe en área (50 en 3 m) y durante los 8 s pelea pegado a él, del lado hacia donde apunta, sin replegarse y al ritmo de un jugador. En la Lección, los golpes que copia Stewie pegan +30% |
| 2026-11-13 | Oro (pedido del grupo: una partida terminó con ~900). No subimos precios (el GDD dice que los de la tienda funcionan); bajamos lo que entra: Tesoro escondido 15% (antes 35%), bolsa de oro 15 a 25, cofres de evento 20 a 30 (el Tesoro sigue 50 a 80), 4 de oro por preso, y los élites extra (por dificultad o Desafío) pagan como un común. Medido: unos 350 a 470 en todo el Stage 1 aun encontrando todo |
| 2026-11-13 | Mejoras (pedido del grupo: se juntaban demasiadas): como máximo UNA por sala. La dan la puerta Mejora o Desafío, la élite (GDD) o un evento perfecto; si se juntan dos, se elige entre 4 opciones en vez de 3. "Evento perfecto": elegir bien el cofre (si sale el mimic, solo oro), salvar a todos los presos, etc. |
| 2026-11-13 | La puerta "Curación" sale (al grupo no le convencía). Entra "Desafío": la sala trae 1 élite más por oleada y 25% más enemigos, y paga una mejora a elegir entre 4. Pesos de las puertas: Mejora 45, Oro 35, Desafío 20 |
| 2026-11-13 | Elegir 1 de 3: las mejoras se ven en dorado y cálido ("MEJORA DE PERSONAJE") y los objetos en plateado y frío ("OBJETO", con cuántos ya tenés), cada carta con su etiqueta |
| 2026-11-13 | Diálogos del mundo en `data/texts/dialogos.json` (para editar sin tocar código), en rioplatense y con puteadas (pedido del grupo: "todo bien argentino"). Los usan los presos (hablan cada 2,5 a 4,5 s), la carreta, los Gronks del laberinto, el barranco, y algunos enemigos al aparecer (20%; el mimic siempre) |
| 2026-11-13 | Colonia de presos, más difícil (pedido del grupo): 35 s para liberarlos (cuenta regresiva en pantalla; los que quedan se los llevan), cada jaula tarda 2,5 s, oleadas más pesadas (3 soldados y 2 tiradores por oleada, con chamán y élites). Si salvan a todos: mejora de 4 y un objeto extra. El texto de la jaula desaparece al liberarlos |
| 2026-11-13 | Evento nuevo "Escoltá la carreta" (idea del grupo): una carreta con 3 Talinorteanos cruza la sala de sur a norte (~45 s si la empujan siempre); solo avanza con un jugador a menos de 6 m. Tiene 500 de vida y los enemigos la prefieren como objetivo. Llegan 2 enemigos cada 5,5 s (escalado, máximo 10 vivos). Si llega: cofre de evento y evento perfecto, y los enemigos que quedan se van. Si la rompen: hay que terminar de pelear y no hay premio del evento. Los de arriba hablan todo el viaje |
| 2026-11-13 | Evento nuevo "Laberinto de los Gronks" (idea del GDD): laberinto de 7 × 4 celdas armado con la semilla, que reemplaza las rocas de la plantilla; 5 Gronks dormidos (roncan). Se despiertan si pasás a menos de 2,2 m, o si pegás o esquivás a menos de 6 m. El cofre está a la salida; si nadie despertó a ninguno, es perfecto. Al abrir el cofre, los despiertos se van |
| 2026-11-13 | Evento nuevo "El barranco" (pedido del grupo: algo de plataformas): un barranco de 10 m cruza la sala; se pasa por piedras que se derrumban 0,9 s después de pisarlas y vuelven a los 4 s. Siempre hay un camino posible, más piedras sueltas (45%). Mientras esquivás estás en el aire. Caer: 15 de daño y volvés al último lugar seguro. Cofre del otro lado; perfecto si nadie se cayó |
| 2026-11-13 | Más eventos (pedido del grupo): lo que hay detrás de una puerta es Combate 40, Élite 15 y cada uno de los 5 eventos 9 (45% de eventos). No se repite el mismo evento seguido |
| 2026-11-14 | Eventos: hay que ganarlos (pedido del grupo). Si se pierde, no hay NINGÚN premio, ni el de la puerta. Ganar: Cofres sospechosos = abrir el bueno (si sale el mimic, se pierde y el mimic no deja nada); Presos = salvar a todos (el oro de los presos va todo al cofre del final); Carreta = que llegue; Laberinto = llegar al cofre despertando como mucho 2 Gronks (con un tercero se comen el cofre; contador en pantalla); Estampida = aguantar sin que caiga nadie. Si se gana: premio de la puerta y mejora de 4 opciones |
| 2026-11-14 | El barranco sale (al grupo no le convenció). Entra "La estampida": durante 40 s pasan manadas de 3 Gronks por carriles de lado a lado, cada una con aviso naranja (1,2 s); cada vez más seguidas (de 3 s a 1,4 s), y desde la mitad también de arriba a abajo y de a dos. Pisan por 30 y tiran para el costado. Se gana si no cae nadie (LORE: la estampida de Gronks pedida por error) |
| 2026-11-14 | Carreta (pedido del grupo: todos le pegaban a la carreta): cada enemigo decide cada 4 a 8 s si va por la carreta (40%) o por los jugadores (y ahí la ignora) |
| 2026-11-14 | Gronk (reportado por el grupo: te ponías atrás de una roca y se chocaba siempre): antes de cargar se fija si hay una roca o pared en el medio; si la hay, no carga y la rodea buscando un camino libre |
| 2026-11-14 | Eventos que terminan antes (pedido del grupo: no tenía sentido seguir con oleadas): en la Colonia de presos, cuando se libera a todos o se acaba el tiempo, se corta la pelea (no vienen más oleadas y los enemigos que quedan se van) y el evento se resuelve en el momento. Lo mismo con la carreta: si la rompen, el evento termina y los enemigos se van |
| 2026-11-14 | Presos liberados: antes de irse, cada uno tira 3 piedrazos (15 de daño) a los Aguccis cercanos. Liberarlos rápido también ayuda a pelear |
| 2026-11-14 | Laberinto con trampas (pedido del grupo: era muy fácil): 6 guillotinas en pasillos (caen cada ~2,2 s, cada una con su ritmo) y 4 zonas de pinchos (salen cada ~2 s), con aviso naranja antes; 25 y 20 de daño, y empujan. Si una trampa te pega, hace ruido y puede despertar Gronks |
| 2026-11-14 | IA del dúo más activa (pedido del grupo): el Maestro usa su Senda de habilidad cuando conviene (Bendición en pelea, Torbellino con enemigos encima, Niebla sobre el enemigo), si no tiene Senda tira el Bastonazo apenas tiene a alguien a tiro (antes pedía 2 en línea), y usa la Garrocha para entrar a la pelea. Stewie usa Fortaleza si lo rodean (atrae enemigos), Caparazón Bala, Manantial si alguien está herido, Caparazón si lo rodean 3 sin Senda, y rueda a través de los enemigos con Senda de esquiva |
| 2026-11-14 | Gronk y rocas (seguía pasando): antes de cargar mira el centro y los dos costados de su cuerpo; y si igual roza una roca, frena sin aturdirse. Contra paredes sigue estrellándose y aturdiéndose (GDD) |
| 2026-11-14 | Presos más accesibles (pedido del grupo: no lo podían ganar): cada jaula se abre en 1,5 s (antes 2,5), hay 45 s (antes 35), y cada preso liberado se queda peleando hasta que termina el evento (un piedrazo de 20 cada 1,2 s al Agucci más cercano) |
| 2026-11-14 | Gronk (pedido del grupo): si igual se choca una roca, vuelve a quedar aturdido como contra una pared. Sigue intentando no cargar contra rocas (mira el centro y los costados antes) |
| 2026-11-14 | Fase 5 aprobada por el grupo |
| 2026-11-14 | Lore (cambio del grupo): Yole Sajor es un mapache que habla, transa del mercado negro de Birig Bamba; berretinero, chamuyero, tira chistes bien argentinos y te descansa. Actualizado en LORE y GDD |
| 2026-11-14 | Fase 6, objetos especiales: los 10 del GDD con sus rarezas y precios (70/150/250/470) y la chance de rareza por visita del GDD, en `data/shop.tres`. Detalles que decidí: Statik se llena caminando (~25 m) y el rayo pega 30 a 3 enemigos; Kunai de repuesto explota con 35 en 2,5 m; el eco del Fragmento sale a los 0,25 s; la Corona te levanta a los 1,2 s, invulnerable 1,5 s, incluso jugando solo. Un "golpe común" es el que pegás atacando hace poco y sin haber usado una habilidad recién |
| 2026-11-14 | Mejoras de tienda de los kits (120): Tali "Ahora sí te entiendo" (GDD) sale con un animal fijo (Pájaros, Bichos o Gronk; el stock trae una variante al azar); Agucci "Shurikens de la sombra" (GDD): 3 shurikens de 15. Inventadas (el GDD no tenía): Croco "Contrato doble" (2 cargas del Tiro por Contrato) y dúo "Vínculo eterno" (el Vínculo llega a 14 m y da +15%). No salen en el elegir 1 de 3 |
| 2026-11-14 | Birig Bamba (placeholder con neón): suelo oscuro con tiras de neón rosa y cian, Salón Beláustegui en el norte (barra con Pocho el barman, mesas con Birigbambenses que se mueven al ritmo del bombo, cartel de neón y el cartel "Se prohíben los chistes sobre familiares"), puesto de Yole Sajor ("Mercado (negro)") al oeste, fuente al este, el Bombo y la nave a Talinorthland al sur. Todo late cada 0,6 s (LORE: el asteroide late como un tambor). En Birig Bamba no se pelea: se camina, pero no se ataca ni se usan habilidades (Pacto del Bombo) |
| 2026-11-14 | Tienda de Yole: cada jugador abre su propio panel arriba de su panel del HUD (W/S o cruceta, Enter/E o A/X para comprar, Esc/B para irse). El stock queda fijo durante la visita (si volvés a hablarle, es el mismo) y se renueva en la visita siguiente. La primera vez de cada visita Yole charla y después abre la tienda. Fuente: cura toda la vida, una vez por jugador y por visita; el que quedó afuera vuelve con 40% y no se puede curar (GDD) |
| 2026-11-14 | NPCs con charlas en `data/texts/npcs.json` (Yole Sajor, Pocho el barman, Bombisto del Consejo), con cuadro de diálogo y retrato placeholder (círculo de color con iniciales). Cambian según el personaje que les habla y la visita. Pocho y Bombisto son inventados para tener con quién hablar |
| 2026-11-14 | Recorrido: la pantalla de unión lleva a Birig Bamba; la nave lleva al Stage 1; al terminar el 1-3 se vuelve a Birig Bamba (visita 2, stock nuevo, fuente disponible), con la vida, el oro, los objetos y las mejoras de cada uno. En la visita 2, la nave muestra el cartel de fin del MVP (el Stage 2 llega después). "Jugar de nuevo" arranca una partida nueva desde Birig Bamba |
| 2026-11-14 | Laberinto (reportado por el grupo: a veces el camino quedaba fácil): se calcula el camino de la entrada a la salida, y ahí van el 65% de las guillotinas, la mitad de los pinchos y 2 de los Gronks dormidos |
| 2026-11-14 | Fase 6 aprobada por el grupo |
| 2026-11-14 | Fase 7, Gronk Gigante (números en `data/bosses/gronk_gigante.tres` y `data/enemies/gronk_gigante.tres`): 6.000 de vida (escala por jugador con el multiplicador de boss de la dificultad). Fase 1: carga (aviso 1 s, 35 de daño; el aviso termina donde va a chocar), pisotón de 5 m (30, cada 4 s como mucho) y rugido cada 16 s que llama 3 cegados (4 con 3 o más jugadores). Contra una columna: aturdido 3 s y +50% de daño (GDD); contra una pared, un porrazo de 1 s. Fase 2 (66%): ojos violetas, 2 cargas seguidas, rocas con círculo de aviso cada 7 s (a cada jugador y 2 al azar) y charcos de sombra al terminar cada carga. Fase 3 (33%): rompe las columnas, 3 cargas seguidas y onda de sombra cada 11 s (anillo violeta que crece con un hueco de 60°; la esquiva lo atraviesa). Cada cambio de fase: rugido de 1,6 s, invulnerable. No lo empujan ni lo aturden los golpes; el Llamado de Tali lo hace dudar (aturdido 2,5 s, cada 12 s como mucho). Al vencerlo: 60 de oro a cada uno, la sombra se le escapa y el Gronk queda libre |
| 2026-11-14 | Recorrido con boss: al terminar el 1-3 (y su objeto 1 de 3) aparece una sola puerta, "1-4 · Gronk Gigante". La arena tiene 6 columnas y nada más. Al vencerlo se vuelve a Birig Bamba |
| 2026-11-14 | Fase 7 aprobada por el grupo |
| 2026-11-14 | Fase 8, audio placeholder: lo generamos nosotros por síntesis (`tools/gen_audio.py`), así no hay problemas de licencia. 25 efectos (golpe, crítico, recibir daño, esquiva, disparo, muerte de enemigo, moneda, cofre, vasija, puerta, aviso de ataque, menús, curación, definitiva, rugido del boss y balbuceo de 5 sílabas para los diálogos) y 4 temas en loop: Talinorthland en dos capas (exploración con percusión tribal medio torpe, y combate, que entra cuando hay enemigos), Birig Bamba (bombo con aire de cantina) y boss. Suena solo, escuchando los eventos del juego; los avisos naranjas pitan bajito |
| 2026-11-14 | Luz por escenario (Fase 8; en `data/rooms/stage1.tres`): 1-1 Llanuras Gronk, tarde cálida; 1-2 Ruinas de Ciudad Derrumbe, atardecer dorado y polvoriento con sol bajo; 1-3 Bosque Tuerto, más verde y con niebla; 1-4 Gronk Gigante, luz baja y dramática con un tinte violeta de la sombra. Cada uno cambia sol, ambiente, niebla, saturación y contraste |
| 2026-11-14 | Intro de viñetas placeholder (~40 s, 8 viñetas de 5 s): el chiste en el Salón Beláustegui, la invasión de los Aguccis, el rescate de Tali, y el Croco juntando al equipo con una viñeta por personaje del MVP y su motivo (GDD), hasta Birig Bamba. El "dibujo" es un círculo de color con iniciales hasta que haya arte. Se ve la primera vez (se guarda en `user://intro.cfg`) y después se va directo a Birig Bamba. Enter / A pasa de viñeta y Esc / Start la saltea |
| 2026-11-14 | McoinIA básico (GDD, con sus números en `data/mcoinia.tres`): al terminar la partida, ganes o pierdas, se cobra 1 por escenario superado, 2 por élite, 8 por boss y 15 por ganar, ×1,5 en Normal y ×2 en Difícil; se muestra en el cartel final. Es del grupo (una sola cuenta por compu, en `user://mcoinia.cfg`). Se gasta en la "Casa de cambio McoinIA" de Birig Bamba: menú de dos columnas, General (las 6 del GDD) y Héroe (las 3 del personaje del que lo abre). Las compras se aplican desde la próxima partida. "Segunda opinión": en la pantalla de elegir, Q / RB vuelve a tirar las opciones (una vez por nivel y por partida) |
| 2026-11-14 | Arreglo (reportado por el grupo: no se podía salir del menú de McoinIA): con un menú abierto (tienda, McoinIA, elegir mejora, diálogo), Esc / Start cierra el menú en vez de pausar. El menú de McoinIA muestra cómo salir |
| 2026-11-14 | General Pipo y Capitán Champaka entran al MVP (pedido del grupo, cambia el alcance del GDD). Kits del documento "Kits de personajes" con los números del GDD, copiados a KITS_MVP; lo nuevo de la biblia, a LORE |
| 2026-11-14 | General Pipo, detalles que no estaban en los documentos: el cono de precisión mide 24° (12° para cada lado); el punto ciego es su izquierda en pantalla (±60° alrededor del costado izquierdo de donde apunta). La torreta aparece 1,8 m adelante, tiene 60 de vida, dura 12 s, tira 2 veces por segundo (10 de daño) a 12 m, prefiere a los marcados y los enemigos la pueden romper (prefieren a los jugadores); con 2 torretas, la tercera desarma la más vieja. Repliegue: 4,5 m hacia atrás (o hacia donde caminás), 1 carga cada 3 s, deja una mina que se arma en 0,5 s, salta a 1,6 m (50 en 2,5 m) y dura 15 s. Bombardeo: zona de 7 m donde apuntás (hasta 14 m), cae a los 1,5 s (la esquiva no lo cancela); 5 impactos en la zona, uno al azar en la sala y uno extra sobre cada marcado de la zona |
| 2026-11-14 | Capitán Champaka, detalles: el Manotazo es un abanico de 140° y 2,7 m, un golpe cada 0,53 s (1,6 s el combo); la onda del tercero (3 m) solo empuja. Abrazo: agarra al enemigo más cercano a 2,8 m (si no hay nadie, no gasta el cooldown); al Gronk Gigante no lo levanta, solo lo aprieta. Si hay un Tali en Furia cerca, lo prefiere a él. Panzazo: 4 m en 0,38 s, 15 de daño y empuje a lo que toca, al caer cura 8 a los aliados a 3 m; recarga 5 s. Floración: zona de 6 m centrada donde está al usarla (no lo sigue); cura 8 por segundo, revive al instante a los caídos que estén adentro y deja lentos y confundidos a los enemigos. El hongo gigante se dibuja atrás para no taparlo |
| 2026-11-14 | Confusión (Floración): el enemigo confundido le pega a otros enemigos (sus ataques buscan al enemigo más cercano). Marca Táctica: +20% de daño de los jugadores y, si el Croco cobra su Recompensa con el élite marcado, el oro es el doble (sinergia del documento de kits) |
| 2026-11-14 | Mejoras de Pipo y Champaka: 12 por personaje (las 3 del documento de kits más 9 nuestras) y una de tienda cada uno: "Refugio del Bosque Tuerto" (documento de kits: los aliados al lado de una torreta quedan ocultos para los enemigos lejanos) y "Micelio por todos lados" (nuestra: Floración 40% más grande). McoinIA de Héroe: Pipo (torretas +2 s, Marca +1 s, mina +15% por nivel) y Champaka (hongos +10%, Abrazo +0,5 s, Floración +1 s por nivel) |
| 2026-11-14 | Easter egg de la cabaña: si alguien juega con Pipo, el Pipo de la cabaña no está. Cuando el jugador Pipo llega a la puerta, se abre y sale el Líder Supremo con su corona; charla un poco y le regala la Corona del Líder Supremo (si ya la tenía, la torreta de siempre). Los demás encuentran la puerta cerrada ("la llave la tiene el General"). La intro suma una viñeta para Champaka y otra para Pipo |
| 2026-11-14 | Arreglo (reportado por el grupo: se crasheaba jugando con Pipo): la lista de torretas se limpiaba con filter(), que devuelve una lista sin tipo. Mismo error escondido en el Caparazón Bala de Stewie; arreglados los dos |
| 2026-11-15 | Recorrido nuevo (pedido del grupo): se pasa de sala en sala SOLO por salas de combate. Detrás de cada puerta (que muestra Mejora u Oro) hay un combate sorpresa: normal (50%), élite (25%) o **aguante** (25%). Los eventos (cofres sospechosos, presos, carreta, laberinto, estampida) pasan a ser **Desafíos de ida y vuelta**, como las grietas de Gunfire Reborn: al terminar una sala, con 45% de chance aparece además una puerta de Desafío (a la derecha). Se entra, se juega y, ganes o pierdas, se vuelve a la MISMA sala (como estaba, con sus puertas). Ganar da una mejora de lujo (elegir entre 4), el cofre del evento y, en los presos, el objeto si se salvan todos; perder no da nada. No repite el mismo desafío seguido. No cuenta como sala del escenario. El Desafío ya no es un premio de puerta |
| 2026-11-15 | Sala de aguante (en `data/rooms/stage1.tres` y `stage1_survival.tres`): 40 s; llegan tandas sin esperar a que mueran (cada 2,2 s, hasta 1,3 s al final), con un máximo de 12 enemigos vivos con 1 jugador (+25% por jugador). Al terminar el tiempo, los que quedan se van corriendo. Como vienen muchos, cada uno suelta oro con 30% de la chance normal. Cuenta regresiva arriba |
| 2026-11-15 | Economía con los desafíos: como ahora son salas DE MÁS (antes reemplazaban un combate), el cofre de los eventos paga menos: 12-18 / 20-30 / 32-48 según el escenario (antes 20-30 / 35-50 / 55-80) |
| 2026-11-15 | Laberinto (pedido del grupo): las trampas no tienen aviso naranja; solo una pista chiquita (la cuchilla tiembla, los pinchos asoman la punta). Los Gronks dormidos se ubican dentro de la celda en un lugar que deja pasar de cualquier entrada a cualquier otra sin acercarse a menos de 2,55 m (radio de "pasar pegado" + margen); si la celda no lo permite (pasillos rectos y angostos), ahí no va un Gronk |
| 2026-11-15 | Mimic (pedido del grupo, castigo por elegir mal): el doble de grande, 700 de vida, mordisco más rápido (aviso de 0,35 s) y con más alcance (3,6 m, 120°), 24 de daño, combo más seguido. Si te alejás, escupe un abanico de 5 proyectiles (60% del daño cada uno, cada 3,2 s) con aviso naranja en cono |
| 2026-11-15 | General Pipo (pedido del grupo: pegaba muy fuerte): Bláster 32 → 24, crítico del cono 30% → 20%, torreta 10 → 7 por tiro. La pasiva Marca Táctica se reemplaza por **Racha de Cuartel**: cada tiro del Bláster que acierta suma +5% de daño a los siguientes, hasta +50%; si un tiro se pierde (llega al final sin pegarle a nada) vuelve a 0. Pegarle a una vasija no suma ni corta. La torreta le tira al último enemigo que acertó Pipo. Se va la sinergia Pipo + Croco (oro doble con Marca). Mejoras que cambian: "Racha de veterano" (tope +75%) y "Pulso firme" (fallar baja la racha a la mitad); McoinIA "Disciplina de cuartel" (+5% de tope por nivel) |
| 2026-11-15 | Premios al revés (pedido del grupo: las mejoras pesaban mucho más que los objetos y se juntaban demasiado rápido): la puerta "Mejora" pasa a ser "Objeto" (rombo plateado) y la élite da objeto asegurado; si se juntan dos fuentes, objeto de lujo (1 de 4). Al cerrar cada escenario se elige una **mejora** (1 de 3) además del oro de siempre. Los Desafíos dan mejora de lujo (1 de 4) y **nada de oro**: adentro no cae oro de ningún lado (cofre, enemigos, presos) y no hay vasijas |
| 2026-11-15 | Desafíos como un mazo (reportado por el grupo: la carreta no salía nunca): las probabilidades estaban bien (20% cada uno), era mala suerte. Ahora salen todos antes de repetir alguno, y al empezar otra vuelta no repite el último |
| 2026-11-15 | Colonia de presos (pedido del grupo): las 4 jaulas se reparten por toda la sala, a 14 m como mínimo entre sí (si no entran, lo más separadas posible), lejos de la entrada, de las rocas y del cofre. Al liberar a todos arranca la defensa: 20 s con una súper oleada de golpe (5 soldados, 3 tiradores y 1 chamán, escalados por jugadores) y tandas cada 2,5 s (hasta 16 vivos con 1 jugador); al terminar, los que quedan se van y aparece el cofre. Si se acaba el tiempo antes de liberarlos, se pierde como antes |
| 2026-11-15 | Capitán Champaka (pedido del grupo: estaba muy fuerte): el combo de 3 se reemplaza por el **Aplauso de Papá**, un golpe solo de 45 cada 1,25 s (antes 82 cada 1,6 s), en abanico de 140° y 2,7 m, con hitstop pesado; la onda que empuja sale en cada aplauso. Los hongos curan 5 (antes 20); "Hongos gorditos" ahora duplica (10). "Onda expansiva" baja a 15 de daño (ahora sale en cada aplauso). "Panza fértil" no deja hongo si no hay pelea (sala o evento terminados) |
| 2026-11-15 | Tali (pedido del grupo): si se transforma con la definitiva (La Bestia), le queda un Revoleo gratis, sin tener que cargar la barra de nuevo. Si la Furia llega sola (por pegar o recibir), el Revoleo hay que cargarlo como siempre. El Revoleo gratis se pierde al terminar la Furia |
| 2026-11-15 | Lo que dejan los personajes en el piso (minas, torretas, hongos de Champaka, zonas, señuelos, nubes, etc.) se borra al cambiar de sala y al entrar o volver de un Desafío (reportado por el grupo: la mina de Pipo aparecía en la sala siguiente) |
| 2026-11-15 | General Pipo, torretas (pedido del grupo, opción 1): recarga 12 s (antes 14) y duran 26 s (antes 12), así se llega a tener 2 a la vez y 3 con "Otra torreta" |
| 2026-11-15 | Gronk Gigante (pedido del grupo: le faltaba presencia): inmune al aturdimiento de los jugadores (tiro y tropezón de suerte de Tali, pájaros y bichos del Llamado, Aplastón, Piedra de la suerte); solo el Gronk del Llamado lo hace dudar (2,5 s, cada 12 s), y se sigue aturdiendo contra columnas y paredes. Ruge y llama enemigos en todas las fases: cada 12 s (antes 16, solo fase 1), 4 por vez (5 con 3 o más jugadores), si hay 6 o menos; desde la fase 2 vienen también Honderos cegados. Pisotón: aviso de 0,55 s (antes 0,9). Fase 3: aparece un **cristal de sombra** violeta (500 de vida, +25% por jugador extra) en la esquina más lejos del boss, unido a él por un hilo; mientras esté, lo cura 40 por segundo sin pasar del 50% de su vida, y nunca vuelve a una fase anterior. El apuntado no lo busca (como las vasijas), pero cualquier golpe lo rompe |
| 2026-11-15 | Estampida (pedido del grupo: era fácil): sin aviso naranja, las manadas entran corriendo desde 8 m afuera de la sala con un temblor y un rugido bajito. 5 Gronks por manada (antes 3), cada 2,4 s al principio hasta 1 s al final (antes 3 a 1,4), carriles de costado y de arriba a abajo desde el principio y manada doble más seguido. Los carriles llegan hasta las esquinas, y el 45% pasa justo por donde está un jugador (ya no hay esquina segura) |
| 2026-11-15 | Menos opciones al elegir (pedido del grupo): mejoras y objetos se eligen entre 2 (antes 3), y los de lujo entre 3 (antes 4). Los números están en `data/rooms/stage1.tres` (`upgrade_options`, `upgrade_options_bonus`) |
| 2026-11-15 | Agucci (pedido del grupo: seguía siendo el más fuerte de lejos): combo de Katana y Plomo ~25% más lento (1,4 → 1,8 s). Paso de Sombra pasa a ser de movilidad: kunai 40 → 12; el corte del viaje hace 20 + 3 por metro recorrido (tope 55; antes 90 fijo); al llegar da **Impulso de sombra** (+30% de velocidad 2 s); cooldown 8 → 6 s para usarlo más seguido |
| 2026-11-15 | Laberinto (reportado por el grupo: la IA del Maestro / Stewie le pegaba a un Gronk dormido al pasar y se perdía): el apuntado, las IA y las torretas no buscan enemigos dormidos, y los golpes del cuerpo que va solo no los tocan. Si el jugador le pega a uno a propósito, se despierta como siempre |
| 2026-11-15 | Maestro, carga del Bastonazo (pedido del grupo: no se veía nada): mientras carga aparece una línea de chi celeste claro en el piso, con el largo y el ancho de la onda, que se pone más fuerte y más ancha con la carga. El Maestro titila de ese color, cada vez más rápido, y al llegar a la carga completa hay un destello en el piso y un "pling" |
| 2026-11-15 | Carreta (pedido del grupo: el trayecto era corto y a veces ni le pegaban): camino en zigzag por toda la sala, de 51,5 m (antes ~18 m), espejado al azar, con huellas en el piso que muestran por dónde va. Va un poco más rápido (0,65 m/s, antes 0,45): empujándola siempre tarda ~80 s (antes ~40 s). El camino está en `data/rooms/stage1.tres` (`cart_path`) |
| 2026-11-15 | Gronk Gigante: el cristal cura más (pedido del grupo: que romperlo sea casi obligatorio, sin exagerar). Ahora cura 1,2% de la vida máxima por segundo (72 con 1 jugador, antes 40; escala con los jugadores), sin pasar del 50%. Arreglo (reportado: el boss parecía arrancar con daño): la vida estaba llena, pero con 2 o más jugadores el texto de la barra era más ancho que la barra, el fondo se estiraba y el relleno quedaba corto. Ahora la barra tiene ancho fijo y el relleno es proporcional |
| 2026-11-15 | Corona del Líder Supremo (reportado por el grupo: no se sabía qué hacía): el Líder lo explica al dártela ("si te voltean, te levanta una vez"), el cartel lo repite, y en el panel del jugador aparece "Corona lista" en dorado mientras no se haya usado. El efecto es el de siempre: una vez por partida, al caer, te levantás solo con el 40% de la vida |
| 2026-11-15 | Escudos visibles (reportado por el grupo: no se notaba quién tenía escudo): el que tiene escudo (jugador, compañero o enemigo) lleva una burbuja celeste translúcida que destella cuando absorbe un golpe y se apaga más cuanto menos le queda; al romperse, un aro y "¡Escudo roto!". En el panel del jugador, la barra de vida muestra un tramo celeste y "+N escudo"; en las barritas sobre la cabeza, una franja celeste (y se ven mientras haya escudo). Celeste claro porque no choca con los colores reservados |
| 2026-11-15 | Dificultad por escenario (pedido del grupo: que se complique a medida que avanzás). Además de la cantidad (+15% por escenario, que ya estaba): vida de los enemigos +30% en el X-2 y +60% en el X-3, daño +15% y +30% (también trampas y estampida), y escudo de 35% de su vida en el 20% y el 35% de los enemigos. El boss no escala; los que llama usan lo del X-3. Al entrar a un escenario nuevo, un cartel avisa cuánto suben. Números en `data/rooms/stage1.tres` (`scenario_*`) |
| 2026-11-15 | Kits de Yole (pedido del grupo: mejoras únicas en la tienda, más especiales que las de premio). Uno transformador por personaje, a 220, que solo se compra ahí y nunca sale en las elecciones: Katana de Yole Sajor (ejemplo del grupo: sin UZI, el cuarto golpe es un dash de 4,5 m con el daño de la ráfaga), Piedra bumerán (Tali), Señuelo pistolero (Croco: dura el doble y dispara 60% de la pistola 2 veces por segundo), Bastonazo en abanico (Maestro: 3 ondas a ±22°), Torretas con patas (Pipo: siguen a 2,6 m detrás) y Aplauso sísmico (Champaka: 360°, 130% de alcance, 80% del daño). La tienda muestra el kit de Yole y la mejora de kit de siempre, marcados como únicos |
| 2026-11-15 | Objetos especiales nuevos en la tienda de Yole (pedido del grupo: "inventate más, que sean especiales"): Botas de Cartero (común: +25% de velocidad 1,5 s después de esquivar), Trébol de cuatro Gronks (raro: 10% de que un golpe enemigo no te toque), Mate de Birig Bamba (raro: al terminar cada sala te curás 15%), Diente del Gronk Gigante (épico: +20% a élites y bosses) y Capa de Yole (legendario: escudo de 30% de tu vida al bajar del 30%, una vez por sala). Quedan 15 objetos especiales |
| 2026-11-15 | Enemigo nuevo, Cobrador Agucci (pedido del grupo: un ladrón con una bolsa de oro, como misión aparte dentro de la sala). Junta "impuestos" para pagarle a Fadied el crédito de los Aguccis (lore). Sale en el 30% de las salas de combate, élite o aguante (no en desafíos ni en el boss), a los 6 s, lo más lejos posible del grupo, con un cartel. 420 de vida (escala como los demás), 4,4 m/s, no pega: se escapa zigzagueando y gasta. Tiempo: 20 s, a la vista arriba de su cabeza con un aro dorado en el piso para no perderle el rastro. Si lo bajan: 30 de oro para cada uno; si no: "¡Se fue con la plata!". No frena las oleadas ni el final de la sala. Números en `data/rooms/stage1.tres` (`thief_*`) y `data/enemies/cobrador_agucci.tres` |
| 2026-11-15 | NPC nuevo, el Agucci tenebroso (pedido del grupo). Detalles nuestros: sale en una sala de combate, élite o aguante elegida al azar entre el X-2 y el X-3, al terminarla (después de los premios), a un costado. La ofrenda es por jugador (cada uno una vez) y el objeto es genérico al azar (como "objeto aleatorio"). Los golpes que llegan juntos (perdigones, combos) cuentan como un solo toque; tranquilo no recibe daño. Peleando: 1.500 de vida, 5,2 m/s, golpe de 14 con 0,3 s de aviso y 0,35 s de recuperación, rayo de 24 m cada 5 s (×2,4), 3 bombas de veneno cada 6 s (charco de 8 por segundo, 4 s) y saltos de sombra de 4 m cada 2,6 s. El cofre bueno da un objeto especial de Yole a cada jugador (uno que no tenga); el del mimic no tiene pistas. Oro de consuelo del mimic: 40 para cada uno. El veneno es verde amarillento (no choca con el verde agua de la curación) |
| 2026-11-16 | Objetos con efecto (pedido del grupo: más objetos, al estilo Risk of Rain 2, que le vengan bien a cualquier personaje). 12 nuevos que se suman a los 12 de estadísticas en las mismas elecciones (ver GDD, "Objetos con efecto"). Nombres y números nuestros. Los efectos que salen de un golpe no disparan otros (no hay cadenas infinitas). Cada objeto tiene un ícono placeholder (color y dos letras) hasta que haya arte. La rareza queda para más adelante |
| 2026-11-16 | Menú de Opciones (pedido del grupo). Se abre desde la pausa con X o E y lo maneja cualquier jugador. Tiene volumen general, de música y de efectos (de a 10%, con buses de audio separados), calidad gráfica (baja, media o alta), pantalla completa, sacudida de cámara (0 a 100%, de a 25%; por Remote Play puede marear), números de daño (sí / no) y vibración del joystick (sí / no). La vibración es nueva: el joystick vibra un toque al recibir un golpe, más fuerte si el golpe es grande. Todo se guarda en `user://settings.cfg` |
| 2026-11-16 | Pantalla de estadísticas (pedido del grupo). Sale al perder y al ganar el stage (antes de volver a Birig Bamba). Una columna por jugador con daño hecho, enemigos y élites, daño recibido, caídas y oro juntado. Abajo van los objetos y las mejoras como íconos chiquitos (placeholder: cuadrado de color con dos letras; los repetidos se juntan con "x3"; los especiales llevan el borde de su rareza y los kits de Yole un borde dorado). Pasando el mouse se ve el nombre y qué hace. Con 2 o más jugadores hay premios en joda: El que más pegó, Exterminador, Esponja de golpes, El más torpe y Rata del oro. El daño cuenta el golpe entero aunque se pase de la vida que le quedaba al enemigo |
| 2026-11-16 | Diálogos de Birig Bamba (pedido del grupo: todos los personajes tienen que tener charla con Yole, y varias). Yole: 3 a 4 charlas por personaje, incluidos Pipo y Champaka, que no tenían; menciona los kits de Yole, el Agucci tenebroso y el Cobrador. Pocho el barman y el Consejo del Bombo también tienen charla para los 6. La primera charla sale primero y después rotan cada vez que le hablás |
| 2026-11-16 | Stewie (o el Maestro, el que no manejes) en Birig Bamba (pedido del grupo: que no ande pegado): pasea solo por la tienda de Yole, la fuente, el bombo, la barra y las mesas, a paso tranquilo. A veces se queda mirando ("¡Lechuga!"), baila dando vueltas y saltando, o se echa una siesta (se aplasta y dice "Zzz..."). El Maestro tiene sus propias frases (medita, desconfía del bombo). En Talinorthland vuelve a pelear como siempre |
| 2026-11-16 | Logros (pedido del grupo). Son 17 y del grupo, como la McoinIA: se guardan en la compu (`user://logros.cfg`, textos en `data/texts/logros.json`). Cubren una sala ganada, el Gronk Gigante, romper el cristal, la ofrenda, vencer al Agucci tenebroso, abrir su cofre bueno, bajar al Cobrador, ganar cada desafío bien (presos todos, laberinto sin despertar a nadie, cofre bueno, carreta, estampida), 10 objetos en una partida, comprar un kit de Yole, la corona, 500 de oro en una partida y caer 3 veces. Al desbloquear uno sale un cartelito arriba a la derecha. En Birig Bamba hay una cartelera al lado de la entrada con todos (los que faltan dicen cómo se consiguen). Los tests nunca guardan logros |
| 2026-11-16 | Efectos de golpe (pedido del grupo): chispas al pegar (más grandes y doradas en los críticos, rosadas cuando te pegan a vos), una nubecita violeta cuando muere un enemigo (la sombra lo suelta) y polvo al esquivar. Con pools de partículas |
| 2026-11-16 | Modelos placeholder de enemigos (pedido del grupo: ver el juego más "modelado" mientras se diseñan los personajes). Personajes CC0 de KayKit (Adventurers), animados (quieto, caminar o correr, ataque sincronizado con el aviso naranja, golpe recibido y muerte), teñidos más apagados que los jugadores (los Agucci con tinte de sombra). Soldado: caballero con espada; Tirador: pícaro con ballesta; Chamán: mago con bastón; Talinorteanos cegados y Honderos: bárbaros; Cobrador y Agucci tenebroso: pícaros encapuchados. Los Gronks, el Gronk Gigante y el mimic quedan con formas simples (KayKit no tiene bestias). Los jugadores siguen siendo cápsulas hasta que lleguen sus modelos. El modelo de cada enemigo se elige en su `.tres` (`model_path`, piezas a esconder, tinte, escala, animación de ataque); si se borra, vuelve la forma simple |
| 2026-11-16 | Escenarios más vivos (pedido del grupo): decoración por escenario con modelos CC0 de KayKit (Medieval Hexagon) y columnas de piedra nuestras. 1-1 Llanuras: rocas, arbustos y algunos árboles; 1-2 Ruinas de Ciudad Derrumbe: columnas rotas, cajas, barriles, tablones; 1-3 Bosque Tuerto: muchos árboles, troncos y arbustos. Árboles grandes afuera de las paredes y en los bordes (chocan, como las rocas); adentro solo detalles chicos que no chocan, y nunca en la entrada ni en las puertas. Teñidos para que combinen con el estilo semirrealista. No hay decoración en el laberinto ni en la estampida, y en el boss solo afuera. La calidad baja pone la mitad |
| 2026-11-16 | Arreglos del playtest: los modelos de los enemigos estaban al revés (caminaban en moonwalk y pegaban de espalda); ahora miran para donde van. Carreta: 800 de vida (antes 500, se rompía fácil). Huevo de Gronk: el escudo dura 3 s y cada muerte lo renueva (estaba muy fuerte). Hongo quietito: solo cura con pelea (al terminar la sala te quedabas quieto y te curabas todo) |
| 2026-11-16 | Economía y dificultad solo (playtest del grupo: Croco solo terminó con ~690 de oro juntado, sin caer y recibiendo 536 de daño en todo el stage). Oro del Stage 1 ~30% menos en todas las fuentes (enemigos 1-3, élites 14, vasijas 1-4, cofre del tesoro 35-55, bolsa de oro 10-18, fin de escenario 20, boss 45, Cobrador 20). Jugando solo, los enemigos pegan +10% en el X-2 y +20% en el X-3 (encima del escalado por escenario). No se toca al Croco hasta ver cómo les va a los personajes cuerpo a cuerpo |
| 2026-11-16 | Carreta (playtest del grupo: seguía muy difícil, "de un segundo a otro se hace incontrolable"): llegan enemigos cada 7 s (antes 5,5) y hay como máximo 7 vivos (antes 10); la carreta tiene 1.000 de vida (antes 800); el camino mide ~44 m (antes 51,5; ~68 s empujándola siempre); cada enemigo elige ir por la carreta el 30% de las veces (antes 40%) |
| 2026-11-17 | Prueba de HUD con los diseños del grupo: paneles con tema para Champaka, Pipo, Agucci y Tali (Normal y Furia, cambia solo). Retrato redondo y 4 íconos (golpe común, habilidad, esquiva, definitiva) recortados de los diseños; marco, brillo y barras con los colores de cada uno. La barra de vida sigue en el color del jugador para que en co-op se sepa de quién es cada panel. Croco y el Maestro usan el panel de siempre hasta que tengan arte |
| 2026-11-20 | Arreglos del grupo: (1) en Birig Bamba, las cajas de adelante del puesto de Yole pasan a los costados (Champaka, el más grande, se trababa en el pasillo). (2) La definitiva no carga la barra mientras está en uso (rayo del Croco, Noche del Agucci, Floración, bombardeo de Pipo, Relevo Total y la Furia que da La Bestia de Tali). (3) Solo los que están en pie levantan a los caídos: un caído ya no levanta a otro, y la Floración de Champaka solo revive si Champaka está en pie |
| 2026-11-20 | Objetos de sala con rareza y niveles (documento del grupo "Objetos, mejoras y reliquias"). 37 objetos: 18 comunes, 12 raros y 7 legendarios. Rarezas 60/32/8 por opción; niveles hasta Lv 3 (legendarios Lv 2); el nivel nuevo reemplaza al anterior y al máximo no aparece más. Valores del documento: Cuerno de Gronk 3,5/7,5/12%, Fragmento de cristal corrupto 5/12/19%, Sable Ceremonial Sombrío 15/35%, Ojo del Tuerto 5/11/17%. Stats nuevas: daño de habilidades (todo lo que no es golpe común) y evasión (tope 25%). El resto de los valores son nuestros (tabla en el GDD). En las elecciones el nombre muestra "Lv N" y el color de la rareza; en la pantalla final, el ícono muestra el nivel |
| 2026-11-20 | Black Market (documento del grupo): la tienda de Yole vende reliquias comunes (75), raras (150) y legendarias (550); "Épico" desaparece. Reliquias de personaje: legendarias = kits de Yole, "Ahora sí te entiendo" y Bolsa de Piedras (nueva); raras = las mejoras de tienda de siempre. Mystery Box a 125 (20% maldita, 72% rara, 8% legendaria; cambio del grupo sobre el documento) con 6 malditas que bajan una estadística como un común Lv 2. Oro inicial 125. Reliquias nuevas del documento: Ejecutor, Venenoso (3 por carga cada medio segundo), Aplausos del público, Mira temblorosa, Dieta talinorteana, Espada sedienta (+10 a las habilidades, +30 después de 50 muertes, con aviso), Dado cargado de Yole (un tiro gratis por elección), Imán de Cobrador, Barro en las botas, Guantes livianos, Mano firme, Ojo para las vasijas, Hongos de la suerte, Hongo para compartir (el que brota no hace otro, así no hay hongos infinitos). Botas de Cartero pasa a rara (+40% 2 s). Rocambulado (cambiar la habilidad fuerte por la de otro personaje) queda pendiente |
| 2026-11-20 | Mejoras de personaje con niveles (documento del grupo). Fuera las genéricas (+daño, +vida, +velocidad, +crítico, robo de vida, reducción). Sets: Tali 16 (los ejemplos del documento: Racha de suerte 4/3/2, Piedra que rebota 1/2/3, Suerte encadenada 1/2/3, Rebogronk +10/20/35% y rebote en la pared, Tropezón largo, Revoleo blindado 20/30/40 de escudo que se gasta en 15 s, Garras largas, Bichos infecciosos y Pájaros que regresan como únicas, más las que ya tenía pasadas a niveles), Croco 17, Agucci 15, Pipo 15, Champaka 15 y el dúo 18 Sendas + 5 (Ojo para las vasijas, Vínculo fuerte, Relevo ágil, Chi concentrado, Caparazón cómodo). Valores por nivel en `data/upgrades/character_upgrades.tres` y tablas en KITS_MVP |
| 2026-11-20 | Objetos de sala (pedido del grupo: "salió mucho raro"; vuelve el Épico con la lógica del documento). Rarezas por opción: 60% común, 25% raro, 11% épico, 4% legendario (antes 60/32/8). Épico y legendario llegan a Lv 2; común y raro, a Lv 3. Pasan a Épico (decisión nuestra): Ukelele de cantina y Petardo de Birig Bamba (eran raros; ahora Lv 1/Lv 2 = rayo a 3/4 con 60/80%, explosión 30/50) y Reloj de arena, Tótem de Talinorte Centro y Energía del Bombo (eran legendarios, mismos números). Quedan 18 comunes, 10 raros, 5 épicos y 4 legendarios. Color del Épico: lila, solo en la interfaz (en el mundo el violeta sigue siendo la sombra). |
| 2026-11-20 | Mystery Box (reportado por el grupo: tiraron varias y nunca salió una maldita). Las chances estaban bien (simulado: 19% maldita en 5000 tiradas), fue mala suerte; para que se sienta lo que dice, ahora sale de un mazo de 25 boletos por jugador (5 malditas, 18 raras, 2 legendarias) mezclado con la semilla de la partida, que se rearma al vaciarse. Se arregló además un error: la reliquia de tu personaje nunca podía salir de la caja (la lista era de un tipo fijo y se descartaba). Ahora la rara o la legendaria pueden ser generales o de tu personaje (la rara de tienda o el kit de Yole), nunca de otro. No encontramos de dónde salió una reliquia de Tali jugando con Champaka: la caja y la tienda ya filtraban por personaje; se agregó un test que abre 40 cajas con Champaka. |
| 2026-11-20 | Pausa (pedido del grupo: con dos botones se perdía una partida entera): B / Retroceso ya no sale directo a la pantalla de unión; pregunta "¿Abandonar la partida?" (A / Enter sí, B / Esc no). |
| 2026-11-20 | Croco, Tiro por Contrato (pedido del grupo: pegaba mucho): 50 a 140 según la carga (antes 60 a 180). |
| 2026-11-20 | Tabla de lo juntado (pedido del grupo): Tab (teclado) o Back / Select (joystick) abre una tabla con los objetos (con nivel), las reliquias (generales y de tu personaje) y las mejoras de ese jugador; pausa a todos. Con stick, cruceta o WASD se mueve un seleccionador y abajo se lee el nombre, la rareza y qué hace; con el mouse alcanza con pasar por arriba. Se cierra con Tab / Back, B / Esc o Start. La pantalla de estadísticas del final usa los mismos datos (y ahora muestra el nivel de las mejoras). |
| 2026-11-20 | Maestro y Stewie (pedido del grupo: la definitiva siempre en R1): el Cambio pasa a Y / Triángulo (R en teclado) y el Relevo Total va en el botón de definitiva (RB / R1, Q en teclado), con la barra llena. Antes: Cambio en RB y Relevo con Y + RB. |
| 2026-11-20 | Agucci tenebroso (reportado por el grupo: la IA del Dúo le pegaba y lo terminaba provocando): mientras está tranquilo, las IA (compañero del Dúo, torretas) no lo toman de objetivo, y solo cuenta como "toque" un golpe de un jugador (no los del compañero, torretas ni invocaciones). |
| 2026-11-20 | Gronk Gigante flotando (reportado por el grupo: quedó levantado del piso y pasaba por arriba de las paredes). Los personajes y enemigos se mueven "flotando", sin gravedad; un choque contra una esquina o una pared bajita los podía subir y no volvían a bajar. Ahora todos vuelven a la altura del piso después de moverse. |
| 2026-11-20 | Agucci invisible (reportado por el grupo: a veces después del dash quedaba metido en el piso o desaparecía hasta volver a dashear). Si algo cortaba el Tajo de sombra o el Disolverse a la mitad (entrar en Posesión, caer, la Corona), nunca volvía a aparecer. Ahora tiene un seguro: pasado el tiempo del dash, vuelve a aparecer y a chocar con las rocas sí o sí. |
| 2026-11-20 | Salas de oro (pedido del grupo: que elegir la puerta de Oro valga la pena): la bolsa pasa a 30-42 de oro para cada uno (antes 10-18) y sube 15% por escenario. |
| 2026-11-26 | Registro de balance (pulido, pedido del grupo: ver con números lo que "pega mucho"). Cada partida guarda un JSON en la carpeta del juego (`%APPDATA%/Godot/app_userdata/TalinortIA/registros/`) al ganar, perder o abandonar: por jugador, daño hecho por fuente (golpe común, habilidades y esquiva, definitiva, compañero del Dúo, cada objeto y cada reliquia con efecto), daño recibido por enemigo o trampa, caídas (en qué sala y quién), oro ganado y gastado, y cada elección con la sala donde se hizo; por sala, cuánto duró, daño recibido y caídas. `python tools/resumen_registros.py` junta todos y muestra promedios por personaje, los objetos y reliquias que más pegan, los enemigos que más pegan y las salas donde más se cae. "Golpe común" vs "habilidades" usa la misma regla que Mano firme (atacando hace poco y sin habilidad reciente). Las reliquias que suman daño a otro golpe (Espada sedienta, Diente) no se separan. Con los tests nunca se escribe. |
| 2026-11-26 | Consejos de la primera vez (pulido). Un cartelito arriba a la derecha, 7 s, sin frenar el juego, que sale una sola vez en la compu (`user://consejos.cfg`; textos en `data/texts/consejos.json`): la tabla de lo juntado (primera sala), las puertas, la puerta de Desafío, las rarezas de objetos, las mejoras, alguien que cae (cómo levantarlo), la tienda de Yole y la Mystery Box, el Cobrador Agucci, el Agucci tenebroso, el cristal del Gronk Gigante y la definitiva lista. En Opciones, "Consejos de la primera vez": se apagan, y al volver a prenderlos salen todos de nuevo. |
| 2026-11-26 | Rendimiento (pulido). Nuevo `tools/benchmark.gd`: 4 jugadores (Tali, Croco, Agucci, Champaka) en combate, aguante, estampida y boss, con cada preset, sin vsync; mide promedio, 1% bajo (los tirones), llamadas de dibujo, objetos y enemigos, y avisa de los cuadros de más de 25 ms. Correrlo en la compu del anfitrión: `Godot_..._console.exe --path . -s tools/benchmark.gd`. En una RTX 4060 todo da más de 190 fps de promedio. Encontró y se arregló: (1) el primer enemigo de cada tipo tardaba 40 a 100 ms en aparecer (cargaba el modelo en plena pelea): ahora se precargan todos al entrar al stage (`Prewarm`), y el 1% bajo del aguante pasó de 47 a ~100 fps; (2) una bala de un enemigo que ya había muerto rompía el pool de proyectiles; (3) los comentarios al aire de los enemigos y la aparición del Cobrador tiraban error si se cambiaba de sala antes. Riesgo anotado: la sala de aguante llega a ~1.150 llamadas de dibujo con 24 enemigos (cada modelo con contorno); si en una PC media da menos de 60, el siguiente paso es simplificar el contorno de los enemigos. |
| 2026-11-26 | Feel y audio (pulido). Todo sintetizado por nosotros (`tools/gen_audio.py`; los sonidos de antes no cambian). Golpes con variantes al azar (3 del común, 2 del pesado) para que no suene siempre igual. Sonido propio por arma y habilidad: Croco escopeta / pistola / rifle, carga y disparo del Tiro por Contrato; Agucci cortes, patada, UZI, kunai, Paso de Sombra, Tajo y Disolverse (sombra); Tali piedra, Zarpazos, Aplastón y Llamado (pájaros); Pipo bláster, torreta que se arma, bombardeo y mina (explosión); Champaka aplauso; Maestro y Stewie bastón, cabezazo y Bastonazo. Explosiones con sonido (Petardo, Kunai de repuesto, élite que explota). Matar un élite: sonido propio, sacudida fuerte y un aro de sombra. Revivir a alguien suena. Música: un tema de exploración por escenario (1-1 el de siempre, 1-2 más oscuro, 1-3 más vivo con flauta), todos a 100 bpm para que la capa de combate siga entrando sincronizada. Un test revisa que exista cada sonido que pide el código. |

## 2026-11-26 — Bugs del playtest: vida en 0 y habilidad soltada desde el piso

- **Quedar en "0" sin caer:** la barra redondea la vida, así que con 0,3 decía 0 pero seguías en pie. Ahora, si un golpe te deja con menos de medio punto, caés en ese momento (`HealthComponent.apply_damage`).
- **Soltar una carga estando caído:** al caer, el kit recibe `on_owner_down()` y corta lo que tenga en curso, sin disparar. Croco: carga del Tiro por Contrato y el Riel. Maestro: carga del Bastonazo. Tali y los demás no tienen cargas que sigan después de caer.
- La dificultad Difícil queda como está (el grupo la probó y le gustó que sea difícil de verdad).

## 2026-11-26 — Stewie más rápida

- Pedido del grupo: Stewie se sentía muy lenta. Pasa de 5,8 a 6,6 m/s (igual que Croco, el más rápido), tanto manejada como con la IA. El rework completo del Dúo queda para después.

## 2026-11-26 — Primer modelo 3D de prueba: Tali

- Hecho en Blender a partir de los dibujos del grupo (frente, costados y espalda), con formas simples: cabeza con la protuberancia, saco largo sin mangas con piel, remera y pantalón verdes, muñequeras con pinchos, venda, rodillera y sandalias. Es de prueba: colores planos, sin texturas.
- Esqueleto simple (cadera, columna, pecho, cuello, cabeza, brazos y piernas) con animaciones **Idle** y **Walk**. El saco sigue un poco a las piernas.
- Archivos: `assets/models/characters/tali/tali_prueba.glb` (el que usa el juego) y `art_src/tali_prueba.blend` (fuente; `art_src/` tiene `.gdignore` para que Godot no lo importe).
- `CharacterData.model_path`: si un personaje tiene modelo, reemplaza a la cápsula (colisión, aro y contorno quedan igual). Se escala a `placeholder_height` (Tali: 1,5 m). El resto de los personajes sigue con cápsula.
- Hecho por nosotros: no va en CREDITS.md.

## 2026-11-26 — Tali: tamaño y animaciones nuevas

- Pedido del grupo: Tali se veía muy chica al lado de los enemigos. `CharacterData.model_height` separa el alto del modelo del de la colisión: Tali se ve de 2,0 m (como los enemigos, ~1,7–1,85 × 1,15). La colisión y el aro siguen igual.
- Animaciones nuevas: **Throw** (Piedrazo, suelta la piedra a los ~0,12 s), **Dodge** (Tropezón; la usa cualquier esquiva de un personaje con modelo), **Down** (se desploma de cara al piso; reemplaza a acostar la cápsula), **Call** (Llamado Salvaje: brazos arriba en V) y **Run**.
- Pies que no patinan: la animación se acelera o frena según la velocidad real, usando cuánto avanza el pie por segundo (medido en Blender: caminar 2,0 m/s, correr 4,3 m/s a escala 1). Desde 3,2 m/s corre en vez de caminar.
- En Furia (zarpazos y golpe al piso) todavía no hay animaciones propias.

## 2026-11-26 — Modelo de prueba de la Furia de Tali (la bestia)

- Hecho en Blender desde los dibujos del grupo (frente, costados y espalda): reptil encorvado con hocico, mandíbula y dientes, ojos rojos, cuernos, piernas digitígradas con garras, brazos enormes, cola larga con placas, placas óseas en la espalda, chaleco abierto con borde rasgado, musculosa gris, cinturón, pantalón roto a la rodilla, muñequeras con pinchos y vendas.
- Tamaño: el modelo mide 2 m como el Tali normal y la Furia lo agranda ×1,3 (`fury_body_scale`, ya estaba): en el juego se ve de ~2,6 m.
- Esqueleto con mandíbula, dedos de los pies y 5 huesos de cola. Animaciones: Idle, Walk, Run, Dodge (Embestida), Down, Claw1/Claw2/Claw3 (el combo de zarpazos), Slam (Aplastón: golpea el piso justo al aterrizar), Toss (Revoleo) y Roar (al transformarse).
- `CharacterData.model_variants`: otros modelos del mismo personaje. Se cargan al empezar (escondidos) para que transformarse no dé un tirón; el kit cambia con `set_model_variant(&"furia")` / `(&"")`.
- La velocidad de la animación al caminar o correr usa la escala real en el mundo (con el ×1,3), así los pies tampoco patinan en Furia.
- Archivos: `assets/models/characters/tali/tali_furia_prueba.glb`; el `.blend` de `art_src/` tiene los dos modelos.

## 2026-11-26 — Modelo de prueba del General Pipo

- Hecho en Blender desde los dibujos del grupo (frente, costados y espalda): gorila de pelo blanco con cara gris, ceño fruncido, ojo mecánico naranja (el derecho; "Un ojo basta"), barba y cigarro. Armadura blanca oxidada con fajas doradas, hombrera izquierda blanca con borde dorado y tela violeta, derecha de cuero, pinchos dorados en el cuello, mangas negras, antebrazos dorados con dos cañones, guantes de cuero, cinturón violeta, cartucheras y funda verde oliva, muslos y canilleras blindadas, botas de cuero con correas doradas, y la mochila con ventilador, luces roja y verde y cables.
- **Asumido:** el Bláster Reglamentario sale de los cañones del antebrazo derecho (en los dibujos no tiene arma en la mano; los cañones ya están). Si el grupo prefiere una pistola en la mano, se cambia.
- Alto: 2,0 m, como Tali y los enemigos (la colisión sigue en 1,75).
- Animaciones: Idle, Walk, Run, **Shoot** (brazo derecho estirado con culatazo), **Deploy** (rodilla al piso y planta la torreta), **Dodge** (Repliegue: salto hacia atrás), **Order** (Fuego de la Nave Insignia: radio a la cara y señala la zona) y **Down**.
- **Capa de arriba:** el disparo sale cada 0,7 s mientras camina, así que no puede frenar las piernas como el Piedrazo de Tali. `PlayerModel.play_overlay` lo pasa en un segundo AnimationPlayer que solo mueve la parte de arriba (sin cadera ni piernas), y las piernas siguen caminando. El brazo queda arriba mientras se mantenga el disparo.
- Caminata estirada a 26 cuadros para que el pie avance a 2,0 m/s, como espera el juego.
- Archivos: `assets/models/characters/pipo/pipo_prueba.glb`; el `.blend` de `art_src/` (`tali_prueba.blend`) tiene los tres modelos.

## 2026-11-27 — Modelo de prueba de la torreta de Pipo

- Hecho en Blender desde los dibujos del grupo: trípode con rodillas y pies con bisagra, mástil con disco y puntales, batería de parches de colores y otra chica, engranaje abajo, cabeza de chatarra oxidada con el lente redondo, panel de atrás con ventilador, luces y ranuras, dos caños de escape, engranajes al costado, mangueras que cuelgan, cables rojos y azules, y el cañón rotativo de 6 tubos a su derecha.
- Alto: 1,4 m (le llega al pecho a Pipo). La colisión y la vida no cambian.
- El lente (y la lucecita del cañón) toman el **color del jugador**, como la luz que tenía la torreta de cajas: se sabe de quién es.
- Esqueleto: patas (2 huesos cada una), mástil, `turn` (el giro hacia el blanco, lo maneja el código; no tiene animación), cabeza, cañón y engranaje.
- Animaciones: **Deploy** (aparece plegada y se abre de golpe), **Idle** (gira el engranaje), **Shoot** (culatazo y el cañón rota 60°; va en la capa de arriba, así dispara mientras camina), **Walk** (Torretas con patas: levanta una pata por turno) y **Down** (al romperse o terminar: se desarma y se hunde en el piso, en vez de aplastarse).
- Reutiliza `PlayerModel` (carga, contorno, animaciones y capa de arriba). Ruta y alto en `PipoKitData` (`turret_model_path`, `turret_model_height`); si se vacía la ruta, vuelven las cajas.
- Archivos: `assets/models/characters/pipo/torreta_prueba.glb`; fuente en `art_src/tali_prueba.blend` (colección `Torreta_prueba`).

## 2026-11-27 — El arma de Pipo, guardia de combate y la carga con la Racha

- **Arma** (de los dibujos del grupo): culata esqueletada, cajón oxidado, tambor con ranuras, collar dorado, manija arriba, carcasa con placas azules y agujeros, boca redonda y correa. Es la que dispara el Bláster Reglamentario: reemplaza lo asumido el 2026-11-26 (los cañones del antebrazo quedan de adorno). Un 20% más grande que en el dibujo a escala, para que se lea desde arriba.
- **Las piezas del arma cargada están siempre** (bobina de Tesla arriba, otra al costado, cables de cobre, anillo de cuentas en la boca) y se prenden con la Racha de Cuartel: las bobinas, las cuentas y las ranuras del tambor pasan de gris azulado a azul brillante. Desde un cuarto de la racha saltan rayos que titilan, cada vez más seguido, y una luz azul en el arma alumbra el piso. El azul es bien azul para que sobre el pasto no parezca verde agua (curación). Código: `PipoGunGlow`.
- **Guardia de combate:** Pipo ya no está clavado. Rodillas flexionadas, piernas abiertas, el torso girado y el arma en las dos manos, con respiración y balanceo. Camina y corre con el arma. Las manos siguen al arma con IK en Blender (al exportar quedan como claves comunes).
- **Disparo:** levanta el arma a la altura de tiro y patea para atrás; sigue siendo la capa de arriba, así dispara caminando. El tiro sale del cañón (`blaster_muzzle_offset` en los datos del kit); arranca adentro del caño para no saltearse a los enemigos pegados.
- Despliegue y Fuego de la Nave Insignia: la mano izquierda suelta el arma (planta la torreta, o agarra la radio y señala). Al caer suelta el arma.
- La carrera se acortó a 15 cuadros para que el pie avance a ~4,2 m/s (no patina).

## 2026-11-27 — La bestia de la Furia, más roja

- Pedido del grupo: que se note que está enojado. La piel pasa de ocre a rojo ocre profundo (no rojo puro) y la panza a un rojo anaranjado. Mismo modelo y animaciones.

## 2026-11-27 — Modelo de prueba del Capitán Champaka

- Hecho en Blender desde los dibujos del grupo: grandote con panza, piel oscura y barba, sombrero cónico de musgo con raíces y hongos de colores arriba, buzo gris de cuello alto, chaleco abierto con ribete rojizo y el escudo en la espalda, correa cruzada, collar dorado, cinturón con hebilla de metal, short verde con bolsillo y rodillera de metal en la rodilla derecha. Piernas de raíz retorcida de la rodilla para abajo, con pies de raíz y hongos repisa. Brazo derecho de madera y micelio con un racimo grande de repisas en el hombro, hongos de colores y una mano de dedos largos; el izquierdo normal, con manga corta del chaleco, repisitas en el hombro y venas claras en la mano.
- Alto: 2,4 m con el sombrero (el más grandote). La colisión sigue en 2,2 m.
- Animaciones: Idle, Walk, Run, **Clap** (Aplauso de Papá: abre los brazos y aplaude adelante), **Hug** (Abrazo de Oso: abre, envuelve y levanta; queda en esa pose mientras lo tiene, y también cuando calma a Tali), **HugSlam** (lo aplasta contra el piso; contra el Gronk Gigante, solo esto), **Dodge** (Panzazo: se tira de panza), **GetUp** (se levanta al terminar el Panzazo), **Bloom** (Floración: levanta el brazo de madera y lo clava en el piso) y **Down**.
- Caminata de 20 cuadros y carrera de 15 para que el pie acompañe la velocidad (no patina).
- Archivos: `assets/models/characters/champaka/champaka_prueba.glb`; fuente en `art_src/tali_prueba.blend` (colección `Champaka_prueba`).

## 2026-11-27 — Champaka: Panzazo que aturde y Floración con flores

- **Panzazo** (pedido del grupo; cambia lo escrito en KITS_MVP, ya actualizado): ya no cura al caer. Ahora aturde 0,6 s a los que embiste (`belly_stun` en los datos del kit), además del daño y el empuje de siempre. Se borraron `belly_heal` y `belly_heal_radius`.
- **Animación del Panzazo:** en vez de tirarse de panza al piso, carga parado como una embestida de panza: echado para atrás, panza adelante, brazos atrás y zancadas. Al final, el panzazo de impacto (`BellyHit`), que reemplaza a `GetUp`.
- **Floración con personalidad:** el hongo gigante ahora es un modelo (sombrero turquesa con lunares, pie con enredaderas floridas y flores al pie) que crece con rebote. Alrededor brota un jardín de flores (rosas, blancas, amarillas, campanitas celestes), hongitos turquesa y rosas y brotes, en ola del centro hacia afuera. Se mecen, suben esporas brillantes y al terminar se marchita todo. El disco de la zona queda más transparente, con un borde que marca dónde cura. Sin naranja (avisos) ni violeta (sombra).
- Modelo: `assets/models/characters/champaka/floracion_prueba.glb` (`bloom_props_path` en los datos del kit; vacío = el hongo simple de antes).

## 2026-11-28 — Cabaña de Pipo con modelos, bug de la Corona y siluetas trabadas

- **Pipo de la cabaña:** usa el mismo modelo que el personaje, sin el arma y relajado: manos en la cintura, cambia el peso de pierna y levanta la cabeza como dando una pitada al pucho (animación `Relax`). Cruzar los brazos no le da: es muy ancho. Mira hacia la sala. `PlayerModel` suma `set_idle` y `hide_part`.
- **Torreta de regalo** (la que deja Pipo para la sala siguiente): el mismo modelo que la de la habilidad, con el lente celeste. Lo del modelo de la torreta (color del lente, giro de la cabeza, boca del cañón) quedó en `TurretModel`, que usan las dos.
- **Bug de la Corona del Líder Supremo:** mientras la corona te levanta (0,9 s) seguías contando como muerto; si eras el último en pie, se terminaba la partida aunque después te levantabas. Ahora cuenta como en pie (`is_crown_reviving`), también para que un compañero que cae en ese momento pueda ser levantado.
- **Bug de los cilindros de color después de los desafíos:** es la silueta que se ve cuando algo tapa a un jugador. No se pudo reproducir con la simulación del Stage entero; se hizo a prueba de trabas: solo cuenta lo que tapa si tiene algo dibujado (las colisiones invisibles se saltean), un jugador afuera o invisible no tiene silueta (antes quedaba congelada) y sin cámara o al salir de escena se apagan todas.

## 2026-11-29 — Rehacer la interfaz

- **Pedido del grupo:** rehacer todas las interfaces y elementos en pantalla (se veían genéricas). Referencias: Hades, Ravenswatch, Diablo III, Torchlight, V Rising y Gunfire Reborn, bajadas al lore. Estudio y plan en `docs/UI_ESTILO.md`.
- **Higgsfield:** se usa para bocetar y generar piezas de interfaz. Lo generado cuenta como hecho por el grupo (decidido por el grupo) y se anota en `CREDITS.md`.
- **Bocetos del HUD:** tres direcciones (madera tallada, bronce y pergamino pintado) en `docs/referencias/ui/`. Falta que el grupo elija.
- **Dirección elegida por el grupo:** el cartel de arriba de la C (pergamino con placa de pizarra) y los paneles de la B (bronce grabado con gemas). Lo que muestra cada panel sale del kit y del arte del grupo, no de los bocetos.
- **Piezas:** se renderizan en Blender con un script (`tools/ui/ui_piezas.py`), gratis y con fondo transparente, y se estiran como 9-slice (`UiSkin`). Higgsfield queda para ilustraciones (los créditos son pocos y el plan gratis no permite fondo transparente).
- **Fuentes:** Cinzel (títulos) y Signika (textos y números), las dos OFL.
- **HUD:** el metal del marco toma el tono del diseño de cada personaje (HudThemes), la gema del aro va en el color del jugador y la vida deja un rastro claro al bajar. Croco y el Maestro, sin arte todavía, muestran la inicial de cada habilidad en el hueco.
- **Menú de inicio (pedido del grupo):** es la primera pantalla. Fondo con la ilustración de Talinorthland (Higgsfield: tótem, nave Pipo en el cráter, Birig Bamba en el cielo) que se mueve despacito, con polvito dorado y música de Talinorthland. Título, cartel con el lema y botones Jugar (va a la pantalla de unión), Opciones y Salir. Se maneja con mouse, teclado o cualquier joystick.
- **Opciones:** panel de bronce con el título en pergamino; la fila elegida va en una placa. Se pueden manejar desde el menú de inicio (sin jugadores unidos, con las acciones `ui_*`) y con el mouse (clic izquierdo cambia hacia adelante, derecho hacia atrás).
- **Resto de las pantallas con la piel nueva:** pausa, opciones, fin de sala, estadísticas, elegir mejora u objeto, tienda de Yole, McoinIA, logros, inventario, diálogos, consejos, barra del boss, pantalla de unión e intro. Los títulos van en cartel de pergamino y el contenido en marcos de bronce; las tarjetas de las listas, en pizarra con filete de bronce y el borde del color del jugador al elegirlas.
- **Pantalla de unión:** fondo con la ilustración del menú oscurecida, título "¿Quiénes juegan?" y el retrato de cada personaje (arte del grupo o iniciales) en un aro de bronce. Esc o B sin nadie unido vuelve al menú de inicio.
- **Intro:** las viñetas de Tali, Agucci, Champaka y Pipo muestran el retrato del grupo en vez del círculo con iniciales.
- **Alto del HUD:** los paneles nuevos son más altos (~226 px a 1080p). Lo que se abre arriba de ellos usa `UiSkin.HUD_CLEARANCE` (234 px) y el margen de abajo de la cámara pasa de 150 a 222 px (`data/camera_config.tres`), para que los personajes no queden tapados. Elegir mejora y la tienda usan el mismo ancho que los paneles del HUD (450 px), así quedan justo arriba del panel de cada jugador.
- **Más ideas de interfaz (pedido del grupo, la actual "no termina de convencer"):** tres pieles nuevas en bocetos, sacadas de las pantallas reales del juego (no cambian el juego): B Cantina de Birig Bamba (chapa y neón), C Un planeta por personaje (cada panel del HUD con el material de su cultura y los menús como remiendo de todas) y D Cómic talinorteano (tinta y colores planos). Láminas para comparar en `docs/referencias/ui/ideas_2026-11-29/`; scripts en `tools/ui/bocetos/`. `UiSkin` tiene un modo boceto (`sketch_dir`) que en el juego queda vacío.
- **HUD de los personajes (pedido del grupo):** vuelve a los diseños del grupo (HudThemes, como el 2026-11-17) hasta que pasen el definitivo; no se le aplica la piel. Se mantienen el cartel de arriba (pergamino), los avisos de logros y la letra de los nombres. El margen de abajo de la cámara vuelve a 150 px y lo que se abre arriba del HUD queda a 205 px (`UiSkin.HUD_CLEARANCE`).
- **Dirección elegida por el grupo para el resto de la interfaz:** mezcla de la actual (bronce y pergamino) con "un planeta por personaje" (detalles de cada cultura). Higgsfield queda para más adelante (todavía no contratan plan).
- **Fuentes para elegir:** muestra a tamaño real en `docs/referencias/ui/fuentes_2026-11-29/muestra_fuentes.jpg` con 5 combinaciones libres (OFL): Cinzel + Signika (actual), Marcellus SC + Alegreya Sans, Rye + Signika, Lilita One + Nunito y Metamorphous + Alegreya Sans.
- **Bocetos de la mezcla actual + planetas:** M1 (cada esquina del marco de una cultura: hueso y soga, oro de Uwey, gema violeta de Gucci, tuerca con neón de Birig Bamba) y M2 (cinturón de incrustaciones de todas las culturas por el borde, y dijes en el cartel). Láminas en `docs/referencias/ui/mezcla_2026-11-29/`. Falta que el grupo elija.
- **Elección del grupo (2026-11-29):** se quedan las fuentes A (Cinzel + Signika, las actuales) y la piel actual de bronce y pergamino tal como está. No van ni M1 ni M2, ni las otras fuentes. La interfaz queda así hasta que contraten el plan de Higgsfield; ahí se retoma y se rehace bien. Los bocetos quedan en `docs/referencias/ui/` solo como referencia.

## 2026-12-03 — Tablas del grupo (reparaciones, objetos, reliquias, mejoras y reworks)

Fuente: `docs/cambios_2026-12-03/` (las 5 hojas del Excel en `tablas.md` y el rework del Maestro en PDF), más las respuestas del grupo en el chat. Lo que sigue es lo que tuve que decidir yo porque no estaba en las tablas.

**Reglas generales**
- **Tipos de golpe:** cada golpe sabe si es golpe común, habilidad, invocación (torretas, tortuga, señuelo) u objeto/reliquia. El "+% de daño" sube todo; el del golpe común y el de habilidades, solo lo suyo.
- **Críticos (respuesta del grupo):** solo el golpe común puede ser crítico. Las habilidades, solo con Mira encantada. Las invocaciones y lo que sale de objetos y reliquias, nunca.
- **Catalizador de alma:** suma a cada golpe de las habilidades (respuesta del grupo), pero no a los daños en el tiempo (zonas, quemaduras, el Riel, el remolino). Si no, un daño por tick se multiplicaba por 10.

**Tienda**
- **Mystery Box:** 20% maldita, 70% rara, 7,5% épica y 2,5% legendaria (el grupo pidió decidirlo). Lo épico y lo legendario quedan casi en la misma proporción que en los objetos de sala. Sale de un mazo de 40 boletos: 8, 28, 3 y 1.
- **Stock por visita** (común, rara, épica, legendaria): 60/27/8/5, 45/35/10/10 y 35/38/12/15. Las chances de legendaria son las de antes.
- **Reliquias de personaje:** tienen rareza propia (rara 150, épica 400, legendaria 600). La tienda muestra una rara o épica y una legendaria de tu personaje.

**Objetos y reliquias**
- **Cara o cruz:** la moneda se tira en cada golpe común.
- **Mímico:** copia objetos y reliquias que suman estadísticas (con su nivel). Los de efectos raros no se pueden duplicar, por ahora.
- **Armadura del gigante:** el doble de grande, golpes cuerpo a cuerpo con 1,5 veces el alcance, y la colisión igual (si no, se trababa en las puertas).
- **KingSlayer:** el élite que agrega paga como un común.
- **Trago Bamba:** el escudo dura hasta que se rompa.
- **Corona:** "una vez por planeta" quiere decir una vez por stage.

**Champaka**
- Aplauso: radio 3 m. La Raíz del árbol mundial pega 23 (lo mismo que el golpe en cono) en una fila de 6 m.
- Funga venenosa: radio 3 m.
- Floración: el primer hongo brota a los 5 s.

**Tali**
- Garras afiladas: la hemorragia explota con el daño del primer Zarpazo (34).
- Sin resaca: sin Agotado y con la barra libre, como el abrazo de Champaka.
- Impacto sucesivo: cada rebote avanza 2,5 m.
- Acelerador (Tali): mientras gira pega 60 por segundo en 2,6 m.

**Croco**
- Bala reforzada: el daño extra dura 4 s.
- Potenciador inestable: anillos de 2, 4 y 6 m.

**Agucci**
- Sombra debilitante: aplica a los enemigos que corta el viaje de Paso de Sombra.
- Sombra dócil: durante esos segundos manejás vos y el ataque automático sigue.

**Pipo**
- Mega bláster: el tiro es 3 veces más grande.

**Maestro**
- **Almas:** 1 por común, 3 por élite y 10 por boss, rematados por él o su tortuga.
- **Kanjis con los que arranca:** rojo, verde y azul, como dice el kit ("secuencia de 3 kanjis"). **Pregunta pendiente:** las mejoras dicen "desbloquea el kanji verde / azul". Si se arranca solo con el rojo, se cambia en `data/kits/maestro.tres` (`base_kanjis`).
- **Kanji Rojo:** 5 m de dash.
- **Kanji Verde:** no recibe el golpe y lo devuelve entero.
- **Kanji Azul:** cae donde apuntás, hasta 7 m, con radio 3,5.
- **Kanji Negro:** 6 m de alcance y 120° de abanico.
- **Tortuga:**
  - Vida 300. Pega 35 en área cada 1,4 s.
  - Caudal de Agua: 50 por segundo, 7 m de largo y 3 de ancho.
  - Decide sola cuándo usar cada habilidad: caparazón si hay aliados heridos, provocar si hay 3 o más enemigos cerca, chorro si hay 2 o más adelante. En los últimos 6 s, usa lo que le quede.
- **Trazo certero:** el nombre lo puse yo (la tabla no lo traía).
- **McoinIA del dúo viejo:** "Vínculo amplio", "Stewie fuerte" y "Cambio rápido" ya no hacen nada. Falta que el grupo diga por qué se cambian.

**Respuestas del grupo (2026-12-03, segunda tanda)**
- El Maestro arranca solo con el Kanji Rojo; el verde y el azul salen con mejoras y el negro con almas. Con un solo kanji disponible, sale directo sin la ruleta (supuesto mío: no hay nada que elegir).
- Señuelo del Croco: 0,5 s de base.
- Mystery Box: rara 75%, épica 5%, legendaria 2,5% y maldita 17,5% (mazo de 40: 30, 2, 1 y 7).
- McoinIA del Maestro (el grupo dejó que las elija yo; mismas ids para no perder lo comprado): **Vasija heredada** (+5 almas al empezar por nivel), **Tortuga vieja** (+10% de vida de la tortuga por nivel) y **Kanji ágil** (-1 s al Kanji Místico por nivel).
- Nerf del Maestro: golpes de 18, el cuarto de 32 y lo levanta bien alto. Es más lento (0,5 s por golpe y 0,75 el cuarto, decidido por mí). La secuencia funciona como un mazo: no se reinicia. La tortuga camina hacia los enemigos (sin alejarse más de 9 m del Maestro, 3,5 m/s) y tiene 180 de vida.
- La intro sigue con "Maestro Uwey y Stewie" por el lore.

**Salas estilo Hades (pedido del grupo, 2026-12-03)**
- La primera tanda ya está en la sala al entrar, repartida en puestos de unos 3 enemigos. Los puestos quedan a la vista (de 9 a 12,5 m del grupo) y separados entre sí 8 m.
- Esperan quietos hasta que un jugador se acerca a 8 m, les pegan o se despierta un compañero a 9 m. Cuando se despierta el primero, el resto de la sala se suma a los 4 s.
- Las tandas siguientes entran caminando desde arriba o los costados de la sala, con el aviso "¡Refuerzos!".
- Todos los números están en `RoomWaves` (datos de cada sala). Aguante y Desafíos siguen como antes.

**Gronks (pedido del grupo, 2026-12-03)**
- Estampida: cada carril se avisa 1,2 s antes en el piso, en naranja y a todo lo largo del carril, para que se vea aunque la manada arranque fuera de cámara. Cambia el "sin aviso" de antes.
- Gronk de cerca: si estás a 3,4 m o menos, alterna un garrotazo en abanico (80% del daño) y un pisotón alrededor (100% y aturde 0,4 s). Avisa 0,6 s antes y espera 1,4 s entre golpes. Los números son míos; están en `data/enemies/gronk.tres`.

**Salas hechas a mano del Stage 1 (elegidas por el grupo, 2026-12-03)**
- 19 salas, en `scenes/rooms/hand/`. Las arma `tools/rooms/generar_salas.gd`: para cambiar una sala, se cambia su descripción ahí y se vuelve a correr. Sirven para las salas de pelea (combate, élite y aguante); los desafíos y el resto siguen con las plantillas de siempre. No se repite la misma sala dos veces seguidas.
  - 1-1: Abrevadero Gronk, Pastizal alto, Paso del arroyo, Piedras paradas, Lodazal, Carreta saqueada.
  - 1-2: Plaza derrumbada, Calle en L, Torre que se cae, Campamento Agucci, Pozo sin fondo, Estatua del Líder Supremo.
  - 1-3: Árboles vigías, Sendero del Bosque, Barranco del puente, Vado con troncos, Refugio de Pipo, Hongos explosivos, Puente de lianas.
- Cada sala tiene puestos marcados a mano (acampando, de guardia, dormidos, escondidos, arriba o ya peleando). Los de distancia van a los puestos de arriba, los Gronks a los de dormir y el Chamán al de apoyo. Qué enemigos salen lo siguen decidiendo las oleadas del escenario.
- Lo que tuve que decidir yo (son bloqueos para probar; las formas y los números se ajustan jugando):
  - Vacío: los enemigos que caen mueren. Los jugadores vuelven al último lugar seguro con 12% de daño, y esquivando se pasa por arriba.
  - Agua honda: no se cruza (solo por los puentes). Agua baja y barro: frenan.
  - Pasto alto: esconde a los que esperan hasta que alguien se acerca a 4,5 m.
  - Hongos explosivos: 60 de daño a los enemigos y 30 a los jugadores, en 3,5 m. Explotan en cadena.
  - Árbol vigía: si te ve 1,6 s a 7,5 m, llama 4 refuerzos. Se rompe con 4 golpes.
  - Torre: se cae 8 s después de que empieza la pelea (aviso de 1,5 s): 25 de daño a los jugadores y 90 a los enemigos. Deja escombros.
  - Troncos del vado: uno cada 3,2 s; empujan y pegan 10 a los jugadores y 25 a los enemigos.
  - Refugiados: 4 con 70 de vida. Si se salvan todos, la sala da un objeto extra.
  - Gronks dormidos: el ruido de la pelea a 9 m los puede despertar (15% por golpe), igual que pasarles a menos de 3,5 m.
- Fotos desde arriba en `docs/referencias/salas_2026-12-03/`.

**Arreglos de salas tras la prueba del grupo (2026-12-03)**
- Despertar: solo se despiertan los enemigos que te cruzás (o les pegás) y los de su mismo grupo, a 5 m o menos. Se sacó la alerta a toda la sala (`alert_all_after` = 0 en `RoomWaves`).
- Pozo sin fondo: ahora es un agujero redondo que se oscurece hasta el negro, con borde de piedras y sin pasto encima. Si un jugador cae, se hunde, desaparece y a los 2 s vuelve al borde más cercano con 15% menos de vida máxima (estilo juegos de Lego). Los enemigos que caen se pierden. Lo mismo vale para los barrancos.
- Los enemigos nunca se colocan encima de paredes, carretas, agua ni agujeros: si el lugar está ocupado, se busca el lugar libre más cercano. Se movieron los puestos de la sala de la carreta.

**Enemigos que no se tiran al vacío ni se traban (pedido del grupo, 2026-12-03)**
- Los enemigos miran unos 2 m hacia adelante: si van a pisar un agujero o agua, lo rodean; si hay que cruzar un río o un barranco, van hasta el puente que más les conviene y cruzan por ahí. A las paredes y rocas las rodean por la esquina en vez de quedarse empujando (`scripts/rooms/room_nav.gd`).
- Al vacío solo se caen si los empujás (un golpe con empuje, una estampida): tirarlos sigue siendo una jugada válida.

## 2026-12-03 — Ajustes al HUD con piezas del grupo

- Los huecos de habilidad con ícono ya no muestran el nombre abajo: son nombres largos, ocupan lugar y el grupo no los quiere. El número de cooldown y el "¡Lista!" siguen encima del ícono.
- El marco del panel se dibuja al 72% (`HudThemes.BG_OPACITY`) para que se vea el juego detrás; retrato, barras e íconos siguen opacos.
- Champaka: el nombre y las monedas bajan (`"top": 34` en su tema) para no taparse con los hongos del marco.
- Mismo formato para todos los paneles con arte, como los diseños del grupo: retrato en el aro arriba a la izquierda, nombre y oro, barras más gruesas (vida 32 px, propia 26 px) y abajo los 4 íconos del mismo tamaño a lo ancho del panel (antes iban chiquitos al lado de las barras). Panel de 440×270; las medidas comunes están en `HudThemes`.
- El marco se estira entero (antes era un nine-patch que lo deformaba); en Champaka y Tali, que traen el hueco del retrato dibujado, el aro se pone justo encima del hueco (`"hole"` y `"ring_inner"` medidos en las imágenes).
- La definitiva se distingue con su marco propio y un brillo del color del personaje, que late cuando está lista.
- Los íconos se recortan un 5% de borde (algunos traían su propio marquito) y el nombre largo achica la letra hasta entrar. Se limpiaron restos del fondo magenta en el marco de Champaka.

## 2026-12-06 — Modelo de prueba de Yole Sajor (NPC del mercado negro)

A partir de los recortes 3D definitivos del grupo (frente, perfiles, espalda y detalles), con la presentación aprobada por encima de todo. Lo que tuve que interpretar:

- Colores que la paleta no traía y hacían falta: blanco y negro del pelaje, el ojo y las costuras del bolsón.
- La sonrisa ladeada sube de su lado derecho, y la cola cae hacia su izquierda, como en la hoja de modelo. La vista de espalda de la presentación la muestra distinta; si es la que vale, se cambia.
- Pose base con la mano derecha (la del guantelete) en la cintura, como en la presentación. Toda la gesticulación la hace con la izquierda, la de los yuyos.
- No lleva hueso de mandíbula: la boca está modelada sobre el hocico (el brief la dejaba opcional). Sí lleva orejas, 6 huesos de cola y uno para el bolsón.
- Las animaciones se llaman como las de los otros personajes, con mayúscula: `Idle`, `Talk`, `Offer`, `Deal`, `React`. `Offer` se queda con la mano estirada 1,5 s (`offer_hold`) antes de volver al loop.
- Va en varias mallas (como pedía el brief) en vez de una sola como los personajes jugables. Se simplificó a unos 58.000 triángulos, como los demás; las manos están simplificadas (dedos gruesos).
- Mide 0,6 de Tali sin contar las orejas (1,11 m en Blender, unos 1,2 m en el juego con la misma escala de 1,085).
- Ya está en el hub, en el puesto del mercado en lugar del placeholder, mirando hacia donde llegan los jugadores. Charla con Talk, al abrir la tienda ofrece (Offer), al vender cierra el trato (Deal) y si no te alcanza la plata se ofende (React). El cartel de "Hablar con Yole" se subió a 3,6 m para que no le tape la cabeza.

## 2026-12-09 — HUD más compacto (pedido del grupo)

- Panel con arte de 400×236 (antes 440×270). Nombre, oro y barras empiezan más abajo (28 px; Champaka 34 por los hongos) y van más juntos; barras de 26 y 20 px. Los íconos van a la misma altura en todos los paneles (130 px), aunque el aro sea más grande.
- La fila de "chips" se oculta si el personaje no tiene, para no dejar un hueco entre las barras.
- El selector de mejoras/objetos, la tienda y los diálogos se apoyan justo arriba del HUD: `UiSkin.HUD_CLEARANCE` sale del alto del panel (antes era un número fijo de 290 que dejaba un hueco).
- (2026-12-09, segunda vuelta) El HUD baja hasta 2 px del borde de la pantalla y el selector de mejoras/objetos se mete 6 px sobre el borde del marco, para que quede todo pegado (`HudThemes.SCREEN_BOTTOM` y `PICKER_OVERLAP`).

## 2026-12-09 — Cariño a los mapas (pedido del grupo: que todo se reconozca a la vista)

- Barro, agua y vado con un shader propio (`assets/shaders/room_zone.gdshader`): orilla irregular, barro húmedo con charcos que brillan, agua con ondas y espuma en la orilla, vado bajito y transparente sobre piedras. Juncos y piedras en las orillas.
- Las islas del barro ya no son rectángulos verdes: son agujeros en el barro por donde se ve el pasto de verdad, con piedritas alrededor. En los barrancos, los "puentes" de 6 m o más son repisas de tierra firme (pasto con borde de piedras); los angostos son puentes de tablones (barandas de soga sobre el vacío, de madera sobre el agua).
- Paredes y objetos armados por código con materiales con textura (`scripts/rooms/features/deco.gd`): empalizada de troncos con punta y travesaños, muros de piedra por hiladas con algo de musgo y escombros, casa derrumbada (revoque, vigas, techo a dos aguas roto), maraña de raíces sobre un montículo, árboles con raíces y copa de varias bolas, carreta rota con rueda, hongos explosivos con lunares que brillan.
- Todo esto es placeholder hasta los modelos de Blender del grupo; las colisiones no cambiaron.
- (2026-12-09) Abrevadero Gronk: el "oasis" hondo del medio era un bug (el jugador se paraba adentro y pegaba sin que los enemigos pudieran entrar). Ahora son 5 charcos bajitos repartidos por la sala que frenan a todos. Las zonas de agua honda redondas (como la fuente de la Plaza) ahora tienen pared y no se pueden pisar.

### Desafíos nuevos (2026-12-09)

Cuatro desafíos más en el mazo, con el mismo peso que los otros (20). Los números están en `StageRoomsConfig`, grupo "Desafíos nuevos".
- **El enemigo correcto:** 5 Talinorteanos cegados y 1 hondero. Uno de los Talinorteanos finge: sus golpes no hacen daño y cada 3 a 5 s susurra "psst...". Si bajás a todos los demás, se presenta y te regala un objeto. Si lo matás a él, se pierde.
- **Braseros de sombra:** 4 braseros con fuego violeta (sombra), cada uno con un símbolo (sol, luna, Gronk, ojo). Una piedra pintada muestra el orden. Se apagan pegándoles.
  - Si le pegás al que no va, se prenden todos y salen 2 cegados más.
  - Con 3 errores se pierde.
  - Hay 3 cegados dando vueltas desde el principio, y al ganar se escapan.
- **Ritmo del Bombo:** el Bombo toca una secuencia y se iluminan 4 baldosas con símbolos. Hay que pisarlas en el mismo orden; cuenta cualquier jugador, y solo al entrar a la baldosa, no por quedarse parado.
  - Hay 3 rondas de 3, 4 y 5 golpes.
  - Tenés 4 s por paso y 3 vidas. Si errás, se repite la misma secuencia.
- **La apuesta del Croco:** un timbero de Birig Bamba le saca a cada jugador 30 de oro (o lo que tenga) y esconde las monedas bajo una de 3 vasijas. Después las mezcla 7 veces, cada vez más rápido. El primer golpe a una vasija elige.
  - Si acertás, cada uno cobra el doble de lo que apostó.
  - **Es la única excepción a "los desafíos no dan oro"** (pedido del grupo).
  - Si ganás, igual te llevás la mejora de lujo de todo desafío.
- El timbero, el Bombo, los braseros y las vasijas son placeholders hechos por código hasta tener modelos.
- Símbolos con colores que no chocan con los reservados: blanco, celeste, marrón claro y rosa.

### Salas nuevas (2026-12-09)

Seis salas hechas a mano más, dos por escenario. Se arman con `tools/rooms/generar_salas.gd`.
- **1-1 Cementerio de Gronks:** esqueletos de Gronks gigantes (costillas en arco, columna y calavera con cuernos) que sirven de cobertura. Hay 2 Gronks dormidos entre los huesos.
- **1-1 Corral roto:** cercos de madera rotos que arman pasillos, con dos grupos de Gronks sueltos adentro y tiradores en las esquinas.
- **1-2 Mercado abandonado:** 6 puestos con toldo a rayas.
  - Chocan como paredes y se rompen con 3 golpes.
  - Al romperse sueltan 2 vasijas que siempre traen oro (las comunes, a veces).
  - Los enemigos no los rompen.
- **1-2 Puente de piedra caído:** un barranco cruza toda la sala. El puente del medio está roto (quedan los muñones de piedra) y solo se pasa por las dos repisas de tierra de los costados. Los tiradores esperan del otro lado.
- **1-3 Claro del ojo:** un árbol vigía gigante en el medio.
  - Ve a 14 m, aguanta 10 golpes y da la alarma hasta 2 veces, con 8 s de descanso entre una y otra.
  - Los otros 6 árboles tienen una sombra marcada en el piso (radio 3,4 m): ahí el vigía no te ve.
  - El tronco gigante choca y los enemigos lo rodean.
- **1-3 Telarañas:** 6 telarañas en el piso.
  - Frenan a todos, como el barro, y se rompen con 3 golpes de un jugador.
  - El pasto no crece encima, para que se vean.

## 2026-12-09 — Modelo de prueba de Agucci y sus armas

A partir de las hojas del grupo (`agucci base` y `Armas de Agucci`). Lo que tuve que interpretar:

- Mide 2,0 de alto en el juego (`model_height`), contando la capucha.
- Armas siempre a la vista, como en la hoja:
  - La vaina va cruzada en la espalda, con el mango sobre el hombro derecho.
  - La katana sale a la mano derecha en los cortes y en el corte con dash, y vuelve a la vaina 1,6 s después del último uso (`HOLSTER_AFTER`).
  - El subfusil cuelga de la cadera derecha y pasa a la mano izquierda en la ráfaga de la UZI.
- Animaciones: tres cortes, patada, disparo (solo el torso, así puede caminar mientras tira), lanzar kunai, dash, esquiva, llamado de la definitiva, y para la Posesión: postura encorvada, mordida, abrazo y caída.
- En Posesión guarda las armas y pelea con las garras. El modelo de la Sombra consumida se arma después, con el mismo esqueleto.

## 2026-12-09 — Modelo de prueba de Agucci Sombra consumida (Posesión)

A partir de los recortes del grupo y su brief.

- Mismo esqueleto y mismas animaciones que el Agucci normal. Es la variante `posesion` del modelo (como la Furia de Tali): al entrar en Posesión se cambia el modelo, guarda las armas y usa el idle encorvado.
- La katana y el subfusil se cuelgan igual que en el normal, así que en Posesión la vaina sigue en la espalda como en la hoja.
- Las partes de sombra (brazos, grebas, púas, puntas de la capa) usan materiales propios, `A_Sombra` (#141414) y `A_SombraLuz` (#3a3a3e), para poder darles después un material animado en Godot. Por ahora son materiales comunes.
- Todo el cuerpo está unido en una sola malla, como los otros personajes jugables. Las piezas que el brief pedía separadas se distinguen por material.
- La textura de "corteza" de la sombra se simplificó a vetas en anillos más claros. No lleva humo ni brillo en los ojos: eso va en el motor, como dice el brief.

## 2026-12-09 — Efectos de las armas de Agucci

Pedido del grupo, con las tres ideas propuestas:

- **Katana:** al cortar (los tres cortes y el Tajo de sombra) el filo deja una estela corta del color del jugador, aclarado, que se borra en 0,13 s. En Posesión no hay estela, porque pelea con las garras.
- **UZI:** cada bala hace un fogonazo blanco amarillento en la boca del cañón (0,05 s) y tira casquillos que caen. No usé naranja (está reservado para los avisos enemigos) ni dorado (es para el oro).
- **Posesión:** los ojos rojos brillan y sale humo violeta de las dos garras. Van colgados del modelo de la Sombra consumida, así que aparecen solo mientras está poseído.
- En la mano, el subfusil ahora sigue la línea del brazo, para que apunte para adelante cuando levanta el brazo para disparar.

## 2026-12-09 — Capa de Agucci y Posesión más llamativa (pedido del grupo)

- **Capa:** en todas las animaciones estaba girada para el lado equivocado: se metía hacia el cuerpo y las piernas la atravesaban al correr. Ahora se levanta hacia atrás: flamea al correr (unos 50°), un poco al caminar y mucho en el dash y la esquiva.
- **La Sombra consumida no se movía:** a su esqueleto le faltaba un ajuste (el modo de rotación de los huesos), así que ignoraba las animaciones. Ya está arreglado (`tools/modelos/agucci_sombra_link.py`).
- **Transformación:** animación nueva `Possess` (0,75 s): se agarra la cabeza, se encoge y ruge con las garras arriba.
  - Al mismo tiempo estalla humo violeta, brotan 10 púas de sombra del piso en ronda y se hunden.
  - El modelo crece de golpe con rebote y la cámara se sacude fuerte (antes era la mitad).
- **Mientras dura la Posesión:**
  - Queda un 12% más grande (el brief lo permitía).
  - Tiene un borde violeta que late y vetas violetas que suben por los brazos y las piernas de sombra (en la ropa, mucho menos).
  - Sale humo oscuro a sus pies y los ojos rojos dejan estela al moverse.
- Las mordidas automáticas pegan desde el primer momento, como antes. Durante el rugido no se ve su animación, para no cortarlo.

## 2026-12-09 — Barras de vida con diseño para Tali y Agucci (pedido del grupo)

Hechas con `tools/ui/generar_barras.gd` (las dibuja en Godot), para que no queden lisas al lado de la de Champaka.

- **Tali:** marco de piedra clara con grietas y canto irregular, ataduras de cuero en las puntas y pintitas rojas tribales. El relleno lleva zigzag, espirales y piedritas, como pinturas rupestres.
- **Agucci:** marco de laca negra con borde azul marino y filo rojo. En las puntas va la empuñadura de katana (cordón negro cruzado en rombos sobre rojo) con guardas redondas. El relleno lleva humo de sombra que entra por la derecha y tajos de katana.
- El relleno sigue siendo verde agua en todos los personajes, porque es el color de la vida. Los dibujos arrancan después del número de vida, como en Champaka, para no taparlo.

## 2026-12-09 — Variantes de las salas hechas a mano (pedido del grupo)

Para que la misma sala no se juegue siempre igual. Cada sala de combate, élite o supervivencia (no los retos) tira sus variantes con la semilla de la partida, así que una partida se puede repetir. La primera sala de la partida sale siempre normal. Las probabilidades están en `data/rooms/stage1.tres` (grupo "Variantes de sala").

- **Espejada (50%):** la sala se da vuelta de izquierda a derecha: rocas, puestos, puentes, la torre y hacia dónde miran los enemigos. El piso del escenario (las manchas de tierra) no cambia, porque no es parte de la sala.
- **De noche (15%):** luz azul oscura, antorchas en la entrada y al lado de los grupos enemigos, y cada jugador lleva una luz blanca. Los enemigos lejos de toda luz no se ven, pero sus avisos de ataque sí (eso no se esconde nunca).
- **Con lluvia (15%):** luz gris, gotas y salpicaduras. El barro, los vados y el agua sin puentes crecen 1,5 m para cada lado. Al principio multiplicaba el tamaño, pero el barro grande del Lodazal tapaba toda la sala. El agua con puentes no crece, para que los puentes sigan llegando a la otra orilla.
- **Puente roto (50%, solo si hay 2 puentes o más):** falta uno de los puentes.
- **Otra tropa (35%):** los grupos cambian de puesto entre sí, y si nadie dormía, un grupo que acampaba o hacía guardia se pone a dormir.
- **Pasa algo en el medio (20%, solo si la sala no tiene ya su evento):** 12 s después de que los enemigos se den cuenta pasa una de dos cosas.
  - Se cae un árbol desde el borde hacia el medio. Avisa con el cartel "¡Cuidado, el árbol!" y deja el tronco tirado.
  - Cruza una estampida de Gronks: dos manadas, con aviso naranja en el carril. Pisan a todos, y a los enemigos les sacan 90.
- El nombre de la sala suma la variante ("De noche", "Con lluvia", "Puente roto", "Otra tropa") y el cartel de arriba la explica.
- **Pendiente:** el pasto que se prende fuego en medio de la pelea no está hecho (quedó para más adelante).

## 2026-12-10 — Efectos de sonido reales de Kenney (CC0)

- Cambié 20 de los efectos sintetizados por grabaciones reales de los paquetes de Kenney (Impact Sounds, RPG Audio, Interface Sounds y Sci-fi Sounds, todos CC0).
  - **Golpes:** los tres golpes comunes y los dos pesados ahora son puñetazos con cuerpo. El crítico suma un "clang" metálico para que se distinga.
  - **Combate:** recibir daño, la muerte de un enemigo y la de un élite, y las explosiones.
  - **Objetos:** la moneda (monedas que se mueven), el cofre (traba y crujido), la vasija (cerámica que se rompe) y la puerta.
  - **Personajes:** la esquiva (ropa), el bláster de Pipo (láser) y su torreta que se arma (trabas de metal).
  - **Menús:** mover, confirmar y error.
- Tienen el mismo nombre de archivo que antes, así que el código no cambió. Cada uno quedó al volumen promedio que tenía el sintetizado, para no desarmar la mezcla.
- Se arman con `tools/audio_kenney.py`, que lee los originales guardados en `art_src/audio/kenney/`. `gen_audio.py` ya no los pisa.
- **Siguen siendo sintetizados**, porque Kenney no trae nada parecido: las armas de fuego de Croco y Agucci, los rugidos, el aplauso de Champaka, el balbuceo de los diálogos, el aviso de ataque, la curación, la definitiva, revivir y la música.

## 2026-12-29 — Partículas de golpe: chispas redondas en lugar de cuadrados

- **Arreglado el cuadrado rosa:** el material de las partículas ahora activa `billboard_keep_scale` y usa un punto redondo y suave hecho por código. Es uno solo y lo comparten todas (`Fx.soft_dot()` y `Fx.soft_particle_mesh()`).
- **Pegar:** chispas claras que brillan, más un destello corto (0,16 s) en el punto de impacto. El **crítico** es dorado, con más chispas y más grandes. El destello es tenue a propósito, para no tapar los avisos naranjas.
- **Recibir daño:** gotas rojas que caen, sin destello. El rojo es solo para esto: los avisos de ataque siguen en naranja.
- **Muerte:** nube de sombra violeta más oscura. **Esquiva:** polvo beige. Las dos se desvanecen donde tocan el piso.
- **Humo de Agucci** (garras y Posesión): ahora sí varía de tamaño y crece. Lo agrandé, porque con la textura más suave quedaba en puntitos.
- No cambié daño, hitstop, sacudida de cámara ni la duración de los efectos que ya existían.

## 2026-12-29 — Prueba de estilo cómic (inspirada en Hades), en una escena aparte

- **Es solo una prueba.** El GDD sigue diciendo "estilizado semirrealista (decidido)" y ninguna sala usa esto. Si el grupo elige el estilo cómic, hay que cambiar el GDD antes de pasarlo a las salas.
- **Escena:** `scenes/visual_tests/comic_style_test.tscn`. TAB cambia entre el aspecto actual y el cómic, con las mismas piezas, medidas y choques. Capturas en `docs/capturas/2026-12-29_estilo_comic/`.
- **Causas confirmadas de dos defectos del aspecto actual** (siguen en el juego):
  - Las rayas negras del pasto son briznas vistas de atrás: Godot les da vuelta la normal y quedan sin luz. Se arregla en `grass_blade.gdshader`.
  - Los bloquecitos de la tierra salen del ruido `fract(sin(...))` de `ground_talinorthland.gdshader`, no de SSAO, SSIL ni el relieve. En la prueba uso una textura de ruido.
- **Lo que decidí para la prueba:**
  - Sombras azuladas y no violetas, porque el violeta está reservado para la sombra.
  - Los avisos de ataque son del mismo naranja, pero más opacos y claros: sobre el piso apagado se leían medio rojos.
  - El contorno va solo en personajes y enemigos. Las rocas y la pared tienen el filo gastado más claro, sin línea negra.
  - Los enemigos tienen menos saturación y brillo que los jugadores.
  - Más allá de la pared, el piso se oscurece.

## 2026-12-29 — Prueba de estilo cómic, segunda vuelta

- Sigue siendo **solo la escena de prueba**: ni las salas ni el GDD cambiaron. Capturas en `docs/capturas/2026-12-29_estilo_comic_v2/`.
- **Piso y rocas:** sin rayas diagonales, manchas más suaves y aristas claras más tenues.
- **Pasto:** 4 formas de mata, con tamaño y giro al azar, agrupadas al pie de rocas, árboles y pared. El centro queda despejado.
- **Personajes:** luz de borde y contorno un poco más grueso, que ahora dibuja solo la silueta (antes también marcaba cada pieza de adentro y ensuciaba a Pipo y a Champaka).
- **Jugadores más vivos, enemigos más apagados.** Los colores que ya son intensos no se saturan más: la piel de la Furia de Tali terminaba en el mismo naranja que los avisos de ataque.
- **Metal:** el sombreado cómic no tiene reflejos, así que el metal se oscurece y se tiñe de azul grisáceo.
- **Modo pelea (tecla P):** 4 jugadores (Tali, Agucci, Pipo y Champaka) contra 8 enemigos. P1 lo maneja una persona y los otros tres se manejan solos. Nadie muere y no se guarda nada. Croco no está porque todavía es una cápsula.

## 2026-12-29 — Prueba de estilo cómic, tercera vuelta

- Sigue siendo **solo la escena de prueba**: no cambiaron las salas, el GDD ni los avisos y el destello del juego. Capturas en `docs/capturas/2026-12-29_estilo_comic_v3/`.
- **Avisos siempre a la vista:** donde los tapa una roca o un árbol se dibujan igual, con el relleno más transparente y el borde entero. No pasan por encima de los personajes.
- **Tapados:** silueta plana con contorno, solo en la parte tapada. Enemigos en color hueso, que no es un color reservado; jugadores con su color. Elegí silueta y no roca transparente porque con 12 personajes habría rocas y árboles apareciendo y desapareciendo todo el tiempo. Falta el nombre del jugador tapado, que en las salas sí aparece.
- **Cómo funciona:** las rocas y los árboles marcan sus píxeles en el stencil con un 2 y los personajes con un 1 (`comic_ghost.gdshader`). La pared del fondo y las piedritas no cuentan como algo que tapa.
- **Destello de golpe:** 0,07 s en lugar de 0,12, y aclara el color sin llegar a blanco: se siguen viendo la forma, la sombra y el contorno.
- **Nadie casi negro:** hay un mínimo de claridad para la ropa oscura y para el lado de la sombra, con el color de cada personaje. Con el azul de la sombra, los enemigos quedaban violáceos, que es un color reservado.
- **Piso:** flores claras junto a las matas y piedritas al borde de la tierra y de las rocas. En el centro no hay. Sin flores de colores: los fuertes están reservados y el rosa a la sombra se ve violeta.

## 2026-12-29 — Prueba de estilo cómic: lo que tapa se transparenta (sin siluetas)

- **Al grupo no le gustaron las siluetas**, así que se sacaron de la escena de prueba. Reemplaza lo anotado sobre "Avisos siempre a la vista" y "Tapados" en la tercera vuelta. Capturas en `docs/capturas/2026-12-29_estilo_comic_v4/`.
- **Regla:** si un jugador, un enemigo o un aviso de ataque queda detrás de un árbol, una roca o la pared, se transparenta (75%) solo la parte que tapa: la copa, la roca o un tramo de pared de 2,5 m. El tronco queda entero.
- **Transición:** 0,2 s. Para que no parpadee, una vez transparente el objeto cuenta como un 15% más grande y espera 0,25 s sin tapar a nadie antes de volver.
- **Sombra y colisiones:** la sombra la da una copia que no cambia nunca. Las colisiones no se tocan ni se usan: cada parte tiene su propia forma (`scripts/rooms/occluder_part.gd`).
- **`occlusion_helper.gd`** tiene ahora dos modos. Con partes registradas trabaja como arriba. Sin partes, que es el caso de todas las salas, sigue igual que antes, con siluetas. El GDD todavía pide silueta del color del jugador (Choques): hay que cambiarlo antes de pasar esto a las salas.

## 2026-12-29 — Estilo cómic en una sala de verdad (Piedras paradas, 1-1), con F5

- **Una sola sala, a modo de prueba.** Es Piedras paradas. La lista está en `data/rooms/stage1.tres` (`comic_rooms`): las que no están ahí no cambian. El GDD sigue diciendo "semirrealista (decidido)" y pidiendo siluetas para los tapados; hay que cambiarlo antes de pasar el resto.
- **F5** cambia entre el aspecto actual y el cómic en el momento, también en pausa. Arranca con el actual y queda como lo dejaron hasta cerrar el juego. No usé TAB porque en la partida abre el inventario.
- **Para ir directo:** `scenes/visual_tests/comic_room_start.tscn` es la pantalla de unión de siempre, pero arranca en Piedras paradas con la semilla 15, sin pasar por Birig Bamba. Es una partida común: se registra y da McoinIA.
- **Código compartido** en `scripts/rooms/comic/`, el mismo para la escena de prueba y la partida:
  - `ComicScenery` arma el escenario a partir de lo que ya hay en la sala. Ninguna escena de sala se tocó.
  - `ComicActors` cambia los materiales de personajes, vasijas y avisos.
  - `ComicRoomLook` prende y apaga todo.
  - Los números están en `data/visual/comic_style.tres` y los materiales en `assets/materials/comic/`.
- **Mismas medidas y choques.** Las rocas cómicas tienen el alto que se ve en el juego (en la escena de prueba eran algo más altas). Los árboles son pinos en el lugar y del tamaño de los de KayKit.
- **Vasijas más apagadas:** con la luz cómica quedaban del naranja de los avisos de ataque.
- **De noche y con lluvia** la luz cómica baja en la misma proporción que la del juego.
- **Rendimiento** (`tools/benchmark.gd -- high piedras actual|comic`: 4 jugadores peleando solos contra una oleada entera de 11 enemigos, 1080p, RTX 4060): actual 166 a 173 fps, cómic 144 a 146. Los peores cuadros: 87 a 94 contra 79 a 90. En Medio y Bajo casi no cambia, así que lo que limita es el procesador.
- **Falta para otras salas:** agua, barro, vados, cercos, ruinas, casas, carreta, huesos y utilería todavía no tienen versión cómica. En una sala que los tenga se verían con el aspecto actual. Tampoco el cofre (las puertas se hicieron después, ver abajo).

## 2026-12-29 — Efectos de golpe estilo Hades, empezando por el Maestro Uwey

- **Solo el Maestro (y su tortuga)** en esta tanda; los otros cinco se sumaron después (ver abajo). Un personaje sin `EffectStyle` en `CharacterData.effect_style` usa los efectos comunes. Capturas en `docs/capturas/2026-12-29_efectos_maestro/`.
- **Sistema compartido:** `scripts/fx/attack_effects.gd` (arcos, impactos, muertes; arriba del archivo explica cómo sumarlo a otro personaje), `thrown_glow.gd` (brillo, estela y giro de proyectiles) y `glow_trail.gd` (estela). Los números están en `data/visual/effects/maestro.tres` y los topes en `limits.tres`.
- **El borde del arco lleva el color del jugador**, y los kanjis el suyo, para saber de quién es cada golpe.
- **El Maestro no tiene proyectiles propios.** El brillo con estela y giro se usa en el golpe que devuelve el Kanji Verde, y la estela en el dash del Rojo. No le inventé un ataque nuevo.
- **Golpes fuertes** (micro pausa y sacudida): abanico, golpe giratorio, Kanji Rojo, Kanji Negro y críticos. La caída con Impacto ancestral conserva la micro pausa que tenía, sin sacudida. Los comunes y los de la tortuga ya no congelan a nadie; el pisotón de Provocar ya no sacude. La aparición de la tortuga sigue sacudiendo.
- **Mismo daño y ritmo:** la micro pausa de los golpes comunes también frenaba el combo y los cooldowns. Ese tiempo se sigue descontando sin que se note (`_rhythm_pause`). Medido contra la versión anterior: 20 s pegando dan el mismo daño (688, y 792 con el giratorio). Lo único que cambia es que el enemigo ya no queda congelado 0,045 s por golpe común.
- **Avisos enemigos siempre encima** de los efectos (`Telegraph.DRAW_ORDER`), en todo el juego. Lo que se transparenta en el estilo cómic se dibuja después.
- **Nada de naranja:** los rojos y naranjas de los jugadores se corren a carmín o amarillo en estos efectos (`EffectLimits.safe_color`). El rojo del kanji tiraba a naranja con la luz de la sala.
- **Contra la sopa de luces:** los efectos no suman luz, no hay luces de verdad, salen como mucho 3 destellos y 4 marcas juntos, y con 4 jugadores brillan un 24% menos.
- **Maestro lavado de blanco:** túnica, barba y vendas eran de un crema casi blanco y liso. Se bajaron los tonos y se pintaron pliegues, cuello, puños y ruedo con `tools/modelos/maestro_colores.py`. No cambian la forma ni las animaciones. Si se vuelve a exportar desde Blender, hay que correrlo de nuevo.
- **Rendimiento** (4 jugadores con el Maestro, 11 enemigos, Alta, 1080p, RTX 4060): cómic 139 antes y 152 ahora; actual 163 y 165. Peores cuadros entre 79 y 94, antes y ahora.
- **Error arreglado de paso:** con el estilo cómic prendido, invocar a la tortuga tiraba un error y quedaba con el aspecto actual.

## 2026-12-29 — Efectos de golpe estilo Hades en los otros cinco

- **Todos tienen su `EffectStyle`** en `data/visual/effects/`: Tali, Croco, Agucci, Pipo y Champaka. Capturas en `docs/capturas/2026-12-29_efectos_todos/`.
- **Piezas nuevas del sistema:** `AttackEffects.burst()` (onda de los golpes en área, que se abre hasta el radio real), `AttackEffects.beam()` y `GlowBeam` (rayos), y `ProjectileGlow` (cola y giro de los tiros de un `ProjectilePool`). Los tiros de los enemigos no cambian.
- **Colores:** todo lleva el del jugador, así se sabe de quién es. Excepciones: lo de la sombra de Agucci (kunai, Paso de Sombra, Posesión, eco de la Noche) va en violeta, que está reservado para eso, y el rugido y el estallido de la Furia en carmín. La curación de Champaka sigue en verde agua.
- **Explosiones de Pipo:** eran doradas y naranjas, colores reservados. Ahora llevan el del jugador. El Rastro llameante del Croco pasó de naranja a carmín por lo mismo.
- **Golpes fuertes** (los únicos con micro pausa y sacudida, además de los críticos): tercer Zarpazo, Aplastón, Embestida, Revoleo y Gronk de Tali; Tiro por Contrato y explosiones del Croco; patada, tajos de sombra y Mordida de Agucci; mina, torreta que explota y nave de Pipo; Aplauso, Abrazo y Panzazo de Champaka.
- **Dejan de sacudir** los disparos comunes del Croco (la escopeta y la pistola sacudían en cada tiro) y los pulsos del Riel. La patada, el Tajo de sombra de la Katana de Yole y la Mordida de Agucci ahora sacuden un poco; antes no.
- **La regla está en un solo lugar:** `Combatant.receive_hit` (el que recibe) y `CharacterKit.feel_hit` (el que pega). Vale también para los golpes que salen de objetos y reliquias.
- **Mismo daño y ritmo:** 20 s pegando sin parar dan el mismo daño y la misma cantidad de golpes que antes en los seis, incluidos la Furia, la Posesión y las tres armas del Croco.
- **Error arreglado de paso:** el rayo que baja de la nave de Pipo no se veía nunca, porque el dibujo viejo no sabía apuntar para abajo.
- **Rendimiento:** sin cambios fuera de la variación de la máquina (4 jugadores, 11 enemigos, Alta, 1080p, RTX 4060, con otros programas abiertos). Cómic: 120 a 125 fps antes y 115 a 122 ahora. Actual: 145 a 151 antes y 135 a 142 ahora. Peores cuadros: 64 a 81 antes y 62 a 73 ahora.

## 2026-12-29 — Puertas en estilo cómic

- **Solo se ven con el estilo cómic** (Piedras paradas, F5). En las demás salas, y con el aspecto actual, las puertas siguen igual: salen del piso al terminar. Capturas en `docs/capturas/2026-12-29_puertas/`.
- **Qué son:** arco de piedra roto con enredadera, portal que gira y el premio flotando arriba. Todo por código (`scripts/rooms/comic/comic_door.gd` y `comic_door_meshes.gd`), sin assets nuevos. Colores, tamaños y tiempos en `data/visual/door_style.tres`.
- **Cerradas desde el principio:** las dos puertas de salida están puestas durante la pelea, grises y quietas, con el ícono apagado. O sea que ahora se puede ver qué premios hay antes de terminar. Los premios son los mismos que salían antes con cada semilla.
- **Se prenden cuando se pueden usar:** después de cobrar el premio de la sala, en el mismo momento en que antes salían del piso, y tardan lo mismo (0,7 s).
- **Las que son sorpresa no se muestran cerradas** (Desafío, Tesoro escondido, Cabaña de Pipo): salen del piso ya prendiéndose, para no delatarlas.
- **Colores:** oro dorado, con monedas; objeto plateado frío, con el rombo (como las cartas de "OBJETO"); Desafío frambuesa, con espadas y un rombo dorado; Tesoro dorado, con cofre; Cabaña crema; boss color hueso, con corona. Ninguno usa el naranja de los avisos, el violeta de la sombra ni el verde agua de la curación.
- **Posición y colisión:** iguales. Las puertas nunca tuvieron colisión, y como ahora se ven durante la pelea, se nota que se puede caminar a través del arco. Queda así porque el pedido era no tocarla.
- **Tapan como el resto del escenario:** si alguien o un aviso queda detrás, se transparenta el pilar, la curva, el portal o el ícono que tape. Los avisos se dibujan encima del portal.
- **Rendimiento** (4 jugadores, 11 enemigos, Alta, 1080p, RTX 4060): cómic 156 fps, peores cuadros 103; actual 200 y 114. Son más altos que los de la medición anterior porque la máquina estaba más libre, así que no sirven para comparar entre sí.

## 2026-12-29 — Fase 1 del estilo cómic: detalles pendientes

Capturas en `docs/capturas/2026-12-29_fase1/`.

- **Puertas:** el arco de piedra ahora cierra arriba, con una piedra clave, en vez de estar roto como decía la entrada anterior. El portal tiene forma de arco y abajo se deshace en jirones, con un umbral de piedra y su luz en el piso. Posición y colisión, iguales.
- **Carteles de las puertas:** un 30% más chicos, también con el aspecto actual.
- **Noche:** más luz de luna y de ambiente en los dos aspectos (`light_night` en `data/rooms/stage1.tres`), y un piso de luz más alto en el cómic. **No se tocó la regla de la variante:** los enemigos lejos de toda luz siguen sin verse, porque eso es gameplay y lo pidió el grupo.
- **Antorchas:** si una caía delante de una puerta o de su cartel, se corre al costado más cercano. Como dan luz, cambia un poco qué zona se ve ahí.
- **Pinos:** los de afuera se plantan a la distancia de su copa, así ninguno atraviesa la pared. Vale para todas las salas. Quedan afuera, donde no se llega.
- **Frases y nombres:** van en una capa aparte (`scripts/ui/floating_phrases.gd`), con letra más chica y siempre del mismo tamaño. No se salen de la pantalla, no pisan el título ni los paneles (si el que habla está fuera de cuadro, no se muestran), se apilan sin encimarse y cada personaje muestra una sola a la vez (6 como mucho en total). Los números de daño y el oro siguen igual.
- **Destello de golpe:** suma mucha menos luz (`flash_energy` de 2,2 a 0,14) y nadie destella dos veces en menos de 0,25 s, que antes solo valía para el Gronk Gigante. La estrella de impacto es un 50% transparente. Medido con 4 jugadores pegando: con el aspecto actual, el golpeado estaba tapado de blanco el 5,8% de las veces, y ahora el 0,3%.
- **Rendimiento** (4 jugadores, 11 enemigos, Alta, 1080p, RTX 4060): cómic 133 fps, peores cuadros 74; actual 164 y 93.
- **Tests:** `test_mcoinia.gd` dejaba la dificultad en Fácil y hacía fallar a los de Tali según el orden. Corregido.

## 2026-12-30 — Fase 2 del estilo cómic: todo el Stage 1 y Birig Bamba

Capturas en `docs/capturas/2026-12-30_fase2/`. Es solo aspecto: no cambian balance, colisiones, cámara ni tiempos de ataque.

- **El cómic es el aspecto normal del juego** en todas las salas, el boss, los eventos, los desafíos y Birig Bamba. F5 sigue mostrando el anterior, para comparar. Cuando el grupo lo dé por definitivo se puede sacar.
- **Colores por lugar:** una paleta por escenario, una para el boss y una para Birig Bamba, en `data/visual/palettes/`. Los materiales son los mismos en todos lados.
- **Ruinas:** la tierra es una calle vieja con lajas. **Birig Bamba:** roca de asteroide con lajas, y afuera de las paredes, el vacío. El neón queda como estaba, y se sumó un tubo arriba de las paredes del Salón.
- **Agua, barro y vacío:** pintados. El vacío muestra paredes de tierra que bajan a un azul casi negro. Usan la misma forma que la zona del juego, así que lo que se ve es lo que se pisa.
- **Noche y lluvia:** cambian la luz cómica en la misma proporción que la del juego. De día, cada paleta dice cuánto sigue a la luz de su escenario, porque entera teñía de violeta la sala del boss.
- **Modelos propios** (Blender por script, en `tools/modelos/`): Gronk, Gronk Gigante, mímico y cofre, con sus animaciones los Gronks. El Gigante tiene un cuerno roto, y las púas y grietas de sombra se apagan cuando queda libre. Los Gronks de la estampida y el del Llamado de Tali usan el mismo modelo.
- **El cofre también cambió,** porque el mímico tiene que ser igual a un cofre de verdad. **Tapa del mímico:** se abría para adentro; ahora abre para arriba.
- **Nave y Bombo de Birig Bamba:** se les dio algo de forma (cabina, trompa y aleta; parche y aros). Las colisiones son las mismas.
- **Siguen siendo formas simples:** el Croco, a pedido del grupo; los Birigbambenses, los refugiados y el timbero, porque no hay un diseño en los documentos.
- **Paredes largas del laberinto:** ahora se transparenta el tramo que tapa y no la pared entera.
- **Primer tirón:** los materiales transparentes se preparan mientras carga la sala. Antes se preparaban en plena pelea la primera vez en cada compu.
- **Rendimiento** (4 jugadores, Alta, 1080p, RTX 4060, sin límite de cuadros), promedio y peores cuadros:

| Sala | Enemigos | Cómic | Anterior |
|---|---|---|---|
| Piedras paradas | 11 | 129 / 73 | 168 / 96 |
| La torre | 11 | 130 / 75 | 166 / 72 |
| Telarañas | 14 | 108 / 62 | 141 / 72 |
| Aguante (la más pesada) | 21 a 24 | 102 / 58 | 133 / 75 |
| Gronk Gigante | 6 | 226 / 109 | 250 / 142 |
| Birig Bamba | 0 | 243 | 291 |

  Falta medirlo con Remote Play transmitiendo y en una compu más floja. En la primera corrida de cada sala hubo tirones sueltos que al repetir no volvieron.

### Arreglos después de jugarla (2026-12-30)

- **Se colgaba al volver de un desafío** si antes habían roto la roca del pasaje al Tesoro: el estilo cómic quería redibujar una roca que ya no estaba. Hay un test que pierde un desafío así, y otro que rompe todo lo que se rompe en las salas hechas a mano y vuelve a entrar.
- **Gronks de la estampida:** dejaban avisos de error (sin efecto en el juego) al borrarse.

### Pedidos después de jugar (2026-12-30)

Capturas en `docs/capturas/2026-12-30_pedidos/`.

- **Árbol que se cae** (reportado: tapaba al jugador): le faltaba la versión cómica, así que quedaba con el dibujo viejo y no se transparentaba. Ahora la copa se transparenta parada y mientras cae. Al caer deja un tronco con raíces y ramas; antes quedaba una carreta volcada estirada. Mismo choque y mismo daño.
- **También se transparentan** la cabaña de Pipo y las carpas, que tenían el mismo problema.
- **Aura dorada en los cofres** que se pueden abrir: halo en el piso, velo de luz y chispitas. Se apaga al abrirlos o si están con llave. Es igual en el cofre que muerde, para no delatarlo. Números en `data/visual/chest_aura.tres`.
- **Carreta de "Escoltá la carreta":** modelo propio (`tools/modelos/carreta.py`) con ruedas que giran y tres Talinorteanos sentados. Usan el mismo modelo que los cegados, con sus colores y sin armas. Asumido: saltan en el asiento cuando hablan, festejan al llegar y salen corriendo si rompen la carreta. Vida, velocidad y choque no cambian.
- **Caída al vacío** (pedido del grupo, cambia el balance): saca 15% de la vida como antes, pero como mucho te deja en 1. Si ya estabas en 1, caés. Se mira el número que muestra la barra, que redondea: con 1,4 la barra dice 1, así que cuenta como 1. A los enemigos los sigue matando.

### Jugar online, cada uno en su compu (2026-12-30)

Pedido del grupo, cambia el GDD. Detalle en `docs/ONLINE.md`, capturas en `docs/capturas/2026-12-30_online/`.

**Decidido por el grupo:** la misma pantalla se mantiene, online cada uno tiene su cámara, y el que se desconecta no vuelve a entrar.

**Asumido (se puede cambiar):**
- Una persona por compu. No se mezclan dos en un sillón con otros por internet.
- La pausa online no frena el juego. El que pausa queda quieto y le pueden pegar.
- Si se va el que creó la partida, se termina para todos, y cada uno cobra la McoinIA de lo jugado.
- La puerta la elige el primero que la usa.
- La nave no sale si alguien está comprando o charlando.
- Si un ataque te pega o no, lo decide tu pantalla. Se siente justo con demora; a cambio, no hay control contra tramposos (es para jugar entre amigos).
- Online no se ve la intro: se va directo a Birig Bamba.
- Si caés del todo, tu cámara sigue a un compañero.
- Sin Steam por ahora: se entra con un código. No se confirmó que GodotSteam funcione con Godot 4.7.

**Probado con bots en una sola compu** (sin gente): 2 y 4 jugadores, 1-1, 1-3, el boss y los 9 desafíos, 150 ms de demora con 2% de paquetes perdidos, caer y revivir, perder y volver a empezar, y desconexiones. Todas las compus armaron las mismas salas.

**Sin probar:** entre dos casas de verdad, con el router abriendo el puerto solo. Tampoco cómo se siente con las manos.

## 2026-12-30 — Menús grandes y guía del personaje (confirmado por el grupo)
Pedido del grupo: jugando solo u online, cada uno ve sus propios menús en pantalla completa. Capturas en `docs/capturas/2026-12-30_menus_en_el_juego/`.

- **Cuándo:** con un solo jugador en esa compu. Con amigos en la misma pantalla quedan los paneles chicos de siempre.
- **Dibujos:** el grupo pidió que se vean nítidos o que no estén. Ningún dibujo se muestra más grande que su tamaño real, y los personajes de estos menús son el modelo 3D en vivo. Lo que no tiene arte (objetos, reliquias generales, habilidades del Maestro y el Croco) lleva un rombo con letras.
- **Yole:** habla de cerca y después abre el chaleco: la mercadería está cosida en el forro. "Campera" se tomó como el chaleco que ya tiene; su diseño no cambió.
- **Guía:** F1, o LB en joystick (de prueba). Jugando solo frena la partida; online no. El Croco sale como cápsula porque todavía no tiene diseño.
- **Atajo de prueba:** calidad baja pasó de F1 a F6.
- **Diálogos y demás paneles:** el texto se escribe de a poco (el primer botón lo completa) y los paneles entran con una animación corta. El puesto de McoinIA se puede usar con el mouse.
- **Textos (sin cambiar números):** el ADN fúngico decía "0,3 de chance" y ahora dice "30%". El Acelerador Espiritual muestra en la tienda solo lo que le hace a tu personaje.
- **Prueba rápida:** `scenes/visual_tests/big_menus_prototype.tscn` abre estos menús sin tener que jugar hasta encontrarlos. No guarda nada.

## 2026-12-30 — Ejecutable de prueba para Windows
Para probar el online entre dos casas sin que los demás instalen Godot. El definitivo queda para casi el final.

- **Cómo se arma:** `bash tools/exportar.sh "ruta de Godot"`. Sale en `export/TalinortIA_prueba.zip`, que no se sube al repo. Adentro va `LEEME.txt` con las instrucciones.
- **Dificultades:** el de prueba las trae todas abiertas. Sin eso solo quedaba Fácil, porque las otras se desbloqueaban solo desde Godot. Falta programar el desbloqueo del GDD (Normal al vencer al Gronk Gigante, Difícil al ganar en Normal) antes del definitivo.
- **Misma versión:** la sala de espera avisa si alguien tiene otro .zip, o si uno juega con el ejecutable y otro desde Godot.

## 2026-12-30 — Variedad entre partidas (rama `variedad`)

### 1. Salas sin repetir

- **En la misma partida** no se repite ninguna sala de pelea. Antes solo se evitaba la inmediata anterior, y en 1 de cada 3 partidas completas salía una dos veces.
- **Entre partidas:** las últimas 3 salas vistas en cada escenario entran al sorteo con 1 boleto y las demás con 4 (`room_memory` y `fresh_room_tickets` en `data/rooms/stage1.tres`). De 9 salas, las que ya habían salido en la partida anterior bajan de unas 3 a 1,3 en promedio.
- **Asumido:** no se prohíben del todo, porque con 8 salas por escenario las partidas se volverían predecibles (una partida sí, una no).
- **Se recuerda** en la compu (`user://salas.cfg`), así sirve al cerrar y volver a abrir el juego. También cuentan las partidas abandonadas.
- **Con una semilla elegida** no se usa ni se toca lo recordado: la misma semilla da siempre las mismas salas. En las demás, el registro de la partida guarda `salas_recientes`, para poder reproducir un error.
- **Online:** el que crea la partida manda sus salas recientes, y todas las compus sortean con esas. Cada una anota igual lo que vio.
- **Prueba rápida:** `scenes/visual_tests/variety_start.tscn`. N pasa a la sala siguiente y K baja a los enemigos. No guarda nada.

### 2. Tropas por escenario

Tabla aprobada por el grupo, en el GDD (Enemigos, Stage 1). Capturas en `docs/capturas/2026-12-30_tropas/`.

- **Los grupos** están en `data/rooms/stage1_<escenario>_<combat, elite o survival>*.tres`, en formato "enemigo:cantidad:élites".
- **Vida total de cada pelea,** en promedio y contra los grupos de antes: combate 92% / 98% / 97% (1-1, 1-2, 1-3) y élite 91% / 89% / 89%. Hay un test que avisa si un cambio se aleja mucho. Lo que sube por escenario (más enemigos, vida, daño y escudos) no cambió.
- **Asumido:** en un escenario no se repite un grupo de enemigos hasta que salieron todos.
- **Asumido:** ningún chamán es élite, como antes.
- **Aguante:** mismo ritmo y mismo máximo de enemigos vivos.
- **Arreglado de paso:** si alguien estaba cayendo al vacío justo al cambiar de sala, quedaba invisible el resto de la partida. Ahora entra entero a la sala nueva y esa caída no le saca vida.
- **Prueba rápida:** en `variety_start.tscn`, 1, 2 y 3 llevan a cada escenario, L a una sala de élite y U a una de aguante. A la izquierda se listan los enemigos de la sala.
- **Arreglado después de jugarla:** el juego se colgaba si un árbol vigía daba la alarma en una sala de aguante. Ahora llama cegados. Se jugaron solas las 25 salas en combate, élite y aguante (75 combinaciones) disparando alarmas, eventos y todo lo que se rompe, sin más errores.

### 3. Puertas que se piensan

Tabla aprobada por el grupo, en el GDD (Puertas). Capturas en `docs/capturas/2026-12-30_puertas_nuevas/`.

- **Los números** están en `data/rooms/stage1.tres`: `door_pairs` y `door_pair_weights` (qué pares salen y cuánto), `surprise_min_rarity` y `gold_reward`.
- **Asumido:** en la puerta de Élite el cartel dice "Élite" y, ya en la sala, el premio se llama "Objeto de lujo".
- **Asumido:** cada puerta tiene una línea chica que explica el premio. En la de Oro es la cantidad real del escenario que sigue.
- **Asumido:** si en Objeto sorpresa se usa el Dado para volver a tirar, el objeto nuevo también es raro o mejor.
- **Asumido:** si ya no queda ningún objeto raro o mejor para ofrecer, toca uno común (es casi imposible).
- **Colores:** Objeto sorpresa en rosa perla con un signo de pregunta (en blanco parecía una puerta apagada); Élite en rojo vino con una corona.
- **Prueba rápida:** en `variety_start.tscn`, O abre las puertas sin pelear (cada toque muestra otro par) y P gana la sala para cobrar el premio.
- **Para mirar jugando:** entra un poco más de oro y salen más objetos raros. Además ahora los élites se pueden evitar o buscar, y cada élite da McoinIA.

## Prototipo del Stage 2 (2026-12-30, rama `stage2-prototipo`)

El grupo aprobó la propuesta con cambios (están al principio de `docs/propuesta_stage2.md`, junto con lo que se midió). Hecho: solo las 2 plataformas, en una escena aparte. Capturas en `docs/capturas/2026-12-30_stage2_prototipo/`.

- **Cómo probarlo:** `scenes/visual_tests/stage2_start.tscn`. K gana la pelea, V tira una ráfaga en la plataforma B, N empieza de nuevo y O (antes de unirse) lo juega online. No guarda nada.
- **Los números** (viaje, viento, puente, oleadas y colores) están en `data/stage2/prototype.tres`; los que no figuran ahí usan el valor de `scripts/data/sky_prototype_config.gd`.
- **Cómo está hecho:** en el vuelo la nave y los jugadores no se mueven; se mueven las plataformas y la ciudad. Por eso online no hay nada nuevo que sincronizar: el anfitrión solo avisa la elección, el momento de acercarse y las ráfagas.
- **Asumido:** en la prueba son 3 viajes, alternando las dos plataformas. Los premios de los carteles son de adorno, no se gana oro y los que caen se levantan solos.
- **Asumido:** el viento va hacia un costado, empuja un poco más a los enemigos (2,4 m/s contra 2,0) y no toca a los que todavía están esperando.
- **Asumido:** los refuerzos llegan en dos lanchas, una por lado.
- **Falta, ya decidido:** la toma de la torre (primera cinemática) no estaba en el pedido del prototipo.
- **Medir:** `tools/stage2_benchmark.gd`. Online, `tools/net_bot.gd` con `scene=`.

### Por qué bajaban a 58 los fps en Aguante (Stage 1)

Diagnóstico y propuesta. **Aplicado el 2026-12-31** (ver "Arreglos de fps", al final). Medido con 4 jugadores y de 21 a 24 enemigos.

- **No es la placa de video**, que trabaja 2,8 ms por cuadro. Es el procesador, con tareas chicas que repite en cada cuadro: animar unos 27 esqueletos (1,5 ms), copiar los materiales del estilo cómic (1,0 ms) y redibujar todo el HUD (0,8 ms).
- **Parte del 58 era variación de la medición:** la misma prueba repetida dio 54, 70 y 72.
- **Propuesta:** copiar los materiales solo cuando algo cambia, redibujar el HUD solo cuando cambia un número y animar a los enemigos 30 veces por segundo, por turnos. Simulado, los peores momentos pasan de 65-74 a 80-86 fps, y el promedio de 123-133 a 170-194.
- **Queda aparte** un corte único de unos 35 ms con los primeros golpes de cada sesión: la placa prepara 3 dibujos por primera vez. Se arregla dibujándolos durante la carga.

## Tali nuevo, prueba (2026-12-30, rama `tali-nuevo`)

- **Pedido:** ver hasta dónde se puede llegar con el modelo de un personaje, empezando por Tali.
- **Qué es:** modelo hecho de cero a partir de los dibujos del grupo (frente, costado y espalda), con textura pintada, 59 huesos y las 7 animaciones rehechas. El tapado y la protuberancia se mueven solos con cada animación.
- **No cambia el juego:** mismo alto, choque, daño y tiempos. Pasa de 57.000 a 91.000 triángulos. En Piedras paradas, con 4 jugadores y 11 enemigos, da 170 fps contra 175 del anterior.
- **El anterior queda guardado** (`tali_prueba.glb`): para volver, cambiar `model_path` en `data/characters/tali.tres`.
- **La Furia nueva (mismo día):** al grupo le gustó Tali, así que la bestia se rehízo igual: de cero, desde los dibujos del grupo, con textura pintada, 60 huesos y sus 11 animaciones (quieta, caminar, correr, tres zarpazos, embestida, aplastón, revoleo, rugido y caída). El chaleco y la cola se mueven con peso, y un test controla que no salten.
  - **Color:** se mantiene lo que pidió el grupo el 2026-11-27: más roja que en el dibujo, rojo ocre profundo. Medido en el juego, su tono es 10° y el de los avisos de ataque va de 24° a 33°, así que no se confunden.
  - **No cambia el juego:** mismo alto, choque, daño y tiempos; cada golpe cae en el mismo momento que antes. Con Tali siempre en Furia, 4 jugadores y 11 enemigos, da 149 fps contra 156 de la anterior.
  - **La anterior queda guardada** (`tali_furia_prueba.glb`): para volver, cambiar `model_variants` en `data/characters/tali.tres`.
- **Tapado corregido (mismo día):** al grupo le gustó el modelo, pero el tapado se movía raro al caminar y correr: las puntas de adelante se daban vuelta y saltaban hasta 46 cm entre dos cuadros. Ahora cuelga de la cadera, solo se abre hacia afuera cuando pasa una pierna y las tiras vecinas se mueven juntas (`tools/modelos/tali2/coat.py`). El salto más grande quedó en 6 cm y hay un test que lo controla. La protuberancia también se suavizó.
- **El viaje en nave del Stage 2** no convenció del todo: se va a cambiar más adelante.

## Modelos nuevos de los demás personajes (2026-12-30, rama `tali-nuevo`)

- **Pedido:** al grupo le encantó la Furia y pidió hacer todos los demás con la misma calidad, seguidos y sin esperar el OK entre uno y otro. Los dibujos originales no se suben, porque el repo es público.
- **Croco:** era una cápsula y ahora tiene modelo, a partir de los dibujos del grupo: sombrero, poncho, monóculo, cicatrices, boleadoras y cola, con 11 animaciones.
  - **Arma adaptativa:** es una sola y se transforma. Escopeta, revólver y rifle, según el modo; el francotirador es para el Tiro por Contrato y el cañón láser, para el Riel. El dibujo no dice qué forma va con cada habilidad: lo asumí por el nombre. La energía entre las chapas es azul, como en el dibujo; el verde agua queda para la curación.
  - **Alto:** 2,15 m con el sombrero (2 m sin él, como todos). El choque sigue siendo el de la cápsula.
  - **Señuelo:** el holograma ahora tiene la forma del Croco en vez de una cápsula.
  - **No cambia el juego:** mismos tiempos, daño y lugar de donde salen los tiros. Con 4 jugadores y 11 enemigos da 141 a 144 fps, contra 142 a 145 con la cápsula.
- **Agucci:** modelo nuevo con sus 17 animaciones, a partir de los dibujos "sin brazo rojo". También se rehicieron la katana, la vaina y el subfusil, en un solo archivo.
  - **Sombra consumida (Posesión):** usa el mismo esqueleto y las mismas animaciones. Tiene pelo, ojos rojos, brazos y piernas de sombra con garras y púas, y la capa rota.
  - **Capa:** cae con peso como el tapado de Tali, y la vaina la acompaña. En Posesión la katana y el subfusil siguen a la vista, guardados, porque así están en el dibujo.
  - **Color:** el azul de la capa va un poco menos violeta que en el dibujo, porque el violeta está reservado para la sombra.
  - **No cambia el juego:** mismos tiempos y daño. En la misma sesión dio 141 fps en combate, contra 122 con el modelo anterior.
- **General Pipo:** modelo nuevo a partir de sus dibujos, con el arma incluida y sus 9 animaciones. La torreta también es nueva.
  - **Arma:** cuelga de la mano derecha y la izquierda la sostiene de la manija de arriba. Las bobinas y los rayos se prenden con la racha, igual que antes.
  - **Torreta:** mismo alto, misma salida del tiro y mismo modo de apuntar. El lente toma el color que le pasa el juego.
  - **Color:** el óxido de la torreta va más marrón que en el dibujo, para no acercarse al naranja de los avisos.
  - **No cambia el juego:** mismos tiempos y daño. (Corregido el 2026-12-31: la medición de fps que había acá no valía, porque Pipo no jugaba en el benchmark. La buena está en el Maestro.)
- **Capitán Champaka (2026-12-31):** modelo nuevo a partir de sus dibujos: sombrero de musgo con hongos, brazo derecho de raíces y micelio, piernas de raíces, y 10 animaciones. Mide lo mismo que antes (2,4 m con el sombrero). El faldón del chaleco cuelga con peso.
- **Hongos del sombrero:** son menos y más grandes que en el dibujo, porque a la distancia del juego los chiquitos se veían como ruido.
- **Champaka caído:** queda panza arriba (los otros caen de frente), para que el sombrero no se hunda en el piso.
- **Floración:** el hongo gigante y las siete plantitas también son nuevos, con los mismos tamaños y sin naranja ni violeta. El honguito que cura se dejó como estaba, para que se siga leyendo igual.
- **Maestro Uwey (2026-12-31):** modelo nuevo a partir de sus dibujos, con el bastón en la mano y sus 14 animaciones. Mide lo mismo que antes (2 m).
  - **Postura:** encorvado, pero menos que en el dibujo, para que se le vea la cara desde la cámara del juego.
  - **Bastón:** camina apoyándolo de verdad en el piso. Para pegar lo agarra casi de la punta, así llega más o menos hasta donde pega el golpe.
  - **Kanji Verde:** la postura ahora dura los 3 segundos de la habilidad (antes la animación se cortaba al primer segundo).
  - **Telas:** la bata cae con peso como el tapado de Tali, y las mangas cuelgan solas. La ropa va en crema apagado, para que no se vea lavado de blanco.
  - **No cambia el juego:** mismos tiempos y daño.
  - **Fps** (Tali, Pipo, Champaka y Maestro, calidad Alta, promedio de 3 corridas): con Pipo y el Maestro nuevos da 175 en combate y 119 en aguante con 24 enemigos; con los dos anteriores, 195 y 128.
- **Benchmark:** ahora se puede elegir quiénes juegan (cuarto dato). Antes eran siempre Tali, Croco, Agucci y Champaka.
- **Stewie, la tortuga del Maestro (2026-12-31):** modelo nuevo a partir de sus dibujos, con 7 animaciones. Mide lo mismo que antes (2,1 m) y ahora camina en cuatro patas de verdad.
  - **Color:** la garra encendida va en rojo carmesí y no en naranja, y el caparazón más oscuro que en el dibujo, porque con la luz del juego se acercaba al dorado. Los dos colores están reservados.
  - **Provocación:** el brillo bajó mucho (de 2,0 a 0,22), porque la dejaba toda blanca durante los 3 segundos. El saltito ahora termina apoyado en el piso.
  - **Paso:** la animación de caminar puede ir un poco más rápido, para que las patas no patinen. La velocidad de Stewie no cambió.
  - **No cambia el juego:** mismos tiempos, daño, alcance y choque. En la escena de prueba no bajó los fps.
- **Visor de modelos:** con el Maestro elegido, **F** muestra a Stewie.
- **Test de Tali:** "Le dolió el revoleo" fallaba según el orden, porque otro test dejaba puesta una reliquia del Maestro. Ahora cada test de Tali arranca con una partida limpia. No era un error del juego.

## Arreglos de fps (2026-12-31, rama `tali-nuevo`)

El grupo dio el OK a los cuatro arreglos propuestos. No cambian daño, tiempos ni choques.

- **Estilo cómic:** los materiales se copian solo mientras cambian. Lo quieto se revisa cada 6 cuadros, y un golpe avisa, así el destello sale en el mismo cuadro.
- **Interfaz:** barras y habilidades se redibujan solo si cambió algo que se vea. El cartel de la sala y la transparencia de los paneles se revisan 10 veces por segundo. Las barritas de vida escondidas no hacen nada.
- **Enemigos:** con más de 8, cada uno se anima 30 veces por segundo, por turnos. Con 8 o menos, y siempre el Gronk Gigante, en todos los cuadros.
- **Corte de los primeros golpes:** los efectos ya se ensayaban al cargar, pero por tiempo, y la carga larga los borraba antes de dibujarlos. Ahora esperan a que termine. También se ensayan las barritas de vida, las estelas y las partículas, y de nuevo si se cambia la calidad.
- **De paso:** la Furia de Tali y la Sombra de Agucci ya no se animan mientras están escondidas.
- **Resultado** (Aguante, 24 enemigos, calidad Alta, 1080p, RTX 4060; Tali, Pipo, Champaka y Maestro; 4 corridas de cada versión, alternadas): el promedio pasa de 139 a 188 fps y los peores momentos de 61 a 80. Los 38 a 47 anotados antes eran con otros programas usando el procesador: por eso ahora se miden las dos versiones alternadas.

## Arreglos, Yole antes del boss, HUD nuevos y selección 3D (2026-12-31, rama `tali-nuevo`)

- **Joystick en los menús:** faltaban A (aceptar) y B (volver) en el menú de inicio, las opciones y la pantalla online. En la online hay un botón **Pegar**, porque con joystick no se puede escribir el código.
- **Maestro, saltar y kanjis:** saltar ya no corta nada del kanji. Los que giran siguen girando, el que se elige en el aire sale al caer, los dos cortes del Negro y el giro del Rojo salen igual, y el Verde sigue devolviendo. Lo que sí se corta es el golpe del bastón.
- **Maestro, velocidad al pegar:** pasa de 40% a 85% (75% en el abanico y el giro). Se ajusta en los datos: `staff_move_multiplier` y `staff_heavy_move_multiplier`. El daño y el ritmo no cambian.
- **Agucci tenebroso:** la ofrenda da una reliquia, con las chances de la Mystery Box (17,5% maldita, 75% rara, 5% épica, 2,5% legendaria). El cofre bueno que deja al morir también da reliquia, nunca maldita: ya costó una pelea.
- **Nada en el vacío:** todo lo que aparece en una sala busca el piso firme más cercano (vasijas, tenebroso y sus saltos, Cobrador, cofres, refuerzos, torretas, hongos, Stewie). El oro que cae en un pozo vuela hacia su dueño. Un test lo revisa en todas las salas hechas a mano, también con el puente roto.
- **Yole antes del boss:** el grupo pidió 3 "items" con rerolls. Se tomaron como **objetos de sala**, no reliquias. Aparece en la última sala del 1-3, ya limpia, al lado de la puerta del Gronk Gigante, y no adentro de la arena: así se compra sin apuro. Los precios (40, 75, 140 y 240) son propuesta: el oro que queda después de Birig Bamba alcanza para dos o tres. Se ajustan en `data/shop.tres`.
- **HUD del Maestro y del Croco:** con las piezas del grupo; los seis personajes ya tienen el suyo. El del Croco se recortó de la imagen entera: los números, los textos y las barras los dibuja el juego. Sus tres modos de arma muestran el arma, y el que tenés va marcado.
- **Almas del Maestro:** la barra ahora va de 0 a 200, con una llama en cada hito (25, 50, 100, 150 y 200). Antes se llenaba de hito en hito.
- **Kanjis:** se usan los trazos del grupo, arriba de la cabeza y en el casillero de la habilidad mientras giran. Los colores salen de un solo lugar (`KanjiSign.COLORS`). El Negro lleva borde y brillo turquesa, porque solo no se ve en pisos oscuros. Tamaño y altura se ajustan en los datos: `kanji_sign_size` y `kanji_sign_height`. Falta el arte de los sellos de papel: el lugar ya está (`Seal`).
- **Selección de personaje en 3D:** pedido del grupo: la vista de la sala de espera de Fortnite, con la información de Risk of Rain 2. Los controles de siempre no cambian; se suman arriba y abajo para ver habilidades, R o Y para la otra forma y el mouse. Online, cada uno se ve adelante y a sus amigos a los costados. El fondo es la ilustración del menú, fuera de foco a propósito: a pantalla completa y nítida se notaría que no es Full HD.
- **Selección, código:** el claro es `LobbyStage`, el panel `LobbyPanel` y el personaje `ActorFigure` (lo comparte con la guía). Un test revisa que todos los textos entren, con los seis personajes y sus dos formas.
- **Burbuja del escudo:** el centro ahora es casi transparente y el borde va marcado: tapaba a los personajes nuevos. Con menos escudo, el borde se afina. Destella solo al ganar escudo o absorber un golpe, no cuando se gasta solo.
- **Armas del Croco (confirmado por el grupo):** el dibujo del francotirador es el del Tiro por Contrato y el del cañón, el del Riel.

## Menú de pausa, chamán y final con la nave (2026-12-31, rama `tali-nuevo`)

Pedido del grupo.

- **Menú de pausa:** una lista que se recorre, con la opción elegida en dorado (`WordMenu`, sirve para otros menús). Salir de la partida pregunta primero, con el "no" marcado.
- **Chamán, números (propuesta):** frasco 8 de daño, fuego 9 por segundo durante 3,5 s, uno cada 4,5 s; rezo cada 9 s, 45% más rápidos por 5 s a hasta 4 cegados. La vida (220) no cambia. Se ajustan en `data/enemies/chaman_sombra.tres`. Los cegados acelerados pegan más seguido, pero su aviso naranja dura lo mismo, para que se pueda esquivar. El fuego recién quema a los 0,5 s de caer.
- **Colores:** el fuego es violeta (sombra), pero el lugar donde va a caer se avisa en naranja, como todos los ataques.
- **Final del boss:** los enemigos que quedan se deshacen sin dar oro ni contar como muertos.
- **La nave la maneja Yole Sajor:** el grupo pidió que no llegue sola. Ya es el transa que consigue todo, así que le pusimos fletes. Es la misma nave que está estacionada en Birig Bamba, que ahora tiene este modelo.
- **Estadísticas:** no salen al ganarle al Gronk Gigante. Como el Stage 2 no existe, por ahora la partida se registra como ganada ahí, y las estadísticas con la McoinIA salen al usar la nave de Birig Bamba.
- **Error viejo del online:** si el golpe final al Gronk Gigante lo daba el anfitrión, a los demás les quedaba vivo y no recibían su oro. Arreglado.
- **Carteles de arriba:** los largos bajan de renglón y, en la pelea del boss, van debajo de su barra de vida. Se encimaban con la barra y con el consejo.
- **Online:** cambió lo que se mandan las compus (`Net.PROTOCOL` 3). El `.zip` anterior no es compatible.
- **Bots:** `tools/net_bot.gd` suma `finale`, `guest_kills` y `guest`, para probar el final online.
- **Chamán, segunda vuelta (el grupo lo probó y estaba muy fuerte):** se sacó la zona del piso que lastimaba todo el tiempo y casi no dejaba pegarle. En su lugar, si alguien se acerca, hace una explosión corta: 10 de daño, 2,8 m, 0,9 s de aviso naranja y 5 s entre una y otra (propuesta). Aturdirlo la corta. El frasco, el rezo y la vida no cambian.
- **Menú de pausa, segunda vuelta:** el grupo pidió sacar "Guía de tu personaje" y "Lo que juntaste". Siguen con sus teclas: F1 / LB y Tab / Back.
- **Menú de opciones:** hereda la estética de la pausa (pedido del grupo): la misma lista con letras grandes, la elegida en dorado y el juego desenfocado atrás. Los volúmenes se ven como gemas prendidas. Es el mismo menú en la pausa y en el menú principal.
- **"Lo que juntaste", nueva** (el grupo eligió una de tres ideas; las otras dos están en `docs/capturas/2026-12-31_ideas_lo_que_juntaste/`): tu personaje en el medio, objetos a la izquierda, reliquias y mejoras a la derecha, y abajo qué hace lo marcado. Cuadrado = objeto, rombo = reliquia, círculo = mejora; el borde es la rareza, el símbolo es lo que hace y las gemitas, el nivel (propuesta). Con muchas cosas los íconos se achican para que entre todo. Los símbolos los dibujamos nosotros y se asignan en `data/visual/loot_symbols.json`: un objeto nuevo sin estadística necesita su línea ahí (un test avisa). Se prueba con `scenes/visual_tests/inventory_test.tscn`.
