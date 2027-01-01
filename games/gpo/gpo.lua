local GPO_WORLD_PLACE_ID = 3978370137
local GPO_LOBBY_PLACE_ID = 1730877806
assert(game.PlaceId == GPO_WORLD_PLACE_ID or game.PlaceId == GPO_LOBBY_PLACE_ID,
    "Aetheris GPO: join the GPO lobby or game world before running this script.")

local url = "https://raw.githubusercontent.com/zulquix/aetheris/92ef655219fdf884a60b1399d677a3b6155832f8/Library.lua"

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
    Tier = "Freemium",
    Version = "v1.2",
    Size = UDim2.fromOffset(760, 560),
    ToggleKey = Enum.KeyCode.RightShift,
    KeybindTray = true,
    GameName = "GPO",
    SingletonId = "AetherisGPO",
    ConfigFolder = game.PlaceId == GPO_LOBBY_PLACE_ID and "Aetheris/GPOLobbyConfigs" or "Aetheris/GPOConfigs",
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

local function buildLobbyMenu(page)
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local player = Players.LocalPlayer
    local alive, applying = true, false
    local autoThread, applyThread
    local playInFlight = false
    local controls, pending, baseline = {}, {}, {}
    local definitions = {}

    Window.gui.Destroying:Once(function()
        alive = false
        if autoThread then pcall(task.cancel, autoThread); autoThread = nil end
        if applyThread then pcall(task.cancel, applyThread); applyThread = nil end
    end)

    local lobby = page:AddLeftSection("Lobby", "gpo-lobby")
    local autoPlay = lobby:AddToggle("LobbyAutoPlay", {
        Text = "Auto Play", Default = false, Save = false,
        Tooltip = "Automatically presses Play when the lobby is ready.",
    })
    local appearance = page:AddLeftSection("Customization", "user-pen")
    local body = page:AddRightSection("Body", "sliders-horizontal")
    local colors = page:AddRightSection("Colors", "palette")
    local apply = colors:AddButton({
        Id = "LobbyApplyCustomization", Text = "Apply", Icon = "check", Style = "Primary",
    })
    apply:SetDisabled(true)

    local stats = ReplicatedStorage:WaitForChild("Stats" .. player.Name, 30)
    local customization = stats and stats:WaitForChild("Customization", 30)
    local events = ReplicatedStorage:WaitForChild("Events", 15)
    local setRemote = events and events:WaitForChild("set", 15)
    if not alive then return end
    if not customization or not setRemote then
        appearance:AddLabel("Character data has not loaded. Run Aetheris again.")
        return
    end

    local modules = ReplicatedStorage:WaitForChild("Modules", 15)
    local client = modules and modules:WaitForChild("Client", 15)
    local controllerModule = client and client:WaitForChild("UIController", 15)
    local controller, menuLoading, menuModule, previewRoot
    pcall(function()
        controller = require(controllerModule)
        menuLoading = require(client.MenuLoading)
        previewRoot = controllerModule.Guis.Core.Customization
        menuModule = require(controllerModule.Guis.Core.Menu)
    end)

    autoPlay:OnChanged(function(enabled)
        if autoThread then pcall(task.cancel, autoThread); autoThread = nil end
        if not enabled or not alive then return end
        autoThread = task.spawn(function()
            local nextAttempt = 0
            while alive and autoPlay.Value do
                if not applying and not playInFlight and os.clock() >= nextAttempt and controller and menuModule
                    and menuModule.Initialized and not controller.Busy
                    and (not menuLoading or not menuLoading.IsTeleporting()) then
                    local gui = player:FindFirstChild("PlayerGui")
                    local start = gui and gui:FindFirstChild("Start")
                    local menu = start and start:FindFirstChild("Menu")
                    local main = menu and menu:FindFirstChild("Main")
                    local button = main and main:FindFirstChild("PlayButton")
                    local splash = start and start:FindFirstChild("StartScreen")
                    if start and start.Enabled and _G.loadingFinished
                        and ((splash and splash.Visible) or controller.CurrentlyIn ~= "Menu") then
                        playInFlight = true
                        task.spawn(function()
                            local ok, err = pcall(controller.UIUtils.OpenPage, controller, "Menu")
                            playInFlight = false
                            if not ok then warn("[Aetheris GPO] Open lobby: " .. tostring(err)) end
                        end)
                    elseif start and start.Enabled and menu and menu.Visible and button
                        and button.Visible and button.Interactable and controller.CurrentlyIn == "Menu" then
                        nextAttempt = os.clock() + 12
                        -- Use the same action as the game's Play button, including its teleport screen.
                        playInFlight = true
                        task.spawn(function()
                            local ok, err = pcall(menuModule.ButtonFunctions.PlayButton, controller)
                            playInFlight = false
                            if not ok then warn("[Aetheris GPO] Auto Play: " .. tostring(err)) end
                        end)
                    end
                end
                task.wait(0.5)
            end
            autoThread = nil
        end)
    end)

    local assets = ReplicatedStorage:WaitForChild("Customizaion", 15)
    local owned = {}
    local packs = {
        { id = 11023931, eyes = 7, mouths = 7 },
        { id = 1785529928, eyes = 9, mouths = 9 },
        { id = 1786028276, eyes = 8, mouths = 8 },
    }
    local ownershipRemaining = #packs
    for index, pack in ipairs(packs) do
        task.spawn(function()
            local ok, result = pcall(function()
                return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(player.UserId, pack.id)
            end)
            owned[index] = ok and result == true
            ownershipRemaining -= 1
        end)
    end
    local ownershipDeadline = os.clock() + 8
    while alive and ownershipRemaining > 0 and os.clock() < ownershipDeadline do task.wait(0.05) end
    if not alive then return end

    local function availableIds(folderName, maximum, field)
        local ids, seen = {}, {}
        local folder = assets and assets:FindFirstChild(folderName)
        if folder then
            for _, item in ipairs(folder:GetChildren()) do
                local id = tonumber(item.Name:match("^" .. folderName .. "(%d+)$"))
                if id and id >= 1 and id <= maximum then seen[id] = true end
            end
        end
        if field == "Eye" or field == "Mouth" then
            local start = field == "Eye" and 74 or 36
            for index, pack in ipairs(packs) do
                local count = field == "Eye" and pack.eyes or pack.mouths
                if not owned[index] then
                    for id = start + 1, start + count do seen[id] = nil end
                end
                start += count
            end
        end
        -- Preserve special IDs already worn without presenting missing catalog entries.
        local current = customization:FindFirstChild(field)
        if current then seen[current.Value] = true end
        for id in pairs(seen) do table.insert(ids, id) end
        table.sort(ids)
        return ids
    end

    local function register(field, control, definition)
        controls[field], pending[field] = control, control.Value
        baseline[field] = customization[field].Value
        definition.key, definition.control = field, control
        table.insert(definitions, definition)
        control:OnChanged(function(value) pending[field] = value end)
        Window:watch(customization[field].Changed, function(value)
            if not alive or applying then return end
            local clean = pending[field] == baseline[field]
            baseline[field] = value
            if clean then
                control:SetValue(value, nil, true)
                pending[field] = control.Value
            end
        end)
    end

    local function slider(section, field, text, minimum, maximum, ids, moduleName, argument)
        local valueObject = customization:WaitForChild(field, 10)
        if not valueObject or not alive then return end
        local current = valueObject.Value
        minimum, maximum = math.min(minimum, current), math.max(maximum, current)
        local control = section:AddSlider("LobbyCustom_" .. field, {
            Text = text, Min = minimum, Max = maximum, Default = current, Increment = 1, Save = false,
        })
        if ids and #ids > 0 then
            local normalize = control.normalize
            function control:normalize(value)
                value = normalize(self, value)
                local nearest, distance = ids[1], math.huge
                for _, id in ipairs(ids) do
                    local delta = math.abs(id - value)
                    if delta < distance then nearest, distance = id, delta end
                end
                return nearest
            end
        end
        register(field, control, { module = moduleName, argument = argument })
    end

    local totalHair = tonumber(workspace:GetAttribute("TotalHairs")) or 256
    for _, definition in ipairs({
        { "Hair1", "Primary hair", "Hair", totalHair, "Hair", "1" },
        { "Hair2", "Secondary hair", "Hair", totalHair, "Hair", "2" },
        { "Shirt", "Shirt", "Shirt", 24, "Clothing", "Shirt" },
        { "Pants", "Pants", "Pants", 22, "Clothing", "Pants" },
        { "Shoe", "Shoes", "Shoe", 12, "Shoe" },
        { "Eye", "Eyes", "Eye", 98, "Facal", "Eye" },
        { "Mouth", "Mouth", "Mouth", 60, "Facal", "Mouth" },
    }) do
        local field, text, folderName, max, preview, argument = unpack(definition)
        local ids = availableIds(folderName, max, field)
        slider(appearance, field, text, ids[1] or 1, ids[#ids] or max, ids, preview, argument)
    end

    local skinMin, skinMax = 1, 7
    pcall(function()
        skinMin, skinMax = require(modules.Shared.RaceRollRates).skinRange(customization.Race.Value)
    end)
    slider(body, "SkinColor", "Skin", skinMin, skinMax, nil, "Skin")
    slider(body, "Height", "Height", 9, 11, nil, "BodyScale", "Height")
    slider(body, "Width", "Width", 8, 11, nil, "BodyScale", "Width")
    slider(body, "Depth", "Depth", 9, 11, nil, "BodyScale", "Depth")

    -- Keep Apply after every color field, at the end of the section.
    for _, entry in ipairs({
        { "Hair1Color", "Primary hair", "Hair1" }, { "Hair2Color", "Secondary hair", "Hair2" },
        { "ShirtPri", "Primary shirt", "Shirt" }, { "ShirtSec", "Secondary shirt", "Shirt" },
        { "PantsPri", "Primary pants", "Pants" }, { "PantsSec", "Secondary pants", "Pants" },
        { "ShoeColor", "Shoes", "Shoe" },
    }) do
        local field, text, previewKey = unpack(entry)
        local valueObject = customization:FindFirstChild(field)
        if valueObject and valueObject:IsA("Color3Value") then
            local control = colors:AddColorPicker("LobbyCustom_" .. field, {
                Text = text, Default = valueObject.Value, Save = false,
            })
            register(field, control, { previewKey = previewKey })
        end
    end
    -- Section rows determine order; move the existing Apply button below its fields.
    for index, row in ipairs(colors.rows) do
        if row == apply then table.remove(colors.rows, index); break end
    end
    table.insert(colors.rows, apply)
    colors:layout()
    apply:SetDisabled(false)
    apply.opts.Callback = function()
        if applying or not alive then return end
        local snapshot, changed = {}, {}
        for _, definition in ipairs(definitions) do
            local key = definition.key
            snapshot[key] = pending[key]
            if customization[key].Value ~= snapshot[key] then table.insert(changed, definition) end
        end
        if #changed == 0 then
            Window:Notify("Customization", "Your character already wears these settings.")
            return
        end
        applying = true
        apply:SetDisabled(true)
        for _, control in pairs(controls) do control:SetDisabled(true) end
        applyThread = task.spawn(function()
            local ok, err = pcall(function()
                for _, definition in ipairs(changed) do
                    if not alive then return end
                    setRemote:FireServer(definition.key, snapshot[definition.key])
                    task.wait(0.12)
                end
            end)
            local deadline = os.clock() + 5
            local rejected = {}
            repeat
                table.clear(rejected)
                for _, definition in ipairs(changed) do
                    if customization[definition.key].Value ~= snapshot[definition.key] then
                        table.insert(rejected, definition.key)
                    end
                end
                if #rejected == 0 or not alive or not ok then break end
                task.wait(0.1)
            until os.clock() >= deadline
            if not alive then return end

            local previewFields = {}
            for _, definition in ipairs(changed) do
                local key = definition.key
                if customization[key].Value == snapshot[key] then
                    previewFields[definition.previewKey or key] = true
                end
            end
            for _, definition in ipairs(definitions) do
                baseline[definition.key] = customization[definition.key].Value
                definition.control:SetDisabled(false)
            end
            applying = false
            applyThread = nil
            apply:SetDisabled(false)
            if not ok then
                warn("[Aetheris GPO] Apply: " .. tostring(err))
                Window:Notify("Customization", "Apply was interrupted. Press Apply to retry remaining changes.")
            elseif #rejected > 0 then
                Window:Notify("Customization", "Some settings were not accepted: " .. table.concat(rejected, ", "))
            else
                Window:Notify("Customization", "All selected settings applied.")
            end
            -- Game preview modules run separately so they cannot change the UI task's capabilities.
            task.spawn(function()
                if not alive then return end
                -- The lobby renders cosmetics on the client after the server accepts each value.
                if previewRoot and player.Character then
                    for _, definition in ipairs(definitions) do
                        if definition.module and previewFields[definition.key] then
                            local previewOK, previewError = pcall(function()
                                require(previewRoot[definition.module]):Apply(
                                    customization[definition.key].Value, definition.argument)
                            end)
                        if not previewOK then
                            warn("[Aetheris GPO] Customization preview: " .. tostring(previewError))
                        end
                    end
                end
            end
            end)
        end)
    end
end

-- Lobby navigation and settings load without initializing world features.
if game.PlaceId == GPO_LOBBY_PLACE_ID then
    local tabs = {}
    tabs.Main = Window:AddTabGroup("Main", "layout-grid", "General")
    tabs.Lobby = tabs.Main:AddTab("Lobby Menu", "gpo-lobby")
    tabs.Profiles = Window:AddTab("Profiles", "user-pen", "System")
    tabs.Preferences = Window:AddTab("Preferences", "user-cog", "System")
    buildLobbyMenu(tabs.Lobby)
    buildSystemTabs(tabs)
    tabs.Main:SetFolded(false, true)
    Window:SelectTab(tabs.Main, tabs.Lobby)
    Window:LoadAutoloadConfig()
    return Window
end

local Tabs = {
    Home = Window:AddTab("Home", "birdhouse", "General"),
    Main = Window:AddTabGroup("Main", "layout-grid", "General"),
    Misc = Window:AddTabGroup("Misc", "sliders-horizontal", "General"),
    Visuals = Window:AddTabGroup("Visuals", "eye", "General"),
    Profiles = Window:AddTab("Profiles", "user-pen", "System"),
    Preferences = Window:AddTab("Preferences", "user-cog", "System"),
}

Tabs.KaitunFarm = Tabs.Main:AddTab("Kaitun Farm", "kraken")
Tabs.EntityFarm = Tabs.Main:AddTab("Entity Farm", "entity-farm")
Tabs.PeliFarm = Tabs.Main:AddTab("Peli Farm", "rbxassetid://106616191863462")
Tabs.Player = Tabs.Visuals:AddTab("Player", "gpo-player")
Tabs.Entities = Tabs.Visuals:AddTab("Entities", "gpo-monster")
Tabs.World = Tabs.Visuals:AddTab("World", "gpo-world")
Tabs.MiscPlayer = Tabs.Misc:AddTab("Player", "gpo-movement")
Tabs.Visuals:SetFolded(true,true)
Tabs.Misc:SetFolded(true,true)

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

local entityFarmOptions = {}
do
    local targets = Tabs.EntityFarm:AddLeftSection("Entity Farm", "entity-farm")
    entityFarmOptions.Mob = targets:AddDropdown("EntityFarmMob", {
        Text = "Target mob", Values = {}, AllowNull = true, Placeholder = "Select a mob...",
        Tooltip = "One entry per mob name. Targets stay listed after death or despawn.",
    })
    entityFarmOptions.Running = targets:AddToggle("EntityFarmEnabled", {
        Text = "Start autofarm", Default = false, Save = false,
        Tooltip = "Farms with Melee, automatically attacking, blocking incoming swings, and switching targets.",
    })
    entityFarmOptions.Position = targets:AddDropdown("EntityFarmPosition", {
        Text = "Position", Values = { "Orbit", "Above", "Behind", "Front", "Left", "Right" },
        Default = "Orbit",
    })
    entityFarmOptions.Offset = targets:AddSlider("EntityFarmOffset", {
        Text = "Distance", Min = 2, Max = 5, Default = 5, Increment = .25, Suffix = " studs",
        Tooltip = "Distance from the target. Kept within the built-in melee reach.",
    })
    entityFarmOptions.Speed = targets:AddSlider("EntityFarmTravelSpeed", {
        Text = "Tween speed", Min = 20, Max = 200, Default = 40, Increment = 5, Suffix = " studs/s",
    })
    entityFarmOptions.SwitchDelay = targets:AddSlider("EntityFarmSwitchDelay", {
        Text = "Target switch delay", Min = 0, Max = 1, Default = .1, Increment = .05, Suffix = "s",
    })
    entityFarmOptions.OrbitSpeed = targets:AddSlider("EntityFarmOrbitSpeed", {
        Text = "Orbit speed", Min = 30, Max = 1440, Default = 720, Increment = 30, Suffix = " deg/s",
        Visible = true,
    })
    entityFarmOptions.Position:OnChanged(function(value)
        entityFarmOptions.OrbitSpeed:SetVisible(value == "Orbit")
    end)
    local equip = Tabs.EntityFarm:AddRightSection("Auto Equip", "target")
    entityFarmOptions.Weapon = equip:AddDropdown("EntityFarmWeapon", {
        Text = "Weapon", Values = { "Melee" }, Default = "Melee", AllowNull = true, Placeholder = "Select a weapon...",
        Tooltip = "Melee attacks automatically during autofarm. More farming weapons will be added later.",
    })
    entityFarmOptions.AutoEquip = equip:AddToggle("EntityFarmAutoEquip", {
        Text = "Auto equip", Default = false, Save = false,
        Tooltip = "Keeps the selected weapon equipped outside autofarm. Autofarm equips Melee automatically.",
    })
end
local espOptions = {}
do
    local PlayerESP = Tabs.Player:AddLeftSection("Player ESP", "user")
    espOptions.Enabled = PlayerESP:AddToggle("PlayerESP", { Text = "Enable ESP", Default = false })
    espOptions.Box = PlayerESP:AddToggle("ESPBox", { Text = "Box", Default = true })
    espOptions.BoxStyle = PlayerESP:AddDropdown("ESPBoxStyle", { Text = "Box style", Values = { "Corners", "Outline" }, Default = "Corners" })
    espOptions.Fill = PlayerESP:AddToggle("ESPBoxFill", { Text = "Box fill", Default = false })
    espOptions.HealthBar = PlayerESP:AddToggle("ESPHealthBar", { Text = "Health bar", Default = true })
    espOptions.HealthText = PlayerESP:AddToggle("ESPHealthText", { Text = "Health text", Default = true })
    espOptions.Name = PlayerESP:AddToggle("ESPName", { Text = "Name", Default = true })
    espOptions.Weapon = PlayerESP:AddToggle("ESPWeapon", { Text = "Weapon", Default = true })
    espOptions.Distance = PlayerESP:AddToggle("ESPDistance", { Text = "Distance", Default = true })
    local Extras = Tabs.Player:AddRightSection("ESP extras", "sliders-horizontal")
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

local entityOptions = {}
do
    local EntityESP = Tabs.Entities:AddLeftSection("Entity ESP", "user")
    entityOptions.Enabled = EntityESP:AddToggle("EntityESP", { Text = "Enable ESP", Default = false })
    entityOptions.Box = EntityESP:AddToggle("EntityESPBox", { Text = "Box", Default = true })
    entityOptions.BoxStyle = EntityESP:AddDropdown("EntityESPBoxStyle", { Text = "Box style", Values = { "Corners", "Outline" }, Default = "Corners" })
    entityOptions.Fill = EntityESP:AddToggle("EntityESPBoxFill", { Text = "Box fill", Default = false })
    entityOptions.HealthBar = EntityESP:AddToggle("EntityESPHealthBar", { Text = "Health bar", Default = true })
    entityOptions.HealthText = EntityESP:AddToggle("EntityESPHealthText", { Text = "Health text", Default = true })
    entityOptions.Name = EntityESP:AddToggle("EntityESPName", { Text = "Name", Default = true })
    entityOptions.Weapon = EntityESP:AddToggle("EntityESPWeapon", { Text = "Weapon", Default = true })
    entityOptions.Distance = EntityESP:AddToggle("EntityESPDistance", { Text = "Distance", Default = true })
    local Extras = Tabs.Entities:AddRightSection("ESP extras", "sliders-horizontal")
    entityOptions.Tracers = Extras:AddToggle("EntityESPTracers", { Text = "Tracers", Default = false })
    entityOptions.Chams = Extras:AddToggle("EntityESPChams", { Text = "Chams", Default = false })
    entityOptions.Arrows = Extras:AddToggle("EntityESPOffscreenArrows", { Text = "Offscreen arrows", Default = false })
    local Appearance = Tabs.Entities:AddRightSection("Appearance", "palette")
    entityOptions.Color = Appearance:AddColorPicker("EntityESPColor", { Text = "ESP color", Default = Color3.new(1,1,1) })
    entityOptions.FillOpacity = Appearance:AddSlider("EntityESPFillOpacity", {
        Text = "Box fill opacity", Min = 0, Max = 70, Default = 7, Suffix = "%",
    })
    entityOptions.ChamsOpacity = Appearance:AddSlider("EntityESPChamsOpacity", {
        Text = "Chams fill opacity", Min = 0, Max = 100, Default = 25, Suffix = "%",
    })
    entityOptions.Range = Appearance:AddSlider("EntityESPRange", {
        Text = "Max distance", Min = 100, Max = 5000, Default = 2500, Suffix = " studs",
    })
end

local chestOptions = {}
do
    local Chests = Tabs.World:AddLeftSection("Peli chests", "rbxassetid://106616191863462")
    chestOptions.Enabled = Chests:AddToggle("PeliChestESP", {
        Text = "Peli chest ESP", Default = false,
    })
    chestOptions.Range = Chests:AddSlider("PeliChestRange", {
        Text = "Max distance", Min = 50, Max = 10000, Default = 2500,
        Increment = 50, Suffix = " studs",
    })
end

local function readIslandDestinations()
    local destinations = {}
    local compass = game:GetService("ReplicatedStorage"):FindFirstChild("CompassGuider")
    if compass then
        for _,entry in ipairs(compass:GetChildren()) do
            if entry:IsA("Vector3Value") and entry.Name ~= "Santa" and entry.Name ~= "Traveling Merchant" then
                destinations[entry.Name] = entry.Value
            end
        end
    end
    local islands = workspace:FindFirstChild("Islands")
    if islands then
        for _,island in ipairs(islands:GetChildren()) do
            if not destinations[island.Name] then
                if island:IsA("Model") then destinations[island.Name] = island:GetPivot().Position
                elseif island:IsA("BasePart") then destinations[island.Name] = island.Position end
            end
        end
    end
    local names = {}
    for name in pairs(destinations) do table.insert(names, name) end
    table.sort(names)
    return names, destinations
end

local islandOptions = {}
do
    local Islands = Tabs.World:AddRightSection("Island ESP", "navigation")
    local names = readIslandDestinations()
    islandOptions.Selected = Islands:AddDropdown("IslandDestination", {
        Text = "Island", Values = names, AllowNull = true, Placeholder = "Select an island",
    })
    islandOptions.Enabled = Islands:AddToggle("IslandESP", {
        Text = "Island ESP", Default = false,
    })
end

local farmOptions = {}
do
    local Farm = Tabs.PeliFarm:AddLeftSection("Peli Farm", "rbxassetid://106616191863462")
    farmOptions.Enabled = Farm:AddToggle("PeliFarm", {
        Text = "Enable Peli Farm", Default = false, Save = false,
    })
    farmOptions.Range = Farm:AddSlider("PeliFarmRange", {
        Text = "Farm radius", Min = 100, Max = 5000, Default = 1000, Increment = 50, Suffix = " studs",
        Tooltip = "Searches around the position where you start the farm.",
    })
    farmOptions.Speed = Farm:AddSlider("PeliFarmSpeed", {
        Text = "Tween speed", Min = 16, Max = 120, Default = 40, Increment = 1, Suffix = " studs/s",
        Tooltip = "Tween travel speed. Jumps and climbable sections still use the character movement controller.",
    })
    farmOptions.ServerHop = Farm:AddToggle("PeliFarmServerHop", {
        Text = "Server hop when empty", Default = false,
        Tooltip = "Hops after no unopened chests remain in the farm radius.",
    })
    local Session = Tabs.PeliFarm:AddRightSection("Farm session", "activity")
    farmOptions.Island = Session:AddReadout("PeliFarmIsland", { Text = "Detected island", Default = "Detecting", Save = false })
    farmOptions.Status = Session:AddReadout("PeliFarmStatus", { Text = "Status", Default = "Stopped", Save = false })
    farmOptions.Detected = Session:AddReadout("PeliFarmDetected", { Text = "Chests remaining", Default = "0", Save = false })
    farmOptions.Collected = Session:AddReadout("PeliFarmCollected", { Text = "Chests opened", Default = "0", Save = false })
end


local statDefinitions = {
    { key="Strength", label="Strength" },
    { key="Stamina", label="Stamina" },
    { key="Defense", label="Defense" },
    { key="DevilFruitMastery", label="Devil Fruit Mastery" },
    { key="FightingStyleMastery", label="Fighting Style Mastery" },
    { key="GunMastery", label="Gun Mastery" },
    { key="SwordMastery", label="Sword Mastery" },
}
local miscOptions, statOptions, worldOptions = {}, {Rows={},Goals={}}, {}
local travel={}
do
    local Player = Tabs.MiscPlayer:AddLeftSection("Player", "user")
    for _,entry in ipairs({
        {"WalkOnWater","Walk On Water"}, {"NoDashStamina","No Dash Stamina"},
        {"NoStun","No Stun"}, {"NoDashCooldown","No Dash Cooldown"},
        {"NoVoid","No Void"},
    }) do
        miscOptions[entry[1]]=Player:AddToggle(entry[1], {Text=entry[2],Default=false})
    end
    local Travel=Tabs.MiscPlayer:AddLeftSection("Island Tween","navigation")
    travel.Selected=Travel:AddDropdown("IslandTweenDestination",{
        Text="Island",Values=readIslandDestinations(),AllowNull=true,Placeholder="Select an island",
    })
    travel.Enabled=Travel:AddToggle("IslandTweenEnabled",{Text="Island Tween",Default=false,Save=false})
    travel.Status=Travel:AddReadout("IslandTweenStatus",{Text="Route",Default="Stopped",Save=false})
    local Auto = Tabs.MiscPlayer:AddRightSection("Auto stats", "plus")
    local names={}
    for _,entry in ipairs(statDefinitions) do table.insert(names,entry.label) end
    statOptions.Selected=Auto:AddDropdown("AutoStatSelected",{
        Text="Stats to upgrade",Values=names,Multi=true,Default={},Placeholder="Select stats",
    })
    local normalizeSelection=statOptions.Selected.normalize
    function statOptions.Selected:normalize(value)
        return normalizeSelection(self,type(value)=="string" and {value} or value)
    end
    statOptions.MaxLevel=Auto:AddReadout("AutoStatsMaxLevel",{
        Text="Level cap",Default="Reading game limit",Save=false,Split=.4,
    })
    statOptions.Budget=Auto:AddReadout("AutoStatsBudget",{
        Text="Planned points",Default="Reading game limit",Save=false,Split=.4,
    })
    for _,entry in ipairs(statDefinitions) do
        statOptions.Goals[entry.key]=Auto:AddInput("AutoStatGoal"..entry.key,{
            Text=entry.label.." target",Default="0",Placeholder="Final stat value",
            Tooltip="Final total for this stat. Targets share the game's maximum point budget. 0 leaves this stat unchanged.",
        })
    end
    statOptions.Enabled=Auto:AddToggle("AutoStats",{
        Text="Auto upgrade",Default=false,
        Tooltip="Rotates through selected stats, one point at a time, until each reaches its saved target.",
    })
    statOptions.Status=Auto:AddReadout("AutoStatsStatus",{Text="Status",Default="Stopped",Save=false,Split=.28})
    statOptions.Progress=Auto:AddReadout("AutoStatsProgress",{Text="Build",Default="Set stat targets",Save=false,Split=.25})
    local Stats = Tabs.MiscPlayer:AddRightSection("Player stats", "chart-no-axes-column")
    statOptions.Level=Stats:AddReadout("StatLevel",{Text="Level",Default="-",Save=false})
    statOptions.Points=Stats:AddReadout("StatSkillPoints",{Text="Available points",Default="-",Save=false})
    Stats:AddDivider()
    for _,entry in ipairs(statDefinitions) do
        statOptions.Rows[entry.key]=Stats:AddReadout("StatValue"..entry.key,{
            Text=entry.label,Default="-",Split=.69,Save=false,
        })
    end
    local Effects=Tabs.World:AddLeftSection("World effects","sun")
    for _,entry in ipairs({
        {"Atmosphere","No Atmosphere","NoAtmosphere"}, {"Fog","No Fog","NoFog"},
        {"Blur","No Blur","NoBlur"}, {"Particles","No Particles","NoParticles"},
        {"Shadows","No Shadows","DisableShadows"}, {"Bright","Full Bright","FullBright"},
    }) do
        worldOptions[entry[1]]=Effects:AddToggle(entry[3],{Text=entry[2],Default=false})
    end
    worldOptions.Intensity=Effects:AddSlider("FullBrightIntensity",{
        Text="Full Bright Intensity",Min=0,Max=10,Default=2,Increment=.1,
    })
end


local function readAdRewards()
    local rewards,names={},{}
    local ok,products=pcall(function()
        local modules=game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
        local shared=modules and modules:FindFirstChild("Shared")
        local marketplace=shared and shared:FindFirstChild("Marketplace")
        local source=marketplace and marketplace:FindFirstChild("Products")
        return source and require(source)
    end)
    if ok and type(products)=="table" and type(products.GetProductsByName)=="function" then
        local success,items=pcall(products.GetProductsByName,products)
        if success then
            for name,product in pairs(items) do
                if type(product)=="table" and type(product.Ads)=="table" then
                    rewards[name]={Level=tonumber(product.Ads.LevelRequirement) or 0}
                    table.insert(names,name)
                end
            end
        end
    end
    table.sort(names)
    return names,rewards
end

local utilityOptions = {}
local playerUtilities
do
    local Movement=Tabs.MiscPlayer:AddLeftSection("Movement","bolt")
    utilityOptions.Fly=Movement:AddToggle("EnableFly",{Text="Enable Fly",Default=false})
    utilityOptions.FlyMethod=Movement:AddDropdown("FlyMethod",{Text="Fly Method",Values={"Velocity","CFrame"},Default="Velocity"})
    utilityOptions.FlySpeed=Movement:AddSlider("FlySpeed",{Text="Fly Speed",Min=1,Max=300,Default=60,Increment=1,Suffix=" studs/s"})
    Movement:AddDivider()
    utilityOptions.Speed=Movement:AddToggle("EnableSpeed",{Text="Enable Speed",Default=false})
    utilityOptions.SpeedValue=Movement:AddSlider("SpeedValue",{Text="Speed Value",Min=1,Max=200,Default=32,Increment=1})
    utilityOptions.InfiniteJump=Movement:AddToggle("EnableInfiniteJump",{Text="Enable Infinite Jump",Default=false})
    utilityOptions.JumpHeight=Movement:AddSlider("JumpHeight",{Text="Jump Height",Min=5,Max=150,Default=15,Increment=1,Suffix=" studs"})
    utilityOptions.Spin=Movement:AddToggle("Spin",{Text="Spin",Default=false})
    utilityOptions.SpinSpeed=Movement:AddSlider("SpinSpeed",{Text="Spin Speed",Min=0,Max=720,Default=180,Increment=5,Suffix="?/s"})

    local Boat=Tabs.MiscPlayer:AddLeftSection("Boat","compass")
    utilityOptions.BoatSpeed=Boat:AddToggle("BoatSpeedSpoofer",{
        Text="Boat Speed",Default=false,
        Tooltip="Overrides your boat's top speed while you are driving. Restores its normal speed when disabled or when you leave.",
    })
    utilityOptions.BoatSpeedValue=Boat:AddSlider("BoatSpeedValue",{
        Text="Max Speed",Min=50,Max=150,Default=100,Increment=1,Suffix=" m/s",
        Tooltip="Top speed in both forward and reverse.",
    })
    utilityOptions.BoatInstantBrake=Boat:AddToggle("BoatInstantBrake",{
        Text="Instant Brake",Default=false,
        Tooltip="Stops your boat as soon as you release the throttle.",
    })
    utilityOptions.BoatGradual=Boat:AddToggle("BoatGradualAcceleration",{
        Text="Gradual Acceleration",Default=false,
        Tooltip="Builds up to Max Speed at the selected acceleration rate.",
    })
    utilityOptions.BoatAcceleration=Boat:AddSlider("BoatAccelerationRate",{
        Text="Acceleration",Min=5,Max=100,Default=25,Increment=1,Suffix=" m/s/s",Visible=false,
    })
    utilityOptions.BoatTurnSpeed=Boat:AddSlider("BoatTurnSpeed",{
        Text="Turn Speed",Min=5,Max=180,Default=30,Increment=1,Suffix=" deg/s",
        Tooltip="Steering speed while Boat Speed is enabled.",
    })
    utilityOptions.BoatCurrentSpeed=Boat:AddReadout("BoatCurrentSpeed",{
        Text="Current speed",Default="-",Save=false,Split=.4,
    })
    utilityOptions.BoatStatus=Boat:AddReadout("BoatSpeedStatus",{
        Text="Status",Default="Stopped",Save=false,Split=.25,
    })

    local Coordinates=Tabs.MiscPlayer:AddLeftSection("Coordinates","navigation")
    Coordinates:AddButton({Id="CopyPosition",Text="Copy Position",Icon="save",Callback=function()
        if playerUtilities then playerUtilities:CopyPosition() end
    end})
    utilityOptions.Position=Coordinates:AddInput("TweenPosition",{
        Text="Position",Default="",Placeholder="X, Y, Z or CFrame.new(...)",Save=false,
    })
    utilityOptions.TweenSpeed=Coordinates:AddSlider("PositionTweenSpeed",{
        Text="Tween Speed",Min=1,Max=300,Default=60,Increment=1,Suffix=" studs/s",
    })
    Coordinates:AddButton({Id="TweenToPosition",Text="Tween To",Icon="play",
        Tooltip="Moves to Position at Tween Speed. Press again to stop.",
        Callback=function() if playerUtilities then playerUtilities:TweenTo() end end,
    })
    utilityOptions.TweenStatus=Coordinates:AddReadout("PositionTweenStatus",{Text="Status",Default="Stopped",Split=.25,Save=false})

    local Camera=Tabs.MiscPlayer:AddRightSection("Camera","eye")
    utilityOptions.Freecam=Camera:AddToggle("Freecam",{Text="Freecam",Default=false,
        Tooltip="WASD to move, Space/Ctrl vertically, right mouse to look, Shift for faster movement."})
    utilityOptions.ShiftLock=Camera:AddToggle("ForceShiftLock",{Text="Force Shift Lock",Default=false,
        Tooltip="Locks the cursor and offsets the camera while the Aetheris menu is closed."})
    utilityOptions.FOV=Camera:AddToggle("CustomFOV",{Text="Custom FOV",Default=false})
    utilityOptions.FOVValue=Camera:AddSlider("FieldOfView",{Text="Field Of View",Min=30,Max=120,Default=70,Increment=1,Suffix="?"})
    utilityOptions.MaxZoom=Camera:AddToggle("MaxZoomDistance",{Text="Max Zoom Distance",Default=false})
    utilityOptions.ZoomValue=Camera:AddSlider("ZoomDistance",{Text="Zoom Distance",Min=5,Max=5000,Default=500,Increment=5,Suffix=" studs"})

    local Performance=Tabs.MiscPlayer:AddRightSection("Performance","activity")
    utilityOptions.Performance=Performance:AddToggle("PerformanceMode",{Text="Performance Mode",Default=false,
        Tooltip="Lowers graphics quality, water effects, shadows and visual effects. Restores prior settings when disabled."})
    utilityOptions.FPSCap=Performance:AddToggle("EnableFPSCap",{Text="Enable FPS Cap",Default=false})
    utilityOptions.FPSAmount=Performance:AddSlider("FPSAmount",{Text="FPS Amount",Min=15,Max=360,Default=120,Increment=1,Suffix=" FPS"})

    local Utilities=Tabs.MiscPlayer:AddLeftSection("Utilities","sliders-horizontal")
    utilityOptions.AntiFling=Utilities:AddToggle("AntiFling",{Text="Anti Fling",Default=false})
    utilityOptions.AntiSit=Utilities:AddToggle("AntiSit",{Text="Anti Sit",Default=false})
    utilityOptions.AutoRejoin=Utilities:AddToggle("AutoRejoin",{Text="Auto Rejoin",Default=false,
        Tooltip="Attempts to rejoin after a disconnect. Requires an active client and a working connection."})
    utilityOptions.AntiAFK=Utilities:AddToggle("MiscAntiAFK",{Text="Anti AFK",Default=Window.Options.AntiAFK.Value,Save=false})
    utilityOptions.AutoUse=Utilities:AddToggle("AutoUseTool",{Text="Auto Use Tool",Default=false})

    local Ads=Tabs.MiscPlayer:AddRightSection("Ad rewards","play")
    local rewards=readAdRewards()
    utilityOptions.Ads=Ads:AddDropdown("AdsToClaim",{Text="Ads To Claim",Values=rewards,Multi=true,Default={},Placeholder="Select rewards"})
    utilityOptions.AutoAds=Ads:AddToggle("AutoWatchAds",{Text="Auto Watch Ads",Default=false,
        Tooltip="Starts selected, eligible free shop ads when available. Rewards require completing the normal ad."})
    utilityOptions.AdStatus=Ads:AddReadout("AutoAdsStatus",{Text="Status",Default="Stopped",Split=.25,Save=false})
end

local players = game:GetService("Players")
local me = players.LocalPlayer
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")


local function createOverrides()
    local state={groups={}}
    local function read(object,key)
        if key:sub(1,1)=="@" then return object:GetAttribute(key:sub(2)) end
        return object[key]
    end
    local function write(object,key,value)
        if key:sub(1,1)=="@" then object:SetAttribute(key:sub(2),value) else object[key]=value end
    end
    function state:Set(group,object,key,value)
        if not object then return end
        local ok,current=pcall(read,object,key)
        if not ok then return end
        local records=self.groups[group]
        if not records then records=setmetatable({},{__mode="k"});self.groups[group]=records end
        local properties=records[object]
        if not properties then properties={};records[object]=properties end
        if not properties[key] then properties[key]={original=current} end
        if current~=value then pcall(write,object,key,value) end
        local applied,observed=pcall(read,object,key)
        if applied then properties[key].applied=observed else properties[key].applied=value end
    end
    function state:Reset(group)
        local records=self.groups[group]
        if not records then return end
        self.groups[group]=nil
        for object,properties in pairs(records) do
            for key,record in pairs(properties) do
                local ok,current=pcall(read,object,key)
                if ok and current==record.applied then pcall(write,object,key,record.original) end
            end
        end
    end
    function state:Destroy()
        local groups={}
        for group in pairs(self.groups) do table.insert(groups,group) end
        for _,group in ipairs(groups) do self:Reset(group) end
    end
    return state
end

local function createWorldEffects(options)
    local controller={dead=false,targets=setmetatable({},{__mode="k"}),connections={},scannedParticles=false}
    local lighting=game:GetService("Lighting")
    local overrides=createOverrides()
    local function particle(object)
        return object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")
            or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles")
    end
    local function register(object)
        if object:IsA("Atmosphere") or object:IsA("BlurEffect") or particle(object) then controller.targets[object]=true end
    end
    for _,object in ipairs(lighting:GetDescendants()) do register(object) end
    if workspace.CurrentCamera then for _,object in ipairs(workspace.CurrentCamera:GetDescendants()) do register(object) end end
    table.insert(controller.connections,lighting.DescendantAdded:Connect(register))
    table.insert(controller.connections,workspace.DescendantAdded:Connect(register))
    function controller:Refresh()
        if self.dead then return end
        local performance=Window.PlayerUtilities and Window.PlayerUtilities.performance
        local enabled={}
        for _,name in ipairs({"Atmosphere","Fog","Blur","Particles","Shadows","Bright"}) do
            enabled[name]=options[name].Value or (performance and name~="Bright")
        end
        if enabled.Particles and not self.scannedParticles then
            self.scannedParticles=true
            for _,object in ipairs(workspace:GetDescendants()) do register(object) end
        end
        for _,group in ipairs({"Atmosphere","Fog","Blur","Particles","Shadows","Bright"}) do
            if not enabled[group] then overrides:Reset(group) end
        end
        for object in pairs(self.targets) do
            if not object.Parent then self.targets[object]=nil
            elseif object:IsA("Atmosphere") and enabled.Atmosphere then
                overrides:Set("Atmosphere",object,"Density",0)
                overrides:Set("Atmosphere",object,"Haze",0)
                overrides:Set("Atmosphere",object,"Glare",0)
            elseif object:IsA("BlurEffect") and enabled.Blur then
                overrides:Set("Blur",object,"Enabled",false)
            elseif particle(object) and enabled.Particles then
                overrides:Set("Particles",object,"Enabled",false)
            end
        end
        if enabled.Fog then
            overrides:Set("Fog",lighting,"FogEnd",1000000000)
            overrides:Set("Fog",lighting,"FogStart",100000000)
        end
        if enabled.Shadows then overrides:Set("Shadows",lighting,"GlobalShadows",false) end
        if enabled.Bright then
            overrides:Set("Bright",lighting,"Brightness",options.Intensity.Value)
            overrides:Set("Bright",lighting,"ClockTime",14)
            overrides:Set("Bright",lighting,"Ambient",Color3.new(1,1,1))
            overrides:Set("Bright",lighting,"OutdoorAmbient",Color3.new(1,1,1))
            overrides:Set("Bright",lighting,"ExposureCompensation",0)
        end
    end
    for _,option in pairs(options) do option:OnChanged(function() controller:Refresh() end) end
    local elapsed=0
    table.insert(controller.connections,run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed>=.3 then elapsed=0;controller:Refresh() end
    end))
    function controller:Destroy()
        if self.dead then return end
        self.dead=true
        for _,connection in ipairs(self.connections) do connection:Disconnect() end
        overrides:Destroy();table.clear(self.targets)
    end
    controller:Refresh()
    return controller
end

local function createAutoStats(options)
    local controller={dead=false,pending=nil,lastRequest=0,cursor=0,nextLimitAttempt=0}
    local rs=game:GetService("ReplicatedStorage")
    local labels={}
    for _,entry in ipairs(statDefinitions) do labels[entry.key]=entry.label end
    local function finite(value)
        return type(value)=="number" and value==value and math.abs(value)<math.huge
    end
    local function goalNumber(value)
        local number=tonumber(value)
        return finite(number) and math.max(0,math.floor(number)) or nil
    end
    function controller:IsSelected(label)
        if not label then return false end
        local selected=options.Selected.Value
        return type(selected)=="table" and (table.find(selected,label)~=nil or selected[label]==true)
            or selected==label
    end
    function controller:RefreshGoals()
        for _,entry in ipairs(statDefinitions) do options.Goals[entry.key]:SetVisible(self:IsSelected(entry.label)) end
    end
    function controller:Stats()
        local folder=rs:FindFirstChild("Stats"..me.Name)
        return folder and folder:FindFirstChild("Stats")
    end
    function controller:Value(stats,key)
        local entry=stats and stats:FindFirstChild(key)
        local value=entry and entry:IsA("ValueBase") and tonumber(entry.Value)
        return finite(value) and value or nil
    end
    function controller:Limits()
        local modules=rs:FindFirstChild("Modules")
        local module=modules and modules:FindFirstChild("Leveling")
        if not module or not module:IsA("ModuleScript") then return end
        if self.levelingModule~=module then
            self.levelingModule=module;self.leveling=nil;self.nextLimitAttempt=0
        end
        if not self.leveling and not self.loadingLimits and os.clock()>=self.nextLimitAttempt then
            self.loadingLimits=true
            local ok,data=pcall(require,module)
            self.loadingLimits=false;self.nextLimitAttempt=os.clock()+2
            if self.dead then return end
            if self.levelingModule==module and ok and type(data)=="table" then self.leveling=data end
        end
        local data=self.leveling
        local level=data and tonumber(data.MaxLevel)
        local perLevel=data and tonumber(data.pointsPerLvl)
        if not finite(level) or not finite(perLevel) or level<1 or perLevel<=0
            or level%1~=0 or perLevel%1~=0 or type(data.statValues)~="table" then return end
        local budget=level*perLevel
        if finite(budget) and budget>0 then return budget,level end
    end
    function controller:Allocated(stats,key)
        local value=math.max(0,self:Value(stats,key) or 0)
        local pending=self.pending
        if pending and pending.stats==stats and pending.key==key then
            value=math.max(value,pending.value+1)
        end
        return value
    end
    function controller:PlanCost(stats,except)
        local total=0
        for key in pairs(self.leveling.statValues) do
            if key~=except then
                local goal=options.Goals[key]
                local target=goal and self:IsSelected(labels[key]) and goalNumber(goal.Value) or 0
                total+=math.max(self:Allocated(stats,key),target or 0)
            end
        end
        return total
    end
    function controller:NormalizeGoal(key,raw)
        local value=goalNumber(raw)
        if value==nil then value=goalNumber(options.Goals[key].Value) or 0 end
        if self.normalizingGoals or self.applyingConfig then return tostring(value) end
        local budget=self:Limits()
        if budget then
            local stats=self:Stats()
            local ready=self:Value(stats,"Level")~=nil and self:Value(stats,"SkillPoints")~=nil
            local room=ready and self:IsSelected(labels[key]) and budget-self:PlanCost(stats,key) or budget
            value=math.min(value,math.max(0,room))
        end
        return tostring(value)
    end
    function controller:NormalizePlan(stats,budget)
        local allocated=0
        for key in pairs(self.leveling.statValues) do allocated+=self:Allocated(stats,key) end
        local remaining=math.max(0,budget-allocated)
        self.normalizingGoals=true
        for _,entry in ipairs(statDefinitions) do
            local goal=options.Goals[entry.key]
            local desired=goalNumber(goal.Value) or 0
            if self:IsSelected(entry.label) and desired>0 then
                local current=self:Allocated(stats,entry.key)
                desired=math.min(desired,current+remaining)
                remaining-=math.max(0,desired-current)
            else desired=math.min(desired,budget) end
            local normalized=tostring(desired)
            if goal.Value~=normalized then goal:SetValue(normalized,nil,true) end
        end
        self.normalizingGoals=false
        return self:PlanCost(stats)
    end
    function controller:SendUpgrade(key)
        local events=rs:FindFirstChild("Events")
        local remote=events and events:FindFirstChild("stats")
        if not remote or not remote:IsA("RemoteEvent") then return false end
        remote:FireServer(key,nil,1)
        return true
    end
    function controller:Update()
        if self.dead or self.applyingConfig then return end
        local stats=self:Stats()
        local points=self:Value(stats,"SkillPoints")
        options.Level:SetValue(self:Value(stats,"Level") or "-")
        options.Points:SetValue(points or "-")
        for _,entry in ipairs(statDefinitions) do
            options.Rows[entry.key]:SetValue(self:Value(stats,entry.key) or "-")
        end
        local budget,maxLevel=self:Limits()
        local ready=budget~=nil and self:Value(stats,"Level")~=nil and points~=nil
        for _,goal in pairs(options.Goals) do
            if goal.disabled~=not ready then goal:SetDisabled(not ready) end
        end
        options.MaxLevel:SetValue(maxLevel or "Reading game limit")
        local planned=ready and self:NormalizePlan(stats,budget)
        options.Budget:SetValue(planned and ("%d / %d"):format(planned,budget) or "Waiting for game data")
        -- Keep a request reserved until that exact stat replicates back.
        if self.pending then
            local current=self:Value(stats,self.pending.key)
            if stats and stats~=self.pending.stats then
                self.pending=nil;options.Enabled:SetValue(false);options.Status:SetValue("Stats changed; review build");return
            elseif current and current>self.pending.value then
                self.pending=nil
            elseif os.clock()-self.pending.time>=3 then
                if options.Enabled.Value then options.Enabled:SetValue(false) end
                options.Status:SetValue("Upgrade not confirmed")
                if not self.pending.warned then
                    self.pending.warned=true
                    Window:Notify("Auto stats","Upgrade was not confirmed. Waiting for that request before spending more points.")
                end
                return
            else options.Status:SetValue("Confirming upgrade");return end
        end
        if not ready then
            options.Progress:SetValue("Waiting for game data")
            options.Status:SetValue(budget and "Waiting for stats" or "Reading game limit")
            return
        end
        if planned>budget then
            if options.Enabled.Value then options.Enabled:SetValue(false) end
            options.Status:SetValue("Allocated points exceed game limit")
            return
        end
        local candidates,selected,configured,completed,remaining={},0,0,0,0
        local unavailable
        for index,entry in ipairs(statDefinitions) do
            if self:IsSelected(entry.label) then
                selected+=1
                local goal=goalNumber(options.Goals[entry.key].Value) or 0
                if goal>0 then
                    configured+=1
                    local current=self:Value(stats,entry.key)
                    if current==nil then unavailable=entry.label
                    elseif current>=goal then completed+=1
                    else
                        remaining+=goal-current
                        table.insert(candidates,{index=index,key=entry.key,label=entry.label,value=current,goal=goal})
                    end
                end
            end
        end
        options.Progress:SetValue(configured>0 and ("%d/%d targets | %d points left"):format(completed,configured,remaining)
            or "Set stat targets")
        if not options.Enabled.Value then
            options.Status:SetValue(configured>0 and not unavailable and #candidates==0 and "Build complete" or "Stopped")
            return
        end
        if selected==0 then options.Status:SetValue("Select stats");return end
        if configured==0 then options.Status:SetValue("Set stat targets");return end
        if unavailable then options.Status:SetValue("Waiting for "..unavailable);return end
        if #candidates==0 then
            options.Enabled:SetValue(false);options.Status:SetValue("Build complete")
            Window:Notify("Auto stats","All selected stats reached their build targets.")
            return
        end
        if points<=0 then options.Status:SetValue("Waiting for points");return end
        if os.clock()-self.lastRequest<.5 then return end
        -- Recheck before every send; saved profiles and late confirmations use the same budget.
        if self:PlanCost(stats)>budget then options.Status:SetValue("Build exceeds game limit");return end
        local candidate=candidates[1]
        for _,entry in ipairs(candidates) do if entry.index>self.cursor then candidate=entry;break end end
        local ok,sent=pcall(self.SendUpgrade,self,candidate.key)
        if not ok or not sent then options.Status:SetValue("Upgrade unavailable");return end
        self.lastRequest=os.clock();self.cursor=candidate.index
        self.pending={key=candidate.key,value=candidate.value,stats=stats,time=self.lastRequest}
        options.Status:SetValue(("%s -> %d"):format(candidate.label,candidate.goal))
    end
    for key,goal in pairs(options.Goals) do
        local statKey=key
        function goal:normalize(value) return controller:NormalizeGoal(statKey,value) end
        goal:OnChanged(function() controller:Update() end)
    end
    -- Validate the complete saved build atomically, after all profile values have loaded.
    local originalApply=Window.ApplyConfig
    local applyConfig
    if type(originalApply)=="function" then
        applyConfig=function(window,data)
            controller.applyingConfig=true
            local result=table.pack(pcall(originalApply,window,data))
            controller.applyingConfig=false
            if not controller.dead then controller:Update() end
            if not result[1] then error(result[2],0) end
            return table.unpack(result,2,result.n)
        end
        Window.ApplyConfig=applyConfig
    end
    options.Enabled:OnChanged(function() controller:Update() end)
    options.Selected:OnChanged(function() controller:RefreshGoals();controller:Update() end)
    local elapsed=0
    controller.connection=run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed>=.25 then elapsed=0;controller:Update() end
    end)
    function controller:Destroy()
        if self.dead then return end
        self.dead=true;self.connection:Disconnect();self.pending=nil
        if applyConfig and Window.ApplyConfig==applyConfig then Window.ApplyConfig=originalApply end
    end
    controller:RefreshGoals();controller:Update()
    return controller
end

local function createPlayerMisc(options)
    local controller={dead=false,connections={},lastSafe=nil,environments=setmetatable({},{__mode="k"})}
    local rs=game:GetService("ReplicatedStorage")
    local collection=game:GetService("CollectionService")
    local overrides=createOverrides()
    local stash=Instance.new("Folder");stash.Name="AetherisStunStorage"
    local savedTags=setmetatable({},{__mode="k"})
    function controller:EnsureHooks()
        local needsStamina=options.NoDashStamina.Value
        local needsCooldown=options.NoDashCooldown.Value
        if not needsStamina and not needsCooldown then return end
        if needsStamina and not self.namecallOriginal then
            local events=rs:FindFirstChild("Events")
            local remote=events and events:FindFirstChild("takestam")
            if type(hookmetamethod)~="function" or type(getnamecallmethod)~="function" or type(setnamecallmethod)~="function" then
                options.NoDashStamina:SetValue(false)
                Window:Notify("Player","No Dash Stamina is unavailable in this runtime.")
            elseif remote then
                local original
                local hook=function(object,...)
                    local method=getnamecallmethod()
                    if not self.dead and options.NoDashStamina.Value and method=="FireServer" and object==remote
                        and select(2,...)=="dash" then
                        local gameCaller=type(checkcaller)=="function" and not checkcaller()
                        if gameCaller or (type(getcallingscript)=="function" and getcallingscript()~=nil) then
                            self.blockedDashRequests=(self.blockedDashRequests or 0)+1
                            return
                        end
                    end
                    setnamecallmethod(method)
                    return original(object,...)
                end
                local ok=pcall(function()
                    original=hookmetamethod(game,"__namecall",type(newcclosure)=="function" and newcclosure(hook) or hook)
                end)
                if ok then self.namecallOriginal=original
                else
                    options.NoDashStamina:SetValue(false)
                    Window:Notify("Player","Could not enable No Dash Stamina.")
                end
            end
        end
        local util=rs:FindFirstChild("Util")
        local movement=util and util:FindFirstChild("Movement")
        local types=movement and movement:FindFirstChild("DashTypes")
        local modules=type(getloadedmodules)=="function" and getloadedmodules() or {}
        local regular=types and types:FindFirstChild("Regular")
        if regular and not table.find(modules,regular) then table.insert(modules,regular) end
        for _,module in ipairs(modules) do
            if types and module:IsDescendantOf(types) then
                local ok,result=pcall(require,module)
                if ok and type(result)=="table" and type(result.start)=="function" then
                    local moduleEnv=getfenv(result.start)
                    if not self.environments[moduleEnv] then
                        local inheritedTask=moduleEnv.task
                        local inheritedGlobals=moduleEnv._G
                        local taskProxy=setmetatable({},{__index=inheritedTask})
                        taskProxy.wait=function(seconds,...)
                            if not self.dead and options.NoDashCooldown.Value and type(seconds)=="number" and seconds>=.5 then
                                return inheritedTask.wait(0,...)
                            end
                            return inheritedTask.wait(seconds,...)
                        end
                        local globalProxy=setmetatable({},{
                            __index=inheritedGlobals,
                            __newindex=function(_,key,value) inheritedGlobals[key]=value end,
                        })
                        rawset(globalProxy,"StamCheck",function(...)
                            if not self.dead and options.NoDashStamina.Value then return true end
                            return inheritedGlobals.StamCheck(...)
                        end)
                        self.environments[moduleEnv]={
                            originalTask=rawget(moduleEnv,"task"),taskProxy=taskProxy,
                            originalGlobals=rawget(moduleEnv,"_G"),globalProxy=globalProxy,
                        }
                        moduleEnv.task=taskProxy;moduleEnv._G=globalProxy
                    end
                end
            end
        end
    end
    local stunNames={Stun=true,Dizzed=true,frozen=true,PB=true,HitStun=true}
    function controller:RestoreStun()
        overrides:Reset("Stun")
        for object in pairs(savedTags) do
            if object.Parent then pcall(collection.AddTag,collection,object,"Stun") end
            savedTags[object]=nil
        end
    end
    function controller:SuppressStun(character,humanoid)
        if collection:HasTag(character,"Stun") then
            savedTags[character]=true;collection:RemoveTag(character,"Stun")
        end
        for _,child in ipairs(character:GetChildren()) do
            if stunNames[child.Name] or (child:IsA("ObjectValue") and child:GetAttribute("isStun")~=nil) then
                overrides:Set("Stun",child,"Parent",stash)
            elseif child:IsA("ObjectValue") and child.Name~="playerOwner" and child:GetAttribute("NoStun")==nil then
                overrides:Set("Stun",child,"@NoStun",true)
            end
        end
        local folder=me:FindFirstChild("StunFolder")
        if folder then for _,child in ipairs(folder:GetChildren()) do overrides:Set("Stun",child,"Parent",stash) end end
        for _,name in ipairs({"Stunned","Dazed"}) do
            if character:GetAttribute(name)~=nil then overrides:Set("Stun",character,"@"..name,false) end
        end
        if humanoid.WalkSpeed<1 then overrides:Set("Stun",humanoid,"WalkSpeed",self.walkSpeed or 16) end
        if humanoid.JumpPower<1 then overrides:Set("Stun",humanoid,"JumpPower",self.jumpPower or 50) end
        if humanoid.PlatformStand and not (Window.PlayerUtilities and Window.PlayerUtilities.flying) then overrides:Set("Stun",humanoid,"PlatformStand",false) end
    end
    function controller:BindCharacter(character)
        self.lastSafe=nil;self.character=character
        self:RestoreStun()
    end
    local function horizontal(v)
        return Vector3.new(v.X,0,v.Z)
    end
    local function chooseLeg(origin,delta,params,side,detour)
        local length=math.min(delta.Magnitude,32)
        local forward=delta.Unit
        local best,score,turn=nil,-math.huge,side
        local angles=detour and {75,100,50,125,-75,-100,-50,-125} or {0,25,-25,50,-50,75,-75,100,-100,125,-125}
        for _,angle in ipairs(angles) do
            local direction=CFrame.Angles(0,math.rad(angle*side),0)*forward
            local hit=workspace:Blockcast(CFrame.new(origin),Vector3.new(3.5,3.4,3.5),direction*length,params)
            local clear=hit and math.max(0,hit.Distance-1) or length
            if angle==0 and not hit then return origin+direction*length,side end
            local value=clear*(1+direction:Dot(forward))-(angle<0 and 4 or 0)
            if clear>=6 and value>score then
                best=origin+direction*math.min(14,clear)
                score=value
                turn=angle<0 and -side or side
            end
        end
        return best,turn
    end
    function controller:StopTravel(message)
        local route=self.route
        self.route=nil
        if route and route.humanoid.Parent then
            if route.root.Parent then route.humanoid:MoveTo(route.root.Position) end
            route.humanoid:Move(Vector3.zero,false)
        end
        if not self.dead then
            if travel.Enabled.Value then travel.Enabled:SetValue(false) end
            travel.Status:SetValue(message)
        end
    end
    function controller:TravelStep()
        if self.dead then return end
        if not travel.Enabled.Value then
            if self.route then self:StopTravel("Stopped") end
            return
        end
        local character=me.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local route=self.route
        if not root or not humanoid or humanoid.Health<=0 or humanoid.Sit
            or (route and (root~=route.root or humanoid~=route.humanoid)) then
            return self:StopTravel("Character unavailable")
        end
        if utilityOptions.Freecam.Value or utilityOptions.Fly.Value or (playerUtilities and playerUtilities.tween)
            or farmOptions.Enabled.Value or entityFarmOptions.Running.Value then
            return self:StopTravel("Movement busy")
        end
        if root.Anchored then return self:StopTravel("Root anchored") end
        if humanoid.PlatformStand then return self:StopTravel("PlatformStand") end
        if humanoid.WalkSpeed<=0 then return self:StopTravel("WalkSpeed zero") end
        local name=travel.Selected.Value
        local goal=Window.IslandESP and Window.IslandESP.destinations and Window.IslandESP.destinations[name]
        if not goal or not (goal.Magnitude<math.huge) then return self:StopTravel("Select an island") end
        local now=os.clock()
        local origin=root.Position
        local delta=horizontal(goal-origin)
        local distance=delta.Magnitude
        if distance<=12 then return self:StopTravel("Arrived") end
        if not route or route.name~=name then
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.RespectCanCollide=true
            params.IgnoreWater=true
            route={name=name,root=root,humanoid=humanoid,params=params,side=1,best=distance,
                progress=now,check=now,position=origin,stalls=0,nextPlan=0}
            self.route=route
        end
        if distance<route.best-2 then route.best=distance;route.progress=now end
        if now-route.progress>25 then return self:StopTravel("No progress") end
        if now-route.check>=1.5 then
            if horizontal(origin-route.position).Magnitude<math.min(2,humanoid.WalkSpeed*.5) then
                route.stalls=route.stalls+1
                if route.stalls>=4 then
                    local state=humanoid:GetState().Name
                    return self:StopTravel((humanoid.MoveDirection.Magnitude<.05 and "No input / " or "Stuck / ")..state)
                end
                if route.stalls>=2 then
                    route.side=-route.side
                    route.detourUntil=now+1.2
                end
                route.nextPlan=0
            else route.stalls=0 end
            route.check=now;route.position=origin
        end
        if now>=route.nextPlan or horizontal(route.finish-origin).Magnitude<2 then
            route.params.FilterDescendantsInstances={character,self.water or character}
            route.finish,route.side=chooseLeg(origin,delta,route.params,route.side,now<(route.detourUntil or 0))
            if not route.finish then return self:StopTravel("No clear route") end
            route.start=origin;route.started=now;route.nextPlan=now+.35
            route.length=(route.finish-origin).Magnitude
            local prefix=route.stalls==0 and "" or (route.stalls==1 and "Retry / " or "Detour / ")
            travel.Status:SetValue(prefix..("%d studs"):format(math.ceil(distance)))
        end
        local alpha=math.min(1,(4+(now-route.started)*humanoid.WalkSpeed)/route.length)
        local leg=horizontal(route.finish-origin)
        local offset=horizontal(route.start:Lerp(route.finish,alpha)-origin)
        if offset:Dot(leg)<=0 or offset.Magnitude<2 then
            route.nextPlan=0
            offset=leg
        end
        if route.stalls==1 then
            me:Move(offset.Unit,false)
        else
            humanoid:MoveTo(origin+offset)
        end
    end
    function controller:Update()
        if self.dead then return end
        local character=me.Character
        if character~=self.character then self:BindCharacter(character) end
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health<=0 then
            if self.water then self.water:Destroy();self.water=nil end
            return
        end
        if humanoid.WalkSpeed>1 then self.walkSpeed=humanoid.WalkSpeed end
        if humanoid.JumpPower>1 then self.jumpPower=humanoid.JumpPower end
        if options.NoStun.Value then self:SuppressStun(character,humanoid) else self:RestoreStun() end
        if options.WalkOnWater.Value or self.route then
            if not self.water then
                local plane=Instance.new("Part")
                plane.Name="AetherisWaterWalk";plane.Size=Vector3.new(18,.5,18)
                plane.Transparency=1;plane.Anchored=true;plane.CanCollide=true;plane.CanTouch=false;plane.CanQuery=false
                plane.Parent=workspace;self.water=plane
            end
            local env=type(getrenv)=="function" and getrenv()._G
            local sea=env and tonumber(env.SeaLevel) or -2.718
            self.water.Position=Vector3.new(root.Position.X,sea-.25,root.Position.Z)
        elseif self.water then self.water:Destroy();self.water=nil end
        if not options.NoVoid.Value then return end
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character,self.water or character}
        params.IgnoreWater=true;params.RespectCanCollide=true
        local standing=humanoid.HipHeight+root.Size.Y*.5+(humanoid.RigType==Enum.HumanoidRigType.R6 and 2 or 0)
        local ground=workspace:Raycast(root.Position,Vector3.new(0,-standing-2,0),params)
        if ground and ground.Normal.Y>=.55 and root.AssemblyLinearVelocity.Y>-8 then self.lastSafe=root.CFrame end
        self:RecoverVoid(root)
    end
    function controller:RecoverVoid(root)
        if self.dead or not options.NoVoid.Value or not self.lastSafe or root.Position.Y>=workspace.FallenPartsDestroyHeight+80 then return false end
        root.CFrame=self.lastSafe+Vector3.new(0,2,0)
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
        return true
    end
    for _,option in pairs(options) do option:OnChanged(function()
        if controller.dead then return end
        controller:EnsureHooks();controller:Update()
    end) end
    controller:BindCharacter(me.Character)
    local elapsed=0
    local travelKey="IslandTween_"..game:GetService("HttpService"):GenerateGUID(false)
    run:BindToRenderStep(travelKey,Enum.RenderPriority.Last.Value-1,function()
        if travel.Enabled.Value or controller.route then
            local ok,err=pcall(controller.TravelStep,controller)
            if not ok then controller:StopTravel("Route error");warn(err) end
        end
    end)
    table.insert(controller.connections,run.PreSimulation:Connect(function(dt)
        controller:Update()
        elapsed+=dt
        if elapsed>=1 then elapsed=0;controller:EnsureHooks() end
    end))
    function controller:Destroy()
        if self.dead then return end
        self.dead=true
        run:UnbindFromRenderStep(travelKey)
        self:StopTravel("Stopped")
        for _,connection in ipairs(self.connections) do connection:Disconnect() end
        if self.water then self.water:Destroy();self.water=nil end
        self:RestoreStun();overrides:Destroy()
        if self.namecallOriginal then pcall(hookmetamethod,game,"__namecall",self.namecallOriginal);self.namecallOriginal=nil end
        for env,record in pairs(self.environments) do
            if rawget(env,"task")==record.taskProxy then env.task=record.originalTask end
            if rawget(env,"_G")==record.globalProxy then env._G=record.originalGlobals end
        end
        table.clear(self.environments)
        stash:Destroy()
    end
    controller:Update()
    return controller
