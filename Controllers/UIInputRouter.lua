local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local UIInputRouter = {}
UIInputRouter.__index = UIInputRouter

local CLOSE_TOP_ACTION = "UIService_CloseTop"
local CLOSE_DEBOUNCE = 0.12

function UIInputRouter.new(uiService)
	local self = setmetatable({}, UIInputRouter)

	self.UIService = uiService
	self.Started = false
	self.InputConnection = nil
	self.LastCloseAt = 0

	return self
end

function UIInputRouter:CloseTop(reason)
	local now = os.clock()
	if now - self.LastCloseAt < CLOSE_DEBOUNCE then
		return false
	end

	self.LastCloseAt = now
	return self.UIService:CloseTop(reason) == true
end

function UIInputRouter:Start()
	if self.Started then
		return
	end

	self.Started = true

	ContextActionService:BindAction(CLOSE_TOP_ACTION, function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end

		if self:CloseTop("Escape") then
			return Enum.ContextActionResult.Sink
		end

		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)

	self.InputConnection = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			self:CloseTop("Escape")
		end
	end)
end

function UIInputRouter:Destroy()
	if not self.Started then
		return
	end

	ContextActionService:UnbindAction(CLOSE_TOP_ACTION)
	if self.InputConnection then
		self.InputConnection:Disconnect()
		self.InputConnection = nil
	end
	self.Started = false
end

return UIInputRouter
