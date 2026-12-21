-- Arma el mapa en Workspace.Mapa: un predio amurallado con el centro de reciclaje en el medio
-- (edificio, 4 contenedores, cintas, estación RECICLA), 4 lotes a cada lado, caminos para el camión y árboles.
-- En Studio se arma con el botón "Armar mapa" del plugin Reciclaje (pestaña Plugins) y queda guardado en el lugar,
-- para editarlo a mano. El servidor usa el mapa que encuentre por nombre; si no hay ninguno, lo arma al darle Play.
-- En el juego este módulo vive en ServerStorage; en el plugin, junto a una copia de Shared.
local Shared = script.Parent:FindFirstChild("Shared") or game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.Items)
local Models = require(Shared.Models)

-- Medidas (en studs). El norte es -Z: ahí está el edificio; la entrada está al sur (+Z).
local PLAZA_HALF = 40 -- la plaza va de x -40 a 40
local ROAD_W = 12 -- caminos laterales entre la plaza y los lotes
-- Para agrandar los lotes más adelante: subir LOT_W (hacia afuera) y LOT_D; el espacio libre entre lotes
-- (LOT_GAP) y hasta el muro perimetral (OUTER_SPACE) se mantiene solo.
local LOT_W, LOT_D = 70, 60
local LOT_GAP = 30 -- pasto con árboles entre un lote y el siguiente
local OUTER_SPACE = 28 -- espacio entre el fondo de los lotes y el muro perimetral
local ROWS = 4 -- lotes por lado
local HALF_Z = ROWS * LOT_D / 2 + (ROWS - 1) * LOT_GAP / 2 -- 165
local LOT_X0 = PLAZA_HALF + ROAD_W -- borde interno (frente) de los lotes (52)
local LOT_X1 = LOT_X0 + LOT_W -- fondo de los lotes (122)
local EDGE_X = LOT_X1 + OUTER_SPACE -- muro perimetral (150)
local CROSS_Z = HALF_Z + 6 -- centro del camino que cruza al sur
local SOUTH_WALL_Z = HALF_Z + 14

local Mapa = {}

function Mapa.part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	if not props.Parent then
		p.Parent = workspace
	end
	return p
end

-- Cartel flotante. El tamaño va en studs (size, por defecto 4x0.9), así se achica con la distancia
-- como cualquier objeto, y deja de verse más allá de MaxDistance.
function Mapa.label(parent, text, alwaysOnTop, size)
	size = size or Vector2.new(4, 0.9)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Cartel"
	bb.Size = UDim2.fromScale(size.X, size.Y)
	bb.MaxDistance = 40
	bb.StudsOffset = Vector3.new(0, parent.Size.Y / 2 + 1, 0)
	bb.AlwaysOnTop = alwaysOnTop or false
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Parent = bb
	bb.Parent = parent
	return t
end

function Mapa.prompt(parent, action, object)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 10
	pp.Parent = parent
	return pp
end

