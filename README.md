# Easy-GUI

Windows for your players: shops, logins, settings, menus. Build them line by line in Lua and give every button its own
function. No HTML needed, and they work on PC and Android.

![A shop](docs/shop.png)

```lua
local GUI = require("GUI")

local shop = GUI.new("Buy ammo")

shop:slider("ammo", "How many?", 10, 500, function(view, value)
    view:set("price", "Price: $" .. value * 2)
end)
shop:text("price", "Price: $20")

shop:button("Buy", function(view, values)
    sendMessage(view.player, 0xFFFFFFFF, "You bought " .. values.ammo .. " ammo")
    view:close()
end)
shop:button("Close")

registerCommand("shop", function(playerId)
    shop:open(playerId)
end)
```

Make a window once and open it for as many players as you like.

On phones, every window finds the size that fits the screen:

![The same kind of window on a phone](docs/phone.jpg)

## Install

With LMP:

```text
lmp install Legacy-Multiplayer/Easy-GUI:v1.0.0
```

Or by hand, copy these two files into your server folder:

```text
includes/GUI.lua
assets/web/gui.html
```

## Parts

| | |
| --- | --- |
| ![Boxes, options, slider and switch](docs/boxes.png) | ![Pictures, progress and groups](docs/pictures.png) |
| ![A list with search](docs/list.png) | ![Cards](docs/cards.png) |

| Part | What it is | Its value |
| --- | --- | --- |
| `window:text(name?, text)` | Text | |
| `window:image(name?, file)` | A picture from the assets folder | |
| `window:button(text, onPress)` | A button. Without a function it closes the window | |
| `window:input(name, label)` | A box to type text | text |
| `window:number(name, label, min, max)` | A box to type a number | number |
| `window:slider(name, label, min, max)` | Drag to pick a number | number |
| `window:switch(name, label)` | On or off | `true` or `false` |
| `window:choice(name, label, options)` | Pick one of a few | the option |
| `window:list(name, columns, rows)` | Rows with columns, with a search box when it is long | number of the row, or `nil` |
| `window:cards(name, cards)` | Pictures with `image`, `text` and `price` | number of the card, or `nil` |
| `window:color(name, label)` | Pick a color | text like `"#C62828"` |
| `window:progress(name, label, value)` | A bar from 0 to 100 | |
| `window:line()` and `window:space(size)` | A line, or some empty space | |

These hold other parts. Use what they return like a window:

| Part | What it is |
| --- | --- |
| `window:row()` | Parts next to each other |
| `window:group(title)` | A box around parts that players can fold |
| `window:tab(title)` | A page of the window |

```lua
local row = shop:row()
row:input("code", "Code")
row:button("Use", onUse)
```

After these, you can add a function, a table with settings and the name of a style, in any order:

```lua
login:input("password", "Password", { password = true, max = 32 })
shop:button("Delete", onDelete, "danger")
```

| Setting | For |
| --- | --- |
| `value`, `style`, `hidden`, `disabled`, `hint`, `name` | every part |
| `password`, `max`, `lines`, `placeholder` | `input` |
| `step` | `number`, `slider` |
| `prefix`, `suffix` | `slider` |
| `search` | `list` |
| `perRow` | `cards` |
| `folded` | `group` |

A function on `input`, `number`, `slider`, `switch`, `color`, `choice`, `list` or `cards` runs when the player changes it. It
gets the `view` and the new value. The function of a button gets the `view` and all values by name.

## An open window

`window:open(playerId, changes?)` returns the `view`, the window of that one player.

| | |
| --- | --- |
| `view.player` | The player's ID |
| `view:set(name, value)` | Change a part: `view:set("price", "$50")` or `view:set("Buy", { disabled = true })` |
| `view:error(text)` | Show an error |
| `view:title(text)` | Change the title |
| `view:style(style)` | Change the look of this window |
| `view:close()` | Close it |
| `view:isOpen()` | Is it still open? |

| | |
| --- | --- |
| `GUI.new(title, settings?)` | A new window. Settings: `style`, `closable = false` (no X and no Esc), `onClose` |
| `GUI.message(playerId, title, text, onOk?)` | A text with an OK button |
| `GUI.confirm(playerId, text, onYes, onNo?)` | A question with Yes and No |
| `GUI.current(playerId)` | The open `view`, or `nil` |
| `GUI.close(playerId)` | Close what is open |

## The look

| One window with its own color | A style editor made with this include |
| --- | --- |
| ![Police computer](docs/police.png) | ![Style editor](docs/style-editor.png) |

Most servers only need one color. Everything else is matched to it.

```lua
GUI.theme({ color = "#C62828" })                          -- everybody
GUI.theme("classic")                                      -- or dark, light, glass
GUI.playerTheme(playerId, { scale = 1.3 })                -- one player, until they leave
GUI.new("Police", { style = { color = "#2F6FED" } })      -- one window
shop:button("Buy", onBuy, { style = { background = "#2E7D32" } }) -- one part
```

If two of them change the same thing, the lower one in this list wins. `false` takes a setting back.

`GUI.style("danger", { background = "#B3261E" })` gives a style a name, to use on any part.
`GUI.getTheme(playerId)` returns the look of a player, for example to save it with their account.

| | |
| --- | --- |
| Main colors | `color`, `background`, `text`, `label`, `border`, `error` |
| Sizes | `scale`, `width`, `height`, `partHeight`, `fontSize`, `titleSize`, `padding`, `spacing` |
| Shape | `rounded`, `borderSize`, `partBorderSize`, `shadow`, `opacity` |
| GUI | `position` (`center`, `left`, `right`, `top`, `bottom`), `draggable`, `resizable`, `dim`, `font`, `logo`, `titleAlign`, `animation` |
| One part | `background`, `hover`, `pressed`, `selected`, `text`, `border`, `fill`, `knob`, `size`, `bold`, `italic`, `align`, `width`, `height`, `margin`, `rounded`, `css` |

Every piece also has its own name, such as `titleBar`, `button`, `button2`, `inputBorder`, `sliderFill` or `rowSelected`.
They are all listed at the top of [`GUI.lua`](includes/GUI.lua), and your editor suggests them while you type.

Sizes are in percent of the screen height, so a window looks the same on every screen. The `width` of a part is in percent of
the window. Colors are `"#C62828"`, or `"#C62828CC"` to see through them.

Pictures, fonts and logos are files in your assets folder. Register them with `registerAsset` when the server starts.

## Your own part

```lua
GUI.addType("wheel", "wheel.html", function(value, data)
    return data.items[value] and value or nil
end)

window:custom("wheel", "prize", { items = { "$100", "$500" } })
```

The page is `assets/web/wheel.html`. It gets `{ gui: "data", data, value, theme }` as a message, and sends its value with
`parent.postMessage({ value }, "*")`. The function checks what came in and returns what is allowed.

## Good to know

- Values are checked on the server. A number is always between `min` and `max`, and a choice is always one of your options. A
  `number` without `min` starts at 0, so nobody can send a negative amount.
- Still check things like money yourself when a button is pressed.
- A player has one window at a time. Opening another one replaces it.
- A window can have 30 parts that players fill in.
- Use it from one script of your server. It uses web view 64001.
- Wrong names are errors that tell you what you probably meant.

There is a small gamemode in [`examples`](examples), with the style editor from the picture above: type `/style`, make your
look and copy the Lua code.

## License

[MIT](LICENSE)
