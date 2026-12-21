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

-- Vaso o envase: cilindro con borde.
function Trash.cup(m, s, o, material)
	cyl(m, s.Y * 0.92, s.X * 0.9, Vector3.new(0, -s.Y * 0.04, 0), o.color, material).Transparency = o.transparency or 0
	cyl(m, s.Y * 0.08, s.X, Vector3.new(0, s.Y * 0.46, 0), o.cap or o.color, material).Transparency = o.transparency or 0
end

-- Balde u olla: cuerpo, borde y manija.
function Trash.bucket(m, s, o, material)
	cyl(m, s.Y * 0.85, s.X * 0.9, Vector3.new(0, -s.Y * 0.075, 0), o.color, material)
	cyl(m, s.Y * 0.1, s.X, Vector3.new(0, s.Y * 0.4, 0), o.cap or o.color, material)
	add(m, Vector3.new(s.X * 0.9, 0.12, 0.12), CFrame.new(0, s.Y * 0.5, 0), Color3.fromRGB(60, 60, 65), Enum.Material.Metal) -- manija
end

-- Bolsa: bulto aplastado con el nudo arriba.
function Trash.bag(m, s, o, material)
	add(m, s * Vector3.new(1, 0.85, 1), CFrame.new(0, -s.Y * 0.075, 0), o.color, material, Enum.PartType.Ball).Transparency = o.transparency or 0
	add(m, Vector3.new(s.X * 0.25, s.Y * 0.25, s.X * 0.25), CFrame.new(0, s.Y * 0.38, 0), o.color, material, Enum.PartType.Ball)
end

-- Pelota (por ejemplo, pinchada y algo aplastada).
function Trash.ball(m, s, o, material)
	add(m, s, CFrame.new(), o.color, material, Enum.PartType.Ball)
	add(m, s * Vector3.new(1.01, 0.15, 1.01), CFrame.new(), o.cap or Color3.new(1, 1, 1), material, Enum.PartType.Ball) -- franja
end

-- Plancha: bandeja, chapa, caja de pizza o cartón aplastado.
function Trash.flat(m, s, o, material)
	add(m, s, CFrame.new() * CFrame.Angles(0, 0, math.rad(3)), o.color, material)
	add(m, Vector3.new(s.X * 0.3, s.Y * 0.6, s.Z * 0.5), CFrame.new(s.X * 0.2, s.Y * 0.8, -s.Z * 0.1), o.color:Lerp(Color3.new(0, 0, 0), 0.15), material) -- pliegue
end

-- Caño o tubo acostado, con anillos en las puntas.
function Trash.pipe(m, s, o, material)
	add(m, Vector3.new(s.X, s.Y, s.Y), CFrame.new(), o.color, material, Enum.PartType.Cylinder)
	for _, x in { -s.X / 2 + 0.1, s.X / 2 - 0.1 } do
		add(m, Vector3.new(0.2, s.Y * 1.15, s.Y * 1.15), CFrame.new(x, 0, 0), o.cap or o.color:Lerp(Color3.new(0, 0, 0), 0.25), material, Enum.PartType.Cylinder)
	end
end

-- Sartén: disco con mango.
function Trash.pan(m, s, o, material)
	cyl(m, s.Y, s.Z, Vector3.new(-s.X * 0.2, 0, 0), o.color, material)
	add(m, Vector3.new(s.X * 0.4, s.Y * 0.5, s.Z * 0.15), CFrame.new(s.X * 0.3, 0, 0), Color3.fromRGB(30, 30, 30), Enum.Material.Wood)
end

-- Vidrios rotos: tres pedazos finos y torcidos.
function Trash.shards(m, s, o, material)
	for i, a in { 0, 50, 110 } do
		local p = add(m, Vector3.new(s.X * 0.5, s.Y * 0.3, s.Z * 0.4), CFrame.new((i - 2) * s.X * 0.22, 0, (i % 2 - 0.5) * s.Z * 0.3) * CFrame.Angles(math.rad(25), math.rad(a), math.rad(15)), o.color, material, Enum.PartType.Wedge)
		p.Transparency = o.transparency or 0
	end
