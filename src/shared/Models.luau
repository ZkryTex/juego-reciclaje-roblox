-- Modelos armados con piezas (basura, contenedores, mochilas). No dependen de la Creator Store.
-- Todos se arman centrados en el origen; el que los usa los ubica con PivotTo.
local Models = {}

local function mat(name, fallback)
	local ok, m = pcall(function()
		return Enum.Material[name]
	end)
	return if ok then m else fallback
end
local CARDBOARD = mat("Cardboard", Enum.Material.SmoothPlastic)
local RUBBER = mat("Rubber", Enum.Material.SmoothPlastic)
local LEATHER = mat("Leather", Enum.Material.Fabric)

local UP = CFrame.Angles(0, 0, math.rad(90)) -- los cilindros de Roblox van a lo largo del eje X

local function add(model, size, cf, color, material, shape)
	local p = Instance.new("Part")
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

-- Cilindro parado: alto h, diámetro d, centro en pos.
local function cyl(model, h, d, pos, color, material)
	return add(model, Vector3.new(h, d, d), CFrame.new(pos) * UP, color, material, Enum.PartType.Cylinder)
end

local function newModel(name)
	local m = Instance.new("Model")
	m.Name = name
	return m
end

---------------------------------------------------------------- basura

local Trash = {}

function Trash.bottle(m, s, o, material)
	local h, d, b = s.Y, s.X, -s.Y / 2
	for _, seg in { { 0.65, 1, 0.325 }, { 0.1, 0.7, 0.7 }, { 0.2, 0.4, 0.85 } } do -- cuerpo, hombro, cuello
		cyl(m, h * seg[1], d * seg[2], Vector3.new(0, b + h * seg[3], 0), o.color, material).Transparency = o.transparency or 0
	end
	if o.cap then
		cyl(m, h * 0.06, d * 0.45, Vector3.new(0, b + h * 0.97, 0), o.cap)
	end
end

function Trash.jug(m, s, o)
	local b = -s.Y / 2
	add(m, Vector3.new(s.X * 0.8, s.Y * 0.8, s.Z), CFrame.new(-s.X * 0.1, b + s.Y * 0.4, 0), o.color)
	add(m, Vector3.new(s.X * 0.12, s.Y * 0.35, s.Z * 0.2), CFrame.new(s.X * 0.4, b + s.Y * 0.6, 0), o.color) -- manija
	cyl(m, s.Y * 0.14, s.X * 0.3, Vector3.new(-s.X * 0.25, b + s.Y * 0.87, 0), o.color)
	cyl(m, s.Y * 0.06, s.X * 0.32, Vector3.new(-s.X * 0.25, b + s.Y * 0.97, 0), o.cap)
end

function Trash.jar(m, s, o, material)
	local b = -s.Y / 2
	cyl(m, s.Y * 0.85, s.X, Vector3.new(0, b + s.Y * 0.425, 0), o.color, material).Transparency = o.transparency or 0
	cyl(m, s.Y * 0.15, s.X * 1.04, Vector3.new(0, b + s.Y * 0.925, 0), o.cap, Enum.Material.Metal)
end

function Trash.can(m, s, o)
	local b, silver = -s.Y / 2, Color3.fromRGB(200, 200, 205)
	cyl(m, s.Y * 0.9, s.X, Vector3.new(0, 0, 0), o.color)
	cyl(m, s.Y * 0.3, s.X * 1.01, Vector3.new(0, 0, 0), Color3.new(1, 1, 1)) -- franja de la etiqueta
	cyl(m, s.Y * 0.05, s.X * 0.95, Vector3.new(0, b + s.Y * 0.025, 0), silver, Enum.Material.Metal)
	cyl(m, s.Y * 0.05, s.X * 0.95, Vector3.new(0, -b - s.Y * 0.025, 0), silver, Enum.Material.Metal)
end

function Trash.scrap(m, s, o)
	local rust = Enum.Material.CorrodedMetal
	add(m, Vector3.new(s.X, s.Y * 0.3, s.Z * 0.8), CFrame.new(0, -s.Y * 0.3, 0) * CFrame.Angles(0, 0, math.rad(8)), o.color, rust)
	add(m, Vector3.new(s.X * 0.9, s.Y * 0.45, s.Y * 0.45), CFrame.new(0, s.Y * 0.15, s.Z * 0.15) * CFrame.Angles(0, math.rad(30), 0), Color3.fromRGB(110, 110, 115), rust, Enum.PartType.Cylinder) -- caño
	add(m, Vector3.new(s.X * 0.15, s.Y * 0.6, s.Z * 0.5), CFrame.new(-s.X * 0.3, 0, -s.Z * 0.2) * CFrame.Angles(math.rad(20), 0, 0), o.color, rust)
end

