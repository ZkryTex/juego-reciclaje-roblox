-- Arma el mapa en Workspace.Mapa: centro de reciclaje, contenedores, venta, mejoras, camino y lotes.
-- En Studio se arma con el botón "Armar mapa" del plugin Reciclaje (pestaña Plugins) y queda guardado en el lugar,
-- para editarlo a mano. El servidor usa el mapa que encuentre por nombre; si no hay ninguno, lo arma al darle Play.
-- En el juego este módulo vive en ServerStorage; en el plugin, junto a una copia de Shared.
local Shared = script.Parent:FindFirstChild("Shared") or game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.Items)
local Models = require(Shared.Models)

local LOT_COUNT = 8 -- un lote por jugador
local LOT_SIZE = 70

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

function Mapa.label(parent, text, alwaysOnTop)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Cartel"
	bb.Size = UDim2.fromOffset(220, 50)
	bb.StudsOffset = Vector3.new(0, parent.Size.Y / 2 + 2, 0)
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

-- Devuelve el mapa del lugar, o lo arma si no existe.
function Mapa.build()
	local existing = workspace:FindFirstChild("Mapa")
	if existing then
		return existing
	end
	local part, label, prompt = Mapa.part, Mapa.label, Mapa.prompt

	local map = Instance.new("Folder")
	map.Name = "Mapa"

	if not workspace:FindFirstChild("Baseplate") then
		part({ Name = "Suelo", Size = Vector3.new(512, 2, 512), Position = Vector3.new(0, -1, 0), Color = Color3.fromRGB(90, 140, 70), Material = Enum.Material.Grass, Parent = map })
	end
	if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.Position = Vector3.new(0, 0.5, 0)
		spawn.Parent = map
	end

	local center = Instance.new("Folder")
	center.Name = "CentroDeReciclaje"
	center.Parent = map

	part({ Name = "Piso", Size = Vector3.new(64, 0.2, 44), Position = Vector3.new(0, 0.1, -50), Color = Color3.fromRGB(120, 120, 125), Material = Enum.Material.Concrete, Parent = center })
	local wall = part({ Name = "Pared", Size = Vector3.new(64, 12, 1), Position = Vector3.new(0, 6, -72), Color = Color3.fromRGB(60, 110, 70), Parent = center })
	label(wall, "♻ Centro de Reciclaje")

	for i, key in Items.Order do
		local info = Items.Types[key]
		local model, body = Models.bin(key, info)
		model:PivotTo(CFrame.new(-27 + i * 11, 0.2, -62))
		model.Parent = center
		label(body, info.label)
		prompt(body, "Tirar siguiente", "Contenedor de " .. info.label)
	end

	local sell = part({ Name = "Venta", Size = Vector3.new(5, 4, 5), Position = Vector3.new(-24, 2, -36), Color = Color3.fromRGB(50, 200, 90), Parent = center })
	label(sell, "💲 Vender")
	prompt(sell, "Vender clasificado", "Venta en línea")

	local upgrade = part({ Name = "Mejoras", Size = Vector3.new(5, 4, 5), Position = Vector3.new(12, 2, -36), Color = Color3.fromRGB(60, 120, 220), Parent = center })
	label(upgrade, "⬆ Mochila más grande")
	prompt(upgrade, "Mejorar mochila", "Más capacidad")

	local tools = part({ Name = "Herramientas", Size = Vector3.new(5, 4, 5), Position = Vector3.new(24, 2, -36), Color = Color3.fromRGB(230, 120, 40), Parent = center })
	label(tools, "🔧 Herramientas")
	prompt(tools, "Mejorar herramienta", "Más alcance")

	-- Camino por donde entra el camión; los lotes quedan a los dos lados.
	local far = 10 + math.ceil(LOT_COUNT / 2) * (LOT_SIZE + 10) + 60
	part({ Name = "Camino", Size = Vector3.new(16, 0.2, far), Position = Vector3.new(0, 0.12, far / 2), Color = Color3.fromRGB(55, 55, 60), Material = Enum.Material.Asphalt, Parent = map })

	local lots = Instance.new("Folder")
	lots.Name = "Lotes"
	lots.Parent = map
	for i = 1, LOT_COUNT do
		local side = if i % 2 == 1 then -1 else 1
		local z = 10 + math.ceil(i / 2) * (LOT_SIZE + 10)
		local lot = Instance.new("Model")
		lot.Name = "Lote" .. i
		part({ Name = "Terreno", Size = Vector3.new(LOT_SIZE, 0.2, LOT_SIZE), Position = Vector3.new(side * (10 + LOT_SIZE / 2), 0.1, z), Color = Color3.fromRGB(110, 85, 60), Material = Enum.Material.Ground, Parent = lot })
		local kiosk = part({ Name = "PedirCamion", Size = Vector3.new(2, 5, 2), Position = Vector3.new(side * 12, 2.5, z - LOT_SIZE / 2 + 4), Color = Color3.fromRGB(230, 160, 40), Parent = lot })
		label(kiosk, "📦 Lote libre")
		prompt(kiosk, "Pedir camión", "Camión de basura")
		lot.Parent = lots
	end

	map.Parent = workspace
	return map
end

return Mapa
