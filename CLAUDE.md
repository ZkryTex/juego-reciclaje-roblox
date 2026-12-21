# Juego de reciclaje para Roblox

Juego original de Roblox sobre manejar un centro de reciclaje. Toma como idea la mecánica general de los simuladores de reciclaje, pero **no copia ningún juego existente**: nombre, arte, personajes y niveles son propios.

## Bucle de juego (lo que ya funciona)

1. **Tablero de pedidos** (en el centro): el jugador acepta un lote. Se le asigna uno de 3 terrenos libres, marcado con un cartel 📦 con su nombre.
2. **Juntar basura**: 12 objetos al azar por lote, cada uno con un ProximityPrompt "Recoger". Van a la mochila, que tiene capacidad limitada (empieza en 10). Solo el dueño del lote puede juntar. Al limpiar el lote cobra un bonus de $10.
3. **Clasificar**: 4 contenedores (Plástico, Vidrio, Metal, Cartón). Cada uno recibe el **siguiente** objeto de la bolsa (cola FIFO). Si está bien, suma al stock clasificado; si está mal, el objeto se pierde.
4. **Vender**: cobra todo lo clasificado según el precio de cada material.
5. **Mejoras**: agranda la mochila en 5 lugares. Cuesta `(capacidad - 5) * 10`. La mochila se ve colgada en la espalda y cambia de modelo según la capacidad: bolsa de arpillera (10), mochila (15), mochila grande (20) y de expedición (30).

El HUD (abajo a la izquierda) muestra la mochila, una vista 3D giratoria del siguiente objeto, su nombre y lo clasificado. Los avisos aparecen arriba, en el centro.

## Estructura (Rojo 7.8.1)

```
default.project.json         mapeo de Rojo
src/shared/Items.luau        -> ReplicatedStorage.Shared.Items: materiales, precios, objetos (forma/colores/ID de modelo), build()/sizeOf()
src/shared/Models.luau       -> ReplicatedStorage.Shared.Models: modelos armados con piezas (basura, contenedores, mochilas)
src/server/Main.server.luau  -> ServerScriptService.Server.Main: comportamiento (prompts, lotes, economía, mochila) sobre el mapa existente
src/client/Hud.client.luau   -> StarterPlayerScripts.Client.Hud: HUD, vista previa 3D, avisos
src/tools/Importar.luau      -> ServerStorage.Importar: importa los modelos de la Creator Store
src/tools/Mapa.luau          -> ServerStorage.Mapa: arma Workspace.Mapa (centro, contenedores, venta, mejoras, pedidos, lotes)
```

- Para cambiar el juego hay que editar los archivos y Rojo los sincroniza con Studio (`rojo serve`, puerto 34872). No hay que editar scripts dentro de Studio.
- El estado de cada jugador vive solo en el servidor (tabla `state`). Se replica al cliente con **atributos del Player** (`BagCount`, `Capacity`, `NextItem`, `Sorted_<Tipo>`) y los avisos van por el RemoteEvent `ReplicatedStorage.Notify`.
- La plata está en `leaderstats.Dinero`.
- **Mapa editable**: `require(game.ServerStorage.Mapa).build()` en la barra de comandos arma `Workspace.Mapa` en modo edición y queda guardado en el lugar, para editarlo a mano. El servidor busca las piezas **por nombre** (`Mapa.CentroDeReciclaje.{Contenedor_<Tipo>, Venta, Mejoras, Pedidos}`, cada una con su ProximityPrompt, y cada BasePart dentro de `Mapa.Lotes` es un lote). Si no hay `Workspace.Mapa`, lo arma al darle Play. No hay que renombrar esas piezas ni borrarles el prompt.
- **Modelos 3D**: los IDs están en `Items.Objects[].asset`. Se importan una vez desde la barra de comandos de Studio con `require(game.ServerStorage.Importar)()`, que los guarda en `ReplicatedStorage.Modelos` (en el archivo del lugar, no en el repo) y les borra cualquier script. Si falta un modelo importado, `Items.build` arma uno con piezas (`Models.trash`, según `shape`). Los contenedores y las mochilas son siempre de `Models.luau`.

## Limitaciones actuales (atajos a propósito)

- El piso, el tablero, la venta y las mejoras siguen siendo bloques simples (se pueden reemplazar a mano si conservan el nombre y el prompt).
- Los modelos con piezas y la mochila en la espalda todavía no se probaron en Studio.
- El progreso no se guarda (falta DataStore, que necesita el juego publicado).
- No se probó con varios jugadores a la vez.
- La vista previa 3D del HUD quedaba vacía en la primera versión; se reescribió, pero todavía no está confirmado que ande.

## Próximos pasos acordados

1. Confirmar que la vista previa y los modelos importados se ven bien.
2. **Máquinas y herramientas** que faciliten el trabajo (por ejemplo, una cinta clasificadora o un vehículo con más capacidad).
3. **Empleados** que trabajen solos y generen ganancias.
4. Después: estética, modelos del mapa, guardado de progreso y multijugador.

## Forma de trabajar

- Hablar en español rioplatense (voseo).
- Cambios chicos y completos. Primero que el juego funcione, después lo lindo.
- Antes de dar algo por hecho, validar con `rojo build -o test.rbxlx`. Lo que no se pudo probar en Studio se avisa.
