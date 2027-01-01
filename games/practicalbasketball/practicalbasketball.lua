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
    Version = "v1.3",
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
            if not (self.FullAutoPlay or self.settings.AutoShoot or self.settings.AutoShootWhenOpen or self.settings.AutoLayup or self.settings.DunkAssist) then resetShot() end
        elseif not timingEnabled() then resetShot() end
    end

    function runtime:SetFullAuto(enabled)
        if self.FullAutoPlay == (enabled == true) then return end
        self.FullAutoPlay = enabled == true
        if not self.FullAutoPlay then self:Set("AutoShoot", self.settings.AutoShoot) end
    end

    function runtime:GetController()
        return playerController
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

        local automatic = runtime.FullAutoPlay or runtime.settings.AutoShoot or runtime.settings.AutoShootWhenOpen or runtime.settings.AutoLayup or runtime.settings.DunkAssist
        if automatic and not runtime.shot and now - runtime.lastAttempt >= 0.8 and isPossessing() and not blockedByMenu()
            and (action == nil or action == "" or action == "Dribbling") and not attribute("Debounce") then
            local root, _, distance, toGoal = geometry()
            if root then
                local movement = character().Movement
                local moving = movement and movement.lastMoveDirection
                local approaching = typeof(moving) == "Vector3" and moving.Magnitude > 0.15
                    and toGoal.Magnitude > 0 and moving.Unit:Dot(toGoal.Unit) > 0.25
                local openRequired = runtime.FullAutoPlay or runtime.settings.AutoShootWhenOpen or runtime.settings.AntiContest
                if not openRequired or isOpen() then
                    if (runtime.settings.DunkAssist or runtime.FullAutoPlay) and approaching and distance <= (runtime.settings.DunkRange or 11)
                        and (tonumber(attribute("Stamina")) or 0) > 15 then
                        local sprintOwned = not attribute("Sprinting")
                        if sprintOwned then playerController.Services.InputService.Sprint:Fire(true) end
                        startShot({Shoot = true, Input = "E", UseSpace = true}, true, sprintOwned)
                        playerController.Services.InputService.Jump:Fire()
                    elseif (runtime.settings.AutoLayup or runtime.FullAutoPlay) and approaching and distance <= (runtime.settings.LayupRange or 16) then
                        startShot({Shoot = true, Input = "E"}, true, false)
                    elseif (runtime.FullAutoPlay or runtime.settings.AutoShoot or runtime.settings.AutoShootWhenOpen) and distance <= (runtime.settings.MaxShotDistance or 75) then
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