end

-- Maple de huevos: base con bultos arriba.
function Trash.eggs(m, s, o, material)
	add(m, Vector3.new(s.X, s.Y * 0.5, s.Z), CFrame.new(0, -s.Y * 0.25, 0), o.color, material)
	for x = -1, 1 do
		for z = -0.5, 0.5 do
			add(m, Vector3.new(s.X * 0.28, s.Y * 0.6, s.Z * 0.4), CFrame.new(x * s.X * 0.32, s.Y * 0.15, z * s.Z * 0.48), o.color, material, Enum.PartType.Ball)
		end
	end
end

-- Arma un objeto de basura según su forma (shape). obj.mat permite cambiar el material del tipo.
function Models.trash(obj, typeMaterial)
	local m = newModel(obj.name)
	local material = if obj.mat then mat(obj.mat, typeMaterial) else typeMaterial
	Trash[obj.shape](m, obj.size, obj, material)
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

-- Niveles de mochila: se compran en orden en la tienda.
local BACKPACKS = {
	{ name = "Bolsa de arpillera", price = 0, capacity = 10, size = Vector3.new(1.6, 1.8, 0.9), color = Color3.fromRGB(165, 135, 95), material = Enum.Material.Fabric },
	{ name = "Mochila", price = 50, capacity = 15, size = Vector3.new(1.8, 2, 1), color = Color3.fromRGB(60, 120, 70), material = Enum.Material.Fabric, pocket = true },
	{ name = "Mochila grande", price = 150, capacity = 25, size = Vector3.new(2.1, 2.5, 1.2), color = Color3.fromRGB(50, 80, 150), material = LEATHER, pocket = true, roll = true },
	{ name = "Mochila de expedición", price = 400, capacity = 40, size = Vector3.new(2.3, 3, 1.4), color = Color3.fromRGB(200, 90, 40), material = Enum.Material.Fabric, pocket = true, roll = true, frame = true },
}
Models.BACKPACKS = BACKPACKS

-- Devuelve el modelo del nivel, su profundidad (para pegarlo a la espalda) y su nombre.
function Models.backpack(level)
	local tier = BACKPACKS[level] or BACKPACKS[1]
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
-- color: color de la caja (cada nivel de camión tiene el suyo).
function Models.truck(color)
	local m = newModel("Camion")
	local green = color or Color3.fromRGB(40, 130, 70)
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

---------------------------------------------------------------- tienda

