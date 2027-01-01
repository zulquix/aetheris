local environment = getgenv and getgenv() or _G
local previous = environment.AetherisPracticalBasketballRuntime
if previous then
    pcall(function() previous:Destroy() end)
    if previous.Window and not previous.Window.dead then pcall(function() previous.Window:Unload() end) end
end

local url = "https://raw.githubusercontent.com/zulquix/aetheris/92ef655219fdf884a60b1399d677a3b6155832f8/Library.lua"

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
    Tier = "Freemium",
    Version = "v1.2",
    Size = UDim2.fromOffset(760, 560),
    ToggleKey = Enum.KeyCode.RightShift,
    KeybindTray = true,
    GameName = "Practical Basketball",
    SingletonId = "AetherisPracticalBasketball",
    ConfigFolder = "Aetheris/PracticalBasketballConfigs",
})

local function buildSystemTabs(Tabs)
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

    local Overlays = Tabs.Preferences:AddRightSection("Overlays", "list")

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

    local Session = Tabs.Preferences:AddLeftSection("Session", "user")

    Session:AddButton({
        Text = "Unload Aetheris",
        Icon = "close",
        Confirm = true,
        ConfirmText = "Unload",
        Callback = function() Window:Unload() end,
    })

    Tabs.Profiles:BuildProfiles()
end

local Tabs = {
    Home = Window:AddTab("Home", "birdhouse", "General"),
    Main = Window:AddTabGroup("Main", "layout-grid", "General"),
    Profiles = Window:AddTab("Profiles", "user-pen", "System"),
    Preferences = Window:AddTab("Preferences", "user-cog", "System"),
}

Tabs.Shooting = Tabs.Main:AddTab("Shooting", "crosshair")

