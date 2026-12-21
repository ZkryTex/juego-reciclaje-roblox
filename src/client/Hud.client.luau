-- Panel con la bolsa, el próximo objeto, lo clasificado y los avisos del servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10 -- los avisos quedan por encima de la tienda
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = UDim2.new(0, 12, 1, -12)
panel.Size = UDim2.fromOffset(600, 96)
panel.BackgroundColor3 = Color3.fromRGB(20, 30, 25)
panel.BackgroundTransparency = 0.25
panel.Parent = gui
Instance.new("UICorner").Parent = panel

-- Vista 3D del siguiente objeto, armada con los mismos datos que la basura del lote.
local viewport = Instance.new("ViewportFrame")
viewport.Position = UDim2.fromOffset(8, 8)
viewport.Size = UDim2.fromOffset(80, 80)
viewport.BackgroundColor3 = Color3.fromRGB(45, 60, 50)
viewport.Parent = panel
Instance.new("UICorner").Parent = viewport
local cam = Instance.new("Camera")
cam.Parent = viewport
viewport.CurrentCamera = cam

local preview, previewName

-- Muestra el modelo de la carpeta Basura (subcarpeta typeKey, objeto name).
local function showItem(typeKey, name, rarity)
	local key = typeKey .. "/" .. name .. "/" .. rarity
	if key == previewName then
		return
	end
	previewName = key
	if preview then
		preview:Destroy()
		preview = nil
	end
	local entry = Items.find(typeKey, name)
	if entry then
		preview = Items.build(entry, rarity)
		preview:PivotTo(CFrame.new())
		preview.Parent = viewport
		local d = Items.sizeOf(preview).Magnitude * 1.2
		cam.CFrame = CFrame.lookAt(Vector3.new(0, d * 0.4, d), Vector3.zero)
	end
end

game:GetService("RunService").RenderStepped:Connect(function(dt)
	if preview then
		preview:PivotTo(preview:GetPivot() * CFrame.Angles(0, dt, 0))
	end
end)

local function line(y)
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromOffset(96, y)
	t.Size = UDim2.new(1, -108, 0, 26)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextSize = 18
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.RichText = true
	t.Parent = panel
	return t
end

local bagLabel = line(8)
local nextLabel = line(36)
local sortedLabel = line(64)

local function refresh()
	bagLabel.Text = ("🎒 %s: %d / %d   🔧 %s"):format(player:GetAttribute("BackpackName") or "Mochila", player:GetAttribute("BagCount") or 0, player:GetAttribute("Capacity") or 0, player:GetAttribute("ToolName") or "Manos")
	local nextItem = player:GetAttribute("NextItem") or ""
	local rarity = player:GetAttribute("NextRarity") or 1
	local r = Items.RARITIES[rarity] or Items.RARITIES[1]
	local tag = if r.color and nextItem ~= "" then (' <font color="#%s">✨ %s</font>'):format(r.color:ToHex(), r.name) else ""
	nextLabel.Text = "Siguiente: " .. (nextItem ~= "" and nextItem or "—") .. tag
	showItem(player:GetAttribute("NextType") or "", nextItem, rarity)
	local parts = {}
	for _, key in Items.Order do
		local info = Items.Types[key]
		table.insert(parts, ('<font color="#%s">%s %d</font>'):format(info.color:ToHex(), info.label, player:GetAttribute("Sorted_" .. key) or 0))
	end
	sortedLabel.Text = table.concat(parts, "   ")
end
player.AttributeChanged:Connect(refresh)
refresh()

local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 60)
toast.Size = UDim2.fromOffset(520, 44)
toast.BackgroundColor3 = Color3.fromRGB(20, 30, 25)
toast.BackgroundTransparency = 0.2
toast.Font = Enum.Font.GothamBold
toast.TextSize = 20
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Visible = false
toast.Parent = gui
Instance.new("UICorner").Parent = toast

local toastId = 0
ReplicatedStorage:WaitForChild("Notify").OnClientEvent:Connect(function(msg)
	toastId += 1
	local id = toastId
	toast.Text = msg
	toast.Visible = true
	task.delay(2.5, function()
		if id == toastId then
			toast.Visible = false
		end
	end)
end)

-- Cartel "Tu lote" sobre el lote propio. Vive en PlayerGui, así que solo lo ve este jugador.
local lotTag = Instance.new("BillboardGui")
lotTag.Name = "TuLote"
lotTag.ResetOnSpawn = false
lotTag.Size = UDim2.fromScale(8, 2) -- en studs: se achica con la distancia
lotTag.StudsOffset = Vector3.new(0, 10, 0)
lotTag.MaxDistance = 400
lotTag.Enabled = false
local lotText = Instance.new("TextLabel")
lotText.Size = UDim2.fromScale(1, 1)
lotText.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
lotText.Text = "⭐ Tu lote"
lotText.TextScaled = true
lotText.Font = Enum.Font.FredokaOne
lotText.TextColor3 = Color3.new(1, 1, 1)
lotText.Parent = lotTag
Instance.new("UICorner").Parent = lotText
lotTag.Parent = player:WaitForChild("PlayerGui")

local function showLot()
	local name = player:GetAttribute("LotName")
	lotTag.Enabled = false
	if not name then
		return
	end
	local lot = workspace:WaitForChild("Mapa"):WaitForChild("Lotes"):WaitForChild(name, 10)
	lotTag.Adornee = lot and lot:WaitForChild("Terreno", 10)
	lotTag.Enabled = lotTag.Adornee ~= nil
end
player:GetAttributeChangedSignal("LotName"):Connect(showLot)
task.spawn(showLot)