local function createGameplayRuntime(Window, shooting, controls, readouts)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Input = game:GetService("UserInputService")
    local localPlayer = Players.LocalPlayer
    local r = {alive = true, settings = {}, connections = {}, patches = {}, workers = {}, last = {}, codes = {}, claims = {}, combo = nil, status = "Connecting", account = "Idle"}
    local controller, state, root, originalAttribute, characterPatches
    local command, guardOwned, sprintOwned, comboSprint = nil, false, false, false
    local nextResolve, nextThink, nextRender, nextAccount = 0, 0, 0, 0
    local bounds, boundsCourt, boundsAt = nil, nil, 0
    local blockedShots = {Shooting = true, Dunking = true, Passing = true, CatchingLob = true, Inbounding = true}

    local function connect(signal, callback)
        local c = signal:Connect(callback)
        table.insert(r.connections, c)
        return c
    end

    local function privileged(callback)
        local identity = getthreadidentity and getthreadidentity()
        if identity and setthreadidentity then setthreadidentity(8) end
        local ok, result = pcall(callback)
        if identity and setthreadidentity then setthreadidentity(identity) end
        if not ok then r.lastError = tostring(result) end
        return ok, result
    end

    local function attr(key, other)
        if other then
            local all = controller and controller.Controllers.Attributes
            local data = all and all:Get(other)
            if data and data[key] ~= nil then return data[key] end
            return other:GetAttribute(key)
        end
        if not state then return nil end
        if originalAttribute then return originalAttribute(state, key) end
        return state:GetAttribute(key)
    end

    local function hasBall()
        return typeof(attr("Basketball")) == "Instance"
    end

    local function horizontal(v)
        return Vector3.new(v.X, 0, v.Z)
    end

    local function unit(v)
        local flat = horizontal(v)
        return flat.Magnitude > 0.001 and flat.Unit or Vector3.zero
    end

    local function fire(name, ...)
        local service = controller and controller.Services.InputService
        local event = service and service[name]
        if event and type(event.Fire) == "function" then event:Fire(...) return true end
        return false
    end

    local function ready(name, delay)
        local now = os.clock()
        if now - (r.last[name] or -math.huge) < delay then return false end
        r.last[name] = now
        return true
    end

    local function paused()
        if not state or not root or not root.Parent or state.Spectate or attr("SeatCFrame") then return true end
        if Input:GetFocusedTextBox() or workspace:GetAttribute("FreecamEnabled") or localPlayer:GetAttribute("WatchingReplay") then return true end
        local gui = controller.Controllers.Gui
        for _, name in ipairs({"BuildCreator", "GymCustomize", "TabMenu", "Store", "QuickChat", "Statsheet"}) do
            local component = gui and gui:GetComponent(name)
            if component and component.Enabled then return true end
        end
        return attr("OnCourt") ~= true and attr("InGame") ~= true and workspace:GetAttribute("Gamemode") ~= "Practice"
    end

    local function physicalKey(action)
        local components = controller and controller.Modules and controller.Modules.Components
        local keyboard = components and components.Input and components.Input.Keyboard
        if not keyboard then return false end
        local ok, value = pcall(keyboard.IsActionDown, keyboard, action)
        return ok and value
    end

    local function guard(wanted)
        if wanted then
            if not guardOwned and not attr("HoldingG") then fire("HoldG", {HoldingG = true}) guardOwned = true end
        elseif guardOwned then
            if not physicalKey("PostGuard") then fire("HoldG", {HoldingG = false}) end
            guardOwned = false
        end
    end

    local function sprint(wanted)
        if wanted then
            if not sprintOwned and not attr("Sprinting") then fire("Sprint", true) sprintOwned = true end
        elseif sprintOwned then
            if not physicalKey("Sprint") then fire("Sprint", false) end
            sprintOwned = false
        end
    end

    local function patch(object, key, wrapper, list)
        local record = {object = object, key = key, raw = rawget(object, key), wrapper = wrapper}
        table.insert(list or r.patches, record)
        object[key] = wrapper
    end

    local function restore(list)
        for i = #list, 1, -1 do
            local p = list[i]
            if p.object[p.key] == p.wrapper then p.object[p.key] = p.raw end
        end
        table.clear(list)
    end

    local function teamMate(model)
        if model == (state and state.data.model) then return true end
        local team, otherTeam = attr("Team"), attr("Team", model)
        if team ~= nil and team ~= 0 and otherTeam ~= nil then return team == otherTeam end
        local home, otherHome = attr("HomeTeam"), attr("HomeTeam", model)
        return attr("InGame") == true and home ~= nil and otherHome ~= nil and home == otherHome
    end

    local function participants()
        local folder = workspace:FindFirstChild("Characters")
        return folder and folder:GetChildren() or {}
    end

    local function sameCourt(model)
        local ours, theirs = attr("CourtNumber"), attr("CourtNumber", model)
        return ours == nil or theirs == ours
    end

    local function nearestOpponent(carrierOnly)
        local best, bestRoot, distance = nil, nil, math.huge
        if not root then return end
        for _, model in ipairs(participants()) do
            local part = model:FindFirstChild("HumanoidRootPart")
            if part and model.Name ~= "InvisCharacter" and sameCourt(model) and not teamMate(model) then
                local action = attr("Action", model)
                local carrier = attr("Basketball", model) or action == "Shooting" or action == "Dunking" or action == "CatchingPass"
                if not carrierOnly or carrier then
                    local d = horizontal(part.Position - root.Position).Magnitude
                    if d < distance then best, bestRoot, distance = model, part, d end
                end
            end
        end
        return best, bestRoot, distance
    end

    local function clearance(position)
        local distance = math.huge
        for _, model in ipairs(participants()) do
            local part = model:FindFirstChild("HumanoidRootPart")
            if part and model.Name ~= "InvisCharacter" and sameCourt(model) and not teamMate(model) then
                distance = math.min(distance, horizontal(part.Position - position).Magnitude)
            end
        end
        return distance
    end

    local function goalPart()
        local goal = attr("Goal")
        return typeof(goal) == "Instance" and goal:IsA("BasePart") and goal.Parent and goal or nil
    end

    local function courtBall()
        local courts = controller.Controllers.Courts
        local court = courts and courts.CurrentCourt
        local ball = court and court.Basketball
        if typeof(ball) == "Instance" and ball:IsA("BasePart") and ball.Parent then return ball end
        local target = attr("TargetBasketball")
        if typeof(target) == "Instance" and target:IsA("BasePart") and target.Parent then return target end
    end

    local function looseBall()
        for _, model in ipairs(participants()) do if sameCourt(model) and attr("Basketball", model) then return nil end end
        return courtBall()
    end

    local function updateBounds()
        local courts = controller.Controllers.Courts
        local court = courts and courts.CurrentCourt
        if boundsCourt == court and os.clock() < boundsAt then return end
        bounds, boundsCourt, boundsAt = nil, court, os.clock() + 2
        if not court or not court.model then return end
        local parts = {}
        for _, folder in ipairs(court.model:GetDescendants()) do
            if folder.Name == "OutOfBounds" then
                for _, part in ipairs(folder:GetDescendants()) do
                    if part:IsA("BasePart") and not (court.FullCourt and part.Name == "HalfCourtBound") then table.insert(parts, part) end
                end
            end
        end
        if #parts < 3 then return end
        local cf = parts[1].CFrame
        local lowX, highX, lowZ, highZ = math.huge, -math.huge, math.huge, -math.huge
        for _, part in ipairs(parts) do
            for _, x in ipairs({-0.5, 0.5}) do for _, z in ipairs({-0.5, 0.5}) do
                local q = cf:PointToObjectSpace(part.CFrame:PointToWorldSpace(Vector3.new(part.Size.X * x, 0, part.Size.Z * z)))
                lowX, highX, lowZ, highZ = math.min(lowX, q.X), math.max(highX, q.X), math.min(lowZ, q.Z), math.max(highZ, q.Z)
            end end
        end
        if highX - lowX > 12 and highZ - lowZ > 12 then bounds = {cf = cf, lowX = lowX + 3, highX = highX - 3, lowZ = lowZ + 3, highZ = highZ - 3} end
    end

    local function constrain(position)
        if not bounds then return position end
        local q = bounds.cf:PointToObjectSpace(position)
        local p = bounds.cf:PointToWorldSpace(Vector3.new(math.clamp(q.X, bounds.lowX, bounds.highX), q.Y, math.clamp(q.Z, bounds.lowZ, bounds.highZ)))
        return Vector3.new(p.X, position.Y, p.Z)
    end

    local function desiredDirection(movement)
        if not r.alive or paused() then return nil end
        local target = command
        if r.settings.AntiOutOfBounds then
            local direction = target and unit(target - root.Position) or movement.lastMoveDirection
            local projected = root.Position + (typeof(direction) == "Vector3" and direction or Vector3.zero) * 5
            local safe = constrain(projected)
            if horizontal(safe - projected).Magnitude > 0.1 then target = safe end
        end
        if not target then return nil end
        local delta = horizontal(target - root.Position)
        return delta.Magnitude > 0.8 and delta.Unit or Vector3.zero
    end

    local function releaseCharacter()
        command, comboSprint, r.combo, r.block, r.comboSprintUntil = nil, false, nil, nil, nil
        pcall(guard, false)
        pcall(sprint, false)
        if characterPatches then restore(characterPatches) end
        characterPatches = nil
        state, root, originalAttribute = nil, nil, nil
    end

    local function bindCharacter()
        local nextState = controller and controller.Character
        if nextState == state then return end
        releaseCharacter()
        if not nextState or not nextState.data or not nextState.Movement or not nextState.Movement.Types
            or type(nextState.Movement.SendMoveDirection) ~= "function" or type(nextState.Movement.UpdateMoveDirection) ~= "function" then return end
        state, root = nextState, nextState.ProxyCharacter or nextState.data.HumanoidRootPart
        originalAttribute = state.GetAttribute
        characterPatches = {}
        local rawAttribute = originalAttribute
        patch(state, "GetAttribute", function(self, key)
            local eligible = key == "CanMove" and (r.settings.DisableMovementLock or r.settings.NoStun)
                or key == "CanTurn" and (r.settings.DisableTurnLock or r.settings.NoStun)
                or (key == "Stunned" or key == "BumpRecovery") and r.settings.NoStun
            if r.alive and eligible and not paused() then
                if key == "CanMove" and (r.settings.DisableMovementLock or r.settings.NoStun) then return true end
                if key == "CanTurn" and (r.settings.DisableTurnLock or r.settings.NoStun) then return true end
                if key == "Stunned" and r.settings.NoStun then return false end
                if key == "BumpRecovery" and r.settings.NoStun then return 1 end
            end
            return rawAttribute(self, key)
        end, characterPatches)
        local movement = state.Movement
        local sendMove, updateMove = movement.SendMoveDirection, movement.UpdateMoveDirection
        patch(movement, "SendMoveDirection", function(self, direction)
            return sendMove(self, desiredDirection(self) or direction)
        end, characterPatches)
        patch(movement, "UpdateMoveDirection", function(self, dt)
            updateMove(self, dt)
            local direction = desiredDirection(self)
            if direction then
                self.lastMoveDirection, self.MoveDirection = direction, direction
                self.forwardValue = self.Root.CFrame.LookVector:Dot(direction)
                self.rightValue = self.Root.CFrame.RightVector:Dot(direction)
            end
        end, characterPatches)
        for _, kind in pairs(movement.Types) do
            if type(kind.UpdateSpeed) == "function" then
                local oldSpeed = kind.UpdateSpeed
                patch(kind, "UpdateSpeed", function(self, dt)
                    oldSpeed(self, dt)
                    if r.alive and r.settings.SpeedBoost and not paused() and movement.MoveDirection.Magnitude > 0.01
                        and state:GetAttribute("CanMove") and not blockedShots[attr("Action")] then
                        local speed = hasBall() and r.settings.OnBallSpeed or r.settings.OffBallSpeed
                        movement.WalkSpring:SetPosition(math.clamp(tonumber(speed) or 17, 1, 26))
                    end
                end, characterPatches)
            end
        end
    end

    local function parseCombo(text)
        local steps = {}
        for token in tostring(text):upper():gmatch("%a+") do
            if #token > 4 or token:find("[^ZXCVH]") or token:find("H") and token ~= "H" then return nil end
            table.insert(steps, token)
            if #steps > 12 then return nil end
        end
        return #steps > 0 and steps or nil
    end

    function r:QueueCombo(text)
        if not self.alive or paused() or not hasBall() or self.combo then return false end
        local steps = parseCombo(text)
        if not steps then self.lastError = "Use 1-12 steps containing Z, X, C, V; use H alone." return false end
        self.combo = {steps = steps, index = 1, at = os.clock()}
        self.lastError = nil
        return true
    end

    local function comboTick(now)
        local combo = r.combo
        if not combo then comboSprint = now < (r.comboSprintUntil or 0) return end
        if paused() or not hasBall() or blockedShots[attr("Action")] then r.combo, comboSprint = nil, false return end
        comboSprint = r.settings.SprintCombos == true
        if now < combo.at then return end
        if attr("Action") ~= "" and attr("Action") ~= "Dribbling" then return end
        if comboSprint then sprint(true) end
        fire("Dribble", combo.steps[combo.index], comboSprint, state.Movement.lastMoveDirection)
        combo.index += 1
        combo.at = now + 1 / math.clamp(tonumber(r.settings.DribbleSpeed) or 2, 0.5, 5)
        if combo.index > #combo.steps then
            r.combo = nil
            r.comboSprintUntil = comboSprint and now + 0.35 or 0
        end
    end

    local function autoPass()
        local goal = goalPart()
        if not goal or not hasBall() or blockedShots[attr("Action")] or shooting.shot and not shooting.shot.released then return end
        local best, bestScore = nil, -math.huge
        for _, model in ipairs(participants()) do
            local part = model:FindFirstChild("HumanoidRootPart")
            if part and model ~= state.data.model and sameCourt(model) and teamMate(model) then
                local distance = horizontal(part.Position - root.Position).Magnitude
                local space = clearance(part.Position)
                if distance > 6 and distance < 100 and space >= 12 then
                    local score = math.min(space, 30) - horizontal(part.Position - goal.Position).Magnitude * 0.12
                    if score > bestScore then best, bestScore = model, score end
                end
            end
        end
        if best and (clearance(root.Position) < 10 or horizontal(root.Position - goal.Position).Magnitude > 75) and ready("pass", 1.5) then
            fire("Pass", {Player = best.Name, PassType = 1})
            r.status = "Passing to " .. best.Name
        end
    end

    local function defense(now)
        local enemy, enemyRoot, distance = nearestOpponent(true)
        if not enemy then guard(false) return end
        local automatic = r.settings.FullAutoPlay
        if r.settings.AutoGuard or automatic then
            local prediction = r.settings.GuardPrediction and (tonumber(r.settings.PredictionTime) or 0.15) or 0
            local velocity = enemyRoot.AssemblyLinearVelocity
            local target = enemyRoot.Position + horizontal(velocity) * prediction
            local basket = attr("Goal", enemy)
            local toward = typeof(basket) == "Instance" and unit(basket.Position - target) or unit(root.Position - target)
            command = target + toward * (tonumber(r.settings.GuardDistance) or 5)
            guard(true)
            r.status = "Guarding " .. enemy.Name
        else guard(false) end
        local action = attr("Action", enemy)
        local shootingNow = action == "Shooting" or action == "Dunking" or action == "ContactLayup"
        if shootingNow and (r.settings.AutoBlock or automatic) and distance <= (tonumber(r.settings.BlockRange) or 10) then
            if not r.block or r.block.model ~= enemy then r.block = {model = enemy, at = now, done = false} end
            if not r.block.done and now - r.block.at >= (tonumber(r.settings.BlockDelay) or 100) / 1000
                and not attr("InAir") and ready("jump", 0.9) then
                fire("Jump") r.block.done = true
            end
        else r.block = nil end
        if (r.settings.AutoSteal or automatic) and distance <= 6.5 and attr("Basketball", enemy)
            and not shootingNow and attr("Action") == "" and ready("steal", 1.1) then fire("Steal") end
    end

    local function rebound()
        if not (r.settings.AutoRebound or r.settings.FullAutoPlay) then return false end
        local ball = looseBall()
        if not ball or not ball.Parent then return false end
        local distance = horizontal(ball.Position - root.Position).Magnitude
        if distance > 70 then return false end
        local velocity = ball.AssemblyLinearVelocity
        local lead = math.clamp(distance / 35, 0, 0.6)
        command = ball.Position + horizontal(velocity) * lead
        r.status = "Tracking loose ball"
        if distance < 10 and ball.Position.Y > root.Position.Y + 2 and velocity.Y < 0
            and not attr("InAir") and ready("jump", 1) then fire("Jump") end
        return true
    end

    local function worker(name, callback)
        if r.workers[name] then return end
        local thread
        thread = task.defer(function()
            local ok, message = pcall(callback)
            if r.alive and not ok then r.account = name .. ": " .. tostring(message):sub(1, 100) end
            r.workers[name] = nil
        end)
        r.workers[name] = thread
    end

    local function accountTick()
        local services = controller.Services
        if r.settings.AutoDailyTasks and services.DailyTaskService and ready("daily", 20) then
            worker("Daily tasks", function()
                local data = services.DailyTaskService:GetTasks()
                if not r.alive or not r.settings.AutoDailyTasks or type(data) ~= "table" then return end
                local claimed = 0
                for _, entry in ipairs(data.Tasks or {}) do
                    local key = tostring(data.Day) .. ":" .. tostring(entry.Id or entry.Index)
                    if entry.Completed and not entry.Claimed and entry.Index and not r.claims[key] then
                        if not r.alive or not r.settings.AutoDailyTasks then return end
                        local ok = services.DailyTaskService:ClaimTask(entry.Index)
                        if ok then r.claims[key] = true claimed += 1 end
                    end
                end
                r.account = claimed > 0 and ("Claimed " .. claimed .. " daily rewards") or "Daily tasks checked"
            end)
        end
        if r.settings.AutoUseBoosts and services.BoostService and ready("boosts", 15) then
            worker("Boosts", function()
                local data = controller.ProfileData and controller.ProfileData.Boosts or {}
                for name, boost in pairs(data) do
                    if not r.alive or not r.settings.AutoUseBoosts then return end
                    local selected = r.settings.BoostType or "All owned"
                    if (selected == "All owned" or selected == name) and (tonumber(boost.Games) or 0) > 0 and boost.Active == false then
                        local ok, active = services.BoostService:ToggleBoost(name)
                        if ok then boost.Active = active r.account = "Activated owned boost: " .. name end
                    end
                end
            end)
        end
        if r.settings.AutoRedeemCodes and services.CodeService and ready("codes", 3) then
            worker("Codes", function()
                local attempts = 0
                for token in tostring(r.settings.RedeemCodes or ""):gmatch("[^,%s;]+") do
                    if not r.alive or not r.settings.AutoRedeemCodes then return end
                    if #token <= 64 and not r.codes[token] then
                        r.codes[token] = true
                        local ok, message = services.CodeService:Redeem(token)
                        r.account = tostring(message or (ok and "Code redeemed" or "Code rejected")):sub(1, 100)
                        attempts += 1
                        if attempts >= 20 then break end
                        task.wait(1)
                    end
                end
                if tostring(r.settings.RedeemCodes or ""):match("^%s*$") then r.account = "Enter codes to redeem" end
            end)
        end
        if r.settings.AutoPositionSelection and services.InterfaceService and type(services.InterfaceService.SelectPlayNowCharacter) == "function"
            and ready("position", 2) then
            worker("Position selection", function()
                local scripts = localPlayer:FindFirstChild("PlayerScripts")
                local aero = scripts and scripts:FindFirstChild("Aero")
                local ui = aero and aero.Modules:FindFirstChild("UI")
                local group = ui and ui:FindFirstChild("PlayNowGame")
                local playNow = group and group:FindFirstChild("PlayNow")
                local module = playNow and playNow:FindFirstChild("PlayerSelection")
                if not module then return end
                local selection = require(module)
                if not selection.Active or selection.Selected or not selection.FramePlayers then return end
                local preferred = r.settings.PreferredPosition or "PG"
                local order = {preferred, "PG", "SG", "SF", "PF", "C"}
                for _, position in ipairs(order) do
                    local frame = selection.Frame and selection.Frame.Players:FindFirstChild(position)
                    if frame and frame:FindFirstChild("Use") and frame.Use.Visible and selection.FramePlayers[position] then
                        if not r.alive or not r.settings.AutoPositionSelection then return end
                        local ok, message = services.InterfaceService:SelectPlayNowCharacter(position)
                        if ok then
                            privileged(function()
                                selection.Selected = true
                                selection.PlayNow:StopCamera()
                                selection.GuiObject.Enabled = false
                                local blur = game:GetService("Lighting"):FindFirstChild("SelectionBlur")
                                if blur then blur.Enabled = false end
                            end)
                            r.account = "Selected position " .. position
                        else r.account = tostring(message or "Position unavailable") end
                        return
                    end
                end
            end)
        end
    end

    function r:Set(key, value)
        self.settings[key] = value
        if key == "FullAutoPlay" then shooting:SetFullAuto(value == true and not paused()) end
        if key == "CustomCombo" then self.combo = nil end
        if not value then
            if key == "AutoGuard" and not self.settings.FullAutoPlay then guard(false) command = nil end
            if key == "FullAutoPlay" then command = nil guard(false) end
            if key == "AutoDribble" or key == "AutoAnkleBreaker" then self.combo = nil comboSprint = false end
            if key == "AutoSprint" or key == "SprintCombos" or key == "SprintWhileGuarding" or key == "FullAutoPlay" then sprint(false) end
            if key == "AutoRebound" then command = nil end
        end
    end

    function r:Destroy()
        if not self.alive then return end
        self.alive = false
        shooting:SetFullAuto(false)
        releaseCharacter()
        for _, connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        for _, thread in pairs(self.workers) do pcall(task.cancel, thread) end
        table.clear(self.workers)
        restore(self.patches)
    end

    for key, control in pairs(controls) do
        r.settings[key] = control.Value
        local name = key
        control:OnChanged(function(value) r:Set(name, value) end)
    end
    local oldUnload = Window.Unload
    Window.Unload = function(self, ...) r:Destroy() return oldUnload(self, ...) end
    Window.Destroy = Window.Unload
    connect(Window.gui.Destroying, function() r:Destroy() end)
    connect(localPlayer.Idled, function()
        if r.alive and r.settings.AntiAFK then
            privileged(function()
                local virtualUser = game:GetService("VirtualUser")
                virtualUser:CaptureController()
                virtualUser:ClickButton2(Vector2.zero)
            end)
        end
    end)

    connect(RunService.Heartbeat, function()
        if not r.alive or Window.dead then r:Destroy() return end
        local now = os.clock()
        if now >= nextResolve then
            nextResolve = now + 2
            local scripts = localPlayer:FindFirstChild("PlayerScripts")
            local aero = scripts and scripts:FindFirstChild("Aero")
            local folder = aero and aero:FindFirstChild("Controllers")
            local module = folder and folder:FindFirstChild("Player")
            if module then
                local ok, p = pcall(require, module)
                if ok and p.Services and p.Controllers then controller = p end
            end
        end
        if controller then
            bindCharacter()
            if now >= nextAccount then nextAccount = now + 1 accountTick() end
            if now >= nextThink then
                nextThink = now + 0.1
                command = nil
                shooting:SetFullAuto(r.settings.FullAutoPlay == true and not paused())
                if paused() then
                    guard(false) sprint(false) r.combo, comboSprint = nil, false
                    r.status = state and "Paused outside active play" or "Waiting for character"
                else
                    updateBounds()
                    r.status = "Ready"
                    local possession = hasBall()
                    if possession then
                        guard(false)
                        if r.settings.FullAutoPlay then
                            local goal = goalPart()
                            if goal and not blockedShots[attr("Action")] then
                                command = goal.Position - unit(goal.Position - root.Position) * 12
                                r.status = "Attacking basket"
                            end
                        end
                        local enemy, enemyRoot, distance = nearestOpponent(false)
                        if not r.combo and not blockedShots[attr("Action")] and attr("Action") == "" then
                            if (r.settings.AutoAnkleBreaker or r.settings.FullAutoPlay) and enemy and distance < (r.settings.DribbleDistance or 12) and ready("ankle", 2) then
                                local side = root.CFrame.RightVector:Dot(enemyRoot.Position - root.Position)
                                r:QueueCombo(side > 0 and "ZC X" or "CZ X")
                            elseif r.settings.AutoDribble and (not enemy or distance <= (r.settings.DribbleDistance or 12)) and ready("combo", 2) then
                                r:QueueCombo(r.settings.CustomDribbleCombos and r.settings.CustomCombo or "Z C X")
                            elseif r.settings.AutoSwitchHands and ready("switch", 1.2) then fire("Dribble", "H") end
                        end
                        if r.settings.AutoPass or r.settings.FullAutoPlay then autoPass() end
                    else
                        if not rebound() then defense(now) else guard(false) end
                    end
                    comboTick(now)
                    local moving = state.Movement.lastMoveDirection.Magnitude > 0.1 or command ~= nil
                    local wantsSprint = moving and (r.settings.AutoSprint or r.settings.FullAutoPlay
                        or guardOwned and r.settings.SprintWhileGuarding or comboSprint)
                    sprint(wantsSprint and (tonumber(attr("Stamina")) or 0) > 1)
                end
            end
        end
        if now >= nextRender then
            nextRender = now + 0.4
            privileged(function()
                readouts.State:SetValue(controller and r.status or "Waiting for game controls")
                readouts.Account:SetValue(r.account)
                readouts.Error:SetValue(r.lastError and r.lastError:sub(1, 80) or "None")
                readouts.Bounds:SetValue(bounds and "Court boundaries found" or "No court boundaries")
            end)
        end
    end)
    return r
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

