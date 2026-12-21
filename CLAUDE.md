# Juego de reciclaje para Roblox

Juego original de Roblox sobre manejar un centro de reciclaje. Toma como idea la mecánica general de los simuladores de reciclaje, pero **no copia ningún juego existente**: nombre, arte, personajes y niveles son propios.

## Bucle de juego (lo que ya funciona)

1. **Lote propio**: al entrar, cada jugador recibe uno de los 8 lotes (70x60), 4 a cada lado del centro, separados por 30 studs de pasto con árboles (hay espacio para agrandarlos: `LOT_W`/`LOT_D` en Mapa.luau). No se compra. Solo el dueño ve un cartel "⭐ Tu lote" sobre el suyo (lo crea el cliente con el atributo `LotName`).
2. **Camiones por nivel** (`Items.TRUCKS`): **Pedir basura (E)** en el poste del lote propio abre un catálogo (mismo cartel de madera que la tienda). 8 camiones, de la Carretilla del barrio (gratis, 10 objetos) al Camión dorado ($20M, 50 objetos). Cada uno cobra el viaje, trae `count` objetos, multiplica su valor por `mult` y tiene sus chances de rareza (`weights`). Precios pensados para que cada viaje deje ~2.5 veces lo que cuesta. Máximo 80 objetos por lote. **Retirar reciclaje (R)**: el camión se lleva lo de los cestos y paga.
3. **Basura variada**: cada camión trae objetos al azar de la carpeta `ReplicatedStorage.Basura` (subcarpetas Plastico, Vidrio, Metal, Carton; 10 ejemplos armados con piezas en cada una). Se pueden agregar o reemplazar modelos a mano (ver abajo).
4. **Juntar**: cada objeto tiene un ProximityPrompt "Recoger". Solo el dueño del lote puede juntar. Lo juntado va a la mochila, que tiene capacidad limitada (empieza en 10).
5. **Herramientas** (se compran en la Tienda), por niveles: Manos (alcance 8, 1 por vez), Pinza recolectora ($150, alcance 12, 2 por vez), Rastrillo ($400, alcance 16, 4 por vez) y Aspiradora industrial ($1000, alcance 24, 8 por vez). Al tocar un objeto se juntan también los más cercanos dentro del radio de la herramienta. La herramienta se ve en la mano derecha.
6. **Clasificar**: cada lote tiene al frente 4 cestos (Plástico, Vidrio, Metal, Cartón). Cada uno recibe el **siguiente** objeto de la mochila (cola FIFO). Si está bien, suma a lo clasificado (el cartel del cesto muestra cuántos hay); si está mal, el objeto se pierde.
7. **Cobrar**: con **Retirar reciclaje (R)** en el poste, el camión viene, se lleva lo de los cestos y paga según el precio de cada material. Los contenedores y la venta del centro siguen andando y usan lo mismo (`deposit`/`payout` en el servidor).
8. **Mochilas** (se compran en la Tienda), por niveles: Bolsa de arpillera (10 lugares, gratis), Mochila ($50, 15), Mochila grande ($150, 25) y Mochila de expedición ($400, 40). Se ve en la espalda.
9. **Tienda**: puesto con toldo y un vendedor al lado de la estación RECICLA. Con "Hablar" se abre un cartel de madera con las pestañas Herramientas y Mochilas; cada tarjeta tiene vista 3D, datos y botón Comprar. Los niveles se compran en orden.

El HUD (abajo a la izquierda) muestra la mochila, la herramienta, una vista 3D giratoria del siguiente objeto, su nombre y lo clasificado. Los avisos aparecen arriba, en el centro.

## Estructura (Rojo 7.8.1)

```
default.project.json         mapeo de Rojo
src/shared/Items.luau        -> ReplicatedStorage.Shared.Items: materiales y precios, los 40 ejemplos de basura (DEFAULTS), folder()/list()/find()/build()
src/shared/Models.luau       -> ReplicatedStorage.Shared.Models: modelos armados con piezas (basura, contenedores, mochilas, herramientas, camión) y niveles de herramienta (TOOLS)
src/server/Main.server.luau  -> ServerScriptService.Server.Main: comportamiento (prompts, lotes, economía, mochila) sobre el mapa existente
src/client/Hud.client.luau   -> StarterPlayerScripts.Client.Hud: HUD, vista previa 3D, avisos
src/client/Shop.client.luau  -> StarterPlayerScripts.Client.Shop: panel de la tienda (se abre con el prompt HablarTienda)
src/tools/Importar.luau      -> ServerStorage.Importar: importa algunos modelos de la Creator Store a la carpeta Basura (lista ASSETS)
src/tools/Mapa.luau          -> ServerStorage.Mapa: arma Workspace.Mapa (predio amurallado: edificio, contenedores 2x2, cintas, estación RECICLA, caminos, 8 lotes, árboles)
plugin.project.json + src/plugin/Plugin.server.luau -> plugin de Studio "Reciclaje" (botones Armar mapa / Importar modelos)
```

