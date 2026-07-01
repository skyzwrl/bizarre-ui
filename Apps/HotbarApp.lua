local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PoolManager = require(Shared.Framework:WaitForChild("PoolManager"))

local AppBase = require(script.Parent.AppBase)

local HotbarApp = {}
HotbarApp.__index = HotbarApp
setmetatable(HotbarApp, AppBase)

HotbarApp.Declaration = {
	Name = "Hotbar",
	RootName = "HUD",
	Layer = "HUD",
	Lazy = false,
	StartsOpen = true,
	CanStack = true,
	ClosesOnEscape = false,
	BlocksMovement = false,
}

function HotbarApp.new()
	local self = AppBase.new(HotbarApp.Declaration)
	setmetatable(self, HotbarApp)

	self.Controller = nil

	return self
end

function HotbarApp:Init(context)
	AppBase.Init(self, context)
	self.Controller = PoolManager:GetClass("HotbarController")
end

function HotbarApp:GetController()
	if not self.Controller then
		self.Controller = PoolManager:GetClass("HotbarController")
	end

	return self.Controller
end

function HotbarApp:Open(params)
	AppBase.Open(self, params)

	local controller = self:GetController()
	if controller and controller.ScreenGui then
		controller.ScreenGui.Enabled = true
	end
end

function HotbarApp:Close(reason)
	AppBase.Close(self, reason)

	local controller = self:GetController()
	if controller and controller.ScreenGui then
		controller.ScreenGui.Enabled = false
	end
end

function HotbarApp:Refresh()
	local controller = self:GetController()
	if controller and controller.RefreshAllSlots then
		controller:RefreshAllSlots()
	end
end

function HotbarApp:RefreshItems()
	local controller = self:GetController()
	if controller and controller.RefreshItemSlots then
		controller:RefreshItemSlots()
	end
end

return HotbarApp
