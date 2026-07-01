local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PoolManager = require(Shared.Framework.PoolManager)

local AppBase = require(script.Parent.AppBase)
local SettingsApp = {}
SettingsApp.__index = SettingsApp
setmetatable(SettingsApp, AppBase)

type SettingsApp = {
	Controller: {},
} & typeof(setmetatable({}, AppBase))

SettingsApp.Declaration = {
	Name = "Settings",
	RootName = "Settings",
	Layer = "Settings",
	Lazy = false,
	StartsOpen = false,
	CanStack = true,
	ClosesOnEscape = true,
	BlocksMovement = false,
}

function SettingsApp.new()
	local self = AppBase.new(SettingsApp.Declaration)
	setmetatable(self, SettingsApp)

	self.Controller = nil

	return self
end

function SettingsApp.Init(self: SettingsApp, context)
	AppBase.Init(self, context)
	self.Controller = PoolManager:GetClass("SettingsController")
end

function SettingsApp.Open(self: SettingsApp, params)
	AppBase.Open(self, params)
end

return SettingsApp