end


local function createPlayerUtilities(options)
    local controller={dead=false,connections={},flying=false,performance=false,flingGroups={},seatedStates=setmetatable({},{__mode="k"})}
    local tweenService=game:GetService("TweenService")
    local lighting=game:GetService("Lighting")
    local guiService=game:GetService("GuiService")
    local teleportService=game:GetService("TeleportService")
    local httpService=game:GetService("HttpService")
    local actions=game:GetService("ContextActionService")
    local overrides=createOverrides()
    local renderKey="AetherisPlayerUtilities_"..httpService:GenerateGUID(false)
    local freeInputKey=renderKey.."_FreecamInput"
    local rejoinPath="Aetheris/GPORejoinResume.json"
    local function watch(signal,callback) table.insert(controller.connections,signal:Connect(callback)) end
    local function finite(value) return type(value)=="number" and value==value and math.abs(value)<math.huge end
    local function notify(text) if not controller.dead and not Window.dead then Window:Notify("Player",text) end end
    function controller:StopBoat()
        local state,original,character=self.boatState,self.boatOriginalMax,self.boatCharacter
        self:ReleaseBoatTurn()
        overrides:Reset("BoatAcceleration");overrides:Reset("BoatBrake")
        overrides:Reset("BoatSpeed")
        if state and not state.done and state.Driver==character and finite(original) then
            state.Speed=math.clamp(tonumber(state.Speed) or 0,-original/2,original)
        end
        self.boatSeat,self.boatState,self.boatCharacter,self.boatOriginalMax=nil,nil,nil,nil
        self.boatMotionSpeed=nil
    end
    function controller:ReleaseBoatTurn()
        local gyro,part,seat,target=self.boatTurnGyro,self.boatTurnPart,self.boatTurnSeat,self.boatTurnTarget
        self.boatTurnGyro,self.boatTurnPart,self.boatTurnSeat,self.boatTurnTarget=nil,nil,nil,nil
        if gyro and gyro.Parent==part and part.Parent and seat and target
            and (not seat.Occupant or seat.Occupant.Parent==self.boatCharacter)
            and gyro.CFrame==target then
            -- Hold the current heading; restoring an old heading would turn the boat back.
            gyro.CFrame=part.CFrame.Rotation+gyro.CFrame.Position
        end
    end
    function controller:TurnBoat(state,seat,dt)
        local part=state.MainPart
        local gyro=part and part:FindFirstChild("BodyGyro")
        local steer=math.clamp(tonumber(seat.SteerFloat) or 0,-1,1)
        if not gyro or not gyro:IsA("BodyGyro") or math.abs(steer)<.01 then self:ReleaseBoatTurn();return end
        if self.boatTurnGyro~=gyro then
            self:ReleaseBoatTurn()
            self.boatTurnGyro,self.boatTurnPart,self.boatTurnSeat=gyro,part,seat
            self.boatTurnTarget=gyro.CFrame
        end
        local rate=math.clamp(tonumber(options.BoatTurnSpeed.Value) or 30,5,180)
        local rotation=CFrame.Angles(0,-steer*math.rad(rate)*dt,0)*self.boatTurnTarget.Rotation
        self.boatTurnTarget=rotation+gyro.CFrame.Position
        gyro.CFrame=self.boatTurnTarget
    end
    function controller:BrakeBoat(state)
        state.Speed=0;self.boatMotionSpeed=0
        local part=state.MainPart
        if part and part:IsA("BasePart") then
            local mover=part:FindFirstChild("BodyVelocity")
            if mover and mover:IsA("BodyVelocity") then
                mover.Velocity=Vector3.new(0,mover.Velocity.Y,0)
            end
            local velocity=part.AssemblyLinearVelocity
            part.AssemblyLinearVelocity=Vector3.new(0,velocity.Y,0)
        end
    end
    function controller:FindBoatController(seat,character)
        local function matches(value)
            return type(value)=="table" and rawget(value,"Seat")==seat
                and rawget(value,"Driver")==character and not rawget(value,"done")
                and finite(rawget(value,"MaxSpeed"))
        end
        if self.shipRegistry then
            local state=rawget(self.shipRegistry,seat)
            if matches(state) then return state end
        end
        local modules=game:GetService("ReplicatedStorage"):FindFirstChild("ShipModules")
        local module=modules and modules:FindFirstChild("ShipManager")
        if not module then return end
        if not self.shipManager then
            local ok,value=pcall(require,module)
            if ok and type(value)=="table" then self.shipManager=value end
        end
        if self.shipManager and type(getupvalues)=="function" then
            local ok,values=pcall(getupvalues,self.shipManager.SetUp)
            if ok then for _,value in pairs(values) do
                if type(value)=="table" then
                    local state=rawget(value,seat)
                    if matches(state) then self.shipRegistry=value;return state end
                end
            end end
        end
        if type(getgc)=="function" then
            local ok,values=pcall(getgc,true)
            if ok then for _,value in ipairs(values) do if matches(value) then return value end end end
        end
    end
    function controller:UpdateBoat(dt)
        if self.dead then return end
        if not options.BoatSpeed.Value then
            self:StopBoat();options.BoatStatus:SetValue("Stopped");options.BoatCurrentSpeed:SetValue("-");return
        end
        if options.Freecam.Value then
            self:StopBoat();options.BoatStatus:SetValue("Paused in Freecam");options.BoatCurrentSpeed:SetValue("-");return
        end
        local character=me.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local seat=humanoid and humanoid.Health>0 and humanoid.SeatPart
        local ships=workspace:FindFirstChild("Ships")
        local boat=seat and seat.Parent
        local info=boat and boat:FindFirstChild("Info")
        local owner=info and info:FindFirstChild("Owner")
        if not seat or not seat:IsA("VehicleSeat") or seat.Occupant~=humanoid
            or not ships or not seat:IsDescendantOf(ships)
            or not owner or not owner:IsA("ObjectValue") or owner.Value~=me then
            self:StopBoat();options.BoatStatus:SetValue("Enter your boat's driver seat");options.BoatCurrentSpeed:SetValue("-");return
        end
        if self.boatSeat~=seat then self:StopBoat();self.boatSeat=seat;self.nextBoatScan=0 end
        local state=self.boatState
        if not state or state.done or state.Driver~=character or state.Seat~=seat then
            self:ReleaseBoatTurn()
            if os.clock()<(self.nextBoatScan or 0) then return end
            self.nextBoatScan=os.clock()+.5
            state=self:FindBoatController(seat,character)
            if not state then options.BoatStatus:SetValue("Waiting for boat controller");return end
            self.boatState=state;self.boatCharacter=character;self.boatOriginalMax=state.MaxSpeed
            self.boatMotionSpeed=tonumber(state.Speed) or 0
        end
        local target=math.clamp(tonumber(options.BoatSpeedValue.Value) or 100,50,150)
        local throttle=seat.ThrottleFloat
        local gradual=options.BoatGradual.Value
        dt=math.clamp(dt or 0,0,.1)
        overrides:Set("BoatSpeed",seat,"MaxSpeed",target)
        -- Native reverse is half this cached limit, so double it only while reversing.
        overrides:Set("BoatSpeed",state,"MaxSpeed",throttle<0 and target*2 or target)
        -- Suppress native acceleration only while our ramp is active; idle braking stays native.
        if gradual then
            overrides:Set("BoatAcceleration",state,"Accel",0)
            if throttle~=0 then overrides:Set("BoatBrake",state,"Brake",0)
            else overrides:Reset("BoatBrake") end
        else overrides:Reset("BoatAcceleration");overrides:Reset("BoatBrake") end
        local current=finite(self.boatMotionSpeed) and self.boatMotionSpeed or tonumber(state.Speed) or 0
        if options.BoatInstantBrake.Value and (throttle==0 or throttle*current<0) then
            self:BrakeBoat(state);current=0
        end
        if throttle~=0 then
            local desired=throttle>0 and target or -target
            if gradual then
                local rate=math.clamp(tonumber(options.BoatAcceleration.Value) or 25,5,100)
                current+=math.clamp(desired-current,-rate*dt,rate*dt)
                state.Speed=math.clamp(current,-target,target)
            else state.Speed=desired end
            self.boatMotionSpeed=state.Speed
        else self.boatMotionSpeed=tonumber(state.Speed) or 0 end
        self:TurnBoat(state,seat,dt)
        local part=state.MainPart
        local velocity=part and part.AssemblyLinearVelocity
        local measured=velocity and Vector3.new(velocity.X,0,velocity.Z).Magnitude or math.abs(state.Speed)
        options.BoatCurrentSpeed:SetValue(("%.1f m/s"):format(measured))
        options.BoatStatus:SetValue(("%s | %d m/s"):format(tostring(state.ShipType or "Active"),target))
    end
    function controller:Character()
        local character=me.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        if root and humanoid and humanoid.Health>0 then return character,root,humanoid end
    end
    function controller:ParsePosition(text)
        local values={}
        local source=tostring(text or ""):gsub("Vector3%s*%.%s*new%s*%(","(")
        for token in source:gmatch("[-+]?%d*%.?%d+[eE]?[-+]?%d*") do
            local number=tonumber(token)
            if not finite(number) or math.abs(number)>10000000 then return end
            table.insert(values,number)
        end
        if #values~=3 and #values~=12 then return end
        return Vector3.new(values[1],values[2],values[3])
    end
    function controller:CopyPosition()
        local _,root=self:Character()
        if not root then notify("Character unavailable.");return false end
        local position=root.Position
        local value=("%.3f, %.3f, %.3f"):format(position.X,position.Y,position.Z)
        options.Position:SetValue(value)
        if type(setclipboard)~="function" then notify("Position added to the input. Clipboard is unavailable.");return false end
        local ok=pcall(setclipboard,value)
        if ok then notify("Position copied.") else notify("Could not copy to the clipboard.") end
        return ok
    end
    function controller:CancelTween(message)
        local tween=self.tween;self.tween=nil
        if tween then tween:Cancel();tween:Destroy() end
        self.tweenRoot,self.destination=nil,nil
        if not self.dead then options.TweenStatus:SetValue(message or "Stopped") end
    end
    function controller:PauseFarm()
        local option=Window.Options.PeliFarm
        if option and option.Value then option:SetValue(false) end
    end
    function controller:TweenTo(restart)
        if options.Freecam.Value then notify("Turn off Freecam before moving the character.");return false end
        if self.tween and not restart then self:CancelTween();return false end
        local destination=restart and self.destination or self:ParsePosition(options.Position.Value)
        self:CancelTween()
        if not destination then options.TweenStatus:SetValue("Invalid position");notify("Enter three coordinates or a CFrame with 3 or 12 numbers.");return false end
        local _,root=self:Character()
        if not root then options.TweenStatus:SetValue("Character unavailable");return false end
        if options.Fly.Value then options.Fly:SetValue(false) end
        self:PauseFarm()
        self.destination=destination;self.tweenRoot=root
        local duration=math.max(.03,(root.Position-destination).Magnitude/math.max(1,options.TweenSpeed.Value))
        local tween=tweenService:Create(root,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=CFrame.new(destination)*root.CFrame.Rotation})
        self.tween=tween
        options.TweenStatus:SetValue("Tweening")
        tween.Completed:Once(function(state)
            if self.dead or self.tween~=tween then return end
            self.tween=nil;self.destination=nil;self.tweenRoot=nil;tween:Destroy()
            options.TweenStatus:SetValue(state==Enum.PlaybackState.Completed and "Arrived" or "Stopped")
        end)
        tween:Play()
        return true
    end
    function controller:StopFly()
        self.flying=false
        if self.flyVelocity then self.flyVelocity:Destroy();self.flyVelocity=nil end
        if self.flyGyro then self.flyGyro:Destroy();self.flyGyro=nil end
        self.flyRoot=nil
        overrides:Reset("Fly")
    end
    function controller:StartFly(root,humanoid)
        self:StopFly()
        self:CancelTween()
        self:PauseFarm()
        local velocity=Instance.new("BodyVelocity")
        velocity.Name="AetherisFlyVelocity";velocity.MaxForce=Vector3.new(100000000,100000000,100000000);velocity.P=30000
        velocity.Velocity=Vector3.zero;velocity.Parent=root
        local gyro=Instance.new("BodyGyro")
        gyro.Name="AetherisFlyGyro";gyro.MaxTorque=Vector3.new(100000000,100000000,100000000);gyro.P=90000;gyro.D=1000
        gyro.CFrame=root.CFrame;gyro.Parent=root
        self.flyRoot,self.flyVelocity,self.flyGyro=root,velocity,gyro;self.flying=true
        overrides:Set("Fly",humanoid,"PlatformStand",true)
        overrides:Set("Fly",humanoid,"AutoRotate",false)
    end
    function controller:Direction(camera,flat)
        if input:GetFocusedTextBox() or Window.blurred then return Vector3.zero end
        local forward=camera and camera.CFrame.LookVector or Vector3.new(0,0,-1)
        local right=camera and camera.CFrame.RightVector or Vector3.new(1,0,0)
        if flat then
            forward=Vector3.new(forward.X,0,forward.Z)
            if forward.Magnitude>.01 then forward=forward.Unit end
            right=Vector3.new(right.X,0,right.Z)
            if right.Magnitude>.01 then right=right.Unit end
        end
        local direction=Vector3.zero
        if input:IsKeyDown(Enum.KeyCode.W) then direction+=forward end
        if input:IsKeyDown(Enum.KeyCode.S) then direction-=forward end
        if input:IsKeyDown(Enum.KeyCode.D) then direction+=right end
        if input:IsKeyDown(Enum.KeyCode.A) then direction-=right end
        if input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.E) then direction+=Vector3.yAxis end
        if input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.Q) then direction-=Vector3.yAxis end
        return direction.Magnitude>1 and direction.Unit or direction
    end
    function controller:InfiniteJump()
        if self.dead or not options.InfiniteJump.Value or options.Fly.Value or options.Freecam.Value
            or input:GetFocusedTextBox() or os.clock()-(self.lastJump or 0)<.12 then return false end
        local _,root,humanoid=self:Character()
        if not root then return false end
        self.lastJump=os.clock()
        local velocity=math.sqrt(2*workspace.Gravity*options.JumpHeight.Value)
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,velocity,root.AssemblyLinearVelocity.Z)
        return true
    end
    function controller:RestoreSeats()
        for humanoid,enabled in pairs(self.seatedStates) do
            pcall(humanoid.SetStateEnabled,humanoid,Enum.HumanoidStateType.Seated,enabled)
            self.seatedStates[humanoid]=nil
        end
    end
    function controller:UpdateAntiFling(root)
        local present={}
        if options.AntiFling.Value and root then
            for _,other in ipairs(players:GetPlayers()) do
                if other~=me then
                    local group="Fling"..other.UserId
                    local character=other.Character
                    local otherRoot=character and character:FindFirstChild("HumanoidRootPart")
                    if otherRoot and (otherRoot.Position-root.Position).Magnitude<60 then
                        present[group]=true;self.flingGroups[group]=true
                        for _,part in ipairs(character:GetDescendants()) do
                            if part:IsA("BasePart") then overrides:Set(group,part,"CanCollide",false) end
                        end
                    end
                end
            end
        end
        for group in pairs(self.flingGroups) do
            if not present[group] then overrides:Reset(group);self.flingGroups[group]=nil end
        end
    end
    function controller:UpdatePhysics(dt)
        if self.dead then return end
        local character,root,humanoid=self:Character()
        if self.character~=character then
            self.character=character;self:CancelTween();self:StopFly()
            self:RestoreSeats();overrides:Reset("Speed");overrides:Reset("Spin")
        end
        if not root then self:StopFly();self:ReleaseFreecamCharacter();return end
        dt=math.clamp(dt or 1/60,0,.1)
        if options.Freecam.Value then
            if self.tween then self:CancelTween() end
            if self.flying then self:StopFly() end
            self:PauseFarm()
            overrides:Reset("Speed");overrides:Reset("Spin");overrides:Reset("ShiftLock")
            self:HoldFreecamCharacter(root,humanoid)
            return
        elseif self.freeRoot or self.freeInputBound then self:ReleaseFreecamCharacter() end
        if options.Speed.Value then overrides:Set("Speed",humanoid,"WalkSpeed",options.SpeedValue.Value)
        else overrides:Reset("Speed") end
        if options.AntiSit.Value then
            if self.seatedStates[humanoid]==nil then self.seatedStates[humanoid]=humanoid:GetStateEnabled(Enum.HumanoidStateType.Seated) end
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated,false)
            if humanoid.Sit then humanoid.Sit=false;humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end
        else self:RestoreSeats() end
        if options.Fly.Value then
            if self.flyRoot~=root then self:StartFly(root,humanoid) end
            overrides:Set("Fly",humanoid,"PlatformStand",true);overrides:Set("Fly",humanoid,"AutoRotate",false)
            local direction=options.Freecam.Value and Vector3.zero or self:Direction(workspace.CurrentCamera,false)
            self.flyVelocity.Velocity=options.FlyMethod.Value=="Velocity" and direction*options.FlySpeed.Value or Vector3.zero
            local camera=workspace.CurrentCamera
            if camera then self.flyGyro.CFrame=camera.CFrame.Rotation+root.Position end
            if options.FlyMethod.Value=="CFrame" then root.CFrame+=direction*options.FlySpeed.Value*dt;root.AssemblyLinearVelocity=Vector3.zero end
        elseif self.flying then self:StopFly() end
        if options.Spin.Value and not self.flying and not self.tween then
            overrides:Set("Spin",humanoid,"AutoRotate",false)
            root.CFrame*=CFrame.Angles(0,math.rad(options.SpinSpeed.Value)*dt,0)
        else overrides:Reset("Spin") end
        if self.tweenRoot and self.tweenRoot~=root then self:CancelTween("Character changed") end
        if options.AntiFling.Value then
            if root.AssemblyAngularVelocity.Magnitude>50 then root.AssemblyAngularVelocity=Vector3.zero end
            if root.AssemblyLinearVelocity.Magnitude>300 then root.AssemblyLinearVelocity=root.AssemblyLinearVelocity.Unit*120 end
        end
        self.flingElapsed=(self.flingElapsed or 0)+dt
        if self.flingElapsed>=.2 then self.flingElapsed=0;self:UpdateAntiFling(root) end
        if self.activeTool and (not options.AutoUse.Value or os.clock()>=(self.releaseToolAt or 0)) then
            pcall(self.activeTool.Deactivate,self.activeTool);self.activeTool=nil
        end
        if options.AutoUse.Value and not input:GetFocusedTextBox() and os.clock()-(self.lastToolUse or 0)>=.3 then
            local tool=character:FindFirstChildOfClass("Tool")
            if tool and tool.Enabled then
                self.lastToolUse=os.clock()
                local ok=pcall(tool.Activate,tool)
                if ok then self.activeTool=tool;self.releaseToolAt=os.clock()+.08 end
            end
        end
    end
    function controller:ReleaseFreecamCharacter()
        if self.freeInputBound then actions:UnbindAction(freeInputKey);self.freeInputBound=false end
        overrides:Reset("FreeCharacter")
        self.freeRoot=nil
    end
    function controller:HoldFreecamCharacter(root,humanoid)
        if self.freeRoot~=root then
            overrides:Reset("FreeCharacter")
            self.freeRoot=root
        end
        if not self.freeInputBound then
            actions:BindActionAtPriority(freeInputKey,function() return Enum.ContextActionResult.Sink end,
                false,Enum.ContextActionPriority.High.Value+1,
                Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
                Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,
                Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D,
                Enum.KeyCode.Space,Enum.KeyCode.E,Enum.KeyCode.Q,Enum.KeyCode.LeftControl,
                Enum.KeyCode.Thumbstick1,Enum.KeyCode.ButtonA)
            self.freeInputBound=true
        end
        -- Camera input still uses UserInputService; character input and movers stop here.
        overrides:Set("FreeCharacter",root,"Anchored",true)
        overrides:Set("FreeCharacter",humanoid,"AutoRotate",false)
        humanoid:Move(Vector3.zero,false)
        humanoid.Jump=false
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
    end
    function controller:StopFreecam()
        self:ReleaseFreecamCharacter()
        if self.freeCamera and self.freeCamera.Parent then
            overrides:Reset("FreeCamera")
            local _,_,currentHumanoid=self:Character()
            if currentHumanoid and (not self.freeSubject or self.freeSubject:IsA("Humanoid")) then
                self.freeCamera.CameraSubject=currentHumanoid
            elseif self.freeSubject and self.freeSubject.Parent then self.freeCamera.CameraSubject=self.freeSubject
            else
                local _,_,humanoid=self:Character()
                if humanoid then self.freeCamera.CameraSubject=humanoid end
            end
            if self.freeCameraType==Enum.CameraType.Scriptable then self.freeCamera.CFrame=self.freeStart end
        else overrides:Reset("FreeCamera") end
        self.freeCamera,self.freeSubject,self.freeFrame=nil,nil,nil
        overrides:Reset("FreeMouse")
    end
    function controller:UpdateCamera(dt)
        if self.dead then return end
        local camera=workspace.CurrentCamera
        if camera~=self.camera then
            self:StopFreecam();overrides:Reset("FOV");self.camera=camera
            if options.Freecam.Value then self:UpdatePhysics(0) end
        end
        if not camera then return end
        dt=math.clamp(dt or 1/60,0,.1)
        if options.Freecam.Value then
            if self.freeCamera~=camera then
                self.freeCamera=camera;self.freeSubject=camera.CameraSubject
                self.freeCameraType=camera.CameraType;self.freeStart=camera.CFrame;self.freeFrame=camera.CFrame
                local pitch,yaw=camera.CFrame:ToOrientation()
                self.freePitch,self.freeYaw=pitch,yaw
            end
            overrides:Set("FreeCamera",camera,"CameraType",Enum.CameraType.Scriptable)
            local direction=self:Direction({CFrame=self.freeFrame},false)
            local speed=64*(input:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1)
            local position=self.freeFrame.Position+direction*speed*dt
            self.freeFrame=CFrame.new(position)*CFrame.fromOrientation(self.freePitch,self.freeYaw,0)
            camera.CFrame=self.freeFrame;camera.Focus=self.freeFrame*CFrame.new(0,0,-32)
            if input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and not input:GetFocusedTextBox() then
                overrides:Set("FreeMouse",input,"MouseBehavior",Enum.MouseBehavior.LockCurrentPosition)
            else overrides:Reset("FreeMouse") end
        elseif self.freeCamera then self:StopFreecam() end
        if options.FOV.Value then overrides:Set("FOV",camera,"FieldOfView",options.FOVValue.Value)
        else overrides:Reset("FOV") end
        if options.MaxZoom.Value then overrides:Set("Zoom",me,"CameraMaxZoomDistance",math.max(me.CameraMinZoomDistance,options.ZoomValue.Value))
        else overrides:Reset("Zoom") end
        local _,root,humanoid=self:Character()
        local lock=options.ShiftLock.Value and not options.Freecam.Value and not input:GetFocusedTextBox()
            and (not Window.visible or Window.minimized)
        if lock and root then
            overrides:Set("ShiftLock",input,"MouseBehavior",Enum.MouseBehavior.LockCenter)
            overrides:Set("ShiftLock",input,"MouseIconEnabled",false)
            overrides:Set("ShiftLock",humanoid,"CameraOffset",Vector3.new(1.75,0,0))
            if not self.flying and not self.tween and not options.Spin.Value then
                overrides:Set("ShiftLock",humanoid,"AutoRotate",false)
                local look=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
                if look.Magnitude>.001 then root.CFrame=CFrame.lookAt(root.Position,root.Position+look) end
            end
        else overrides:Reset("ShiftLock") end
    end
    function controller:RestoreQuality()
        local previous=self.qualityState
        self.qualityState=nil
        if not previous then return end
        if previous.user then pcall(function() previous.user.SavedQualityLevel=previous.userValue end) end
        if previous.rendering then pcall(function() previous.rendering.QualityLevel=previous.renderValue end) end
    end
    function controller:SetPerformance(enabled)
        self.performance=enabled
        if enabled then
            if not self.qualityState then
                local previous={}
                pcall(function() previous.rendering=settings().Rendering;previous.renderValue=previous.rendering.QualityLevel end)
                pcall(function() previous.user=UserSettings():GetService("UserGameSettings");previous.userValue=previous.user.SavedQualityLevel end)
                self.qualityState=previous
            end
            local previous=self.qualityState
            if previous.user then overrides:Set("Quality",previous.user,"SavedQualityLevel",Enum.SavedQualitySetting.QualityLevel1) end
            if previous.rendering then overrides:Set("Quality",previous.rendering,"QualityLevel",Enum.QualityLevel.Level01) end
            local terrain=workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                overrides:Set("Quality",terrain,"WaterWaveSize",0)
                overrides:Set("Quality",terrain,"WaterWaveSpeed",0)
                overrides:Set("Quality",terrain,"WaterReflectance",0)
            end
        else overrides:Reset("Quality");self:RestoreQuality() end
        if Window.WorldEffects then Window.WorldEffects:Refresh() end
    end
    function controller:SetFPSCap()
        if options.FPSCap.Value then
            if type(setfpscap)~="function" then options.FPSCap:SetValue(false);notify("FPS cap is unavailable in this runtime.");return end
            if self.originalFPS==nil then
                local ok,value=pcall(function() return type(getfpscap)=="function" and getfpscap() or 0 end)
                self.originalFPS=ok and value or 0
            end
            pcall(setfpscap,options.FPSAmount.Value)
        elseif self.originalFPS~=nil then
            if type(setfpscap)=="function" then pcall(setfpscap,self.originalFPS) end
            self.originalFPS=nil
        end
    end
    function controller:ClearRejoinTicket()
        if not self.ticketId then return end
        local id=self.ticketId;self.ticketId=nil
        if type(readfile)=="function" and type(writefile)=="function" then
            local ok,data=pcall(function() return httpService:JSONDecode(readfile(rejoinPath)) end)
            if ok and data.id==id then
                if type(delfile)=="function" then pcall(delfile,rejoinPath) else pcall(writefile,rejoinPath,"{}") end
            end
        end
    end
    function controller:QueueRejoinResume()
        local queue=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
        if type(queue)~="function" or type(writefile)~="function" or type(readfile)~="function"
            or type(isfolder)~="function" or type(makefolder)~="function" then return false end
        self:ClearRejoinTicket()
        local id=httpService:GenerateGUID(false)
        self.ticketId=id
        local ok=pcall(function()
            if not isfolder("Aetheris") then makefolder("Aetheris") end
            writefile(rejoinPath,httpService:JSONEncode({id=id,expires=os.time()+180}))
            queue(([[
                if not game:IsLoaded() then game.Loaded:Wait() end
                local ok,data=pcall(function() return game:GetService("HttpService"):JSONDecode(readfile(%q)) end)
                if ok and data.id==%q and data.expires>=os.time() then
                    if delfile then pcall(delfile,%q) else writefile(%q,"{}") end
                    getgenv().AetherisGPOAutoRejoinResume=true
                    loadstring(game:HttpGet("https://raw.githubusercontent.com/zulquix/aetheris/main/games/gpo/gpo.lua"))()
                end
            ]]):format(rejoinPath,id,rejoinPath,rejoinPath))
        end)
        if not ok then self:ClearRejoinTicket() end
        return ok
    end
    function controller:RequestRejoin()
        self:QueueRejoinResume()
        self.teleporting=true
        self.transferStarted=false
        teleportService:Teleport(game.PlaceId,me)
        if self.rejoinWatchdog then pcall(task.cancel,self.rejoinWatchdog) end
        self.rejoinWatchdog=task.delay(15,function()
            self.rejoinWatchdog=nil
            if self.dead or not options.AutoRejoin.Value or not self.teleporting or self.transferStarted then return end
            self.teleporting=false;self:ClearRejoinTicket();self:ScheduleRejoin()
        end)
    end
    function controller:ScheduleRejoin()
        if self.dead or not options.AutoRejoin.Value or self.rejoinTask or self.teleporting then return false end
        self.rejoinTask=task.delay(math.min(30,2^math.min(5,(self.rejoinAttempts or 0)+1)),function()
            self.rejoinTask=nil
            if self.dead or not options.AutoRejoin.Value then return end
            self.rejoinAttempts=(self.rejoinAttempts or 0)+1
            local ok=pcall(self.RequestRejoin,self)
            if not ok then
                self.teleporting=false;self:ClearRejoinTicket()
                self:ScheduleRejoin()
            end
        end)
        return true
    end
    function controller:DisconnectMessage(message)
        if self.dead or not options.AutoRejoin.Value then return false end
        local ok,errorType=pcall(guiService.GetErrorType,guiService)
        if not ok or errorType==Enum.ConnectionError.OK then return false end
        if not message or message=="" then
            local success,text=pcall(guiService.GetErrorMessage,guiService)
            message=success and text or ""
        end
        if message=="" then return false end
        return self:ScheduleRejoin()
    end
    function controller:CancelRejoin()
        if self.rejoinTask then pcall(task.cancel,self.rejoinTask);self.rejoinTask=nil end
        if self.rejoinWatchdog then pcall(task.cancel,self.rejoinWatchdog);self.rejoinWatchdog=nil end
        self.rejoinAttempts=0;self.teleporting=false;self.transferStarted=false;self:ClearRejoinTicket()
    end
    watch(input.JumpRequest,function() controller:InfiniteJump() end)
    watch(input.InputChanged,function(event)
        if controller.dead or not options.Freecam.Value or not controller.freeFrame or input:GetFocusedTextBox()
            or not input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
        if event.UserInputType==Enum.UserInputType.MouseMovement then
            controller.freeYaw-=event.Delta.X*.003
            controller.freePitch=math.clamp(controller.freePitch-event.Delta.Y*.003,-1.55,1.55)
        end
    end)
    local ok,errorSignal=pcall(function() return guiService.ErrorMessageChanged end)
    if ok then watch(errorSignal,function(message) controller:DisconnectMessage(message) end) end
    watch(teleportService.TeleportInitFailed,function(player)
        if player==me and controller.teleporting then
            controller.teleporting=false;controller:ClearRejoinTicket();controller:ScheduleRejoin()
        end
    end)
    watch(me.OnTeleport,function(state)
        if not controller.teleporting then return end
        if state==Enum.TeleportState.Started or state==Enum.TeleportState.WaitingForServer or state==Enum.TeleportState.InProgress then
            controller.transferStarted=true
        elseif state==Enum.TeleportState.Failed then
            controller.transferStarted=false;controller.teleporting=false
            controller:ClearRejoinTicket();controller:ScheduleRejoin()
        end
    end)
    watch(me.CharacterAdded,function()
        controller:StopBoat()
        controller:StopFreecam()
        controller:CancelTween("Character changed");controller:StopFly();controller:RestoreSeats()
        overrides:Reset("Speed");overrides:Reset("Spin");overrides:Reset("ShiftLock")
    end)
    options.Fly:OnChanged(function(enabled)
        if not enabled then controller:StopFly() end
        controller:UpdatePhysics(0)
    end)
    options.BoatSpeed:OnChanged(function() controller:UpdateBoat() end)
    options.BoatSpeedValue:OnChanged(function() controller:UpdateBoat() end)
    options.BoatInstantBrake:OnChanged(function() controller:UpdateBoat() end)
    options.BoatGradual:OnChanged(function(value)
        options.BoatAcceleration:SetVisible(value)
        controller.boatMotionSpeed=nil;controller:UpdateBoat()
    end)
    options.BoatAcceleration:OnChanged(function() controller:UpdateBoat() end)
    options.BoatTurnSpeed:OnChanged(function() controller:UpdateBoat() end)
    options.Speed:OnChanged(function() controller:UpdatePhysics(0) end)
    options.SpeedValue:OnChanged(function() controller:UpdatePhysics(0) end)
    options.AntiSit:OnChanged(function() controller:UpdatePhysics(0) end)
    options.AntiFling:OnChanged(function()
        local _,root=controller:Character();controller:UpdateAntiFling(root)
    end)
    options.Spin:OnChanged(function() controller:UpdatePhysics(0) end)
    options.TweenSpeed:OnChanged(function() if controller.tween then controller:TweenTo(true) end end)
    options.Freecam:OnChanged(function(enabled)
        if not enabled then controller:StopFreecam() end
        controller:UpdatePhysics(0);controller:UpdateCamera(0)
    end)
    for _,option in ipairs({options.FOV,options.FOVValue,options.MaxZoom,options.ZoomValue,options.ShiftLock}) do
        option:OnChanged(function() controller:UpdateCamera(0) end)
    end
    options.Performance:OnChanged(function(enabled) controller:SetPerformance(enabled) end)
    options.FPSCap:OnChanged(function() controller:SetFPSCap() end)
    options.FPSAmount:OnChanged(function() if options.FPSCap.Value then controller:SetFPSCap() end end)
    options.AutoRejoin:OnChanged(function(enabled)
        if enabled then controller:DisconnectMessage() else controller:CancelRejoin() end
    end)
    local homeAFK=Window.Options.AntiAFK
    options.AntiAFK:OnChanged(function(value) if not controller.afkSync then
        controller.afkSync=true;homeAFK:SetValue(value);controller.afkSync=false
    end end)
    homeAFK:OnChanged(function(value) if not controller.dead and not controller.afkSync then
        controller.afkSync=true;options.AntiAFK:SetValue(value);controller.afkSync=false
    end end)
    watch(run.PreSimulation,function(dt) controller:UpdatePhysics(dt) end)
    watch(run.Heartbeat,function(dt) controller:UpdateBoat(dt) end)
    run:BindToRenderStep(renderKey,Enum.RenderPriority.Camera.Value+1,function(dt) controller:UpdateCamera(dt) end)
    function controller:Destroy()
        if self.dead then return end
        self.dead=true
        run:UnbindFromRenderStep(renderKey)
        for _,connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        self:StopBoat();self:CancelTween();self:StopFly();self:StopFreecam();self:RestoreSeats()
        if self.activeTool then pcall(self.activeTool.Deactivate,self.activeTool);self.activeTool=nil end
        if self.rejoinTask then pcall(task.cancel,self.rejoinTask);self.rejoinTask=nil end
        if self.rejoinWatchdog then pcall(task.cancel,self.rejoinWatchdog);self.rejoinWatchdog=nil end
        if not self.teleporting then self:ClearRejoinTicket() end
        if self.originalFPS~=nil and type(setfpscap)=="function" then pcall(setfpscap,self.originalFPS);self.originalFPS=nil end
        self.performance=false;overrides:Destroy();self:RestoreQuality()
        if Window.WorldEffects then Window.WorldEffects:Refresh() end
    end
    return controller
