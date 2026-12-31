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
    SingletonId = "AetherisExample",
})

local Tabs = {
    Home = Window:AddTab("Home", "house", "General"),
    Profiles = Window:AddTab("Profiles", "folder", "System"),
    Preferences = Window:AddTab("Preferences", "settings", "System"),
}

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
    Default = "Glacier",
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

return Window