-- Puesto de madera con toldo a rayas y un vendedor detrás del mostrador.
-- La base queda en y = 0 y el frente (mostrador) mira a -Z. El prompt "HablarTienda" está en el vendedor.
function Models.shop()
	local m = newModel("Tienda")
	local wood, woodDark = Color3.fromRGB(190, 140, 75), Color3.fromRGB(140, 95, 50)
	local blue, light = Color3.fromRGB(40, 165, 230), Color3.fromRGB(120, 210, 250)
	local WOOD = Enum.Material.WoodPlanks

	add(m, Vector3.new(14, 0.4, 10), CFrame.new(0, 0.2, 0), woodDark, WOOD) -- piso
	add(m, Vector3.new(12, 3.5, 2.5), CFrame.new(0, 2.15, -2.5), wood, WOOD) -- mostrador
	add(m, Vector3.new(12.6, 0.3, 3), CFrame.new(0, 4.05, -2.5), woodDark, Enum.Material.Wood)
	add(m, Vector3.new(14, 9, 0.6), CFrame.new(0, 4.9, 4.7), wood, WOOD) -- pared de atrás
	for _, x in { -6.6, 6.6 } do
		for _, z in { -4.6, 4.6 } do
			add(m, Vector3.new(0.8, 9.4, 0.8), CFrame.new(x, 4.9, z), woodDark, Enum.Material.Wood) -- postes
		end
	end

	-- Toldo a rayas, inclinado hacia adelante, con el borde de color.
	for i = 0, 7 do
		local x = -6.125 + i * 1.75
		local c = if i % 2 == 0 then blue else light
		add(m, Vector3.new(1.75, 0.3, 11), CFrame.new(x, 9.8, 0) * CFrame.Angles(math.rad(-12), 0, 0), c, Enum.Material.Fabric)
		add(m, Vector3.new(1.75, 0.9, 0.3), CFrame.new(x, 8.4, -5.5), c, Enum.Material.Fabric)
	end

	-- Cartel "TIENDA" arriba del toldo.
	local sign = add(m, Vector3.new(9, 2.4, 0.5), CFrame.new(0, 12.4, -3), woodDark, WOOD)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 30
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "TIENDA"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = gui
	gui.Parent = sign

	-- Estantes con mercadería en la pared de atrás.
	for _, y in { 4.5, 7 } do
		add(m, Vector3.new(12, 0.3, 1.2), CFrame.new(0, y, 3.9), woodDark, Enum.Material.Wood)
		for i = -2, 2 do
			local c = ({ Color3.fromRGB(220, 70, 60), Color3.fromRGB(240, 200, 40), Color3.fromRGB(60, 160, 80), Color3.fromRGB(60, 120, 220), Color3.fromRGB(230, 130, 40) })[i + 3]
			add(m, Vector3.new(1, 1, 0.8), CFrame.new(i * 2.3, y + 0.65, 3.9), c)
		end
	end

	-- Vendedor (hecho con piezas), mirando hacia el mostrador.
	local npc = newModel("Vendedor")
	local skin, shirt, pants = Color3.fromRGB(235, 190, 150), Color3.fromRGB(240, 240, 235), Color3.fromRGB(50, 60, 90)
	local z = 1.2
	for _, x in { -0.5, 0.5 } do
		add(npc, Vector3.new(0.95, 2, 1), CFrame.new(x, 1.4, z), pants)
	end
	local torso = add(npc, Vector3.new(2, 2, 1), CFrame.new(0, 3.4, z), shirt)
	torso.Name = "Torso"
	add(npc, Vector3.new(1.6, 1.7, 0.1), CFrame.new(0, 3.3, z - 0.55), Color3.fromRGB(40, 140, 70), Enum.Material.Fabric) -- delantal
	for _, x in { -1.5, 1.5 } do
		add(npc, Vector3.new(0.95, 2, 1), CFrame.new(x, 3.4, z), skin)
	end
	local head = add(npc, Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 5.05, z), skin)
	head.Name = "Head"
	local face = Instance.new("Decal")
	face.Face = Enum.NormalId.Front
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = head
	cyl(npc, 0.5, 1.4, Vector3.new(0, 5.9, z), Color3.fromRGB(40, 140, 70)) -- gorra
	add(npc, Vector3.new(1.2, 0.15, 0.7), CFrame.new(0, 5.7, z - 0.8), Color3.fromRGB(40, 140, 70)) -- visera

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(2.5, 0.6) -- en studs: se achica con la distancia
	bb.StudsOffset = Vector3.new(0, 1.6, 0)
	bb.MaxDistance = 40
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 1)
	name.BackgroundTransparency = 1
	name.Text = "Vendedor"
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.TextColor3 = Color3.fromRGB(255, 220, 90)
	name.TextStrokeTransparency = 0.2
	name.Parent = bb
	bb.Parent = head

	local pp = Instance.new("ProximityPrompt")
	pp.Name = "HablarTienda"
	pp.ActionText = "Hablar"
	pp.ObjectText = "Vendedor"
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 12
	pp.Parent = torso
	npc.Parent = m

	m.WorldPivot = CFrame.new()
	return m
end

return Models
