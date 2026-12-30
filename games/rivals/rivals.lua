-- The lobby and match places can have different names and place IDs.
local RIVALS_GAME_ID = 6035872082
if game.GameId ~= RIVALS_GAME_ID then
    warn(("Aetheris Rivals: unexpected experience (GameId=%s, PlaceId=%s). Stopped.")
        :format(tostring(game.GameId), tostring(game.PlaceId)))
    return nil
end
print(("Aetheris Rivals: verified experience (GameId=%s, PlaceId=%s).")
    :format(tostring(game.GameId), tostring(game.PlaceId)))

local url = "https://raw.githubusercontent.com/zulquix/aetheris/c93346d835c25364461326c55c27c3c13b1efe92/Library.lua"

local function supportsExample(source)
    if type(source) ~= "string" then return false end
    for _, name in ipairs({ "BuildHome", "BuildProfiles", "SetNotifications", "SetSizePreset", "LoadAutoloadConfig", "AddTabGroup" }) do
        if not source:find(":" .. name .. "(", 1, true) then return false end
    end
    return source:find("function Window:syncStrip(", 1, true) ~= nil
end

local function loadLibrary()
    if script and script.Parent and script.Parent:FindFirstChild("Library") then
        return require(script.Parent.Library)
    end

    local games = script and script:FindFirstAncestor("games")
    local root = games and games.Parent
    if root and root:FindFirstChild("Library") then
        return require(root.Library)
    end

    local ok, source = pcall(function() return game:HttpGet(url) end)
    if not ok or not supportsExample(source) then
        ok, source = pcall(function() return readfile("Aetheris/Library.lua") end)
    end
    assert(ok and supportsExample(source),
        "Aetheris v1.2 required. Update Library.lua on GitHub or in the Aetheris folder.")
    return assert(loadstring(source, "Aetheris"))()
end

local Library = loadLibrary()

local Window = Library:CreateWindow({
    Title = "Aetheris",
    Tier = "Freemium", -- Use "Premium" for paid scripts. Display only.
    Version = "v1.2",
    Size = UDim2.fromOffset(760, 560),
    ToggleKey = Enum.KeyCode.RightShift,
    KeybindTray = true,
    GameName = "Rivals",
    SingletonId = "AetherisRivals",
    ConfigFolder = "Aetheris/RivalsConfigs",
})

local Tabs = {
    Home = Window:AddTab("Home", "house", "General"),
    Combat = Window:AddTabGroup("Combat", "shield", "General"),
    Visuals = Window:AddTabGroup("Visuals", "eye", "General"),
    Profiles = Window:AddTab("Profiles", "folder", "System"),
    Preferences = Window:AddTab("Preferences", "settings", "System"),
}

Tabs.Aimbot = Tabs.Combat:AddTab("Aimbot", "crosshair")
Tabs.SilentAim = Tabs.Combat:AddTab("Silent aim", "target")
Tabs.Triggerbot = Tabs.Combat:AddTab("Triggerbot", "zap")
Tabs.Player = Tabs.Visuals:AddTab("Player", "user")
Tabs.World = Tabs.Visuals:AddTab("World", "sun")
Tabs.Weapons = Tabs.Visuals:AddTab("Weapons", "crosshair")
Tabs.Visuals:SetFolded(true,true)

Tabs.Home:BuildHome()

local Aim = Tabs.Aimbot:AddLeftSection("Aim settings", "crosshair")

