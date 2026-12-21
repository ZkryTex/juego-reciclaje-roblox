-- Plugin de Studio con botones para armar el mapa e importar modelos, sin usar la barra de comandos.
-- Se instala con:  rojo build plugin.project.json --plugin Reciclaje.rbxm
-- Usa siempre el código que Rojo sincroniza en el lugar (ServerStorage y ReplicatedStorage.Shared), así que
-- no hace falta reinstalarlo ni reiniciar Studio cuando cambia el mapa. Si Rojo no está, usa su copia propia.
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local toolbar = plugin:CreateToolbar("Reciclaje")

-- require() guarda en caché los módulos; clonarlos cada vez fuerza a leer el código actual.
local function freshModule(name)
	local live, shared = ServerStorage:FindFirstChild(name), ReplicatedStorage:FindFirstChild("Shared")
	if not (live and shared) then
		return require(script.Parent[name])
	end
	local tmp = Instance.new("Folder")
	live:Clone().Parent = tmp
	shared:Clone().Parent = tmp
	return require(tmp[name])
end

local function button(text, tooltip, action)
	local b = toolbar:CreateButton(text, tooltip, "")
	b.ClickableWhenViewportHidden = true
	b.Click:Connect(function()
		b:SetActive(false)
		local recording = ChangeHistoryService:TryBeginRecording(text)
		local ok, err = pcall(action)
		if recording then
			ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
		end
		if ok then
			print("Reciclaje:", text, "listo. Guardá el lugar (Ctrl+S).")
		else
			warn("Reciclaje:", text, "falló:", err)
		end
	end)
end

button("Armar mapa", "Arma Workspace.Mapa. Si ya hay uno, lo guarda como respaldo en ServerStorage.", function()
	local old = workspace:FindFirstChild("Mapa")
	if old then
		local prev = ServerStorage:FindFirstChild("Mapa_respaldo")
		if prev then
			prev:Destroy()
		end
		old.Name = "Mapa_respaldo"
		old.Parent = ServerStorage
	end
	freshModule("Mapa").build()
end)

button("Importar modelos", "Descarga los modelos de la Creator Store a ReplicatedStorage.Modelos.", function()
	freshModule("Importar")()
end)
