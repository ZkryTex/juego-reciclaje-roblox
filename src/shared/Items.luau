-- Materiales reciclables y la basura que aparece en los lotes.
--
-- La basura sale de la carpeta ReplicatedStorage.Basura, con una subcarpeta por material:
--     Basura/Plastico, Basura/Vidrio, Basura/Metal, Basura/Carton
-- Cada Model (o Part) adentro es un tipo de basura: su NOMBRE es el que ve el jugador y la SUBCARPETA
-- decide en qué contenedor va. Para agregar uno, se arrastra a la subcarpeta; para cambiarlo, se reemplaza.
-- Al aparecer se le borran los scripts, se ancla y se escala para que su lado más largo mida
-- el atributo "Tamano" (número, opcional; si no está, 2.5 studs).
-- Atributo "Valor" (número, opcional): lo que paga ese objeto; si no está, el precio de su material.
-- Además, cada objeto que aparece puede salir Raro o Épico (RARITIES): más grande, con partículas y paga más.
-- Si la carpeta no existe, se arma con los 40 ejemplos de DEFAULTS (10 por material).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = require(script.Parent.Models)

local DEFAULT_SIZE = 2.5

local Items = {
	Order = { "Plastico", "Vidrio", "Metal", "Carton" },

	Types = {
		Plastico = { label = "Plástico", price = 3, color = Color3.fromRGB(240, 200, 40), material = Enum.Material.SmoothPlastic },
		Vidrio = { label = "Vidrio", price = 4, color = Color3.fromRGB(60, 170, 90), material = Enum.Material.Glass },
		Metal = { label = "Metal", price = 6, color = Color3.fromRGB(150, 150, 165), material = Enum.Material.Metal },
		Carton = { label = "Cartón", price = 2, color = Color3.fromRGB(170, 120, 70), material = Enum.Material.SmoothPlastic },
	},
}

-- Rarezas: multiplicador del pago y del tamaño, y color de las partículas (las comunes no tienen).
-- La chance de cada una la pone el camión que trae la basura (TRUCKS[].weights, en el mismo orden).
Items.RARITIES = {
	{ name = "Común", mult = 1, scale = 1 },
	{ name = "Poco común", mult = 2, scale = 1.1, color = Color3.fromRGB(90, 220, 100) },
	{ name = "Rara", mult = 4, scale = 1.25, color = Color3.fromRGB(80, 170, 255) },
	{ name = "Épica", mult = 10, scale = 1.4, color = Color3.fromRGB(190, 90, 255) },
	{ name = "Legendaria", mult = 30, scale = 1.6, color = Color3.fromRGB(255, 200, 40) },
	{ name = "Mítica", mult = 100, scale = 1.8, color = Color3.fromRGB(255, 70, 90) },
	{ name = "Secreta", mult = 500, scale = 2, color = Color3.fromRGB(255, 255, 255), rainbow = true },
}

-- Camiones que se piden desde el poste del lote. price: costo del viaje. count: objetos que trae.
-- mult: multiplica el valor de todo lo que trae. weights: chance relativa de cada rareza (orden de RARITIES).
-- Los precios están pensados para que cada viaje deje más o menos 2.5 veces lo que cuesta.
Items.TRUCKS = {
	{ name = "Carretilla del barrio", price = 0, count = 10, mult = 1, color = Color3.fromRGB(150, 150, 150), weights = { 80, 18, 2, 0, 0, 0, 0 } },
	{ name = "Camioneta", price = 100, count = 15, mult = 3, color = Color3.fromRGB(70, 140, 220), weights = { 70, 22, 6, 2, 0, 0, 0 } },
	{ name = "Camión municipal", price = 600, count = 20, mult = 10, color = Color3.fromRGB(40, 130, 70), weights = { 60, 25, 10, 4, 1, 0, 0 } },
	{ name = "Volquete", price = 5000, count = 25, mult = 40, color = Color3.fromRGB(230, 150, 30), weights = { 50, 27, 13, 7, 2.5, 0.5, 0 } },
	{ name = "Camión industrial", price = 40000, count = 30, mult = 150, color = Color3.fromRGB(200, 60, 50), weights = { 40, 28, 16, 10, 4, 1.8, 0.2 } },
	{ name = "Camión del puerto", price = 400000, count = 35, mult = 600, color = Color3.fromRGB(30, 60, 120), weights = { 30, 28, 20, 12, 6, 3, 1 } },
	{ name = "Camión blindado", price = 3000000, count = 40, mult = 2500, color = Color3.fromRGB(60, 65, 70), weights = { 20, 25, 22, 16, 10, 5, 2 } },
	{ name = "Camión dorado", price = 20000000, count = 50, mult = 10000, color = Color3.fromRGB(255, 200, 40), weights = { 10, 20, 25, 20, 14, 8, 3 } },
}

