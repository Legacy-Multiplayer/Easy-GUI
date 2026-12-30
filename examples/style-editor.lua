-- The style editor: change a color or a size and see it at once. "Get the code" gives the finished Lua code.
local GUI = require("GUI")

local function mixed(from, to, part)
    local result = "#"
    for at = 2, 6, 2 do
        local a, b = tonumber(from:sub(at, at + 1), 16), tonumber(to:sub(at, at + 1), 16)
        result = result .. ("%02X"):format(math.floor(a + (b - a) * part + 0.5))
    end
    return result
end

-- The colors that a player sees now. What has no color of its own is matched to the main color or the background.
local function seen(theme)
    local function color(name, otherwise)
        local value = theme[name]
        if not value then return otherwise end
        if #value == 4 then value = value:gsub("%x", "%0%0") end
        return value:sub(1, 7):upper()
    end
    local main, back, text = color("color", "#F2B33D"), color("background", "#1B2A30"), color("text", "#F3EAD7")
    local dark = tonumber(back:sub(4, 5), 16) < 140
    return {
        color = main, background = back, text = text, titleBar = color("titleBar", main), button = color("button", main),
        button2 = color("button2", mixed(back, text, 0.13)), sliderFill = color("sliderFill", main), switchOn = color("switchOn", main),
        input = color("input", mixed(back, dark and "#000000" or "#FFFFFF", dark and 0.32 or 0.75)),
        row = color("row", mixed(back, text, 0.07)), border = color("border", mixed(back, text, 0.16)), error = color("error", "#C6372C"),
    }
end

local COLORS = { { "Main color", "color" }, { "Background", "background" }, { "Text", "text" }, { "Title bar", "titleBar" },
    { "Button", "button" }, { "Button 2", "button2" }, { "Input", "input" }, { "Slider", "sliderFill" }, { "Switch", "switchOn" },
    { "Rows", "row" }, { "Border", "border" }, { "Error", "error" } }
local SIZES = { { "Roundness", "rounded", 0, 5, 1 }, { "Border", "borderSize", 0, 1, 0.1 }, { "Width", "width", 40, 100, 56 },
    { "Text size", "fontSize", 1.4, 3.4, 2.1 }, { "Height of buttons and boxes", "partHeight", 3, 10, 5 },
    { "Space between", "spacing", 0, 4, 1.6 }, { "Space at the edge", "padding", 0, 6, 2.4 }, { "Shadow", "shadow", 0, 8, 3 },
    { "Dark behind", "dim", 0, 1, 0.35 } }

local names, keys = {}, {}
for i, color in ipairs(COLORS) do
    names[i] = color[1]
    keys[color[1]] = color[2]
end

local function change(view, name, value)
    GUI.playerTheme(view.player, { [name] = value })
end

local editor = GUI.new("Style editor", { style = { position = "left", width = 62, dim = 0 } })

local colors = editor:tab("Colors")
colors:choice("what", "What to change", names, function(view, value)
    view.what = keys[value]
    view:set("pick", { label = value, value = seen(GUI.getTheme(view.player))[view.what] })
end)
colors:color("pick", names[1], { style = { height = 18 } }, function(view, value)
    change(view, view.what or "color", value)
end)

local sizes = editor:tab("Sizes")
sizes:choice("scale", "Everything", { "0.8", "1", "1.2", "1.4" }, { value = "1" }, function(view, value)
    change(view, "scale", tonumber(value))
end)
for _, size in ipairs(SIZES) do
    sizes:slider(size[2], size[1], size[3], size[4], { step = size[4] <= 1 and 0.05 or 0.1 }, function(view, value)
        change(view, size[2], value)
    end)
end
sizes:switch("draggable", "Players can move windows", function(view, value) change(view, "draggable", value) end)
sizes:switch("resizable", "Players can pull the corner", function(view, value) change(view, "resizable", value) end)

local sample = editor:tab("Look")
sample:text("Your parts with this style:")
sample:input("demoInput", "Input", { placeholder = "Type here" })
sample:slider("demoSlider", "Slider", 0, 100, { value = 40 })
sample:switch("demoSwitch", "Switch", { value = true })
sample:list("demoList", { "Name", "Score" }, { { "Carl", 24 }, { "Sweet", 18 }, { "Ryder", 11 } }, { value = 1 })
sample:progress("demoBar", "Progress", 70)

local Editor = {}

-- Starts with what the player has now.
function Editor:open(playerId)
    local theme = GUI.getTheme(playerId)
    local now = { pick = seen(theme).color, scale = ("%.4g"):format(theme.scale or 1), draggable = theme.draggable ~= false,
        resizable = theme.resizable == true }
    for _, size in ipairs(SIZES) do now[size[2]] = theme[size[2]] or size[5] end
    return editor:open(playerId, now)
end

editor:button("Get the code", function(view)
    local lines = {}
    for name, value in pairs(GUI.getTheme(view.player)) do
        local text = type(value) == "string" and '"' .. value .. '"' or type(value) == "number" and ("%.4g"):format(value) or tostring(value)
        table.insert(lines, ("    %s = %s,"):format(name, text))
    end
    table.sort(lines)
    local code = "GUI.theme({\n" .. table.concat(lines, "\n") .. "\n})"
    print(code)
    local result = GUI.new("Your style", { onClose = function() Editor:open(view.player) end })
    result:input("code", "Copy this into your script", { lines = 10, max = 1000, value = code })
    result:text("It is also in the server window.")
    result:button("Back", function() Editor:open(view.player) end)
    result:open(view.player)
end)
editor:button("Start over", function(view)
    GUI.playerTheme(view.player, nil)
    Editor:open(view.player)
end)
editor:button("Close")

return Editor
