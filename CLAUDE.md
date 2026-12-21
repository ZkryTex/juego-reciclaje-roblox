# Juego de reciclaje para Roblox

Juego original de Roblox sobre manejar un centro de reciclaje. Toma como idea la mecánica general de los simuladores de reciclaje, pero **no copia ningún juego existente**: nombre, arte, personajes y niveles son propios.

## Bucle de juego (lo que ya funciona)

1. **Lote propio**: al entrar, cada jugador recibe uno de los 8 lotes (70x60), 4 a cada lado del centro. No se compra. El cartel flotante de color del lote muestra el número y el dueño.
2. **Camión**: en el poste naranja del lote se pide un camión, que entra por el portón sur, sigue los caminos y deja 25 objetos repartidos por el lote (máximo 60 en el lote). Se puede pedir otro cuando el camión se va.
3. **Juntar**: cada objeto tiene un ProximityPrompt "Recoger". Solo el dueño del lote puede juntar. Lo juntado va a la mochila, que tiene capacidad limitada (empieza en 10).
4. **Herramientas** (se compran en la Tienda), por niveles: Manos (alcance 8, 1 por vez), Pinza recolectora ($150, alcance 12, 2 por vez), Rastrillo ($400, alcance 16, 4 por vez) y Aspiradora industrial ($1000, alcance 24, 8 por vez). Al tocar un objeto se juntan también los más cercanos dentro del radio de la herramienta. La herramienta se ve en la mano derecha.
5. **Clasificar**: 4 contenedores (Plástico, Vidrio, Metal, Cartón). Cada uno recibe el **siguiente** objeto de la mochila (cola FIFO). Si está bien, suma al stock clasificado; si está mal, el objeto se pierde.
6. **Vender**: cobra todo lo clasificado según el precio de cada material.
7. **Mochilas** (se compran en la Tienda), por niveles: Bolsa de arpillera (10 lugares, gratis), Mochila ($50, 15), Mochila grande ($150, 25) y Mochila de expedición ($400, 40). Se ve en la espalda.
8. **Tienda**: puesto con toldo y un vendedor al lado de la estación RECICLA. Con "Hablar" se abre un cartel de madera con las pestañas Herramientas y Mochilas; cada tarjeta tiene vista 3D, datos y botón Comprar. Los niveles se compran en orden.

El HUD (abajo a la izquierda) muestra la mochila, la herramienta, una vista 3D giratoria del siguiente objeto, su nombre y lo clasificado. Los avisos aparecen arriba, en el centro.

## Estructura (Rojo 7.8.1)

```
default.project.json         mapeo de Rojo
src/shared/Items.luau        -> ReplicatedStorage.Shared.Items: materiales, precios, objetos (forma/colores/ID de modelo), build()/sizeOf()
src/shared/Models.luau       -> ReplicatedStorage.Shared.Models: modelos armados con piezas (basura, contenedores, mochilas, herramientas, camión) y niveles de herramienta (TOOLS)
src/server/Main.server.luau  -> ServerScriptService.Server.Main: comportamiento (prompts, lotes, economía, mochila) sobre el mapa existente
src/client/Hud.client.luau   -> StarterPlayerScripts.Client.Hud: HUD, vista previa 3D, avisos
src/client/Shop.client.luau  -> StarterPlayerScripts.Client.Shop: panel de la tienda (se abre con el prompt HablarTienda)
src/tools/Importar.luau      -> ServerStorage.Importar: importa los modelos de la Creator Store
src/tools/Mapa.luau          -> ServerStorage.Mapa: arma Workspace.Mapa (predio amurallado: edificio, contenedores 2x2, cintas, estación RECICLA, caminos, 8 lotes, árboles)
plugin.project.json + src/plugin/Plugin.server.luau -> plugin de Studio "Reciclaje" (botones Armar mapa / Importar modelos)
```

