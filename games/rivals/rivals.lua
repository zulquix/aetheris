-- The lobby and match places can have different names and place IDs.
local RIVALS_GAME_ID = 6035872082
if game.GameId ~= RIVALS_GAME_ID then
    warn(("Aetheris Rivals: unexpected experience (GameId=%s, PlaceId=%s). Stopped.")
        :format(tostring(game.GameId), tostring(game.PlaceId)))
    return nil
end
print(("Aetheris Rivals: verified experience (GameId=%s, PlaceId=%s).")
    :format(tostring(game.GameId), tostring(game.PlaceId)))

local url = "https://raw.githubusercontent.com/zulquix/aetheris/ff723012befc128cda0636b729b6318a2a0592a3/Library.lua"

local function supportsExample(source)
    if type(source) ~= "string" then return false end
    for _, name in ipairs({ "BuildHome", "BuildProfiles", "SetNotifications", "SetSizePreset", "LoadAutoloadConfig", "AddTabGroup", "AttachPanel", "CreateIcon" }) do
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
Tabs.Ragebot = Tabs.Combat:AddTab("Ragebot", "target")
Tabs.RagePlayer = Tabs.Combat:AddTab("Player", "user")
Tabs.Player = Tabs.Visuals:AddTab("Player", "user")
Tabs.World = Tabs.Visuals:AddTab("World", "sun")
Tabs.Weapons = Tabs.Visuals:AddTab("Weapons", "crosshair")
Tabs.Visuals:SetFolded(true,true)

do
    local home = Tabs.Home:BuildHome()
    local antiAFK = home.Session:AddToggle("AntiAFK", {
        Text = "Anti-AFK", Default = true,
    })
    local localPlayer = game:GetService("Players").LocalPlayer
    local virtualUser = game:GetService("VirtualUser")
    Window:watch(localPlayer.Idled, function()
        if Window.dead or not antiAFK.Value then return end
        local ok = pcall(function()
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.zero)
        end)
        if not ok then
            antiAFK:SetValue(false)
            Window:Notify("Anti-AFK", "Anti-AFK is unavailable in this runtime.")
        end
    end)
end

local espOptions = {}
do
    local PlayerESP = Tabs.Player:AddLeftSection("Player ESP", "user")
    espOptions.Enabled = PlayerESP:AddToggle("PlayerESP", { Text = "Enable ESP", Default = false })
    espOptions.TeamCheck = PlayerESP:AddToggle("ESPTeamCheck", { Text = "Team check", Default = true })
    espOptions.Box = PlayerESP:AddToggle("ESPBox", { Text = "Box", Default = true })
    espOptions.BoxStyle = PlayerESP:AddDropdown("ESPBoxStyle", { Text = "Box style", Values = { "Corners", "Outline" }, Default = "Corners" })
    espOptions.Fill = PlayerESP:AddToggle("ESPBoxFill", { Text = "Box fill", Default = false })
    espOptions.HealthBar = PlayerESP:AddToggle("ESPHealthBar", { Text = "Health bar", Default = true })
    espOptions.HealthText = PlayerESP:AddToggle("ESPHealthText", { Text = "Health text", Default = true })
    espOptions.Name = PlayerESP:AddToggle("ESPName", { Text = "Name", Default = true })
    espOptions.Weapon = PlayerESP:AddToggle("ESPWeapon", { Text = "Weapon", Default = true })
    espOptions.Distance = PlayerESP:AddToggle("ESPDistance", { Text = "Distance", Default = true })
    local Extras = Tabs.Player:AddRightSection("ESP extras", "layers")
    espOptions.Tracers = Extras:AddToggle("ESPTracers", { Text = "Tracers", Default = false })
    espOptions.Chams = Extras:AddToggle("ESPChams", { Text = "Chams", Default = false })
    espOptions.Arrows = Extras:AddToggle("ESPOffscreenArrows", { Text = "Offscreen arrows", Default = false })
    local Appearance = Tabs.Player:AddRightSection("Appearance", "palette")
    espOptions.Color = Appearance:AddColorPicker("ESPColor", { Text = "ESP color", Default = Color3.new(1,1,1) })
    espOptions.FillOpacity = Appearance:AddSlider("ESPFillOpacity", {
        Text = "Box fill opacity", Min = 0, Max = 70, Default = 7, Suffix = "%",
    })
    espOptions.ChamsOpacity = Appearance:AddSlider("ESPChamsOpacity", {
        Text = "Chams fill opacity", Min = 0, Max = 100, Default = 25, Suffix = "%",
    })
    espOptions.Range = Appearance:AddSlider("ESPRange", {
        Text = "Max distance", Min = 100, Max = 5000, Default = 2500, Suffix = " studs",
    })