end



local function createAutoAds(options)
    local controller={dead=false,connections={},nextCheck=0,cursor=0,generation=0,pending=false}
    local rs=game:GetService("ReplicatedStorage")
    local adService=game:GetService("AdService")
    local function status(text) if not controller.dead then options.AdStatus:SetValue(text) end end
    function controller:RefreshCatalog()
        local names,rewards=readAdRewards()
        self.rewards=rewards
        local existing=options.Ads.Values
        local changed=#names~=#existing
        if not changed then for i,name in ipairs(names) do if name~=existing[i] then changed=true;break end end end
        if changed then options.Ads:SetItems(names,options.Ads.Value,true) end
    end
    function controller:Level()
        local folder=rs:FindFirstChild("Stats"..me.Name)
        local stats=folder and folder:FindFirstChild("Stats")
        local level=stats and stats:FindFirstChild("Level")
        return level and tonumber(level.Value)
    end
    function controller:IsAvailable()
        local result=adService:GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)
        return result and result.AdAvailabilityResult==Enum.AdAvailabilityResult.IsAvailable,
            result and tostring(result.AdAvailabilityResult)
    end
    function controller:RequestAd(name)
        local modules=rs:FindFirstChild("Modules")
        local client=modules and modules:FindFirstChild("Client")
        local ui=client and client:FindFirstChild("UIController")
        local guis=ui and ui:FindFirstChild("Guis")
        local core=guis and guis:FindFirstChild("Core")
        local source=core and core:FindFirstChild("Shop")
        if not source then return false end
        local shop=require(source)
        if not shop.Initialized or not shop:CanWatchAd() or not shop:OpenADShop() then return false end
        local playerGui=me:FindFirstChildOfClass("PlayerGui")
        local shopGui=playerGui and playerGui:FindFirstChild("Shop")
        local main=shopGui and shopGui:FindFirstChild("Main")
        local list=main and main:FindFirstChild("List")
        local adShop=list and list:FindFirstChild("ADShop")
        local item=adShop and adShop:FindFirstChild(name)
        local body=item and item:FindFirstChild("Main")
        local button=body and body:FindFirstChild("Button")
        if not button or not button:IsA("GuiButton") then return false end
        if self.dead or not options.AutoAds.Value or not table.find(options.Ads.Value,name) then return false end
        if type(firesignal)=="function" then firesignal(button.Activated);return true end
        if type(getconnections)=="function" then
            local fired=false
            for _,connection in ipairs(getconnections(button.Activated)) do
                if connection.Connected~=false and type(connection.Fire)=="function" then connection:Fire();fired=true end
            end
            return fired
        end
        return false
    end
    function controller:Check()
        if self.dead or not options.AutoAds.Value or self.worker or self.pending or os.clock()<self.nextCheck then return false end
        local selected=options.Ads.Value
        if type(selected)~="table" or #selected==0 then status("Select ad rewards");return false end
        local level=self:Level()
        if not level then status("Waiting for player data");return false end
        self:RefreshCatalog()
        local eligible={}
        for _,name in ipairs(selected) do
            local reward=self.rewards[name]
            if reward and level>=reward.Level then table.insert(eligible,name) end
        end
        if #eligible==0 then status("Level requirement not met");return false end
        self.nextCheck=os.clock()+30
        self.generation+=1
        local generation=self.generation
        status("Checking available ads")
        self.worker=task.defer(function()
            local ok,available=pcall(self.IsAvailable,self)
            if self.dead or not options.AutoAds.Value or generation~=self.generation then self.worker=nil;return end
            if not ok or not available then
                status("No ad available");self.worker=nil;return
            end
            self.cursor=self.cursor%#eligible+1
            local name=eligible[self.cursor]
            self.pending=true;self.pendingSince=os.clock()
            local success,started=pcall(self.RequestAd,self,name)
            if not success or not started then
                self.pending=false;status("Waiting for shop ad")
            else status("Waiting for ad completion") end
            self.worker=nil
        end)
        return true
    end
    local function finish()
        if controller.dead or not controller.pending then return end
        controller.pending=false;controller.nextCheck=os.clock()+10
        status(options.AutoAds.Value and "Waiting for next ad" or "Stopped")
    end
    local events=rs:FindFirstChild("Events")
    local remote=events and events:FindFirstChild("ADShop")
    if remote and remote:IsA("RemoteEvent") then table.insert(controller.connections,remote.OnClientEvent:Connect(finish)) end
    local ok,closed=pcall(function() return adService.VideoAdClosed end)
    if ok then table.insert(controller.connections,closed:Connect(finish)) end
    options.AutoAds:OnChanged(function(enabled)
        controller.generation+=1;controller.nextCheck=0
        if not enabled then status("Stopped") else controller:Check() end
    end)
    options.Ads:OnChanged(function() controller.generation+=1;controller.nextCheck=0;if not controller.pending then controller:Check() end end)
    local elapsed=0
    table.insert(controller.connections,run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<1 then return end
        elapsed=0
        if controller.pending and os.clock()-(controller.pendingSince or 0)>120 then
            controller.pending=false;controller.nextCheck=os.clock()+30
            status("Ad timed out; waiting")
        end
        controller:Check()
    end))
    function controller:Destroy()
        if self.dead then return end
        self.dead=true;self.generation+=1
        for _,connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        if self.worker then pcall(task.cancel,self.worker);self.worker=nil end
    end
    controller:RefreshCatalog()
    return controller
