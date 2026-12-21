-- Juego base: aceptar un lote, juntar basura, clasificarla en contenedores y vender.
-- El mapa vive en Workspace.Mapa (ver ServerStorage.Mapa); acá solo se le agrega el comportamiento.
-- shortcut: el progreso no se guarda; pasar a DataStore cuando el juego esté publicado.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Items = require(ReplicatedStorage.Shared.Items)
local Models = require(ReplicatedStorage.Shared.Models)
local Mapa = require(ServerStorage.Mapa)
local part, label, prompt = Mapa.part, Mapa.label, Mapa.prompt

local START_CAPACITY = 10
local UPGRADE_STEP = 5
local TRASH_PER_LOT = 12
local LOT_BONUS = 10

local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = ReplicatedStorage

local function notify(player, msg)
	notifyEvent:FireClient(player, msg)
end

-- Busca el ProximityPrompt de una pieza del mapa (puede estar en una pieza hija).
local function onPrompt(name, inst, handler)
	local pp = inst and inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not pp then
		return warn("Falta el ProximityPrompt de", name, "en Workspace.Mapa")
	end
	pp.Triggered:Connect(handler)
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

local map = Mapa.build()
local center = map.CentroDeReciclaje

-- Contenedores: cada uno recibe el siguiente objeto de la bolsa.
for _, key in Items.Order do
	local info = Items.Types[key]
	onPrompt("Contenedor_" .. key, center:FindFirstChild("Contenedor_" .. key), function(player)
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

onPrompt("Venta", center:FindFirstChild("Venta"), function(player)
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

onPrompt("Mejoras", center:FindFirstChild("Mejoras"), function(player)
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

-- Cada pieza dentro de Mapa.Lotes es un lote; se pueden mover, agrandar o agregar más a mano.
local LOTS = {}
for _, lot in map.Lotes:GetChildren() do
	if lot:IsA("BasePart") then
		table.insert(LOTS, lot)
	end
end
table.sort(LOTS, function(a, b)
	return a.Name < b.Name
end)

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

	local sign = part({ Name = "Cartel", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, Position = LOTS[free].Position + Vector3.new(0, 6, 0), Parent = folder })
	label(sign, "📦 Lote de " .. player.DisplayName, true)

	local remaining = TRASH_PER_LOT
	for _ = 1, TRASH_PER_LOT do
		local obj = Items.Objects[math.random(#Items.Objects)]
		local p = Items.build(obj)
		p.Name = obj.name
		local lot = LOTS[free]
		local spread = lot.Size - Vector3.new(4, 0, 4) -- margen para que no queden en el borde
		local offset = Vector3.new((math.random() - 0.5) * spread.X, lot.Size.Y / 2 + Items.sizeOf(p).Y / 2 + 0.1, (math.random() - 0.5) * spread.Z)
		p:PivotTo(lot.CFrame * CFrame.new(offset) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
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

onPrompt("Pedidos", center:FindFirstChild("Pedidos"), acceptLot)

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