end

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
    Text = "Reaction delay", Min = 0, Max = 500, Default = 0, Suffix = " ms",
    Tooltip = "Time the crosshair must stay on the same target before firing.",
})
local triggerInterval = TriggerTiming:AddSlider("TriggerInterval", {
    Text = "Fire interval", Min = 50, Max = 1000, Default = 50, Suffix = " ms",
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

local function createRagePlayer(window,tabs)
    local runtime={alive=true,events={},patches={},entityPatches={},alerts={},seen={},checks={},pendingChecks={},queueBusy=false,nextQueue=0,ownedQueue=nil,smokeParts=setmetatable({},{__mode="k"})}
    local function nativeCall(fn,...)
        local identity=type(getthreadidentity)=="function" and getthreadidentity() or nil
        local result=table.pack(pcall(fn,...))
        if identity and type(setthreadidentity)=="function" then setthreadidentity(identity) end
        if not result[1] then error(result[2],0) end
        return table.unpack(result,2,result.n)
    end
    local c={}
    runtime.controls=c
    local rs=game:GetService("ReplicatedStorage")
    local ps=me.PlayerScripts
    local function loadModule(instance)
        if not instance then return end
        local ok,value=pcall(require,instance)
        if ok then return value end
    end
    local controllers=ps:FindFirstChild("Controllers")
    local modules=ps:FindFirstChild("Modules")
    local function controller(name) return loadModule(controllers and controllers:FindFirstChild(name)) end
    local mechanics=controller("MechanicsController")
    local device=controller("ControlsController")
    local matchmaking=controller("MatchmakingController")
    local duelLibrary=loadModule(rs.Modules:FindFirstChild("DuelLibrary"))
    local constants=loadModule(rs.Modules:FindFirstChild("CONSTANTS")) or {}
    local smokeClass=loadModule(modules and modules:FindFirstChild("SmokeCloud"))
    local fighterModule=modules and modules:FindFirstChild("ClientReplicatedClasses")
    fighterModule=fighterModule and fighterModule:FindFirstChild("ClientFighter")
    local interfaceModule=fighterModule and fighterModule:FindFirstChild("FighterInterface")
    local flashClass=loadModule(interfaceModule and interfaceModule:FindFirstChild("Flashed"))
    local playerPage=tabs.RagePlayer
    local movement=playerPage:AddLeftSection("Movement","activity")
    c.ForceSprint=movement:AddToggle("RageForceSprint",{Text="Force sprint",Default=false})
    c.Walkspeed=movement:AddToggle("RageWalkspeed",{Text="Walkspeed modifier",Default=false})
    c.WalkspeedValue=movement:AddSlider("RageWalkspeedValue",{Text="Walkspeed",Min=1,Max=150,Default=32,Suffix=" studs/s"})
    c.SlideSpeed=movement:AddToggle("RageSlideSpeed",{Text="Slide speed",Default=false})
    c.SlideSpeedValue=movement:AddSlider("RageSlideSpeedValue",{Text="Slide speed",Min=1,Max=200,Default=64,Suffix=" studs/s"})
    c.Fly=movement:AddToggle("RageVelocityFly",{Text="Velocity fly",Default=false,Tooltip="WASD to move, Space to rise, Left Ctrl to descend."})
    c.FlySpeed=movement:AddSlider("RageFlySpeed",{Text="Fly speed",Min=1,Max=200,Default=50,Suffix=" studs/s"})
    c.NoKnockback=movement:AddToggle("RageNoKnockback",{Text="No knockback",Default=false})
    local effects=playerPage:AddRightSection("Effects","layers")
    c.DeviceSpoof=effects:AddToggle("RageDeviceSpoof",{Text="Device spoof",Default=false})
    c.Device=effects:AddDropdown("RageSpoofDevice",{Text="Device",Values={"MouseKeyboard","Touch","Gamepad"},Default="MouseKeyboard"})
    c.NoFlash=effects:AddToggle("RageNoFlashbang",{Text="No flashbang",Default=false})
    c.AntiFreeze=effects:AddToggle("RageAntiFreeze",{Text="Anti freeze",Default=false})
    c.NoSmoke=effects:AddToggle("RageNoSmoke",{Text="No smoke",Default=false})
    local queue=playerPage:AddLeftSection("Auto queue","play")
    c.AutoQueue=queue:AddToggle("RageAutoQueue",{Text="Auto queue",Default=false,Tooltip="Queues the selected mode when you are outside a match. Turning it off cancels a queue started by this feature."})
    c.QueueMode=queue:AddDropdown("RageQueueMode",{Text="Gamemode",Values={"Casual","Ranked"},Default="Casual"})
    c.QueueSize=queue:AddDropdown("RageQueueSize",{Text="Players",Values={"1v1","2v2","3v3","4v4","5v5"},Default="1v1"})
    local safety=playerPage:AddRightSection("Safety","shield")
    c.SpectatorWarning=safety:AddToggle("RageSpectatorWarning",{Text="Spectator warning",Default=false})
    c.ModeratorDetection=safety:AddToggle("RageModeratorDetection",{Text="Moderator detection",Default=false,Tooltip="Checks public staff roles in the experience creator's group. Alerts repeat for five seconds."})
    local anti=tabs.Ragebot:AddLeftSection("Anti aim","crosshair")
    runtime.sections={Queue=queue,AntiAim=anti}
    c.AntiAim=anti:AddToggle("RageAntiAim",{Text="Anti aim",Default=false})
    c.FakePosition=anti:AddKeybind("RageFakePositionKey",{Text="Fake position",Mode="Toggle",ShowInTray=true,TrayText="Fake position",Tooltip="Assign a key to toggle fake position. Server replication can limit the effect."})
    c.FakeVisualizer=anti:AddToggle("RageFakePositionVisualizer",{Text="Fake position visualizer",Default=false,Tooltip="Shows the requested fake position. Other clients may see a server-corrected position."})
    c.FakeColor=anti:AddColorPicker("RageFakePositionColor",{Text="Visualizer color",Default=Color3.fromRGB(175,160,255)})
    local function connect(signal,fn)
        local connection=signal:Connect(fn)
        table.insert(runtime.events,connection)
        return connection
    end
    local function notify(title,message)
        if runtime.alive and not window.dead then window:Notify(title,message,3) end
    end
    local function unavailable(control,reason)
        control:SetValue(false)
        notify("Feature unavailable",reason)
    end
    local function patch(target,key,make,list)
        if not target or type(target[key])~="function" then return false end
        local previous=rawget(target,key)
        local original=target[key]
        local wrapper=make(function(...) return nativeCall(original,...) end)
        target[key]=wrapper
        table.insert(list or runtime.patches,function()
            if rawget(target,key)==wrapper then target[key]=previous end
        end)
        return true
    end
    local function restore(list)
        for i=#list,1,-1 do pcall(list[i]) end
        table.clear(list)
    end
    function runtime:Burst(key,title,message,control)
        if not self.alive then return end
        if self.alerts[key] then
            self.alerts[key].message=message
            self.alerts[key].untilTime=os.clock()+5
            return
        end
        self.alerts[key]={title=title,message=message,control=control,untilTime=os.clock()+5,nextTime=0}
    end
    function runtime:UpdateAlerts(now)
        for key,alert in pairs(self.alerts) do
            if now>=alert.untilTime or not alert.control.Value then
                self.alerts[key]=nil
            elseif now>=alert.nextTime then
                window:Notify(alert.title,alert.message,1.15)
                alert.nextTime=now+.75
            end
        end
    end
    local queueMap={Casual={},Ranked={}}
    for _,size in ipairs({"1v1","2v2","3v3","4v4","5v5"}) do
        local definitions=duelLibrary and duelLibrary.MatchmakingQueues or {}
        if definitions[size] then queueMap.Casual[size]=size end
        if definitions["ranked_"..size] then queueMap.Ranked[size]="ranked_"..size end
    end
    function runtime:QueueName()
        return queueMap[c.QueueMode.Value] and queueMap[c.QueueMode.Value][c.QueueSize.Value]
    end
    local function updateSizes()
        local values={}
        for _,size in ipairs({"1v1","2v2","3v3","4v4","5v5"}) do
            if queueMap[c.QueueMode.Value] and queueMap[c.QueueMode.Value][size] then table.insert(values,size) end
        end
        c.QueueSize:SetItems(values,table.find(values,c.QueueSize.Value) and c.QueueSize.Value or values[1])
    end
    local remotes=rs:FindFirstChild("Remotes")
    local matchmakingRemotes=remotes and remotes:FindFirstChild("Matchmaking")
    local updateQueue=matchmakingRemotes and matchmakingRemotes:FindFirstChild("UpdateQueueStatus")
    if updateQueue then
        connect(updateQueue.OnClientEvent,function(name)
            runtime.queuedName=type(name)=="string" and name~="" and name or nil
            if not runtime.queuedName then runtime.ownedQueue=nil end
        end)
    end
    local uiModules=modules and modules:FindFirstChild("UserInterface")
    local lobbyUi=uiModules and uiModules:FindFirstChild("Lobby")
    local queueWidget=loadModule(lobbyUi and lobbyUi:FindFirstChild("Matchmaking"))
    runtime.queuedName=queueWidget and queueWidget._current_queue_name or nil
    local teleporting=loadModule(uiModules and uiModules:FindFirstChild("Teleporting"))
    local function cancelOwnedQueue()
        if runtime.ownedQueue and matchmaking then
            local owned=runtime.ownedQueue
            runtime.ownedQueue=nil
            if not runtime.queuedName or runtime.queuedName==owned then pcall(nativeCall,matchmaking.TryLeaveQueue,matchmaking) end
        end
    end
    c.QueueMode:OnChanged(function() updateSizes() cancelOwnedQueue() runtime.nextQueue=0 end)
    c.QueueSize:OnChanged(function() cancelOwnedQueue() runtime.nextQueue=0 end)
    c.AutoQueue:OnChanged(function(enabled)
        if enabled and (not matchmaking or not updateQueue or not duelLibrary) then
            unavailable(c.AutoQueue,"Matchmaking is unavailable in this client.")
            return
        end
        if not enabled then cancelOwnedQueue() end
        runtime.nextQueue=0
    end)
    updateSizes()
    function runtime:CanQueue(now,fighter)
        if not self.alive or not c.AutoQueue.Value or self.queueBusy or now<self.nextQueue or self.queuedName then return false end
        if not fighter then return false end
        local matchOver=workspace:GetAttribute("MatchmadeGameOver")==true
        if nativeCall(fighter.Get,fighter,"IsInDuel") and not matchOver then return false end
        if teleporting and teleporting.Enabled then return false end
        if constants.IS_MATCHMAKING_SERVER and not workspace:GetAttribute("MatchmadeGameOver") then return false end
        return self:QueueName()~=nil
    end
    function runtime:UpdateQueue(now,fighter)
        if not self:CanQueue(now,fighter) then return end
        local name=self:QueueName()
        self.queueBusy=true
        self.nextQueue=now+12
        task.spawn(function()
            local ok,status=pcall(nativeCall,matchmaking.QueueInto,matchmaking,name)
            self.queueBusy=false
            if ok and (status=="Success" or status==true) then
                if not self.alive or not c.AutoQueue.Value then
                    if not self.queuedName or self.queuedName==name then pcall(nativeCall,matchmaking.TryLeaveQueue,matchmaking) end
                    return
                end
                self.ownedQueue=name
                self.queuedName=name
                notify("Auto queue","Queued for "..c.QueueMode.Value.." "..c.QueueSize.Value..".")
            elseif self.alive and c.AutoQueue.Value then
                self.nextQueue=os.clock()+20
                notify("Auto queue",ok and tostring(status or "Queue request was declined.") or "Queue request failed. Retrying shortly.")
            end
        end)
    end
    local originalDevice,originalScheme
    patch(device,"SetControls",function(original)
        return function(self,kind,...)
            if runtime.alive and c.DeviceSpoof.Value then
                self._control_scheme_setting="Automatic"
                kind=c.Device.Value
            end
            return original(self,kind,...)
        end
    end)
    local function syncDevice()
        if not device then
            if c.DeviceSpoof.Value then unavailable(c.DeviceSpoof,"The device controller is unavailable.") end
            return
        end
        if c.DeviceSpoof.Value then
            if not originalDevice then originalDevice=device.CurrentControls originalScheme=device._control_scheme_setting end
            device._control_scheme_setting="Automatic"
            device:SetControls(c.Device.Value)
        elseif originalDevice then
            local kind=originalDevice
            device._control_scheme_setting=originalScheme
            originalDevice,originalScheme=nil,nil
            device:SetControls(kind)
        end
    end
    c.DeviceSpoof:OnChanged(syncDevice)
    c.Device:OnChanged(syncDevice)
    patch(mechanics,"IsFrozen",function(original)
        return function(self,...)
            if runtime.alive and c.AntiFreeze.Value and fighterController and self.LocalFighter==fighterController.LocalFighter then return false end
            return original(self,...)
        end
    end)
    patch(mechanics,"_GetWalkSpeed",function(original)
        return function(self,...)
            local speed=original(self,...)
            if runtime.alive and c.Walkspeed.Value and self.LocalFighter==fighterController.LocalFighter and speed>0 then return c.WalkspeedValue.Value end
            return speed
        end
    end)
    local function refreshWalkspeed()
        if mechanics and mechanics.LocalFighter and mechanics.LocalFighter.Entity then pcall(nativeCall,mechanics._UpdateWalkSpeed,mechanics) end
    end
    c.Walkspeed:OnChanged(function(enabled)
        if enabled and not mechanics then unavailable(c.Walkspeed,"The movement controller is unavailable.") return end
        refreshWalkspeed()
    end)
    c.WalkspeedValue:OnChanged(refreshWalkspeed)
    c.AntiFreeze:OnChanged(function(enabled)
        if enabled and not mechanics then unavailable(c.AntiFreeze,"The movement controller is unavailable.") return end
        refreshWalkspeed()
    end)
    c.ForceSprint:OnChanged(function(enabled)
        if enabled and not mechanics then unavailable(c.ForceSprint,"The movement controller is unavailable.") return end
        if enabled then
            runtime.originalSprint=mechanics.IsSprinting
        elseif runtime.forcedSprint and mechanics and mechanics.LocalFighter then
            pcall(nativeCall,mechanics.SetSprinting,mechanics,runtime.originalSprint or input:IsKeyDown(Enum.KeyCode.LeftShift))
            runtime.forcedSprint=nil
        end
    end)
    c.SlideSpeed:OnChanged(function(enabled)
        if enabled and not mechanics then unavailable(c.SlideSpeed,"The slide controller is unavailable.") end
    end)
    patch(flashClass,"Flash",function(original)
        return function(self,...)
            if runtime.alive and c.NoFlash.Value then return end
            return original(self,...)
        end
    end)
    patch(flashClass,"_UpdateVisibility",function(original)
        return function(self,...)
            if runtime.alive and c.NoFlash.Value then
                for _,group in pairs(self._flash_objects or {}) do
                    for _,entry in pairs(group) do
                        local object=entry[1]
                        if typeof(object)=="Instance" then object.Parent=nil end
                    end
                end
                return
            end
            return original(self,...)
        end
    end)
    c.NoFlash:OnChanged(function(enabled)
        if enabled and not flashClass then unavailable(c.NoFlash,"The flashbang interface is unavailable.") return end
        local fighter=fighterController and fighterController.LocalFighter
        local flashed=fighter and fighter.FighterInterface and fighter.FighterInterface.Flashed
        if flashed then pcall(nativeCall,flashed._UpdateVisibility,flashed) end
    end)
    function runtime:HideSmokeModel(model)
        for _,part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") then
                if self.smokeParts[part]==nil then self.smokeParts[part]=part.LocalTransparencyModifier end
                part.LocalTransparencyModifier=1
            end
        end
    end
    function runtime:RestoreSmoke()
        for part,value in pairs(self.smokeParts) do
            if part.Parent and part.LocalTransparencyModifier==1 then part.LocalTransparencyModifier=value end
            self.smokeParts[part]=nil
        end
    end
    patch(smokeClass,"_UpdateCoreLogic",function(original)
        return function(self,...)
            local result=table.pack(original(self,...))
            if runtime.alive and c.NoSmoke.Value and self.Model then runtime:HideSmokeModel(self.Model) end
            return table.unpack(result,1,result.n)
        end
    end)
    c.NoSmoke:OnChanged(function(enabled)
        if enabled and not smokeClass then unavailable(c.NoSmoke,"The smoke renderer is unavailable.") return end
        if not enabled then runtime:RestoreSmoke() end
    end)
    local function currentCharacter()
        local character=me.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health<=0 or not root then return end
        return character,humanoid,root
    end
    function runtime:StopFly()
        local state=self.flyState
        if not state then return end
        self.flyState=nil
        if state.velocity then state.velocity:Destroy() end
        if state.attachment then state.attachment:Destroy() end
        if state.humanoid.Parent then
            state.humanoid.PlatformStand=state.platformStand
            state.humanoid.AutoRotate=state.autoRotate
            if not state.platformStand then state.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end
        end
    end
    function runtime:UpdateFly(humanoid,root)
        if not c.Fly.Value or not humanoid or not root or root.Anchored then self:StopFly() return end
        if self.flyState and self.flyState.root~=root then self:StopFly() end
        if not self.flyState then
            local attachment=Instance.new("Attachment")
            attachment.Name="AetherisFlyAttachment"
            attachment.Parent=root
            local velocity=Instance.new("LinearVelocity")
            velocity.Name="AetherisFlyVelocity"
            velocity.Attachment0=attachment
            velocity.RelativeTo=Enum.ActuatorRelativeTo.World
            velocity.VelocityConstraintMode=Enum.VelocityConstraintMode.Vector
            velocity.ForceLimitsEnabled=false
            velocity.VectorVelocity=Vector3.zero
            velocity.Parent=root
            self.flyState={root=root,humanoid=humanoid,attachment=attachment,velocity=velocity,
                platformStand=humanoid.PlatformStand,autoRotate=humanoid.AutoRotate}
        end
        local vector=Vector3.zero
        local camera=workspace.CurrentCamera
        if camera and not input:GetFocusedTextBox() and not window.listening and not (window.visible and not window.minimized) then
            local x=(input:IsKeyDown(Enum.KeyCode.D) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            local z=(input:IsKeyDown(Enum.KeyCode.W) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            local y=(input:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)-(input:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
            vector=camera.CFrame.RightVector*x+camera.CFrame.LookVector*z+Vector3.yAxis*y
            if vector.Magnitude>1 then vector=vector.Unit end
        end
        humanoid.PlatformStand=true
        humanoid.AutoRotate=false
        self.flyState.velocity.VectorVelocity=vector*c.FlySpeed.Value
    end
    c.Fly:OnChanged(function(enabled) if not enabled then runtime:StopFly() end end)
    function runtime:ClearGhost()
        if self.ghost then self.ghost:Destroy() self.ghost=nil self.ghostCharacter=nil end
    end
    function runtime:UpdateGhost(character,frame)
        if not c.FakeVisualizer.Value or not character then self:ClearGhost() return end
        if self.ghost and self.ghostCharacter~=character then self:ClearGhost() end
        if not self.ghost then
            local archivable=character.Archivable
            character.Archivable=true
            local ok,clone=pcall(character.Clone,character)
            character.Archivable=archivable
            if not ok or not clone then return end
            clone.Name="AetherisFakePosition"
            for _,object in ipairs(clone:GetDescendants()) do
                if object:IsA("LuaSourceContainer") or object:IsA("Sound") or object:IsA("BillboardGui")
                    or object:IsA("SurfaceGui") or object:IsA("Highlight") then
                    object:Destroy()
                elseif object:IsA("BasePart") then
                    object.Anchored=true
                    object.CanCollide=false
                    object.CanTouch=false
                    object.CanQuery=false
                    object.LocalTransparencyModifier=0
                    object.Transparency=math.max(object.Transparency,.65)
                    object.Material=Enum.Material.ForceField
                    object.Color=c.FakeColor.Value
                elseif object:IsA("Humanoid") then
                    object.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
                end
            end
            local highlight=Instance.new("Highlight")
            highlight.Name="FakePositionOutline"
            highlight.Adornee=clone
            highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
            highlight.FillTransparency=.8
            highlight.OutlineTransparency=.15
            highlight.FillColor=c.FakeColor.Value
            highlight.OutlineColor=c.FakeColor.Value
            highlight.Parent=clone
            clone.Parent=workspace.CurrentCamera or workspace
            self.ghost,self.ghostCharacter=clone,character
        end
        self.ghost:PivotTo(frame)
    end
    c.FakeVisualizer:OnChanged(function(enabled) if not enabled then runtime:ClearGhost() end end)
    c.FakeColor:OnChanged(function()
        if not runtime.ghost then return end
        for _,object in ipairs(runtime.ghost:GetDescendants()) do
            if object:IsA("BasePart") then object.Color=c.FakeColor.Value
            elseif object:IsA("Highlight") then object.FillColor=c.FakeColor.Value object.OutlineColor=c.FakeColor.Value end
        end
    end)
    function runtime:RestorePosition()
        local pending=self.fakePending
        if not pending then return end
        self.fakePending=nil
        if pending.root.Parent and me.Character==pending.character then
            pending.root.CFrame=pending.frame
            pending.root.AssemblyLinearVelocity=pending.linear
            pending.root.AssemblyAngularVelocity=pending.angular
        end
    end
    c.AntiAim:OnChanged(function(enabled) if not enabled then runtime:RestorePosition() runtime:ClearGhost() end end)
    local groupId=game.CreatorType==Enum.CreatorType.Group and game.CreatorId or nil
    local groupService=game:GetService("GroupService")
    function runtime:StaffRole(name)
        local value=tostring(name):lower()
        for _,word in ipairs({"moderator","admin","developer","owner","staff"}) do
            if value:find(word,1,true) then return true end
        end
        return value:find("%f[%a]mod%f[%A]")~=nil
    end
    local function scheduleCheck(player)
        if player==me or runtime.seen[player.UserId] or runtime.pendingChecks[player.UserId] then return end
        runtime.pendingChecks[player.UserId]=true
        table.insert(runtime.checks,player)
    end
    c.ModeratorDetection:OnChanged(function(enabled)
        table.clear(runtime.checks)
        table.clear(runtime.pendingChecks)
        table.clear(runtime.seen)
        if enabled then
            if not groupId then unavailable(c.ModeratorDetection,"This experience has no creator group to check.") return end
            for _,player in ipairs(players:GetPlayers()) do scheduleCheck(player) end
        end
    end)
    connect(players.PlayerAdded,function(player) if c.ModeratorDetection.Value then scheduleCheck(player) end end)
    connect(players.PlayerRemoving,function(player)
        runtime.seen[player.UserId]=nil
        runtime.pendingChecks[player.UserId]=nil
    end)
    local function checkOnePlayer()
        if not c.ModeratorDetection.Value or runtime.checking or #runtime.checks==0 then return end
        local player=table.remove(runtime.checks,1)
        runtime.checking=true
        task.spawn(function()
            local ok,data=pcall(groupService.GetRolesInGroupAsync,groupService,player.UserId,groupId)
            runtime.checking=false
            runtime.pendingChecks[player.UserId]=nil
            if not runtime.alive or not c.ModeratorDetection.Value or player.Parent~=players then return end
            if not ok then
                if not runtime.roleError then notify("Moderator detection","Public group roles could not be checked.") runtime.roleError=true end
                return
            end
            runtime.seen[player.UserId]=true
            for _,role in ipairs(data.Roles or {}) do
                if runtime:StaffRole(role.Name) then
                    runtime:Burst("moderator:"..player.UserId,"Moderator detected",player.DisplayName.." (@"..player.Name..") - "..role.Name,c.ModeratorDetection)
                    break
                end
            end
        end)
    end
    local boundFighter,boundEntity,lastSpectators
    local function syncEntity(fighter)
        local entity=fighter and fighter.Entity
        if fighter==boundFighter and entity==boundEntity then return end
        restore(runtime.entityPatches)
        runtime:RestorePosition()
        runtime:ClearGhost()
        runtime:StopFly()
        boundFighter,boundEntity,lastSpectators=fighter,entity,nil
        if not entity then return end
        patch(entity,"Get",function(original)
            return function(self,key,...)
                if runtime.alive and c.AntiFreeze.Value and key=="IsFrozen" then return false end
                return original(self,key,...)
            end
        end,runtime.entityPatches)
        patch(entity.Airborne,"FromServer",function(original)
            return function(self,...)
                if runtime.alive and c.NoKnockback.Value then return end
                return original(self,...)
            end
        end,runtime.entityPatches)
    end
    local function checkSpectators(fighter)
        local count=fighter and tonumber(nativeCall(fighter.Get,fighter,"NumSpectators")) or 0
        count=count or 0
        if c.SpectatorWarning.Value and count>0 and (not lastSpectators or count>lastSpectators) then
            runtime:Burst("spectators","Spectator warning",tostring(count).." player"..(count==1 and " is" or "s are").." spectating you.",c.SpectatorWarning)
        end
        lastSpectators=count
    end
    c.SpectatorWarning:OnChanged(function() lastSpectators=nil end)
    local lastSlowUpdate=0
    local renderName="AetherisPlayerRestore_"..game:GetService("HttpService"):GenerateGUID(false)
    run:BindToRenderStep(renderName,Enum.RenderPriority.First.Value,function()
        runtime:RestorePosition()
    end)
    connect(run.PreSimulation,function()
        if not runtime.alive then return end
        local _,humanoid,root=currentCharacter()
        runtime:UpdateFly(humanoid,root)
        if c.SlideSpeed.Value and mechanics and mechanics.IsSliding and mechanics._sliding_velocity then
            local velocity=mechanics._sliding_velocity.Velocity
            local horizontal=Vector3.new(velocity.X,0,velocity.Z)
            if horizontal.Magnitude>.01 then
                mechanics._sliding_velocity.Velocity=horizontal.Unit*c.SlideSpeedValue.Value+Vector3.yAxis*velocity.Y
            end
        end
    end)
    connect(run.Heartbeat,function()
        if not runtime.alive then return end
        local fighter=fighterController and fighterController.LocalFighter
        syncEntity(fighter)
        local now=os.clock()
        local character,humanoid,root=currentCharacter()
        if c.ForceSprint.Value and mechanics and mechanics.LocalFighter==fighter and humanoid
            and not input:GetFocusedTextBox() and not (window.visible and not window.minimized) then
            if not mechanics.IsSprinting then
                nativeCall(mechanics.SetSprinting,mechanics,true)
                runtime.forcedSprint=true
            end
        end
        if c.Walkspeed.Value or c.AntiFreeze.Value then refreshWalkspeed() end
        if now-lastSlowUpdate>=.25 then
            lastSlowUpdate=now
            runtime:UpdateAlerts(now)
            checkSpectators(fighter)
            checkOnePlayer()
            runtime:UpdateQueue(now,fighter)
        end
        if c.AntiAim.Value and c.FakePosition.Active and root and not root.Anchored
            and not c.Fly.Value and not input:GetFocusedTextBox() and not (window.visible and not window.minimized) then
            runtime:RestorePosition()
            runtime.fakePending={root=root,character=character,frame=root.CFrame,
                linear=root.AssemblyLinearVelocity,angular=root.AssemblyAngularVelocity}
            local fakeFrame=root.CFrame*CFrame.new(8,0,0)
            runtime:UpdateGhost(character,fakeFrame)
            root.CFrame=fakeFrame
        else
            runtime:RestorePosition()
            runtime:ClearGhost()
        end
    end)
    function runtime:Destroy()
        if not self.alive then return end
        self.alive=false
        for _,connection in ipairs(self.events) do connection:Disconnect() end
        table.clear(self.events)
        run:UnbindFromRenderStep(renderName)
        self:RestorePosition()
        self:ClearGhost()
        self:StopFly()
        self:RestoreSmoke()
        cancelOwnedQueue()
        restore(self.entityPatches)
        restore(self.patches)
        if originalDevice and device then
            device._control_scheme_setting=originalScheme
            pcall(nativeCall,device.SetControls,device,originalDevice)
        end
        if self.forcedSprint and mechanics and mechanics.LocalFighter then
            pcall(nativeCall,mechanics.SetSprinting,mechanics,self.originalSprint or input:IsKeyDown(Enum.KeyCode.LeftShift))
        end
        refreshWalkspeed()
        local fighter=fighterController and fighterController.LocalFighter
        local flashed=fighter and fighter.FighterInterface and fighter.FighterInterface.Flashed
        if flashed then pcall(nativeCall,flashed._UpdateVisibility,flashed) end
        table.clear(self.alerts)
        table.clear(self.checks)
    end
    window.gui.Destroying:Once(function() runtime:Destroy() end)
    return runtime
end

local ragePlayerRuntime = createRagePlayer(Window,Tabs)
Window.PlayerRuntime = ragePlayerRuntime

-- ESP owns one overlay and its own Highlights; it never edits characters.
local function createPlayerESP(options,environment)
    environment=environment or {}
    local Window=environment.Window or Window
    local players=environment.Players or players
    local me=environment.LocalPlayer or me
    local fighterController=environment.FighterController or fighterController
    local workspace=environment.Workspace or workspace
    local renderer = { entries = {}, dead = false }
    local clock = environment.Clock or os.clock
    local textService = game:GetService("TextService")
    local gui
    if environment.OverlayParent then
        gui=Instance.new("Frame")
        gui.BackgroundTransparency=1;gui.Size=UDim2.fromScale(1,1)
        gui.BorderSizePixel=0;gui.ZIndex=4;gui.Parent=environment.OverlayParent
    else
        gui=Instance.new("ScreenGui")
        gui.ScreenInsets=Enum.ScreenInsets.None
        gui.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
        gui.ResetOnSpawn=false;gui.DisplayOrder=Window.gui.DisplayOrder-2
        gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=Window.gui.Parent
    end
    gui.Name="AetherisPlayerESP"
    local highlights = Instance.new("Folder")
    highlights.Name = "AetherisESPHighlights"
    highlights.Parent = environment.HighlightParent or workspace
    local U,V = UDim2.fromOffset,Vector2.new
    local bodyNames = {
        Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
        ["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true,
        LeftUpperArm=true,LeftLowerArm=true,LeftHand=true,RightUpperArm=true,RightLowerArm=true,RightHand=true,
        LeftUpperLeg=true,LeftLowerLeg=true,LeftFoot=true,RightUpperLeg=true,RightLowerLeg=true,RightFoot=true,
    }
    local corners = {}
    for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
        table.insert(corners,Vector3.new(x,y,z))
    end end end
    local function frame(parent,name)
        local f=Instance.new("Frame")
        f.Name=name;f.BackgroundTransparency=1;f.BorderSizePixel=0
        f.Parent=parent
        return f
    end
    local function stroke(parent,color,thickness)
        local s=Instance.new("UIStroke")
        s.Color=color;s.Thickness=thickness or 1;s.Parent=parent
        return s
    end
    local function text(parent,name,size)
        local label=Instance.new("TextLabel")
        label.Name=name;label.BackgroundTransparency=1;label.BorderSizePixel=0
        label.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)
        label.TextSize=size;label.TextColor3=Color3.fromRGB(241,241,241)
        label.TextStrokeColor3=Color3.new();label.TextStrokeTransparency=.3
        label.RichText=false;label.TextTruncate=Enum.TextTruncate.AtEnd
        label.ZIndex=3;label.Parent=parent
        return label
    end
    local function removeHighlight(e)
        if e.highlight then e.highlight:Destroy();e.highlight=nil end
    end
    local function hide(e)
        e.group.Visible=false
        e.healthValue,e.trailValue,e.healthTarget=nil,nil,nil
        removeHighlight(e)
    end
    local function destroyEntry(other)
        local e=renderer.entries[other]
        if not e then return end
        removeHighlight(e)
        e.group:Destroy()
        renderer.entries[other]=nil
    end
    local function newEntry(other)
        local e={}
        e.group=frame(gui,other.Name)
        e.group.Size=UDim2.fromScale(1,1)
        e.group.Visible=false
        e.box=frame(e.group,"Box")
        e.box.BackgroundColor3=options.Color.Value
        e.boxLine=stroke(e.box,options.Color.Value)
        e.boxOutline=frame(e.box,"Outline")
        e.boxOutline.Position=U(-1,-1);e.boxOutline.Size=UDim2.new(1,2,1,2)
        e.outerLine=stroke(e.boxOutline,Color3.new())
        e.outerLine.Transparency=.25
        e.boxCorners={}
        for _,corner in ipairs({Vector2.new(0,0),Vector2.new(1,0),Vector2.new(0,1),Vector2.new(1,1)}) do
            for _,horizontal in ipairs({true,false}) do
                local shadow=frame(e.box,"CornerOutline")
                shadow.BackgroundColor3=Color3.new();shadow.BackgroundTransparency=.25;shadow.ZIndex=1
                local segment=frame(e.box,"Corner")
                segment.BackgroundTransparency=0;segment.ZIndex=2
                table.insert(e.boxCorners,{corner=corner,horizontal=horizontal,shadow=shadow,segment=segment})
            end
        end
        e.health=frame(e.group,"HealthBar")
        e.health.BackgroundTransparency=.08;e.health.BackgroundColor3=Color3.fromRGB(8,8,8)
        local healthBorder=stroke(e.health,Color3.new());healthBorder.Transparency=.1
        e.healthTrail=frame(e.health,"DamageTrail")
        e.healthTrail.BackgroundTransparency=.18;e.healthTrail.BackgroundColor3=Color3.fromRGB(225,185,110)
        e.healthFill=frame(e.health,"Fill");e.healthFill.BackgroundTransparency=0
        e.healthGradient=Instance.new("UIGradient");e.healthGradient.Rotation=0;e.healthGradient.Parent=e.healthFill
        e.healthTicks={}
        for _,fraction in ipairs({.25,.5,.75}) do
            local tick=frame(e.health,"Tick")
            tick.BackgroundColor3=Color3.new();tick.BackgroundTransparency=.5;tick.Size=U(3,1)
            table.insert(e.healthTicks,{fraction=fraction,node=tick})
        end
        e.healthCap=frame(e.group,"HealthCap")
        e.healthCap.BackgroundColor3=Color3.new(1,1,1);e.healthCap.BackgroundTransparency=.12
        e.healthText=text(e.group,"Health",12)
        e.healthText.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.SemiBold)
        e.healthText.AnchorPoint=V(1,.5);e.healthText.TextXAlignment=Enum.TextXAlignment.Right
        e.namePlate=frame(e.group,"NamePlate")
        e.namePlate.BackgroundColor3=Color3.fromRGB(8,8,8);e.namePlate.BackgroundTransparency=.14;e.namePlate.ZIndex=2
        e.namePlate.AnchorPoint=V(.5,0)
        local plateCorner=Instance.new("UICorner");plateCorner.CornerRadius=UDim.new(0,4);plateCorner.Parent=e.namePlate
        local plateBorder=stroke(e.namePlate,Color3.fromRGB(64,64,64));plateBorder.Transparency=.5
        e.name=text(e.group,"Name",14);e.name.AnchorPoint=V(.5,0);e.name.TextStrokeTransparency=1
        e.name.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.SemiBold)
        e.weapon=text(e.group,"Weapon",12);e.weapon.AnchorPoint=V(.5,0)
        e.distance=text(e.group,"Distance",12);e.distance.AnchorPoint=V(.5,0)
        e.weapon.TextColor3=Color3.fromRGB(215,215,215);e.distance.TextColor3=Color3.fromRGB(180,180,180)
        e.tracerShadow=frame(e.group,"TracerOutline")
        e.tracerShadow.AnchorPoint=V(.5,.5);e.tracerShadow.BackgroundTransparency=.35
        e.tracerShadow.BackgroundColor3=Color3.new();e.tracerShadow.ZIndex=0
        e.tracer=frame(e.group,"Tracer")
        e.tracer.AnchorPoint=V(.5,.5);e.tracer.BackgroundTransparency=.15
        e.arrow=text(e.group,"OffscreenArrow",22)
        e.arrow.AnchorPoint=V(.5,.5);e.arrow.Size=U(26,26);e.arrow.Text="▲"
        e.arrowDistance=text(e.group,"ArrowDistance",12);e.arrowDistance.AnchorPoint=V(.5,0)
        e.nextBounds=0;e.nextText=0
        renderer.entries[other]=e
        return e
    end
    local function eligible(other)
        if other==me then return false end
        local myEnvironment,otherEnvironment=me:GetAttribute("EnvironmentID"),other:GetAttribute("EnvironmentID")
        if myEnvironment~=nil and otherEnvironment~=nil and myEnvironment~=otherEnvironment then return false end
        if not options.TeamCheck.Value then return true end
        local myTeam,otherTeam=me:GetAttribute("TeamID"),other:GetAttribute("TeamID")
        if myTeam~=nil and otherTeam~=nil and myTeam~="" and otherTeam~="" then return myTeam~=otherTeam end
        return not (me.Team and other.Team and not me.Neutral and not other.Neutral and me.Team==other.Team)
    end
    local function bodyBounds(character,root)
        local minimum=Vector3.new(math.huge,math.huge,math.huge)
        local maximum=-minimum
        local found=false
        for _,part in ipairs(character:GetChildren()) do
            if part:IsA("BasePart") and bodyNames[part.Name] then
                found=true
                local relative=root.CFrame:ToObjectSpace(part.CFrame)
                for _,sign in ipairs(corners) do
                    local p=relative:PointToWorldSpace(part.Size*.5*sign)
                    minimum=Vector3.new(math.min(minimum.X,p.X),math.min(minimum.Y,p.Y),math.min(minimum.Z,p.Z))
                    maximum=Vector3.new(math.max(maximum.X,p.X),math.max(maximum.Y,p.Y),math.max(maximum.Z,p.Z))
                end
            end
        end
        if not found then return Vector3.zero,Vector3.new(4,6,2) end
        return (minimum+maximum)*.5,maximum-minimum+Vector3.new(.15,.15,.15)
    end
    local function screenBounds(camera,world,size)
        local left,top,right,bottom=math.huge,math.huge,-math.huge,-math.huge
        for _,sign in ipairs(corners) do
            local point=camera:WorldToViewportPoint(world:PointToWorldSpace(size*.5*sign))
            if point.Z<=.1 then return end
            left,top=math.min(left,point.X),math.min(top,point.Y)
            right,bottom=math.max(right,point.X),math.max(bottom,point.Y)
        end
        local viewport=camera.ViewportSize
        if right<0 or bottom<0 or left>viewport.X or top>viewport.Y then return end
        left,top=math.max(2,left),math.max(2,top)
        right,bottom=math.min(viewport.X-2,right),math.min(viewport.Y-2,bottom)
        if right-left<2 or bottom-top<2 then return end
        return left,top,right-left,bottom-top
    end
    local function arrowPoint(camera,position)
        local p=camera.CFrame:PointToObjectSpace(position)
        local direction=V(p.X,-p.Y)
        if direction.Magnitude<.001 then direction=V(0,p.Z>0 and 1 or -1) end
        direction=direction.Unit
        local viewport=camera.ViewportSize
        local rx,ry=math.max(20,viewport.X*.5-32),math.max(20,viewport.Y*.5-40)
        local scale=1/math.sqrt((direction.X/rx)^2+(direction.Y/ry)^2)
        return viewport*.5+direction*scale,math.deg(math.atan2(direction.Y,direction.X))+90
    end
    local function healthColor(ratio)
        local red,yellow,green=Color3.fromRGB(239,86,91),Color3.fromRGB(240,196,81),Color3.fromRGB(112,222,150)
        return ratio<.5 and red:Lerp(yellow,ratio*2) or yellow:Lerp(green,(ratio-.5)*2)
    end
    local function weaponName(other,character)
        local fighter=fighterController and fighterController._player_to_fighter and fighterController._player_to_fighter[other]
        local item=fighter and fighter.EquippedItem
        if item then
            local function readable(value) return type(value)=="string" and value~="" and value or nil end
            local name=readable(item.ViewModel and item.ViewModel.Name)
                or readable(item.Info and item.Info.DisplayName) or readable(item.Info and item.Info.Name)
                or readable(item.Name) or readable(item.Data and item.Data.Name)
            if name then return name end
        end
        local tool=character:FindFirstChildOfClass("Tool")
        if tool then return tool.Name end
        return item and "Equipped" or "Unarmed"
    end
    local function line(f,from,to,thickness)
        local delta=to-from
        f.Position=U((from.X+to.X)*.5,(from.Y+to.Y)*.5)
        f.Size=U(delta.Magnitude,thickness)
        f.Rotation=math.deg(math.atan2(delta.Y,delta.X))
    end
    function renderer:Clear()
        local pending={}
        for other in pairs(self.entries) do table.insert(pending,other) end
        for _,other in ipairs(pending) do destroyEntry(other) end
    end
    function renderer:ClearHighlights()
        for _,e in pairs(self.entries) do removeHighlight(e) end
    end
    function renderer:Update(dt)
        if self.dead or Window.dead then return end
        local camera=workspace.CurrentCamera
        if not options.Enabled.Value or not camera or camera.ViewportSize.X<64 or camera.ViewportSize.Y<64 then
            for _,e in pairs(self.entries) do hide(e) end
            return
        end
        local now=clock()
        dt=math.clamp(dt or 1/60,0,.25)
        local localRoot=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local origin=localRoot and localRoot.Position or camera.CFrame.Position
        for _,other in ipairs(players:GetPlayers()) do
            local character=other.Character
            local humanoid=character and character:FindFirstChildOfClass("Humanoid")
            local root=character and character:FindFirstChild("HumanoidRootPart")
            local e=self.entries[other]
            local valid=eligible(other) and character and character.Parent and humanoid and humanoid.Health>0
                and root and root:IsA("BasePart")
            local distance=valid and (origin-root.Position).Magnitude or math.huge
            if not valid or distance>options.Range.Value then
                if e then hide(e) end
                continue
            end
            e=e or newEntry(other)
            if e.character~=character or e.root~=root then
                removeHighlight(e);e.character,e.root=character,root;e.nextBounds,e.nextText=0,0
                e.healthValue,e.trailValue,e.healthTarget=nil,nil,nil
            end
            if now>=e.nextBounds then
                e.center,e.boundsSize=bodyBounds(character,root);e.nextBounds=now+.18
            end
            local tint=options.Color.Value
            local x,y,width,height=screenBounds(camera,root.CFrame*CFrame.new(e.center),e.boundsSize)
            local onScreen=x~=nil
            e.group.Visible=true
            e.box.Visible=onScreen and (options.Box.Value or options.Fill.Value)
            e.health.Visible=onScreen and options.HealthBar.Value
            e.healthText.Visible=onScreen and options.HealthText.Value
            e.name.Visible=onScreen and options.Name.Value
            e.namePlate.Visible=e.name.Visible
            e.healthCap.Visible=e.health.Visible
            e.weapon.Visible=onScreen and options.Weapon.Value
            e.distance.Visible=onScreen and options.Distance.Value
            e.tracer.Visible=onScreen and options.Tracers.Value
            e.tracerShadow.Visible=e.tracer.Visible
            local _,rootOnScreen=camera:WorldToViewportPoint(root.Position)
            e.arrow.Visible=not onScreen and not rootOnScreen and options.Arrows.Value
            e.arrowDistance.Visible=e.arrow.Visible and options.Distance.Value
            if not onScreen then e.healthValue,e.trailValue,e.healthTarget=nil,nil,nil end
            if now>=e.nextText then
                e.name.Text=other.DisplayName or other.Name
                e.weapon.Text=weaponName(other,character)
                e.nameWidth=math.clamp(math.ceil(textService:GetTextSize(e.name.Text,14,Enum.Font.BuilderSansBold,V(10000,1000)).X)+16,44,220)
                e.infoWidth=math.clamp(math.ceil(textService:GetTextSize(e.weapon.Text,12,Enum.Font.BuilderSansMedium,V(10000,1000)).X)+14,80,220)
                local label=string.format("%d studs",math.floor(distance+.5))
                e.distance.Text,e.arrowDistance.Text=label,label
                e.nextText=now+.12
            end
            if onScreen then
                e.box.Position=U(math.floor(x),math.floor(y))
                e.box.Size=U(math.floor(width),math.floor(height))
                e.box.BackgroundColor3=tint
                e.box.BackgroundTransparency=options.Fill.Value and 1-options.FillOpacity.Value/100 or 1
                local cornerStyle=options.BoxStyle and options.BoxStyle.Value=="Corners"
                e.boxLine.Color=tint;e.boxLine.Enabled=options.Box.Value and not cornerStyle;e.outerLine.Enabled=e.boxLine.Enabled
                local cornerWidth,cornerHeight=e.box.Size.X.Offset,e.box.Size.Y.Offset
                local cornerLength=math.clamp(math.floor(math.min(cornerWidth,cornerHeight)*.24+.5),1,18)
                for _,edge in ipairs(e.boxCorners) do
                    local enabled=options.Box.Value and cornerStyle
                    edge.segment.Visible=enabled;edge.shadow.Visible=enabled
                    if enabled then
                        local sx=edge.corner.X==0 and 0 or cornerWidth-1
                        local sy=edge.corner.Y==0 and 0 or cornerHeight-1
                        if edge.horizontal then
                            sx=edge.corner.X==0 and 0 or cornerWidth-cornerLength
                            edge.segment.Position=U(sx,sy);edge.segment.Size=U(cornerLength,1)
                            edge.shadow.Position=U(sx-1,sy-1);edge.shadow.Size=U(cornerLength+2,3)
                        else
                            sy=edge.corner.Y==0 and 0 or cornerHeight-cornerLength
                            edge.segment.Position=U(sx,sy);edge.segment.Size=U(1,cornerLength)
                            edge.shadow.Position=U(sx-1,sy-1);edge.shadow.Size=U(3,cornerLength+2)
                        end
                        edge.segment.BackgroundColor3=tint
                    end
                end
                local ratio=math.clamp(humanoid.Health/math.max(1,humanoid.MaxHealth),0,1)
                if e.healthValue==nil then
                    e.healthValue,e.trailValue,e.healthTarget=ratio,ratio,ratio;e.trailHold=0
                end
                if ratio<e.healthTarget then e.trailHold=now+.2;e.trailValue=math.max(e.trailValue,e.healthValue) end
                e.healthTarget=ratio
                if Window.navReducedMotion then
                    e.healthValue,e.trailValue=ratio,ratio
                else
                    e.healthValue+=(ratio-e.healthValue)*(1-math.exp(-dt*22))
                    if now>=e.trailHold then e.trailValue+=(e.healthValue-e.trailValue)*(1-math.exp(-dt*5)) end
                    e.trailValue=math.max(e.healthValue,e.trailValue)
                    if math.abs(e.healthValue-ratio)<.0005 then e.healthValue=ratio end
                    if math.abs(e.trailValue-e.healthValue)<.0005 then e.trailValue=e.healthValue end
                end
                local health=healthColor(ratio)
                local leftSpace,rightSpace=x,camera.ViewportSize.X-(x+width)
                local healthLeft=leftSpace>=(options.HealthText.Value and 92 or 12) or leftSpace>=rightSpace
                local barX=math.clamp(math.floor(healthLeft and x-9 or x+width+5),2,camera.ViewportSize.X-7)
                e.health.Position=U(barX,math.floor(y));e.health.Size=U(5,math.floor(height))
                local inner=math.max(1,math.floor(height)-2)
                e.healthTrail.Visible=e.trailValue-e.healthValue>.005
                e.healthTrail.Position=U(1,1+inner*(1-e.trailValue));e.healthTrail.Size=U(3,inner*e.trailValue)
                e.healthFill.Position=U(1,1+inner*(1-e.healthValue));e.healthFill.Size=U(3,inner*e.healthValue)
                e.healthFill.BackgroundColor3=Color3.new(1,1,1)
                e.healthGradient.Color=ColorSequence.new(health:Lerp(Color3.new(1,1,1),.18),health:Lerp(Color3.new(),.15))
                for _,tick in ipairs(e.healthTicks) do tick.node.Position=U(1,1+inner*tick.fraction) end
                e.healthCap.Position=U(barX-1,y+1+inner*(1-e.healthValue));e.healthCap.Size=U(7,1)
                e.healthText.Text=string.format("%d / %d",math.ceil(humanoid.Health),math.ceil(humanoid.MaxHealth))
                e.healthText.TextColor3=Color3.fromRGB(235,235,235)
                e.healthText.AnchorPoint=V(healthLeft and 1 or 0,.5)
                local healthX=healthLeft and math.max(76,barX-4) or math.min(camera.ViewportSize.X-76,barX+9)
                e.healthText.Size=U(74,16);e.healthText.Position=U(healthX,math.clamp(y+1+inner*(1-e.healthValue),8,camera.ViewportSize.Y-8))
                local labelWidth=math.min(camera.ViewportSize.X-8,math.max(e.nameWidth or 100,e.infoWidth or 100))
                local centerX=math.clamp(x+width*.5,labelWidth*.5+4,camera.ViewportSize.X-labelWidth*.5-4)
                local nameOn,weaponOn,distanceOn=options.Name.Value,options.Weapon.Value,options.Distance.Value
                local belowRows=(weaponOn and 1 or 0)+(distanceOn and 1 or 0)
                local nameY,weaponY,distanceY=y-22,y+height+4,y+height+4+(weaponOn and 18 or 0)
                if (nameOn and nameY<2) or weaponY+belowRows*18>camera.ViewportSize.Y-2 then
                    local total=belowRows+(nameOn and 1 or 0)
                    local stack=y+height+4
                    if stack+total*18>camera.ViewportSize.Y-2 then stack=y-total*18-4 end
                    stack=math.clamp(stack,2,camera.ViewportSize.Y-total*18-2)
                    nameY=stack
                    if nameOn then stack+=18 end
                    weaponY=stack
                    if weaponOn then stack+=18 end
                    distanceY=stack
                end
                e.name.Size=U(math.min(labelWidth,e.nameWidth or labelWidth),18);e.name.Position=U(centerX,nameY)
                e.namePlate.Size=e.name.Size;e.namePlate.Position=e.name.Position
                e.weapon.Size=U(labelWidth,16);e.weapon.Position=U(centerX,weaponY)
                e.distance.Size=U(labelWidth,16);e.distance.Position=U(centerX,distanceY)
                if e.tracer.Visible then
                    local from=V(camera.ViewportSize.X*.5,camera.ViewportSize.Y-18)
                    local to=V(x+width*.5,y+height)
                    line(e.tracerShadow,from,to,3);line(e.tracer,from,to,1)
                    e.tracer.BackgroundColor3=tint
                end
            elseif e.arrow.Visible then
                local point,angle=arrowPoint(camera,root.Position)
                e.arrow.Position=U(point.X,point.Y);e.arrow.Rotation=angle;e.arrow.TextColor3=tint
                e.arrowDistance.Size=U(110,16);e.arrowDistance.Position=U(point.X,point.Y+15)
            end
            if options.Chams.Value then
                if not e.highlight then
                    local h
                    if environment.CreateHighlight then
                        h=environment.CreateHighlight(character)
                    else
                        h=Instance.new("Highlight")
                        h.Name="PlayerESP";h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop;h.Parent=highlights
                    end
                    e.highlight=h
                end
                e.highlight.Adornee=character;e.highlight.FillColor=tint;e.highlight.OutlineColor=tint
                e.highlight.FillTransparency=1-options.ChamsOpacity.Value/100;e.highlight.OutlineTransparency=.15
                if environment.UpdateHighlight then environment.UpdateHighlight(e.highlight) end
            else removeHighlight(e) end
        end
    end
    local removing=players.PlayerRemoving:Connect(destroyEntry)
    function renderer:Destroy()
        if self.dead then return end
        self.dead=true;removing:Disconnect();self:Clear();gui:Destroy();highlights:Destroy()
    end
    return renderer
end
-- The preview uses the same ESP renderer with a viewport projection adapter.
-- No preview objects, poses or health values are applied to the real character.
local function createESPPreview(window,page,options,environment)
    environment=environment or {}
    local preview={dead=false,events={},generation=0,yaw=-.24,targetYaw=-.24,
        pitch=0,targetPitch=0,zoom=1,targetZoom=1,distance=24,teammate=false,offscreen=false}
    local U,V=UDim2.fromOffset,Vector2.new
    local function make(class,parent,props)
        local node=Instance.new(class)
        for key,value in pairs(props or {}) do node[key]=value end
        node.Parent=parent
        return node
    end
    local function round(node,radius)
        return make("UICorner",node,{CornerRadius=UDim.new(0,radius)})
    end
    local function outline(node,color,alpha)
        return make("UIStroke",node,{Color=color,Transparency=alpha or 0})
    end
    local function text(parent,name,value,size,color)
        return make("TextLabel",parent,{Name=name,Text=value,TextSize=size,
            TextColor3=color or Color3.fromRGB(235,235,235),BackgroundTransparency=1,
            FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium),
            TextTruncate=Enum.TextTruncate.AtEnd,BorderSizePixel=0})
    end
    local function watch(signal,callback)
        local connection=signal:Connect(callback)
        table.insert(preview.events,connection)
        return connection
    end
    local panel=make("CanvasGroup",nil,{Name="ESPPreview",BackgroundColor3=Color3.fromRGB(4,4,4),
        BorderSizePixel=0,Size=UDim2.new(0,300,1,0),Active=true})
    preview.Panel=panel
    round(panel,14)
    local panelStroke=outline(panel,Color3.fromRGB(54,54,54),.2)
    local background=make("Frame",panel,{Name="Background",Size=UDim2.fromScale(1,1),
        BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1),ZIndex=0})
    round(background,14)
    make("UIGradient",background,{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(7,7,7),Color3.fromRGB(3,3,3))})
    local header=make("Frame",panel,{Name="Header",BackgroundTransparency=1,Size=UDim2.new(1,0,0,58)})
    local tile=make("Frame",header,{BackgroundColor3=Color3.fromRGB(22,22,22),Position=U(16,15),Size=U(29,29),BorderSizePixel=0})
    round(tile,7);outline(tile,Color3.fromRGB(60,60,60),.4)
    local eye=window:CreateIcon(tile,"eye",21,Color3.fromRGB(227,227,227))
    eye.Position=U(4,4)
    local title=text(header,"Title","ESP Preview",16)
    title.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.SemiBold)
    title.TextXAlignment=Enum.TextXAlignment.Left;title.Position=U(56,12);title.Size=UDim2.new(1,-104,0,22)
    local subtitle=text(header,"Subtitle","Your avatar  ·  R6",10,Color3.fromRGB(130,130,130))
    subtitle.TextXAlignment=Enum.TextXAlignment.Left;subtitle.Position=U(57,34);subtitle.Size=UDim2.new(1,-100,0,14)
    local reset=make("TextButton",header,{Name="Reset",Text="",TextSize=25,
        FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json"),TextColor3=Color3.fromRGB(203,203,203),
        BackgroundColor3=Color3.fromRGB(32,32,32),BackgroundTransparency=1,
        Position=UDim2.new(1,-45,0,15),Size=U(29,29),AutoButtonColor=false,BorderSizePixel=0})
    reset.Text=""
    round(reset,7)
    local resetIcon=window:CreateIcon(reset,"rotate-ccw",19,Color3.fromRGB(203,203,203))
    resetIcon.Position=U(5,5)
    make("Frame",panel,{Name="Divider",Position=U(14,58),Size=UDim2.new(1,-28,0,1),
        BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(39,39,39)})
    local stage=make("CanvasGroup",panel,{Name="Stage",BackgroundTransparency=1,Position=U(12,66),
        Size=UDim2.new(1,-24,1,-120),ClipsDescendants=true,BorderSizePixel=0})
    preview.Stage=stage
    local grid=make("Frame",stage,{Name="Grid",Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
    for i=1,10 do
        make("Frame",grid,{BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(150,150,150),
            BackgroundTransparency=.986,Position=UDim2.fromScale(i/11,0),Size=UDim2.new(0,1,1,0)})
    end
    for i=1,14 do
        make("Frame",grid,{BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(150,150,150),
            BackgroundTransparency=.986,Position=UDim2.fromScale(0,i/15),Size=UDim2.new(1,0,0,1)})
    end
    local glow=make("Frame",stage,{Name="StudioGlow",BackgroundColor3=Color3.new(1,1,1),
        BackgroundTransparency=.982,BorderSizePixel=0,Position=UDim2.fromScale(.12,.15),Size=UDim2.fromScale(.76,.7)})
    round(glow,100)
    make("UIGradient",glow,{Rotation=90,Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.45,.15),NumberSequenceKeypoint.new(1,1)})})
    local shadow=make("Frame",stage,{Name="ContactShadow",BackgroundColor3=Color3.new(),
        BackgroundTransparency=.48,BorderSizePixel=0,AnchorPoint=V(.5,.5),
        Position=UDim2.fromScale(.5,.86),Size=UDim2.fromScale(.48,.035)})
    round(shadow,100)
    -- Fixed decoration pool: no instances or tweens are allocated per frame.
    local effects=make("Frame",stage,{Name="Atmosphere",BackgroundTransparency=1,
        Size=UDim2.fromScale(1,1),ZIndex=0,Interactable=false})
    local bloom={}
    for i=1,7 do
        local layer=make("Frame",effects,{Name="Halo",BorderSizePixel=0,AnchorPoint=V(.5,.5),
            BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.994,
            Position=UDim2.fromScale(.5,.46),Size=UDim2.fromScale(.42+i*.075,.42+i*.055)})
        round(layer,1000)
        make("UIGradient",layer,{Rotation=90,Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.45,.25),NumberSequenceKeypoint.new(1,1)})})
        table.insert(bloom,layer)
    end
    local chart=make("CanvasGroup",effects,{Name="AmbientChart",BackgroundTransparency=1,
        Position=UDim2.fromScale(0,.17),Size=UDim2.fromScale(1,.68),GroupTransparency=.22})
    local trace,columns={},{}
    local samples=34
    for i=1,samples do
        local column=make("Frame",chart,{Name="ChartColumn",BackgroundColor3=Color3.new(1,1,1),
            BorderSizePixel=0,BackgroundTransparency=.977,AnchorPoint=V(.5,1)})
        make("UIGradient",column,{Rotation=90,Transparency=NumberSequence.new(.15,1)})
        table.insert(columns,column)
        if i<samples then
            local haze=make("Frame",chart,{Name="TraceBloom",BackgroundColor3=Color3.new(1,1,1),
                BorderSizePixel=0,BackgroundTransparency=.975,AnchorPoint=V(.5,.5)})
            local line=make("Frame",chart,{Name="ChartTrace",BackgroundColor3=Color3.new(1,1,1),
                BorderSizePixel=0,BackgroundTransparency=.81,AnchorPoint=V(.5,.5)})
            round(haze,3);round(line,1)
            table.insert(trace,{line=line,haze=haze})
        end
    end
    local markers={}
    for i=1,3 do
        local halo=make("Frame",chart,{Name="ChartMarkerGlow",BackgroundColor3=Color3.new(1,1,1),
            BackgroundTransparency=.94,BorderSizePixel=0,Size=U(11,11),AnchorPoint=V(.5,.5)})
        round(halo,10)
        local dot=make("Frame",chart,{Name="ChartMarker",BackgroundColor3=Color3.new(1,1,1),
            BackgroundTransparency=.34,BorderSizePixel=0,Size=U(3,3),AnchorPoint=V(.5,.5)})
        round(dot,3);table.insert(markers,{halo=halo,dot=dot,offset=(i-1)/3})
    end
    local sweep=make("Frame",effects,{Name="GridSweep",BackgroundColor3=Color3.new(1,1,1),
        BorderSizePixel=0,BackgroundTransparency=.982,Size=UDim2.new(0,42,1,0)})
    make("UIGradient",sweep,{Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})})
    local motes={}
    for i=1,9 do
        local mote=make("Frame",effects,{Name="Mote",BackgroundColor3=Color3.new(1,1,1),
            BorderSizePixel=0,BackgroundTransparency=.88,Size=U(i%3==0 and 2 or 1,i%3==0 and 2 or 1)})
        round(mote,2);table.insert(motes,{node=mote,phase=i*.61803398875%1,speed=.012+i*.001})
    end
    local floorRing=make("Frame",effects,{Name="FloorRing",BackgroundTransparency=1,
        AnchorPoint=V(.5,.5),Size=UDim2.fromScale(.66,.055)})
    round(floorRing,1000)
    local floorStroke=outline(floorRing,Color3.fromRGB(180,180,180),.9)
    local resetRipple=make("Frame",effects,{Name="ResetRipple",BackgroundTransparency=1,
        AnchorPoint=V(.5,.5),Position=UDim2.fromScale(.5,.5),Visible=false})
    round(resetRipple,1000)
    local rippleStroke=outline(resetRipple,Color3.new(1,1,1),1)
    preview.Effects={Root=effects,Chart=chart,Trace=trace,Columns=columns,Markers=markers,
        Motes=motes,Sweep=sweep,Floor=floorRing,Ripple=resetRipple}
    preview.effectTime=0;preview.effectBudget=1;preview.reveal=0;preview.resetPulse=0
    local function chartHeight(x,t)
        return .49+math.sin(x*7.4+t*.42)*.12
            +math.sin(x*17.2-t*.23)*.035+math.sin(x*3.5+t*.16)*.075
    end
    local function chartLine(node,a,b,thickness)
        local delta=b-a
        node.Position=U((a.X+b.X)*.5,(a.Y+b.Y)*.5)
        node.Size=U(delta.Magnitude+.5,thickness)
        node.Rotation=math.deg(math.atan2(delta.Y,delta.X))
    end
    function preview:UpdateEffects(dt)
        local reduced=window.navReducedMotion
        if not reduced then self.effectTime+=dt end
        self.effectBudget+=dt
        local size=stage.AbsoluteSize/math.max(.01,window.scale.Scale*window.zoom.Scale)
        local accent=window.Accent:Lerp(Color3.new(1,1,1),.45)
        local dirty=self.effectSize~=size or self.effectAccent~=accent or self.effectReduced~=reduced
        if reduced and not dirty then return end
        if self.effectBudget<1/30 and not dirty then return end
        self.effectBudget=0;self.effectSize=size;self.effectReduced=reduced
        local t=reduced and 0 or self.effectTime
        if self.effectAccent~=accent then
            self.effectAccent=accent
            for _,edge in ipairs(trace) do edge.line.BackgroundColor3=accent;edge.haze.BackgroundColor3=accent end
            for _,column in ipairs(columns) do column.BackgroundColor3=accent end
            for _,marker in ipairs(markers) do marker.dot.BackgroundColor3=accent;marker.halo.BackgroundColor3=accent end
            for _,layer in ipairs(bloom) do layer.BackgroundColor3=accent end
            floorStroke.Color=accent;rippleStroke.Color=accent
        end
        local width,height=size.X,size.Y*.68
        local previous
        for i=1,samples do
            local x=(i-1)/(samples-1)
            local point=V(x*width,chartHeight(x,t)*height)
            local column=columns[i]
            column.Position=U(point.X,height*.94)
            column.Size=U(math.max(2,width/(samples-1)-2),math.max(1,height*.94-point.Y))
            if previous then
                chartLine(trace[i-1].line,previous,point,1)
                chartLine(trace[i-1].haze,previous,point,4)
            end
            previous=point
        end
        for _,marker in ipairs(markers) do
            local x=(marker.offset+t*.035)%1
            local point=U(x*width,chartHeight(x,t)*height)
            marker.dot.Position=point;marker.halo.Position=point
            marker.halo.BackgroundTransparency=.94+.025*math.sin(t*1.1+marker.offset*6)
        end
        sweep.Position=UDim2.new((t*.035)%1,-42,0,0)
        for i,mote in ipairs(motes) do
            local x=(mote.phase+.025*math.sin(t*.18+i))%1
            local y=(mote.phase*1.7-t*mote.speed)%1
            mote.node.Position=UDim2.fromScale(x,y)
            mote.node.BackgroundTransparency=.87+.09*(.5+.5*math.sin(t*.7+i))
        end
        local energy=self.dragging and 1 or self.hovered and .6 or .15
        local breath=reduced and 0 or math.sin(t*.7)*.0015
        for i,layer in ipairs(bloom) do
            layer.BackgroundTransparency=.993-i*.00045-energy*.0018+breath
        end
        floorStroke.Transparency=.91+(reduced and 0 or .025*math.sin(t*.8))
    end
    local function viewport(name,z)
        return make("ViewportFrame",stage,{Name=name,BackgroundTransparency=1,BorderSizePixel=0,
            Size=UDim2.fromScale(1,1),Ambient=Color3.fromRGB(169,173,181),
            LightColor=Color3.fromRGB(255,248,236),LightDirection=Vector3.new(-.55,-.8,-.6),ZIndex=z})
    end
    local rimViewport=viewport("ChamsOutline",1)
    local baseViewport=viewport("Avatar",2)
    local fillViewport=viewport("ChamsFill",3)
    rimViewport.Visible=false;fillViewport.Visible=false
    preview.Viewport=baseViewport
    local world=make("WorldModel",baseViewport,{Name="PreviewWorld"})
    local camera=make("Camera",baseViewport,{Name="PreviewCamera",FieldOfView=38})
    baseViewport.CurrentCamera=camera;rimViewport.CurrentCamera=camera;fillViewport.CurrentCamera=camera
    local overlay=make("Frame",stage,{Name="ESPOverlay",BackgroundTransparency=1,
        BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=4})
    local capture=make("TextButton",stage,{Name="OrbitInput",Text="",BackgroundTransparency=1,
        Size=UDim2.fromScale(1,1),AutoButtonColor=false,Selectable=false,ZIndex=8,Active=true})
    local status=text(stage,"Status","Loading your avatar…",12,Color3.fromRGB(165,165,165))
    status.Position=UDim2.fromScale(0,.46);status.Size=UDim2.new(1,0,0,34);status.ZIndex=9
    local footer=make("Frame",panel,{Name="Footer",BackgroundTransparency=1,
        Position=UDim2.new(0,14,1,-43),Size=UDim2.new(1,-28,0,30)})
    local hint=text(footer,"Hint","Drag to rotate  ·  Scroll to zoom",10,Color3.fromRGB(118,118,118))
    hint.Position=U(0,0);hint.Size=UDim2.new(1,0,0,15)
    local stateLabel=text(footer,"State","",10,Color3.fromRGB(152,152,152))
    stateLabel.Position=U(0,16);stateLabel.Size=UDim2.new(1,0,0,14)
    preview.StateLabel=stateLabel
    local playerRemoving=Instance.new("BindableEvent")
    local actor={Name=me.Name,DisplayName=me.DisplayName}
    function actor:GetAttribute(name)
        if name=="EnvironmentID" then return "AetherisPreview" end
        if name=="TeamID" then return preview.teammate and "Observer" or "PreviewEnemy" end
    end
    local observer={}
    local observerRoot={Position=Vector3.zero}
    observer.Character={FindFirstChild=function(_,name) return name=="HumanoidRootPart" and observerRoot or nil end}
    function observer:GetAttribute(name)
        return name=="EnvironmentID" and "AetherisPreview" or name=="TeamID" and "Observer" or nil
    end
    local roster={PlayerRemoving=playerRemoving.Event,GetPlayers=function() return {actor} end}
    local fighters={_player_to_fighter={[actor]={}}}
    local projection={ViewportSize=V(276,400),CFrame=CFrame.identity}
    function projection:WorldToViewportPoint(position)
        local p=self.CFrame:PointToObjectSpace(position)
        local depth=-p.Z
        local focal=self.ViewportSize.Y/(2*math.tan(math.rad(camera.FieldOfView*.5)))
        local x=self.ViewportSize.X*.5+p.X*focal/math.max(.001,depth)
        local y=self.ViewportSize.Y*.5-p.Y*focal/math.max(.001,depth)
        return Vector3.new(x,y,depth),depth>0 and x>=0 and y>=0 and x<=self.ViewportSize.X and y<=self.ViewportSize.Y
    end
    preview.Projection=projection
    local function sanitize(model,silhouette)
        for _,node in ipairs(model:GetDescendants()) do
            if node:IsA("BaseScript") or node:IsA("ModuleScript") or node:IsA("Tool") or node:IsA("Sound")
                or node:IsA("ParticleEmitter") or node:IsA("Trail") or node:IsA("Beam") then
                node:Destroy()
            elseif node:IsA("BasePart") then
                node.Anchored=true;node.CanCollide=false;node.CanTouch=false;node.CanQuery=false
                node.CastShadow=false
                if silhouette then
                    node.Color=Color3.new(1,1,1);node.Material=Enum.Material.SmoothPlastic
                    node.Reflectance=0
                    if node:IsA("MeshPart") then node.TextureID="" end
                end
            elseif silhouette and (node:IsA("Decal") or node:IsA("Texture") or node:IsA("SurfaceAppearance")
                or node:IsA("Shirt") or node:IsA("Pants") or node:IsA("ShirtGraphic")) then
                node:Destroy()
            elseif silhouette and node:IsA("SpecialMesh") then node.TextureId="";node.VertexColor=Vector3.one end
        end
        local humanoid=model:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
            humanoid.AutoRotate=false
        end
    end
    local function hideChams()
        rimViewport.Visible=false;fillViewport.Visible=false
    end
    local function createHighlight()
        local handle={}
        function handle:Destroy() hideChams() end
        return handle
    end
    local function updateHighlight(handle)
        if not preview.rim or not preview.fill then hideChams() return end
        rimViewport.Visible=true;fillViewport.Visible=true
        fillViewport.ImageTransparency=handle.FillTransparency
        rimViewport.ImageTransparency=handle.OutlineTransparency
        if preview.chamsColor~=handle.FillColor then
            preview.chamsColor=handle.FillColor
            for _,model in ipairs({preview.rim,preview.fill}) do
                for _,node in ipairs(model:GetDescendants()) do
                    if node:IsA("BasePart") then node.Color=handle.FillColor end
                end
            end
        end
    end
    local renderer=createPlayerESP(options,{Window=window,Players=roster,LocalPlayer=observer,
        FighterController=fighters,Workspace={CurrentCamera=projection},OverlayParent=overlay,
        HighlightParent=world,CreateHighlight=createHighlight,UpdateHighlight=updateHighlight})
    preview.Renderer=renderer;preview.Actor=actor
    function preview:IsVisible()
        return not self.dead and not window.dead and window.gui.Enabled and window.visible
            and not window.minimized and window.current==page
    end
    function preview:Reset()
        self.targetYaw=-.24;self.targetPitch=0;self.targetZoom=1
        self.offscreen=false;self.teammate=false;self.distance=24;self.healthRatio=nil;self.dragging=nil
        self.resetPulse=1
    end
    function preview:Rotate(dx,dy)
        self.targetYaw+=dx*.009
        self.targetPitch=math.clamp(self.targetPitch+dy*.003,-.25,.25)
    end
    function preview:Zoom(delta)
        self.targetZoom=math.clamp(self.targetZoom-delta*.09,.8,1.6)
    end
    function preview:LoadAvatar()
        self.generation+=1
        local generation=self.generation
        status.Visible=true;status.Text="Loading your avatar…"
        task.spawn(function()
            local description
            local ok,model=pcall(function()
                if environment.AvatarFactory then return environment.AvatarFactory() end
                local humanoid=me.Character and me.Character:FindFirstChildOfClass("Humanoid")
                description=humanoid and humanoid:GetAppliedDescription()
                    or players:GetHumanoidDescriptionFromUserIdAsync(me.UserId)
                return players:CreateHumanoidModelFromDescriptionAsync(description,Enum.HumanoidRigType.R6)
            end)
            if description then description:Destroy() end
            if self.dead or generation~=self.generation then if ok and model then model:Destroy() end return end
            if not ok or not model or not model:FindFirstChild("HumanoidRootPart") then
                if ok and model then model:Destroy() end
                status.Text="Avatar unavailable\nUse reset to retry";status.Visible=true
                warn("Aetheris ESP preview: avatar could not be loaded.",model)
                return
            end
            sanitize(model,false)
            renderer:Clear()
            if self.model then self.model:Destroy() end
            if self.rim then self.rim:Destroy() end
            if self.fill then self.fill:Destroy() end
            model.Name="LocalPlayerR6"
            model:PivotTo(CFrame.identity)
            model.Parent=world
            self.model=model;actor.Character=model
            local bounds,size=model:GetBoundingBox()
            self.floorY=bounds.Position.Y-size.Y*.5
            self.center=bounds.Position;self.baseDistance=math.max(size.Y/(2*math.tan(math.rad(19)))*1.75,size.X*2.15)
            self.rim=model:Clone();self.fill=model:Clone()
            sanitize(self.rim,true);sanitize(self.fill,true)
            self.rim.Parent=rimViewport;self.fill.Parent=fillViewport
            self.rim:ScaleTo(model:GetScale()*1.014)
            self.chamsColor=nil
            status.Visible=false
            self:Reset()
        end)
    end
    function preview:Update(dt)
        if self.dead then return end
        if not self:IsVisible() then
            self.dragging=nil
            if self.active then renderer:Clear();hideChams() end
            self.active=false;self.reveal=0;self.hovered=false
            stage.GroupTransparency=1
            return
        end
        if not self.active then self.effectBudget=1 end
        self.active=true
        dt=math.clamp(dt or 1/60,0,.1)
        local reduced=window.navReducedMotion
        self.reveal=reduced and 1 or self.reveal+(1-self.reveal)*(1-math.exp(-dt*13))
        if self.reveal>.999 then self.reveal=1 end
        stage.GroupTransparency=1-self.reveal
        stage.Position=U(12,66+9*(1-self.reveal))
        self:UpdateEffects(dt)
        panelStroke.Transparency=self.hovered and .05 or .2
        if self.resetPulse>0 then
            self.resetPulse=reduced and 0 or math.max(0,self.resetPulse-dt*1.8)
            local progress=1-self.resetPulse
            resetRipple.Visible=self.resetPulse>0
            resetRipple.Size=U(projection.ViewportSize.X*(.15+progress*.9),projection.ViewportSize.Y*(.12+progress*.7))
            rippleStroke.Transparency=1-self.resetPulse*.08
        else resetRipple.Visible=false end
        local follow=window.navReducedMotion and 1 or 1-math.exp(-dt*15)
        self.yaw+=(self.targetYaw-self.yaw)*follow
        self.pitch+=(self.targetPitch-self.pitch)*follow
        self.zoom+=(self.targetZoom-self.zoom)*follow
        local effective=math.max(.01,window.scale.Scale*window.zoom.Scale)
        projection.ViewportSize=stage.AbsoluteSize/effective
        if self.model then
            local t=self.effectTime
            local idle=reduced and 0 or math.sin(t*1.25)*.025
            local idleYaw=(reduced or self.dragging) and 0 or math.sin(t*.55)*.022
            local idlePitch=(reduced or self.dragging) and 0 or math.sin(t*.8)*.006
            local pose=CFrame.new(0,idle,0)*CFrame.Angles(self.pitch+idlePitch,self.yaw+idleYaw,0)
            self.model:PivotTo(pose)
            if options.Enabled.Value and options.Chams.Value then self.rim:PivotTo(pose);self.fill:PivotTo(pose) end
            local center=self.center+Vector3.new(0,idle,0)
            local shift=self.offscreen and self.baseDistance*1.5 or 0
            camera.CFrame=CFrame.lookAt(center+Vector3.new(shift,.2,-self.baseDistance*self.zoom),center+Vector3.new(shift,0,0))
            projection.CFrame=camera.CFrame
            local floor=projection:WorldToViewportPoint(Vector3.new(0,(self.floorY or -2.5)+idle,0))
            shadow.Position=U(floor.X,floor.Y+3)
            shadow.Size=U(projection.ViewportSize.X*.55/self.zoom,math.max(5,projection.ViewportSize.Y*.025/self.zoom))
            floorRing.Position=U(floor.X,floor.Y+3)
            floorRing.Size=U(projection.ViewportSize.X*.7/self.zoom,projection.ViewportSize.Y*.05/self.zoom)
            local root=self.model.HumanoidRootPart
            observerRoot.Position=root.Position+Vector3.new(0,0,self.distance)
            local humanoid=self.model:FindFirstChildOfClass("Humanoid")
            local realHumanoid=me.Character and me.Character:FindFirstChildOfClass("Humanoid")
            humanoid.MaxHealth=realHumanoid and realHumanoid.MaxHealth or 100
            humanoid.Health=self.healthRatio and humanoid.MaxHealth*self.healthRatio or (realHumanoid and realHumanoid.Health or humanoid.MaxHealth)
            local fighter=fighterController and fighterController.LocalFighter
            fighters._player_to_fighter[actor].EquippedItem=fighter and fighter.EquippedItem
            renderer:Update(dt)
        end
        stateLabel.Text=not options.Enabled.Value and "ESP disabled"
            or (self.teammate and options.TeamCheck.Value and "Hidden by team check")
            or (self.distance>options.Range.Value and "Hidden by max distance") or "Previewing current settings"
    end
    watch(capture.MouseEnter,function() preview.hovered=true end)
    watch(capture.MouseLeave,function() preview.hovered=false end)
    watch(reset.Activated,function() preview:Reset();if not preview.model then preview:LoadAvatar() end end)
    watch(reset.MouseEnter,function() window:animate(reset,{BackgroundTransparency=.15,Rotation=-20},.14) end)
    watch(reset.MouseLeave,function() window:animate(reset,{BackgroundTransparency=1,Rotation=0},.2) end)
    watch(capture.InputBegan,function(i)
        if not preview:IsVisible() or window.blurred then return end
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            preview.dragging={input=i,position=V(i.Position.X,i.Position.Y)}
        end
    end)
    watch(capture.InputChanged,function(i)
        if i.UserInputType==Enum.UserInputType.MouseWheel and preview:IsVisible() then preview:Zoom(i.Position.Z) end
    end)
    watch(input.InputChanged,function(i)
        local drag=preview.dragging
        if not drag or not preview:IsVisible() then return end
        if i==drag.input or (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then
            local position=V(i.Position.X,i.Position.Y)
            local delta=(position-drag.position)/math.max(.01,window.scale.Scale*window.zoom.Scale)
            preview:Rotate(delta.X,delta.Y);drag.position=position
        end
    end)
    watch(input.InputEnded,function(i)
        if preview.dragging and (i==preview.dragging.input or i.UserInputType==Enum.UserInputType.MouseButton1) then preview.dragging=nil end
    end)
    watch(input.WindowFocusReleased,function() preview.dragging=nil end)
    if not environment.AvatarFactory then
        watch(me.CharacterAppearanceLoaded,function() preview:LoadAvatar() end)
        watch(me.CharacterAdded,function(character)
            local generation=preview.generation
            task.spawn(function()
                local humanoid=character:WaitForChild("Humanoid",10)
                if humanoid and not preview.dead and generation==preview.generation then preview:LoadAvatar() end
            end)
        end)
    end
    function preview:Destroy()
        if self.dead then return end
        self.dead=true;self.generation+=1;self.dragging=nil
        for _,event in ipairs(self.events) do event:Disconnect() end
        table.clear(self.events)
        if self.Dock then self.Dock:Destroy() end
        renderer:Destroy();playerRemoving:Destroy();panel:Destroy()
    end
    preview.Dock=window:AttachPanel(panel,{Page=page,Width=300,MinWidth=240,Gap=14})
    preview:LoadAvatar()
    return preview
end

local espPreview = createESPPreview(Window,Tabs.Player,espOptions)
Window.ESPPreview=espPreview
local espRenderer = createPlayerESP(espOptions)
espOptions.Enabled:OnChanged(function(enabled) if not enabled then espRenderer:Clear() end end)
espOptions.TeamCheck:OnChanged(function() espRenderer:Clear() end)
espOptions.Chams:OnChanged(function(enabled) if not enabled then espRenderer:ClearHighlights() end end)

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
    espPreview:Update(dt)
    espRenderer:Update(dt)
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
    espPreview:Destroy()
    espRenderer:Destroy()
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

local function createWeaponFeatures(window,tabs)
    local r={alive=true,events={},states={},patches={},revision=0,transient={},world={},lastTick=0}
    local c={}
    r.controls=c
    local function call(fn,...)
        local identity=type(getthreadidentity)=="function" and getthreadidentity() or nil
        local out=table.pack(pcall(fn,...))
        if identity and type(setthreadidentity)=="function" then setthreadidentity(identity) end
        if not out[1] then error(out[2],0) end
        return table.unpack(out,2,out.n)
    end
    local function load(instance) if instance then local ok,v=pcall(require,instance) if ok then return v end end end
    local ps=me.PlayerScripts
    local rs=game:GetService("ReplicatedStorage")
    local mechanics=load(ps.Controllers:FindFirstChild("MechanicsController"))
    local duelController=load(ps.Controllers:FindFirstChild("DuelController"))
    local itemLibrary=load(rs.Modules:FindFirstChild("ItemLibrary"))
    local duelLibrary=load(rs.Modules:FindFirstChild("DuelLibrary"))
    local trajectoryClass=load(ps.Modules:FindFirstChild("TrajectoryVisual"))
    local lighting=game:GetService("Lighting")
    local function connect(signal,fn) local connection=signal:Connect(fn) table.insert(r.events,connection) return connection end
    local function patch(target,key,make,bag)
        if not target or type(target[key])~="function" then return end
        local previous,original=rawget(target,key),target[key]
        local wrapper=make(function(...) return call(original,...) end)
        target[key]=wrapper
        table.insert(bag or r.patches,function() if rawget(target,key)==wrapper then target[key]=previous end end)
    end
    local function restore(bag) for i=#bag,1,-1 do pcall(bag[i]) end table.clear(bag) end
    local gun=tabs.Aimbot:AddRightSection("Gun mods","crosshair")
    c.InfiniteAmmo=gun:AddToggle("WeaponInfiniteAmmo",{Text="Infinite ammo",Default=false,Save=false,Tooltip="Unavailable. Magazine ammunition is controlled by the server."})
    c.InfiniteAmmo:SetDisabled(true)
    c.InfiniteAmmo:OnChanged(function(on)
        if on then c.InfiniteAmmo:SetValue(false) window:Notify("Infinite ammo unavailable","The client cannot grant server-owned magazine ammunition.",4) end
    end)
    c.NoRecoil=gun:AddToggle("WeaponNoRecoil",{Text="No recoil",Default=false})
    c.NoSpread=gun:AddToggle("WeaponNoSpread",{Text="No spread",Default=false})
    c.RapidFire=gun:AddToggle("WeaponRapidFire",{Text="Rapid fire",Default=false,Tooltip="Changes the local firing interval. The server may enforce its weapon rate."})
    c.FireRate=gun:AddSlider("WeaponFireRate",{Text="Fire rate",Min=1,Max=50,Default=25,Suffix=" shots/s"})
    c.AutoReload=gun:AddToggle("WeaponAutoReload",{Text="Auto reload",Default=false})
    c.FullAuto=gun:AddToggle("WeaponFullAuto",{Text="Force full auto",Default=false})
    c.InstantScope=gun:AddToggle("WeaponInstantScope",{Text="Instant scope",Default=false})
    c.AimSpeed=gun:AddToggle("WeaponAimSpeed",{Text="Aim speed mod",Default=false})
    c.AimSpeedValue=gun:AddSlider("WeaponAimSpeedValue",{Text="Aim speed",Min=50,Max=500,Default=300,Suffix="%"})
    local melee=tabs.Aimbot:AddRightSection("Melee mods","activity")
    c.NoMeleeCooldown=melee:AddToggle("WeaponNoMeleeCooldown",{Text="No melee cooldown",Default=false})
    c.Dash=melee:AddToggle("WeaponDashCooldown",{Text="Dash cooldown",Default=false})
    c.DashMultiplier=melee:AddSlider("WeaponDashMultiplier",{Text="Cooldown multiplier",Min=0,Max=1,Default=.25,Rounding=2})
    c.InstantGrenade=melee:AddToggle("WeaponInstantGrenade",{Text="Instant grenade explode",Default=false,Tooltip="Requests a 0.01-second remaining grenade fuse. Server validation may reject the request."})
    c.InfiniteJumps=melee:AddToggle("WeaponInfiniteDoubleJumps",{Text="Infinite double jumps",Default=false})
    local bullets=tabs.Weapons:AddLeftSection("Bullet visuals","crosshair")
    c.Tracers=bullets:AddToggle("BulletTracers",{Text="Bullet tracers",Default=false})
    c.TracerLife=bullets:AddSlider("BulletTracerLifetime",{Text="Lifetime",Min=.5,Max=5,Default=1.5,Rounding=1,Suffix="s"})
    c.TracerWidth=bullets:AddSlider("BulletTracerWidth",{Text="Width",Min=.01,Max=.3,Default=.05,Rounding=2})
    c.TracerColor=bullets:AddColorPicker("BulletTracerColor",{Text="Tracer color",Default=Color3.new(1,1,1)})
    c.HitMarkers=bullets:AddToggle("BulletHitMarkers",{Text="Bullet hit markers",Default=false})
    c.HitNotification=bullets:AddToggle("BulletHitNotification",{Text="Hit notification",Default=false})
    c.Trajectory=bullets:AddToggle("GrenadeTrajectory",{Text="Grenade trajectory",Default=false})
    c.TrajectoryTime=bullets:AddSlider("GrenadeTrajectoryTime",{Text="Max time",Min=2,Max=10,Default=5,Rounding=1,Suffix="s"})
    local light=tabs.World:AddLeftSection("Lighting","sun")
    c.Fullbright=light:AddToggle("WorldFullbright",{Text="Fullbright",Default=false})
    c.Ambient=light:AddToggle("WorldAmbient",{Text="Custom ambient",Default=false})
    c.AmbientColor=light:AddColorPicker("WorldAmbientColor",{Text="Ambient color",Default=Color3.fromRGB(160,160,180)})
    c.Exposure=light:AddToggle("WorldExposure",{Text="Custom exposure",Default=false})
    c.ExposureValue=light:AddSlider("WorldExposureValue",{Text="Exposure",Min=-3,Max=3,Default=0,Rounding=1})
    c.Time=light:AddToggle("WorldTime",{Text="Custom time",Default=false})
    c.TimeValue=light:AddSlider("WorldTimeValue",{Text="Time of day",Min=0,Max=24,Default=14,Rounding=1})
    local atmosphere=tabs.World:AddRightSection("Atmosphere","layers")
    c.NoFog=atmosphere:AddToggle("WorldNoFog",{Text="No fog",Default=false})
    c.NoAtmosphere=atmosphere:AddToggle("WorldNoAtmosphere",{Text="No atmosphere",Default=false})
    c.NoBloom=atmosphere:AddToggle("WorldNoBloom",{Text="No bloom",Default=false})
    c.NoSunRays=atmosphere:AddToggle("WorldNoSunRays",{Text="No sun rays",Default=false})
    c.NoDOF=atmosphere:AddToggle("WorldNoDOF",{Text="No depth of field",Default=false})
    c.NoBlur=atmosphere:AddToggle("WorldNoBlur",{Text="No blur",Default=false})
    local grade=tabs.World:AddRightSection("Color grading","palette")
    c.Grade=grade:AddToggle("WorldColorGrade",{Text="Color grading",Default=false})
    c.Tint=grade:AddColorPicker("WorldTint",{Text="Tint",Default=Color3.new(1,1,1)})
    c.Saturation=grade:AddSlider("WorldSaturation",{Text="Saturation",Min=-1,Max=1,Default=0,Rounding=2})
    c.Contrast=grade:AddSlider("WorldContrast",{Text="Contrast",Min=-1,Max=1,Default=0,Rounding=2})
    local mapNames,weaponNames={"Any"},{}
    for name in pairs(duelLibrary and duelLibrary.Maps or {}) do if type(name)=="string" then table.insert(mapNames,name) end end
    table.sort(mapNames,function(a,b) if a==b then return false elseif a=="Any" then return true elseif b=="Any" then return false end return a<b end)
    for name in pairs(itemLibrary and itemLibrary.Items or {}) do if type(name)=="string" then table.insert(weaponNames,name) end end
    table.sort(weaponNames)
    local queue=window.PlayerRuntime.sections.Queue
    c.AutoPickMap=queue:AddToggle("AutoPickMap",{Text="Auto pick map",Default=false})
    c.PickMap=queue:AddDropdown("AutoPickMapChoice",{Text="Preferred map",Values=mapNames,Default="Any",Tooltip="Chooses this map when offered, with an available-map fallback."})
    local bans=tabs.RagePlayer:AddRightSection("Auto ban","close")
    local banMaps={}
    for _,name in ipairs(mapNames) do if name~="Any" then table.insert(banMaps,name) end end
    c.AutoBan=bans:AddToggle("AutoBan",{Text="Auto ban",Default=false})
    c.BanMaps=bans:AddDropdown("AutoBanMaps",{Text="Maps",Values=banMaps,Multi=true,Default={}})
    c.BanWeapons=bans:AddDropdown("AutoBanWeapons",{Text="Weapons",Values=weaponNames,Multi=true,Default={}})
    local visualFolder=Instance.new("Folder")
    visualFolder.Name="AetherisBulletVisuals"
    visualFolder.Parent=workspace
    r.visualFolder=visualFolder
    local marker=Instance.new("Frame")
    marker.Name="AetherisBulletHitMarker"
    marker.AnchorPoint=Vector2.new(.5,.5)
    marker.Position=UDim2.fromScale(.5,.5)
    marker.Size=UDim2.fromOffset(18,18)
    marker.BackgroundTransparency=1
    marker.Visible=false
    marker.ZIndex=20
    marker.Parent=window.gui
    for _,angle in ipairs({45,-45}) do
        local line=Instance.new("Frame")
        line.AnchorPoint=Vector2.new(.5,.5)
        line.Position=UDim2.fromScale(.5,.5)
        line.Size=UDim2.fromOffset(17,2)
        line.Rotation=angle
        line.BorderSizePixel=0
        line.ZIndex=20
        line.BackgroundColor3=Color3.new(1,1,1)
        line.Parent=marker
    end
    function r:Line(startPosition,endPosition)
        if not self.alive or (endPosition-startPosition).Magnitude<.01 then return end
        local part=Instance.new("Part")
        part.Name="Tracer"
        part.Size=Vector3.one*.05
        part.CFrame=CFrame.new(startPosition)
        part.Anchored=true
        part.CanCollide=false part.CanTouch=false part.CanQuery=false
        part.Transparency=1
        part.Parent=visualFolder
        local a=Instance.new("Attachment") a.Parent=part
        local b=Instance.new("Attachment") b.Position=endPosition-startPosition b.Parent=part
        local beam=Instance.new("Beam")
        beam.Attachment0=a beam.Attachment1=b
        beam.Width0=c.TracerWidth.Value beam.Width1=c.TracerWidth.Value
        beam.FaceCamera=true beam.LightEmission=1
        beam.Color=ColorSequence.new(c.TracerColor.Value)
        beam.Parent=part
        table.insert(self.transient,{object=part,expires=os.clock()+c.TracerLife.Value})
        if #self.transient>180 then table.remove(self.transient,1).object:Destroy() end
        return part
    end
    function r:ConfirmedHit()
        if c.HitMarkers.Value then self.hitUntil=os.clock()+.2 end
        if c.HitNotification.Value and os.clock()-(self.lastHitNotice or 0)>.18 then
            self.lastHitNotice=os.clock()
            window:Notify("Hit","Hit confirmed.",1.2)
        end
    end
    function r:BuildInfo(base)
        local active=c.NoRecoil.Value or c.NoSpread.Value or c.RapidFire.Value or c.FullAuto.Value
            or c.InstantScope.Value or c.AimSpeed.Value or c.NoMeleeCooldown.Value or c.Dash.Value
        if not active then return base end
        local info=table.clone(base)
        local gunType=type(base.ShootCooldown)=="number"
        if gunType then
            if c.NoRecoil.Value then
                info.ShootRecoil=0
                for _,key in ipairs({"ShootCameraDisplacementRecoil","ShootCameraDisplacementRecoilWhileAiming"}) do
                    if typeof(base[key])=="Vector2" then info[key]=Vector2.zero
                    elseif typeof(base[key])=="Vector3" then info[key]=Vector3.zero
                    elseif type(base[key])=="number" then info[key]=0 end
                end
            end
            if c.NoSpread.Value then
                for _,key in ipairs({"ShootSpread","ShootSpreadPerVelocityUnit","ShootSpreadPerVelocityLimit","QuickShotSpread","AimSpreadMultiplier"}) do info[key]=0 end
            end
            if c.RapidFire.Value then
                info.ShootCooldown=math.min(base.ShootCooldown,1/c.FireRate.Value)
                if type(base.BurstCooldown)=="number" then info.BurstCooldown=math.min(base.BurstCooldown,1/c.FireRate.Value) end
            end
            if c.FullAuto.Value then
                info.InputSpammingEnabled=type(base.InputSpammingEnabled)=="table" and table.clone(base.InputSpammingEnabled) or {}
                info.InputSpammingEnabled.StartShooting=0
            end
            if c.InstantScope.Value then info.AimSpeed=1000
            elseif c.AimSpeed.Value then info.AimSpeed=(base.AimSpeed or 1)*c.AimSpeedValue.Value/100 end
        end
        if c.NoMeleeCooldown.Value and type(base.AttackCooldown)=="number" then
            info.AttackCooldown=.01
            if type(base.HeavyAttackCooldown)=="number" then info.HeavyAttackCooldown=.01 end
            if type(base.BurstCooldown)=="number" then info.BurstCooldown=.01 end
        end
        if c.Dash.Value then
            for key,value in pairs(base) do
                if type(key)=="string" and type(value)=="number" and key:lower():find("dash",1,true) and key:lower():find("cooldown",1,true) then info[key]=value*c.DashMultiplier.Value end
            end
        end
        return info
    end
    function r:UpdateInfo(state)
        if state.revision==self.revision then return end
        if state.item.Info~=state.original and state.item.Info~=state.modified then state.original=state.item.Info end
        local info=self:BuildInfo(state.original)
        state.modified=info~=state.original and info or nil
        state.item.Info=info
        state.revision=self.revision
        if c.NoMeleeCooldown.Value and type(info.AttackCooldown)=="number" then state.item._attack_cooldown=0 end
    end
    function r:UnbindItem(item,state)
        restore(state.patches)
        if item.Info==state.modified then item.Info=state.original end
        self.states[item]=nil
    end
    function r:BindItem(item)
        if self.states[item] or type(item.Info)~="table" then return end
        local state={item=item,original=item.Info,patches={},revision=-1}
        self.states[item]=state
        patch(item,"_Recoil",function(original)
            return function(self,...)
                if r.alive and c.NoRecoil.Value and type(state.original.ShootCooldown)=="number" then return end
                return original(self,...)
            end
        end,state.patches)
        patch(item,"_Tracers",function(original)
            return function(self,data,...)
                if r.alive and c.Tracers.Value and type(data)=="table" and self.ViewModel and type(self.ViewModel.GetMuzzlePosition)=="function" then
                    local origin=call(self.ViewModel.GetMuzzlePosition,self.ViewModel)
                    if typeof(origin)=="Vector3" then
                        for i,hit in ipairs(data.RaycastResults or {}) do
                            if i>16 then break end
                            if typeof(hit.Position)=="Vector3" then r:Line(hit.StartPosition or origin,hit.Position) end
                        end
                    end
                end
                return original(self,data,...)
            end
        end,state.patches)
        patch(item,"_FinishThrow",function(original)
            return function(self,...)
                local out=table.pack(original(self,...))
                if r.alive and c.InstantGrenade.Value and self.Name=="Grenade" and out[1]~=nil then out[2]=.01 end
                return table.unpack(out,1,out.n)
            end
        end,state.patches)
        self:UpdateInfo(state)
    end
    for _,control in ipairs({c.NoRecoil,c.NoSpread,c.RapidFire,c.FireRate,c.FullAuto,c.InstantScope,c.AimSpeed,c.AimSpeedValue,c.NoMeleeCooldown,c.Dash,c.DashMultiplier}) do
        control:OnChanged(function() r.revision+=1 for _,state in pairs(r.states) do r:UpdateInfo(state) end end)
    end
    patch(mechanics,"DoubleJumpRequest",function(original)
        return function(self,...)
            if r.alive and c.InfiniteJumps.Value and self.LocalFighter and not call(self.LocalFighter.IsGrounded,self.LocalFighter) then
                if os.clock()-(r.lastJump or 0)>.12 then r.lastJump=os.clock() return call(self.DoubleJump,self) end
                return
            end
            return original(self,...)
        end
    end)
    function r:ClearTrajectory()
        if self.trajectory then pcall(call,self.trajectory.Destroy,self.trajectory) self.trajectory=nil end
    end
    function r:UpdateTrajectory(item,fighter)
        local info=item and item.Info
        if not c.Trajectory.Value or not fighter or not fighter.Entity or not fighter.Entity.RootPart
            or not info or type(info.ThrowForceMax)~="number"
            or type(item._GetThrowCameraCFrame)~="function" or not trajectoryClass then self:ClearTrajectory() return end
        local whitelist=call(fighter.GetRaycastWhitelist,fighter,true)
        local frame=call(item._GetThrowCameraCFrame,item,whitelist,nil,true)
        if typeof(frame)~="CFrame" then return end
        if not self.trajectory then self.trajectory=call(trajectoryClass.new,64) end
        local charge=item._is_throwing and math.clamp((tick()-item._is_throwing)/(info.ThrowMaxChargeTime or 1),0,1) or 1
        local minimum,maximum=info.ThrowForceMin or info.ThrowForceMax,info.ThrowForceMax
        local gravity=info.ThrowGravity or 1
        if item._throw_type=="Lob" then
            minimum,maximum=info.LobForceMin or minimum,info.LobForceMax or maximum
            gravity=info.LobGravity or gravity
        end
        local lifetime=c.TrajectoryTime.Value
        local fuse=item._cook_detonate_delay and item._is_throwing and item._is_throwing+item._cook_detonate_delay-tick() or info.DetonateDelay
        if fuse then lifetime=math.min(lifetime,math.max(.01,fuse)) end
        if c.InstantGrenade.Value and item.Name=="Grenade" then lifetime=.01 end
        call(self.trajectory.Update,self.trajectory,frame.Position,frame.LookVector*(minimum+(maximum-minimum)*charge),
            workspace.Gravity*.5*gravity,lifetime/63,whitelist,lifetime)
    end
    c.Trajectory:OnChanged(function(enabled) if not enabled then r:ClearTrajectory() end end)
    c.Tracers:OnChanged(function(enabled)
        if not enabled then for _,entry in ipairs(r.transient) do entry.object:Destroy() end table.clear(r.transient) end
    end)
    local function same(a,b)
        if type(a)=="number" and type(b)=="number" then return math.abs(a-b)<.0001 end
        if typeof(a)=="Color3" and typeof(b)=="Color3" then return math.abs(a.R-b.R)+math.abs(a.G-b.G)+math.abs(a.B-b.B)<.0001 end
        return a==b
    end
    function r:RestoreWorldEntry(object,key,entry)
        if entry.connection then entry.connection:Disconnect() end
        pcall(function() if same(object[key],entry.last) then object[key]=entry.original end end)
    end
    function r:SyncWorld()
        local wanted={}
        local function want(object,key,value)
            wanted[object]=wanted[object] or {}
            wanted[object][key]=value
        end
        if c.Fullbright.Value then want(lighting,"Brightness",3) want(lighting,"Ambient",Color3.new(1,1,1)) want(lighting,"OutdoorAmbient",Color3.new(1,1,1)) end
        if c.Ambient.Value then want(lighting,"Ambient",c.AmbientColor.Value) want(lighting,"OutdoorAmbient",c.AmbientColor.Value) end
        if c.Exposure.Value then want(lighting,"ExposureCompensation",c.ExposureValue.Value) end
        if c.Time.Value then want(lighting,"ClockTime",c.TimeValue.Value%24) end
        if c.NoFog.Value then want(lighting,"FogStart",0) want(lighting,"FogEnd",1000000) end
        for _,object in ipairs(lighting:GetDescendants()) do
            if object:IsA("Atmosphere") and c.NoAtmosphere.Value then want(object,"Density",0) want(object,"Haze",0)
            elseif object:IsA("BloomEffect") and c.NoBloom.Value
                or object:IsA("SunRaysEffect") and c.NoSunRays.Value
                or object:IsA("DepthOfFieldEffect") and c.NoDOF.Value
                or object:IsA("BlurEffect") and c.NoBlur.Value then want(object,"Enabled",false) end
        end
        for object,properties in pairs(self.world) do
            for key,entry in pairs(properties) do
                if not wanted[object] or wanted[object][key]==nil then self:RestoreWorldEntry(object,key,entry) properties[key]=nil end
            end
            if next(properties)==nil then self.world[object]=nil end
        end
        for object,properties in pairs(wanted) do
            self.world[object]=self.world[object] or {}
            for key,value in pairs(properties) do
                local entry=self.world[object][key]
                if not entry then
                    entry={original=object[key],last=object[key]}
                    self.world[object][key]=entry
                    entry.connection=object:GetPropertyChangedSignal(key):Connect(function()
                        local current=object[key]
                        if not same(current,entry.last) then entry.original=current end
                    end)
                end
                entry.last=value
                if not same(object[key],value) then object[key]=value end
                entry.last=object[key]
            end
        end
        if c.Grade.Value then
            if not self.grade then self.grade=Instance.new("ColorCorrectionEffect") self.grade.Name="AetherisWorldGrade" self.grade.Parent=lighting end
            self.grade.Enabled=true self.grade.TintColor=c.Tint.Value self.grade.Saturation=c.Saturation.Value self.grade.Contrast=c.Contrast.Value
        elseif self.grade then self.grade.Enabled=false end
    end
    for _,control in ipairs({c.Fullbright,c.Ambient,c.AmbientColor,c.Exposure,c.ExposureValue,c.Time,c.TimeValue,c.NoFog,c.NoAtmosphere,c.NoBloom,c.NoSunRays,c.NoDOF,c.NoBlur,c.Grade,c.Tint,c.Saturation,c.Contrast}) do
        control:OnChanged(function() r:SyncWorld() end)
    end
    function r:ChooseVote(options,kind,mode)
        local available={}
        for _,option in ipairs(options) do if not option.IsBanned then available[option.Name]=true end end
        local banning=tostring(mode):lower():find("ban",1,true)~=nil
        if banning and c.AutoBan.Value then
            local preferred=kind=="Weapons" and c.BanWeapons.Value or c.BanMaps.Value
            for _,name in ipairs(preferred) do if available[name] then return name end end
        elseif not banning and kind=="Maps" and c.AutoPickMap.Value then
            if c.PickMap.Value~="Any" and available[c.PickMap.Value] then return c.PickMap.Value end
            for _,option in ipairs(options) do
                if available[option.Name] and not (c.AutoBan.Value and table.find(c.BanMaps.Value,option.Name)) then return option.Name end
            end
        end
    end
    local voteRemote=rs.Remotes:FindFirstChild("Duels") and rs.Remotes.Duels:FindFirstChild("Vote")
    function r:UpdateVoting()
        if not (c.AutoBan.Value or c.AutoPickMap.Value) or not duelController or not voteRemote then self.voteSignature=nil return end
        local duel=call(duelController.GetDuel,duelController,me)
        if not duel or not call(duel.GetDueler,duel,me) then self.voteSignature=nil return end
        local options=call(duel.Get,duel,"VoteOptions")
        if type(options)~="table" or #options==0 then self.voteSignature=nil return end
        local kind=call(duel.Get,duel,"VoteOptionsType")
        local mode=call(duel.Get,duel,"VoteSelectionMode")
        local choice=self:ChooseVote(options,kind,mode)
        if not choice then return end
        local parts={tostring(duel),tostring(kind),tostring(mode)}
        for _,option in ipairs(options) do table.insert(parts,tostring(option.Name)..":"..tostring(option.IsBanned)) end
        local signature=table.concat(parts,"|")
        if signature==self.voteSignature then return end
        self.voteSignature=signature
        voteRemote:FireServer(choice)
    end
    local boundFighter
    local function syncFighter(fighter)
        if boundFighter==fighter then return end
        restore(r.fighterPatches or {})
        r.fighterPatches={}
        boundFighter=fighter
        if fighter then patch(fighter,"_DamageNumberEffect",function(original)
            return function(self,...)
                local out=table.pack(original(self,...))
                if r.alive then r:ConfirmedHit() end
                return table.unpack(out,1,out.n)
            end
        end,r.fighterPatches) end
    end
    connect(run.Heartbeat,function()
        if not r.alive then return end
        local now=os.clock()
        marker.Visible=c.HitMarkers.Value and now<(r.hitUntil or 0)
        for i=#r.transient,1,-1 do if now>=r.transient[i].expires then r.transient[i].object:Destroy() table.remove(r.transient,i) end end
        if now-r.lastTick<.12 then return end
        r.lastTick=now
        local fighter=fighterController and fighterController.LocalFighter
        syncFighter(fighter)
        local present={}
        for _,item in pairs(fighter and fighter.Items or {}) do present[item]=true r:BindItem(item) end
        for item,state in pairs(r.states) do
            if not present[item] then r:UnbindItem(item,state) else r:UpdateInfo(state) end
        end
        local item=fighter and fighter.EquippedItem
        if c.AutoReload.Value and item and item.Info.ReloadType and now-(r.lastReload or 0)>.5 then
            local ammo=call(item.Get,item,"Ammo")
            if type(ammo)=="number" and ammo<=0 then
                r.lastReload=now
                task.spawn(function() pcall(call,item.SimulateInputFromGameplayMechanic,item,"StartReloading") end)
            end
        end
        r:UpdateTrajectory(item,fighter)
        if now-(r.lastWorldTick or 0)>.3 then r.lastWorldTick=now r:SyncWorld() r:UpdateVoting() end
    end)
    function r:Destroy()
        if not self.alive then return end
        self.alive=false
        for _,connection in ipairs(self.events) do connection:Disconnect() end
        table.clear(self.events)
        for item,state in pairs(self.states) do self:UnbindItem(item,state) end
        restore(self.patches) restore(self.fighterPatches or {})
        self:ClearTrajectory()
        for object,properties in pairs(self.world) do for key,entry in pairs(properties) do self:RestoreWorldEntry(object,key,entry) end end
        table.clear(self.world)
        if self.grade then self.grade:Destroy() end
        visualFolder:Destroy() marker:Destroy()
        table.clear(self.transient)
    end
    window.gui.Destroying:Once(function() r:Destroy() end)
    return r
end

local weaponFeatures = createWeaponFeatures(Window,Tabs)
Window.WeaponFeatures = weaponFeatures

Tabs.Profiles:BuildProfiles()
Window:LoadAutoloadConfig()
Window:Notify("RIVALS detected", "Aetheris is online. Welcome in.", 4)

return Window