function Trash.box(m, s, o)
	add(m, s, CFrame.new(), o.color, CARDBOARD)
	add(m, Vector3.new(s.X * 1.01, 0.05, s.Z * 0.2), CFrame.new(0, s.Y / 2, 0), Color3.fromRGB(215, 190, 130)) -- cinta
	add(m, Vector3.new(s.X * 0.5, 0.05, s.Z * 0.95), CFrame.new(-s.X * 0.25, s.Y / 2 + 0.1, 0) * CFrame.Angles(0, 0, math.rad(15)), o.color, CARDBOARD) -- solapa abierta
end

function Trash.paper(m, s, o)
	for i = 0, 2 do
		local shade = o.color:Lerp(Color3.new(0.5, 0.5, 0.5), i * 0.12)
		add(m, Vector3.new(s.X, s.Y / 3, s.Z), CFrame.new(0, -s.Y / 3 + i * s.Y / 3, 0) * CFrame.Angles(0, math.rad(i * 7), 0), shade, Enum.Material.Fabric)
	end
	add(m, Vector3.new(s.X * 0.7, 0.02, s.Z * 0.15), CFrame.new(0, s.Y / 2 + 0.01, -s.Z * 0.25), Color3.fromRGB(40, 40, 40)) -- titular
end

function Models.trash(obj, typeMaterial)
	local m = newModel(obj.name)
	Trash[obj.shape](m, obj.size, obj, typeMaterial)
	m.WorldPivot = CFrame.new()
	return m
end

---------------------------------------------------------------- contenedores

-- Contenedor de reciclaje con tapa, ruedas y cartel. La base queda en y = 0 y el frente mira a +Z.
function Models.bin(key, info)
	local m = newModel("Contenedor_" .. key)
	local body = add(m, Vector3.new(5, 4.5, 4.5), CFrame.new(0, 2.35, 0), info.color, if key == "Metal" then Enum.Material.DiamondPlate else Enum.Material.Plastic)
	body.Name = "Cuerpo"
	local lid = info.color:Lerp(Color3.new(0, 0, 0), 0.3)
	add(m, Vector3.new(5.3, 0.4, 4.8), CFrame.new(0, 4.8, 0), lid, Enum.Material.Plastic)
	add(m, Vector3.new(3, 0.05, 0.6), CFrame.new(0, 5.02, 1), Color3.fromRGB(20, 20, 20)) -- ranura
	for _, x in { -2.2, 2.2 } do
		add(m, Vector3.new(0.4, 1, 1), CFrame.new(x, 0.5, -1.8), Color3.fromRGB(25, 25, 25), RUBBER, Enum.PartType.Cylinder)
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- el lado +Z de la pieza
	gui.PixelsPerStud = 40
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "♻\n" .. info.label
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.5
	t.Parent = gui
	gui.Parent = body

	m.WorldPivot = CFrame.new()
	return m, body
end

---------------------------------------------------------------- mochilas

-- La mochila cambia según la capacidad: se elige el nivel más alto alcanzado.
local BACKPACKS = {
	{ min = 0, name = "Bolsa de arpillera", size = Vector3.new(1.6, 1.8, 0.9), color = Color3.fromRGB(165, 135, 95), material = Enum.Material.Fabric },
	{ min = 15, name = "Mochila", size = Vector3.new(1.8, 2, 1), color = Color3.fromRGB(60, 120, 70), material = Enum.Material.Fabric, pocket = true },
	{ min = 20, name = "Mochila grande", size = Vector3.new(2.1, 2.5, 1.2), color = Color3.fromRGB(50, 80, 150), material = LEATHER, pocket = true, roll = true },
	{ min = 30, name = "Mochila de expedición", size = Vector3.new(2.3, 3, 1.4), color = Color3.fromRGB(200, 90, 40), material = Enum.Material.Fabric, pocket = true, roll = true, frame = true },
}

-- Devuelve el modelo, su profundidad (para pegarlo a la espalda) y el nombre del nivel.
function Models.backpack(capacity)
	local tier = BACKPACKS[1]
	for _, t in BACKPACKS do
		if capacity >= t.min then
			tier = t
		end
	end
	local s = tier.size
	local m = newModel("Mochila")
	add(m, s, CFrame.new(), tier.color, tier.material)
	if tier.pocket then
		add(m, Vector3.new(s.X * 0.7, s.Y * 0.35, 0.3), CFrame.new(0, -s.Y * 0.2, s.Z / 2 + 0.15), tier.color:Lerp(Color3.new(0, 0, 0), 0.2), tier.material)
	else
		cyl(m, 0.3, 0.5, Vector3.new(0, s.Y / 2 + 0.15, 0), Color3.fromRGB(120, 90, 60), Enum.Material.Fabric) -- atadura de la bolsa
	end
	if tier.roll then
		add(m, Vector3.new(s.X * 1.05, 0.6, 0.6), CFrame.new(0, s.Y / 2 + 0.3, 0), Color3.fromRGB(90, 70, 50), Enum.Material.Fabric, Enum.PartType.Cylinder) -- bolsa de dormir
	end
	if tier.frame then
		for _, x in { -s.X / 2 - 0.1, s.X / 2 + 0.1 } do
			cyl(m, s.Y * 1.15, 0.15, Vector3.new(x, 0.1, 0), Color3.fromRGB(170, 170, 175), Enum.Material.Metal)
		end
	end
	m.WorldPivot = CFrame.new()
	return m, s.Z, tier.name
