local UIState = {}
UIState.__index = UIState

function UIState.new()
	local self = setmetatable({}, UIState)

	self.CurrentScreen = nil
	self.ActiveLayer = nil
	self.MenuLocked = false
	self.SelectedItem = nil
	self.OpenApps = {}
	self.OpenOrder = {}

	return self
end

function UIState:IsOpen(name)
	return self.OpenApps[name] ~= nil
end

function UIState:SetOpen(name, declaration)
	if not self.OpenApps[name] then
		table.insert(self.OpenOrder, name)
	end

	self.OpenApps[name] = {
		Layer = declaration.Layer,
		BlocksMovement = declaration.BlocksMovement == true,
		ClosesOnEscape = declaration.ClosesOnEscape == true,
	}

	self.CurrentScreen = name
	self:Recalculate()
end

function UIState:SetClosed(name)
	self.OpenApps[name] = nil

	local index = table.find(self.OpenOrder, name)
	if index then
		table.remove(self.OpenOrder, index)
	end

	self.CurrentScreen = self.OpenOrder[#self.OpenOrder]
	self:Recalculate()
end

function UIState:GetOpenApps()
	local openApps = {}
	for _, name in self.OpenOrder do
		if self.OpenApps[name] then
			table.insert(openApps, name)
		end
	end
	return openApps
end

function UIState:GetTopClosable()
	for index = #self.OpenOrder, 1, -1 do
		local name = self.OpenOrder[index]
		local appState = self.OpenApps[name]
		if appState and appState.ClosesOnEscape then
			return name
		end
	end

	return nil
end

function UIState:Recalculate()
	self.MenuLocked = false
	self.ActiveLayer = nil

	for _, name in self.OpenOrder do
		local appState = self.OpenApps[name]
		if appState then
			self.ActiveLayer = appState.Layer
			if appState.BlocksMovement then
				self.MenuLocked = true
			end
		end
	end
end

return UIState
