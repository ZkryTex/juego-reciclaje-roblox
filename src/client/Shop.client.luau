-- Cartel de madera con tarjetas, usado para dos cosas:
--  * Tienda: al hablar con el vendedor, pestañas Herramientas y Mochilas. Los niveles se compran en orden
--    (RemoteFunction ReplicatedStorage.Comprar).
--  * Camiones: al tocar "Pedir basura" en el poste del lote propio, el catálogo de camiones
--    (RemoteFunction ReplicatedStorage.PedirCamion). El servidor valida todo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Models = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Models"))
local Items = require(ReplicatedStorage.Shared:WaitForChild("Items"))
local buyRemote = ReplicatedStorage:WaitForChild("Comprar")
local truckRemote = ReplicatedStorage:WaitForChild("PedirCamion")
local player = Players.LocalPlayer

local WOOD = Color3.fromRGB(196, 146, 72)
local WOOD_DARK = Color3.fromRGB(140, 95, 45)
local CARD = Color3.fromRGB(178, 165, 135)
local GOLD = Color3.fromRGB(255, 190, 40)
local GREEN = Color3.fromRGB(140, 225, 110)
local GREY = Color3.fromRGB(150, 145, 135)

local function new(class, props, parent)
	local inst = Instance.new(class)
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(p, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, p)
end

local function label(parent, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, TextStrokeTransparency = 0.4 }, parent)
	for k, v in props do
		t[k] = v
	end
	return t
end

---------------------------------------------------------------- cartel

local gui = new("ScreenGui", { Name = "Tienda", ResetOnSpawn = false, Enabled = false, DisplayOrder = 5 }, player:WaitForChild("PlayerGui"))

local board = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 30), Size = UDim2.fromOffset(660, 470), BackgroundColor3 = WOOD }, gui)
corner(board, 10)
new("UIStroke", { Color = WOOD_DARK, Thickness = 6 }, board)
for i = 1, 6 do -- tablas de madera
	new("Frame", { Position = UDim2.new(0, 0, 0, 30 + i * 66), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = WOOD_DARK, BackgroundTransparency = 0.5, BorderSizePixel = 0 }, board)
end

-- Toldo a rayas.
local awning = new("Frame", { Position = UDim2.new(-0.04, 0, 0, -50), Size = UDim2.new(1.08, 0, 0, 64), BackgroundTransparency = 1 }, board)
for i = 0, 8 do
	local seg = new("Frame", { Position = UDim2.new(i / 9, 0, 0, 0), Size = UDim2.new(1 / 9, 1, 1, 0), BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(40, 165, 230) else Color3.fromRGB(120, 210, 250), BorderSizePixel = 0 }, awning)
	corner(seg, 22)
end

local plate = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -58), Size = UDim2.fromOffset(280, 70), BackgroundColor3 = WOOD_DARK }, board)
corner(plate, 6)
new("UIStroke", { Color = Color3.fromRGB(90, 60, 30), Thickness = 4 }, plate)
local title = label(plate, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "TIENDA", TextStrokeTransparency = 0 })

local close = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 22), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(220, 70, 60), Text = "X", Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) }, board)
corner(close, 8)

local money = label(board, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -60, 0, 26), Size = UDim2.fromOffset(150, 32), Text = "$0", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })

local tabs = {}
for i, tab in { { kind = "tool", text = "HERRAMIENTAS" }, { kind = "pack", text = "MOCHILAS" } } do
	local b = new("TextButton", { Position = UDim2.fromOffset(20 + (i - 1) * 220, 22), Size = UDim2.fromOffset(205, 44), Rotation = if i == 1 then -2 else 2, BackgroundColor3 = CARD, Text = tab.text, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4 }, board)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
	tabs[tab.kind] = { button = b, stroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false }, b) }
end