local assist = Aim:AddToggle("AimAssist", { Text = "Aim assist", Default = false })
local aimPart = Aim:AddDropdown("AimPart", {
    Text = "Aim part", Values = { "Head", "Torso", "HumanoidRootPart" }, Default = "Head",
    Tooltip = "Choose the body part to follow. Torso supports both R6 and R15 characters.",
})
local activation = Aim:AddKeybind("AimKey", {
    Text = "Aim mode", Default = Enum.UserInputType.MouseButton2,
    Mode = "Hold", ShowInTray = true, TrayText = "Aim assist",
    Tooltip = "Click the key to rebind. Use the arrow for Hold, Toggle or Always.",
})
local aimTeamCheck = Aim:AddToggle("AimTeamCheck", {
    Text = "Team check", Default = true,
    Tooltip = "Exclude teammates using the current RIVALS match team.",
})
local visibility = Aim:AddToggle("AimVisibility", {
    Text = "Visibility check", Default = true,
    Tooltip = "Only follow targets with a clear line of sight from the camera to the selected aim part.",
})
local fov = Aim:AddSlider("AimFOV", {
    Text = "Aim FOV", Min = 1, Max = 50, Default = 18, Suffix = "%",
    Tooltip = "Radius as a percentage of screen height. Lock releases outside the circle.",
})
local showFov = Aim:AddToggle("ShowAimFOV", { Text = "Show FOV circle", Default = true })
local smooth = Aim:AddSlider("LockSmoothness", {
    Text = "Smoothness", Min = 0, Max = 10, Default = 2,
    Tooltip = "Zero snaps instantly. Higher values ease in more slowly.",
})
local shake = Aim:AddToggle("AimShake", {
    Text = "Camera shake", Default = false, Tooltip = "Adds subtle motion while following a target.",
})

local Silent = Tabs.SilentAim:AddLeftSection("Silent aim", "target")
local silent = Silent:AddToggle("SilentAim", {
    Text = "Silent aim", Default = false,
    Tooltip = "Redirects shot aim without moving the camera. Uses the silent aim FOV and visibility settings below.",
})
local silentPart = Silent:AddDropdown("SilentAimPart", {
    Text = "Hit part", Values = { "Head", "Torso", "HumanoidRootPart" }, Default = "Head",
})

local silentTeamCheck = Silent:AddToggle("SilentAimTeamCheck", {
    Text = "Team check", Default = true,
    Tooltip = "Exclude teammates from silent aim using the current RIVALS match team.",
})
local silentVisibility = Silent:AddToggle("SilentAimVisibility", {
    Text = "Visibility check", Default = true,
    Tooltip = "Only redirect toward the selected hit part when it is visible from the camera.",
})
local silentFov = Silent:AddSlider("SilentAimFOV", {
    Text = "Silent aim FOV", Min = 1, Max = 50, Default = 18, Suffix = "%",
    Tooltip = "Independent targeting radius as a percentage of screen height. Shown by the blue circle.",
})
local showSilentFov = Silent:AddToggle("ShowSilentAimFOV", { Text = "Show FOV circle", Default = true })

local Trigger = Tabs.Triggerbot:AddLeftSection("Triggerbot", "zap")
local TriggerTiming = Tabs.Triggerbot:AddRightSection("Timing", "timer")
local trigger = Trigger:AddToggle("Triggerbot", { Text = "Triggerbot", Default = false })
local triggerActivation = Trigger:AddKeybind("TriggerKey", {
    Text = "Activation", Default = Enum.KeyCode.LeftAlt,
    Mode = "Hold", ShowInTray = true, TrayText = "Triggerbot",
    Tooltip = "Hold Left Alt by default. Use the arrow for Hold, Toggle or Always.",
})
local triggerTeamCheck = Trigger:AddToggle("TriggerTeamCheck", {
    Text = "Team check", Default = true,
})
local triggerVisibility = Trigger:AddToggle("TriggerVisibility", {
    Text = "Visibility check", Default = true,
    Tooltip = "Only trigger when the target is unobstructed.",
})
local triggerPart = Trigger:AddDropdown("TriggerHitPart", {
    Text = "Hit part", Values = { "Any", "Head", "Torso" }, Default = "Any",
})
local triggerRange = Trigger:AddSlider("TriggerRange", {
    Text = "Range", Min = 25, Max = 2000, Default = 1000, Suffix = " studs",
})
local triggerDelay = TriggerTiming:AddSlider("TriggerDelay", {
    Text = "Reaction delay", Min = 0, Max = 500, Default = 100, Suffix = " ms",
    Tooltip = "Time the crosshair must stay on the same target before firing.",
})
local triggerInterval = TriggerTiming:AddSlider("TriggerInterval", {
    Text = "Fire interval", Min = 50, Max = 1000, Default = 150, Suffix = " ms",
    Tooltip = "Minimum time between clicks while the crosshair remains on a target.",
})