end


local function createPlayerESP(options,environment)
    environment=environment or {}
    local Window=environment.Window or Window
    local players=environment.Players or players
    local me=environment.LocalPlayer or me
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
    gui.Name=environment.Name or "AetherisPlayerESP"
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
        e.arrow.AnchorPoint=V(.5,.5);e.arrow.Size=U(26,26);e.arrow.Text=""
        e.arrowDistance=text(e.group,"ArrowDistance",12);e.arrowDistance.AnchorPoint=V(.5,0)
        e.nextBounds=0;e.nextText=0
        renderer.entries[other]=e
        return e
    end
    local function eligible(other)
        return other~=me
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
    local function healthLabel(value)
        if value==math.huge then return "?" end
        if value~=value then return "-" end
        return string.format("%.0f",math.ceil(math.max(0,value)))
    end
    local function healthColor(ratio)
        local red,yellow,green=Color3.fromRGB(239,86,91),Color3.fromRGB(240,196,81),Color3.fromRGB(112,222,150)
        return ratio<.5 and red:Lerp(yellow,ratio*2) or yellow:Lerp(green,(ratio-.5)*2)
    end
    local function weaponName(other,character)
        if environment.GetWeaponName then return environment.GetWeaponName(other,character) end
        local tool=character:FindFirstChildOfClass("Tool")
        return tool and tool.Name or "Unarmed"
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
            local root=character and (environment.GetRoot and environment.GetRoot(character) or character:FindFirstChild("HumanoidRootPart"))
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
                local currentHealth,maximumHealth=humanoid.Health,humanoid.MaxHealth
                local ratio=currentHealth==math.huge and 1
                    or (maximumHealth==math.huge and 0 or math.clamp(currentHealth/math.max(1,maximumHealth),0,1))
                if ratio~=ratio then ratio=0 end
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
                e.healthText.Text=healthLabel(currentHealth).." / "..healthLabel(maximumHealth)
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

-- Keep target choices separate from the currently streamed/alive NPC roster.
local function createEntityAutoEquip(options, environment)
    environment = environment or {}
    local player = environment.Player or game:GetService("Players").LocalPlayer
    local run = environment.RunService or game:GetService("RunService")
    local controller = { dead = false, connections = {}, containers = {}, names = { Melee = true }, lastAttempt = -math.huge }
    local function weapon(tool)
        if not tool:IsA("Tool") then return false end
        local category = tool:GetAttribute("Category")
        return (type(category) == "string" and (category:lower() == "weapons" or category:lower() == "weapon"))
            or tool:GetAttribute("MeleeTool") == true
    end
    local function backpack()
        return player:FindFirstChildOfClass("Backpack")
    end
    function controller:Equip()
        local farming = options.Running.Value
        if self.dead or (not options.AutoEquip.Value and not farming) then return end
        local selected = options.Weapon.Value
        if type(selected) ~= "string" or selected == "" then return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then return end
        for _, tool in ipairs(character:GetChildren()) do
            if tool.Name == selected and weapon(tool) then return end
        end
        local pack = backpack()
        if not pack then return end
        for _, tool in ipairs(pack:GetChildren()) do
            if tool.Name == selected and weapon(tool) then
                local now = os.clock()
                if now - self.lastAttempt < .35 then return end
                self.lastAttempt = now
                pcall(function()
                    if environment.EquipTool then environment.EquipTool(humanoid, tool)
                    else humanoid:EquipTool(tool) end
                end)
                return
            end
        end
    end
    function controller:Refresh()
        if self.dead then return end
        local changed = false
        local function scan(root)
            if not root then return end
            for _, tool in ipairs(root:GetChildren()) do
                if weapon(tool) and not self.names[tool.Name] then
                    self.names[tool.Name] = true
                    changed = true
                end
            end
        end
        scan(backpack())
        scan(player.Character)
        if changed then
            local values = {}
            for name in pairs(self.names) do table.insert(values, name) end
            table.sort(values, function(a, b) return a:lower() < b:lower() end)
            -- Keep the chosen name while its Tool moves between containers or respawns.
            options.Weapon:SetItems(values, options.Weapon.Value, true)
        end
        self:Equip()
    end
    function controller:Queue()
        if self.dead or self.queued then return end
        self.queued = true
        task.defer(function()
            self.queued = false
            if not self.dead then self:Refresh() end
        end)
    end
    local function unbind(root)
        local state = controller.containers[root]
        if not state then return end
        controller.containers[root] = nil
        for _, connection in ipairs(state.connections) do connection:Disconnect() end
        for _, connections in pairs(state.tools) do
            for _, connection in ipairs(connections) do connection:Disconnect() end
        end
    end
    local function bind(root)
        if not root or controller.dead or controller.containers[root] then return end
        local state = { connections = {}, tools = {} }
        controller.containers[root] = state
        local function added(tool)
            if tool:IsA("Tool") and not state.tools[tool] then
                state.tools[tool] = {
                    tool:GetPropertyChangedSignal("Name"):Connect(function() controller:Queue() end),
                    tool:GetAttributeChangedSignal("Category"):Connect(function() controller:Queue() end),
                    tool:GetAttributeChangedSignal("MeleeTool"):Connect(function() controller:Queue() end),
                }
            end
            controller:Queue()
        end
        table.insert(state.connections, root.ChildAdded:Connect(added))
        table.insert(state.connections, root.ChildRemoved:Connect(function(tool)
            local connections = state.tools[tool]
            if connections then
                for _, connection in ipairs(connections) do connection:Disconnect() end
                state.tools[tool] = nil
            end
            controller:Queue()
        end))
        for _, tool in ipairs(root:GetChildren()) do added(tool) end
    end
    function controller:Sync()
        if self.dead then return end
        if self.heartbeat then self.heartbeat:Disconnect(); self.heartbeat = nil end
        self.lastAttempt = -math.huge
        if options.AutoEquip.Value or options.Running.Value then
            local elapsed = 0
            self.heartbeat = run.Heartbeat:Connect(function(dt)
                elapsed += dt
                if elapsed >= .35 then elapsed = 0; self:Equip() end
            end)
            self:Equip()
        end
    end
    table.insert(controller.connections, player.ChildAdded:Connect(function(root)
        if root:IsA("Backpack") then bind(root); controller:Queue() end
    end))
    table.insert(controller.connections, player.ChildRemoved:Connect(function(root)
        if controller.containers[root] then unbind(root); controller:Queue() end
    end))
    table.insert(controller.connections, player.CharacterAdded:Connect(function(character)
        controller.lastAttempt = -math.huge
        bind(character)
        controller:Queue()
    end))
    table.insert(controller.connections, player.CharacterRemoving:Connect(function(character)
        unbind(character)
    end))
    options.AutoEquip:OnChanged(function() controller:Sync() end)
    options.Weapon:OnChanged(function() controller.lastAttempt = -math.huge; controller:Queue() end)
    function controller:Destroy()
        if self.dead then return end
        self.dead = true
        if self.heartbeat then self.heartbeat:Disconnect(); self.heartbeat = nil end
        for _, connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        local roots = {}
        for root in pairs(self.containers) do table.insert(roots, root) end
        for _, root in ipairs(roots) do unbind(root) end
    end
    bind(backpack())
    bind(player.Character)
    controller:Refresh()
    controller:Sync()
    return controller
