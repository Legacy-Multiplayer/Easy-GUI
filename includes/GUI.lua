-- Easy-GUI, windows for players: build them line by line, give every button its own function.
--
--     local GUI = require("GUI")
--
--     local shop = GUI.new("Buy ammo")
--     shop:slider("ammo", "How many?", 10, 500)
--     shop:button("Buy", function(view, values)
--         sendMessage(view.player, 0xFFFFFFFF, "You bought " .. values.ammo)
--         view:close()
--     end)
--     shop:open(playerId)

local VIEW = 64001                  -- web view ID of the window
local ZINDEX = 100
local PAGE = "web/gui.html"      -- in the assets folder
local MAX_VALUES = 30               -- a web page can send 32 values at once
local RETRY_SECONDS = 8

---A color is text like "#C62828", or "#C62828CC" to see through it. Sizes are in percent of the screen height.
---@class GUI.Theme
---@field color? string main color; everything that has no color of its own is matched to it
---@field background? string
---@field text? string
---@field label? string
---@field border? string
---@field titleBar? string
---@field titleText? string
---@field titleSize? number
---@field titleAlign? "left"|"center"|"right"
---@field button? string the first button
---@field buttonHover? string
---@field buttonPressed? string
---@field buttonText? string
---@field buttonBorder? string
---@field buttonDisabled? string
---@field buttonRounded? number
---@field button2? string all other buttons
---@field button2Hover? string
---@field button2Pressed? string
---@field button2Text? string
---@field button2Border? string
---@field input? string
---@field inputHover? string
---@field inputText? string
---@field inputBorder? string
---@field inputFocus? string
---@field inputRounded? number
---@field slider? string
---@field sliderFill? string
---@field sliderKnob? string
---@field sliderRounded? number
---@field switchOn? string
---@field switchOff? string
---@field switchKnob? string
---@field switchRounded? number
---@field progress? string
---@field progressFill? string
---@field progressRounded? number
---@field row? string rows of lists, options and cards
---@field rowHover? string
---@field rowText? string
---@field rowSelected? string
---@field rowSelectedText? string
---@field rowBorder? string
---@field rowRounded? number
---@field tab? string
---@field tabHover? string
---@field tabText? string
---@field tabSelected? string
---@field tabSelectedText? string
---@field tabRounded? number
---@field group? string
---@field groupText? string
---@field groupBorder? string
---@field groupRounded? number
---@field imageRounded? number
---@field line? string
---@field error? string
---@field errorText? string
---@field scrollbar? string
---@field rounded? number corners of everything that has no number of its own
---@field borderSize? number border of the window
---@field partBorderSize? number border of buttons, boxes and rows
---@field width? number
---@field padding? number
---@field spacing? number
---@field font? string a font name, or a font file in the assets folder
---@field fontSize? number
---@field bold? boolean
---@field shadow? number
---@field opacity? number 0 to 1
---@field dim? number how dark the game behind the window gets, 0 to 1
---@field position? "center"|"left"|"right"|"top"|"bottom"
---@field logo? string a picture in the assets folder, shown in the title bar
---@field animation? boolean
---@field scale? number everything bigger or smaller, 1 is normal
---@field partHeight? number height of buttons, boxes, tabs and rows; sliders and switches grow with it
---@field height? number height of the window; without it the window fits what is inside
---@field draggable? boolean players can move the window by its title bar, true if you leave it out
---@field resizable? boolean players can pull the corner to change the size, false if you leave it out

---The look of one part. Names of GUI.Theme work here too.
---@class GUI.Style : GUI.Theme
---@field hover? string
---@field pressed? string
---@field selected? string
---@field selectedText? string
---@field focus? string
---@field fill? string
---@field knob? string
---@field disabled? string
---@field size? number text size, 1 is normal
---@field italic? boolean
---@field align? "left"|"center"|"right"
---@field margin? number
---@field css? string your own CSS

---@class GUI.Options
---@field name? string
---@field style? string|GUI.Style a name from GUI.style, or a table
---@field value? string|number|boolean what it starts with
---@field hidden? boolean
---@field disabled? boolean
---@field hint? string small text below it
---@field placeholder? string input, number
---@field password? boolean input
---@field max? number input: most letters
---@field lines? integer input: a box with more than one line
---@field step? number number, slider
---@field prefix? string slider
---@field suffix? string slider
---@field search? boolean list
---@field perRow? integer cards
---@field folded? boolean group

---@alias GUI.Value string|number|boolean|nil
---@alias GUI.OnChange fun(view: GUI.View, value: any)
---@alias GUI.OnPress fun(view: GUI.View, values: table<string, any>)
---@alias GUI.Extra GUI.Options|string|function

