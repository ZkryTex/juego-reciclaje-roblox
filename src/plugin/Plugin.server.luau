-- Plugin de Studio con botones para armar el mapa e importar modelos, sin usar la barra de comandos.
-- Se instala con:  rojo build plugin.project.json --plugin Reciclaje.rbxm
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ServerStorage = game:GetService("ServerStorage")

local toolbar = plugin:CreateToolbar("Reciclaje")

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
	require(script.Parent.Mapa).build()
end)

button("Importar modelos", "Descarga los modelos de la Creator Store a ReplicatedStorage.Modelos.", function()
	require(script.Parent.Importar)()
end)