end

local function createEntityMeleeAttack(options, roster, autoEquip, environment)
    environment = environment or {}
    local player = environment.Player or game:GetService("Players").LocalPlayer
    local players = game:GetService("Players")
    local run = environment.RunService or game:GetService("RunService")
    local input = environment.Input or game:GetService("UserInputService")
    local replicated = game:GetService("ReplicatedStorage")
    local http = game:GetService("HttpService")
    local aura = { dead = false, enabled = false, generation = 0, nextAttack = 0, inFlight = 0 }
    local function status(value)
        if not aura.dead then aura.status = value end
    end
    function aura:Active(token, character)
        return not self.dead and not self.paused and self.enabled and self.target ~= nil and self.generation == token
            and player.Character == character
    end
    function aura:Targets(character, root, reach)
        local found, seen = {}, {}
        local selected = options.Mob.Value
        for _, actor in ipairs(roster:GetPlayers()) do
            local model = actor.Character
            if model and model == self.target and model ~= character and not seen[model] and not players:GetPlayerFromCharacter(model) then
                seen[model] = true
                local humanoid = model:FindFirstChildOfClass("Humanoid")
                local part = roster.GetRoot(model)
                local info = model:FindFirstChild("Info")
                local hostile = info and info:FindFirstChild("Hostile")
                local respawn = info and info:FindFirstChild("RespawnTime")
                local boss = model:FindFirstChild("Boss")
                local known = environment.Catalog and environment.Catalog.names[model.Name:lower()]
                local fightable = (hostile and hostile:IsA("BoolValue") and hostile.Value)
                    or (respawn and respawn:IsA("NumberValue") and respawn.Value >= 0)
                    or (boss and boss:IsA("BoolValue") and boss.Value) or known
                if fightable and humanoid and humanoid.Health > 0 and humanoid.MaxHealth < math.huge
                    and part and part:IsA("BasePart") and part.Parent and not model:FindFirstChildOfClass("ForceField")
                    and (not selected or selected == "" or model.Name:lower() == selected:lower()) then
                    local distance = (part.Position - root.Position).Magnitude
                    if distance <= reach + .05 then
                        local visible
                        if environment.Visible then visible = environment.Visible(character, model, root, part)
                        else
                            local params = RaycastParams.new()
                            params.FilterType = Enum.RaycastFilterType.Exclude
                            local ignore = { character, model }
                            local npcs = workspace:FindFirstChild("NPCs")
                            local effects = workspace:FindFirstChild("Effects")
                            if npcs then table.insert(ignore, npcs) end
                            if effects then table.insert(ignore, effects) end
                            params.FilterDescendantsInstances = ignore
                            visible = workspace:Raycast(root.Position, part.Position - root.Position, params) == nil
                        end
                        if visible then table.insert(found, { part = part, model = model, distance = distance }) end
                    end
                end
            end
        end
        table.sort(found, function(a, b) return a.distance < b.distance end)
        while #found > 8 do table.remove(found) end
        return found
    end
    local function resolve(character)
        if environment.Resolve then return environment.Resolve(character) end
        local events = replicated:FindFirstChild("Events")
        local remote = events and events:FindFirstChild("CombatRegister")
        local animations = replicated:FindFirstChild("CombatAnimations")
        animations = animations and animations:FindFirstChild("Melee")
        if not remote or not remote:IsA("RemoteFunction") or not animations then return nil end
        for _, name in ipairs({ "Punch1", "Punch2", "Punch3", "GroundPunch4", "GroundPunch5" }) do
            local animation = animations:FindFirstChild(name)
            if not animation or not animation:IsA("Animation") then return nil end
        end
        return { remote = remote, animations = animations, reach = 5, cooldown = .25,
            hitDelay = .1, speed = 1.75, finisherRecovery = 1.5 }
    end
    local function send(context, payload, swingId)
        if environment.Send then return environment.Send(context, payload, swingId) end
        return context.remote:InvokeServer(payload, swingId)
    end
    function aura:Step()
        if self.dead or self.paused or not self.enabled or not self.target or self.busy or self.inFlight >= 2 or os.clock() < self.nextAttack then return end
        if input:GetFocusedTextBox() or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health <= 0 or not root then
            self.nextAttack = os.clock() + .1; status("Waiting for character"); return
        end
        local melee = character:FindFirstChild("Melee")
        if not melee or not melee:IsA("Tool") then
            self.nextAttack = os.clock() + .1; status("Waiting for Melee"); return
        end
        local radius = 5
        if #self:Targets(character, root, radius) == 0 then
            self.nextAttack = os.clock() + .1; status("Waiting for nearby mobs"); return
        end
        self.busy = true
        local token = self.generation
        task.spawn(function()
            local prepared, prepareError = pcall(function()
                local context = resolve(character)
                if not self:Active(token, character) then return end
                if not context then status("Attack unavailable"); self.nextAttack = os.clock() + 1; return end
                local reach = math.min(radius, context.reach)
                if #self:Targets(character, root, reach) == 0 then
                    self.nextAttack = os.clock() + .1; status("Waiting for nearby mobs"); return
                end
                local now = os.clock()
                if self.comboCharacter ~= character or not self.lastComboAt or now - self.lastComboAt > 1.1 then
                    self.combo = 0
                end
                local combo = (self.combo or 0) % 5 + 1
                local name = combo <= 3 and ("Punch" .. combo) or ("GroundPunch" .. combo)
                local animation = context.animations:FindFirstChild(name)
                if not animation then status("Attack unavailable"); self.nextAttack = now + 1; return end
                local swingId = http:GenerateGUID(true)
                self.combo, self.comboCharacter, self.lastComboAt = combo, character, now
                self.lastSwing = now
                self.nextAttack = now + math.max(.25, context.cooldown or .25)
                    + (combo == 5 and (context.finisherRecovery or 1.5) or 0)
                self.inFlight += 1
                local ticket = { remaining = 2, failed = false }
                local function finished()
                    ticket.remaining -= 1
                    if ticket.remaining == 0 then self.inFlight = math.max(0, self.inFlight - 1) end
                end
                -- Match the normal five-hit ground combo without playing local animation tracks.
                task.spawn(function()
                    local ok, err = pcall(function()
                        if not self:Active(token, character) then return end
                        self.sentSwings = (self.sentSwings or 0) + 1
                        send(context, { "swingsfx", "Melee", combo, "Ground", false, animation,
                            context.speed or 1.75, 1.5, root.CFrame }, swingId)
                    end)
                    if not ok then
                        ticket.failed = true
                        if self:Active(token, character) then self.lastError = tostring(err) end
                    end
                    finished()
                end)
                task.delay(context.hitDelay or .1, function()
                    local ok, err = pcall(function()
                        if ticket.failed or not self:Active(token, character) or humanoid.Health <= 0 or melee.Parent ~= character then return end
                        local targets = self:Targets(character, root, reach)
                        local parts, healthBefore = {}, {}
                        for _, target in ipairs(targets) do
                            table.insert(parts, target.part)
                            local targetHumanoid = target.model:FindFirstChildOfClass("Humanoid")
                            if targetHumanoid then healthBefore[targetHumanoid] = targetHumanoid.Health end
                        end
                        if #parts == 0 then return end
                        self.lastSwingId = swingId
                        self.sentBatches = (self.sentBatches or 0) + 1
                        send(context, { "damage", parts, "Melee", { combo, "Ground", "Melee" }, true, root.CFrame }, swingId)
                        -- Observe health asynchronously; confirmation never blocks the next hit.
                        task.delay(.12, function()
                            if not self:Active(token, character) then return end
                            local confirmed = 0
                            for targetHumanoid, health in pairs(healthBefore) do
                                if targetHumanoid.Health < health then confirmed += 1 end
                            end
                            self.confirmedHits = (self.confirmedHits or 0) + confirmed
                            status(confirmed > 0 and "Damage confirmed" or "Hit sent")
                        end)
                    end)
                    if not ok and self:Active(token, character) then self.lastError = tostring(err); status("Attack unavailable") end
                    finished()
                end)
            end)
            self.busy = false
            if not prepared and self:Active(token, character) then
                self.lastError = tostring(prepareError); self.nextAttack = os.clock() + 1; status("Attack unavailable")
            end
        end)
    end
    function aura:SetPaused(paused)
        paused = paused == true
        if self.paused == paused then return end
        self.paused = paused
        self.generation += 1
    end
    function aura:SetTarget(model)
        if self.dead or (self.target == model and self.enabled == (model ~= nil)) then return end
        self.target, self.enabled = model, model ~= nil
        self.generation += 1
        if self.heartbeat then self.heartbeat:Disconnect(); self.heartbeat = nil end
        if self.enabled then
            status("Waiting for target")
            self.heartbeat = run.Heartbeat:Connect(function() self:Step() end)
        else status("Disabled") end
    end
    function aura:Destroy()
        if self.dead then return end
        self.dead = true
        self.generation += 1
        if self.heartbeat then self.heartbeat:Disconnect(); self.heartbeat = nil end
    end
    return aura
end

local function createEntityNavigator(environment)
    environment = environment or {}
    local service = environment.PathfindingService or game:GetService("PathfindingService")
    local world = environment.Workspace or workspace
    local clock = environment.Clock or os.clock
    local nav = { generation = 0, waypointIndex = 1, nextRequestAt = 0 }
    function nav:ClearPath()
        if self.blocked then self.blocked:Disconnect(); self.blocked = nil end
        if self.path then self.path:Destroy(); self.path = nil end
        self.waypoints, self.goalPosition, self.bestDistance, self.progressAt = nil, nil, nil, nil
    end
    function nav:Reset()
        self.generation += 1
        self:ClearPath()
        if self.worker then pcall(task.cancel, self.worker); self.worker = nil end
        if self.computingPath then self.computingPath:Destroy(); self.computingPath = nil end
        self.pending, self.nextRequestAt, self.character, self.target = false, 0, nil, nil
    end
    function nav:Query(character, target)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignore = { character, target }
        local npcs = world:FindFirstChild("NPCs")
        local effects = world:FindFirstChild("Effects")
        if npcs then table.insert(ignore, npcs) end
        if effects then table.insert(ignore, effects) end
        params.FilterDescendantsInstances = ignore
        params.IgnoreWater = true
        params.RespectCanCollide = true
        return params
    end
    function nav:Request(character, root, humanoid, target, targetRoot)
        if self.dead or self.pending or clock() < self.nextRequestAt then return end
        self.pending, self.nextRequestAt = true, clock() + .75
        local generation = self.generation
        local finish = targetRoot.Position
        local start = root.Position
        local params = self:Query(character, target)
        self.worker = task.defer(function()
            local path
            local ok, err = pcall(function()
                path = service:CreatePath({
                    AgentRadius = 2, AgentHeight = math.max(5, humanoid.HipHeight + root.Size.Y + 1),
                    AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4,
                    Costs = { Water = math.huge },
                })
                self.computingPath = path
                -- Project elevated orbit/recovery positions onto the walkable surface.
                local ground = world:Raycast(start + Vector3.new(0, 2, 0), Vector3.new(0, -100, 0), params)
                local destination = world:Raycast(finish + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), params)
                local standing = humanoid.HipHeight + root.Size.Y * .5
                path:ComputeAsync(ground and ground.Position + Vector3.new(0, standing, 0) or start,
                    destination and destination.Position + Vector3.new(0, standing, 0) or finish)
            end)
            if self.dead or generation ~= self.generation or self.character ~= character or self.target ~= target then
                if path then path:Destroy() end
                return
            end
            self.computingPath, self.worker, self.pending = nil, nil, false
            if not ok or path.Status ~= Enum.PathStatus.Success then
                if path then path:Destroy() end
                self.status, self.lastError = "Waiting for a route", not ok and tostring(err) or nil
                self.nextRequestAt = clock() + 1
                return
            end
            self:ClearPath()
            self.path, self.waypoints, self.waypointIndex = path, path:GetWaypoints(), 1
            self.goalPosition, self.progressAt = finish, clock()
            self.routes = (self.routes or 0) + 1
            self.status = "Following path"
            self.blocked = path.Blocked:Connect(function(index)
                if index >= self.waypointIndex then
                    self:ClearPath()
                    self.nextRequestAt = 0
                end
            end)
        end)
    end
    function nav:Goal(character, root, humanoid, target)
        if self.dead then return nil, true end
        local targetRoot = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
        if not targetRoot then return nil, true end
        if self.character ~= character or self.target ~= target then
            self:Reset()
            self.character, self.target = character, target
        end
        local difference = targetRoot.Position - root.Position
        local clear = world:Raycast(root.Position, difference, self:Query(character, target)) == nil
        if difference.Magnitude <= 9 and clear then
            if self.path or self.pending then
                self:Reset()
                self.character, self.target = character, target
            end
            self.status = "In combat range"
            return nil, false
        end
        if not self.path or not self.goalPosition or (targetRoot.Position - self.goalPosition).Magnitude > 6 then
            self:Request(character, root, humanoid, target, targetRoot)
        end
        local points = self.waypoints
        if not points then return nil, true end
        local standing = humanoid.HipHeight + root.Size.Y * .5
        while points[self.waypointIndex] do
            local waypoint = points[self.waypointIndex]
            local goal = waypoint.Position + Vector3.new(0, standing, 0)
            if (goal - root.Position).Magnitude > 2 then
                local distance = (goal - root.Position).Magnitude
                if not self.bestDistance or distance < self.bestDistance - .2 then
                    self.bestDistance, self.progressAt = distance, clock()
                elseif clock() - self.progressAt > 1.5 then
                    self:ClearPath()
                    self.nextRequestAt = 0
                    return nil, true
                end
                if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
                return goal, true
            end
            self.waypointIndex += 1
            self.bestDistance, self.progressAt = nil, clock()
        end
        self:ClearPath()
        self.nextRequestAt = 0
        return nil, true
    end
    function nav:Destroy()
        if self.dead then return end
        self.dead = true
        self:Reset()
    end
    return nav
end

local function createEntityAutoBlock(environment)
    environment = environment or {}
    local player = environment.Player or game:GetService("Players").LocalPlayer
    local storage = environment.ReplicatedStorage or game:GetService("ReplicatedStorage")
    local clock = environment.Clock or os.clock
    local guard = { desired = false, owns = false, blocking = false, tracks = {}, attackIds = {}, nextSendAt = 0 }
    local function attackName(name)
        name = name:lower()
        if name:find("idle") or name:find("walk") or name:find("run") or name:find("block")
            or name:find("stun") or name:find("hurt") or name:find("react") then return false end
        return name:find("punch") or name:find("slash") or name:find("attack") or name:find("kick")
            or name:find("heavy") or name:find("smash") or name:find("swing") or name == "dash"
    end
    local combat = storage:FindFirstChild("CombatAnimations")
    if combat then
        for _, animation in ipairs(combat:GetDescendants()) do
            if animation:IsA("Animation") and attackName(animation.Name) then
                local id = animation.AnimationId:match("%d+")
                if id then guard.attackIds[id] = true end
            end
        end
    end
    function guard:Visual(character, enabled)
        if self.track and (not enabled or self.visualCharacter ~= character) then
            pcall(function() self.track:Stop(.08); self.track:Destroy() end)
            self.track, self.visualCharacter = nil, nil
        end
        if not enabled or self.track or environment.NoVisual then return end
        pcall(function()
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
            local tool = character and character:FindFirstChild("Melee")
            local main = tool and tool:FindFirstChild("Main")
            local util = storage:FindFirstChild("Util")
            local melee = util and util:FindFirstChild("Melee")
            local animation = (main and main:FindFirstChild("Block")) or (melee and melee:FindFirstChild("Block"))
                or (combat and combat:FindFirstChild("Melee") and combat.Melee:FindFirstChild("Block"))
            if animator and animation then
                self.track = animator:LoadAnimation(animation)
                self.visualCharacter = character
                self.track.Priority = Enum.AnimationPriority.Action3
                self.track.Looped = true
                self.track:Play(.08)
            end
        end)
    end
    local function invoke(enabled)
        if environment.Invoke then return environment.Invoke(enabled) end
        local events = storage:FindFirstChild("Events")
        local remote = events and events:FindFirstChild("Block")
        assert(remote and remote:IsA("RemoteFunction"), "GPO Block remote unavailable")
        if enabled then return remote:InvokeServer(true, "Melee", false) end
        return remote:InvokeServer(false, "Melee")
    end
    function guard:Pump()
        if self.busy then return end
        local waitTime = self.nextSendAt - clock()
        if waitTime > 0 then
            if self.owns and (self.dead or not self.desired) and not self.releaseTimer then
                self.releaseTimer = task.delay(waitTime + .02, function()
                    self.releaseTimer = nil
                    self:Pump()
                end)
            end
            return
        end
        local desired = not self.dead and self.desired
        local character = player.Character
        if desired then
            if self.blocking and self.owns and self.meter and self.meter.Parent then return end
            -- Leave a manually held block under the player's control.
            if not self.owns and character and character:FindFirstChild("Blocking") then return end
        elseif not self.owns then return end
        self.busy = true
        if desired then self.owns = true end
        task.spawn(function()
            local ok, result = pcall(invoke, desired)
            if desired then
                local value = character and character:FindFirstChild("Blocking")
                if typeof(result) == "Instance" and result.Parent then value = result end
                self.blocking, self.meter = ok and value ~= nil, value
                self.nextSendAt = clock() + (self.blocking and .15 or .5)
                if self.blocking then self.confirmedBlocks = (self.confirmedBlocks or 0) + 1 end
                if not ok then self.lastError = tostring(result) end
                self:Visual(character, self.blocking and not self.dead and self.desired)
                if not self.blocking then self.desired = false end
            else
                self:Visual(character, false)
                if ok then
                    self.owns, self.blocking, self.meter, self.releaseRetries = false, false, nil, 0
                    self.releases = (self.releases or 0) + 1
                else
                    self.lastError = tostring(result)
                    self.releaseRetries = (self.releaseRetries or 0) + 1
                end
                self.nextSendAt = clock() + .1
            end
            self.busy = false
            if self.owns and (self.dead or not self.desired) then
                task.delay(math.max(.02, self.nextSendAt - clock() + .02), function()
                    if (self.releaseRetries or 0) < 3 then self:Pump() end
                end)
            end
        end)
    end
    function guard:SetWanted(enabled)
        self.desired = enabled == true and not self.dead
        self:Pump()
    end
    function guard:SetTarget(model)
        if self.target == model then return end
        self:SetWanted(false)
        if self.animationPlayed then self.animationPlayed:Disconnect(); self.animationPlayed = nil end
        self.target, self.blockUntil, self.nextPredictionAt = model, 0, 0
        table.clear(self.tracks)
        local humanoid = model and model:FindFirstChildOfClass("Humanoid")
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        if not animator then return end
        local function observe(track)
            local animation = track.Animation
            local id = animation and animation.AnimationId:match("%d+")
            if (id and self.attackIds[id]) or attackName(track.Name)
                or (animation and attackName(animation.Name)) then
                local duration = track.Length > 0 and track.Length / math.max(.1, math.abs(track.Speed)) or 1
                self.tracks[track] = clock() + math.clamp(duration + .5, .3, 8)
            end
        end
        self.animationPlayed = animator.AnimationPlayed:Connect(observe)
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do observe(track) end
    end
    function guard:Threat(character, root, attack)
        local model = self.target
        local humanoid = model and model:FindFirstChildOfClass("Humanoid")
        local part = model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
        if not model or not model.Parent or not humanoid or humanoid.Health <= 0 or not part then return false end
        local now = clock()
        local distance = (part.Position - root.Position).Magnitude
        if distance > 12 then return false end
        local stunned = humanoid:GetAttribute("isRagdolled") == true
            or humanoid:GetState() == Enum.HumanoidStateType.Physics
        for _, name in ipairs({ "Stun", "HitStun", "Dizzed", "frozen", "PB" }) do
            local value = model:FindFirstChild(name)
            if value and (not value:IsA("BoolValue") or value.Value) then stunned = true end
        end
        if attack.combo == 5 and (attack.nextAttack or 0) - now > .2 then return true end
        if stunned then return false end
        local playing = false
        for track, deadline in pairs(self.tracks) do
            if track.IsPlaying and now <= deadline then playing = true
            else self.tracks[track] = nil; self.blockUntil = math.max(self.blockUntil, now + .2) end
        end
        if playing or now < self.blockUntil then return true end
        for _, name in ipairs({ "Attacking", "IsAttacking", "Swinging", "UsingSkill", "usingSkill" }) do
            if model:GetAttribute(name) == true then return true end
        end
        local info = model:FindFirstChild("Info")
        local hostile = info and info:FindFirstChild("Hostile")
        local difference = root.Position - part.Position
        local facing = difference.Magnitude > .01 and part.CFrame.LookVector:Dot(difference.Unit) or 1
        if hostile and hostile:IsA("BoolValue") and hostile.Value and distance <= 8 and facing > .25
            and now >= self.nextPredictionAt then
            self.blockUntil, self.nextPredictionAt = now + .4, now + 1
            return true
        end
        return false
    end
    function guard:Update(character, root, attack, ready)
        local wanted = ready and self:Threat(character, root, attack)
        if self.meter and self.meter.Parent and self.meter:IsA("ValueBase") and self.meter.Value <= 0 then
            wanted = false
            self.brokenUntil = clock() + 1
        end
        if clock() < (self.brokenUntil or 0) then wanted = false end
        self:SetWanted(wanted)
        return self.desired or self.owns or self.busy
            or (character and character:FindFirstChild("Blocking") ~= nil)
    end
    function guard:Destroy()
        if self.dead then return end
        self:SetTarget(nil)
        self.dead = true
        self.desired = false
        self:Visual(nil, false)
        self:Pump()
    end
    return guard
end