local Crosshair = Tabs.Weapons:AddLeftSection("Crosshair", "target")

local show = Crosshair:AddToggle("ShowCrosshair", { Text = "Show crosshair", Default = true })
local style = Crosshair:AddDropdown("CrosshairStyle", {
    Text = "Style", Values = { "Dot", "Plus", "Circle", "Cross" }, Default = "Dot",
})
local color = Crosshair:AddColorPicker("CrosshairColor", { Text = "Color", Default = Color3.new(1,1,1) })
local size = Crosshair:AddSlider("CrosshairSize", { Text = "Size", Min = 2, Max = 40, Default = 6, Suffix = " px" })
local opacity = Crosshair:AddSlider("CrosshairOpacity", { Text = "Opacity", Min = 0, Max = 100, Default = 100, Suffix = "%" })
local outline = Crosshair:AddToggle("CrosshairOutline", { Text = "Outline", Default = true })

-- Use viewport coordinates independently of the menu's scaling and safe insets.
local reticle = Instance.new("ScreenGui")
reticle.Name = "AetherisRivalsCrosshair"
reticle.ResetOnSpawn = false
reticle.ScreenInsets = Enum.ScreenInsets.None
reticle.DisplayOrder = Window.gui.DisplayOrder - 1
reticle.Parent = Window.gui.Parent
reticle.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- Scale both axes from screen height so the circle stays round on wide screens.
local function radiusFraction(control)
    return control.Value / 100
end
local circle = Instance.new("Frame")
circle.Name = "AimFOV"
circle.BackgroundTransparency = 1
circle.AnchorPoint = Vector2.new(.5,.5)
circle.Position = UDim2.fromScale(.5,.5)
circle.SizeConstraint = Enum.SizeConstraint.RelativeYY
circle.Parent = reticle
local curve = Instance.new("UICorner")
curve.CornerRadius = UDim.new(.5,0)
curve.Parent = circle
local rim = Instance.new("UIStroke")
rim.Thickness = 1
rim.Transparency = .45
rim.Parent = circle
local silentCircle = circle:Clone()
silentCircle.Name = "SilentAimFOV"
silentCircle.Parent = reticle
local silentRim = silentCircle:FindFirstChildOfClass("UIStroke")
silentRim.Color = Color3.fromRGB(125,190,255)
local function drawFov()
    if Window.dead then return end
    local diameter = 2 * radiusFraction(fov)
    circle.Size = UDim2.fromScale(diameter,diameter)
    circle.Visible = assist.Value and showFov.Value
    rim.Color = color.Value
    local silentDiameter = 2 * radiusFraction(silentFov)
    silentCircle.Size = UDim2.fromScale(silentDiameter,silentDiameter)
    silentCircle.Visible = silent.Value and showSilentFov.Value
end
for _,control in ipairs({assist,silent,fov,showFov,silentFov,showSilentFov}) do
    control:OnChanged(drawFov)
end

local center = Instance.new("CanvasGroup")
center.BackgroundTransparency = 1
center.AnchorPoint = Vector2.new(.5,.5)
center.Size = UDim2.fromOffset(60,60)
center.Position = UDim2.fromScale(.5,.5)
center.Parent = reticle