Tabs.Defense = Tabs.Main:AddTab("Defense", "shield")
Tabs.Dribbling = Tabs.Main:AddTab("Dribbling", "repeat")
Tabs.Player = Tabs.Main:AddTab("Player", "user")
Tabs.Automation = Tabs.Main:AddTab("Automation", "bot")

local GameplayOptions = {}
local function addToggle(section, id, text, tooltip, unavailable)
    local control = section:AddToggle(id, {Text = text, Default = false, Tooltip = tooltip, Save = not unavailable})
    GameplayOptions[id] = control
    if unavailable then
        control:SetValue(false)
        control:SetDisabled(true)
        control.opts.Save = false
    end
    return control
end
local function addSlider(section, id, text, low, high, default, increment, suffix, tooltip)
    local control = section:AddSlider(id, {Text = text, Min = low, Max = high, Default = default, Increment = increment, Suffix = suffix, Tooltip = tooltip})
    GameplayOptions[id] = control
    return control
end

local Guard = Tabs.Defense:AddLeftSection("Guarding", "shield")
addToggle(Guard, "AutoGuard", "Auto Guard", "Moves between the ball carrier and their basket, using normal guard input.")
addSlider(Guard, "GuardDistance", "Guard distance", 2, 16, 5, 0.5, " studs")
addToggle(Guard, "GuardPrediction", "Guard Prediction", "Leads the ball carrier using their current horizontal velocity.")
addSlider(Guard, "PredictionTime", "Prediction time", 0, 0.5, 0.15, 0.01, " s")
addToggle(Guard, "SprintWhileGuarding", "Sprint While Guarding", "Holds sprint while the script guards; stops when guard automation stops.")