local function createEntityFarm(options, roster, autoEquip, attack, environment)
    environment = environment or {}
    local player = environment.Player or game:GetService("Players").LocalPlayer
    local players = game:GetService("Players")
    local run = environment.RunService or game:GetService("RunService")
    local world = environment.Workspace or workspace
    local overrides = createOverrides()
    local farm = { dead = false, running = false, connections = {}, angle = 0, nextTargetAt = 0 }
    local clock = environment.Clock or os.clock
    local navigator = environment.Navigator or createEntityNavigator(environment)
    farm.Navigator = navigator
    local autoBlock = environment.AutoBlock or createEntityAutoBlock(environment)
    farm.AutoBlock = autoBlock

    function farm:Character()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if character and humanoid and humanoid.Health > 0 and root and root.Parent and not root.Anchored then
            return character, root, humanoid
        end
    end
    function farm:Valid(model)
        if not model or not model.Parent or model == player.Character
            or players:GetPlayerFromCharacter(model) then return false end
        if roster.root and not model:IsDescendantOf(roster.root) then return false end
        local selected = options.Mob.Value
        if type(selected) ~= "string" or selected == "" or model.Name:lower() ~= selected:lower() then return false end
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        local root = roster.GetRoot(model)
        return humanoid and humanoid.Health > 0 and humanoid.MaxHealth > 0 and humanoid.MaxHealth < math.huge
            and root and root:IsA("BasePart") and root.Parent
            and not model:FindFirstChildOfClass("ForceField")
    end
    function farm:Choose(root)
        local nearest, distance
        for _, actor in ipairs(roster:GetPlayers()) do
            local model = actor.Character
            if self:Valid(model) then
                local range = (roster.GetRoot(model).Position - root.Position).Magnitude
                if not distance or range < distance then nearest, distance = model, range end
            end
        end
        return nearest
    end
    function farm:SetTarget(model)
        if self.target == model then return end
        self.target = model
        autoBlock:SetTarget(model)
        navigator:Reset()
        self.recovering, self.orbitFollowing = false, false
        self.recoverUntil, self.nextRecoveryAttempt = nil, nil
        attack:SetTarget(model)
        attack:SetPaused(false)
    end
    function farm:Goal(part, dt)
        local spacing = math.clamp(options.Offset.Value, 2, 5)
        local position = options.Position.Value
        if position == "Orbit" and self.orbitFollowing and not self.recovering and not self.blocking then
            self.angle = (self.angle + math.rad(options.OrbitSpeed.Value) * math.min(dt or 0, .1)) % (math.pi * 2)
        end
        local offset
        if position == "Above" then offset = Vector3.new(0, spacing, 0)
        elseif position == "Orbit" then
            local height = math.min(1, spacing * .25)
            local radius = math.sqrt(spacing * spacing - height * height)
            offset = Vector3.new(math.cos(self.angle) * radius, height, math.sin(self.angle) * radius)
        else
            local localOffset = position == "Front" and Vector3.new(0, 0, -spacing)
                or position == "Left" and Vector3.new(-spacing, 0, 0)
                or position == "Right" and Vector3.new(spacing, 0, 0)
                or Vector3.new(0, 0, spacing)
            local forward = Vector3.new(part.CFrame.LookVector.X, 0, part.CFrame.LookVector.Z)
            if forward.Magnitude < .01 then forward = Vector3.new(0, 0, -1) end
            offset = CFrame.lookAt(Vector3.zero, forward.Unit):VectorToWorldSpace(localOffset)
        end
        local goal = part.Position + offset
        local direction = (part.Position - goal).Unit
        local up = math.abs(direction:Dot(Vector3.yAxis)) > .98 and part.CFrame.LookVector or Vector3.yAxis
        return goal, CFrame.lookAt(goal, part.Position, up)
    end
    function farm:ReleaseMovement()
        autoBlock:SetWanted(false)
        navigator:Reset()
        if self.descendantAdded then self.descendantAdded:Disconnect(); self.descendantAdded = nil end
        local root, humanoid = self.moveRoot, self.moveHumanoid
        -- Leave underground positioning in open space before restoring collisions.
        if root and root.Parent and humanoid and humanoid.Health > 0 and self.exitPosition
            and root.Position.Y < self.exitPosition.Y - 4 then
            root.CFrame = CFrame.new(self.exitPosition) * root.CFrame.Rotation
        end
        if root and root.Parent then
            if humanoid and humanoid.Health > 0 then
                local facing = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
                if facing.Magnitude < .05 and self.originalFacing then
                    facing = Vector3.new(self.originalFacing.X, 0, self.originalFacing.Z)
                end
                if facing.Magnitude < .05 then facing = Vector3.new(0, 0, -1) end
                root.CFrame = CFrame.lookAt(root.Position, root.Position + facing.Unit)
            end
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        overrides:Reset("EntityMovement")
        self.moveCharacter, self.moveRoot, self.moveHumanoid, self.exitPosition, self.originalFacing = nil, nil, nil, nil, nil
        self.bodyParts, self.poseJoints, self.orbitFollowing = nil, nil, false
    end
    function farm:BindMovement(character, root, humanoid)
        if self.moveCharacter == character and self.moveRoot == root then return end
        self:ReleaseMovement()
        self.moveCharacter, self.moveRoot, self.moveHumanoid = character, root, humanoid
        self.originalFacing = root.CFrame.LookVector
        self.bodyParts, self.poseJoints = {}, {}
        local function noclip(object)
            if object:IsA("BasePart") then
                self.bodyParts[object] = true
                overrides:Set("EntityMovement", object, "CanCollide", false)
            elseif object:IsA("Motor6D") and object.Part0 and object.Part1 then
                table.insert(self.poseJoints, { motor = object, part0 = object.Part0, part1 = object.Part1 })
            end
        end
        self.descendantAdded = character.DescendantAdded:Connect(noclip)
        for _, object in ipairs(character:GetDescendants()) do noclip(object) end
        local known = {}
        for _, joint in ipairs(self.poseJoints) do known[joint.motor] = true end
        local constraints = character:FindFirstChild("RagdollConstraints")
        if constraints then
            for _, constraint in ipairs(constraints:GetChildren()) do
                local reference = constraint:FindFirstChild("RigidJoint")
                local motor = reference and reference:IsA("ObjectValue") and reference.Value
                local attachment = motor and (constraint:IsA("BallSocketConstraint") or constraint:IsA("HingeConstraint"))
                    and constraint.Attachment1
                local limb = attachment and attachment.Parent
                if motor and motor:IsA("Motor6D") and motor.Part0 and limb and limb:IsA("BasePart")
                    and not known[motor] then
                    table.insert(self.poseJoints, { motor = motor, part0 = motor.Part0, part1 = limb })
                    known[motor] = true
                end
            end
        end
        overrides:Set("EntityMovement", humanoid, "AutoRotate", false)

    end
    function farm:InRecovery(character, humanoid)
        local now = clock()
        local forced = humanoid:GetAttribute("forcedRagdoll")
        local stunned = forced ~= nil and forced ~= false
        for _, name in ipairs({ "Stun", "HitStun", "Dizzed", "frozen", "PB" }) do
            local flag = character:FindFirstChild(name)
            if flag and (not flag:IsA("BoolValue") or flag.Value) then stunned = true end
        end
        stunned = stunned or character:GetAttribute("Stunned") == true or character:GetAttribute("Dazed") == true
        local state = humanoid:GetState()
        local knocked = state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.Ragdoll
            or state == Enum.HumanoidStateType.FallingDown or humanoid.PlatformStand
            or humanoid:GetAttribute("isRagdolled") == true
        if stunned then
            self.recoverUntil = now + .25
        elseif knocked and now >= (self.nextRecoveryAttempt or 0) then
            -- Let the game's ragdoll handler reconnect its own joints when the stun clears.
            humanoid.PlatformStand = false
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            self.nextRecoveryAttempt = now + .2
            self.recoverUntil = now + .25
        end
        return stunned or knocked or now < (self.recoverUntil or 0)
    end
    function farm:ApplyPose(character, root, pose, recovering)
        local transform = pose * root.CFrame:Inverse()
        -- Carry disconnected ragdoll assemblies along with the root.
        if recovering then
            character:PivotTo(transform * character:GetPivot())
        else root.CFrame = pose end
        if recovering then
            local pending = {}
            for _, joint in ipairs(self.poseJoints or {}) do table.insert(pending, joint) end
            local posed = { [root] = true }
            for _ = 1, #pending do
                local progress = false
                for index = #pending, 1, -1 do
                    local joint = pending[index]
                    if joint.motor.Parent and joint.part0:IsDescendantOf(character) and joint.part1:IsDescendantOf(character)
                        and posed[joint.part0] then
                        joint.part1.CFrame = joint.part0.CFrame * joint.motor.C0 * joint.motor.C1:Inverse()
                        posed[joint.part1] = true
                        table.remove(pending, index)
                        progress = true
                    end
                end
                if not progress then break end
            end
        end
        for part in pairs(self.bodyParts or {}) do
            if part:IsDescendantOf(character) then
                part.AssemblyLinearVelocity = Vector3.zero
                part.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
    function farm:Step(dt)
        if self.dead or not self.running then return end
        if options.Weapon.Value ~= "Melee" then
            self:Stop()
            if environment.Notify then environment.Notify("Autofarm currently supports Melee. More weapons are coming.") end
            return
        end
        if environment.MovementBlocked and environment.MovementBlocked() then self:Stop(); return end
        local character, root, humanoid = self:Character()
        if not character then
            self:SetTarget(nil)
            self:ReleaseMovement()
            return
        end
        if self.target and not self:Valid(self.target) then
            self:SetTarget(nil)
            self.nextTargetAt = clock() + options.SwitchDelay.Value
        end
        if not self.target and clock() >= self.nextTargetAt then
            self:SetTarget(self:Choose(root))
            if not self.target then self.nextTargetAt = clock() + .2 end
        end
        if not self.target then
            self:ReleaseMovement()
            return
        end
        local part = roster.GetRoot(self.target)
        self:BindMovement(character, root, humanoid)
        local recovering = self:InRecovery(character, humanoid)
        if recovering and not self.recovering then
            self.recoveries = (self.recoveries or 0) + 1
            navigator:Reset()
        end
        self.recovering = recovering
        local waypoint, navigating
        if not recovering then waypoint, navigating = navigator:Goal(character, root, humanoid, self.target) end
        if navigating then self.orbitFollowing = false end
        self.blocking = autoBlock:Update(character, root, attack, not recovering and not navigating)
        attack:SetPaused(recovering or navigating or self.blocking)
        local goal, rotation = self:Goal(part, dt)
        if navigating then goal = waypoint or root.Position end
        -- Keep the chosen farming position; recovery does not add evasive movement.
        self.updatedFrames = (self.updatedFrames or 0) + 1
        local delta = goal - root.Position
        local step = math.min(delta.Magnitude, options.Speed.Value * math.clamp(dt or 0, 0, .1))
        local following = options.Position.Value == "Orbit" and self.orbitFollowing and not recovering and not navigating
        local position = following and goal or delta.Magnitude > .001 and root.Position + delta.Unit * step or goal
        local direction = part.Position - position
        local pose
        if recovering then
            local forward = Vector3.new(part.CFrame.LookVector.X, 0, part.CFrame.LookVector.Z)
            if forward.Magnitude < .01 then forward = Vector3.new(0, 0, -1) end
            pose = CFrame.lookAt(position, position + forward.Unit)
        elseif direction.Magnitude > .001 then
            local up = math.abs(direction.Unit:Dot(Vector3.yAxis)) > .98 and part.CFrame.LookVector or Vector3.yAxis
            pose = CFrame.lookAt(position, part.Position, up)
        else pose = CFrame.new(position) * rotation.Rotation end
        self:ApplyPose(character, root, pose, recovering)
        if not recovering and not navigating and (root.Position - goal).Magnitude <= .75 then
            self.orbitFollowing = options.Position.Value == "Orbit"
        end
        attack:SetPaused(recovering or navigating or self.blocking)
        humanoid:Move(Vector3.zero, false)
    end
    function farm:Stop()
        if self.heartbeat then self.heartbeat:Disconnect(); self.heartbeat = nil end
        self.running = false
        options.Running:SetValue(false, nil, true)
        self:SetTarget(nil)
        self:ReleaseMovement()
        if not self.dead then autoEquip:Sync() end
    end
    function farm:Start()
        if self.dead or self.running then return false end
        if type(options.Mob.Value) ~= "string" or options.Mob.Value == "" then
            options.Running:SetValue(false, nil, true)
            if environment.Notify then environment.Notify("Select a target mob first.") end
            return false
        end
        if options.Weapon.Value ~= "Melee" then
            options.Running:SetValue(false, nil, true)
            if environment.Notify then environment.Notify("Select Melee. More farming weapons will be added later.") end
            return false
        end
        if environment.BeforeStart then environment.BeforeStart() end
        self.running = true
        options.Running:SetValue(true, nil, true)
        self.nextTargetAt, self.angle = 0, 0
        autoEquip:Sync()
        self.heartbeat = (run.PostSimulation or run.Heartbeat):Connect(function(dt)
            local ok, err = pcall(function() self:Step(dt) end)
            if not ok then
                self:Stop()
                warn("[Aetheris GPO] Entity Farm: " .. tostring(err))
                if environment.Notify then environment.Notify("Autofarm stopped after a movement error.") end
            end
        end)
        self:Step(0)
        return true
    end
    table.insert(farm.connections, player.CharacterRemoving:Connect(function()
        farm:SetTarget(nil)
        farm:ReleaseMovement()
    end))
    options.Mob:OnChanged(function()
        farm:SetTarget(nil)
        farm.nextTargetAt = 0
        if farm.running then farm:Step(0) end
    end)
    local weaponChanged = options.Weapon.opts.Callback
    options.Weapon:OnChanged(function(value)
        if weaponChanged then weaponChanged(value) end
        if farm.running and value ~= "Melee" then farm:Stop() end
    end)
    options.Running:OnChanged(function(enabled)
        if enabled then farm:Start() else farm:Stop() end
    end)
    function farm:Destroy()
        if self.dead then return end
        self.dead = true
        self:Stop()
        for _, connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        autoBlock:Destroy()
        navigator:Destroy()
        overrides:Destroy()
    end
    return farm
end

local function createEntityFarmCatalog(dropdown, environment)
    environment = environment or {}
    local Players = game:GetService("Players")
    local Http = game:GetService("HttpService")
    local Replicated = game:GetService("ReplicatedStorage")
    local catalog = { names = {}, roots = {}, connections = {}, dead = false, initializing = true }
    local cachePath = "Aetheris/GPOEntityCatalog.json"
    -- Known combat NPCs across seas, raids and events. Runtime discovery extends this list.
    -- Reference catalogs: https://www.gpo.gg/bosses and https://bloxdex.gg/games/grand-piece-online/wiki/bosses
    local seeds = environment.SeedNames or {
        "Ashen", "Axe Hand Logan", "Ba'al", "Banana Chocolate Homie", "Bandit", "Bandit Boss",
        "Basilisk", "Bellom", "Big Mama", "Blo The Bunny", "Blugori", "Borj", "Bruno",
        "Captain Zhen", "Castle Guard", "Chore Boy", "Civilians", "Clown Pirate", "Corrupt Marine",
        "Crab King Cho", "Crab Minion", "Crazy Wolf", "Cupid Queen", "Cupid Queen Guards",
        "Dark Smiley Homie", "Demon Jester", "Desert Bandit", "Donmingo", "Donmingo Family",
        "Dragon Emperor", "Elo The Bunny", "Fishman Karate User", "Flame Admiral Zeke",
        "Flying Santa", "Ghost Princess", "Gingerbread Man", "Gladiator", "Gorilla King",
        "Gravito", "Gravito's Guards", "Gravito's Undermen", "Hawk Eye", "Head Guardian",
        "Impel Down Elite High Guard", "Impel Guard", "Juice Empress", "Juzo the Diamondback",
        "Kelvin, The Nutcracker", "Kingdom Guard", "Kraken", "Krampus, The Ravager", "Krieg Pirate",
        "Law", "Leo", "Love Empress", "Lucid", "Lucid's Lad", "Lucid's Righthand", "Lucy",
        "Malcolm", "Malcolm's Undermen", "Manticore", "Marine Fort Bouncer", "Marine Fort Gunner",
        "Marine Fort Kiribachi User", "Marine Fort Sniper", "Marine Fort Swordman", "Megalodon",
        "Mini Bunny", "Mochi Emperor", "Monkey", "Moria, The Shadow King", "Musashi", "Neptune",
        "Pharaoh Akshan", "Pica", "Radiant Admiral", "Red Apple Homie", "Resurrected Ba'al",
        "Roger", "Ryu", "Ryuma", "Santa", "Santa's Elf", "Santa's Sleigh", "Saw Shark",
        "Saw Shark Pirate", "Scientist", "Scorpion", "Sea Serpent", "Shark", "Shell's Bandit",
        "Skeleton Pirate", "Sky District Bandit", "Sky Guardian", "Soul King", "Sphinx",
        "Strawberry Cake Homie", "Supreme Giftbox, Rocky", "Thanos", "Thunder God",
        "Transylvania Zombie", "True Demon Ba'al", "Wandering Soul", "Worshipper NPCs", "Yeti",
        "Zombie", "Zombie Knight", "Zou Inhabitant",
    }
    local function clean(value)
        if type(value) ~= "string" then return nil end
        local name = value:gsub("<[^>]->", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
        if name == "" or #name > 100 or name:find("%c") then return nil end
        return name
    end
    function catalog:GetNames()
        local result = {}
        for _, name in pairs(self.names) do table.insert(result, name) end
        table.sort(result, function(a, b) return a:lower() < b:lower() end)
        return result
    end
    local function save()
        if environment.MemoryOnly or not catalog.dirty or type(writefile) ~= "function" then return end
        local ok = pcall(function()
            if type(makefolder) == "function" and not (type(isfolder) == "function" and isfolder("Aetheris")) then
                pcall(makefolder, "Aetheris")
            end
            writefile(cachePath, Http:JSONEncode({ version = 1, names = catalog:GetNames() }))
        end)
        if ok then catalog.dirty = false end
    end
    function catalog:Flush()
        if self.dead then return end
        self.pending = false
        -- SetItems receives the complete catalog, never just the living NPCs.
        dropdown:SetItems(self:GetNames(), dropdown.Value, true)
        if self.dirty and not self.savePending then
            self.savePending = true
            task.delay(1, function()
                self.savePending = false
                if not self.dead then save() end
            end)
        end
    end
    function catalog:AddName(value)
        local name = clean(value)
        if self.dead or not name then return false end
        local key = name:lower()
        if self.names[key] then return false end
        self.names[key] = name
        self.dirty = true
        if not self.initializing and not self.pending then
            self.pending = true
            task.delay(.15, function() if not self.dead then self:Flush() end end)
        end
        return true
    end
    function catalog:Observe(model)
        if self.dead or not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then return end
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.MaxHealth <= 0 or humanoid.MaxHealth == math.huge then return end
        local info = model:FindFirstChild("Info")
        local hostile = info and info:FindFirstChild("Hostile")
        local respawn = info and info:FindFirstChild("RespawnTime")
        local boss = model:FindFirstChild("Boss")
        local name = clean(model.Name)
        local known = name and self.names[name:lower()] ~= nil
        local fightable = (hostile and hostile:IsA("BoolValue") and hostile.Value)
            or (respawn and respawn:IsA("NumberValue") and respawn.Value >= 0)
            or (boss and boss:IsA("BoolValue") and boss.Value)
            or model:GetAttribute("Hostile") == true or known
        -- Health is deliberately not tested: dead mobs remain valid catalog entries.
        if fightable then self:AddName(name) end
    end
    local function unbind(root)
        local state = catalog.roots[root]
        if not state then return end
        catalog.roots[root] = nil
        for _, connection in ipairs(state.connections) do connection:Disconnect() end
        for _, connections in pairs(state.watched) do
            for _, connection in ipairs(connections) do connection:Disconnect() end
        end
    end
    local function bind(root, parent)
        if catalog.dead or catalog.roots[root] then return end
        local state = { connections = {}, watched = {} }
        catalog.roots[root] = state
        local function inspect(object)
            if catalog.dead or catalog.roots[root] ~= state then return end
            local model = object
            while model and model ~= root do
                if model:IsA("Model") then catalog:Observe(model) end
                model = model.Parent
            end
        end
        local function added(object)
            inspect(object)
            if state.watched[object] then return end
            local connections = {}
            if object:IsA("Model") then
                table.insert(connections, object:GetPropertyChangedSignal("Name"):Connect(function() inspect(object) end))
                table.insert(connections, object:GetAttributeChangedSignal("Hostile"):Connect(function() inspect(object) end))
            elseif object:IsA("Humanoid") then
                table.insert(connections, object:GetPropertyChangedSignal("MaxHealth"):Connect(function() inspect(object) end))
            elseif (object.Name == "Hostile" and object:IsA("BoolValue"))
                or (object.Name == "Boss" and object:IsA("BoolValue"))
                or (object.Name == "RespawnTime" and object:IsA("NumberValue")) then
                table.insert(connections, object.Changed:Connect(function() inspect(object) end))
            end
            if #connections > 0 then state.watched[object] = connections end
        end
        table.insert(state.connections, root.DescendantAdded:Connect(added))
        table.insert(state.connections, root.DescendantRemoving:Connect(function(object)
            local connections = state.watched[object]
            if connections then
                for _, connection in ipairs(connections) do connection:Disconnect() end
                state.watched[object] = nil
            end
            -- Removing a model never removes its name or changes the selected target.
        end))
        table.insert(state.connections, root.AncestryChanged:Connect(function()
            if root.Parent ~= parent then unbind(root) end
        end))
        for _, object in ipairs(root:GetDescendants()) do added(object) end
    end
    for _, name in ipairs(seeds) do catalog:AddName(name) end
    if not environment.MemoryOnly and type(readfile) == "function" then
        local ok, data = pcall(function() return Http:JSONDecode(readfile(cachePath)) end)
        if ok and type(data) == "table" and data.version == 1 and type(data.names) == "table" then
            for _, name in ipairs(data.names) do catalog:AddName(name) end
        end
    end
    local sources = environment.Sources or {
        { Parent = workspace, Name = "NPCs" },
        { Parent = Replicated, Name = "NPCCache" },
        { Parent = Replicated, Name = "DeadNPCs" },
    }
    for _, source in ipairs(sources) do
        table.insert(catalog.connections, source.Parent.ChildAdded:Connect(function(object)
            if object.Name == source.Name then bind(object, source.Parent) end
        end))
        local root = source.Parent:FindFirstChild(source.Name)
        if root then bind(root, source.Parent) end
    end
    function catalog:Destroy()
        if self.dead then return end
        save()
        self.dead = true
        for _, connection in ipairs(self.connections) do connection:Disconnect() end
        table.clear(self.connections)
        local roots = {}
        for root in pairs(self.roots) do table.insert(roots, root) end
        for _, root in ipairs(roots) do unbind(root) end
    end
    catalog.initializing = false
    catalog:Flush()
    return catalog
end

local function createEntityRoster()
    local roster={records={},connections={},rootConnections={},dead=false}
    local removed={listeners={}}
    function removed:Connect(callback)
        local connection={Connected=true}
        self.listeners[connection]=callback
        local signal=self
        function connection:Disconnect()
            if not self.Connected then return end
            self.Connected=false;signal.listeners[self]=nil
        end
        return connection
    end
    function removed:Fire(actor)
        for connection,callback in pairs(self.listeners) do
            if connection.Connected then callback(actor) end
        end
    end
    function removed:Destroy()
        local pending={}
        for connection in pairs(self.listeners) do table.insert(pending,connection) end
        for _,connection in ipairs(pending) do connection:Disconnect() end
    end
    roster.PlayerRemoving=removed
    local function rootPart(model)
        return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
    end
    roster.GetRoot=rootPart
    local function remove(model)
        local actor=roster.records[model]
        if actor then roster.records[model]=nil;removed:Fire(actor) end
    end
    local function track(model)
        if roster.dead or not roster.root or not model:IsA("Model") or not model:IsDescendantOf(roster.root) then return end
        if players:GetPlayerFromCharacter(model) then return end
        local humanoid=model:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end
        local actor=roster.records[model]
        if not actor then actor={Character=model};roster.records[model]=actor end
        actor.Name=model.Name
        actor.DisplayName=humanoid.DisplayName~="" and humanoid.DisplayName or model.Name
    end
    function roster:GetPlayers()
        local result={}
        for model,actor in pairs(self.records) do
            if not self.root or not model:IsDescendantOf(self.root) or players:GetPlayerFromCharacter(model) then
                remove(model)
            else
                local humanoid=model:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    actor.Name=model.Name
                    actor.DisplayName=humanoid.DisplayName~="" and humanoid.DisplayName or model.Name
                    table.insert(result,actor)
                else remove(model) end
            end
        end
        return result
    end
    function roster:Bind(root)
        for _,connection in ipairs(self.rootConnections) do connection:Disconnect() end
        table.clear(self.rootConnections)
        local models={}
        for model in pairs(self.records) do table.insert(models,model) end
        for _,model in ipairs(models) do remove(model) end
        self.root=root
        if not root then return end
        local function added(object)
            local model=object
            while model and model~=root do
                if model:IsA("Model") then track(model) end
                model=model.Parent
            end
        end
        table.insert(self.rootConnections,root.DescendantAdded:Connect(added))
        table.insert(self.rootConnections,root.DescendantRemoving:Connect(function(object)
            if self.records[object] then remove(object)
            elseif object:IsA("Humanoid") and self.records[object.Parent] then remove(object.Parent) end
        end))
        for _,object in ipairs(root:GetDescendants()) do
            if object:IsA("Humanoid") and object.Parent:IsA("Model") then track(object.Parent) end
        end
    end
    function roster:Weapon(model)
        if not model then return "Unarmed" end
        local tool=model:FindFirstChildOfClass("Tool")
        if tool then return tool.Name end
        local name=model:GetAttribute("Weapon")
        if type(name)=="string" and name~="" then return name end
        local value=model:FindFirstChild("Weapon")
        if value and value:IsA("StringValue") and value.Value~="" then return value.Value end
        if value and value:IsA("ObjectValue") and value.Value then return value.Value.Name end
        return "Unarmed"
    end
    function roster:CreatePreviewModel()
        local selected,score
        local localRoot=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        for _,actor in ipairs(self:GetPlayers()) do
            local model=actor.Character
            local humanoid=model:FindFirstChildOfClass("Humanoid")
            local root=rootPart(model)
            if root and model:FindFirstChild("Head") and humanoid and humanoid.Health>0 then
                local distance=localRoot and (localRoot.Position-root.Position).Magnitude or 0
                local value=(model.Name:lower():find("bandit") and -100000 or 0)+distance
                if not score or value<score then selected=model;score=value end
            end
        end
        if selected then
            local archivable=selected.Archivable
            selected.Archivable=true
            local ok,clone=pcall(selected.Clone,selected)
            selected.Archivable=archivable
            if ok and clone then
                if not clone:FindFirstChild("HumanoidRootPart") then
                    local root=rootPart(clone)
                    if root then root.Name="HumanoidRootPart" end
                end
                self.previewSource=selected
                return clone
            end
        end
        self.previewSource=nil
        local description=Instance.new("HumanoidDescription")
        local ok,model=pcall(players.CreateHumanoidModelFromDescriptionAsync,players,description,Enum.HumanoidRigType.R6)
        description:Destroy()
        if not ok then error(model) end
        model.Name="NPC"
        return model
    end
    function roster:Destroy()
        if self.dead then return end
        self.dead=true
        for _,connection in ipairs(self.connections) do connection:Disconnect() end
        for _,connection in ipairs(self.rootConnections) do connection:Disconnect() end
        table.clear(self.connections);table.clear(self.rootConnections);table.clear(self.records)
        self.previewSource=nil;removed:Destroy()
    end
    table.insert(roster.connections,workspace.ChildAdded:Connect(function(object)
        if object.Name=="NPCs" then roster:Bind(object) end
    end))
    table.insert(roster.connections,workspace.ChildRemoved:Connect(function(object)
        if object==roster.root then roster:Bind(workspace:FindFirstChild("NPCs")) end
    end))
    roster:Bind(workspace:FindFirstChild("NPCs"))
    return roster
end

local function createESPPreview(window,page,options,environment)
    environment=environment or {}
    local preview={dead=false,events={},generation=0,yaw=-.24,targetYaw=-.24,
        pitch=0,targetPitch=0,zoom=1,targetZoom=1,distance=24,offscreen=false}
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
    local panel=make("CanvasGroup",nil,{Name=environment.PanelName or "ESPPreview",BackgroundColor3=Color3.fromRGB(4,4,4),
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
    local title=text(header,"Title",environment.Title or "ESP Preview",16)
    title.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.SemiBold)
    title.TextXAlignment=Enum.TextXAlignment.Left;title.Position=U(56,12);title.Size=UDim2.new(1,-104,0,22)
    local subtitle=text(header,"Subtitle",environment.Subtitle or "Your avatar  ?  R6",10,Color3.fromRGB(130,130,130))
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
    local status=text(stage,"Status",environment.EntityPreview and "Loading NPC preview." or "Loading your avatar.",12,Color3.fromRGB(165,165,165))
    status.Position=UDim2.fromScale(0,.46);status.Size=UDim2.new(1,0,0,34);status.ZIndex=9
    local footer=make("Frame",panel,{Name="Footer",BackgroundTransparency=1,
        Position=UDim2.new(0,14,1,-43),Size=UDim2.new(1,-28,0,30)})
    local hint=text(footer,"Hint","Drag to rotate  ?  Scroll to zoom",10,Color3.fromRGB(118,118,118))
    hint.Position=U(0,0);hint.Size=UDim2.new(1,0,0,15)
    local stateLabel=text(footer,"State","",10,Color3.fromRGB(152,152,152))
    stateLabel.Position=U(0,16);stateLabel.Size=UDim2.new(1,0,0,14)
    preview.StateLabel=stateLabel
    local playerRemoving=Instance.new("BindableEvent")
    local actor={Name=environment.EntityPreview and "NPC" or me.Name,DisplayName=environment.EntityPreview and "NPC" or me.DisplayName}
    local observer={}
    local observerRoot={Position=Vector3.zero}
    observer.Character={FindFirstChild=function(_,name) return name=="HumanoidRootPart" and observerRoot or nil end}
    local roster={PlayerRemoving=playerRemoving.Event,GetPlayers=function() return {actor} end}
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
        GetWeaponName=function()
            if environment.GetWeaponName then return environment.GetWeaponName() end
            local character=me.Character
            local tool=character and character:FindFirstChildOfClass("Tool")
            return tool and tool.Name or "Unarmed"
        end,
        Workspace={CurrentCamera=projection},OverlayParent=overlay,
        HighlightParent=world,CreateHighlight=createHighlight,UpdateHighlight=updateHighlight})
    preview.Renderer=renderer;preview.Actor=actor
    function preview:IsVisible()
        return not self.dead and not window.dead and window.gui.Enabled and window.visible
            and not window.minimized and window.current==page
    end
    function preview:Reset()
        self.targetYaw=-.24;self.targetPitch=0;self.targetZoom=1
        self.offscreen=false;self.distance=24;self.healthRatio=nil;self.dragging=nil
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
        status.Visible=true;status.Text=environment.EntityPreview and "Loading NPC preview." or "Loading your avatar."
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
                status.Text=(environment.EntityPreview and "NPC preview unavailable" or "Avatar unavailable").."\nUse reset to retry";status.Visible=true
                warn("Aetheris ESP preview: avatar could not be loaded.",model)
                return
            end
            sanitize(model,false)
            renderer:Clear()
            if self.model then self.model:Destroy() end
            if self.rim then self.rim:Destroy() end
            if self.fill then self.fill:Destroy() end
            if environment.EntityPreview then actor.Name=model.Name;actor.DisplayName=model.Name end
            model.Name=environment.EntityPreview and "NPCPreviewModel" or "LocalPlayerR6"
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
            local realHumanoid=environment.GetSourceHumanoid and environment.GetSourceHumanoid()
                or (not environment.EntityPreview and me.Character and me.Character:FindFirstChildOfClass("Humanoid"))
            if environment.EntityPreview and realHumanoid and realHumanoid.Health<=0 then realHumanoid=nil end
            humanoid.MaxHealth=realHumanoid and realHumanoid.MaxHealth or 100
            humanoid.Health=self.healthRatio and humanoid.MaxHealth*self.healthRatio or (realHumanoid and realHumanoid.Health or humanoid.MaxHealth)
            renderer:Update(dt)
        end
        stateLabel.Text=not options.Enabled.Value and "ESP disabled"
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

