local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FrameworkFolder = Shared:WaitForChild("Framework")
local PoolManager = require(FrameworkFolder:WaitForChild("PoolManager"))
local Signal = require(Shared.Packages:WaitForChild("Signal"))

local ScreenConfig = require(script.Configs:WaitForChild("ScreenConfig"))
local UIState = require(script.State:WaitForChild("UIState"))
local UILayerManager = require(script.Controllers:WaitForChild("UILayerManager"))
local UIInputRouter = require(script.Controllers:WaitForChild("UIInputRouter"))
local UIAnimator = require(script.Controllers:WaitForChild("UIAnimator"))

local LocalPlayer = Players.LocalPlayer

local UIService = {}
UIService.__index = UIService

local function mergeConfig(baseConfig, declaration)
	local merged = {}

	for key, value in baseConfig or {} do
		if key ~= "Module" then
			merged[key] = value
		end
	end

	for key, value in declaration or {} do
		merged[key] = value
	end

	return merged
end

function UIService.StartClass()
	local self = PoolManager:GetPool("Player"):CreateClass(UIService, "UIService")

	self.Player = LocalPlayer
	self.PlayerGui = nil
	self.Apps = {}
	self.LoadedApps = {}
	self.State = UIState.new()
	self.Animator = UIAnimator
	self.Signals = {
		AppLoaded = Signal.new(),
		AppOpened = Signal.new(),
		AppClosed = Signal.new(),
		MenuLockChanged = Signal.new(),
	}

	UIService._instance = self
	return self
end

function UIService:Init()
	self.PlayerGui = self.Player:WaitForChild("PlayerGui")
	self.LayerManager = UILayerManager.new(self.PlayerGui, ScreenConfig.Layers)
	self.InputRouter = UIInputRouter.new(self)

	self._trove:Add("LayerManager", self.LayerManager, "Destroy")
	self._trove:Add("InputRouter", self.InputRouter, "Destroy")

	self:RegisterConfiguredApps()
	self.InputRouter:Start()
	self:OpenStartupApps()
end

function UIService:RegisterConfiguredApps()
	for _, appConfig in ScreenConfig.Apps do
		self:RegisterApp(appConfig)
	end
end

function UIService:HasApp(Name: string)
	if typeof(Name) ~= 'string' then
		return false
	end

	return self.Apps[Name] ~= nil
end

function UIService:RegisterApp(appConfig)
	assert(appConfig.Module, "[UIService] App config is missing Module")

	local appModule = require(appConfig.Module :: ModuleScript)
	local declaration = mergeConfig(appConfig, appModule.Declaration)
	local name = declaration.Name

	assert(name, "[UIService] App declaration is missing Name")

	if self.Apps[name] then
		warn("[UIService] Replacing existing app registration:", name)
	end

	self.Apps[name] = {
		Name = name,
		Module = appModule,
		ModuleScript = appConfig.Module,
		Declaration = declaration,
		Instance = nil,
	}

	if declaration.StartsOpen ~= true and declaration.RootName then
		local root = self.LayerManager:ResolveRoot(declaration.RootName, declaration.Layer)
		self.LayerManager:SetVisible(root, false)
	end

	if declaration.Lazy == false then
		self:LoadApp(name)
	end
end

function UIService:LoadApp(name)
	local record = self.Apps[name]
	if not record then
		warn("[UIService] Unknown app:", name)
		return nil
	end

	if record.Instance then
		return record.Instance
	end

	local app
	if type(record.Module.new) == "function" then
		app = record.Module.new(record.Declaration)
	else
		app = record.Module
	end

	record.Instance = app
	self.LoadedApps[name] = app

	if app.Init then
		app:Init({
			UIService = self,
			Player = self.Player,
			PlayerGui = self.PlayerGui,
			LayerManager = self.LayerManager,
			State = self.State,
			Animator = self.Animator,
			Config = record.Declaration,
		})
	end

	self.Signals.AppLoaded:Fire(name, app)
	return app
end

function UIService:OpenStartupApps()
	for name, record in self.Apps do
		if record.Declaration.StartsOpen then
			self:Open(name)
		end
	end
end

function UIService:Open(name, params)
	local record = self.Apps[name]
	if not record then
		warn("[UIService] Cannot open unknown app:", name)
		return false
	end

	local app = self:LoadApp(name)
	if not app then
		return false
	end

	local declaration = record.Declaration
	if not declaration.CanStack then
		self:CloseLayer(declaration.Layer, name)
	end

	if app.Open then
		app:Open(params)
	end

	local wasLocked = self.State.MenuLocked
	self.State:SetOpen(name, declaration)
	self.Signals.AppOpened:Fire(name, params)

	if wasLocked ~= self.State.MenuLocked then
		self.Signals.MenuLockChanged:Fire(self.State.MenuLocked)
	end

	return true
end

function UIService:Close(name, reason)
	local record = self.Apps[name]
	if not record then
		return false
	end

	local app = record.Instance
	if app and app.Close then
		app:Close(reason)
	end

	local wasLocked = self.State.MenuLocked
	self.State:SetClosed(name)
	self.Signals.AppClosed:Fire(name, reason)

	if wasLocked ~= self.State.MenuLocked then
		self.Signals.MenuLockChanged:Fire(self.State.MenuLocked)
	end

	return true
end

function UIService:Toggle(name, params)
	if self.State:IsOpen(name) then
		return self:Close(name, "Toggle")
	end

	return self:Open(name, params)
end

function UIService:CloseLayer(layerName, exceptName)
	if not layerName then
		return
	end

	for _, openName in self.State:GetOpenApps() do
		if openName ~= exceptName then
			local record = self.Apps[openName]
			if record and record.Declaration.Layer == layerName and not record.Declaration.CanStack then
				self:Close(openName, "LayerSwap")
			end
		end
	end
end

function UIService:CloseAll(reason)
	for _, openName in self.State:GetOpenApps() do
		self:Close(openName, reason or "CloseAll")
	end
end

function UIService:CloseTop(reason)
	local name = self.State:GetTopClosable()
	if not name then
		return false
	end

	return self:Close(name, reason or "CloseTop")
end

function UIService:GetScreen(name)
	return self:LoadApp(name)
end

function UIService:Destroy()
	for _, record in self.Apps do
		local app = record.Instance
		if app and app.Destroy then
			app:Destroy()
		end
	end

	for _, signal in self.Signals do
		signal:Destroy()
	end

	self._trove:Destroy()
end

return UIService
