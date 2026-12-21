-- Juego: cada jugador tiene su lote, pide un camión que le deja basura, la junta, la clasifica y la vende.
-- El mapa vive en Workspace.Mapa (ver ServerStorage.Mapa); acá solo se le agrega el comportamiento.
-- shortcut: el progreso no se guarda; pasar a DataStore cuando el juego esté publicado.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Items = require(ReplicatedStorage.Shared.Items)
local Models = require(ReplicatedStorage.Shared.Models)
local Mapa = require(ServerStorage.Mapa)
local prompt = Mapa.prompt

local START_CAPACITY = 10
local UPGRADE_STEP = 5
local TRASH_PER_TRUCK = 25
local MAX_ON_LOT = 60
local TRUCK_SPEED = 45

local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = ReplicatedStorage

local function notify(player, msg)
	notifyEvent:FireClient(player, msg)
end

-- Conecta el ProximityPrompt de una pieza del mapa (puede estar en una pieza hija).
local function onPrompt(name, inst, handler)
	local pp = inst and inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not pp then
		return warn("Falta el ProximityPrompt de", name, "en Workspace.Mapa")
	end
	pp.Triggered:Connect(handler)
end

---------------------------------------------------------------- estado de jugadores

local state = {} -- player -> { bag, capacity, tool, sorted, money, lot }

