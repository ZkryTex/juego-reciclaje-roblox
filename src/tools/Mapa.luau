-- Arma el mapa en Workspace.Mapa: centro de reciclaje, contenedores, venta, mejoras, pedidos y lotes.
-- Para verlo y editarlo a mano en Studio, correr UNA vez en la barra de comandos (fuera de Play):
--     require(game.ServerStorage.Mapa).build()
-- y guardar el lugar. Desde ahí el mapa es tuyo: movelo, cambiale colores o agrandalo.
-- El servidor usa el mapa que encuentre por nombre; si no hay ninguno, lo arma al darle Play.
-- Para volver al mapa original: borrá Workspace.Mapa y corré build() otra vez.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Shared.Items)
local Models = require(ReplicatedStorage.Shared.Models)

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

	local upgrade = part({ Name = "Mejoras", Size = Vector3.new(5, 4, 5), Position = Vector3.new(24, 2, -36), Color = Color3.fromRGB(60, 120, 220), Parent = center })
	label(upgrade, "⬆ Mochila más grande")
	prompt(upgrade, "Mejorar mochila", "Más capacidad")

	local board = part({ Name = "Pedidos", Size = Vector3.new(8, 6, 1), Position = Vector3.new(0, 3, -30), Color = Color3.fromRGB(240, 240, 230), Parent = center })
	label(board, "📋 Pedidos de lotes")
	prompt(board, "Aceptar lote", "Pedidos de vecinos")

	local lots = Instance.new("Folder")
	lots.Name = "Lotes"
	lots.Parent = map
	for i, x in { -60, 0, 60 } do
		part({ Name = "Lote" .. i, Size = Vector3.new(30, 0.2, 30), Position = Vector3.new(x, 0.1, 60), Color = Color3.fromRGB(110, 85, 60), Material = Enum.Material.Ground, Parent = lots })
	end

	map.Parent = workspace
	return map
end

return Mapa