end

---------------------------------------------------------------- herramientas

-- range: distancia para recoger. grab: cuántos objetos levanta de una vez. radius: hasta qué distancia del objeto tocado junta los demás.
Models.TOOLS = {
	{ name = "Manos", price = 0, range = 8, grab = 1, radius = 0 },
	{ name = "Pinza recolectora", price = 150, range = 12, grab = 2, radius = 6 },
	{ name = "Rastrillo", price = 400, range = 16, grab = 4, radius = 10 },
	{ name = "Aspiradora industrial", price = 1000, range = 24, grab = 8, radius = 16 },
}

local ALONG_Z = CFrame.Angles(0, math.rad(90), 0) -- cilindro acostado hacia adelante (-Z)

-- Modelo que va en la mano: el agarre está en el origen y la herramienta apunta hacia -Z. Nivel 1 (manos) no tiene modelo.
function Models.tool(level)
	if level <= 1 then
		return nil
	end
	local m = newModel("Herramienta")
	local metal, black = Color3.fromRGB(170, 170, 175), Color3.fromRGB(25, 25, 25)
	if level == 2 then
		add(m, Vector3.new(4, 0.15, 0.15), CFrame.new(0, 0, -2) * ALONG_Z, metal, Enum.Material.Metal, Enum.PartType.Cylinder)
		add(m, Vector3.new(0.8, 0.25, 0.25), CFrame.new(0, 0, 0) * ALONG_Z, black, RUBBER, Enum.PartType.Cylinder)
		for _, x in { -0.12, 0.12 } do
			add(m, Vector3.new(0.1, 0.3, 0.4), CFrame.new(x, 0, -4.1), Color3.fromRGB(240, 200, 40))
		end
	elseif level == 3 then
		add(m, Vector3.new(4.5, 0.2, 0.2), CFrame.new(0, 0, -2.25) * ALONG_Z, Color3.fromRGB(140, 95, 55), Enum.Material.Wood, Enum.PartType.Cylinder)
		add(m, Vector3.new(2.4, 0.15, 0.2), CFrame.new(0, 0, -4.5), metal, Enum.Material.Metal)
		for i = -3, 3 do
			add(m, Vector3.new(0.06, 0.5, 0.06), CFrame.new(i * 0.35, -0.3, -4.5), metal, Enum.Material.Metal)
		end
	else
		add(m, Vector3.new(1.2, 1.4, 1.8), CFrame.new(0, 0, -0.3), Color3.fromRGB(240, 190, 30))
		add(m, Vector3.new(3, 0.35, 0.35), CFrame.new(0, -0.3, -2.6) * ALONG_Z, metal, Enum.Material.Metal, Enum.PartType.Cylinder)
		add(m, Vector3.new(1.2, 0.3, 0.5), CFrame.new(0, -0.4, -4.2), black, RUBBER)
	end
	m.WorldPivot = CFrame.new()
	return m
end

---------------------------------------------------------------- camión

-- Camión de basura. La base queda en y = 0 y la trompa mira a -Z (la dirección en la que avanza).
function Models.truck()
	local m = newModel("Camion")
	local green = Color3.fromRGB(40, 130, 70)
	add(m, Vector3.new(6, 0.6, 14), CFrame.new(0, 1.4, 0), Color3.fromRGB(50, 50, 55), Enum.Material.Metal) -- chasis
	add(m, Vector3.new(6, 4, 4), CFrame.new(0, 3.7, -5), Color3.fromRGB(235, 235, 230)) -- cabina
	add(m, Vector3.new(5.6, 1.5, 0.1), CFrame.new(0, 4.5, -7.05), Color3.fromRGB(60, 90, 130), Enum.Material.Glass) -- parabrisas
	local box = add(m, Vector3.new(6.2, 5, 9), CFrame.new(0, 4.2, 2), green, Enum.Material.Metal) -- caja
	for _, z in { -5, 0, 4.5 } do
		for _, x in { -3.2, 3.2 } do
			add(m, Vector3.new(0.8, 2.4, 2.4), CFrame.new(x, 1.2, z), Color3.fromRGB(25, 25, 25), RUBBER, Enum.PartType.Cylinder)
		end
	end
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.PixelsPerStud = 30
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "♻ Reciclaje"
		t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Parent = gui
		gui.Parent = box
	end
	m.WorldPivot = CFrame.new()
	return m
end

return Models