local Stops = Tabs.Defense:AddRightSection("Stops", "hand")
addToggle(Stops, "AutoBlock", "Auto Block", "Attempts one jump per nearby shot after the chosen delay.")
addSlider(Stops, "BlockRange", "Block range", 3, 20, 10, 0.5, " studs")
addSlider(Stops, "BlockDelay", "Block delay", 0, 500, 100, 10, " ms")
addToggle(Stops, "AutoSteal", "Auto Steal", "Uses normal steal input when the opposing carrier is within reach.")
local Rebounds = Tabs.Defense:AddLeftSection("Rebounds", "target")
addToggle(Rebounds, "AutoRebound", "Auto Rebound", "Tracks a loose court ball and jumps for a nearby descending rebound.")
addToggle(Rebounds, "BallMagnet", "Ball Magnet - unavailable", "The ball is server-owned. A working ball-pull integration has not been verified.", true)

local Dribble = Tabs.Dribbling:AddLeftSection("Dribbling", "repeat")
addToggle(Dribble, "AutoDribble", "Auto Dribble", "Runs the selected input sequence while you have possession.")
addToggle(Dribble, "AutoAnkleBreaker", "Auto Ankle Breaker (combo)", "Attempts a counter-direction combo against a close defender. Ankle-break results remain game-controlled.")
addToggle(Dribble, "AutoSwitchHands", "Auto Switch Hands", "Sends the game's switch-hand input while holding the ball.")
addSlider(Dribble, "DribbleSpeed", "Dribble speed", 0.5, 5, 2, 0.5, " inputs/s", "Controls input cadence; does not change server animation speed.")
addSlider(Dribble, "DribbleDistance", "Dribble distance", 3, 30, 12, 1, " studs", "Distance from a defender at which automatic combos trigger.")
addToggle(Dribble, "SprintCombos", "Sprint Combos", "Uses sprint for combo inputs and releases script-owned sprint afterward.")

