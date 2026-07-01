local Apps = script.Parent.Parent.Apps

local ScreenConfig = {}

ScreenConfig.Layers = {
	{ Name = "HUD", DisplayOrder = 10, ZIndex = 10 },
	{ Name = "Menu", DisplayOrder = 20, ZIndex = 20 },
	{ Name = "Cursor", DisplayOrder = 30, ZIndex = 30 },
	{ Name = "Settings", DisplayOrder = 21, ZIndex = 21 },
}

ScreenConfig.Apps = {
	{ Module = Apps.HotbarApp },
	{ Module = Apps.CursorApp },
	{ Module = Apps.InventoryApp },
	{ Module = Apps.SettingsApp },
}

return ScreenConfig