-- Elige una rareza al azar con las chances de un camión. Devuelve su índice en RARITIES.
function Items.rollRarity(weights)
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll = math.random() * total
	for i, w in weights do
		roll -= w
		if roll < 0 then
			return i
		end
	end
	return 1
end

-- Lo que paga un objeto de esta entrada con esta rareza, traído por un camión con este multiplicador.
function Items.value(entry, rarity, truckMult)
	local base = entry.template:GetAttribute("Valor") or Items.Types[entry.type].price
	return math.floor(base * Items.RARITIES[rarity or 1].mult * (truckMult or 1))
end

-- Número abreviado: 1500 -> "1.5K", 2300000 -> "2.3M".
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Items.fmt(n)
	local i = 1
	while math.abs(n) >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	return (("%.1f"):format(math.floor(n * 10) / 10):gsub("%.0$", "")) .. SUFFIXES[i]
end
assert(Items.fmt(950) == "950" and Items.fmt(1500) == "1.5K" and Items.fmt(2000000) == "2M" and Items.fmt(999999) == "999.9K", "Items.fmt")

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local V = Vector3.new

-- Ejemplos armados con piezas (forma en Models.luau). Solo se usan para crear la carpeta la primera vez.
local DEFAULTS = {
	Plastico = {
		{ name = "Botella de agua", shape = "bottle", size = V(0.8, 2, 0.8), color = rgb(150, 200, 240), transparency = 0.35, cap = rgb(30, 90, 200) },
		{ name = "Botella de gaseosa", shape = "bottle", size = V(1, 2.4, 1), color = rgb(60, 160, 80), transparency = 0.3, cap = rgb(220, 50, 50) },
		{ name = "Bidón", shape = "jug", size = V(1.6, 2, 1.2), color = rgb(235, 235, 225), cap = rgb(220, 60, 50) },
		{ name = "Balde roto", shape = "bucket", size = V(1.8, 1.6, 1.8), color = rgb(210, 50, 50) },
		{ name = "Vaso descartable", shape = "cup", size = V(0.9, 1.2, 0.9), color = rgb(245, 245, 245) },
		{ name = "Envase de yogur", shape = "cup", size = V(0.8, 1, 0.8), color = rgb(240, 170, 190), cap = rgb(200, 200, 210) },
		{ name = "Frasco de shampoo", shape = "bottle", size = V(0.9, 1.8, 0.9), color = rgb(150, 90, 190), cap = rgb(245, 245, 245) },
		{ name = "Bolsa plástica", shape = "bag", size = V(1.6, 1, 1.4), color = rgb(245, 245, 240), transparency = 0.2 },
		{ name = "Bandeja de plástico", shape = "flat", size = V(2, 0.3, 1.4), color = rgb(40, 40, 45) },
		{ name = "Pelota pinchada", shape = "ball", size = V(1.4, 1.1, 1.4), color = rgb(250, 210, 40), cap = rgb(40, 120, 220) },
	},
	Vidrio = {
		{ name = "Botella verde", shape = "bottle", size = V(0.7, 2, 0.7), color = rgb(40, 130, 60), transparency = 0.25 },
		{ name = "Botella de cerveza", shape = "bottle", size = V(0.7, 1.8, 0.7), color = rgb(120, 70, 30), transparency = 0.2 },
		{ name = "Botella de vino", shape = "bottle", size = V(0.8, 2.6, 0.8), color = rgb(30, 70, 40), transparency = 0.15 },
		{ name = "Frasco", shape = "jar", size = V(1, 1.2, 1), color = rgb(200, 230, 230), transparency = 0.4, cap = rgb(200, 170, 60) },
		{ name = "Frasco de mermelada", shape = "jar", size = V(0.9, 1, 0.9), color = rgb(200, 70, 90), transparency = 0.25, cap = rgb(230, 230, 230) },
		{ name = "Vaso de vidrio", shape = "cup", size = V(0.8, 1.1, 0.8), color = rgb(210, 235, 240), transparency = 0.5 },
		{ name = "Florero", shape = "bottle", size = V(1.2, 2, 1.2), color = rgb(60, 110, 200), transparency = 0.3 },
		{ name = "Frasco de perfume", shape = "jar", size = V(0.7, 0.9, 0.7), color = rgb(240, 150, 200), transparency = 0.3, cap = rgb(210, 180, 70) },
		{ name = "Vidrio roto", shape = "shards", size = V(1.6, 0.6, 1.4), color = rgb(190, 225, 230), transparency = 0.4 },
		{ name = "Botella de leche", shape = "bottle", size = V(0.9, 2.1, 0.9), color = rgb(240, 240, 240), transparency = 0.2, cap = rgb(40, 100, 200) },
	},
	Metal = {
		{ name = "Lata de gaseosa", shape = "can", size = V(0.7, 1.2, 0.7), color = rgb(200, 40, 40) },
		{ name = "Lata de energizante", shape = "can", size = V(0.6, 1.4, 0.6), color = rgb(40, 90, 200) },
		{ name = "Lata de conserva", shape = "can", size = V(0.9, 1.1, 0.9), color = rgb(190, 190, 195) },
		{ name = "Lata de pintura", shape = "bucket", size = V(1.3, 1.4, 1.3), color = rgb(200, 200, 205), cap = rgb(60, 140, 220) },
		{ name = "Olla vieja", shape = "bucket", size = V(1.8, 1.2, 1.8), color = rgb(120, 120, 125) },
		{ name = "Sartén", shape = "pan", size = V(2.4, 0.3, 1.4), color = rgb(45, 45, 50) },
		{ name = "Caño oxidado", shape = "pipe", size = V(3, 0.5, 0.5), color = rgb(130, 80, 50), mat = "CorrodedMetal" },
		{ name = "Chapa", shape = "flat", size = V(2.2, 0.2, 1.6), color = rgb(140, 145, 150), mat = "CorrodedMetal" },
		{ name = "Chatarra", shape = "scrap", size = V(2, 0.8, 1.4), color = rgb(125, 80, 55) },
		{ name = "Aerosol", shape = "can", size = V(0.6, 1.6, 0.6), color = rgb(240, 130, 30) },
	},
	Carton = {
		{ name = "Caja chica", shape = "box", size = V(1.4, 1.2, 1.4), color = rgb(180, 135, 85) },
		{ name = "Caja grande", shape = "box", size = V(2.4, 2, 2.4), color = rgb(170, 125, 75) },
		{ name = "Caja de pizza", shape = "flat", size = V(2.2, 0.35, 2.2), color = rgb(200, 160, 110), mat = "Cardboard" },
		{ name = "Diario viejo", shape = "paper", size = V(1.6, 0.4, 1.2), color = rgb(215, 210, 195) },
		{ name = "Revista", shape = "paper", size = V(1.2, 0.3, 1), color = rgb(230, 120, 150) },
		{ name = "Maple de huevos", shape = "eggs", size = V(1.8, 0.5, 1.2), color = rgb(200, 190, 170), mat = "Cardboard" },
		{ name = "Tubo de cartón", shape = "pipe", size = V(2, 0.5, 0.5), color = rgb(175, 130, 80), mat = "Cardboard" },
		{ name = "Bolsa de papel", shape = "box", size = V(1.2, 1.6, 0.8), color = rgb(205, 165, 115) },
		{ name = "Caja de cereal", shape = "box", size = V(1.4, 2, 0.5), color = rgb(230, 180, 40) },
		{ name = "Cartón aplastado", shape = "flat", size = V(2.4, 0.15, 1.8), color = rgb(170, 125, 75), mat = "Cardboard" },
	},
}

