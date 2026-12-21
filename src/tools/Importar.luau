-- Importa los modelos de la Creator Store a ReplicatedStorage.Modelos.
-- En Studio: botón "Importar modelos" del plugin Reciclaje (o en la barra de comandos: require(game.ServerStorage.Importar)())
-- Después guardar el lugar: los modelos quedan en el archivo, Rojo no los toca.
return function()
	local Shared = script.Parent:FindFirstChild("Shared") or game.ReplicatedStorage.Shared -- en el plugin va al lado
	local Items = require(Shared.Items)
	local folder = game.ReplicatedStorage:FindFirstChild("Modelos") or Instance.new("Folder")
	folder.Name = "Modelos"
	folder.Parent = game.ReplicatedStorage

	for _, obj in Items.Objects do
		local ok, loaded = pcall(game.GetObjects, game, "rbxassetid://" .. obj.asset)
		if not ok or not loaded[1] then
			warn("No se pudo cargar", obj.name, obj.asset, loaded)
			continue
		end
		local old = folder:FindFirstChild(obj.name)
		if old then
			old:Destroy()
		end

		local model = Instance.new("Model")
		model.Name = obj.name
		for _, inst in loaded do
			inst.Parent = model
		end
		for _, d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy() -- los modelos gratis pueden traer scripts maliciosos
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		if not model:FindFirstChildWhichIsA("BasePart", true) then
			warn("El modelo no tiene piezas visibles", obj.name, obj.asset)
			model:Destroy()
			continue
		end

		-- Escalar para que su lado más largo coincida con el tamaño pensado en Items.
		local _, size = model:GetBoundingBox()
		local target = math.max(obj.size.X, obj.size.Y, obj.size.Z)
		model:ScaleTo(target / math.max(size.X, size.Y, size.Z))
		model.WorldPivot = model:GetBoundingBox()
		model.Parent = folder
		print("Importado:", obj.name)
	end
end
