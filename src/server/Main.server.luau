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

local MAX_ON_LOT = 80
local TRUCK_SPEED = 45

local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = ReplicatedStorage

local function notify(player, msg)
	notifyEvent:FireClient(player, msg)
end

-- Conecta el ProximityPrompt de una pieza del mapa (puede estar en una pieza hija).
local function onPrompt(name, inst, handler)
	local pp = inst and (if inst:IsA("ProximityPrompt") then inst else inst:FindFirstChildWhichIsA("ProximityPrompt", true))
	if not pp then
		return warn("Falta el ProximityPrompt de", name, "en Workspace.Mapa")
	end
	pp.Triggered:Connect(handler)
end

---------------------------------------------------------------- estado de jugadores

local state = {} -- player -> { bag, pack, capacity, tool, sorted (cantidad), value (plata), money, lot }

local function sync(player)
	local s = state[player]
	player:SetAttribute("BagCount", #s.bag)
	player:SetAttribute("Capacity", s.capacity)
	player:SetAttribute("NextItem", s.bag[1] and s.bag[1].name or "")
	player:SetAttribute("NextType", s.bag[1] and s.bag[1].type or "")
	player:SetAttribute("NextRarity", s.bag[1] and s.bag[1].rarity or 1)
	player:SetAttribute("ToolName", Models.TOOLS[s.tool].name)
	player:SetAttribute("ToolLevel", s.tool)
	player:SetAttribute("PackLevel", s.pack)
	for _, key in Items.Order do
		player:SetAttribute("Sorted_" .. key, s.sorted[key])
		-- El cartel de cada cesto del lote muestra cuánto tiene adentro.
		local text = s.lot and s.lot.binLabels[key]
		if text then
			text.Text = Items.Types[key].label .. " · " .. s.sorted[key]
		end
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
	local pack, depth, tierName = Models.backpack(s.pack)
	player:SetAttribute("BackpackName", tierName)
	attach(char, if r15 then "UpperTorso" else "Torso", pack, "Mochila", function(torso)
		return CFrame.new(0, 0, torso.Size.Z / 2 + depth / 2)
	end)
	attach(char, if r15 then "RightHand" else "Right Arm", Models.tool(s.tool), "Herramienta", function(hand)
		return CFrame.new(0, -hand.Size.Y / 2, 0)
	end)
end

---------------------------------------------------------------- mapa y lotes

Items.folder(true) -- carpeta ReplicatedStorage.Basura (si no existe, con los ejemplos)
local map = Mapa.build()
local center = map.CentroDeReciclaje
local route = map:FindFirstChild("Ruta")

-- Cada Model dentro de Mapa.Lotes con una pieza "Terreno" es un lote.
local lots = {} -- { model, ground, kiosk, binLabels, owner, folder, truck }
for _, model in map.Lotes:GetChildren() do
	local ground = model:FindFirstChild("Terreno")
	if ground then
		local binLabels = {}
		for _, key in Items.Order do
			local bin = model:FindFirstChild("Cesto_" .. key)
			binLabels[key] = bin and bin:FindFirstChildWhichIsA("TextLabel", true)
		end
		table.insert(lots, { model = model, ground = ground, kiosk = model:FindFirstChild("PedirCamion"), binLabels = binLabels })
	end
end
table.sort(lots, function(a, b)
	return (tonumber(a.model.Name:match("%d+")) or 0) < (tonumber(b.model.Name:match("%d+")) or 0)
end)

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
		return notify(player, "Mochila llena. Tirala en los cestos del frente de tu lote.")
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

	local best = 1
	for _, m in picked do
		local rarity = m:GetAttribute("TrashRarity") or 1
		best = math.max(best, rarity)
		table.insert(s.bag, { name = m:GetAttribute("TrashName"), type = m:GetAttribute("TrashType"), rarity = rarity, value = m:GetAttribute("TrashValue") })
		m:Destroy()
	end
	if best > 1 then
		notify(player, ("✨ ¡Encontraste basura %s! Vale x%d."):format(Items.RARITIES[best].name, Items.RARITIES[best].mult))
	end
	sync(player)
	if #picked > 1 then
		notify(player, ("%s: juntaste %d objetos"):format(tool.name, #picked))
	end
end

local function spawnTrash(player, lot, truck)
	local all = Items.list()
	if #all == 0 then
		return warn("La carpeta ReplicatedStorage.Basura no tiene modelos")
	end
	local obj = all[math.random(#all)] -- al azar entre toda la basura de todas las subcarpetas
	local rarity = Items.rollRarity(truck.weights)
	local p = Items.build(obj, rarity)
	p:SetAttribute("TrashName", obj.name)
	p:SetAttribute("TrashType", obj.type)
	p:SetAttribute("TrashRarity", rarity)
	p:SetAttribute("TrashValue", Items.value(obj, rarity, truck.mult))
	local g = lot.ground
	local spread = g.Size - Vector3.new(16, 0, 6) -- margen en los bordes y libre el frente (cestos y poste)
	local outward = math.sign(g.Position.X) * 5 -- corre la basura hacia el fondo del lote
	local offset = Vector3.new(outward + (math.random() - 0.5) * spread.X, g.Size.Y / 2 + Items.sizeOf(p).Y / 2 + 0.1, (math.random() - 0.5) * spread.Z)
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

---------------------------------------------------------------- clasificar y cobrar

-- Tira el siguiente objeto de la mochila en el contenedor o cesto del material key.
local function deposit(player, key)
	local s = state[player]
	local info = Items.Types[key]
	local item = table.remove(s.bag, 1)
	if not item then
		return notify(player, "Tu mochila está vacía.")
	end
	if item.type == key then
		s.sorted[key] += 1
		s.value[key] += item.value
		notify(player, ("✔ %s → %s (+$%s)"):format(item.name, info.label, Items.fmt(item.value)))
	else
		notify(player, ("✘ %s no va en %s. ¡Se perdió!"):format(item.name, info.label))
	end
	sync(player)
end

-- Paga todo lo clasificado y vacía los cestos. Devuelve el total (0 si no había nada).
local function payout(player)
	local s = state[player]
	local total = 0
	for _, key in Items.Order do
		total += s.value[key]
		s.sorted[key] = 0
		s.value[key] = 0
	end
	s.money.Value += total
	sync(player)
	return total
end

---------------------------------------------------------------- camión

-- Lleva el camión hasta la parada del lote, hace atStop() y lo devuelve.
local function truckTrip(player, lot, atStop, color)
	local path = truckPath(lot)
	local truck = Models.truck(color)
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
	atStop()
	task.wait(1)
	for i = #path, 2, -1 do
		drive(truck, path[i], path[i - 1])
	end
	truck:Destroy()
	lot.truck = nil
end

local function deliver(player, lot, truck)
	local amount = math.min(truck.count, MAX_ON_LOT - #lot.folder:GetChildren())
	for _ = 1, amount do
		spawnTrash(player, lot, truck)
		task.wait(0.04)
	end
	notify(player, ("El camión dejó %d objetos en tu lote."):format(amount))
end

local function pickup(player)
	local total = payout(player)
	notify(player, ("♻ El camión se llevó tu reciclaje: +$%s"):format(Items.fmt(total)))
end

-- Revisa que quien toca el poste o un cesto sea el dueño del lote y que no haya otro camión en viaje.
local function ownerOnly(player, lot, needsTruck)
	if lot.owner ~= player then
		notify(player, if lot.owner then "Este lote es de " .. lot.owner.DisplayName .. "." else "Este lote no es tuyo.")
		return false
	end
	if needsTruck and lot.truck then
		notify(player, "El camión ya está en camino.")
		return false
	end
	return true
end

for _, lot in lots do
	local kiosk = lot.kiosk
	local retiro = kiosk and kiosk:FindFirstChild("Retiro")
	if retiro then
		onPrompt(lot.model.Name .. ".Retiro", retiro, function(player)
			if not ownerOnly(player, lot, true) then
				return
			end
			local any = false
			for _, key in Items.Order do
				any = any or state[player].sorted[key] > 0
			end
			if not any then
				return notify(player, "Tus cestos están vacíos. Tirá basura clasificada primero.")
			end
			task.spawn(truckTrip, player, lot, function()
				pickup(player)
			end)
		end)
	end

	for _, key in Items.Order do
		local bin = lot.model:FindFirstChild("Cesto_" .. key)
		if bin then
			onPrompt(lot.model.Name .. ".Cesto_" .. key, bin, function(player)
				if ownerOnly(player, lot, false) then
					deposit(player, key)
				end
			end)
		end
	end
end

-- Catálogo de camiones: el poste del lote (prompt "Pedido") abre el panel en el cliente, que pide acá el nivel elegido.
local truckRemote = Instance.new("RemoteFunction")
truckRemote.Name = "PedirCamion"
truckRemote.Parent = ReplicatedStorage

truckRemote.OnServerInvoke = function(player, tier)
	local s = state[player]
	local lot = s and s.lot
	local truck = Items.TRUCKS[tonumber(tier) or 0]
	if not (lot and truck) then
		return false, "No se pudo pedir el camión."
	end
	if lot.truck then
		return false, "Ya hay un camión en camino."
	end
	if MAX_ON_LOT - #lot.folder:GetChildren() < 5 then
		return false, "Tu lote está lleno. Juntá basura antes de pedir otro camión."
	end
	if s.money.Value < truck.price then
		return false, ("Te faltan $%s para %s."):format(Items.fmt(truck.price - s.money.Value), truck.name)
	end
	s.money.Value -= truck.price
	task.spawn(truckTrip, player, lot, function()
		deliver(player, lot, truck)
	end, truck.color)
	return true, "🚛 " .. truck.name .. " en camino a tu lote."
end

local function assignLot(player)
	for _, lot in lots do
		if not lot.owner then
			lot.owner = player
			lot.folder = Instance.new("Folder")
			lot.folder.Name = "Basura_" .. lot.model.Name
			lot.folder.Parent = workspace
			state[player].lot = lot
			player:SetAttribute("LotName", lot.model.Name) -- el cliente marca "Tu lote" solo para este jugador
			sync(player)
			return notify(player, "Tu lote es el " .. lot.model.Name .. ". Pedí basura en el poste naranja (E).")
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
	for key, text in lot.binLabels do
		if text then
			text.Text = Items.Types[key].label .. " · 0"
		end
	end
end

---------------------------------------------------------------- centro de reciclaje

-- Los contenedores y la venta del centro siguen funcionando: usan los mismos cestos (lo clasificado) que el lote.
for _, key in Items.Order do
	onPrompt("Contenedor_" .. key, center:FindFirstChild("Contenedor_" .. key), function(player)
		deposit(player, key)
	end)
end

onPrompt("Venta", center:FindFirstChild("Venta"), function(player)
	local total = payout(player)
	notify(player, if total > 0 then ("Vendiste todo por $%s"):format(Items.fmt(total)) else "No tenés material clasificado para vender.")
end)

-- Tienda: el panel (cliente) pide comprar el siguiente nivel de herramienta ("tool") o de mochila ("pack").
local buyRemote = Instance.new("RemoteFunction")
buyRemote.Name = "Comprar"
buyRemote.Parent = ReplicatedStorage

buyRemote.OnServerInvoke = function(player, kind)
	local s = state[player]
	local list = if kind == "tool" then Models.TOOLS elseif kind == "pack" then Models.BACKPACKS else nil
	if not s or not list then
		return false, "No se pudo comprar."
	end
	local nextTier = list[s[kind] + 1]
	if not nextTier then
		return false, "Ya tenés el mejor nivel."
	end
	if s.money.Value < nextTier.price then
		return false, ("Te faltan $%s para %s."):format(Items.fmt(nextTier.price - s.money.Value), nextTier.name)
	end
	s.money.Value -= nextTier.price
	s[kind] += 1
	if kind == "pack" then
		s.capacity = nextTier.capacity
	elseif s.lot and s.lot.folder then
		-- Los objetos que ya están en el lote toman el nuevo alcance.
		for _, pp in s.lot.folder:GetDescendants() do
			if pp:IsA("ProximityPrompt") then
				pp.MaxActivationDistance = nextTier.range
			end
		end
	end
	sync(player)
	equip(player)
	return true, "¡Compraste " .. nextTier.name .. "!"
end

---------------------------------------------------------------- entrada/salida

local function onPlayerAdded(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local money = Instance.new("IntValue")
	money.Name = "Dinero"
	money.Parent = leaderstats
	leaderstats.Parent = player

	local sorted, value = {}, {}
	for _, key in Items.Order do
		sorted[key] = 0
		value[key] = 0
	end
	state[player] = { bag = {}, pack = 1, capacity = Models.BACKPACKS[1].capacity, tool = 1, sorted = sorted, value = value, money = money }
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