local function drawCrosshair()
    if Window.dead then return end
    drawFov()
    center:ClearAllChildren()
    local alpha = opacity.Value / 100 * (color.Alpha or 1)
    center.Visible = show.Value and alpha > 0
    if not center.Visible then return end
    center.GroupTransparency = 1-alpha
    local d = size.Value
    local thickness = math.max(1, math.round(d / 9))
    local function part(x,y,width,height,round,ring)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(.5,.5)
        f.Position = UDim2.fromOffset(30+x,30+y)
        f.Size = UDim2.fromOffset(width,height)
        f.BackgroundColor3 = color.Value
        f.BackgroundTransparency = ring and 1 or 0
        f.ZIndex = 2
        f.BorderSizePixel = 0
        f.Parent = center
        if round then
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(.5,0)
            corner.Parent = f
        end
        if ring or (outline.Value and style.Value ~= "Plus") then
            local stroke = Instance.new("UIStroke")
            stroke.Color = ring and color.Value or Color3.new()
            stroke.Thickness = ring and thickness or 1
            stroke.Transparency = 0
            stroke.Parent = f
        end
        return f
    end
    if style.Value == "Dot" then
        part(0,0,d,d,true,false)
    elseif style.Value == "Circle" then
        if outline.Value then
            local border = part(0,0,d,d,true,true)
            border.ZIndex = 1
            border.UIStroke.Color = Color3.new()
            border.UIStroke.Thickness = thickness+2
        end
        part(0,0,d,d,true,true)
    elseif style.Value == "Plus" then
        if outline.Value then
            local h = part(0,0,d+2,thickness+2,false,false)
            local v = part(0,0,thickness+2,d+2,false,false)
            h.BackgroundColor3,v.BackgroundColor3 = Color3.new(),Color3.new()
            h.ZIndex,v.ZIndex = 1,1
        end
        part(0,0,d,thickness,false,false)
        part(0,0,thickness,d,false,false)
    else
        local arm = math.max(1,math.round(d/3))
        for _,sign in ipairs({-1,1}) do
            local shift = sign*(d-arm)/2
            part(shift,0,arm,thickness,false,false)
            part(0,shift,thickness,arm,false,false)
        end
    end
end
for _,control in ipairs({show,style,color,size,opacity,outline}) do
    control:OnChanged(drawCrosshair)
end
drawCrosshair()

local players = game:GetService("Players")
local me = players.LocalPlayer
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = true
local locked, lastCharacter, lastCamera
-- RIVALS rebuilds its scripted camera from CameraController.Rotation every frame.
-- Submit angular corrections through the same controller used by normal input.
local cameraController
do
    local controllers = me.PlayerScripts:FindFirstChild("Controllers")
    local module = controllers and controllers:FindFirstChild("CameraController")
    local ok, result = pcall(function()
        assert(module, "CameraController module not found")
        return require(module)
    end)
    if ok and type(result) == "table"
        and type(result.ApplyRotationDelta) == "function"
        and type(result.GetRotationCFrame) == "function" then
        cameraController = result
    else
        warn("Aetheris Rivals: camera controller unavailable; scripted-camera aim is disabled.", result)
    end
end

local function rotationDelta(current, goal)
    local pitch, yaw = current:ToOrientation()
    local goalPitch, goalYaw = goal:ToOrientation()
    -- Take the short path when yaw crosses -pi/pi.
    return Vector2.new(goalPitch-pitch, (goalYaw-yaw+math.pi)%(2*math.pi)-math.pi)
end

local function applyAim(camera, goal, alpha)
    if camera.CameraType == Enum.CameraType.Scriptable then
        local controller = cameraController
        if not controller or controller.IsFrozen then return false end
        local subject = controller._current_subject
        local state = controller.CameraState:GetPublicState()
        if not subject or not subject.IsLocalPlayer
            or (state ~= "FirstPerson" and state ~= "ThirdPerson"
                and state ~= "ThirdPersonMirrored" and state ~= "ThirdPersonUnlockedMouse") then
            return false
        end
        -- true means this delta is already in radians: ADS sensitivity and
        -- inverted mouse settings must not rescale or reverse the correction.
        controller:ApplyRotationDelta(rotationDelta(camera.CFrame,goal)*alpha, true)
        return true
    end
    -- The lobby uses Roblox's Custom camera instead of the RIVALS controller.
    if camera.CameraType == Enum.CameraType.Custom then
        camera.CFrame = camera.CFrame:Lerp(goal,alpha)
        return true
    end
    return false
end

local function resolveAimPart(character, selection)
    if not character then return end
    local part
    if selection == "Torso" then
        part = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    else
        part = character:FindFirstChild(selection)
    end
    if part and part:IsA("BasePart") then return part end
end

