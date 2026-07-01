local TweenService = game:GetService("TweenService")

local UIAnimator = {}

local activeTweens = setmetatable({}, { __mode = "k" })

function UIAnimator.Tween(instance, tweenInfo, goals)
	local previous = activeTweens[instance]
	if previous then
		previous:Cancel()
	end

	local tween = TweenService:Create(instance, tweenInfo, goals)
	activeTweens[instance] = tween

	tween.Completed:Once(function()
		if activeTweens[instance] == tween then
			activeTweens[instance] = nil
		end
		tween:Destroy()
	end)

	tween:Play()
	return tween
end

function UIAnimator.Cancel(instance)
	local tween = activeTweens[instance]
	if tween then
		tween:Cancel()
		tween:Destroy()
		activeTweens[instance] = nil
	end
end

function UIAnimator.SetVisible(root, visible)
	if not root then
		return
	end

	if root:IsA("LayerCollector") then
		root.Enabled = visible
	elseif root:IsA("GuiObject") then
		root.Visible = visible
	end
end

return UIAnimator
