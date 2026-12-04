local Dora = require("Dora")

local reason = Dora.GodotNode.getUnsupportedReason()
assert(reason == "", reason)

local project = Dora.Path:getPath(Dora.Content:getFullPath("project.godot"))
local width, height = 1280, 720
local game = assert(
	Dora.GodotNode(project, "", width, height, 3),
	"Could not start Beacon & Beasts. See the Dora log."
)
game:addTo(Dora.Director.ui)

game:schedule(function()
	if game.lastError ~= "" then
		print("Godot error: " .. game.lastError)
		game:removeFromParent()
		return true
	end

	local size = Dora.View.size
	local scale = math.min(size.width / width, size.height / height)
	game.scaleX, game.scaleY = scale, scale
	return false
end)