local list = new("ScrollingFrame", { Position = UDim2.fromOffset(20, 84), Size = UDim2.new(1, -40, 1, -138), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, board)
new("UIGridLayout", { CellSize = UDim2.fromOffset(300, 150), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local status = label(board, { Position = UDim2.new(0, 20, 1, -46), Size = UDim2.new(1, -40, 0, 30), Text = "" })

---------------------------------------------------------------- tarjetas

local current = "tool"
local cards = {}

local function levelOf(kind)
	return player:GetAttribute(if kind == "tool" then "ToolLevel" else "PackLevel") or 1
end

local function cash()
	local stats = player:FindFirstChild("leaderstats")
	return stats and stats:FindFirstChild("Dinero") and stats.Dinero.Value or 0
end

-- Vista 3D del modelo en un cuadro.
local function preview(parent, model)
	local vp = new("ViewportFrame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(100, 100), BackgroundColor3 = Color3.fromRGB(205, 195, 165) }, parent)
	corner(vp, 6)
	if not model then
		label(vp, { Size = UDim2.fromScale(1, 1), Text = "✋" })
		return
	end
	local cam = new("Camera", {}, vp)
	vp.CurrentCamera = cam
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local d = size.Magnitude * 0.9
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(d * 0.7, d * 0.45, d * 0.6), cf.Position)
end

local function refresh()
	money.Text = "💰 $" .. Items.fmt(cash())
	if current == "truck" then
		for _, c in cards do
			local price = if c.tier.price == 0 then "GRATIS" else "$" .. Items.fmt(c.tier.price)
			c.button.Text = "PEDIR " .. price
			c.button.BackgroundColor3 = if cash() >= c.tier.price then GREEN else GREY
		end
		return
	end
	local owned = levelOf(current)
	for _, c in cards do
		if c.level <= owned then
			c.button.Text, c.button.BackgroundColor3 = "✔ TENÉS", GREY
		elseif c.level == owned + 1 then
			c.button.Text, c.button.BackgroundColor3 = "COMPRAR $" .. Items.fmt(c.tier.price), GREEN
		else
			c.button.Text, c.button.BackgroundColor3 = "🔒 BLOQUEADO", GREY
		end
	end
end

local function showTab(kind)
	current = kind
	for k, t in tabs do
		t.stroke.Enabled = k == kind
	end
	for _, c in cards do
		c.frame:Destroy()
	end
	table.clear(cards)

	local tiers = if kind == "tool" then Models.TOOLS elseif kind == "pack" then Models.BACKPACKS else Items.TRUCKS
	for level, tier in tiers do
		local frame = new("Frame", { LayoutOrder = level, BackgroundColor3 = CARD }, list)
		corner(frame, 6)
		new("UIStroke", { Color = WOOD_DARK, Thickness = 2 }, frame)
		preview(frame, if kind == "tool" then Models.tool(level) elseif kind == "pack" then (Models.backpack(level)) else Models.truck(tier.color))
		label(frame, { Position = UDim2.fromOffset(120, 8), Size = UDim2.new(1, -128, 0, 26), Text = string.upper(tier.name), TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
		local desc
		if kind == "tool" then
			desc = ("Alcance %d · junta %d por vez"):format(tier.range, tier.grab)
		elseif kind == "pack" then
			desc = ("Capacidad: %d objetos"):format(tier.capacity)
		else
			-- Trae N objetos, multiplicador de valor y la chance de cada rareza, con su color.
			local total, odds = 0, {}
			for _, w in tier.weights do
				total += w
			end
			for i, w in tier.weights do
				if w > 0 then
					local r = Items.RARITIES[i]
					local color = (r.color or Color3.fromRGB(235, 235, 235)):ToHex()
					table.insert(odds, ('<font color="#%s">%s %s%%</font>'):format(color, r.name, ("%.1f"):format(w / total * 100):gsub("%.0$", "")))
				end
			end
			desc = ("Trae %d objetos · valor x%s\n%s"):format(tier.count, Items.fmt(tier.mult), table.concat(odds, " · "))
		end
		label(frame, { Position = UDim2.fromOffset(120, 36), Size = UDim2.new(1, -128, 0, 64), Text = desc, Font = Enum.Font.GothamBold, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
		local button = new("TextButton", { Position = UDim2.fromOffset(120, 106), Size = UDim2.new(1, -132, 0, 34), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4 }, frame)
		corner(button, 6)
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, button)
		local card = { frame = frame, button = button, tier = tier, level = level }
		button.Activated:Connect(function()
			local ok, msg
			if kind == "truck" then
				ok, msg = truckRemote:InvokeServer(level)
				if ok then
					gui.Enabled = false
				end
			elseif level == levelOf(kind) + 1 then
				ok, msg = buyRemote:InvokeServer(kind)
			else
				return
			end
			status.Text = msg
			status.TextColor3 = if ok then GREEN else Color3.fromRGB(255, 120, 100)
			refresh()
		end)
		table.insert(cards, card)
	end
	refresh()
end

for kind, t in tabs do
	t.button.Activated:Connect(function()
		showTab(kind)
	end)
end

---------------------------------------------------------------- abrir y cerrar

local function closeShop()
	gui.Enabled = false
end
close.Activated:Connect(closeShop)

local function open(prompt, kind, titleText, greeting)
	title.Text = titleText
	for _, t in tabs do
		t.button.Visible = kind ~= "truck"
	end
	status.Text, status.TextColor3 = greeting, Color3.new(1, 1, 1)
	showTab(kind)
	gui.Enabled = true
	prompt.PromptHidden:Once(closeShop) -- se cierra solo al alejarse
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if gui.Enabled then
		return
	end
	if prompt.Name == "HablarTienda" then
		open(prompt, if current == "truck" then "tool" else current, "TIENDA", "¡Hola! ¿Qué vas a llevar hoy?")
	elseif prompt.Name == "Pedido" then
		local lot = prompt:FindFirstAncestorWhichIsA("Model")
		if lot and lot.Name == player:GetAttribute("LotName") then -- solo el poste del lote propio
			open(prompt, "truck", "CAMIONES", "Elegí qué camión te trae basura. Los mejores traen más rarezas.")
		end
	end
end)

player.AttributeChanged:Connect(function()
	if gui.Enabled then
		refresh()
	end
end)
task.spawn(function()
	player:WaitForChild("leaderstats"):WaitForChild("Dinero").Changed:Connect(function()
		if gui.Enabled then
			refresh()
		end
	end)
end)
