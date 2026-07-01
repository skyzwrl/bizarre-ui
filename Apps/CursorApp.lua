local AppBase = require(script.Parent.AppBase)

local CursorApp = {}
CursorApp.__index = CursorApp
setmetatable(CursorApp, AppBase)

CursorApp.Declaration = {
	Name = "Cursor",
	RootName = "MouseCursor",
	Layer = "Cursor",
	Lazy = false,
	StartsOpen = true,
	CanStack = true,
	ClosesOnEscape = false,
	BlocksMovement = false,
}

function CursorApp.new()
	local self = AppBase.new(CursorApp.Declaration)
	setmetatable(self, CursorApp)
	return self
end

return CursorApp