local Combos = Tabs.Dribbling:AddRightSection("Custom Combos", "keyboard")
addToggle(Combos, "CustomDribbleCombos", "Custom Dribble Combos", "Auto Dribble uses the custom sequence when enabled.")
GameplayOptions.CustomCombo = Combos:AddInput("CustomCombo", {
    Text = "Combo sequence", Default = "Z C X", Placeholder = "Z C X / H switches hands",
    Tooltip = "Up to 12 space-separated steps. Each step uses Z, X, C, V, or H alone.",
})
GameplayOptions.ComboPreset = Combos:AddDropdown("ComboPreset", {
    Text = "Combo preset", Values = {"Crossover", "Behind Back", "Escape", "Custom"}, Default = "Crossover",
})
local Gameplay
GameplayOptions.ComboPreset:OnChanged(function(value)
    local presets = {Crossover = "Z C X", ["Behind Back"] = "X Z C", Escape = "ZC X C"}
    if presets[value] then GameplayOptions.CustomCombo:SetValue(presets[value]) end
end)
local function macro(id, text, sequence)
    Combos:AddKeybind(id, {
        Text = text, Default = Enum.KeyCode.Unknown, Mode = "Hold", ShowInTray = true,
        Changed = function(active)
            if active and Gameplay then Gameplay:QueueCombo(sequence or GameplayOptions.CustomCombo.Value) end
        end,
    })