local function createPeliChestESP(options)
    local renderer = { entries = {}, events = {}, dead = false }
    local gui = Instance.new("ScreenGui")
    gui.Name = "AetherisGPOPeliChestESP"
    gui.ResetOnSpawn = false
    gui.ScreenInsets = Enum.ScreenInsets.None
    gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = Window.gui.DisplayOrder - 2
    gui.Enabled = options.Enabled.Value
    gui.Parent = Window.gui.Parent
    renderer.gui = gui

    local function track(chest)
        if renderer.dead or not chest:IsA("Model") or chest.Name ~= "Chest" then return end
        if not chest.Parent or chest.Parent.Name ~= "Env" or chest.Parent.Parent ~= workspace then return end
        if not renderer.entries[chest] then renderer.entries[chest] = {} end
    end
    local function remove(chest)
        local entry = renderer.entries[chest]
        if not entry then return end
        if entry.label then entry.label:Destroy() end
        renderer.entries[chest] = nil
    end
    local function scan()
        local env = workspace:FindFirstChild("Env")
        if env then
            for _,chest in ipairs(env:GetChildren()) do track(chest) end
        end
    end
    local function watch(signal, callback)
        table.insert(renderer.events, signal:Connect(callback))
    end
    watch(workspace.DescendantAdded, function(object)
        track(object)
    end)
    watch(workspace.DescendantRemoving, function(object)
        if renderer.entries[object] then remove(object) end
    end)
    scan()

    local function makeLabel()
        local label = Instance.new("TextLabel")
        label.Name = "PeliChest"
        label.AnchorPoint = Vector2.new(.5, 1)
        label.Size = UDim2.fromOffset(160, 42)
        label.BackgroundTransparency = 1
        label.BorderSizePixel = 0
        label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold)
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(245, 204, 112)
        label.TextStrokeColor3 = Color3.new()
        label.TextStrokeTransparency = .15
        label.Visible = false
        label.Parent = gui
        return label
    end
    function renderer:Clear()
        for _,entry in pairs(self.entries) do
            if entry.label then entry.label:Destroy(); entry.label = nil end
        end
    end
    function renderer:Update()
        if self.dead or Window.dead then return end
        gui.Enabled = options.Enabled.Value
        if not gui.Enabled then return end
        local camera = workspace.CurrentCamera
        local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local origin = root and root.Position or (camera and camera.CFrame.Position)
        for chest,entry in pairs(self.entries) do
            local env = chest.Parent
            if not env or env.Name ~= "Env" or env.Parent ~= workspace then
                remove(chest)
                continue
            end
            local bottom = chest:FindFirstChild("BottomBase")
            local top = chest:FindFirstChild("TopBase")
            local valid = camera and origin and bottom and bottom:IsA("BasePart")
                and top and top:IsA("BasePart") and (bottom.Transparency < 1 or top.Transparency < 1)
            local distance = valid and (origin - bottom.Position).Magnitude or math.huge
            if not valid or distance > options.Range.Value then
                if entry.label then entry.label.Visible = false end
                continue
            end
            local point,onScreen = camera:WorldToViewportPoint(top.Position + Vector3.new(0, 2.5, 0))
            if onScreen and point.Z > 0 then
                entry.label = entry.label or makeLabel()
                entry.label.Text = ("Peli chest\n%d studs"):format(math.floor(distance + .5))
                entry.label.Position = UDim2.fromOffset(point.X, point.Y)
                entry.label.Visible = true
            elseif entry.label then
                entry.label.Visible = false
            end
        end
    end
    function renderer:Destroy()
        if self.dead then return end
        self.dead = true
        for _,event in ipairs(self.events) do event:Disconnect() end
        table.clear(self.events)
        self:Clear()
        table.clear(self.entries)
        gui:Destroy()
    end
    options.Enabled:OnChanged(function(enabled)
        if renderer.dead then return end
        gui.Enabled = enabled
        if enabled then scan(); renderer:Update() else renderer:Clear() end
    end)
    options.Range:OnChanged(function() renderer:Update() end)
    return renderer
end

local function createIslandESP(options)
    local renderer = { dead = false, destinations = {}, nextRefresh = 0 }
    local gui = Instance.new("ScreenGui")
    gui.Name = "AetherisGPOIslandESP"
    gui.ResetOnSpawn = false
    gui.ScreenInsets = Enum.ScreenInsets.None
    gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = Window.gui.DisplayOrder - 1
    gui.Enabled = false
    gui.Parent = Window.gui.Parent
    renderer.gui = gui

    local anchor = Instance.new("Frame")
    anchor.Name = "Destination"
    anchor.AnchorPoint = Vector2.new(.5, .5)
    anchor.Size = UDim2.fromOffset(36, 36)
    anchor.BackgroundTransparency = 1
    anchor.Parent = gui
    local arrow = Instance.new("Frame")
    arrow.Name = "Arrow"
    arrow.Size = UDim2.fromScale(1, 1)
    arrow.BackgroundTransparency = 1
    arrow.Parent = anchor
    renderer.Arrow = arrow
    renderer.Anchor = anchor

    local function segment(from, to, thickness)
        local frame = Instance.new("Frame")
        frame.AnchorPoint = Vector2.new(.5, .5)
        frame.BorderSizePixel = 0
        local delta = to - from
        frame.Position = UDim2.fromOffset((from.X + to.X) * .5, (from.Y + to.Y) * .5)
        frame.Size = UDim2.fromOffset(delta.Magnitude, thickness)
        frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
        frame.BackgroundColor3 = Window.Accent
        frame.Parent = arrow
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 2)
        corner.Parent = frame
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.new()
        stroke.Thickness = 1
        stroke.Transparency = .2
        stroke.Parent = frame
        return frame
    end
    local segments = {
        segment(Vector2.new(18, 29), Vector2.new(18, 7), 3),
        segment(Vector2.new(18, 7), Vector2.new(8, 17), 3),
        segment(Vector2.new(18, 7), Vector2.new(28, 17), 3),
    }
    local label = Instance.new("TextLabel")
    label.Name = "IslandDistance"
    label.AnchorPoint = Vector2.new(.5, 0)
    label.Position = UDim2.new(.5, 0, 1, 5)
    label.Size = UDim2.fromOffset(220, 42)
    label.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    label.BackgroundTransparency = .2
    label.BorderSizePixel = 0
    label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold)
    label.TextSize = 13
    label.TextColor3 = Color3.fromRGB(241, 241, 241)
    label.TextStrokeColor3 = Color3.new()
    label.TextStrokeTransparency = .5
    label.Parent = anchor
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = label
    renderer.Label = label

    function renderer:Refresh()
        if self.dead then return end
        local names, destinations = readIslandDestinations()
        self.destinations = destinations
        local existing = options.Selected.Values
        local changed = #names ~= #existing
        if not changed then
            for i,name in ipairs(names) do
                if name ~= existing[i] then changed = true; break end
            end
        end
        if changed then options.Selected:SetItems(names, options.Selected.Value, true) end
        if changed then travel.Selected:SetItems(names,travel.Selected.Value,true) end
        self.nextRefresh = os.clock() + 1
    end
    function renderer:Update()
        if self.dead or Window.dead then return end
        if os.clock() >= self.nextRefresh then self:Refresh() end
        local selected = options.Selected.Value
        local destination = selected and self.destinations[selected]
        local camera = workspace.CurrentCamera
        local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        gui.Enabled = options.Enabled.Value and destination ~= nil and camera ~= nil and root ~= nil
        if not gui.Enabled then return end
        local viewport = camera.ViewportSize
        if viewport.X < 280 or viewport.Y < 240 then gui.Enabled = false; return end
        local center = viewport * .5
        local projected, onScreen = camera:WorldToViewportPoint(destination)
        local direction
        if projected.Z > 0 then
            direction = Vector2.new(projected.X, projected.Y) - center
        else
            local relative = camera.CFrame:PointToObjectSpace(destination)
            direction = Vector2.new(relative.X, -relative.Y)
        end
        local axisTolerance = projected.Z > 0 and 1 or math.max(.01, math.abs(projected.Z) * .001)
        if direction.Magnitude < axisTolerance then direction = Vector2.new(0, projected.Z > 0 and -1 or 1) end
        direction = direction.Unit
        local rx, ry = math.max(10, center.X - 130), math.max(10, center.Y - 105)
        local point = Vector2.new(projected.X, projected.Y)
        if not onScreen or projected.Z <= 0 or point.X < 130 or point.X > viewport.X - 130
            or point.Y < 65 or point.Y > viewport.Y - 105 then
            local radius = 1 / math.sqrt((direction.X / rx)^2 + (direction.Y / ry)^2)
            point = center + direction * radius
        end
        anchor.Position = UDim2.fromOffset(point.X, point.Y)
        arrow.Rotation = math.deg(math.atan2(direction.Y, direction.X)) + 90
        local distance = (root.Position - destination).Magnitude
        label.Text = ("%s\n%d studs"):format(selected, math.floor(distance + .5))
        for _,part in ipairs(segments) do part.BackgroundColor3 = Window.Accent end
        self.Destination = destination
        self.Distance = distance
        self.Direction = direction
    end
    function renderer:Destroy()
        if self.dead then return end
        self.dead = true
        gui:Destroy()
        table.clear(self.destinations)
    end
    options.Enabled:OnChanged(function() renderer:Update() end)
    options.Selected:OnChanged(function() renderer:Update() end)
    renderer:Refresh()
    return renderer
end

