-- Materiales reciclables y los objetos de basura que aparecen en los lotes.
local Items = {
	Order = { "Plastico", "Vidrio", "Metal", "Carton" },

	Types = {
		Plastico = { label = "Plástico", price = 3, color = Color3.fromRGB(240, 200, 40), material = Enum.Material.SmoothPlastic },
		Vidrio = { label = "Vidrio", price = 4, color = Color3.fromRGB(60, 170, 90), material = Enum.Material.Glass },
		Metal = { label = "Metal", price = 6, color = Color3.fromRGB(150, 150, 165), material = Enum.Material.Metal },
		Carton = { label = "Cartón", price = 2, color = Color3.fromRGB(170, 120, 70), material = Enum.Material.SmoothPlastic },
	},

	-- asset: ID del modelo en la Creator Store (lo importa ServerStorage.Importar).
	Objects = {
		{ name = "Botella de plástico", type = "Plastico", size = Vector3.new(0.8, 1.8, 0.8), asset = 3448954852 },
		{ name = "Bidón", type = "Plastico", size = Vector3.new(1.6, 2, 1.2), asset = 8610213070 },
		{ name = "Botella de vidrio", type = "Vidrio", size = Vector3.new(0.7, 2, 0.7), asset = 2930531104 },
		{ name = "Frasco", type = "Vidrio", size = Vector3.new(1, 1.2, 1), asset = 5223063422 },
		{ name = "Lata", type = "Metal", size = Vector3.new(0.7, 1.2, 0.7), asset = 10464303635 },
		{ name = "Chatarra", type = "Metal", size = Vector3.new(2, 0.8, 1.4), asset = 2797564831 },
		{ name = "Caja de cartón", type = "Carton", size = Vector3.new(2, 1.6, 2), asset = 10015934874 },
		{ name = "Diario viejo", type = "Carton", size = Vector3.new(1.6, 0.4, 1.2), asset = 13773490307 },
	},
}

-- Crea el objeto visible: el modelo importado si existe, si no un bloque de color.
function Items.build(obj)
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild("Modelos")
	local template = folder and folder:FindFirstChild(obj.name)
	if template then
		return template:Clone()
	end
	local info = Items.Types[obj.type]
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = obj.size
	p.Color = info.color
	p.Material = info.material
	return p
end

-- Tamaño del objeto creado por build (Model o Part).
function Items.sizeOf(inst)
	return if inst:IsA("Model") then inst:GetExtentsSize() else inst.Size
end

return Items
