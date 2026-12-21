-- Importa modelos de la Creator Store a la carpeta ReplicatedStorage.Basura, como basura extra.
-- En Studio: botón "Importar modelos" del plugin Reciclaje. Después guardar el lugar (Ctrl+S).
-- Para sumar otros: agregá una línea con el nombre, el material (subcarpeta) y el ID del modelo.
-- También se pueden arrastrar modelos de la Caja de herramientas directo a la subcarpeta, sin esto.
local ASSETS = {
	{ name = "Botella de agua (modelo)", type = "Plastico", id = 3448954852 },
	{ name = "Bidón de leche (modelo)", type = "Plastico", id = 8610213070 },
	{ name = "Botella de vidrio (modelo)", type = "Vidrio", id = 2930531104 },
	{ name = "Frasco (modelo)", type = "Vidrio", id = 5223063422 },
	{ name = "Lata (modelo)", type = "Metal", id = 10464303635 },
	{ name = "Chatarra (modelo)", type = "Metal", id = 2797564831 },
	{ name = "Caja de cartón (modelo)", type = "Carton", id = 10015934874 },
	{ name = "Diario (modelo)", type = "Carton", id = 13773490307 },
}

return function()
	local Shared = script.Parent:FindFirstChild("Shared") or game.ReplicatedStorage.Shared -- en el plugin va al lado
	local Items = require(Shared.Items)
	local root = Items.folder(true)

	for _, a in ASSETS do
		local ok, loaded = pcall(game.GetObjects, game, "rbxassetid://" .. a.id)
		if not ok or not loaded[1] then
			warn("No se pudo cargar", a.name, a.id, loaded)
			continue
		end
		local model = Instance.new("Model")
		model.Name = a.name
		for _, inst in loaded do
			inst.Parent = model
		end
		for _, d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy() -- los modelos gratis pueden traer scripts maliciosos
			end
		end
		local sub = root:FindFirstChild(a.type)
		if not sub then
			warn("Falta la subcarpeta Basura." .. a.type)
			continue
		end
		local old = sub:FindFirstChild(a.name)
		if old then
			old:Destroy()
		end
		model.Parent = sub
		print("Importado:", a.name, "→", a.type)
	end
end
