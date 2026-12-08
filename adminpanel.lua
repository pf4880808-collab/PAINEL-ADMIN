-- Script único para rodar no SERVIDOR via loadstring
-- Ative ServerScriptService.LoadStringEnabled = true

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- ====== CRIA O REMOTEEVENT SE NÃO EXISTIR ======
local AdminPanelEvent = ReplicatedStorage:FindFirstChild("AdminPanelEvent")
if not AdminPanelEvent then
    AdminPanelEvent = Instance.new("RemoteEvent")
    AdminPanelEvent.Name = "AdminPanelEvent"
    AdminPanelEvent.Parent = ReplicatedStorage
end

-- ====== CRIA A PASTA DE TEMPLATES SE NÃO EXISTIR ======
if not ReplicatedStorage:FindFirstChild("SpawnTemplates") then
    local folder = Instance.new("Folder")
    folder.Name = "SpawnTemplates"
    folder.Parent = ReplicatedStorage
end

-- ====== PARTE DO SERVIDOR ======
local ADMIN_IDS = { [7263960879] = true }

local function destroyTreesInRadius(origem, raio)
    local count = 0
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and (obj.Name == "Tree" or obj:HasTag("Tree")) then
            if (obj:GetPivot().Position - origem).Magnitude <= raio then
                obj:Destroy()
                count += 1
            end
        end
    end
    return count
end

local function spawnItem(itemName, position)
    local folder = ReplicatedStorage:FindFirstChild("SpawnTemplates")
    if not folder then return nil, "Pasta SpawnTemplates não existe" end
    local template = folder:FindFirstChild(itemName)
    if not template then return nil, "Template não encontrado: " .. itemName end
    local novo = template:Clone()
    if novo:IsA("Model") then novo:PivotTo(CFrame.new(position))
    elseif novo:IsA("BasePart") then novo.Position = position end
    novo.Parent = workspace
    return novo
end

local function teleportar(p, destino)
    local char = p.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    hrp.CFrame = CFrame.new(destino)
    return true
end

local function toggleAtributo(p, atributo)
    local char = p.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if atributo == "Speed" then
        hum.WalkSpeed = (hum.WalkSpeed == 16) and 100 or 16
    elseif atributo == "Jump" then
        hum.JumpPower = (hum.JumpPower == 50) and 200 or 50
    end
end

AdminPanelEvent.OnServerEvent:Connect(function(player, action, arg1, arg2)
    if not ADMIN_IDS[player.UserId] then
        warn("[AdminPanel] Sem permissão: " .. player.Name)
        return
    end

    if action == "DestroyTreesRadius" then
        local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local count = destroyTreesInRadius(hrp.Position, tonumber(arg1) or 50)
        print(("[AdminPanel] %s destruiu %d árvores"):format(player.Name, count))

    elseif action == "SpawnItem" then
        if type(arg1) ~= "string" or typeof(arg2) ~= "Vector3" then return end
        local _, err = spawnItem(arg1, arg2)
        if err then warn("[AdminPanel] " .. err) end

    elseif action == "TeleportPlayer" then
        local target = Players:FindFirstChild(arg1)
        if target and typeof(arg2) == "Vector3" then teleportar(target, arg2) end

    elseif action == "KickPlayer" then
        local target = Players:FindFirstChild(arg1)
        if target then target:Kick("Removido por admin") end

    elseif action == "ToggleStats" then
        toggleAtributo(player, arg1)
    end
end)