-- RIVALS keeps match teams in attributes even when Roblox Team is nil.
-- Read them on each selection so round changes never leave a stale team cache.
local function targetAllowed(other, checkTeam)
    if other == me then return false end
    local myEnvironment = me:GetAttribute("EnvironmentID")
    local otherEnvironment = other:GetAttribute("EnvironmentID")
    if myEnvironment ~= otherEnvironment then return false end
    if not checkTeam then return true end
    local myTeam = me:GetAttribute("TeamID")
    local otherTeam = other:GetAttribute("TeamID")
    if myTeam ~= nil or otherTeam ~= nil then
        -- Missing/empty data can occur during joins and round transitions.
        return myTeam ~= nil and otherTeam ~= nil and myTeam ~= "" and otherTeam ~= ""
            and myTeam ~= otherTeam
    end
    if me.Team and other.Team and not me.Neutral and not other.Neutral then
        return me.Team ~= other.Team
    end
    return false
end

local function candidate(camera, other, limit, selection, checkVisibility, checkTeam)
    if not targetAllowed(other,checkTeam) then return end
    local character = other.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local body = resolveAimPart(character,selection)
    if not humanoid or humanoid.Health <= 0 or not body or not body:IsA("BasePart") then return end
    local pos = body.Position
    local screen, visible = camera:WorldToViewportPoint(pos)
    if not visible or screen.Z <= 0 then return end
    local distance = (Vector2.new(screen.X,screen.Y) - camera.ViewportSize*.5).Magnitude
    if distance > limit then return end
    if checkVisibility then
        local origin = camera.CFrame.Position
        local hit = workspace:Raycast(origin,pos-origin,ray)
        if hit and not hit.Instance:IsDescendantOf(character) then return end
    end
    return pos,distance
end

local function findTarget(camera)
    local radius = camera.ViewportSize.Y * radiusFraction(fov)
    if locked and locked.Parent == players then
        local point = candidate(camera,locked,radius,aimPart.Value,visibility.Value,aimTeamCheck.Value)
        if point then return point end
    end
    locked = nil
    local best, limit = nil, radius
    for _,other in ipairs(players:GetPlayers()) do
        local point,distance = candidate(camera,other,limit,aimPart.Value,visibility.Value,aimTeamCheck.Value)
        if point then
            best,limit = point,distance
            locked = other
        end
    end
    return best
end

aimPart:OnChanged(function() locked = nil end)

local function blend(amount,dt)
    if amount <= 0 then return 1 end
    return 1-math.exp(-dt/(.45*(amount/10)^2))
end

local function lockActive()
    -- A zoom action can consume InputBegan before the menu sees the press.
    if activation.Mode == "Hold" and activation.Value == Enum.UserInputType.MouseButton2 then
        local held = input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        if held ~= activation.Active then activation:activate(held) end
    end
    return activation.Active
end

-- Override only this fighter's camera-data input. The original method still
-- performs its own raycast and builds the result; no camera or remotes are replaced.
local function installSilentAim(fighter, getScreenPoint)
    local inherited = fighter.GetCameraData
    local previous = rawget(fighter,"GetCameraData")
    if type(inherited) ~= "function" then return end
    local wrapper
    wrapper = function(self, ...)
        if self ~= fighter then return inherited(self,...) end
        local point = getScreenPoint()
        if not point then return inherited(self,...) end
        local proxy = setmetatable({
            GetMouseLocation = function() return point end,
        }, { __index = self, __newindex = self })
        return inherited(proxy,...)
    end
    fighter.GetCameraData = wrapper
    local removed = false
    return function()
        if removed then return end
        removed = true
        if rawget(fighter,"GetCameraData") == wrapper then
            fighter.GetCameraData = previous
        end
    end
end

local fighterController
do
    local controllers = me.PlayerScripts:FindFirstChild("Controllers")
    local module = controllers and controllers:FindFirstChild("FighterController")
    local ok, result = pcall(function()
        assert(module,"FighterController module not found")
        return require(module)
    end)
    if ok and type(result) == "table" then
        fighterController = result
    else
        warn("Aetheris Rivals: silent aim unavailable.",result)
    end
end