- Para cambiar el juego hay que editar los archivos y Rojo los sincroniza con Studio (`rojo serve`, puerto 34872). No hay que editar scripts dentro de Studio.
- El estado de cada jugador vive solo en el servidor (tabla `state`). Se replica al cliente con **atributos del Player** (`BagCount`, `Capacity`, `NextItem`, `Sorted_<Tipo>`, `ToolLevel`, `ToolName`, `PackLevel`, `BackpackName`) y los avisos van por el RemoteEvent `ReplicatedStorage.Notify`.
- La plata está en `leaderstats.Dinero`.
- **Mapa editable**: el botón **Plugins → Armar mapa** arma `Workspace.Mapa` desde cero (el anterior queda en `ServerStorage.Mapa_respaldo_<fecha>`) y queda guardado en el lugar para editarlo a mano. El servidor busca las piezas **por nombre**: `Mapa.CentroDeReciclaje.{Contenedor_<Tipo>, Venta}` (cada una con su ProximityPrompt), `Mapa.CentroDeReciclaje.Tienda` (el cliente abre la tienda con cualquier prompt llamado `HablarTienda`; las compras van por la RemoteFunction `ReplicatedStorage.Comprar`), `Mapa.Ruta.{Entrada, Cruce}` (puntos invisibles del recorrido del camión), y cada Model de `Mapa.Lotes` con `Terreno` es un lote (además: `PedirCamion` con los prompts `Pedido` y `Retiro`, `Cesto_<Tipo>` con su prompt, `Parada` = donde frena el camión). El camión va Entrada → Cruce → camino lateral → Parada. Si no hay `Workspace.Mapa`, lo arma al darle Play.
- **No rearmar el mapa del usuario**: el usuario edita el mapa a mano (construye y borra cosas), así que los cambios nuevos al mapa se agregan como un arreglo idempotente en `Mapa.patch()` (botón **Aplicar cambios**), además de en `Mapa.build()`. No pedirle que use Armar mapa.
- **Plugin**: sus botones clonan y usan el `Mapa`/`Importar`/`Shared` que Rojo sincroniza en el lugar, así que cambiar esos archivos no requiere reinstalarlo. Solo si cambia `src/plugin/` hay que correr `rojo build plugin.project.json --plugin Reciclaje.rbxm` y reiniciar Studio (no recarga plugins en caliente).
- **Rojo no relee `default.project.json` mientras corre**: si se agrega un archivo nuevo al proyecto, hay que reiniciar `rojo serve` y reconectar en Studio.
- **Carpeta de basura** (`ReplicatedStorage.Basura/<Material>`): cada Model o Part adentro es un tipo de basura. El **nombre** es lo que ve el jugador y la **subcarpeta** decide el contenedor correcto. Al aparecer se le borran los scripts, se ancla, se le saca la colisión y se escala para que su lado más largo mida el atributo numérico `Tamano` (2.5 si no lo tiene). La carpeta se crea con los ejemplos (`Items.DEFAULTS`) si no existe, tanto con "Armar mapa" como al darle Play; si ya existe no se toca. Para volver a los ejemplos: borrar la carpeta y tocar "Armar mapa". Atributo opcional `Valor` = lo que paga (si no, el precio del material). Cada objeto que aparece sale con una de 7 rarezas (`Items.RARITIES`: Común, Poco común, Rara, Épica, Legendaria, Mítica, Secreta) según las chances del camión; la rareza multiplica el pago y el tamaño y agrega partículas de color (de Legendaria para arriba también brilla; Secreta, arcoíris). Valor = (`Valor` o precio del material) × rareza × `mult` del camión. La mochila guarda `{name, type, rarity, value}`, los cestos acumulan cantidad (`sorted`) y plata (`value`), y el HUD busca el modelo con `Items.find(type, name)` (atributos `NextItem`, `NextType`, `NextRarity`).

## Limitaciones actuales (atajos a propósito)

- Carteles flotantes (`Mapa.label`): tamaño en studs (por defecto 4x0.9) y `MaxDistance` 40, para que no tapen la cámara.
- El piso, el tablero, la venta y las mejoras siguen siendo bloques simples (se pueden reemplazar a mano si conservan el nombre y el prompt).
- Los modelos con piezas y la mochila en la espalda todavía no se probaron en Studio.
- El progreso no se guarda (falta DataStore, que necesita el juego publicado).
- No se probó con varios jugadores a la vez. El objetivo es soportar al menos 8 (hay 8 lotes; falta poner 8 como máximo de jugadores en la configuración del juego).
- La vista previa 3D del HUD quedaba vacía en la primera versión; se reescribió, pero todavía no está confirmado que ande.

## Plan RNG en etapas (acordado)

1. ✅ Camiones por nivel, 7 rarezas y números abreviados (`Items.fmt`).
2. Mutaciones (aparte de la rareza, con efecto visual), tamaño al azar y estadística de Suerte (tienda, adornos del lote, eventos globales).
3. Clasificación que evoluciona: cestos de a uno → "tirar todo un material" → clasificadora automática (un solo cesto, vacía la mochila entera) → compactadora (vende al instante con bonus) → planta (también junta sola).
4. Lotes ampliables por jugador ("Ampliar lote" en la tienda; se aplica con `Mapa.patch`, sin rearmar).
5. Guardado (DataStore, requiere publicar), índice de basura y recompensa diaria.

Pendiente: los precios de herramientas y mochilas quedaron bajos para la economía nueva.

## Próximos pasos acordados

1. Confirmar en Studio el lote propio, el camión y las herramientas.
2. **Máquinas** que faciliten el trabajo (por ejemplo, una cinta clasificadora o un vehículo con más capacidad).
3. **Empleados** que trabajen solos y generen ganancias.
4. Después: estética, modelos del mapa, guardado de progreso y multijugador.

## Forma de trabajar

- Hablar en español rioplatense (voseo).
- Cambios chicos y completos. Primero que el juego funcione, después lo lindo.
- Antes de dar algo por hecho, validar con `rojo build -o test.rbxlx`. Lo que no se pudo probar en Studio se avisa.
