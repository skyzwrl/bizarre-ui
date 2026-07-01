local UIValidator = {}

local warned = {}

local function joinPath(path)
	return table.concat(path or {}, ".")
end

local function warnOnce(appName, message)
	local key = tostring(appName) .. ":" .. message
	if warned[key] then
		return
	end

	warned[key] = true
	warn(string.format("[UIValidator] %s - %s", tostring(appName), message))
end

function UIValidator.GetPath(root, path)
	local current = root
	for _, name in ipairs(path or {}) do
		if not current then
			return nil
		end
		current = current:FindFirstChild(name)
	end
	return current
end

function UIValidator.RequirePath(appName, root, path)
	if not root then
		warnOnce(appName, "missing root while resolving " .. joinPath(path))
		return nil
	end

	local instance = UIValidator.GetPath(root, path)
	if not instance then
		warnOnce(appName, "missing UI path " .. root:GetFullName() .. "." .. joinPath(path))
	end
	return instance
end

function UIValidator.RequireIsA(appName, root, path, className)
	local instance = UIValidator.RequirePath(appName, root, path)
	if not instance then
		return nil
	end

	if not instance:IsA(className) then
		warnOnce(appName, string.format("%s expected %s, got %s", instance:GetFullName(), className, instance.ClassName))
		return nil
	end

	return instance
end

function UIValidator.RequireGuiObject(appName, root, path)
	return UIValidator.RequireIsA(appName, root, path, "GuiObject")
end

return UIValidator
