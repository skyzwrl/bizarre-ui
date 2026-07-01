local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ExtendedTrove = require(Shared.Packages:WaitForChild("ExtendedTrove"))

local AppBase = {}
AppBase.__index = AppBase

function AppBase.new(declaration)
	local self = setmetatable({}, AppBase)

	self.Declaration = declaration or {}
	self.Name = self.Declaration.Name or "App"
	self.Context = nil
	self.Root = nil
	self.Visible = false
	self._trove = ExtendedTrove.new("UIApp:" .. self.Name)

	return self
end

function AppBase:Init(context)
	self.Context = context
	self.Root = self:ResolveRoot()
	self:SetVisible(self.Declaration.StartsOpen == true)
end

function AppBase:ResolveRoot()
	local rootName = self.Declaration.RootName
	if not rootName then
		return nil
	end

	local root = self.Context.LayerManager:ResolveRoot(rootName, self.Declaration.Layer)
	if not root then
		warn("[UIApp] Missing root for app:", self.Name, rootName)
	end

	return root
end

function AppBase:SetVisible(visible)
	self.Visible = visible

	if not self.Root then
		return
	end

	local animator = self.Context and self.Context.Animator
	if animator and animator.SetVisible then
		animator.SetVisible(self.Root, visible)
	else
		if self.Root:IsA("LayerCollector") then
			self.Root.Enabled = visible
		elseif self.Root:IsA("GuiObject") then
			self.Root.Visible = visible
		end
	end
end

function AppBase:Open(_params)
	self:SetVisible(true)
end

function AppBase:Close(_reason)
	self:SetVisible(false)
end

function AppBase:Destroy()
	self._trove:Destroy()
end

return AppBase