local function silentScreenPoint()
    local camera, character = workspace.CurrentCamera, me.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if Window.dead or Window.blurred or (Window.visible and not Window.minimized)
        or not silent.Value or Window.listening or input:GetFocusedTextBox()
        or not camera or not humanoid or humanoid.Health <= 0
        or (camera.CameraSubject and camera.CameraSubject:IsA("Humanoid") and camera.CameraSubject ~= humanoid)
        or (cameraController and cameraController.IsFrozen) then return end
    if camera.CameraType == Enum.CameraType.Scriptable then
        local subject = cameraController and cameraController._current_subject
        local state = cameraController and cameraController.CameraState:GetPublicState()
        if not subject or not subject.IsLocalPlayer
            or (state ~= "FirstPerson" and state ~= "ThirdPerson"
                and state ~= "ThirdPersonMirrored" and state ~= "ThirdPersonUnlockedMouse") then return end
    elseif camera.CameraType ~= Enum.CameraType.Custom then
        return
    end
    ray.FilterDescendantsInstances = {character,camera}
    local point, limit = nil, camera.ViewportSize.Y*radiusFraction(silentFov)
    for _,other in ipairs(players:GetPlayers()) do
        local position, distance = candidate(camera,other,limit,silentPart.Value,silentVisibility.Value,silentTeamCheck.Value)
        if position then point,limit = position,distance end
    end
    if not point then return end
    -- GetMouseLocation is in screen coordinates, while FOV uses viewport coordinates.
    local screen, visible = camera:WorldToScreenPoint(point)
    if visible and screen.Z > 0 then return Vector2.new(screen.X,screen.Y) end
end

local silentFighter, removeSilentAim
local function detachSilentAim()
    if removeSilentAim then removeSilentAim() end
    silentFighter,removeSilentAim = nil,nil
end
local function syncSilentAim()
    local fighter = silent.Value and fighterController and fighterController.LocalFighter or nil
    if fighter == silentFighter then return end
    detachSilentAim()
    if fighter and fighter.IsLocalPlayer then
        removeSilentAim = installSilentAim(fighter,silentScreenPoint)
        if removeSilentAim then
            silentFighter = fighter
        else
            silent:SetValue(false)
            Window:Notify("Silent aim unavailable","The current fighter has no supported camera-data method.",4)
        end
    end
end
silent:OnChanged(function(enabled)
    -- OnChanged replaces the existing callback; redraw here alongside activation.
    drawFov()
    if enabled and not fighterController then
        silent:SetValue(false)
        Window:Notify("Silent aim unavailable","FighterController could not be loaded. See output for details.",4)
        return
    end
    syncSilentAim()
end)

local function createTriggerTimer()
    local timer = { player = nil, character = nil, since = 0, nextClick = 0 }
    function timer:Reset(clearCooldown)
        self.player,self.character,self.since = nil,nil,0
        if clearCooldown then self.nextClick = 0 end
    end
    function timer:Ready(now, player, character, delay, interval)
        if not player or not character then self:Reset(false) return false end
        if self.player ~= player or self.character ~= character then
            self.player,self.character,self.since = player,character,now
        end
        if now-self.since < delay or now < self.nextClick then return false end
        self.nextClick = now+interval
        return true
    end
    return timer
end

local function triggerPartMatches(part, selection)
    if selection == "Any" then return true end
    local name = part.Name
    if selection == "Head" then return name == "Head" or name == "HitboxHead" end
    return name == "Torso" or name == "UpperTorso" or name == "LowerTorso"
        or name == "HumanoidRootPart" or name == "HitboxBody"
end