local function createPeliFarm(options, tracker)
    local farm = { dead=false, running=false, generation=0, collected=0, opened=setmetatable({}, {__mode="k"}),
        failures=setmetatable({}, {__mode="k"}), visited={}, emptySince=nil, lastHop=0 }
    local TweenService = game:GetService("TweenService")
    local PathfindingService = game:GetService("PathfindingService")
    local TeleportService = game:GetService("TeleportService")
    local HttpService = game:GetService("HttpService")
    local ticketPath = "Aetheris/GPOFarmResume.json"
    local bodySize = Vector3.new(3.2, 4.2, 3.2)

    function farm:SetStatus(text)
        self.status = text
        if not self.dead and not Window.dead then options.Status:SetValue(text) end
    end
    function farm:Character()
        local character = me.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if root and humanoid and humanoid.Health > 0 then return character, root, humanoid end
    end
    function farm:Active(token)
        return not self.dead and not Window.dead and self.running and options.Enabled.Value and self.generation == token
    end
    function farm:Pause(seconds, token)
        local untilTime = os.clock() + seconds
        repeat
            if not self:Active(token) then return false end
            task.wait(math.min(.1, math.max(.01, untilTime-os.clock())))
        until os.clock() >= untilTime
        return self:Active(token)
    end
    function farm:DetectIsland(position)
        local _,destinations = readIslandDestinations()
        local best, distance = "Unknown island", math.huge
        for name,point in pairs(destinations) do
            local d = (point-position).Magnitude
            if d < distance then best,distance = name,d end
        end
        return best
    end
    function farm:ChestBase(chest)
        if not chest or not chest.Parent or chest.Name ~= "Chest" then return end
        local env = chest.Parent
        if env.Name ~= "Env" or env.Parent ~= workspace then return end
        local base,top = chest:FindFirstChild("BottomBase"),chest:FindFirstChild("TopBase")
        if base and top and base:IsA("BasePart") and top:IsA("BasePart")
            and (base.Transparency < 1 or top.Transparency < 1) then return base end
    end
    function farm:IsOpened(chest)
        if self.opened[chest] then return true end
        if not self:ChestBase(chest) then return true end
        for _,joint in ipairs(chest:GetDescendants()) do
            if joint:IsA("Motor6D") and joint.Name == "TopBase" then
                local original = joint:FindFirstChild("DefaultC1")
                if original and original:IsA("CFrameValue") then
                    local _,angle = original.Value:ToObjectSpace(joint.C1):ToAxisAngle()
                    if math.abs(angle) > .25 then return true end
                end
            end
        end
        return false
    end
    function farm:Candidates()
        local _,root = self:Character()
        if not root then return {},0 end
        local candidates,blocked = {},0
        local center = self.origin or root.Position
        local env = workspace:FindFirstChild("Env")
        if not env then return candidates,blocked end
        for _,chest in ipairs(env:GetChildren()) do
            local base = self:ChestBase(chest)
            if base and not self:IsOpened(chest) and (base.Position-center).Magnitude <= options.Range.Value then
                local failure = self.failures[chest]
                if failure and failure.attempts >= 3 then blocked += 1
                elseif not failure or os.clock() >= failure.retryAt then
                    table.insert(candidates,{chest=chest,distance=(base.Position-root.Position).Magnitude})
                else blocked += 1 end
            end
        end
        table.sort(candidates,function(a,b) return a.distance < b.distance end)
        return candidates,blocked
    end
    function farm:Query(chest)
        local character = me.Character
        local exclusions = {}
        if character then table.insert(exclusions,character) end
        for _,name in ipairs({"PlayerCharacters","NPCs","Effects","Projectiles"}) do
            local folder = workspace:FindFirstChild(name)
            if folder then table.insert(exclusions,folder) end
        end
        if chest then table.insert(exclusions,chest) end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = exclusions
        params.IgnoreWater = true
        params.RespectCanCollide = true
        return params
    end
    function farm:ClearSegment(from, to, params)
        local delta = to-from
        if delta.Magnitude < .05 then return true end
        return workspace:Blockcast(CFrame.new(from),bodySize,delta,params) == nil
    end
    function farm:Approaches(chest, from, params)
        local base = self:ChestBase(chest)
        if not base then return {} end
        local _,_,humanoid = self:Character()
        local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local standing = humanoid and root and humanoid.HipHeight + root.Size.Y*.5
            + (humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or 0) or 3
        local toward = Vector3.new(from.X-base.Position.X,0,from.Z-base.Position.Z)
        if toward.Magnitude < .01 then toward = Vector3.new(0,0,1) end
        local angle = math.atan2(toward.Z,toward.X)
        local result = {}
        for _,offset in ipairs({0,math.pi*.25,-math.pi*.25,math.pi*.5,-math.pi*.5,math.pi*.75,-math.pi*.75,math.pi}) do
            local side = Vector3.new(math.cos(angle+offset),0,math.sin(angle+offset))
            local point = base.Position+side*4.5
            local ground = workspace:Raycast(point+Vector3.new(0,8,0),Vector3.new(0,-25,0),params)
            if ground then
                point = Vector3.new(point.X,ground.Position.Y+standing+.35,point.Z)
                if math.abs(point.Y-base.Position.Y) <= 8 then table.insert(result,point) end
            end
        end
        return result
    end
    function farm:StandingHeight(humanoid, root)
        return humanoid.HipHeight + root.Size.Y*.5
            + (humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or 0)
    end
    function farm:GroundRoute(from, goal, params)
        local _,root,humanoid = self:Character()
        if not root then return end
        local standing = self:StandingHeight(humanoid,root)
        local horizontal = Vector3.new(goal.X-from.X,0,goal.Z-from.Z)
        local count = math.max(1,math.ceil(horizontal.Magnitude/3))
        local points,previous = {from},from
        for i=1,count do
            local fraction=i/count
            local x,z=from.X+(goal.X-from.X)*fraction,from.Z+(goal.Z-from.Z)*fraction
            local sample=Vector3.new(x,previous.Y+2.5,z)
            local hit=workspace:Raycast(sample,Vector3.new(0,-standing-8,0),params)
            if not hit or hit.Normal.Y<.55 then return end
            local point=Vector3.new(x,hit.Position.Y+standing+.15,z)
            local rise=point.Y-previous.Y
            if rise>1.9 or rise < -4 or not self:ClearSegment(previous,point,params) then return end
            table.insert(points,point)
            previous=point
        end
        if (previous-goal).Magnitude>3 then return end
        return points
    end
    function farm:GroundPlan(from, goals, params, token)
        local _,root,humanoid = self:Character()
        if not root then return end
        for _,goal in ipairs(goals) do
            local direct=self:GroundRoute(from,goal,params)
            if direct then return direct,params,{} end
        end
        for i=1,math.min(4,#goals) do
            if not self:Active(token) then return end
            local path=PathfindingService:CreatePath({
                AgentRadius=2,AgentHeight=5,AgentCanJump=true,AgentCanClimb=true,WaypointSpacing=4,
            })
            self.path=path
            local ok=pcall(function() path:ComputeAsync(from,goals[i]) end)
            local points,actions,valid={from},{},false
            if ok and self:Active(token) and path.Status==Enum.PathStatus.Success then
                valid=true
                local lift=self:StandingHeight(humanoid,root)
                for waypointIndex,waypoint in ipairs(path:GetWaypoints()) do
                    if waypointIndex==1 then continue end
                    local floor=workspace:Raycast(waypoint.Position+Vector3.new(0,math.max(8,lift+4),0),Vector3.new(0,-20,0),params)
                    local target=waypoint.Position+Vector3.new(0,lift+.15,0)
                    if floor and floor.Normal.Y>=.55 then
                        target=Vector3.new(target.X,floor.Position.Y+lift+.15,target.Z)
                    end
                    table.insert(points,target)
                    actions[#points]=waypoint.Action==Enum.PathWaypointAction.Jump and "Jump"
                        or waypoint.Label=="Climb" and "Climb" or "Walk"
                end
                if (points[#points]-goals[i]).Magnitude>.25 then
                    table.insert(points,goals[i])
                    actions[#points]="Walk"
                end
            end
            path:Destroy();self.path=nil
            if valid then return points,params,actions end
        end
    end
    function farm:Stamina()
        local stats=game:GetService("ReplicatedStorage"):FindFirstChild("Stats"..me.Name)
        local value=stats and stats:FindFirstChild("Stamina")
        if value and value:IsA("ValueBase") then
            local maximum
            pcall(function() maximum=tonumber(value.MaxValue) end)
            return tonumber(value.Value),maximum
        end
    end
    function farm:StaminaCost()
        local _,maximum=self:Stamina()
        return math.max(1,(maximum or 100)*.1+1)
    end
    function farm:StaminaRemote()
        local events=game:GetService("ReplicatedStorage"):FindFirstChild("Events")
        local remote=events and events:FindFirstChild("takestam")
        return remote and remote:IsA("RemoteEvent") and remote or nil
    end
    function farm:ConsumeStepStamina(root)
        local remote=self:StaminaRemote()
        local stamina=self:Stamina()
        if not remote then return false,"Stamina remote unavailable" end
        if not stamina or stamina<self:StaminaCost()+2 then return false,"Not enough stamina" end
        local currentFrame=root.CFrame
        local ok=pcall(function() remote:FireServer(0.525,"dash",currentFrame) end)
        if not ok then return false,"Stamina request failed" end
        return true
    end
    function farm:PlanPillar(chest, from, params, token)
        local base=self:ChestBase(chest)
        local _,root,humanoid=self:Character()
        if not base or not root or not self:StaminaRemote() then return end
        local standing=self:StandingHeight(humanoid,root)
        local goals=self:Approaches(chest,from,params)
        if #goals==0 then return end
        local directions={}
        local toward=Vector3.new(from.X-base.Position.X,0,from.Z-base.Position.Z)
        local angle=math.atan2(toward.Z,toward.X)
        for i=0,7 do
            local t=angle+i*math.pi/4
            table.insert(directions,Vector3.new(math.cos(t),0,math.sin(t)))
        end
        local checked,seen=0,{}
        for _,side in ipairs(directions) do
            for _,radius in ipairs({8,16,28,44}) do
                if not self:Active(token) then return end
                local probe=base.Position+side*radius-Vector3.new(0,6,0)
                local wall=workspace:Raycast(probe,-side*(radius+2),params)
                if not wall or math.abs(wall.Normal.Y)>.35 then continue end
                local normal=Vector3.new(wall.Normal.X,0,wall.Normal.Z).Unit
                local outside=wall.Position+normal*5
                local floor=workspace:Raycast(outside+Vector3.new(0,1,0),Vector3.new(0,-160,0),params)
                if not floor or floor.Normal.Y<.55 then continue end
                local foot=Vector3.new(outside.X,floor.Position.Y+standing+.15,outside.Z)
                local topY=base.Position.Y+standing+.35
                local height=topY-foot.Y
                if height<5 or height>120 then continue end
                local id=math.round(foot.X)..":"..math.round(foot.Y)..":"..math.round(foot.Z)
                if seen[id] then continue end
                seen[id]=true
                checked+=1
                if checked>8 then return end
                local route,_,actions=self:GroundPlan(from,{foot},params,token)
                if not route then continue end
                local steps=math.ceil(height/1.25)
                local climbPoints={}
                local nextStaminaY,staminaCalls=foot.Y,0
                local previous=route[#route]
                local valid=true
                for step=1,steps do
                    local y=foot.Y+height*step/steps
                    local near=Vector3.new(outside.X,math.max(floor.Position.Y+.6,y-standing-2),outside.Z)
                    local contact=workspace:Raycast(near,-normal*8,params)
                    if not contact or math.abs(contact.Normal.Y)>.45 then valid=false;break end
                    local point=Vector3.new(contact.Position.X,y,contact.Position.Z)+normal*5
                    if (point-previous).Magnitude>3 or not self:ClearSegment(previous,point,params) then
                        valid=false;break
                    end
                    local spend=y>=nextStaminaY
                    if spend then staminaCalls+=1;nextStaminaY=y+12 end
                    table.insert(climbPoints,{point=point,wall=contact.Position,normal=normal,spend=spend})
                    previous=point
                end
                if not valid or #climbPoints==0 then continue end
                local required=staminaCalls*self:StaminaCost()+5
                local _,maximum=self:Stamina()
                if maximum and required>maximum then continue end
                local roofPoint=Vector3.new(wall.Position.X,topY,wall.Position.Z)-normal*2.2
                if not self:ClearSegment(previous,roofPoint,params) then continue end
                local finish,_,finishActions=self:GroundPlan(roofPoint,goals,params,token)
                if not finish then continue end
                actions=actions or {}
                local startIndex=#route+1
                for _,step in ipairs(climbPoints) do
                    table.insert(route,step.point)
                    actions[#route]={kind="PillarStep",normal=step.normal,required=required,spendStamina=step.spend,
                        first=#route==startIndex,start=foot,minimumWallY=floor.Position.Y+.6}
                end
                local edge=previous
                local mantleSteps=math.max(1,math.ceil((roofPoint-edge).Magnitude/1.25))
                for i=1,mantleSteps do
                    table.insert(route,edge:Lerp(roofPoint,i/mantleSteps))
                    actions[#route]={kind="PillarStep",normal=normal,mantle=true}
                end
                for i=2,#finish do
                    table.insert(route,finish[i])
                    if finishActions and finishActions[i] then actions[#route]=finishActions[i] end
                end
                return route,params,actions
            end
        end
    end
    function farm:PlanRoute(chest, token)
        local _,root=self:Character()
        if not root or not self:ChestBase(chest) then return end
        local from,params=root.Position,self:Query(chest)
        local goals=self:Approaches(chest,from,params)
        local route,_,actions=self:GroundPlan(from,goals,params,token)
        if route then return route,params,actions end
        return self:PlanPillar(chest,from,params,token)
    end
    function farm:PillarStep(goal, action, params, token)
        local character,root,humanoid=self:Character()
        if not root then return false,"Character unavailable" end
        if action.first then
            self:SetStatus("Waiting for climbing stamina")
            local deadline=os.clock()+25
            repeat
                if not self:Active(token) then return false,"Cancelled" end
                local stamina=self:Stamina()
                if stamina and stamina>=action.required then break end
                if not self:Pause(.2,token) then return false,"Cancelled" end
            until os.clock()>=deadline
            if not self:Stamina() or self:Stamina()<action.required then return false,"Not enough climbing stamina" end
        end
        if action.first and action.start and self:Active(token) then
            local distance=(root.Position-action.start).Magnitude
            if distance<=3.5 and self:ClearSegment(root.Position,action.start,params) then
                local floor=workspace:Raycast(action.start,Vector3.new(0,-self:StandingHeight(humanoid,root)-2,0),params)
                if floor then
                    root.CFrame=CFrame.new(action.start)*root.CFrame.Rotation
                    root.AssemblyLinearVelocity=Vector3.zero
                end
            end
        end
        if not self:Active(token) or (root.Position-goal).Magnitude>4 then
            return false,"Climbing position changed"
        end
        if not self:ClearSegment(root.Position,goal,params) then return false,"Climbing route blocked" end
        if not action.mantle then
            local standing=self:StandingHeight(humanoid,root)
            local probe=Vector3.new(goal.X,math.max(action.minimumWallY,goal.Y-standing-2),goal.Z)
            local contact=workspace:Raycast(probe,-action.normal*8,params)
            if not contact then return false,"Lost pillar contact" end
            if action.spendStamina then
                local ok,reason=self:ConsumeStepStamina(root)
                if not ok then return false,reason end
            end
        end
        self:SetStatus("Climbing pillar in short steps")
        local target=CFrame.new(goal)*root.CFrame.Rotation
        root.CFrame=target
        root.AssemblyLinearVelocity=Vector3.zero
        if not self:Pause(.1,token) then return false,"Cancelled" end
        if me.Character~=character or humanoid.Health<=0 then return false,"Character changed" end
        if (root.Position-goal).Magnitude>4 then return false,"Climbing movement interrupted" end
        return true
    end
    function farm:ReleaseMovement()
        if self.tween then self.tween:Cancel();self.tween:Destroy();self.tween=nil end
        if self.path then self.path:Destroy();self.path=nil end
        if self.movementHumanoid and self.movementHumanoid.Parent then
            self.movementHumanoid.AutoRotate=self.originalAutoRotate
            if self.movementRoot and self.movementRoot.Parent then
                self.movementHumanoid:MoveTo(self.movementRoot.Position)
            end
        end
        self.movementRoot,self.movementHumanoid=nil,nil
    end
    function farm:ProbeObstacle(from, goal, params)
        local _,root,humanoid=self:Character()
        if not root then return end
        local flat=Vector3.new(goal.X-from.X,0,goal.Z-from.Z)
        if flat.Magnitude<.25 then return end
        local direction=flat.Unit
        local reach=math.min(8,math.max(3,flat.Magnitude))
        local hit=workspace:Blockcast(CFrame.new(from),bodySize,direction*reach,params)
        local standing=self:StandingHeight(humanoid,root)
        for _,offset in ipairs({-standing+.6,-1,1}) do
            local ray=workspace:Raycast(from+Vector3.new(0,offset,0),direction*(reach+1.6),params)
            if ray and math.abs(ray.Normal.Y)<.65 then
                local distance=math.max(0,(ray.Position-from):Dot(direction)-1.6)
                if not hit or distance<hit.Distance then hit=ray end
            end
        end
        return hit,direction
    end
    function farm:PlanLedge(from, goal, params, allowDrop)
        local _,root,humanoid=self:Character()
        if not root then return end
        local obstacle,direction=self:ProbeObstacle(from,goal,params)
        if not obstacle or math.abs(obstacle.Normal.Y)>.65 then return end
        local standing=self:StandingHeight(humanoid,root)
        local into=Vector3.new(-obstacle.Normal.X,0,-obstacle.Normal.Z)
        if into.Magnitude<.1 then into=direction else into=into.Unit end
        local top=workspace:Raycast(obstacle.Position+into*.8+Vector3.new(0,9,0),Vector3.new(0,-18,0),params)
        if not top or top.Normal.Y<.55 then return end
        local height=top.Position.Y+standing+.4
        if height-from.Y>7 or top.Position.Y<from.Y-standing+.35 then return end
        local distance=math.max(0,(obstacle.Position-from):Dot(direction))
        local up=Vector3.new(from.X,height,from.Z)
        if not self:ClearSegment(from,up,params) then return end
        for _,clearance in ipairs({3.8,5.5,7.5}) do
            local beyond=from+direction*(distance+clearance)
            local landingHit=workspace:Raycast(Vector3.new(beyond.X,height+2,beyond.Z),
                Vector3.new(0,-(allowDrop and 180 or standing+11),0),params)
            if not landingHit or landingHit.Normal.Y<.55 or landingHit.Material==Enum.Material.Water then continue end
            local landing=Vector3.new(beyond.X,landingHit.Position.Y+standing+.2,beyond.Z)
            if landing.Y>from.Y+7 then continue end
            local dropping=landing.Y<from.Y-5
            if dropping and not allowDrop then continue end
            local across=Vector3.new(landing.X,height,landing.Z)
            if not self:ClearSegment(up,across,params) then continue end
            if dropping then
                if not self:ClearSegment(across,landing,params) then continue end
                local route={from,up,across}
                route.drop=true;route.direction=direction
                return route
            end
            if self:ClearSegment(across,landing,params) then return {from,up,across,landing} end
        end
    end
    function farm:TryLedge(goal, params, token, allowDrop)
        local character,root,humanoid=self:Character()
        if not root or not self:Active(token) then return false end
        local route=self:PlanLedge(root.Position,goal,params,allowDrop)
        if not route then return false end
        if self.tween then self.tween:Cancel();self.tween:Destroy();self.tween=nil end
        humanoid:MoveTo(root.Position)
        local paid=self:ConsumeStepStamina(root)
        if not paid then return false end
        self:SetStatus("Stepping over detected ledge")
        for i=2,#route do
            local start=root.Position
            local count=math.max(1,math.ceil((route[i]-start).Magnitude/1.25))
            for step=1,count do
                if not self:Active(token) or me.Character~=character or humanoid.Health<=0 then return false end
                local nextPoint=start:Lerp(route[i],step/count)
                if not self:ClearSegment(root.Position,nextPoint,params) then return false end
                root.CFrame=CFrame.new(nextPoint)*root.CFrame.Rotation
                root.AssemblyLinearVelocity=Vector3.zero
                if not self:Pause(.04,token) then return false end
            end
        end
        if route.drop then
            self:SetStatus("Cleared rim; landing below")
            humanoid:MoveTo(root.Position+route.direction*3)
            local deadline=os.clock()+8
            local landed=false
            while self:Active(token) and me.Character==character and humanoid.Health>0 and os.clock()<deadline do
                local floor=workspace:Raycast(root.Position,Vector3.new(0,-self:StandingHeight(humanoid,root)-1,0),params)
                if floor and root.AssemblyLinearVelocity.Y>-8 then landed=true;break end
                run.Heartbeat:Wait()
            end
            if not landed then return false end
        end
        self:SetStatus("Ledge cleared; replanning to chest")
        return true
    end
    function farm:TryGroundContour(goal, params, token)
        local character,root,humanoid=self:Character()
        if not root or not self:Active(token) or math.abs(goal.Y-root.Position.Y)>4 then return false end
        local hit=workspace:Blockcast(CFrame.new(root.Position),bodySize,goal-root.Position,params)
        if not hit or hit.Normal.Y<.45 then return false end
        if self.tween then self.tween:Cancel();self.tween:Destroy();self.tween=nil end
        local start=root.Position
        humanoid.AutoRotate=self.originalAutoRotate
        humanoid:MoveTo(goal)
        self:SetStatus("Following ground contour")
        local deadline=os.clock()+2
        while self:Active(token) and me.Character==character and humanoid.Health>0 and os.clock()<deadline do
            if (root.Position-goal).Magnitude<=2 then break end
            run.Heartbeat:Wait()
        end
        local support=workspace:Raycast(root.Position,Vector3.new(0,-self:StandingHeight(humanoid,root)-2,0),params)
        return self:Active(token) and support~=nil and (root.Position-start).Magnitude>=.75
    end
    function farm:Follow(points, params, token, chest, actions)
        local character,root,humanoid=self:Character()
        if not root then return false,"Character unavailable" end
        self:ReleaseMovement()
        self.movementRoot,self.movementHumanoid=root,humanoid
        self.originalAutoRotate=humanoid.AutoRotate
        local standing=self:StandingHeight(humanoid,root)
        actions=actions or {}
        for i=2,#points do
            if not self:Active(token) or not chest.Parent or me.Character~=character or humanoid.Health<=0 then
                self:ReleaseMovement();return false,"Cancelled"
            end
            if self:NearChest(chest,24) then self:ReleaseMovement();return true end
            local goal=points[i]
            local obstacleGoal=goal
            if Vector3.new(goal.X-root.Position.X,0,goal.Z-root.Position.Z).Magnitude<1 then
                for j=i+1,math.min(#points,i+4) do
                    local candidate=points[j]
                    if Vector3.new(candidate.X-root.Position.X,0,candidate.Z-root.Position.Z).Magnitude>=1 then
                        obstacleGoal=candidate
                        break
                    end
                end
            end
            local action=actions[i]
            local chestBase=self:ChestBase(chest)
            local descending=chestBase and chestBase.Position.Y<root.Position.Y-12
            if type(action)~="table" and self:ProbeObstacle(root.Position,obstacleGoal,params)
                and self:TryLedge(obstacleGoal,params,token,descending) then
                self:ReleaseMovement();return false,"Obstacle cleared; replan same chest",true
            end
            if action=="Walk" and self:GroundRoute(root.Position,goal,params) then action=nil end
            if type(action)=="table" and action.kind=="PillarStep" then
                local ok,reason=self:PillarStep(goal,action,params,token)
                if not ok then
                    local toward=root.Position-action.normal*6
                    local cleared=self:TryLedge(toward,params,token)
                    self:ReleaseMovement()
                    return false,cleared and "Pillar base ledge cleared; replan same chest" or reason,cleared
                end
            elseif action then
                humanoid.AutoRotate=self.originalAutoRotate
                humanoid:MoveTo(goal)
                if action=="Jump" then humanoid.Jump=true end
                local nextAction=actions[i+1]
                local tolerance=type(nextAction)=="table" and nextAction.first and 1.25 or 3
                local deadline=os.clock()+6
                local bestDistance,lastProgress=(root.Position-goal).Magnitude,os.clock()
                local ledgeAttempts=0
                while self:Active(token) and me.Character==character and humanoid.Health>0 and os.clock()<deadline do
                    if self:NearChest(chest,24) then self:ReleaseMovement();return true end
                    local supported=workspace:Raycast(root.Position,Vector3.new(0,-standing-2,0),params)
                    local distance=(root.Position-goal).Magnitude
                    if distance<=tolerance and (supported or humanoid:GetState()==Enum.HumanoidStateType.Climbing) then break end
                    if distance<bestDistance-.35 then bestDistance=distance;lastProgress=os.clock() end
                    if os.clock()-lastProgress>.7 and ledgeAttempts<2 then
                        ledgeAttempts+=1;lastProgress=os.clock()
                        if self:TryLedge(obstacleGoal,params,token,descending) then
                            self:ReleaseMovement();return false,"Ledge cleared; replan same chest",true
                        end
                        humanoid.Jump=true
                        humanoid:MoveTo(goal)
                    end
                    run.Heartbeat:Wait()
                end
                if not self:Active(token) or (root.Position-goal).Magnitude>tolerance then
                    self:ReleaseMovement();return false,"Jump or climb route unavailable"
                end
            else
                local supported=workspace:Raycast(root.Position,Vector3.new(0,-standing-2,0),params)
                if not supported then
                    self:ReleaseMovement();return false,"Waiting for ground support"
                end
                local segment=self:GroundRoute(root.Position,goal,params)
                if not segment then
                    local cleared=self:TryGroundContour(obstacleGoal,params,token) or self:TryLedge(obstacleGoal,params,token,descending)
                    self:ReleaseMovement()
                    return false,cleared and "Ledge cleared; replan same chest" or "Ground route changed",cleared
                end
                goal=segment[#segment]
                humanoid.AutoRotate=false
                local from=root.Position
                local duration=math.max(.03,(goal-from).Magnitude/math.max(1,options.Speed.Value))
                local rotation=root.CFrame.Rotation
                local tween=TweenService:Create(root,TweenInfo.new(duration,Enum.EasingStyle.Linear),{
                    CFrame=CFrame.new(goal)*rotation,
                })
                self.tween=tween;tween:Play()
                local began=os.clock()
                while self:Active(token) and tween.PlaybackState==Enum.PlaybackState.Playing do
                    if me.Character~=character or humanoid.Health<=0 or not chest.Parent then
                        self:ReleaseMovement();return false,"Character or chest changed"
                    end
                    if self:NearChest(chest,24) then self:ReleaseMovement();return true end
                    local ground=workspace:Raycast(root.Position,Vector3.new(0,-standing-2,0),params)
                    if ground and not self:ClearSegment(root.Position,goal,params) then
                        local cleared=self:TryGroundContour(obstacleGoal,params,token) or self:TryLedge(obstacleGoal,params,token,descending)
                        self:ReleaseMovement()
                        return false,cleared and "Ledge cleared; replan same chest" or "Ledge route blocked",cleared
                    end
                    if not ground or os.clock()-began>duration+2 then
                        self:ReleaseMovement();return false,"Ground support or route changed"
                    end
                    run.Heartbeat:Wait()
                end
                local arrived=self:Active(token) and (root.Position-goal).Magnitude<=2.5
                if self.tween==tween then self.tween=nil end
                tween:Cancel();tween:Destroy()
                if not arrived then self:ReleaseMovement();return false,"Cancelled" end
            end
        end
        self:ReleaseMovement()
        return true
    end
    function farm:NearChest(chest, radius)
        local base=self:ChestBase(chest)
        local _,root=self:Character()
        if not base or not root then return false end
        return (root.Position-base.Position).Magnitude <= (radius or 32)
            and math.abs(root.Position.Y-base.Position.Y) <= 14
    end
    function farm:LandOnChest(chest, token)
        if not self:Active(token) then return false,"Cancelled" end
        if not self:NearChest(chest,32) then return false,"Chest is still too far away" end
        local base=self:ChestBase(chest)
        local top=chest:FindFirstChild("TopBase")
        local _,root,humanoid=self:Character()
        if not base or not top or not top:IsA("BasePart") or not root then return false,"Chest unavailable" end
        self:ReleaseMovement()
        if not self:Active(token) then return false,"Cancelled" end
        local surface=top.CFrame:PointToWorldSpace(Vector3.new(0,top.Size.Y*.5,0))
        local position=surface+Vector3.new(0,self:StandingHeight(humanoid,root)+.2,0)
        self:SetStatus("Landing on Peli chest")
        root.CFrame=CFrame.new(position)*root.CFrame.Rotation
        root.AssemblyLinearVelocity=Vector3.zero
        if not self:Pause(.3,token) then return false,"Cancelled" end
        local _,currentRoot=self:Character()
        if currentRoot~=root or not self:ChestBase(chest) then return false,"Character or chest changed" end
        if (root.Position-position).Magnitude>4 then return false,"Chest landing was interrupted" end
        return true
    end
    function farm:FindPrompt(chest)
        local base = self:ChestBase(chest)
        if not base then return end
        for _,obj in ipairs(chest:GetDescendants()) do
            if obj:IsA("ProximityPrompt") and obj.Enabled then return obj end
        end
        local best,nearest=nil,4
        for _,part in ipairs(chest.Parent:GetChildren()) do
            if part:IsA("BasePart") then
                local prompt=part:FindFirstChildOfClass("ProximityPrompt")
                if prompt and prompt.Enabled and (prompt.ActionText.." "..prompt.ObjectText):lower():find("peli chest",1,true) then
                    local distance=(part.Position-base.Position).Magnitude
                    if distance<nearest then best,nearest=prompt,distance end
                end
            end
        end
        return best
    end
    function farm:Peli()
        local gui=me:FindFirstChildOfClass("PlayerGui")
        local hud=gui and gui:FindFirstChild("HUD")
        local main=hud and hud:FindFirstChild("Main")
        local frame=main and main:FindFirstChild("Peli")
        local label=frame and frame:FindFirstChildOfClass("TextLabel")
        local value=label and label.Text:match("[%d,]+")
        return value and tonumber((value:gsub(",","")))
    end
    function farm:OpenChest(chest, token)
        if not self:IsOpened(chest) then
            local landed,reason=self:LandOnChest(chest,token)
            if not landed then return false,reason end
        end
        self:SetStatus("Opening Peli chest")
        local deadline=os.clock()+6
        local prompt
        repeat
            if not self:Active(token) then return false,"Cancelled" end
            if self:IsOpened(chest) then return true end
            prompt=self:FindPrompt(chest)
            if prompt then break end
            if not self:Pause(.15,token) then return false,"Cancelled" end
        until os.clock()>deadline
        if not prompt then return false,"Chest prompt unavailable" end
        local parent=prompt.Parent
        local position=parent:IsA("Attachment") and parent.WorldPosition
            or (parent:IsA("BasePart") and parent.Position)
        local _,root=self:Character()
        if not position or not root or (root.Position-position).Magnitude>prompt.MaxActivationDistance then
            return false,"Outside prompt range"
        end
        local money=self:Peli()
        for attempt=1,3 do
            if not self:Active(token) or not prompt.Parent then break end
            local ok=pcall(function()
                self.heldPrompt=prompt
                prompt:InputHoldBegin()
            end)
            if not ok then return false,"Prompt activation unavailable" end
            local held=self:Pause(math.max(.1,prompt.HoldDuration+.15),token)
            pcall(function() prompt:InputHoldEnd() end)
            self.heldPrompt=nil
            if not held then return false,"Cancelled" end
            local untilTime=os.clock()+3
            repeat
                if not self:Active(token) then return false,"Cancelled" end
                local currentMoney=self:Peli()
                if self:IsOpened(chest) or (money and currentMoney and currentMoney>money) then return true end
                if not self:Pause(.15,token) then return false,"Cancelled" end
            until os.clock()>untilTime
        end
        return false,"Chest did not confirm opening"
    end
    function farm:ClearTicket()
        if not self.ticketId or type(readfile)~="function" then return end
        local ok,ticket=pcall(function() return HttpService:JSONDecode(readfile(ticketPath)) end)
        if ok and ticket.id==self.ticketId then
            if type(delfile)=="function" then pcall(delfile,ticketPath)
            elseif type(writefile)=="function" then pcall(writefile,ticketPath,"{}") end
        end
        self.ticketId=nil
    end
    function farm:QueueResume()
        local queue=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
        if type(queue)~="function" or type(readfile)~="function" or type(writefile)~="function"
            or type(isfolder)~="function" or type(makefolder)~="function" then return false end
        local id=HttpService:GenerateGUID(false)
        local payload={id=id,expires=os.time()+300,job=game.JobId,radius=options.Range.Value,speed=options.Speed.Value,
            serverHop=options.ServerHop.Value,visited=self.visited}
        self.ticketId=id
        local ok=pcall(function()
            if not isfolder("Aetheris") then makefolder("Aetheris") end
            writefile(ticketPath,HttpService:JSONEncode(payload))
            queue(([[
                if not game:IsLoaded() then game.Loaded:Wait() end
                local ok,ticket=pcall(function()
                    return game:GetService("HttpService"):JSONDecode(readfile(%q))
                end)
                if ok and ticket.id==%q and ticket.expires>=os.time() and ticket.job~=game.JobId then
                    if delfile then pcall(delfile,%q) end
                    getgenv().AetherisGPOPeliResume=ticket
                    loadstring(game:HttpGet("https://raw.githubusercontent.com/zulquix/aetheris/main/games/gpo/gpo.lua"))()
                end
            ]]):format(ticketPath,id,ticketPath))
        end)
        if not ok then self:ClearTicket() end
        return ok
    end
    function farm:FetchServers()
        local fetch=request or http_request or (http and http.request) or (syn and syn.request)
        local cursor,servers=nil,{}
        for page=1,4 do
            local url=("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true"):format(GPO_WORLD_PLACE_ID)
            if cursor then url..="&cursor="..HttpService:UrlEncode(cursor) end
            local ok,data=pcall(function()
                local body
                if type(fetch)=="function" then
                    local response=fetch({Url=url,Method="GET",Timeout=10})
                    assert(response and response.StatusCode==200,"Server list unavailable")
                    body=response.Body
                else body=game:HttpGet(url) end
                return HttpService:JSONDecode(body)
            end)
            if not ok or type(data)~="table" or type(data.data)~="table" then return nil,"Server list unavailable; retrying" end
            for _,server in ipairs(data.data) do
                if type(server.id)=="string" and server.id~=game.JobId and type(server.playing)=="number"
                    and type(server.maxPlayers)=="number" and server.playing<server.maxPlayers
                    and not self.visited[server.id] then table.insert(servers,server) end
            end
            if #servers>0 or not data.nextPageCursor or data.nextPageCursor=="" then break end
            cursor=data.nextPageCursor
        end
        table.sort(servers,function(a,b) return a.playing<b.playing end)
        return servers
    end
    function farm:Hop(token)
        if not options.ServerHop.Value or not self:Active(token) then return false end
        if os.clock()-self.lastHop<20 then return false end
        self.lastHop=os.clock()
        self:SetStatus("Finding another server")
        local servers,message=self:FetchServers()
        if not self:Active(token) or not options.ServerHop.Value then return false end
        if not servers or #servers==0 then self:SetStatus(message or "No available server; retrying");return false end
        local candidates,blocked=self:Candidates()
        if #candidates>0 or blocked>0 then return false end
        local server=servers[1]
        self.visited[game.JobId]=os.time()
        self.visited[server.id]=os.time()
        local resumed=self:QueueResume()
        self.teleportError=nil
        self.teleporting=true
        self:ReleaseMovement()
        self:SetStatus("Joining another server")
        Window:Notify("Peli Farm",resumed and "No chests left. Server hopping; farm will resume."
            or "No chests left. Server hopping. Run the script again after joining.")
        local ok=pcall(function() TeleportService:TeleportToPlaceInstance(GPO_WORLD_PLACE_ID,server.id,me) end)
        if not ok then self.teleportError="Teleport failed" end
        local deadline=os.clock()+15
        while self:Active(token) and not self.teleportError and os.clock()<deadline do task.wait(.2) end
        self.teleporting=false
        self:ClearTicket()
        if self:Active(token) then self:SetStatus("Teleport failed; retrying") end
        return false
    end
    function farm:Run(token)
        if game.PlaceId==GPO_LOBBY_PLACE_ID then
            self:SetStatus("Joining GPO world")
            if not self:QueueResume() then
                Window:Notify("Peli Farm","Run this script in the GPO world; this runtime cannot resume from the lobby.")
                options.Enabled:SetValue(false)
                return
            end
            self.teleportError=nil
            self.teleporting=true
            local ok=pcall(function() TeleportService:Teleport(GPO_WORLD_PLACE_ID,me) end)
            if ok then
                local deadline=os.clock()+15
                while self:Active(token) and not self.teleportError and os.clock()<deadline do task.wait(.2) end
            end
            self.teleporting=false;self:ClearTicket()
            if self:Active(token) then
                Window:Notify("Peli Farm","Could not enter the GPO world. Retry from the menu.")
                options.Enabled:SetValue(false)
            end
            return
        end
        while self:Active(token) do
            local _,root=self:Character()
            if not root then
                self:ReleaseMovement()
                self:SetStatus("Waiting for respawn")
                if not self:Pause(.5,token) then break end
                continue
            end
            if not self.origin then
                self.origin=root.Position
                self.island=self:DetectIsland(root.Position)
                options.Island:SetValue(self.island)
                Window:Notify("Peli Farm",("Peli farm at %s started"):format(self.island))
            end
            local candidates,blocked=self:Candidates()
            options.Detected:SetValue(tostring(#candidates+blocked))
            if #candidates==0 then
                self:ReleaseMovement()
                if blocked>0 then
                    self.emptySince=nil
                    local retry=false
                    for chest,failure in pairs(self.failures) do
                        if self:ChestBase(chest) and failure.attempts<3 then retry=true;break end
                    end
                    if not retry then
                        self:SetStatus("Paused: remaining chests are unreachable")
                        Window:Notify("Peli Farm","Couldn't reach or open the remaining chests. Move closer and restart.")
                        options.Enabled:SetValue(false)
                        break
                    end
                    self:SetStatus("Waiting to retry blocked chests")
                else
                    self.emptySince=self.emptySince or os.clock()
                    self:SetStatus("No chests in farm radius")
                    if options.ServerHop.Value and os.clock()-self.emptySince>=6 then self:Hop(token) end
                end
                if not self:Pause(.5,token) then break end
                continue
            end
            self.emptySince=nil
            local chest=candidates[1].chest
            self.target=chest
            self:SetStatus("Planning route to chest")
            local success,reason=false,"No clear route"
            local reachedChest=false
            local attempt,routeRecoveries=0,0
            while attempt<3 do
                attempt+=1
                if not self:Active(token) then break end
                if not self:ChestBase(chest) or self:IsOpened(chest) then success=true;break end
                if reachedChest then
                    success,reason=self:OpenChest(chest,token)
                    if success then break end
                    if not self:Pause(.35,token) then break end
                    continue
                end
                local route,params,actions=self:PlanRoute(chest,token)
                if route and self:Active(token) then
                    self.lastRoute=route
                    self:SetStatus(("Ground route to chest (%d studs)"):format(math.floor(candidates[1].distance+.5)))
                    local moved,message,recovered=self:Follow(route,params,token,chest,actions)
                    reason=message or reason
                    if recovered and routeRecoveries<12 then
                        routeRecoveries+=1
                        attempt-=1
                    end
                    if self:Active(token) and (moved or self:NearChest(chest,32)) then
                        reachedChest=self:NearChest(chest,32)
                        success,reason=self:OpenChest(chest,token)
                        if success then break end
                    end
                elseif self:Active(token) and self:NearChest(chest,32) then
                    reachedChest=true
                    success,reason=self:OpenChest(chest,token)
                    if success then break end
                elseif self:Active(token) and routeRecoveries<12 then
                    local base=self:ChestBase(chest)
                    if base and self:TryLedge(base.Position,self:Query(chest),token,base.Position.Y<root.Position.Y-12) then
                        routeRecoveries+=1
                        attempt-=1
                        reason="Obstacle cleared; replan same chest"
                    end
                end
                if reachedChest and not success and self:Active(token) then
                    if not self:Pause(.35,token) then break end
                end
            end
            self:ReleaseMovement()
            if not self:Active(token) then break end
            if reachedChest and not success then
                self:SetStatus("Chest opening not confirmed; paused")
                Window:Notify("Peli Farm","Could not confirm this chest opened. Farm paused instead of switching chests.")
                options.Enabled:SetValue(false)
                break
            end
            if success then
                self.opened[chest]=true
                self.failures[chest]=nil
                self.collected+=1
                options.Collected:SetValue(tostring(self.collected))
                local remaining,blocked = self:Candidates()
                options.Detected:SetValue(tostring(#remaining+blocked))
                self:SetStatus("Chest opened")
            else
                local previous=self.failures[chest]
                self.failures[chest]={attempts=(previous and previous.attempts or 0)+1,retryAt=os.clock()+10,reason=reason}
                self:SetStatus(reason or "Chest unavailable; checking the next one")
            end
            self.target=nil
            if not self:Pause(.35,token) then break end
        end
        self:ReleaseMovement()
    end
    function farm:Stop(message)
        self.generation+=1
        self.running=false
        self:ReleaseMovement()
        if self.heldPrompt then pcall(function() self.heldPrompt:InputHoldEnd() end);self.heldPrompt=nil end
        if self.worker and self.worker~=coroutine.running() then pcall(task.cancel,self.worker) end
        self.worker=nil;self.target=nil
        if not self.teleporting or message then self:ClearTicket() end
        if message then self:SetStatus(message) end
    end
    function farm:Start()
        if self.dead or Window.dead or self.running or not options.Enabled.Value then return end
        self:Stop()
        self.running=true
        self.origin=nil;self.emptySince=nil
        table.clear(self.failures)
        self:SetStatus("Detecting island")
        local token=self.generation
        self.worker=task.spawn(function()
            local ok,err=pcall(function() self:Run(token) end)
            if not ok and self:Active(token) then
                self:SetStatus("Farm stopped")
                Window:Notify("Peli Farm","Farm stopped: "..tostring(err))
                options.Enabled:SetValue(false)
            end
            if self.generation==token then self.running=false;self.worker=nil end
        end)
    end
    function farm:Destroy()
        if self.dead then return end
        self:Stop()
        self.dead=true
        if self.teleportConnection then self.teleportConnection:Disconnect() end
    end
    farm.teleportConnection=TeleportService.TeleportInitFailed:Connect(function(player)
        if player==me and farm.teleporting then farm.teleportError="Teleport initialization failed" end
    end)
    options.Enabled:OnChanged(function(value) if value then farm:Start() else farm:Stop("Stopped") end end)
    options.Range:OnChanged(function() farm.emptySince=nil end)
    local _,root=farm:Character()
    if root then options.Island:SetValue(farm:DetectIsland(root.Position)) end
    return farm
end

local worldEffects=createWorldEffects(worldOptions)
local playerMisc=createPlayerMisc(miscOptions)
local autoStats=createAutoStats(statOptions)
Window.WorldEffects=worldEffects
Window.PlayerMisc=playerMisc
Window.AutoStats=autoStats
playerUtilities=createPlayerUtilities(utilityOptions)
Window.PlayerUtilities=playerUtilities
local autoAds=createAutoAds(utilityOptions)
Window.AutoAds=autoAds

local espPreview = createESPPreview(Window,Tabs.Player,espOptions)
local espRenderer = createPlayerESP(espOptions)
local entityRoster=createEntityRoster()
local entityFarmCatalog=createEntityFarmCatalog(entityFarmOptions.Mob)
Window.EntityFarmCatalog=entityFarmCatalog
Window.EntityFarmOptions=entityFarmOptions
local entityAutoEquip=createEntityAutoEquip(entityFarmOptions)
Window.EntityAutoEquip=entityAutoEquip
local entityMeleeAttack=createEntityMeleeAttack(entityFarmOptions,entityRoster,entityAutoEquip,{Catalog=entityFarmCatalog})
Window.EntityMeleeAttack=entityMeleeAttack
local entityFarm=createEntityFarm(entityFarmOptions,entityRoster,entityAutoEquip,entityMeleeAttack,{
    Notify=function(message) Window:Notify("Entity Farm",message) end,
    BeforeStart=function()
        if farmOptions.Enabled.Value then farmOptions.Enabled:SetValue(false) end
        if utilityOptions.Fly.Value then utilityOptions.Fly:SetValue(false) end
        if utilityOptions.Freecam.Value then utilityOptions.Freecam:SetValue(false) end
    end,
    MovementBlocked=function() return farmOptions.Enabled.Value or utilityOptions.Fly.Value or utilityOptions.Freecam.Value end,
})
Window.EntityFarm=entityFarm
local entityRenderer=createPlayerESP(entityOptions,{
    Name="AetherisEntityESP",Players=entityRoster,GetRoot=entityRoster.GetRoot,
    GetWeaponName=function(_,model) return entityRoster:Weapon(model) end,
})
local entityPreview=createESPPreview(Window,Tabs.Entities,entityOptions,{
    EntityPreview=true,PanelName="EntityESPPreview",Title="Entity ESP Preview",Subtitle="NPC  ?  Live model",
    AvatarFactory=function() return entityRoster:CreatePreviewModel() end,
    GetWeaponName=function() return entityRoster:Weapon(entityRoster.previewSource) end,
    GetSourceHumanoid=function()
        local model=entityRoster.previewSource
        return model and model:FindFirstChildOfClass("Humanoid")
    end,
})
Window.EntityESP=entityRenderer
Window.EntityESPPreview=entityPreview
Window.EntityRoster=entityRoster
entityOptions.Enabled:OnChanged(function(enabled) if not enabled then entityRenderer:Clear() end end)
entityOptions.Chams:OnChanged(function(enabled) if not enabled then entityRenderer:ClearHighlights() end end)

local chestRenderer = createPeliChestESP(chestOptions)
Window.PeliChestESP = chestRenderer
local peliFarm = createPeliFarm(farmOptions, chestRenderer)
Window.PeliFarm = peliFarm
local islandRenderer = createIslandESP(islandOptions)
Window.IslandESP = islandRenderer
Window.ESPPreview = espPreview
Window.PlayerESP = espRenderer
espOptions.Enabled:OnChanged(function(enabled) if not enabled then espRenderer:Clear() end end)
espOptions.Chams:OnChanged(function(enabled) if not enabled then espRenderer:ClearHighlights() end end)

local step = "AetherisGPO_" .. game:GetService("HttpService"):GenerateGUID(false)
run:BindToRenderStep(step,Enum.RenderPriority.Last.Value,function(dt)
    espPreview:Update(dt)
    espRenderer:Update(dt)
    entityRenderer:Update(dt)
    entityPreview:Update(dt)
    chestRenderer:Update()
    islandRenderer:Update()
end)
Window.gui.Destroying:Once(function()
    run:UnbindFromRenderStep(step)
    worldEffects:Destroy()
    playerMisc:Destroy()
    autoStats:Destroy()
    playerUtilities:Destroy()
    autoAds:Destroy()
    espPreview:Destroy()
    espRenderer:Destroy()
    entityRenderer:Destroy()
    entityPreview:Destroy()
    entityFarm:Destroy()
    entityMeleeAttack:Destroy()
    entityAutoEquip:Destroy()
    entityFarmCatalog:Destroy()
    entityRoster:Destroy()
    peliFarm:Destroy()
    chestRenderer:Destroy()
    islandRenderer:Destroy()
end)

buildSystemTabs(Tabs)
Window:LoadAutoloadConfig()

if getgenv and getgenv().AetherisGPOAutoRejoinResume then
    getgenv().AetherisGPOAutoRejoinResume=nil
    utilityOptions.AutoRejoin:SetValue(true)
end

local resume = getgenv and getgenv().AetherisGPOPeliResume
if type(resume) == "table" and resume.expires and resume.expires >= os.time() then
    getgenv().AetherisGPOPeliResume = nil
    peliFarm.visited = type(resume.visited) == "table" and resume.visited or {}
    farmOptions.Range:SetValue(tonumber(resume.radius) or 1000)
    farmOptions.Speed:SetValue(tonumber(resume.speed) or 40)
    farmOptions.ServerHop:SetValue(resume.serverHop==true)
    task.defer(function() if not Window.dead then farmOptions.Enabled:SetValue(true) end end)
end

return Window