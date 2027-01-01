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

local ShootingOptions = {}
local Shooting = Tabs.Shooting:AddLeftSection("Shooting", "crosshair")
Shooting:AddLabel("Settings only - no gameplay integration")

ShootingOptions.AutoGreen = Shooting:AddToggle("AutoGreen", {
    Text = "Auto Green",
    Default = false,
})
ShootingOptions.AutoShoot = Shooting:AddToggle("AutoShoot", {
    Text = "Auto Shoot",
    Default = false,
})
ShootingOptions.AutoShootWhenOpen = Shooting:AddToggle("AutoShootWhenOpen", {
    Text = "Auto Shoot When Open",
    Default = false,
})
ShootingOptions.InstantShot = Shooting:AddToggle("InstantShot", {
    Text = "Instant Shot",
    Default = false,
})
ShootingOptions.AntiContest = Shooting:AddToggle("AntiContest", {
    Text = "Anti Contest",
    Default = false,
})

local Finishing = Tabs.Shooting:AddLeftSection("Finishing", "target")
ShootingOptions.AutoLayup = Finishing:AddToggle("AutoLayup", {
    Text = "Auto Layup",
    Default = false,
})
ShootingOptions.DunkAssist = Finishing:AddToggle("DunkAssist", {
    Text = "Dunk Assist",
    Default = false,
})

local Timing = Tabs.Shooting:AddRightSection("Timing", "clock")
ShootingOptions.AutomaticPingCalibration = Timing:AddToggle("AutomaticPingCalibration", {
    Text = "Automatic Ping Calibration",
    Default = false,
})
ShootingOptions.CustomReleaseTiming = Timing:AddToggle("CustomReleaseTiming", {
    Text = "Custom Release Timing",
    Default = false,
})
ShootingOptions.ReleaseOffset = Timing:AddSlider("ReleaseOffset", {
    Text = "Release offset",
    Min = -250,
    Max = 250,
    Default = 0,
    Increment = 1,
    Suffix = " ms",
})

Window.ShootingOptions = ShootingOptions

Tabs.Home:BuildHome()
buildSystemTabs(Tabs)
Window:LoadAutoloadConfig()

return Window