-- ====== PARTE DO CLIENTE (injetada como LocalScript) ======
local UI_CODE = [==[
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game.Players.LocalPlayer
local AdminPanelEvent = ReplicatedStorage:WaitForChild("AdminPanelEvent")

local function getHRP()
    local char = player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local gui = Instance.new("ScreenGui")
gui.Name = "AdminPanel"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(320, 420)
frame.Position = UDim2.new(0, 20, 0.5, -210)
frame.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
frame.BorderSizePixel = 0
frame.Parent = gui

local uiList = Instance.new("UIListLayout")
uiList.Padding = UDim.new(0, 6)
uiList.Parent = frame

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 10)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.Parent = frame

local function makeLabel(text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, 22)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(180, 200, 255)
    l.Font = Enum.Font.GothamBold
    l.TextSize = 14
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = frame
end

local function makeButton(text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 32)
    b.BackgroundColor3 = Color3.fromRGB(45, 55, 75)
    b.TextColor3 = Color3.fromRGB(230, 230, 230)
    b.Font = Enum.Font.Gotham
    b.TextSize = 14
    b.Text = text
    b.Parent = frame
    b.MouseButton1Click:Connect(cb)
end

local function makeInput(ph)
    local t = Instance.new("TextBox")
    t.Size = UDim2.new(1, 0, 0, 28)
    t.BackgroundColor3 = Color3.fromRGB(15, 18, 25)
    t.TextColor3 = Color3.fromRGB(220, 220, 220)
    t.PlaceholderText = ph
    t.Font = Enum.Font.Gotham
    t.TextSize = 13
    t.ClearTextOnFocus = false
    t.Parent = frame
    return t
end

makeLabel("🌳 Árvores")
local raioInput = makeInput("Raio (padrão 50)")
makeButton("Destruir árvores no raio", function()
    AdminPanelEvent:FireServer("DestroyTreesRadius", tonumber(raioInput.Text) or 50)
end)

makeLabel("📦 Spawn de Item")
local itemInput = makeInput("Nome do template")
makeButton("Spawnar na minha frente", function()
    local hrp = getHRP()
    if not hrp or itemInput.Text == "" then return end
    AdminPanelEvent:FireServer("SpawnItem", itemInput.Text, hrp.Position + hrp.CFrame.LookVector * 6)
end)

makeLabel("👥 Jogadores")
local playerInput = makeInput("Nome do jogador")
makeButton("Teleportar para mim", function()
    local hrp = getHRP()
    if not hrp or playerInput.Text == "" then return end
    AdminPanelEvent:FireServer("TeleportPlayer", playerInput.Text, hrp.Position + hrp.CFrame.LookVector * 4)
end)
makeButton("Kickar jogador", function()
    if playerInput.Text == "" then return end
    AdminPanelEvent:FireServer("KickPlayer", playerInput.Text)
end)

makeLabel("⚡ Status")
makeButton("Toggle Velocidade (16 ↔ 100)", function()
    AdminPanelEvent:FireServer("ToggleStats", "Speed")
end)
makeButton("Toggle Pulo (50 ↔ 200)", function()
    AdminPanelEvent:FireServer("ToggleStats", "Jump")
end)
]==]

-- Injeta o LocalScript em cada admin que entrar
local function injetarUI(player)
    if not ADMIN_IDS[player.UserId] then return end

    local pg = player:WaitForChild("PlayerGui")

    -- Evita duplicar se já existir
    if pg:FindFirstChild("AdminPanelUI") then return end

    local ls = Instance.new("LocalScript")
    ls.Name = "AdminPanelUI"
    ls.Source = UI_CODE
    ls.Parent = pg
end

    -- LocalScript precisa estar no PlayerGui ou PlayerScripts do cliente
    -- Usamos uma abordagem via StarterPlayerScripts clonando pra cada admin
    local starterPlayer = game:GetService("StarterPlayer")
    local destino = player:WaitForChild("PlayerScripts")
    ls.Parent = destino
end

Players.PlayerAdded:Connect(function(p)
    -- Pequeno delay pra garantir que PlayerScripts exista
    task.wait(1)
    injetarUI(p)
end)

-- Jogadores já no jogo (ex: você no Studio)
for _, p in ipairs(Players:GetPlayers()) do
    task.spawn(function()
        task.wait(1)
        injetarUI(p)
    end)
end

print("[AdminPanel] Servidor carregado via loadstring")
