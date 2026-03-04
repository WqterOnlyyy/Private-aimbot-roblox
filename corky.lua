-- =============================================
-- RAYAN PONCHEL MENU by CORKY - V3 FIXED
-- =============================================

-- ==================== SERVICES ====================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- ==================== VARIABLES ====================
local silentAim = false
local aimlock = false
local aimlockTarget = nil
local stealthMode = false
local showFov = true
local teamCheck = true
local visibleCheck = true
local predictionEnabled = true
local espEnabled = false
local triggerbot = false
local fovValue = 150
local hitPart = "Head"
local predictionValue = 0.125
local aimlockSmoothness = 0.35
local triggerCooldownTime = 0.08
local lastTrigger = 0
local highlights = {}
local espCharConnections = {}

-- =============================================
-- FONCTIONS UTILITAIRES
-- =============================================
function isAlive(plr)
    if not plr then return false end
    local char = plr.Character
    if not char then return false end
    local hum = char:FindFirstChild("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if not char:FindFirstChild("HumanoidRootPart") then return false end
    return true
end

function isTargetVisible(target)
    if not visibleCheck then return true end
    local char = target.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local cam = workspace.CurrentCamera
    if not cam then return true end
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = {LocalPlayer.Character}
    params.FilterType = Enum.RaycastFilterType.Exclude
    local origin = cam.CFrame.Position
    local direction = (hrp.Position - origin)
    local result = workspace:Raycast(origin, direction, params)
    return result == nil or result.Instance:IsDescendantOf(char)
end

function getClosestPlayer()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local closest, bestDist = nil, fovValue
    local mousePos = UserInputService:GetMouseLocation()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        if not isAlive(plr) then continue end
        if teamCheck and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then continue end
        local char = plr.Character
        local part = char:FindFirstChild(hitPart) or char:FindFirstChild("HumanoidRootPart")
        if not part then continue end
        local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
        if not onScreen then continue end
        local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
        if distance < bestDist and isTargetVisible(plr) then
            bestDist = distance
            closest = plr
        end
    end
    return closest
end

function getPredictedPosition(player)
    local char = player.Character
    if not char then return nil end
    local part = char:FindFirstChild(hitPart) or char:FindFirstChild("HumanoidRootPart")
    if not part then return nil end
    local pos = part.Position
    if predictionEnabled then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            pos = pos + hrp.Velocity * predictionValue
        end
    end
    return pos
end

-- =============================================
-- ESP : créer / supprimer highlight sur un joueur
-- =============================================
function createHighlight(plr)
    -- Supprime l'ancien s'il existe
    removeHighlight(plr)
    local char = plr.Character
    if not char then return end
    if not char:FindFirstChild("HumanoidRootPart") then return end
    local hl = Instance.new("Highlight")
    hl.Adornee = char
    hl.FillColor = Color3.fromRGB(255, 0, 0)
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.5
    hl.OutlineTransparency = 0
    hl.Parent = char
    highlights[plr] = hl

    -- Quand le personnage respawn = nouveau Character → recréer le highlight
    if not espCharConnections[plr] then
        espCharConnections[plr] = plr.CharacterAdded:Connect(function(newChar)
            -- Petit délai pour que le Character se charge
            task.wait(0.5)
            if espEnabled and plr and plr.Parent then
                createHighlight(plr)
            end
        end)
    end
end

function removeHighlight(plr)
    if highlights[plr] then
        pcall(function() highlights[plr]:Destroy() end)
        highlights[plr] = nil
    end
end

function removeAllHighlights()
    for plr, hl in pairs(highlights) do
        pcall(function() hl:Destroy() end)
    end
    highlights = {}
    for plr, conn in pairs(espCharConnections) do
        pcall(function() conn:Disconnect() end)
    end
    espCharConnections = {}
end

function refreshAllESP()
    removeAllHighlights()
    if not espEnabled then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            createHighlight(plr)
        end
    end
end

-- ==================== ANTI-KICK STEALTH 2026 ====================
local mt = getrawmetatable(game)
local old_namecall = mt.__namecall
local old_index = mt.__index

setreadonly(mt, false)

mt.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if method then
        local lower = method:lower()
        if lower:find("kick") or method:find("0x") or method == "KickPlayer" then
            return nil
        end
    end
    local name = tostring(self)
    if name:find("Kick") or name:find("Ban") then
        return nil
    end
    return old_namecall(self, ...)
end)

mt.__index = newcclosure(function(self, key)
    if self == LocalPlayer and type(key) == "string" and key:lower() == "kick" then
        return function() end
    end
    return old_index(self, key)
end)

local old_fire
old_fire = hookfunction(Instance.new("RemoteEvent").FireServer, newcclosure(function(self, ...)
    local name = tostring(self):lower()
    if name:find("kick") or name:find("ban") or name:find("report") then
        return nil
    end
    return old_fire(self, ...)
end))

setreadonly(mt, true)

local VirtualUser = game:GetService("VirtualUser")
LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

pcall(function() LocalPlayer.Kick = function() end end)