local function createShootingRuntime(Window, controls, readouts)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local localPlayer = Players.LocalPlayer
    local runtime = {alive = true, connections = {}, settings = {}, shot = nil, lastAttempt = 0, ping = 0, bias = 0, feedback = "No shots yet"}
    local playerController, shootProxy, originalFire, fireWrapper, keyboard, originalTap, tapWrapper
    local model, modelConnection, meterStyle, lastPingUpdate, lastReadout = nil, nil, nil, 0, 0
    local labels = {"Very Early", "Early", "Slightly Early", "Good", "Perfect", "Slightly Late", "Late", "Very Late"}

    local function render(status)
        local identity = getthreadidentity and getthreadidentity()
        if identity and setthreadidentity then setthreadidentity(8) end
        local ok, message = pcall(function()
            readouts.Status:SetValue(status)
            readouts.Ping:SetValue(tostring(math.round(runtime.ping)) .. " ms")
            readouts.Meter:SetValue(meterStyle or "Waiting for shot")
            readouts.Feedback:SetValue(runtime.feedback)
        end)
        if identity and setthreadidentity then setthreadidentity(identity) end
        runtime.readoutError = not ok and tostring(message) or nil
    end

    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        table.insert(runtime.connections, connection)
        return connection
    end

    local function character()
        return playerController and playerController.Character
    end

    local function attribute(key)
        local c = character()
        return c and c:GetAttribute(key)
    end

    local function isPossessing()
        local ball = attribute("Basketball")
        return typeof(ball) == "Instance"
    end

    local function timingEnabled()
        return runtime.settings.AutoGreen or runtime.settings.CustomReleaseTiming
    end

    local function send(data)
        if originalFire and shootProxy then return originalFire(shootProxy, data) end
    end

    local function restoreSprint(shot)
        if shot and shot.sprintOwned and playerController then
            local down = keyboard and keyboard:IsActionDown("Sprint")
            if not down then playerController.Services.InputService.Sprint:Fire(false) end
            shot.sprintOwned = false
        end
    end

    local function releaseShot()
        local shot = runtime.shot
        if not shot or shot.released then return end
        shot.released = true
        local ok, message = pcall(send, {Shoot = false})
        pcall(restoreSprint, shot)
        if not ok then runtime.error = tostring(message) end
    end

    local function resetShot()
        releaseShot()
        runtime.shot = nil
    end

    local function blockedByMenu()
        if UserInputService:GetFocusedTextBox() or localPlayer:GetAttribute("WatchingReplay")
            or workspace:GetAttribute("FreecamEnabled") then return true end
        local c = character()
        if not c or c.Spectate or attribute("SeatCFrame") then return true end
        local gui = playerController.Controllers.Gui
        for _, name in ipairs({"BuildCreator", "PlayNow", "GymCustomize", "TabMenu", "Store", "QuickChat", "Statsheet"}) do
            local component = gui:GetComponent(name)
            if component and component.Enabled then return true end
        end
        return false
    end

    local function geometry()
        local c = character()
        local root = c and (c.ProxyCharacter or c.data.HumanoidRootPart)
        local goal = attribute("Goal")
        if not root or not root.Parent or typeof(goal) ~= "Instance" or not goal:IsA("BasePart") or not goal.Parent then return end
        local delta = (goal.Position - root.Position) * Vector3.new(1, 0, 1)
        return root, goal, delta.Magnitude, delta
    end

    local function isOpen()
        local root, _, _, toGoal = geometry()
        if not root then return false end
        local attributesController = playerController.Controllers.Attributes
        local characters = workspace:FindFirstChild("Characters")
        if not characters then return false end
        local ourTeam, ourCourt = attribute("Team"), attribute("CourtNumber")
        local ourHome = attribute("HomeTeam")
        for _, other in ipairs(characters:GetChildren()) do
            if other ~= model and other.Name ~= "InvisCharacter" then
                local data = attributesController:Get(other)
                local otherRoot = other:FindFirstChild("HumanoidRootPart")
                if data and otherRoot and (ourCourt == nil or data.CourtNumber == ourCourt) then
                    local sameTeam = ourTeam ~= nil and ourTeam ~= 0 and data.Team == ourTeam
                    if attribute("InGame") and ourHome ~= nil and data.HomeTeam ~= nil then sameTeam = data.HomeTeam == ourHome end
                    if not sameTeam then
                        local delta = (otherRoot.Position - root.Position) * Vector3.new(1, 0, 1)
                        local distance = delta.Magnitude
                        local radius = runtime.settings.OpenRadius or 12
                        if math.abs(otherRoot.Position.Y - root.Position.Y) < 9 then
                            if distance < radius * 0.5 then return false end
                            if distance < radius and distance > 0 and toGoal.Magnitude > 0 and toGoal.Unit:Dot(delta.Unit) > -0.15 then return false end
                        end
                    end
                end
            end
        end
        return true
    end

    local function startShot(data, automatic, sprintOwned)
        runtime.shot = {
            started = os.clock(), automatic = automatic, timed = automatic or timingEnabled(),
            released = false, fresh = false, samples = {}, speed = nil, fireAt = nil,
            sprintOwned = sprintOwned, rising = true,
        }
        runtime.lastAttempt = os.clock()
        return send(data)
    end

    local function observeMeter()
        local shot = runtime.shot
        if not shot or shot.released or not shot.timed or meterStyle ~= "Vertical" then return end
        local offset = model and model:GetAttribute("meterOffset")
        if typeof(offset) ~= "Vector2" then return end
        local now, progress = os.clock(), -offset.Y
        if progress < 0 or progress > 1.6 then return end
        if not shot.fresh then
            if progress > 0.8 then return end
            shot.fresh = true
            table.clear(shot.samples)
        end
        local samples = shot.samples
        local previous = samples[#samples]
        if previous and progress < previous.progress - 0.03 then shot.rising = false return end
        if not shot.rising then return end
        if previous and now - previous.time < 0.008 then
            previous.progress = progress
        else
            table.insert(samples, {time = now, progress = progress})
        end
        while #samples > 2 and now - samples[1].time > 0.12 do table.remove(samples, 1) end
        local first = samples[1]
        local span = now - first.time
        if span < 0.025 then return end
        local speed = (progress - first.progress) / span
        if speed < 0.1 or speed > 25 then return end
        shot.speed = shot.speed and shot.speed * 0.55 + speed * 0.45 or speed
        local pingLead = runtime.settings.AutomaticPingCalibration and runtime.ping / 1000 or 0
        local custom = runtime.settings.CustomReleaseTiming and (runtime.settings.ReleaseOffset or 0) / 1000 or 0
        local bias = runtime.settings.AutomaticPingCalibration and runtime.bias or 0
        local target = now + (1.47 - progress) / shot.speed - pingLead + custom + bias
        if not shot.fireAt then shot.fireAt = target else shot.fireAt = shot.fireAt * 0.35 + target * 0.65 end
    end

    local function bindModel()
        local c = character()
        local nextModel = c and c.data and c.data.model
        if nextModel == model then return end
        resetShot()
        if modelConnection then modelConnection:Disconnect() modelConnection = nil end
        model, meterStyle = nextModel, nil
        runtime.bias = 0
        if model then
            modelConnection = model:GetAttributeChangedSignal("meterOffset"):Connect(observeMeter)
            local packet = playerController.Controllers.Meter.ActivePackets[model]
            if packet then meterStyle = packet.meterType end
        end
    end

    local function install()
        local scripts = localPlayer:FindFirstChild("PlayerScripts")
        local aero = scripts and scripts:FindFirstChild("Aero")
        local controllers = aero and aero:FindFirstChild("Controllers")
        local playerModule = controllers and controllers:FindFirstChild("Player")
        if not playerModule then return false end
        local ok, controller = pcall(require, playerModule)
        if not ok or not controller.Services or not controller.Modules or not controller.Controllers then return false end
        local input = controller.Services.InputService
        local components = controller.Modules.Components
        local meter = controller.Services.MeterService
        local interface = controller.Services.InterfaceService
        if not input or not input.Shoot or type(input.Shoot.Fire) ~= "function"
            or not components or not components.Input or not components.Input.Keyboard
            or not meter or not meter.RegisterPacket or not meter.UnregisterPacket
            or not interface or not interface.ShowFeedback or not controller.Controllers.Meter
            or not controller.Controllers.Attributes or not controller.Controllers.Gui then return false end
        playerController, shootProxy = controller, input.Shoot
        originalFire = shootProxy.Fire
        if type(originalFire) ~= "function" then return false end
        keyboard = controller.Modules.Components.Input.Keyboard

        fireWrapper = function(self, data, ...)
            if not runtime.alive or type(data) ~= "table" then return originalFire(self, data, ...) end
            if data.Shoot == true then
                if runtime.shot and not runtime.shot.released then return end
                if runtime.settings.AntiContest and isPossessing() and not isOpen() then
                    runtime.lastBlocked = os.clock()
                    return
                end
                if timingEnabled() and isPossessing() and attribute("Action") ~= "Shooting" and attribute("Action") ~= "Dunking" then
                    return startShot(data, false, false)
                end
            elseif data.Shoot == false then
                local shot = runtime.shot
                if shot and shot.timed and not shot.released then shot.requestedRelease = true return end
                if shot and shot.timed and shot.released then return end
                if shot then shot.released = true restoreSprint(shot) end
            end
            return originalFire(self, data, ...)
        end
        shootProxy.Fire = fireWrapper

        if keyboard and type(keyboard.AddToTap) == "function" then
            originalTap = keyboard.AddToTap
            tapWrapper = function(self, inputName, keyCode)
                if runtime.alive and runtime.settings.InstantShot and inputName == "E" and isPossessing()
                    and attribute("Action") ~= "Shooting" and not blockedByMenu() then
                    return shootProxy:Fire({Shoot = true, Input = "E"})
                end
                return originalTap(self, inputName, keyCode)
            end
            keyboard.AddToTap = tapWrapper
        end

        connect(controller.Services.MeterService.RegisterPacket, function(packetModel, style)
            if packetModel ~= model then return end
            meterStyle = style
            local shot = runtime.shot
            if shot then shot.fresh = false shot.rising = true table.clear(shot.samples) end
        end)
        connect(controller.Services.MeterService.UnregisterPacket, function(packetModel)
            if packetModel == model then resetShot() end
        end)
        connect(controller.Services.InterfaceService.ShowFeedback, function(packetModel, contest, timing)
            if packetModel ~= model then return end
            timing = tonumber(timing)
            runtime.feedback = (labels[timing] or "Unknown") .. " / " .. tostring(math.round(tonumber(contest) or 0)) .. "% contest"
            local shot = runtime.shot
            if runtime.settings.AutomaticPingCalibration and shot and shot.timed and shot.released
                and not runtime.settings.CustomReleaseTiming and timing then
                local adjustment = ({0.025, 0.018, 0.010, 0.005, 0, -0.010, -0.018, -0.025})[timing] or 0
                runtime.bias = math.clamp(runtime.bias + adjustment, -0.08, 0.08)
            end
        end)
        return true
    end

    function runtime:Set(key, value)
        self.settings[key] = value
        if not self.shot or self.shot.released then return end
        if self.shot.automatic then
            if not (self.settings.AutoShoot or self.settings.AutoShootWhenOpen or self.settings.AutoLayup or self.settings.DunkAssist) then resetShot() end
        elseif not timingEnabled() then resetShot() end
    end

    function runtime:Destroy()
        if not self.alive then return end
        self.alive = false
        resetShot()
        if modelConnection then modelConnection:Disconnect() modelConnection = nil end
        for _, connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        if shootProxy and shootProxy.Fire == fireWrapper then shootProxy.Fire = originalFire end
        if keyboard and keyboard.AddToTap == tapWrapper then keyboard.AddToTap = originalTap end
    end

    for key, control in pairs(controls) do
        runtime.settings[key] = control.Value
        local settingKey = key
        control:OnChanged(function(value) runtime:Set(settingKey, value) end)
    end

    local oldUnload = Window.Unload
    Window.Unload = function(self, ...)
        runtime:Destroy()
        return oldUnload(self, ...)
    end
    Window.Destroy = Window.Unload
    connect(Window.gui.Destroying, function() runtime:Destroy() end)

    local retryAt = 0
    connect(RunService.Heartbeat, function()
        if not runtime.alive or Window.dead then runtime:Destroy() return end
        local now = os.clock()
        if not playerController and now >= retryAt then
            retryAt = now + 2
            local ok, ready = pcall(install)
            if not ok then runtime.error = tostring(ready) elseif ready then runtime.error = nil end
        end
        if not playerController then
            if now - lastReadout >= 0.5 then render("Waiting for game controls") lastReadout = now end
            return
        end
        bindModel()
        if now - lastPingUpdate > 1 then
            lastPingUpdate = now
            local ok, ping = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if ok and type(ping) == "number" and ping >= 0 and ping < 2000 then
                runtime.ping = runtime.ping == 0 and ping or runtime.ping * 0.8 + ping * 0.2
            end
        end

        local shot = runtime.shot
        local action = attribute("Action")
        if shot then
            if not shot.released then
                if action == "Dunking" and now - shot.started > 0.15 then releaseShot()
                elseif shot.fireAt and now >= shot.fireAt then releaseShot()
                elseif meterStyle and meterStyle ~= "Vertical" and shot.timed then
                    runtime.feedback = "Select the Vertical meter for timing"
                    releaseShot()
                elseif now - shot.started > 2 then releaseShot() end
            end
            if now - shot.started > 0.4 and action ~= "Shooting" and action ~= "Dunking" then resetShot() end
        end

        local automatic = runtime.settings.AutoShoot or runtime.settings.AutoShootWhenOpen or runtime.settings.AutoLayup or runtime.settings.DunkAssist
        if automatic and not runtime.shot and now - runtime.lastAttempt >= 0.8 and isPossessing() and not blockedByMenu()
            and (action == nil or action == "" or action == "Dribbling") and not attribute("Debounce") then
            local root, _, distance, toGoal = geometry()
            if root then
                local movement = character().Movement
                local moving = movement and movement.lastMoveDirection
                local approaching = typeof(moving) == "Vector3" and moving.Magnitude > 0.15
                    and toGoal.Magnitude > 0 and moving.Unit:Dot(toGoal.Unit) > 0.25
                local openRequired = runtime.settings.AutoShootWhenOpen or runtime.settings.AntiContest
                if not openRequired or isOpen() then
                    if runtime.settings.DunkAssist and approaching and distance <= (runtime.settings.DunkRange or 11)
                        and (tonumber(attribute("Stamina")) or 0) > 15 then
                        local sprintOwned = not attribute("Sprinting")
                        if sprintOwned then playerController.Services.InputService.Sprint:Fire(true) end
                        startShot({Shoot = true, Input = "E", UseSpace = true}, true, sprintOwned)
                        playerController.Services.InputService.Jump:Fire()
                    elseif runtime.settings.AutoLayup and approaching and distance <= (runtime.settings.LayupRange or 16) then
                        startShot({Shoot = true, Input = "E"}, true, false)
                    elseif (runtime.settings.AutoShoot or runtime.settings.AutoShootWhenOpen) and distance <= (runtime.settings.MaxShotDistance or 75) then
                        startShot({Shoot = true, Input = "E"}, true, false)
                    end
                end
            end
        end

        if now - lastReadout >= 0.25 then
            lastReadout = now
            local status = not model and "Waiting for character"
                or blockedByMenu() and "Paused in menu"
                or runtime.lastBlocked and now - runtime.lastBlocked < 1 and "Waiting for an open shot"
                or runtime.shot and (runtime.shot.released and "Shot released" or "Timing release")
                or not isPossessing() and "Waiting for possession" or "Ready"
            render(status)
        end
    end)

    return runtime
end


local ShootingOptions = {}
local Shooting = Tabs.Shooting:AddLeftSection("Shooting", "crosshair")
Shooting:AddLabel("Live controls / Vertical shot meter")

ShootingOptions.AutoGreen = Shooting:AddToggle("AutoGreen", {
    Text = "Auto Green",
    Default = false,
    Tooltip = "Automatically releases manual shots using the live Vertical meter. Shot outcomes still depend on the game.",
})
ShootingOptions.AutoShoot = Shooting:AddToggle("AutoShoot", {
    Text = "Auto Shoot",
    Default = false,
    Tooltip = "Starts and times shots while you have possession, a valid basket, and are within range.",
})
ShootingOptions.AutoShootWhenOpen = Shooting:AddToggle("AutoShootWhenOpen", {
    Text = "Auto Shoot When Open",
    Default = false,
    Tooltip = "Shoots only when nearby opponents leave enough space. Also restricts Auto Shoot.",
})
ShootingOptions.InstantShot = Shooting:AddToggle("InstantShot", {
    Text = "Instant Shot (input)",
    Default = false,
    Tooltip = "Removes the local keyboard tap delay. Server shot-animation duration is unchanged.",
})
ShootingOptions.AntiContest = Shooting:AddToggle("AntiContest", {
    Text = "Anti Contest (shot guard)",
    Default = false,
    Tooltip = "Blocks shot starts while a defender is close. Does not remove server contest calculations.",
})

local Finishing = Tabs.Shooting:AddLeftSection("Finishing", "target")
ShootingOptions.AutoLayup = Finishing:AddToggle("AutoLayup", {
    Text = "Auto Layup",
    Default = false,
    Tooltip = "Attempts a normal finish when moving toward the rim inside layup range.",
})
ShootingOptions.DunkAssist = Finishing:AddToggle("DunkAssist", {
    Text = "Dunk Assist",
    Default = false,
    Tooltip = "Uses the game's sprint and jump inputs when driving toward the rim. Build requirements still apply.",
})

local Timing = Tabs.Shooting:AddRightSection("Timing", "clock")
ShootingOptions.AutomaticPingCalibration = Timing:AddToggle("AutomaticPingCalibration", {
    Text = "Automatic Ping Calibration",
    Default = false,
    Tooltip = "Smooths latency and adjusts release timing from actual shot feedback.",
})
ShootingOptions.CustomReleaseTiming = Timing:AddToggle("CustomReleaseTiming", {
    Text = "Custom Release Timing",
    Default = false,
    Tooltip = "Adds your release offset to the meter timing. Positive values release later.",
})
ShootingOptions.ReleaseOffset = Timing:AddSlider("ReleaseOffset", {
    Text = "Release offset",
    Min = -250,
    Max = 250,
    Default = 0,
    Increment = 1,
    Suffix = " ms",
})

ShootingOptions.MaxShotDistance = Shooting:AddSlider("MaxShotDistance", {
    Text = "Maximum shot distance", Min = 10, Max = 100, Default = 75, Increment = 1, Suffix = " studs",
})
ShootingOptions.OpenRadius = Shooting:AddSlider("OpenRadius", {
    Text = "Defender clearance", Min = 4, Max = 25, Default = 12, Increment = 1, Suffix = " studs",
})
ShootingOptions.LayupRange = Finishing:AddSlider("LayupRange", {
    Text = "Layup range", Min = 5, Max = 22, Default = 16, Increment = 1, Suffix = " studs",
})
ShootingOptions.DunkRange = Finishing:AddSlider("DunkRange", {
    Text = "Dunk range", Min = 4, Max = 18, Default = 11, Increment = 1, Suffix = " studs",
})

local Status = Tabs.Shooting:AddRightSection("Runtime", "activity")
local Readouts = {
    Status = Status:AddReadout("ShootingStatus", {Text = "Status", Default = "Connecting", Save = false}),
    Ping = Status:AddReadout("ShootingPing", {Text = "Latency", Default = "0 ms", Save = false}),
    Meter = Status:AddReadout("ShootingMeter", {Text = "Meter", Default = "Waiting for shot", Save = false}),
    Feedback = Status:AddReadout("ShootingFeedback", {Text = "Last shot", Default = "No shots yet", Save = false}),
}
Window.ShootingOptions = ShootingOptions
local Runtime = createShootingRuntime(Window, ShootingOptions, Readouts)
Runtime.Window = Window
Window.ShootingRuntime = Runtime
environment.AetherisPracticalBasketballRuntime = Runtime

Tabs.Home:BuildHome()
buildSystemTabs(Tabs)
Window:LoadAutoloadConfig()

return Window