end
macro("DribbleMacroCustom", "Custom combo key")
macro("DribbleMacroCross", "Crossover key", "Z C X")
macro("DribbleMacroEscape", "Escape combo key", "ZC X C")

local Movement = Tabs.Player:AddLeftSection("Movement", "footprints")
addToggle(Movement, "AutoSprint", "Auto Sprint", "Holds normal sprint input while moving, subject to game stamina.")
addToggle(Movement, "SpeedBoost", "Speed Boost (local)", "Changes local proxy movement speed. Server corrections can still apply.")
addSlider(Movement, "OnBallSpeed", "On-ball speed", 1, 26, 18, 0.5, " studs/s")
addSlider(Movement, "OffBallSpeed", "Off-ball speed", 1, 26, 20, 0.5, " studs/s")
addToggle(Movement, "AntiOutOfBounds", "Anti Out of Bounds", "Steers movement away from the current court's boundary strips.")

local Recovery = Tabs.Player:AddRightSection("Local Recovery", "move")
addToggle(Recovery, "NoStun", "No Stun (local)", "Restores local movement and turning after a stun. Does not clear server stun state.")
addToggle(Recovery, "DisableMovementLock", "Disable Movement Lock (local)", "Overrides the local movement lock; server action restrictions remain.")
addToggle(Recovery, "DisableTurnLock", "Disable Turn Lock (local)", "Overrides the local turn lock; server action restrictions remain.")
addToggle(Recovery, "InfiniteStamina", "Infinite Stamina - unavailable", "The client stamina component only renders the meter. Server stamina cannot be overridden through a verified interface.", true)