-- Texto pintado sobre una cara de una pieza.
local function surfaceText(parent, face, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.PixelsPerStud = 20
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Parent = gui
	gui.Parent = parent
end

---------------------------------------------------------------- decoración

local GRASS = Color3.fromRGB(95, 165, 65)
local CONCRETE = Color3.fromRGB(150, 145, 140)
local WALL = Color3.fromRGB(110, 115, 125)
local YELLOW = Color3.fromRGB(240, 190, 30)
local DARK = Color3.fromRGB(45, 45, 50)

-- Muro recto entre dos puntos del piso (alineado a X o a Z), con postes cada tanto.
local function wall(parent, a, b, height)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local alongX = math.abs(b.X - a.X) > math.abs(b.Z - a.Z)
	Mapa.part({ Name = "Muro", Size = if alongX then Vector3.new(len, height, 1.5) else Vector3.new(1.5, height, len), Position = Vector3.new(mid.X, height / 2, mid.Z), Color = WALL, Material = Enum.Material.Concrete, Parent = parent })
	for i = 0, math.floor(len / 20) do
		local p = a + (b - a).Unit * math.min(i * 20, len)
		Mapa.part({ Name = "Poste", Size = Vector3.new(2.2, height + 1, 2.2), Position = Vector3.new(p.X, (height + 1) / 2, p.Z), Color = DARK, Material = Enum.Material.Concrete, Parent = parent })
	end
end

local function tree(parent, pos, rng)
	local s = rng:NextNumber(0.8, 1.4)
	local m = Instance.new("Model")
	m.Name = "Arbol"
	Mapa.part({ Name = "Tronco", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5 * s, 1.4 * s, 1.4 * s), CFrame = CFrame.new(pos + Vector3.new(0, 2.5 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood, Parent = m })
	local leaf = Color3.fromRGB(50, 150, 50):Lerp(Color3.fromRGB(90, 180, 60), rng:NextNumber())
	for _, o in { Vector3.new(0, 6.5, 0), Vector3.new(1.6, 5.5, 0.8), Vector3.new(-1.4, 5.6, -1) } do
		Mapa.part({ Name = "Copa", Shape = Enum.PartType.Ball, Size = Vector3.one * 5 * s, Position = pos + o * s, Color = leaf, Material = Enum.Material.Grass, CanCollide = false, Parent = m })
	end
	m.Parent = parent
end

local function rock(parent, pos, rng)
	local s = rng:NextNumber(1, 3)
	Mapa.part({ Name = "Roca", Size = Vector3.new(s * 1.3, s, s * 1.1), CFrame = CFrame.new(pos + Vector3.new(0, s / 3, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), Color = Color3.fromRGB(120, 125, 130), Material = Enum.Material.Slate, Parent = parent })
end

---------------------------------------------------------------- armado

-- Devuelve el mapa del lugar, o lo arma si no existe.
function Mapa.build()
	local existing = workspace:FindFirstChild("Mapa")
	if existing then
		return existing
	end
	local part, label, prompt = Mapa.part, Mapa.label, Mapa.prompt
	Items.folder(true) -- la carpeta de basura también queda guardada en el lugar
	local rng = Random.new(42) -- misma decoración cada vez que se arma

	local map = Instance.new("Folder")
	map.Name = "Mapa"

	-- Pasto general, apenas por encima del Baseplate para que no titile.
	part({ Name = "Suelo", Size = Vector3.new(900, 2, 900), Position = Vector3.new(0, -0.95, 0), Color = GRASS, Material = Enum.Material.Grass, Parent = map })
	if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.Position = Vector3.new(0, 0.5, 60)
		spawn.Parent = map
	end

	------------------------------------------------ caminos y ruta del camión
	local roads = Instance.new("Folder")
	roads.Name = "Caminos"
	roads.Parent = map
	local asphalt = { Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Asphalt, Parent = roads }
	local function road(name, size, pos)
		local props = table.clone(asphalt)
		props.Name, props.Size, props.Position = name, size, pos
		part(props)
	end
	for _, side in { -1, 1 } do
		road("Lateral", Vector3.new(ROAD_W, 0.2, HALF_Z * 2 + 12), Vector3.new(side * (PLAZA_HALF + ROAD_W / 2), 0.1, 6))
	end
	road("Cruce", Vector3.new(LOT_X0 * 2, 0.2, 12), Vector3.new(0, 0.1, CROSS_Z))
	road("Entrada", Vector3.new(16, 0.2, 110), Vector3.new(0, 0.1, CROSS_Z + 61))

	-- Puntos invisibles por los que pasa el camión: Entrada -> Cruce -> camino lateral -> Parada del lote.
	local route = Instance.new("Folder")
	route.Name = "Ruta"
	route.Parent = map
	for name, z in { Entrada = CROSS_Z + 110, Cruce = CROSS_Z } do
		part({ Name = name, Size = Vector3.one, Position = Vector3.new(0, 0.2, z), Transparency = 1, CanCollide = false, CanQuery = false, Parent = route })
	end

	------------------------------------------------ muro perimetral
	local walls = Instance.new("Folder")
	walls.Name = "Muros"
	walls.Parent = map
	local nz, sz = -HALF_Z - 2, SOUTH_WALL_Z
	wall(walls, Vector3.new(-EDGE_X - 1, 0, nz), Vector3.new(EDGE_X + 1, 0, nz), 5)
	wall(walls, Vector3.new(-EDGE_X - 1, 0, nz), Vector3.new(-EDGE_X - 1, 0, sz), 5)
	wall(walls, Vector3.new(EDGE_X + 1, 0, nz), Vector3.new(EDGE_X + 1, 0, sz), 5)
	wall(walls, Vector3.new(-EDGE_X - 1, 0, sz), Vector3.new(-9, 0, sz), 5) -- portón de entrada en el medio
	wall(walls, Vector3.new(9, 0, sz), Vector3.new(EDGE_X + 1, 0, sz), 5)

	------------------------------------------------ centro de reciclaje
	local center = Instance.new("Folder")
	center.Name = "CentroDeReciclaje"
	center.Parent = map

	part({ Name = "Piso", Size = Vector3.new(PLAZA_HALF * 2, 0.2, HALF_Z * 2), Position = Vector3.new(0, 0.1, 0), Color = CONCRETE, Material = Enum.Material.Concrete, Parent = center })

	-- Edificio al norte, con el cartel ♻ y el portón.
	local building = part({ Name = "Edificio", Size = Vector3.new(56, 18, 16), Position = Vector3.new(0, 9, -HALF_Z + 8), Color = Color3.fromRGB(70, 72, 80), Material = Enum.Material.Concrete, Parent = center })
	local panel = part({ Name = "Panel", Size = Vector3.new(16, 12, 0.5), Position = Vector3.new(0, 11, building.Position.Z + 8.2), Color = Color3.fromRGB(235, 235, 235), Parent = center })
	surfaceText(panel, Enum.NormalId.Back, "♻", Color3.fromRGB(40, 150, 60))
	part({ Name = "Porton", Size = Vector3.new(12, 6, 0.5), Position = Vector3.new(0, 3, building.Position.Z + 8.2), Color = Color3.fromRGB(25, 25, 28), Parent = center })
	for _, x in { -20, 20 } do
		part({ Name = "Luz", Size = Vector3.new(1, 1, 1), Position = Vector3.new(x, 8, building.Position.Z + 8.5), Color = Color3.fromRGB(255, 220, 140), Material = Enum.Material.Neon, Parent = center })
	end

	local sell = part({ Name = "Venta", Size = Vector3.new(5, 4, 5), Position = Vector3.new(0, 2, building.Position.Z + 16), Color = Color3.fromRGB(50, 200, 90), Parent = center })
	label(sell, "💲 Vender")
	prompt(sell, "Vender clasificado", "Venta en línea")

	-- Contenedores en grilla de 2x2 sobre plataformas con borde amarillo.
	local binPos = { Plastico = Vector3.new(-16, 0, -55), Vidrio = Vector3.new(16, 0, -55), Metal = Vector3.new(-16, 0, -5), Carton = Vector3.new(16, 0, -5) }
	for _, key in Items.Order do
		local info = Items.Types[key]
		local pos = binPos[key]
		part({ Name = "Plataforma_" .. key, Size = Vector3.new(11, 0.3, 11), Position = pos + Vector3.new(0, 0.35, 0), Color = YELLOW, Material = Enum.Material.DiamondPlate, Parent = center })
		part({ Name = "PlataformaCentro_" .. key, Size = Vector3.new(9, 0.32, 9), Position = pos + Vector3.new(0, 0.36, 0), Color = DARK, Material = Enum.Material.DiamondPlate, Parent = center })
		local model, body = Models.bin(key, info)
		model:PivotTo(CFrame.new(pos + Vector3.new(0, 0.52, 0)))
		model.Parent = center
		label(body, info.label)
		prompt(body, "Tirar siguiente", "Contenedor de " .. info.label)
	end

	-- Cintas transportadoras (decorativas) a los costados de los contenedores.
	for _, x in { -30, 30 } do
		part({ Name = "Cinta", Size = Vector3.new(3, 1.2, 130), Position = Vector3.new(x, 0.8, -20), Color = DARK, Material = Enum.Material.SmoothPlastic, Parent = center })
		for _, dx in { -1.8, 1.8 } do
			part({ Name = "Baranda", Size = Vector3.new(0.4, 1.6, 130), Position = Vector3.new(x + dx, 1, -20), Color = YELLOW, Material = Enum.Material.Metal, Parent = center })
		end
	end

	-- Estación RECICLA al sur, con las mejoras a los costados.
	local hub = part({ Name = "Recicla", Size = Vector3.new(30, 6, 3), Position = Vector3.new(0, 3, HALF_Z - 18), Color = DARK, Material = Enum.Material.Metal, Parent = center })
	surfaceText(hub, Enum.NormalId.Back, "♻ RECICLA ♻")
	surfaceText(hub, Enum.NormalId.Front, "♻ RECICLA ♻")
	part({ Name = "BaseRecicla", Size = Vector3.new(36, 0.4, 9), Position = Vector3.new(0, 0.3, HALF_Z - 18), Color = YELLOW, Material = Enum.Material.DiamondPlate, Parent = center })

	-- Tienda con vendedor (herramientas y mochilas), al lado de la estación RECICLA, mirando hacia la plaza.
	local shop = Models.shop()
	shop:PivotTo(CFrame.new(-24, 0.2, HALF_Z - 38))
	shop.Parent = center

	------------------------------------------------ lotes
	local lots = Instance.new("Folder")
	lots.Name = "Lotes"
	lots.Parent = map
	for i = 1, ROWS * 2 do
		local side = if i <= ROWS then -1 else 1 -- 1 a 4 a la izquierda (oeste), 5 a 8 a la derecha
		local row = (i - 1) % ROWS
		local z = -HALF_Z + LOT_D / 2 + row * (LOT_D + LOT_GAP)
		local x = side * (LOT_X0 + LOT_W / 2)
		local lot = Instance.new("Model")
		lot.Name = "Lote" .. i

		part({ Name = "Terreno", Size = Vector3.new(LOT_W, 0.2, LOT_D), Position = Vector3.new(x, 0.1, z), Color = GRASS:Lerp(Color3.new(1, 1, 1), 0.08), Material = Enum.Material.Grass, Parent = lot })
		part({ Name = "Parada", Size = Vector3.one, Position = Vector3.new(side * (PLAZA_HALF + ROAD_W / 2), 0.2, z), Transparency = 1, CanCollide = false, CanQuery = false, Parent = lot })

		-- Poste del camión con dos pedidos: traer basura (E) y retirar lo clasificado de los cestos (R).
		local kiosk = part({ Name = "PedirCamion", Size = Vector3.new(2, 5, 2), Position = Vector3.new(side * (LOT_X0 + 2), 2.5, z - LOT_D / 2 + 5), Color = Color3.fromRGB(230, 160, 40), Parent = lot })
		label(kiosk, "🚛 Camión", false, Vector2.new(2.5, 0.6))
		prompt(kiosk, "Pedir basura", "Camión").Name = "Pedido"
		local pickup = prompt(kiosk, "Retirar reciclaje", "Camión")
		pickup.Name = "Retiro"
		pickup.KeyboardKeyCode = Enum.KeyCode.R
		pickup.GamepadKeyCode = Enum.KeyCode.ButtonY
		pickup.UIOffset = Vector2.new(0, 90)

		-- 4 cestos al frente del lote, mirando al camino, uno por material.
		for j, key in Items.Order do
			local info = Items.Types[key]
			local bin, body = Models.bin(key, info)
			bin.Name = "Cesto_" .. key
			bin:ScaleTo(0.6)
			bin:PivotTo(CFrame.new(side * (LOT_X0 + 4), 0.2, z - 2 + (j - 1) * 5) * CFrame.Angles(0, math.rad(-side * 90), 0))
			bin.Parent = lot
			label(body, info.label .. " · 0", false, Vector2.new(2.5, 0.6))
			prompt(body, "Tirar siguiente", "Cesto de " .. info.label)
		end

		-- Muros en el fondo y los costados; el frente (lado del camino) queda abierto.
		local north, south = z - LOT_D / 2, z + LOT_D / 2
		wall(lot, Vector3.new(side * LOT_X1, 0, north), Vector3.new(side * LOT_X1, 0, south), 3)
		wall(lot, Vector3.new(side * LOT_X0, 0, north), Vector3.new(side * LOT_X1, 0, north), 3)
		wall(lot, Vector3.new(side * LOT_X0, 0, south), Vector3.new(side * LOT_X1, 0, south), 3)

		-- Pasto con árboles en el espacio libre que sigue al lote y detrás de su fondo.
		if row < ROWS - 1 then
			for _ = 1, 4 do
				tree(lot, Vector3.new(side * rng:NextNumber(LOT_X0 + 8, LOT_X1 - 4), 0, south + rng:NextNumber(6, LOT_GAP - 6)), rng)
			end
		end
		for _ = 1, 2 do
			tree(lot, Vector3.new(side * (LOT_X1 + rng:NextNumber(6, OUTER_SPACE - 6)), 0, z + rng:NextNumber(-LOT_D / 2, LOT_D / 2)), rng)
		end
		for _ = 1, 3 do
			rock(lot, Vector3.new(side * (LOT_X1 - rng:NextNumber(3, 8)), 0.2, z + rng:NextNumber(-LOT_D / 2 + 3, LOT_D / 2 - 3)), rng)
		end
		lot.Parent = lots
	end

	------------------------------------------------ árboles de afuera
	local forest = Instance.new("Folder")
	forest.Name = "Arboles"
	forest.Parent = map
	local R = EDGE_X + 14
	for t = -R, R, 16 do
		tree(forest, Vector3.new(t + rng:NextNumber(-4, 4), 0, nz - 12 - rng:NextNumber(0, 8)), rng)
		if math.abs(t) > 20 then
			tree(forest, Vector3.new(t + rng:NextNumber(-4, 4), 0, sz + 12 + rng:NextNumber(0, 8)), rng)
		end
	end
	for t = nz, sz, 16 do
		tree(forest, Vector3.new(-R - rng:NextNumber(0, 8), 0, t + rng:NextNumber(-4, 4)), rng)
		tree(forest, Vector3.new(R + rng:NextNumber(0, 8), 0, t + rng:NextNumber(-4, 4)), rng)
	end
	for _ = 1, 10 do
		rock(forest, Vector3.new(rng:NextNumber(-R, R), 0, sz + rng:NextNumber(10, 40)), rng)
	end

	map.Parent = workspace
	return map
end


-- Aplica los cambios nuevos al mapa que ya está en el lugar, SIN rearmarlo: respeta lo que construiste
-- o borraste a mano. Botón "Aplicar cambios" del plugin. Cada arreglo se puede correr muchas veces.
-- Cuando cambie algo del mapa, se agrega acá un arreglo nuevo en vez de pedir "Armar mapa".
function Mapa.patch()
	local map = workspace:FindFirstChild("Mapa")
	if not map then
		return warn("Reciclaje: no hay Workspace.Mapa; usá Armar mapa.")
	end
	local changes = 0

	-- 1) Carteles flotantes chicos (tamaño en studs) que se ocultan a 40 studs.
	for _, bb in map:GetDescendants() do
		local p = bb.Parent
		if bb:IsA("BillboardGui") and p:IsA("BasePart") then
			local inLot = p:FindFirstAncestor("Lotes") ~= nil
			if bb.Name == "Cartel" then
				local size = if inLot then Vector2.new(2.5, 0.6) else Vector2.new(4, 0.9)
				bb.Size = UDim2.fromScale(size.X, size.Y)
				bb.MaxDistance = 40
				bb.StudsOffset = Vector3.new(0, p.Size.Y / 2 + 1, 0)
				changes += 1
			elseif p.Name == "Head" and p.Parent and p.Parent.Name == "Vendedor" then
				bb.Size = UDim2.fromScale(2.5, 0.6)
				bb.MaxDistance = 40
				changes += 1
			end
		end
	end

	-- 2) Sin carteles con el nombre de cada lote (ahora cada jugador ve solo "Tu lote").
	for _, d in map:GetDescendants() do
		if d.Name == "Nombre" and d:IsA("BasePart") and d:FindFirstAncestor("Lotes") then
			d:Destroy()
			changes += 1
		end
	end

	print("Reciclaje: cambios aplicados al mapa (" .. changes .. " ajustes). Guardá el lugar (Ctrl+S).")
end

return Mapa