-- Devuelve la carpeta Basura. Con create = true, si no existe la arma con los ejemplos.
function Items.folder(create)
	local root = ReplicatedStorage:FindFirstChild("Basura")
	if root or not create then
		return root
	end
	root = Instance.new("Folder")
	root.Name = "Basura"
	for _, key in Items.Order do
		local sub = Instance.new("Folder")
		sub.Name = key
		for _, def in DEFAULTS[key] do
			local m = Models.trash(def, Items.Types[key].material)
			m:SetAttribute("Tamano", math.max(def.size.X, def.size.Y, def.size.Z))
			m.Parent = sub
		end
		sub.Parent = root
	end
	root.Parent = ReplicatedStorage
	return root
end

-- Lista de toda la basura disponible: { name, type, template }.
function Items.list()
	local out = {}
	local root = Items.folder(false)
	for _, key in Items.Order do
		local sub = root and root:FindFirstChild(key)
		for _, t in if sub then sub:GetChildren() else {} do
			if t:IsA("BasePart") or (t:IsA("Model") and t:FindFirstChildWhichIsA("BasePart", true)) then
				table.insert(out, { name = t.Name, type = key, template = t })
			end
		end
	end
	return out
end

function Items.find(typeKey, name)
	local root = Items.folder(false)
	local sub = root and root:FindFirstChild(typeKey)
	local t = sub and sub:FindFirstChild(name)
	return t and { name = name, type = typeKey, template = t }
