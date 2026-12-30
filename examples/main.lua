-- Copy includes/GUI.lua and assets/web/gui.html into your server, then copy this
-- file and style-editor.lua into main.
local GUI = require("GUI")
local StyleEditor = require("style-editor")

-- The look of all windows. Leave it out for the normal one.
GUI.theme({ color = "#C62828", rounded = 1 })

local PRICE = 2

local shop = GUI.new("Buy ammo")
shop:text("money", "")
shop:slider("ammo", "How many?", 10, 500, function(view, value)
    view:set("price", "Price: $" .. value * PRICE)
end)
shop:text("price", "Price: $" .. 10 * PRICE)
shop:button("Buy", function(view, values)
    local price = values.ammo * PRICE
    if getPlayerMoney(view.player) < price then
        view:error("Not enough money")
        return
    end
    givePlayerMoney(view.player, -price)
    sendMessage(view.player, 0xFFFFFFFF, "You bought " .. values.ammo .. " ammo.")
    view:close()
end)
shop:button("Cancel")

registerCommand("shop", function(playerId)
    shop:open(playerId, { money = "You have $" .. getPlayerMoney(playerId) })
end)

-- Every player can have their own look.
local settings = GUI.new("Settings")
settings:choice("theme", "Theme", { "dark", "light", "glass", "classic" }, function(view, value)
    GUI.playerTheme(view.player, value)
end)
settings:button("Close")

registerCommand("settings", function(playerId)
    settings:open(playerId)
end)

-- Make your own look in the game and get the Lua code for it. On a real server, only let admins use this.
registerCommand("style", function(playerId)
    StyleEditor:open(playerId)
end)

addEventHandler("onPlayerConnect", function(playerId)
    setPlayerSpawnData(playerId, 23, 2495.0, -1687.0, 13.5, 0, 0, 0, 0, 0, 0, 0)
    spawnPlayer(playerId)
    setPlayerMoney(playerId, 500)
    sendMessage(playerId, 0xFFFFFFFF, "Type /shop, /settings or /style.")
end)
