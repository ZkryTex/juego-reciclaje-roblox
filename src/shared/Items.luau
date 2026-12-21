-- Materiales reciclables y los objetos de basura que aparecen en los lotes.
local Models = require(script.Parent.Models)

local Items = {
	Order = { "Plastico", "Vidrio", "Metal", "Carton" },

	Types = {
		Plastico = { label = "Plástico", price = 3, color = Color3.fromRGB(240, 200, 40), material = Enum.Material.SmoothPlastic },
		Vidrio = { label = "Vidrio", price = 4, color = Color3.fromRGB(60, 170, 90), material = Enum.Material.Glass },
		Metal = { label = "Metal", price = 6, color = Color3.fromRGB(150, 150, 165), material = Enum.Material.Metal },
		Carton = { label = "Cartón", price = 2, color = Color3.fromRGB(170, 120, 70), material = Enum.Material.SmoothPlastic },
	},

	-- asset: ID del modelo en la Creator Store (lo importa ServerStorage.Importar).
	-- shape/color/cap/transparency: cómo se arma con piezas si no hay modelo importado (ver Models.luau).
	Objects = {
		{ name = "Botella de plástico", type = "Plastico", size = Vector3.new(0.8, 1.8, 0.8), asset = 3448954852,
			shape = "bottle", color = Color3.fromRGB(150, 200, 240), transparency = 0.35, cap = Color3.fromRGB(30, 90, 200) },
		{ name = "Bidón", type = "Plastico", size = Vector3.new(1.6, 2, 1.2), asset = 8610213070,
			shape = "jug", color = Color3.fromRGB(235, 235, 225), cap = Color3.fromRGB(220, 60, 50) },
		{ name = "Botella de vidrio", type = "Vidrio", size = Vector3.new(0.7, 2, 0.7), asset = 2930531104,
			shape = "bottle", color = Color3.fromRGB(40, 130, 60), transparency = 0.25 },
		{ name = "Frasco", type = "Vidrio", size = Vector3.new(1, 1.2, 1), asset = 5223063422,
			shape = "jar", color = Color3.fromRGB(200, 230, 230), transparency = 0.4, cap = Color3.fromRGB(200, 170, 60) },
		{ name = "Lata", type = "Metal", size = Vector3.new(0.7, 1.2, 0.7), asset = 10464303635,
			shape = "can", color = Color3.fromRGB(200, 40, 40) },
		{ name = "Chatarra", type = "Metal", size = Vector3.new(2, 0.8, 1.4), asset = 2797564831,
			shape = "scrap", color = Color3.fromRGB(125, 80, 55) },
		{ name = "Caja de cartón", type = "Carton", size = Vector3.new(2, 1.6, 2), asset = 10015934874,
			shape = "box", color = Color3.fromRGB(180, 135, 85) },
		{ name = "Diario viejo", type = "Carton", size = Vector3.new(1.6, 0.4, 1.2), asset = 13773490307,
			shape = "paper", color = Color3.fromRGB(215, 210, 195) },
	},
}

-- Crea el objeto visible: el modelo importado si existe, si no uno armado con piezas.
function Items.build(obj)
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild("Modelos")
	local template = folder and folder:FindFirstChild(obj.name)
	if template then
		return template:Clone()
	end
	return Models.trash(obj, Items.Types[obj.type].material)
end

-- Tamaño del objeto creado por build (Model o Part).
function Items.sizeOf(inst)
	return if inst:IsA("Model") then inst:GetExtentsSize() else inst.Size
end

return Items