end

-- Crea una copia lista para usar: sin scripts, anclada, sin colisión y del tamaño indicado.
-- Con rarity > 1 sale más grande y con partículas (y luz si es épica).
function Items.build(entry, rarity)
	local copy = entry.template:Clone()
	local m = copy
	if copy:IsA("BasePart") then
		m = Instance.new("Model")
		copy.Parent = m
	end
	m.Name = entry.name
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy() -- los modelos de la Creator Store pueden traer scripts maliciosos
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	local cf, size = m:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z)
	local r = Items.RARITIES[rarity or 1]
	local target = (entry.template:GetAttribute("Tamano") or DEFAULT_SIZE) * r.scale
	if longest > 0 and math.abs(longest - target) > 0.01 then
		m:ScaleTo(m:GetScale() * target / longest)
		cf = m:GetBoundingBox()
	end
	m.WorldPivot = cf

	if r.color then
		local center = Instance.new("Part")
		center.Name = "Brillo"
		center.Size = Vector3.one * 0.2
		center.Transparency = 1
		center.Anchored, center.CanCollide, center.CanQuery = true, false, false
		center.CFrame = cf
		local fx = Instance.new("ParticleEmitter")
		fx.Color = if r.rainbow
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 60)),
				ColorSequenceKeypoint.new(0.66, Color3.fromRGB(60, 200, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 80, 255)),
			})
			else ColorSequence.new(r.color)
		fx.LightEmission = 1
		fx.Size = NumberSequence.new(0.4, 0)
		fx.Lifetime = NumberRange.new(0.8, 1.4)
		fx.Rate = 3 * (rarity or 1)
		fx.Speed = NumberRange.new(1, 2.5)
		fx.SpreadAngle = Vector2.new(180, 180)
		fx.Parent = center
		if r.mult >= 30 then -- de Legendaria para arriba también brilla
			local light = Instance.new("PointLight")
			light.Color = r.color
			light.Range = 8
			light.Brightness = 2
			light.Parent = center
		end
		center.Parent = m
	end
	return m
end

-- Tamaño del objeto creado por build.
function Items.sizeOf(m)
	return m:GetExtentsSize()
end

return Items