- Para cambiar el juego hay que editar los archivos y Rojo los sincroniza con Studio (`rojo serve`, puerto 34872). No hay que editar scripts dentro de Studio.
- El estado de cada jugador vive solo en el servidor (tabla `state`). Se replica al cliente con **atributos del Player** (`BagCount`, `Capacity`, `NextItem`, `Sorted_<Tipo>`, `ToolLevel`, `ToolName`, `PackLevel`, `BackpackName`) y los avisos van por el RemoteEvent `ReplicatedStorage.Notify`.
- La plata está en `leaderstats.Dinero`.
- **Mapa editable**: el botón **Plugins → Reciclaje → Armar mapa** arma `Workspace.Mapa` en modo edición (si ya había uno, lo guarda en `ServerStorage.Mapa_respaldo`) y queda guardado en el lugar para editarlo a mano. El servidor busca las piezas **por nombre**: `Mapa.CentroDeReciclaje.{Contenedor_<Tipo>, Venta}` (cada una con su ProximityPrompt), `Mapa.CentroDeReciclaje.Tienda` (el cliente abre la tienda con cualquier prompt llamado `HablarTienda`; las compras van por la RemoteFunction `ReplicatedStorage.Comprar`), `Mapa.Ruta.{Entrada, Cruce}` (puntos invisibles del recorrido del camión), y cada Model de `Mapa.Lotes` con `Terreno` es un lote (además: `PedirCamion` con su prompt, `Parada` = donde frena el camión, `Nombre` = cartel flotante). El camión va Entrada → Cruce → camino lateral → Parada. Si no hay `Workspace.Mapa`, lo arma al darle Play.
- **Plugin**: sus botones clonan y usan el `Mapa`/`Importar`/`Shared` que Rojo sincroniza en el lugar, así que cambiar esos archivos no requiere reinstalarlo. Solo si cambia `src/plugin/` hay que correr `rojo build plugin.project.json --plugin Reciclaje.rbxm` y reiniciar Studio (no recarga plugins en caliente).
- **Rojo no relee `default.project.json` mientras corre**: si se agrega un archivo nuevo al proyecto, hay que reiniciar `rojo serve` y reconectar en Studio.
- **Modelos 3D**: los IDs están en `Items.Objects[].asset`. Se importan una vez desde la barra de comandos de Studio con `require(game.ServerStorage.Importar)()`, que los guarda en `ReplicatedStorage.Modelos` (en el archivo del lugar, no en el repo) y les borra cualquier script. Si falta un modelo importado, `Items.build` arma uno con piezas (`Models.trash`, según `shape`). Los contenedores y las mochilas son siempre de `Models.luau`.

## Limitaciones actuales (atajos a propósito)

- El piso, el tablero, la venta y las mejoras siguen siendo bloques simples (se pueden reemplazar a mano si conservan el nombre y el prompt).
- Los modelos con piezas y la mochila en la espalda todavía no se probaron en Studio.
- El progreso no se guarda (falta DataStore, que necesita el juego publicado).
- No se probó con varios jugadores a la vez. El objetivo es soportar al menos 8 (hay 8 lotes; falta poner 8 como máximo de jugadores en la configuración del juego).
- La vista previa 3D del HUD quedaba vacía en la primera versión; se reescribió, pero todavía no está confirmado que ande.

## Próximos pasos acordados

1. Confirmar en Studio el lote propio, el camión y las herramientas.
2. **Máquinas** que faciliten el trabajo (por ejemplo, una cinta clasificadora o un vehículo con más capacidad).
3. **Empleados** que trabajen solos y generen ganancias.
4. Después: estética, modelos del mapa, guardado de progreso y multijugador.

## Forma de trabajar

- Hablar en español rioplatense (voseo).
- Cambios chicos y completos. Primero que el juego funcione, después lo lindo.
- Antes de dar algo por hecho, validar con `rojo build -o test.rbxlx`. Lo que no se pudo probar en Studio se avisa.
