local UILayerManager = {}
UILayerManager.__index = UILayerManager

local ROOT_GUI_NAME = "MainUI"

local function configureLayerCollector(root, displayOrder)
	root.ResetOnSpawn = false
	root.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	if root:IsA("ScreenGui") and displayOrder then
		root.DisplayOrder = displayOrder
	end
end

function UILayerManager.new(playerGui, layers)
	local self = setmetatable({}, UILayerManager)

	self.PlayerGui = playerGui
	self.LayerConfigs = {}
	self.LayerOrder = layers or {}
	self.RootGui = self:CreateRootGui()
	self.Layers = {}

	self:CreateLayers(self.LayerOrder)

	return self
end

function UILayerManager:CreateRootGui()
	local rootGui = self.PlayerGui:FindFirstChild(ROOT_GUI_NAME)
	if not rootGui or not rootGui:IsA("ScreenGui") then
		rootGui = Instance.new("ScreenGui")
		rootGui.Name = ROOT_GUI_NAME
		rootGui.Parent = self.PlayerGui
	end

	configureLayerCollector(rootGui, 20)
	rootGui.IgnoreGuiInset = false
	rootGui.Enabled = true

	return rootGui
end

function UILayerManager:CreateLayers(layers)
	for index, layerConfig in layers do
		self.LayerConfigs[layerConfig.Name] = layerConfig

		local layer = self.RootGui:FindFirstChild(layerConfig.Name .. "Layer")
		if not layer then
			layer = Instance.new("Frame")
			layer.Name = layerConfig.Name .. "Layer"
			layer.Parent = self.RootGui
		end

		layer.BackgroundTransparency = 1
		layer.BorderSizePixel = 0
		layer.ClipsDescendants = false
		layer.Size = UDim2.fromScale(1, 1)
		layer.Position = UDim2.fromScale(0, 0)
		layer.ZIndex = layerConfig.ZIndex or index
		layer.LayoutOrder = layerConfig.ZIndex or index
		layer.Visible = true

		self.Layers[layerConfig.Name] = layer
	end
end

function UILayerManager:GetLayer(layerName)
	return self.Layers[layerName or "Menu"] or self.Layers.Menu
end

function UILayerManager:GetLayerConfig(layerName)
	return self.LayerConfigs[layerName or "Menu"] or self.LayerConfigs.Menu or {}
end

function UILayerManager:ResolveRoot(rootName, layerName)
	if not rootName then
		return nil
	end

	local root = self.PlayerGui:FindFirstChild(rootName)
	if not root then
		local layer = self:GetLayer(layerName)
		if layer then
			root = layer:FindFirstChild(rootName, true)
		end
	end

	if not root then
		root = self.RootGui:FindFirstChild(rootName, true)
	end

	if root then
		self:ApplyLayer(root, layerName)
	end

	return root
end

function UILayerManager:ApplyLayer(root, layerName)
	local layerConfig = self:GetLayerConfig(layerName)

	if root:IsA("LayerCollector") then
		configureLayerCollector(root, layerConfig.DisplayOrder)
		return root
	end

	if root:IsA("GuiObject") then
		local layer = self:GetLayer(layerName)
		if layer and root.Parent ~= layer then
			root.Parent = layer
		end

		root.ZIndex = layerConfig.ZIndex or root.ZIndex
	end

	return root
end

function UILayerManager:SetVisible(root, visible)
	if not root then
		return
	end

	if root:IsA("LayerCollector") then
		root.Enabled = visible
	elseif root:IsA("GuiObject") then
		root.Visible = visible
	end
end

function UILayerManager:Destroy()
	table.clear(self.Layers)
	table.clear(self.LayerConfigs)
end

return UILayerManager
