-- Juego base: aceptar un lote, juntar basura, clasificarla en contenedores y vender.
-- shortcut: el mapa se arma por código al darle Play y el progreso no se guarda; pasar a modelos reales y DataStore cuando el juego esté publicado.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Shared.Items)
local Models = require(ReplicatedStorage.Shared.Models)

local START_CAPACITY = 10
local UPGRADE_STEP = 5
local TRASH_PER_LOT = 12
local LOT_BONUS = 10
local LOTS = { Vector3.new(-60, 0, 60), Vector3.new(0, 0, 60), Vector3.new(60, 0, 60) }

local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = ReplicatedStorage

local function notify(player, msg)
	notifyEvent:FireClient(player, msg)
end

local function part(props)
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

local function label(parent, text, alwaysOnTop)
	local bb = Instance.new("BillboardGui")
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

local function prompt(parent, action, object)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 10
	pp.Parent = parent
	return pp
end

---------------------------------------------------------------- estado de jugadores

local state = {} -- player -> { bag, capacity, sorted, money, lot }

local function sync(player)
	local s = state[player]
	player:SetAttribute("BagCount", #s.bag)
	player:SetAttribute("Capacity", s.capacity)
	player:SetAttribute("NextItem", s.bag[1] and s.bag[1].name or "")
	for _, key in Items.Order do
		player:SetAttribute("Sorted_" .. key, s.sorted[key])
	end
end

-- Cuelga en la espalda la mochila que corresponde a la capacidad actual.
local function equipBackpack(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not state[player] then
		return
	end
	local torso = char:WaitForChild(if hum.RigType == Enum.HumanoidRigType.R15 then "UpperTorso" else "Torso", 5)
	if not torso then
		return
	end
	local old = char:FindFirstChild("Mochila")
	if old then
		old:Destroy()
	end
	local pack, depth, tierName = Models.backpack(state[player].capacity)
	pack:PivotTo(torso.CFrame * CFrame.new(0, 0, torso.Size.Z / 2 + depth / 2))
	for _, p in pack:GetDescendants() do
		if p:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = torso
			weld.Part1 = p
			weld.Parent = p
			p.Massless = true
			p.Anchored = false
		end
	end
	pack.Parent = char
	player:SetAttribute("BackpackName", tierName)
end

---------------------------------------------------------------- mapa

if not workspace:FindFirstChild("Baseplate") then
	part({ Name = "Suelo", Size = Vector3.new(512, 2, 512), Position = Vector3.new(0, -1, 0), Color = Color3.fromRGB(90, 140, 70), Material = Enum.Material.Grass })
end
if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Parent = workspace
end

local center = Instance.new("Folder")
center.Name = "CentroDeReciclaje"
center.Parent = workspace

part({ Name = "Piso", Size = Vector3.new(64, 0.2, 44), Position = Vector3.new(0, 0.1, -50), Color = Color3.fromRGB(120, 120, 125), Material = Enum.Material.Concrete, Parent = center })
local wall = part({ Name = "Pared", Size = Vector3.new(64, 12, 1), Position = Vector3.new(0, 6, -72), Color = Color3.fromRGB(60, 110, 70), Parent = center })
label(wall, "♻ Centro de Reciclaje")

-- Contenedores: cada uno recibe el siguiente objeto de la bolsa.
for i, key in Items.Order do
	local info = Items.Types[key]
	local model, bin = Models.bin(key, info)
	model:PivotTo(CFrame.new(-27 + i * 11, 0.2, -62))
	model.Parent = center
	label(bin, info.label)
	prompt(bin, "Tirar siguiente", "Contenedor de " .. info.label).Triggered:Connect(function(player)
		local s = state[player]
		local item = table.remove(s.bag, 1)
		if not item then
			return notify(player, "Tu mochila está vacía.")
		end
		if item.type == key then
			s.sorted[key] += 1
			notify(player, "✔ " .. item.name .. " → " .. info.label)
		else
			notify(player, ("✘ %s no va en %s. ¡Se perdió!"):format(item.name, info.label))
		end
		sync(player)
	end)
end

local sell = part({ Name = "Venta", Size = Vector3.new(5, 4, 5), Position = Vector3.new(-24, 2, -36), Color = Color3.fromRGB(50, 200, 90), Parent = center })
label(sell, "💲 Vender")
prompt(sell, "Vender clasificado", "Venta en línea").Triggered:Connect(function(player)
	local s = state[player]
	local total = 0
	for _, key in Items.Order do
		total += s.sorted[key] * Items.Types[key].price
		s.sorted[key] = 0
	end
	if total == 0 then
		return notify(player, "No tenés material clasificado para vender.")
	end
	s.money.Value += total
	notify(player, ("Vendiste todo por $%d"):format(total))
	sync(player)
end)

local upgrade = part({ Name = "Mejoras", Size = Vector3.new(5, 4, 5), Position = Vector3.new(24, 2, -36), Color = Color3.fromRGB(60, 120, 220), Parent = center })
label(upgrade, "⬆ Mochila más grande")
prompt(upgrade, "Mejorar mochila", "+" .. UPGRADE_STEP .. " de capacidad").Triggered:Connect(function(player)
	local s = state[player]
	local cost = (s.capacity - 5) * 10
	if s.money.Value < cost then
		return notify(player, ("La mejora cuesta $%d."):format(cost))
	end
	s.money.Value -= cost
	s.capacity += UPGRADE_STEP
	sync(player)
	equipBackpack(player)
	notify(player, ("¡Mochila mejorada! %s, capacidad %d"):format(player:GetAttribute("BackpackName") or "", s.capacity))
end)

---------------------------------------------------------------- lotes

local lotOwner = {} -- índice -> player
local lotFolder = {} -- índice -> Folder con la basura

for i, pos in LOTS do
	part({ Name = "Lote" .. i, Size = Vector3.new(30, 0.2, 30), Position = pos + Vector3.new(0, 0.1, 0), Color = Color3.fromRGB(110, 85, 60), Material = Enum.Material.Ground })
end

local function freeLot(i)
	local owner = lotOwner[i]
	if owner and state[owner] then
		state[owner].lot = nil
	end
	lotOwner[i] = nil
	if lotFolder[i] then
		lotFolder[i]:Destroy()
		lotFolder[i] = nil
	end
end

local function acceptLot(player)
	local s = state[player]
	if s.lot then
		return notify(player, "Ya tenés un lote asignado. ¡Terminalo primero!")
	end
	local free
	for i in LOTS do
		if not lotOwner[i] then
			free = i
			break
		end
	end
	if not free then
		return notify(player, "No hay lotes libres. Probá en un rato.")
	end

	lotOwner[free] = player
	s.lot = free
	local folder = Instance.new("Folder")
	folder.Name = "Basura_" .. free
	folder.Parent = workspace
	lotFolder[free] = folder

	local sign = part({ Name = "Cartel", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, Position = LOTS[free] + Vector3.new(0, 6, 0), Parent = folder })
	label(sign, "📦 Lote de " .. player.DisplayName, true)

	local remaining = TRASH_PER_LOT
	for _ = 1, TRASH_PER_LOT do
		local obj = Items.Objects[math.random(#Items.Objects)]
		local p = Items.build(obj)
		p.Name = obj.name
		local pos = LOTS[free] + Vector3.new(math.random(-13, 13), Items.sizeOf(p).Y / 2 + 0.2, math.random(-13, 13))
		p:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
		p.Parent = folder
		local promptParent = if p:IsA("Model") then p:FindFirstChildWhichIsA("BasePart", true) else p
		prompt(promptParent, "Recoger", obj.name).Triggered:Connect(function(who)
			if who ~= player then
				return notify(who, "Este lote es de " .. player.DisplayName .. ".")
			end
			if #s.bag >= s.capacity then
				return notify(player, "Mochila llena. Andá al centro a clasificar.")
			end
			table.insert(s.bag, obj)
			p:Destroy()
			remaining -= 1
			sync(player)
			if remaining == 0 then
				s.money.Value += LOT_BONUS
				notify(player, ("¡Lote limpio! Bonus +$%d"):format(LOT_BONUS))
				freeLot(free)
			end
		end)
	end
	notify(player, "Lote asignado. Seguí el cartel 📦 y juntá toda la basura.")
end

local board = part({ Name = "Pedidos", Size = Vector3.new(8, 6, 1), Position = Vector3.new(0, 3, -30), Color = Color3.fromRGB(240, 240, 230), Parent = center })
label(board, "📋 Pedidos de lotes")
prompt(board, "Aceptar lote", "Pedidos de vecinos").Triggered:Connect(acceptLot)

---------------------------------------------------------------- entrada/salida

local function onPlayerAdded(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local money = Instance.new("IntValue")
	money.Name = "Dinero"
	money.Parent = leaderstats
	leaderstats.Parent = player

	local sorted = {}
	for _, key in Items.Order do
		sorted[key] = 0
	end
	state[player] = { bag = {}, capacity = START_CAPACITY, sorted = sorted, money = money }
	sync(player)

	local function onCharacter(char)
		char:WaitForChild("Humanoid").WalkSpeed = 24
		equipBackpack(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	onPlayerAdded(p)
end

Players.PlayerRemoving:Connect(function(player)
	local s = state[player]
	if s and s.lot then
		freeLot(s.lot)
	end
	state[player] = nil
end)