local triggerRay = RaycastParams.new()
triggerRay.FilterType = Enum.RaycastFilterType.Exclude
triggerRay.IgnoreWater = true
local triggerTargetRay = RaycastParams.new()
triggerTargetRay.FilterType = Enum.RaycastFilterType.Include
triggerTargetRay.IgnoreWater = true
local function findTriggerTarget(camera, character)
    local roster = players:GetPlayers()
    local params = triggerRay
    if triggerVisibility.Value then
        triggerRay.FilterDescendantsInstances = {character,camera}
    else
        -- With visibility disabled, test characters under the crosshair while
        -- ignoring world geometry. Team, health, range and part checks still apply.
        local characters = {}
        for _,other in ipairs(roster) do
            if other ~= me and other.Character then table.insert(characters,other.Character) end
        end
        if #characters == 0 then return end
        triggerTargetRay.FilterDescendantsInstances = characters
        params = triggerTargetRay
    end
    local center = camera.ViewportSize*.5
    local unitRay = camera:ViewportPointToRay(center.X,center.Y)
    local hit = workspace:Raycast(unitRay.Origin,unitRay.Direction*triggerRange.Value,params)
    if not hit or not triggerPartMatches(hit.Instance,triggerPart.Value) then return end
    for _,other in ipairs(roster) do
        local targetCharacter = other.Character
        if targetCharacter and hit.Instance:IsDescendantOf(targetCharacter)
            and targetAllowed(other,triggerTeamCheck.Value) then
            local humanoid = targetCharacter:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 then return other,targetCharacter end
        end
    end
end

local triggerTimer = createTriggerTimer()
local clickMouse = mouse1click
local function triggerActive()
    if triggerActivation.Mode == "Hold" then
        local key = triggerActivation.Value
        local held
        if key.EnumType == Enum.KeyCode and key ~= Enum.KeyCode.Unknown then
            held = input:IsKeyDown(key)
        elseif key == Enum.UserInputType.MouseButton1 or key == Enum.UserInputType.MouseButton2
            or key == Enum.UserInputType.MouseButton3 then
            held = input:IsMouseButtonPressed(key)
        end
        if held ~= nil and held ~= triggerActivation.Active then triggerActivation:activate(held) end
    end
    return triggerActivation.Active
end

local function updateTrigger(now)
    local camera,character = workspace.CurrentCamera,me.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if Window.dead or Window.blurred or (Window.visible and not Window.minimized)
        or not trigger.Value or Window.listening or input:GetFocusedTextBox()
        or not camera or not humanoid or humanoid.Health <= 0
        or input.MouseBehavior ~= Enum.MouseBehavior.LockCenter
        or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        or not triggerActive() then
        triggerTimer:Reset(false)
        return
    end
    local fighter = fighterController and fighterController.LocalFighter
    if not fighter or not fighter.IsLocalPlayer or not fighter.EquippedItem
        or not cameraController or cameraController.IsFrozen
        or cameraController._current_subject ~= fighter then
        triggerTimer:Reset(false)
        return
    end
    local state = cameraController.CameraState:GetPublicState()
    if state ~= "FirstPerson" and state ~= "ThirdPerson"
        and state ~= "ThirdPersonMirrored" and state ~= "ThirdPersonUnlockedMouse" then
        triggerTimer:Reset(false)
        return
    end
    local player,targetCharacter = findTriggerTarget(camera,character)
    if triggerTimer:Ready(now,player,targetCharacter,triggerDelay.Value/1000,triggerInterval.Value/1000) then
        local ok,err = pcall(clickMouse)
        if not ok then
            trigger:SetValue(false)
            warn("Aetheris Rivals: triggerbot input failed.",err)
            Window:Notify("Triggerbot disabled","The click could not be sent. See output for details.",4)
        end
    end
end
trigger:OnChanged(function(enabled)
    triggerTimer:Reset(true)
    if enabled and type(clickMouse) ~= "function" then
        trigger:SetValue(false)
        Window:Notify("Triggerbot unavailable","This runtime does not support simulated mouse clicks.",4)
    end
end)

local function updateAim(dt)
    updateTrigger(os.clock())
    syncSilentAim()
    local camera = workspace.CurrentCamera
    local character = me.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if Window.dead or Window.blurred or (Window.visible and not Window.minimized)
        or not assist.Value or Window.listening or input:GetFocusedTextBox() or not lockActive()
        or not camera or not humanoid or humanoid.Health <= 0 or (camera.CameraSubject and camera.CameraSubject:IsA("Humanoid") and camera.CameraSubject ~= humanoid) then
        locked = nil
        return
    end
    if lastCharacter ~= character or lastCamera ~= camera then
        if lastCharacter ~= character then locked = nil end
        lastCharacter,lastCamera = character,camera
        ray.FilterDescendantsInstances = {character,camera}
    end
    local target = findTarget(camera)
    if not target then return end
    local current = camera.CFrame
    local goal = CFrame.lookAt(current.Position,target)
    if shake.Value then
        local t = os.clock()*9
        goal = goal*CFrame.Angles(.003*math.noise(t,0),.003*math.noise(0,t),0)
    end
    if not applyAim(camera,goal,blend(smooth.Value,dt)) then locked = nil end