local GUI = {}

-- ---------------------------------------------------------------------------------------------------------- styles

local COLOR, SIZE, FRACTION, SCALE, TEXT, FLAG = "color", "size", "fraction", "scale", "text", "flag"
local SIDES = { left = true, center = true, right = true }
local PLACES = { left = true, center = true, right = true, top = true, bottom = true }

local THEME = {}
for name in ([[color background text label border titleBar titleText button buttonHover buttonPressed buttonText buttonBorder
    buttonDisabled button2 button2Hover button2Pressed button2Text button2Border input inputHover inputText inputBorder
    inputFocus slider sliderFill sliderKnob switchOn switchOff switchKnob progress progressFill row rowHover rowText
    rowSelected rowSelectedText rowBorder tab tabHover tabText tabSelected tabSelectedText group groupText groupBorder line
    error errorText scrollbar]]):gmatch("%w+") do THEME[name] = COLOR end
for name in ([[titleSize buttonRounded inputRounded sliderRounded switchRounded progressRounded rowRounded tabRounded
    groupRounded imageRounded rounded borderSize partBorderSize width height partHeight padding spacing fontSize shadow]]):gmatch("%w+") do
    THEME[name] = SIZE
end
THEME.opacity, THEME.dim = FRACTION, FRACTION
THEME.font, THEME.logo = TEXT, TEXT
THEME.bold, THEME.animation, THEME.draggable, THEME.resizable = FLAG, FLAG, FLAG, FLAG
THEME.scale = SCALE
THEME.titleAlign, THEME.position = SIDES, PLACES

local STYLE = { size = SIZE, margin = SIZE, italic = FLAG, align = SIDES, css = TEXT }
for name in ("hover pressed selected selectedText focus fill knob disabled"):gmatch("%w+") do STYLE[name] = COLOR end
for name, kind in pairs(THEME) do STYLE[name] = STYLE[name] or kind end

local THEMES = {
    dark = { background = "#1B2A30", text = "#F3EAD7", color = "#F2B33D" },
    light = { background = "#F4F6F7", text = "#1F2D33", color = "#1F7A8C", shadow = 2 },
    glass = { background = "#0E181CB3", text = "#FFFFFF", color = "#5BC8E8", titleBar = "#FFFFFF14", titleText = "#FFFFFF",
        border = "#FFFFFF33", rounded = 2, dim = 0.15 },
    classic = { background = "#000000CC", text = "#D8DEE6", color = "#4A6FA5", titleBar = "#000000", titleText = "#FFFFFF",
        rounded = 0, shadow = 0, dim = 0 },
}

