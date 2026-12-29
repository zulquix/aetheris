-- The lobby and match places can have different names and place IDs.
local RIVALS_GAME_ID = 6035872082
if game.GameId ~= RIVALS_GAME_ID then
    warn(("Aetheris Rivals: unexpected experience (GameId=%s, PlaceId=%s). Stopped.")
        :format(tostring(game.GameId), tostring(game.PlaceId)))
    return nil
end
print(("Aetheris Rivals: verified experience (GameId=%s, PlaceId=%s).")
    :format(tostring(game.GameId), tostring(game.PlaceId)))

local url = "https://raw.githubusercontent.com/zulquix/aetheris/refs/heads/main/Library.lua"

local function supportsExample(source)
    if type(source) ~= "string" then return false end
    for _, name in ipairs({ "BuildHome", "BuildProfiles", "SetNotifications", "SetSizePreset", "LoadAutoloadConfig" }) do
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
    Combat = Window:AddTab("Combat", "crosshair", "General"),
    Profiles = Window:AddTab("Profiles", "folder", "System"),
    Preferences = Window:AddTab("Preferences", "settings", "System"),
}

Tabs.Home:BuildHome()

local Aim = Tabs.Combat:AddLeftSection("Aim settings", "crosshair")
local Crosshair = Tabs.Combat:AddRightSection("Crosshair", "target")

local assist = Aim:AddToggle("AimAssist", { Text = "Aim assist", Default = false })
local activation = Aim:AddKeybind("AimKey", {
    Text = "Aim mode", Default = Enum.UserInputType.MouseButton2,
    Mode = "Hold", ShowInTray = true, TrayText = "Aim assist",
    Tooltip = "Click the key to rebind. Use the arrow for Hold, Toggle or Always.",
})
local aimType = Aim:AddDropdown("AimType", {
    Text = "Aim type", Values = { "Tracking", "Lock" }, Default = "Tracking",
    Tooltip = "Tracking follows the closest target to center. Lock keeps one visible target inside the FOV.",
})
local visibility = Aim:AddToggle("AimVisibility", {
    Text = "Visibility check", Default = true,
    Tooltip = "Only follow targets with a clear line of sight from the camera to the torso.",
})
local fov = Aim:AddSlider("AimFOV", {
    Text = "Aim FOV", Min = 1, Max = 50, Default = 18, Suffix = "%",
    Tooltip = "Radius as a percentage of screen height. Both aim types use this limit.",
})
local showFov = Aim:AddToggle("ShowAimFOV", { Text = "Show FOV circle", Default = true })
local smooth = Aim:AddSlider("AimSmoothness", {
    Text = "Smoothness", Min = 0, Max = 100, Default = 35,
    Tooltip = "Zero snaps instantly. Higher values ease in more slowly.",
})
local scoped = Aim:AddSlider("ScopedSmoothness", {
    Text = "Scoped smoothness", Min = 0, Max = 100, Default = 55,
    Tooltip = "Used while the camera field of view is below 60 degrees.",
})
local shake = Aim:AddToggle("AimShake", {
    Text = "Camera shake", Default = false, Tooltip = "Adds subtle motion while following a target.",
})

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
local function radiusFraction()
    return fov.Value / 100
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
local function drawFov()
    if Window.dead then return end
    local diameter = 2 * radiusFraction()
    circle.Size = UDim2.fromScale(diameter,diameter)
    circle.Visible = assist.Value and showFov.Value
    rim.Color = color.Value
end
for _,control in ipairs({assist,fov,showFov}) do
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
local function candidate(camera, other, limit)
    if other == me or (me.Team and not me.Neutral and not other.Neutral and me.Team == other.Team) then return end
    local character = other.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local body = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart"))
    if not humanoid or humanoid.Health <= 0 or not body or not body:IsA("BasePart") then return end
    local pos = body.Position
    local screen, visible = camera:WorldToViewportPoint(pos)
    if not visible or screen.Z <= 0 then return end
    local distance = (Vector2.new(screen.X,screen.Y) - camera.ViewportSize*.5).Magnitude
    if distance > limit then return end
    if visibility.Value then
        local origin = camera.CFrame.Position
        local hit = workspace:Raycast(origin,pos-origin,ray)
        if hit and not hit.Instance:IsDescendantOf(character) then return end
    end
    return pos,distance
end

local function findTarget(camera)
    local radius = camera.ViewportSize.Y * radiusFraction()
    if aimType.Value == "Lock" and locked and locked.Parent == players then
        local point = candidate(camera,locked,radius)
        if point then return point end
    end
    locked = nil
    local best, limit = nil, radius
    for _,other in ipairs(players:GetPlayers()) do
        local point,distance = candidate(camera,other,limit)
        if point then
            best,limit = point,distance
            if aimType.Value == "Lock" then locked = other end
        end
    end
    return best
end

local function blend(amount,dt)
    if amount <= 0 then return 1 end
    return 1-math.exp(-dt/(.45*(amount/100)^2))
end

local function updateAim(dt)
    local camera = workspace.CurrentCamera
    local character = me.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if Window.dead or Window.blurred or (Window.visible and not Window.minimized)
        or not assist.Value or not activation.Active or Window.listening or input:GetFocusedTextBox()
        or not camera or not humanoid or humanoid.Health <= 0 or (camera.CameraSubject and camera.CameraSubject:IsA("Humanoid") and camera.CameraSubject ~= humanoid) then
        locked = nil
        return
    end
    if lastCharacter ~= character or lastCamera ~= camera then
        lastCharacter,lastCamera,locked = character,camera,nil
        ray.FilterDescendantsInstances = {character,camera}
    end
    local target = findTarget(camera)
    if not target then return end
    local current = camera.CFrame
    local goal = CFrame.lookAt(current.Position,target)
    local amount = camera.FieldOfView < 60 and scoped.Value or smooth.Value
    local result = current:Lerp(goal,blend(amount,dt))
    if shake.Value then
        local t = os.clock()*9
        result = result*CFrame.Angles(.003*math.noise(t,0),.003*math.noise(0,t),0)
    end
    camera.CFrame = result
end
local step = "AetherisRivals_"..game:GetService("HttpService"):GenerateGUID(false)
run:BindToRenderStep(step,Enum.RenderPriority.Camera.Value+1,updateAim)
Window.gui.Destroying:Once(function()
    run:UnbindFromRenderStep(step)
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

local Lighting = game:GetService("Lighting")
local originalShadows = Lighting.GlobalShadows

local Shadows = Background:AddToggle("DisableShadows", {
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