print("[Corky] Anti-Kick 0x4 BYPASSED")

-- =============================================
-- FOV Circle
-- =============================================
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 2
fovCircle.NumSides = 100
fovCircle.Filled = false
fovCircle.Transparency = 0.8
fovCircle.Color = Color3.fromRGB(0, 255, 255)
fovCircle.Visible = false

-- =============================================
-- SILENT AIM : snap la caméra sur le crane quand on clic gauche
-- =============================================
Mouse.Button1Down:Connect(function()
    if not silentAim then return end
    local target = getClosestPlayer()
    if not target then return end
    local char = target.Character
    if not char then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    -- Toujours viser la Head en priorité, sinon HumanoidRootPart
    local headPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not headPart then return end
    local snapPos = headPart.Position
    if predictionEnabled then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then snapPos = snapPos + hrp.Velocity * predictionValue end
    end
    -- Snap instantané de la caméra vers le crane
    cam.CFrame = CFrame.new(cam.CFrame.Position, snapPos)
end)

-- =============================================
-- AIMLOCK : BindToRenderStep APRÈS la caméra Roblox
-- =============================================
RunService:BindToRenderStep("CorkyAimlock", Enum.RenderPriority.Camera.Value + 1, function()
    local cam = workspace.CurrentCamera
    if not cam then return end

    if not aimlock then
        aimlockTarget = nil
        return
    end

    -- Réévaluer la cible la plus proche à chaque frame
    -- (si la cible actuelle est morte ou derrière un mur, on change)
    local newTarget = getClosestPlayer() -- getClosestPlayer respecte déjà visibleCheck
    if newTarget then
        aimlockTarget = newTarget
    elseif aimlockTarget and not isAlive(aimlockTarget) then
        aimlockTarget = nil
    end

    if not aimlockTarget then return end

    local char = aimlockTarget.Character
    if not char then aimlockTarget = nil return end

    -- Viser la Head en priorité pour l'aimlock
    local aimPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not aimPart then aimlockTarget = nil return end

    local targetPos = aimPart.Position
    if predictionEnabled then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then targetPos = targetPos + hrp.Velocity * predictionValue end
    end

    local camPos = cam.CFrame.Position
    local targetCFrame = CFrame.new(camPos, targetPos)
    cam.CFrame = cam.CFrame:Lerp(targetCFrame, aimlockSmoothness)
end)

-- =============================================
-- BOUCLE PRINCIPALE : FOV Circle + ESP check + Triggerbot
-- =============================================
RunService.RenderStepped:Connect(function()
    local cam = workspace.CurrentCamera
    if not cam then return end

    -- FOV Circle
    local mousePos = UserInputService:GetMouseLocation()
    fovCircle.Position = mousePos
    fovCircle.Radius = fovValue
    fovCircle.Visible = showFov and not stealthMode and (silentAim or aimlock)

    -- ESP : team check update (activer/désactiver selon l'équipe)
    if espEnabled then
        for plr, hl in pairs(highlights) do
            if hl and hl.Parent then
                if teamCheck and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then
                    hl.Enabled = false
                else
                    hl.Enabled = true
                end
            end
        end
    end

    -- =============== TRIGGERBOT ===============
    if triggerbot and tick() - lastTrigger > triggerCooldownTime then
        local target = getClosestPlayer()
        if target then
            local pos = getPredictedPosition(target)
            if pos then
                local screenPos = cam:WorldToViewportPoint(pos)
                if screenPos.Z > 0 then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                    if dist < 50 then
                        -- Simule un vrai clic souris (marche sur tous les jeux)
                        mouse1click()
                        lastTrigger = tick()
                    end
                end
            end
        end
    end
end)

-- Nettoyage ESP quand un joueur part
Players.PlayerRemoving:Connect(function(plr)
    removeHighlight(plr)
    if espCharConnections[plr] then
        pcall(function() espCharConnections[plr]:Disconnect() end)
        espCharConnections[plr] = nil
    end
end)

-- Nouveau joueur → toujours enregistrer CharacterAdded, qu'ESP soit actif ou pas
-- (comme ça si ESP activé plus tard ça marche aussi)
Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        task.wait(0.5)
        if espEnabled and plr and plr.Parent then
            createHighlight(plr)
        end
    end)
end)

-- Pour les joueurs DÉJÀ présents quand le script tourne : enregistrer CharacterAdded
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LocalPlayer then
        plr.CharacterAdded:Connect(function()
            task.wait(0.5)
            if espEnabled and plr and plr.Parent then
                createHighlight(plr)
            end
        end)
    end
end

-- =============================================
-- HOTKEY MENU (E = toggle)
-- =============================================
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.E then
        local gui = game.CoreGui:FindFirstChild("Rayfield")
        if gui then gui.Enabled = not gui.Enabled end
    end
end)