local function sync(player)
	local s = state[player]
	player:SetAttribute("BagCount", #s.bag)
	player:SetAttribute("Capacity", s.capacity)
	player:SetAttribute("NextItem", s.bag[1] and s.bag[1].name or "")
	player:SetAttribute("ToolName", Models.TOOLS[s.tool].name)
	for _, key in Items.Order do
		player:SetAttribute("Sorted_" .. key, s.sorted[key])
	end
end

-- Suelda un modelo a una parte del personaje, reemplazando el anterior con el mismo nombre.
local function attach(char, partName, model, name, offset)
	local old = char:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	if not model then
		return
	end
	local target = char:WaitForChild(partName, 5)
	if not target then
		return model:Destroy()
	end
	model.Name = name
	model:PivotTo(target.CFrame * offset(target))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = target
			weld.Part1 = p
			weld.Parent = p
			p.Massless = true
			p.Anchored = false
		end
	end
	model.Parent = char
end

-- Pone la mochila en la espalda y la herramienta en la mano, según el nivel de cada una.
local function equip(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local s = state[player]
	if not hum or not s then
		return
	end
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local pack, depth, tierName = Models.backpack(s.capacity)
	player:SetAttribute("BackpackName", tierName)
	attach(char, if r15 then "UpperTorso" else "Torso", pack, "Mochila", function(torso)
		return CFrame.new(0, 0, torso.Size.Z / 2 + depth / 2)
	end)
	attach(char, if r15 then "RightHand" else "Right Arm", Models.tool(s.tool), "Herramienta", function(hand)
		return CFrame.new(0, -hand.Size.Y / 2, 0)
	end)
end

---------------------------------------------------------------- mapa y lotes

local map = Mapa.build()
local center = map.CentroDeReciclaje
local route = map:FindFirstChild("Ruta")

-- Cada Model dentro de Mapa.Lotes con una pieza "Terreno" es un lote.
local lots = {} -- { model, ground, kiosk, owner, folder, truck }
for _, model in map.Lotes:GetChildren() do
	local ground = model:FindFirstChild("Terreno")
	if ground then
		table.insert(lots, { model = model, ground = ground, kiosk = model:FindFirstChild("PedirCamion") })
	end
end
table.sort(lots, function(a, b)
	return (tonumber(a.model.Name:match("%d+")) or 0) < (tonumber(b.model.Name:match("%d+")) or 0)
end)

-- Cartel flotante del lote (pieza "Nombre"), con el número y el dueño.
local function setLotText(lot, owner)
	local tag = lot.model:FindFirstChild("Nombre")
	local textLabel = tag and tag:FindFirstChildWhichIsA("TextLabel", true)
	if textLabel then
		local n = lot.model.Name:match("%d+") or "?"
		textLabel.Text = "Lote " .. n .. " · " .. (if owner then owner.DisplayName else "libre")
	end
end

-- Recorrido del camión hasta el lote: Ruta.Entrada -> Ruta.Cruce -> camino lateral -> Parada del lote.
local function truckPath(lot)
	local stop = lot.model:FindFirstChild("Parada")
	local target = if stop then stop.Position else lot.ground.Position
	local y = target.Y
	if not (route and route:FindFirstChild("Entrada") and route:FindFirstChild("Cruce")) then
		return { target + Vector3.new(0, 0, 150), target } -- sin ruta: entra en línea recta
	end
	local entry, cross = route.Entrada.Position, route.Cruce.Position
	return {
		Vector3.new(entry.X, y, entry.Z),
		Vector3.new(cross.X, y, cross.Z),
		Vector3.new(target.X, y, cross.Z),
		Vector3.new(target.X, y, target.Z),
	}
end

-- Mueve un modelo en línea recta mirando hacia donde va.
local function drive(model, from, to)
	if (to - from).Magnitude < 0.1 then
		return
	end
	local rot = CFrame.lookAt(from, to).Rotation
	local alpha = Instance.new("NumberValue")
	alpha.Changed:Connect(function(a)
		model:PivotTo(rot + from:Lerp(to, a))
	end)
	local tween = TweenService:Create(alpha, TweenInfo.new((to - from).Magnitude / TRUCK_SPEED, Enum.EasingStyle.Sine), { Value = 1 })
	tween:Play()
	tween.Completed:Wait()
	alpha:Destroy()
end

---------------------------------------------------------------- recolección

local function collect(player, lot, first)
	local s = state[player]
	local tool = Models.TOOLS[s.tool]
	local space = s.capacity - #s.bag
	if space <= 0 then
		return notify(player, "Mochila llena. Andá al centro a clasificar.")
	end

	-- La herramienta junta también los objetos más cercanos al que tocaste.
	local picked = { first }
	if tool.grab > 1 then
		local origin = first:GetPivot().Position
		local near = {}
		for _, other in lot.folder:GetChildren() do
			local d = (other:GetPivot().Position - origin).Magnitude
			if other ~= first and d <= tool.radius then
				table.insert(near, { other, d })
			end
		end
		table.sort(near, function(a, b)
			return a[2] < b[2]
		end)
		for _, n in near do
			if #picked >= math.min(tool.grab, space) then
				break
			end
			table.insert(picked, n[1])
		end
	end

	for _, m in picked do
		table.insert(s.bag, Items.Objects[m:GetAttribute("ObjIndex")])
		m:Destroy()
	end
	sync(player)
	if #picked > 1 then
		notify(player, ("%s: juntaste %d objetos"):format(tool.name, #picked))
	end
end

local function spawnTrash(player, lot)
	local idx = math.random(#Items.Objects)
	local obj = Items.Objects[idx]
	local p = Items.build(obj)
	p.Name = obj.name
	p:SetAttribute("ObjIndex", idx)
	local g = lot.ground
	local spread = g.Size - Vector3.new(6, 0, 6) -- margen para que no queden en el borde
	local offset = Vector3.new((math.random() - 0.5) * spread.X, g.Size.Y / 2 + Items.sizeOf(p).Y / 2 + 0.1, (math.random() - 0.5) * spread.Z)
	p:PivotTo(g.CFrame * CFrame.new(offset) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	p.Parent = lot.folder
	local promptParent = if p:IsA("Model") then p:FindFirstChildWhichIsA("BasePart", true) else p
	local pp = prompt(promptParent, "Recoger", obj.name)
	pp.MaxActivationDistance = Models.TOOLS[state[player].tool].range
	pp.Triggered:Connect(function(who)
		if who ~= player then
			return notify(who, "Este lote es de " .. player.DisplayName .. ".")
		end
		collect(player, lot, p)
	end)
end

local function sendTruck(player, lot)
	local path = truckPath(lot)
	local truck = Models.truck()
	truck:PivotTo(CFrame.lookAt(path[1], path[2]))
	truck.Parent = workspace
	lot.truck = truck
	notify(player, "🚛 El camión está en camino a tu lote.")

	for i = 2, #path do
		drive(truck, path[i - 1], path[i])
	end
	if lot.owner ~= player then
		return -- el jugador se fue mientras el camión venía
	end
	local amount = math.min(TRASH_PER_TRUCK, MAX_ON_LOT - #lot.folder:GetChildren())
	for _ = 1, amount do
		spawnTrash(player, lot)
		task.wait(0.04)
	end
	notify(player, ("El camión dejó %d objetos en tu lote."):format(amount))
	task.wait(1)
	for i = #path, 2, -1 do
		drive(truck, path[i], path[i - 1])
	end
	truck:Destroy()
	lot.truck = nil
end

for _, lot in lots do
	onPrompt(lot.model.Name, lot.kiosk, function(player)
		if lot.owner ~= player then
			return notify(player, if lot.owner then "Este lote es de " .. lot.owner.DisplayName .. "." else "Este lote no es tuyo.")
		end
		if lot.truck then
			return notify(player, "El camión ya está en camino.")
		end
		if #lot.folder:GetChildren() >= MAX_ON_LOT - 5 then
			return notify(player, "Tu lote está lleno. Juntá basura antes de pedir otro camión.")
		end
		task.spawn(sendTruck, player, lot)
	end)
end

local function assignLot(player)
	for _, lot in lots do
		if not lot.owner then
			lot.owner = player
			lot.folder = Instance.new("Folder")
			lot.folder.Name = "Basura_" .. lot.model.Name
			lot.folder.Parent = workspace
			state[player].lot = lot
			setLotText(lot, player)
			return notify(player, "Tu lote es el " .. lot.model.Name .. ". Pedí un camión en el poste naranja.")
		end
	end
	notify(player, "No hay lotes libres en este servidor.")
end

local function freeLot(lot)
	lot.owner = nil
	if lot.folder then
		lot.folder:Destroy()
		lot.folder = nil
	end
	if lot.truck then
		lot.truck:Destroy()
		lot.truck = nil
	end
	setLotText(lot, nil)
end

---------------------------------------------------------------- centro de reciclaje

-- Contenedores: cada uno recibe el siguiente objeto de la mochila.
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
	equip(player)
	notify(player, ("¡Mochila mejorada! %s, capacidad %d"):format(player:GetAttribute("BackpackName") or "", s.capacity))
end)

onPrompt("Herramientas", center:FindFirstChild("Herramientas"), function(player)
	local s = state[player]
	local nextTool = Models.TOOLS[s.tool + 1]
	if not nextTool then
		return notify(player, "Ya tenés la mejor herramienta.")
	end
	if s.money.Value < nextTool.price then
		return notify(player, ("%s cuesta $%d."):format(nextTool.name, nextTool.price))
	end
	s.money.Value -= nextTool.price
	s.tool += 1
	-- Los objetos que ya están en el lote toman el nuevo alcance.
	if s.lot and s.lot.folder then
		for _, pp in s.lot.folder:GetDescendants() do
			if pp:IsA("ProximityPrompt") then
				pp.MaxActivationDistance = nextTool.range
			end
		end
	end
	sync(player)
	equip(player)
	notify(player, ("¡Nueva herramienta: %s! Alcance %d, junta %d por vez"):format(nextTool.name, nextTool.range, nextTool.grab))
end)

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
	state[player] = { bag = {}, capacity = START_CAPACITY, tool = 1, sorted = sorted, money = money }
	sync(player)
	assignLot(player)

	local function onCharacter(char)
		char:WaitForChild("Humanoid").WalkSpeed = 24
		equip(player)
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