end
local step = "AetherisRivals_"..game:GetService("HttpService"):GenerateGUID(false)
-- Measure the completed camera, then update the persistent rotation for the next frame.
run:BindToRenderStep(step,Enum.RenderPriority.Last.Value,updateAim)
Window.gui.Destroying:Once(function()
    run:UnbindFromRenderStep(step)
    detachSilentAim()
    triggerTimer:Reset(true)
    reticle:Destroy()
    locked = nil
end)

local Menu = Tabs.Preferences:AddLeftSection("Menu", "layout-grid")

Menu:AddToggle("Notifications", {
    Text = "Notifications",
    Default = true,
    Callback = function(enabled)
        Window:SetNotifications(enabled)
    end,
})

Menu:AddDropdown("WindowSize", {
    Text = "Menu size",
    Values = { "Compact", "Default", "Large" },
    Default = "Default",
    Callback = function(size) Window:SetSizePreset(size) end,
})

Menu:AddKeybind("MinimizeKey", {
    Text = "Minimize menu",
    Default = Enum.KeyCode.F6,
    Mode = "Hold",
    Changed = function(active)
        if active then Window:Minimize() end
    end,
})

local Appearance = Tabs.Preferences:AddLeftSection("Appearance", "palette")

local Theme = Appearance:AddDropdown("Preset", {
    Text = "Theme",
    Values = { "Aetheris", "Silver", "Graphite", "Iris", "Rose", "Glacier" },
    Default = "Aetheris",
    Save = false,
})

local Accent = Appearance:AddColorPicker("Accent", {
    Text = "Accent color",
    Default = Window.Accent,
    Callback = function(color) Window:SetAccent(color) end,
})

Theme:OnChanged(function(name)
    Accent:SetValue(Color3.fromHex(Library.Themes[name]))
end)

local Overlays = Tabs.Preferences:AddRightSection("Overlays", "layers")

Overlays:AddToggle("Watermark", {
    Text = "Watermark",
    Default = true,
    Callback = function(enabled) Window:ShowWatermark(enabled) end,
})

Overlays:AddToggle("Overlay", {
    Text = "Keybind tray",
    Default = true,
    Callback = function(enabled) Window:ShowKeybinds(enabled) end,
})

local Background = Tabs.Preferences:AddRightSection("Background", "moon")

Background:AddToggle("Snow", {
    Text = "Snowflakes",
    Default = true,
    Callback = function(enabled) Window:SetSnow(enabled) end,
})

Background:AddSlider("Dim", {
    Text = "Darkness",
    Min = 5,
    Max = 98,
    Default = 72,
    Suffix = "%",
    Callback = function(value) Window:SetDim(value / 100) end,
})

local World = Tabs.World:AddLeftSection("World", "sun")
local Lighting = game:GetService("Lighting")
local originalShadows = Lighting.GlobalShadows

local Shadows = World:AddToggle("DisableShadows", {
    Text = "Disable shadows",
    Save = false,
    Keybind = { Mode = "Toggle", ShowInTray = true },
    Callback = function(disabled)
        if disabled then originalShadows = Lighting.GlobalShadows end
        Lighting.GlobalShadows = not disabled and originalShadows
    end,
})

Window.gui.Destroying:Once(function()
    if Shadows.Value then Lighting.GlobalShadows = originalShadows end
end)

local Session = Tabs.Preferences:AddLeftSection("Session", "user")

Session:AddButton({
    Text = "Unload Aetheris",
    Icon = "close",
    Confirm = true,
    ConfirmText = "Unload",
    Callback = function() Window:Unload() end,
})

Tabs.Profiles:BuildProfiles()
Window:LoadAutoloadConfig()
Window:Notify("RIVALS detected", "Aetheris is online. Welcome in.", 4)

return Window