-- How many letters have to change to turn one word into the other.
local function distance(a, b)
    a, b = a:lower(), b:lower()
    local row = {}
    for j = 0, #b do row[j] = j end
    for i = 1, #a do
        local corner = row[0]
        row[0] = i
        for j = 1, #b do
            local cost = a:byte(i) == b:byte(j) and 0 or 1
            corner, row[j] = row[j], math.min(row[j] + 1, row[j - 1] + 1, corner + cost)
        end
    end
    return row[#b]
end

local function unknown(what, name, known)
    local best, least = nil, 4
    for other in pairs(known) do
        local far = distance(tostring(name), other)
        if far < least or (far == least and best and other < best) then
            best, least = other, far
        end
    end
    return ('unknown %s "%s"%s'):format(what, tostring(name), best and (', did you mean "%s"?'):format(best) or "")
end

local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isColor(value)
    if type(value) ~= "string" then return false end
    local digits = value:match("^#(%x+)$")
    return digits ~= nil and (#digits == 3 or #digits == 6 or #digits == 8)
end

-- Says what is wrong with a style, or nothing.
local function wrongStyle(style, known)
    if type(style) ~= "table" then
        return "a style must be a table"
    end
    for name, value in pairs(style) do
        local kind = known[name]
        if not kind then
            return unknown("style", name, known)
        elseif value ~= false then -- false goes back to the normal look
            if kind == COLOR and not isColor(value) then
                return ('%s must be a color like "#C62828"'):format(name)
            elseif kind == SIZE and not (finite(value) and value >= 0 and value <= 1000) then
                return name .. " must be a number from 0 to 1000"
            elseif kind == FRACTION and not (finite(value) and value >= 0 and value <= 1) then
                return name .. " must be a number from 0 to 1"
            elseif kind == SCALE and not (finite(value) and value >= 0.5 and value <= 3) then
                return name .. " must be a number from 0.5 to 3"
            elseif kind == TEXT and type(value) ~= "string" then
                return name .. " must be text"
            elseif kind == FLAG and type(value) ~= "boolean" then
                return name .. " must be true or false"
            elseif type(kind) == "table" and not kind[value] then
                return unknown(name, value, kind)
            end
        end
    end
end

local function copy(from)
    local result = {}
    for name, value in pairs(from) do result[name] = value end
    return result
end

-- Puts the second style on top of the first.
local function mix(under, over)
    local result = copy(under or {})
    for name, value in pairs(over or {}) do
        if value == false and type(STYLE[name]) == "string" and STYLE[name] ~= FLAG then
            result[name] = nil
        else
            result[name] = value
        end
    end
    return result
end

-- A look on top of another one: a new main color or background also replaces the colors that were made to go with the
-- old one. A police window with a blue color is blue, whatever title bar the rest of the server has.
local MATCHED = {
    color = "titleBar titleText button buttonHover buttonPressed buttonText buttonBorder inputFocus sliderFill switchOn "
        .. "progressFill rowSelected rowSelectedText",
    background = "text label border button2 button2Hover button2Pressed button2Text button2Border buttonDisabled input inputHover "
        .. "inputText inputBorder slider sliderKnob switchOff progress row rowHover rowText rowBorder tab tabHover tabText "
        .. "tabSelected tabSelectedText group groupText groupBorder line scrollbar",
}

local function layer(under, over)
    under = copy(under)
    for main, names in pairs(MATCHED) do
        if over and over[main] then
            for name in names:gmatch("%w+") do under[name] = nil end
        end
    end
    return mix(under, over)
end

local globalTheme, playerThemes, styles = {}, {}, {} -- playerThemes[playerId] = { alone, theme }

local function readTheme(theme, level)
    if type(theme) == "string" then
        if not THEMES[theme] then error(unknown("theme", theme, THEMES), level + 1) end
        return THEMES[theme]
    end
    local wrong = wrongStyle(theme, THEME)
    if wrong then error(wrong, level + 1) end
    return copy(theme)
end

local function readStyle(style, level)
    if style == nil or style == false then return nil end
    if type(style) == "string" then
        if not styles[style] then error(unknown("style", style, styles), level + 1) end
        return styles[style]
    end
    local wrong = wrongStyle(style, STYLE)
    if wrong then error(wrong, level + 1) end
    return copy(style)
end

-- ----------------------------------------------------------------------------------------------- talking to the page

-- How many letters a UTF-8 text has, or nil if it is broken. The server has no utf8 library.
local function letters(text)
    if not text:find("[\128-\255]") then return #text end
    local count, at = 0, 1
    while at <= #text do
        local first = text:byte(at)
        local more = first < 128 and 0 or first >= 194 and first < 224 and 1 or first >= 224 and first < 240 and 2
            or first >= 240 and first < 245 and 3
        if not more or not text:find("^" .. ("[\128-\191]"):rep(more), at + 1) then return nil end
        count, at = count + 1, at + 1 + more
    end
    return count
end

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local function encode(value)
    local kind = type(value)
    if kind == "string" then
        if not letters(value) then
            value = value:gsub("[\128-\255]", "?")
        end
        return '"' .. value:gsub('[%c"\\]', function(letter)
            return ESCAPES[letter] or ("\\u%04x"):format(letter:byte())
        end) .. '"'
    elseif kind == "number" then
        if not finite(value) then return "null" end
        return math.type(value) == "integer" and tostring(value) or ("%.14g"):format(value)
    elseif kind == "boolean" then
        return tostring(value)
    elseif kind == "table" then
        local out = {}
        if #value > 0 or next(value) == nil then
            for i, item in ipairs(value) do out[i] = encode(item) end
            return "[" .. table.concat(out, ",") .. "]"
        end
        for name, item in pairs(value) do
            if type(item) ~= "function" then
                table.insert(out, encode(tostring(name)) .. ":" .. encode(item))
            end
        end
        return "{" .. table.concat(out, ",") .. "}"
    end
    return "null"
end

local function call(playerId, name, ...)
    local values = table.pack(...)
    for i = 1, values.n do values[i] = encode(values[i]) end
    return executeWebViewJS(playerId, VIEW, ("W.%s(%s)"):format(name, table.concat(values, ",")))
end

-- ----------------------------------------------------------------------------------------------------------- parts

local COMMON = { name = true, style = true, value = true, hidden = true, disabled = true, hint = true }
local custom = {} -- [type] = { file, check }

local function oneOf(field)
    return function(part, index)
        index = math.tointeger(index)
        if index and part[field][index] ~= nil then return index end
    end
end

local function inRange(part, value)
    value = finite(value) and value or part.min
    value = math.min(math.max(value, part.min), part.max)
    if part.step > 0 then
        value = math.min(part.min + math.floor((value - part.min) / part.step + 0.5) * part.step, part.max)
    end
    return math.tointeger(value) or value
end

local function hasRange(part)
    if not (finite(part.min) and finite(part.max) and part.min <= part.max) then
        return "min and max must be numbers, and min cannot be above max"
    elseif not (finite(part.step) and part.step >= 0) then
        return "step must be a number"
    end
end

-- For each type: what set(name, x) changes, the settings it knows, what is wrong with it, and how an answer is read.
-- Nothing that comes from a player's page is used before read() has checked it.
local TYPES = {
    text = { main = "text", text = true },
    image = { main = "image", image = true },
    line = {},
    space = { size = true },
    button = { main = "text", text = true },
    progress = { main = "value", label = true,
        wrong = function(part)
            if not (finite(part.value) and part.value >= 0 and part.value <= 100) then return "a progress goes from 0 to 100" end
        end },
    input = { main = "value", label = true, placeholder = true, password = true, max = true, lines = true,
        wrong = function(part)
            local most = math.tointeger(part.max)
            if not most or most < 1 or most > 1000 then return "max must be from 1 to 1000 letters" end
        end,
        read = function(part, value)
            if type(value) ~= "string" then return "" end
            local length = letters(value)
            if not length or length > part.max or value:find(part.lines and "[%z\1-\8\11-\31]" or "%c") then return "" end
            return value
        end },
    number = { main = "value", label = true, min = true, max = true, step = true, placeholder = true, wrong = hasRange, read = inRange },
    slider = { main = "value", label = true, min = true, max = true, step = true, prefix = true, suffix = true,
        wrong = hasRange, read = inRange },
    switch = { main = "value", label = true, read = function(_, value) return value == true end },
    color = { main = "value", label = true,
        wrong = function(part) if not (isColor(part.value) and #part.value == 7) then return 'value must be a color like "#C62828"' end end,
        read = function(part, value)
            return isColor(value) and #value == 7 and value:upper() or part.value
        end },
    choice = { main = "value", label = true, options = true, lists = "options", read = oneOf("options") },
    list = { main = "value", columns = true, rows = true, search = true, lists = "rows", read = oneOf("rows") },
    cards = { main = "value", cards = true, perRow = true, lists = "cards", read = oneOf("cards") },
    custom = { main = "value", custom = true, data = true,
        read = function(part, value)
            local kind = type(value)
            if kind == "string" and #value > 1024 or kind == "number" and not finite(value) or kind == "table" then value = nil end
            local check = custom[part.custom].check
            if check then return check(value, part.data) end
            return value
        end },
    row = {},
    group = { main = "title", title = true, folded = true },
    tab = { main = "title", title = true },
}
local HOLDS = { row = true, group = true, tab = true }

-- A choice is known by its text in Lua and by its number on the page.
local function fromPage(part, value)
    local result = TYPES[part.type].read(part, value)
    if part.type == "choice" then
        return part.options[result or 1]
    end
    return result
end

local function toPage(part, value)
    if part.type == "choice" then
        for index, option in ipairs(part.options) do
            if option == value then return index end
        end
        return 1
    end
    return value
end

local function checkPart(part, level)
    local kind = TYPES[part.type]
    if kind.lists and (type(part[kind.lists]) ~= "table" or part.type == "choice" and #part[kind.lists] == 0) then
        error(("%s needs a list of %s"):format(part.type, kind.lists), level + 1)
    end
    local wrong = kind.wrong and kind.wrong(part)
    if wrong then
        error(("%s%s: %s"):format(part.type, part.name and ' "' .. part.name .. '"' or "", wrong), level + 1)
    end
end

-- Puts settings into a part. The rest of what a part function gets can be in any order: a function, a table of
-- settings, or the name of a style.
local function apply(part, settings, level)
    local kind = TYPES[part.type]
    for name, value in pairs(settings) do
        if name == "style" then
            part.style = readStyle(value, level + 1)
        elseif name ~= "read" and name ~= "wrong" and name ~= "main" and name ~= "lists" and (COMMON[name] or kind[name]) then
            part[name] = value
        else
            local known = {}
            for other in pairs(COMMON) do known[other] = true end
            for other, use in pairs(kind) do if use == true then known[other] = true end end
            error(unknown("setting", name, known) .. (" (%s)"):format(part.type), level + 1)
        end
    end
end

-- ------------------------------------------------------------------------------------------------ building a window

---@class GUI.Container
local Container = {}
Container.__index = Container

local function add(self, kind, part, ...)
    local root = self.root
    part.type = kind

    local extras = table.pack(...)
    for i = 1, extras.n do
        local extra = extras[i]
        if type(extra) == "function" then
            part.callback = extra
        elseif type(extra) == "string" then
            part.style = readStyle(extra, 3)
        elseif type(extra) == "table" then
            apply(part, extra, 3)
        elseif extra ~= nil then
            error(("%s cannot use %s here"):format(kind, tostring(extra)), 3)
        end
    end
    checkPart(part, 3)

    if part.name ~= nil then
        if type(part.name) ~= "string" then error("a name must be text", 3) end
        if root.names[part.name] and kind ~= "button" then
            error(('there are two parts with the name "%s"'):format(part.name), 3)
        end
    end
    if TYPES[kind].read then
        if not part.name then error(kind .. " needs a name", 3) end
        root.count = root.count + 1
        if root.count > MAX_VALUES then
            error(("a window can have %d parts that players fill in"):format(MAX_VALUES), 3)
        end
        part.field = root.count
    end

    table.insert(root.all, part)
    part.id = #root.all
    if part.name and not root.names[part.name] then root.names[part.name] = part.id end
    table.insert(self.parts, part.id)

    if HOLDS[kind] then
        part.parts = {}
        return setmetatable({ root = root, parts = part.parts }, Container)
    end
end

---Text to read. With a name it can be changed later: text("price", "$20").
---@param name string? leave it out for text that never changes: text("Hello") or text("Hello", { style = "big" })
---@param text? string|GUI.Options
---@param ... GUI.Extra
function Container:text(name, text, ...)
    if text == nil or type(text) == "table" then
        add(self, "text", { text = tostring(name) }, text, ...)
    else
        add(self, "text", { name = name, text = tostring(text) }, ...)
    end
end

---A picture from the assets folder. Register it with registerAsset first.
---@param name string? leave it out for a picture that never changes: image("img/gun.png")
---@param image? string|GUI.Options
---@param ... GUI.Extra
function Container:image(name, image, ...)
    if image == nil or type(image) == "table" then
        add(self, "image", { image = name }, image, ...)
    else
        add(self, "image", { name = name, image = image }, ...)
    end
end

---A line between two parts.
---@param ... GUI.Extra
function Container:line(...)
    add(self, "line", {}, ...)
end

---Some empty space.
---@param size? number
function Container:space(size)
    add(self, "space", { size = size or 2 })
end

---A button. Without a function it closes the window. Buttons that follow each other share a line.
---@param text string also its name, if you don't give one in the settings
---@param onPress? GUI.OnPress
---@param ... GUI.Extra
function Container:button(text, onPress, ...)
    add(self, "button", { name = text, text = text }, onPress, ...)
end

---A box to type text.
---@param name string
---@param label? string
---@param ... GUI.Extra
function Container:input(name, label, ...)
    add(self, "input", { name = name, label = label, value = "", max = 128 }, ...)
end

---A box to type a number. Without min it starts at 0, so nobody can send a negative amount.
---@param name string
---@param label? string
---@param min? number
---@param max? number
---@param ... GUI.Extra
function Container:number(name, label, min, max, ...)
    add(self, "number", { name = name, label = label, min = min or 0, max = max or 1000000000, step = 1 }, ...)
end

---@param name string
---@param label? string
---@param min number
---@param max number
---@param ... GUI.Extra
function Container:slider(name, label, min, max, ...)
    add(self, "slider", { name = name, label = label, min = min, max = max, step = 1 }, ...)
end

---On or off.
---@param name string
---@param label? string
---@param ... GUI.Extra
function Container:switch(name, label, ...)
    add(self, "switch", { name = name, label = label, value = false }, ...)
end

---Pick a color. The value is text like "#C62828".
---@param name string
---@param label? string
---@param ... GUI.Extra
function Container:color(name, label, ...)
    add(self, "color", { name = name, label = label, value = "#FFFFFF" }, ...)
end

---Pick one of a few options. The value is the option itself.
---@param name string
---@param label? string
---@param options (string|number)[]
---@param ... GUI.Extra
function Container:choice(name, label, options, ...)
    add(self, "choice", { name = name, label = label, options = options }, ...)
end

---Rows with columns. The value is the number of the picked row, or nil.
---@param name string
---@param columns? string[]
---@param rows (string|number)[][]
---@param ... GUI.Extra
function Container:list(name, columns, rows, ...)
    add(self, "list", { name = name, columns = columns, rows = rows }, ...)
end

---Pictures with a text and a price. The value is the number of the picked card, or nil.
---@param name string
---@param cards { image?: string, text?: string, price?: string }[]
---@param ... GUI.Extra
function Container:cards(name, cards, ...)
    add(self, "cards", { name = name, cards = cards, perRow = 3 }, ...)
end

---A bar from 0 to 100.
---@param name string
---@param label? string
---@param value? number
---@param ... GUI.Extra
function Container:progress(name, label, value, ...)
    add(self, "progress", { name = name, label = label, value = value or 0 }, ...)
end

---Your own type, made with GUI.addType.
---@param kind string
---@param name string
---@param data? table what your page gets
---@param ... GUI.Extra
function Container:custom(kind, name, data, ...)
    if not custom[kind] then error(unknown("type", kind, custom), 2) end
    add(self, "custom", { name = name, custom = kind, data = data or {} }, ...)
end

---Parts next to each other: local row = window:row() row:input(...) row:button(...)
---@param ... GUI.Extra
---@return GUI.Container
function Container:row(...)
    return add(self, "row", {}, ...)
end

---A box around parts. With a title, players can fold it.
---@param title? string
---@param ... GUI.Extra
---@return GUI.Container
function Container:group(title, ...)
    return add(self, "group", { title = title }, ...)
end

---A page of the window. Tabs that follow each other are shown as one set of pages.
---@param title string
---@param ... GUI.Extra
---@return GUI.Container
function Container:tab(title, ...)
    return add(self, "tab", { title = title }, ...)
end

---@class GUI.GUI : GUI.Container
local Built = setmetatable({}, { __index = Container })
Built.__index = Built

---@class GUI.Settings
---@field style? string|GUI.Style
---@field closable? boolean false: no X and no Esc, for windows they must answer
---@field onClose? fun(view: GUI.View) when the player closes it with X or Esc

---Start a new window. Make it once, then open it for as many players as you like.
---@param title string
---@param settings? GUI.Settings
---@return GUI.GUI
function GUI.new(title, settings)
    settings = settings or {}
    local known = { style = true, closable = true, onClose = true }
    for name in pairs(settings) do
        if not known[name] then error(unknown("setting", name, known), 2) end
    end
    local style = readStyle(settings.style, 2)
    local self = setmetatable({ title = tostring(title or ""), style = style, closable = settings.closable ~= false,
        onClose = settings.onClose, all = {}, names = {}, parts = {}, count = 0 }, Built)
    self.root = self
    return self
end

-- ------------------------------------------------------------------------------------------------- an open window

---A window that is open for one player.
---@class GUI.View
---@field player integer
local View = {}
View.__index = View

local players = {}  -- [playerId] = { ready, asked, view }
local lastToken = math.random(1, 1000000)

local function newToken()
    lastToken = lastToken + 1
    return lastToken
end

local function pagePart(part)
    local out = {}
    for name, value in pairs(part) do out[name] = value end
    out.callback = nil
    out.live = part.callback ~= nil and part.type ~= "button" or nil
    out.value = toPage(part, part.value)
    if part.type == "custom" then out.file = custom[part.custom].file end
    return out
end

local function playerLook(playerId)
    local own = playerThemes[playerId]
    if not own then return globalTheme end
    return own.alone and own.theme or layer(globalTheme, own.theme)
end

local function themeOf(view)
    return layer(playerLook(view.player), view.look)
end

local function show(playerId)
    local view = players[playerId].view
    local list = {}
    for id, part in ipairs(view.list) do list[id] = pagePart(part) end
    call(playerId, "show", { token = view.token, title = view.heading, closable = view.closable, theme = themeOf(view),
        list = list, parts = view.parts, error = view.problem })
end

local function current(view)
    local state = players[view.player]
    return state ~= nil and state.view == view
end

local function change(view, name, changes, level)
    local id = view.names[name]
    if not id then
        error(unknown("part", name, view.names), level + 1)
    end
    local part = view.list[id]
    local kind = TYPES[part.type]
    if type(changes) ~= "table" then
        if not kind.main then error(part.type .. " has nothing to change here", level + 1) end
        changes = { [kind.main] = changes }
    end

    local new = {}
    for field, value in pairs(part) do new[field] = value end
    apply(new, changes, level + 1)
    if changes.name ~= nil then new.name = part.name end
    if kind.lists and changes[kind.lists] and changes.value == nil then new.value = nil end
    checkPart(new, level + 1)
    view.list[id] = new

    -- A click on the old rows must not count for the new ones.
    if kind.lists and changes[kind.lists] then
        view.token = newToken()
    end
    return new, changes.value ~= nil or (kind.lists and changes[kind.lists] ~= nil) or false
end

---Is it still the window this player sees?
---@return boolean
function View:isOpen()
    return current(self)
end

---Change a part while the window is open.
---@param name string
---@param changes GUI.Value|GUI.Options a new text or value, or a table: { text = "Sold", disabled = true, style = "danger" }
function View:set(name, changes)
    if not current(self) then return end
    local part, reset = change(self, name, changes, 2)
    if players[self.player].ready then
        call(self.player, "set", self.token, pagePart(part), reset)
    end
end

---Change the title.
---@param title string
function View:title(title)
    if not current(self) then return end
    self.heading = tostring(title)
    if players[self.player].ready then call(self.player, "title", self.heading) end
end

---Show an error in the window. It goes away when the player changes something or presses a button.
---@param text string? nil removes it
function View:error(text)
    if not current(self) then return end
    self.problem = text and tostring(text) or nil
    if players[self.player].ready then call(self.player, "error", self.problem) end
end

---Change the look of this window for this player.
---@param style string|GUI.Style
function View:style(style)
    if not current(self) then return end
    self.look = mix(self.look, readStyle(style, 2))
    if players[self.player].ready then call(self.player, "theme", themeOf(self)) end
end

---Close it.
function View:close()
    if current(self) then GUI.close(self.player) end
end

local function createPage(playerId)
    destroyWebView(playerId, VIEW)
    local made = createWebView(playerId, VIEW, "asset://" .. PAGE, 0, 0, 1, 1, true, ZINDEX)
    players[playerId] = players[playerId] or {}
    players[playerId].ready, players[playerId].asked = false, os.time()
    return made
end

local function focus(playerId, on)
    setWebViewVisible(playerId, VIEW, on)
    setWebViewFocus(playerId, VIEW, on, on, false)
    togglePlayerCursor(playerId, on)
end

---Show the window to a player. It replaces the one that is open.
---@param playerId integer
---@param changes? table<string, GUI.Value|GUI.Options> what is different for this player: { price = "$20" }
---@return GUI.View? view nil if the player is not there
function Built:open(playerId, changes)
    local view = setmetatable({ player = playerId, token = newToken(), heading = self.title, look = self.style,
        closable = self.closable, onClose = self.onClose, names = self.names, parts = self.parts, list = {}, seen = 0 }, View)
    for id, part in ipairs(self.all) do view.list[id] = part end
    for name, change_ in pairs(changes or {}) do change(view, name, change_, 2) end

    if not players[playerId] and not createPage(playerId) then
        players[playerId] = nil
        return nil
    end
    players[playerId].view = view
    if players[playerId].ready then show(playerId) end
    focus(playerId, true)
    return view
end

---Close the window of a player.
---@param playerId integer
---@return boolean closed false if nothing was open
function GUI.close(playerId)
    local state = players[playerId]
    if not state or not state.view then return false end
    state.view = nil
    if state.ready then call(playerId, "hide") end
    setWebViewFocus(playerId, VIEW, false, false, false)
    togglePlayerCursor(playerId, false)
    -- The page stays loaded, so the next window opens at once. It gets a moment to clear itself first.
    createTimer(function()
        if players[playerId] == state and not state.view then setWebViewVisible(playerId, VIEW, false) end
    end, 300, false)
    return true
end

---The window a player has open, or nil.
---@param playerId integer
---@return GUI.View?
function GUI.current(playerId)
    return players[playerId] and players[playerId].view
end

-- ------------------------------------------------------------------------------------------------- for all windows

local function refresh(playerId)
    local state = players[playerId]
    if state and state.view and state.ready then call(playerId, "theme", themeOf(state.view)) end
end

---The look of all windows: "dark", "light", "glass", "classic", or a table. A table changes only what is in it.
---@param theme "dark"|"light"|"glass"|"classic"|GUI.Theme
function GUI.theme(theme)
    local new = readTheme(theme, 2)
    globalTheme = type(theme) == "string" and new or mix(globalTheme, new)
    for playerId in pairs(players) do refresh(playerId) end
end

---The look of all windows of one player. It goes on top of GUI.theme and lasts until they leave.
---@param playerId integer
---@param theme "dark"|"light"|"glass"|"classic"|GUI.Theme|nil nil goes back to the look everybody has
function GUI.playerTheme(playerId, theme)
    if theme == nil then
        playerThemes[playerId] = nil
    else
        local new = readTheme(theme, 2)
        local own = playerThemes[playerId] or { theme = {} }
        if type(theme) == "string" then
            own = { alone = true, theme = new } -- a whole look, so nothing of the common one shines through
        else
            own = { alone = own.alone, theme = mix(own.theme, new) }
        end
        playerThemes[playerId] = own
    end
    refresh(playerId)
end

---The settings of a player's windows, for example to save them. Without a player: the ones everybody has.
---@param playerId? integer
---@return GUI.Theme theme only what was set; give it back to GUI.playerTheme or GUI.theme
function GUI.getTheme(playerId)
    return copy(playerId and playerLook(playerId) or globalTheme)
end

---Give a style a name, to use it on any part or window.
---@param name string
---@param style GUI.Style
function GUI.style(name, style)
    if type(name) ~= "string" then error("a style needs a name", 2) end
    styles[name] = readStyle(style, 2)
end

---A text with an OK button.
---@param playerId integer
---@param title string
---@param text string
---@param onOk? fun(view: GUI.View)
---@return GUI.View?
function GUI.message(playerId, title, text, onOk)
    local window = GUI.new(title, { onClose = onOk })
    window:text(text)
    window:button("OK", function(view)
        view:close()
        if onOk then onOk(view) end
    end)
    return window:open(playerId)
end

---A question with Yes and No.
---@param playerId integer
---@param text string
---@param onYes fun(view: GUI.View)
---@param onNo? fun(view: GUI.View)
---@return GUI.View?
function GUI.confirm(playerId, text, onYes, onNo)
    local window = GUI.new(text, { onClose = onNo })
    for _, answer in ipairs({ { "Yes", onYes }, { "No", onNo } }) do
        window:button(answer[1], function(view)
            view:close()
            if answer[2] then answer[2](view) end
        end)
    end
    return window:open(playerId)
end

local started = false

---Make your own type from an HTML file in assets/web. See the README for what the page gets and sends.
---@param name string
---@param file string for example "wheel.html" for assets/web/wheel.html
---@param check? fun(value: any, data: table): any gets what the page sent and returns what is allowed
function GUI.addType(name, file, check)
    custom[name] = { file = file, check = check }
    if started then registerAsset("web/" .. file, false) end
end

-- ---------------------------------------------------------------------------------------------------------- events

-- The view that a message from a page is about, or nil if it is about an older one.
local function answered(playerId, token)
    local state = players[playerId]
    local view = state and state.ready and state.view
    return view and view.token == token and view or nil
end

addEvent("gui:ready", true)
addEventHandler("gui:ready", function(playerId)
    local state = players[playerId]
    if not state then return end
    state.ready = true
    if state.view then show(playerId) end
end)

addEvent("gui:change", true)
addEventHandler("gui:change", function(playerId, token, number, id, value)
    local view = answered(playerId, token)
    local part = view and view.list[id]
    if not part or not part.callback or not part.field or part.disabled or part.hidden then return end
    -- Messages can overtake each other: only the newest one counts.
    if type(number) ~= "number" or number <= view.seen then return end
    view.seen = number
    view.problem = nil
    part.callback(view, fromPage(part, value))
end)

addEvent("gui:press", true)
addEventHandler("gui:press", function(playerId, token, id, ...)
    local view = answered(playerId, token)
    if not view then return end
    view.problem = nil

    if id == 0 then
        if view.closable then
            view:close()
            if view.onClose then view.onClose(view) end
        end
        return
    end

    local button = view.list[id]
    if not button or button.type ~= "button" or button.disabled or button.hidden then return end
    if not button.callback then
        view:close()
        return
    end

    local sent, values = { ... }, {}
    for _, part in ipairs(view.list) do
        if part.field then values[part.name] = fromPage(part, sent[part.field]) end
    end
    button.callback(view, values)
end)

local function start()
    started = true
    if registerAsset(PAGE, false) <= 0 then
        print("[GUI] missing file: assets/" .. PAGE)
    end
    for name, kind in pairs(custom) do
        if registerAsset("web/" .. kind.file, false) <= 0 then
            print(('[GUI] missing file for type "%s": assets/web/%s'):format(name, kind.file))
        end
    end
    -- Ask again if a page did not load, for example because its file was still on the way.
    createTimer(function()
        for playerId, state in pairs(players) do
            if state.view and not state.ready and os.time() - state.asked >= RETRY_SECONDS then
                createPage(playerId)
                focus(playerId, true)
            end
        end
    end, 2000, true)
end

addEventHandler("onMainScriptInit", start)
addEventHandler("onScriptInit", start)
addEventHandler("onPlayerDisconnect", function(playerId)
    players[playerId], playerThemes[playerId] = nil, nil
end)

return GUI