local Play = Tabs.Automation:AddLeftSection("Auto Play", "bot")
addToggle(Play, "FullAutoPlay", "Full Auto Play", "Coordinates moving, open shots, defense, rebounds and passing inside active play.")
addToggle(Play, "AutoPass", "Auto Pass to Open Teammates", "Passes when pressured or out of shooting range, using same-court teammate and clearance checks.")
addToggle(Play, "AutoPositionSelection", "Auto Position Selection", "Selects an available Play Now position on the pregame build screen.")
GameplayOptions.PreferredPosition = Play:AddDropdown("PreferredPosition", {Text = "Preferred position", Values = {"PG", "SG", "SF", "PF", "C"}, Default = "PG"})
addToggle(Play, "AntiAFK", "Anti AFK", "Sends an idle-prevention input only when Roblox signals inactivity.")

local Rewards = Tabs.Automation:AddRightSection("Daily Tasks & Boosts", "gift")
addToggle(Rewards, "AutoDailyTasks", "Auto Daily Tasks (claim)", "Claims completed daily tasks. Does not fabricate progress or buy rerolls.")
addToggle(Rewards, "AutoUseBoosts", "Auto Use Boosts", "Activates selected boosts already in your inventory. Does not purchase boosts.")
GameplayOptions.BoostType = Rewards:AddDropdown("BoostType", {Text = "Boost type", Values = {"All owned", "2xCoins", "2xRepEXP", "2xBadgeEXP"}, Default = "All owned"})
local Codes = Tabs.Automation:AddLeftSection("Codes", "ticket")
GameplayOptions.RedeemCodes = Codes:AddInput("RedeemCodes", {Text = "Codes", Default = "", Placeholder = "Comma-separated codes", Tooltip = "Each entered code is attempted once per session."})
addToggle(Codes, "AutoRedeemCodes", "Auto Redeem Codes", "Redeems your entered codes with a delay between attempts.")
Codes:AddButton({Text = "Reset code attempts", Callback = function() if Gameplay then table.clear(Gameplay.codes) end end})

local RuntimePanel = Tabs.Automation:AddRightSection("Runtime", "activity")
local GameplayReadouts = {
    State = RuntimePanel:AddReadout("GameplayState", {Text = "State", Default = "Connecting", Save = false}),
    Account = RuntimePanel:AddReadout("GameplayAccount", {Text = "Rewards", Default = "Idle", Save = false}),
    Bounds = RuntimePanel:AddReadout("GameplayBounds", {Text = "Boundaries", Default = "No court", Save = false}),
    Error = RuntimePanel:AddReadout("GameplayError", {Text = "Last error", Default = "None", Save = false}),
}
local presetCallback = GameplayOptions.ComboPreset.opts.Callback
Gameplay = createGameplayRuntime(Window, Runtime, GameplayOptions, GameplayReadouts)
GameplayOptions.ComboPreset:OnChanged(function(value)
    Gameplay:Set("ComboPreset", value)
    presetCallback(value)
end)
Window.GameplayOptions = GameplayOptions
Window.GameplayRuntime = Gameplay

Tabs.Home:BuildHome()
buildSystemTabs(Tabs)
Window:LoadAutoloadConfig()

return Window