-- =============================================
-- MENU UI (Rayfield)
-- =============================================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "WhyNoy Menu By Corky",
    LoadingTitle = "WhyNoy Menu",
    LoadingSubtitle = "Anti-Kick 0x4 + Aimlock + ESP + Trigger",
    ConfigurationSaving = { Enabled = true, FolderName = "CorkyPonchel", FileName = "ConfigV3" },
    KeySystem = true,
    KeySettings = {
        Title = "WhyNoy Menu Authentication",
        Subtitle = "Key System",
        Note = "Entre la clé",
        FileName = "WhyNoyKey",
        SaveKey = true,
        GrabKeyFromSite = false,
        Key = {"Rayanpochel92i94"}
    }
})

-- ==================== TAB: AIMBOT ====================
local AimbotTab = Window:CreateTab("Aimbot", 4483362458)

AimbotTab:CreateSection("Silent Aim (snap au clic)")
AimbotTab:CreateToggle({
    Name = "Silent Aim",
    CurrentValue = false,
    Callback = function(v)
        silentAim = v
        print("[Corky] Silent Aim:", v and "ON" or "OFF")
    end
})
AimbotTab:CreateToggle({
    Name = "Stealth Mode (cache le FOV)",
    CurrentValue = false,
    Callback = function(v) stealthMode = v end
})

AimbotTab:CreateSection("Aimlock (continu)")
AimbotTab:CreateToggle({
    Name = "Aimlock",
    CurrentValue = false,
    Callback = function(v)
        aimlock = v
        if not v then aimlockTarget = nil end
        print("[Corky] Aimlock:", v and "ON" or "OFF")
    end
})
AimbotTab:CreateSlider({
    Name = "Aimlock Smoothness",
    Range = {0.1, 1},
    Increment = 0.01,
    CurrentValue = 0.35,
    Callback = function(v) aimlockSmoothness = v end
})

AimbotTab:CreateSection("Triggerbot")
AimbotTab:CreateToggle({
    Name = "Triggerbot",
    CurrentValue = false,
    Callback = function(v)
        triggerbot = v
        print("[Corky] Triggerbot:", v and "ON" or "OFF")
    end
})
AimbotTab:CreateSlider({
    Name = "Triggerbot Cooldown",
    Range = {0.01, 0.5},
    Increment = 0.01,
    CurrentValue = 0.08,
    Callback = function(v) triggerCooldownTime = v end
})
AimbotTab:CreateSlider({
    Name = "Triggerbot Distance (px)",
    Range = {10, 150},
    Increment = 1,
    CurrentValue = 50,
    Callback = function(v)
        -- On stocke cette valeur dans une variable accessible
        _G.triggerDist = v
    end
})

AimbotTab:CreateSection("Réglages")
AimbotTab:CreateSlider({
    Name = "FOV",
    Range = {50, 500},
    Increment = 1,
    CurrentValue = 150,
    Callback = function(v) fovValue = v end
})
AimbotTab:CreateDropdown({
    Name = "Hit Part",
    Options = {"Head", "UpperTorso", "HumanoidRootPart"},
    CurrentOption = {"Head"},
    Callback = function(opt) hitPart = opt[1] end
})
AimbotTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = true,
    Callback = function(v) teamCheck = v end
})
AimbotTab:CreateToggle({
    Name = "Wall Check",
    CurrentValue = true,
    Callback = function(v) visibleCheck = v end
})
AimbotTab:CreateToggle({
    Name = "Prediction",
    CurrentValue = true,
    Callback = function(v) predictionEnabled = v end
})
AimbotTab:CreateSlider({
    Name = "Prediction Value",
    Range = {0, 0.5},
    Increment = 0.001,
    CurrentValue = 0.125,
    Callback = function(v) predictionValue = v end
})
AimbotTab:CreateToggle({
    Name = "Show FOV Circle",
    CurrentValue = true,
    Callback = function(v) showFov = v end
})

-- ==================== TAB: VISUALS ====================
local VisualsTab = Window:CreateTab("Visuals & ESP", 4483362458)

VisualsTab:CreateToggle({
    Name = "ESP (Highlight)",
    CurrentValue = false,
    Callback = function(v)
        espEnabled = v
        if v then
            refreshAllESP()
        else
            removeAllHighlights()
        end
        print("[Corky] ESP:", v and "ON" or "OFF")
    end
})
VisualsTab:CreateColorPicker({
    Name = "ESP Color",
    Color = Color3.fromRGB(255, 0, 0),
    Callback = function(c)
        for _, hl in pairs(highlights) do
            if hl then pcall(function() hl.FillColor = c end) end
        end
    end
})
VisualsTab:CreateColorPicker({
    Name = "FOV Circle Color",
    Color = Color3.fromRGB(0, 255, 255),
    Callback = function(c) fovCircle.Color = c end
})
VisualsTab:CreateSlider({
    Name = "FOV Thickness",
    Range = {1, 5},
    Increment = 1,
    CurrentValue = 2,
    Callback = function(v) fovCircle.Thickness = v end
})

Rayfield:LoadConfiguration()
print("[Corky] WhyNoy Menu chargé ! Appuie sur E pour toggle le menu")
