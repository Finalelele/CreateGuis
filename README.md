# CreateGuis
Official updated version
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Finalelele/CreateGuis/refs/heads/main/GuisTest.lua?t="..tick()))()
```

Version with testing updates
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Finalelele/CreateGuis/refs/heads/main/Guis.lua?t="..tick()))()
```

Customizable, animated windows for Roblox: **Info Gui** (draggable window with lines and toggles, optional resize grip, position and size memory), **Info Text Gui** (billboard text above an object) and **Radar** (top-down radar with targets, visible zone and world view).

> **Notes**
> - Every key accepts both `PascalCase` and `camelCase` (`Title` / `title`, `AutoSize` / `autoSize`, `enabled` / `Enabled`).
> - Parameters shown as `a|b|c` mean you have to pick one of the listed values.
> - Windows are shown and hidden with `SetParameter({Visible = true|false})`. There is no `:Visible()` method.
> - `SavePos` and `:SetParameter({SavePos = ...})` use executor file functions (`isfile`, `readfile`, `writefile`, `delfile`). The data is stored in `FinaleScrGuiPositions.json`.

## Loading

```lua
local Guis = loadstring(game:HttpGet("https://raw.githubusercontent.com/Finalelele/CreateGuis/refs/heads/main/Guis.lua?t="..tick()))()
```

`Guis` contains `createInfoGui`, `createInfoText`, `createRadar` and `Presets`.

---

# Info Gui

## How to create info gui

Short example:

```lua
local InfoGui = Guis.createInfoGui({
	Name = "InfoGui",
	Title = "Example",
	Size = {x = 200, y = 500},
	Scale = 1,
	AutoSize = {enabled = true},
	SavePos = {enabled = true, id = "InfoGui"},
	Position = UDim2.new(0.05, 0, 0.15, 0),
	Lines = {
		{id = "example", text = {text = "example text"}},
	}
})
```

### Parameters

```lua
Name         = string                       (window core name, used by Reload), default: "CustomWindow"
Title        = string                       (text in the title bar), default: "Window"
Reload       = true|false                   (if true, a window with the same Name that already exists is destroyed
                                             when a new one is created), default: true
Visible      = true|false                   (show the window on creation; use SetParameter to change later), default: true
Size         = UDim2.new(...) or {x = number, y = number}
                                            (window size in pixels, x = width):
                                             - with AutoSize: y is the MAX height, the window grows with its content
                                             - with CustomSize enabled: the actual window size, changed by the grip
                                            default: {x = 200, y = 500}
Scale        = number                       (UI scale of the whole window), default: 1
Position     = UDim2.new(...) or {x = number, y = number}
                                            (window position; {x, y} are pixel offsets),
                                            default: UDim2.new(0.05, 0, 0.15, 0)
TextSize     = number                       (lines text size, title is TextSize + 2), default: 14
TweenTime    = number                       (seconds, window resize and fade animations), default: 0.22
Collapsed    = true|false                   (start collapsed; a saved collapsed state overrides it), default: false

AutoSize = {
	enabled            = true|false         (window fits its content), default: true
	side               = see the list below (direction the window grows to), default: "down"
	WindowEdge         = true|false         (extend the window to the screen edge in the direction(s) of `side`:
	                                         down = height, right = width, down-right = both), default: false
	WindowEdgeWithSize = true|false         (with WindowEdge: never extend past Size, only up to the screen edge), default: false
}

CustomSize = true|false  or  {              (manual resize with a grip, see "Resize grip (CustomSize)")
	enabled = true|false                    (turn the grip on), default: false
	corner  = "bottom-right"|"bottom-left"|"top-right"|"top-left"
	                                        (corner where the grip hangs outside the window), default: "bottom-right"
}

SavePos = {
	enabled = true|false                    (remember and restore the window state), default: false
	id      = string                        (unique id of the saved entry, required for saving)
}

Lines        = { line, line, ... }          (see "Line parameters" below)
Defaults     = { ... }                      (values new lines start with, see "Defaults for lines")
CustomWindow = { ... }                      (colors / style, see "CustomWindow styling and presets")
```

### AutoSize sides

`side` is one of these values, or two directions joined by `-` in any order (`right-down` and `down-right` are the same):

```lua
"down"  "up"  "left"  "right"
"down-left"  "down-right"  "up-left"  "up-right"
```

A pair of opposite directions (`left-right`, `up-down`) is not valid: the window falls back to vertical auto size.

A window that grows `left` or `up` is kept on the screen: if its growth would move it past an edge, the position is shifted back (only the position changes, not the size).

### Resize grip (CustomSize)

With `CustomSize.enabled = true` a thin line bent by 90 degrees (an "⌟" shape) hangs outside the window corner you choose. Drag it to resize the window. The opposite corner stays where it is. When you change `corner` on a running window, the line moves around the window like a snake: it straightens, travels along the edge and bends again at the new corner.

- AutoSize and WindowEdge stop working while CustomSize is on, so the size you set is kept.
- Turning CustomSize on in an open window keeps the size the window has at that moment, including a size chosen by AutoSize. If the window is collapsed, its last expanded size is used.
- The window's anchor is set to the top-left corner. Position values are top-left offsets.
- The grip is hidden while the window is collapsed. Resizing is not possible while collapsed.
- The grip looks like a piece of the window: the same background color, the same vertical gradient and the same thin outline (colors come from `Background` and `Border` of `CustomWindow`, sampled at the height where each part of the line is). When you hover or hold it, it only gets wider.
- The size is saved with `SavePos` (when CustomSize is on) and restored on the next creation.

### Defaults for lines

`Defaults` sets the values every NEW line starts with, so you do not have to repeat them in each line. A value written in the line itself always wins over `Defaults`. Lines that already exist are not changed.

```lua
local InfoGui = Guis.createInfoGui({
	Title = "Example",
	Defaults = {
		outlineColor = Color3.fromRGB(0, 0, 0),  -- text outline color of new lines
		outlineSize = 1,                          -- text outline thickness of new lines
		imageOn = 131404694292521,                -- knob image of new toggles while ON
	},
	Lines = {
		{id = "a", text = {text = "black outline by default"}},
		{id = "b", text = {text = "own outline", outlineSize = 3}},                 -- own value wins
		{id = "c", text = {text = "toggle"}, toggle = {value = false}},             -- also gets imageOn
	},
})
```

Keys on the first level of `Defaults`:

```lua
-- text of the line:
color, font, outlineColor, outlineSize
-- toggle of the line (used only by lines that have a toggle = {...}):
imageOn, imageOff, enabledColor, disabledColor, side
-- explicit tables, when a key name is ambiguous (outlineColor of the toggle track, for example):
text   = {color = ..., font = ..., outlineColor = ..., outlineSize = ...}
toggle = {imageOn = ..., imageOff = ..., enabledColor = ..., disabledColor = ..., outlineColor = ..., side = ...}
```

`outlineColor` and `outlineSize` on the first level belong to the TEXT. Use `toggle = {outlineColor = ...}` for the toggle track.

Change the defaults any time with `InfoGui:SetParameter({Defaults = {...}})`. Only the given keys change, and `false` removes the default of a key: `InfoGui:SetParameter({Defaults = {outlineSize = false}})`.

### Line parameters

```lua
Lines = {
	{
		id = "example 1",                   -- string (unique id, used to change/remove this line)

		text = {                            -- string or table. {text = "..."} is the same as "..."
			text = "example text",          -- string (line text), default: ""
			color = Color3.fromRGB(255, 255, 255),  -- Color3 (text color), default: LineText color
			font = Enum.Font.GothamMedium,  -- Enum.Font (text font), default: Enum.Font.GothamMedium
			outlineColor = Color3.fromRGB(255, 255, 255), -- Color3 (text outline color), default: white
			outlineSize = 1,                -- number|false (text outline thickness), default: none
		},

		order = 1,                          -- number|false (position in the list. Lines without order
		                                    -- fill the free positions in creation order. false = reset)

		toggle = {                          -- optional: adds a pill toggle to the line
			value = false,                  -- true|false (current state), default: false
			side = "right",                 -- "left"|"right" (toggle position), default: "right"
			callback = function(value) end, -- function (called on click with the new value)
			enabledColor = Color3.fromRGB(70, 140, 255),  -- Color3 (alias: color), default: accent color
			disabledColor = Color3.fromRGB(40, 45, 62),   -- Color3, default: dark gray
			outlineColor = Color3.fromRGB(88, 95, 120),   -- Color3 (track outline, both states)
			imageOn = 131404694292521,      -- string|number (knob image while the toggle is ON), default: none
			imageOff = "rbxassetid://0",    -- string|number (knob image while the toggle is OFF), default: none
		},
	},
}
```

Knob images: a number or a string of digits is turned into `rbxassetid://<id>`, so `imageOn = 131404694292521` and `imageOn = "rbxassetid://131404694292521"` are the same. Invalid values (`0`, `nil`, text without digits such as `"ыоывраоарвы"`) show the default toggle knob.

Minimal line with a toggle:

```lua
{id = "example toggle", text = {text = "example text"}, toggle = {value = false, callback = function(value) print(value) end}}
```

## How to change info gui

### Reading lines

`GetLines()` returns a copy of every line in display order. Each copy has `id`, `text`, `order` and `toggle` (when the line has one). Changing a copy does not change the window: use `SetLine` to change a line and `RemoveLine` to remove it.

```lua
local lines = InfoGui:GetLines()
-- lines = {
--     {id = "example 1", text = {text = "example text 1", color = ...}, order = 1},
--     {id = "example 2", text = {text = "Hello World", color = ...}, order = 2, toggle = {value = false, ...}},
-- }

for _, line in ipairs(lines) do
    if line.text.text == "Hello World" then
        InfoGui:SetLine({id = line.id, text = {color = Color3.fromRGB(255, 0, 0)}})  -- change this line
        -- or: InfoGui:RemoveLine(line.id)                                           -- remove this line
    end
end
```

### Window parameters

Every window change goes through `:SetParameter`. Several keys can be changed in one call.

```lua
InfoGui:SetParameter({Visible = true|false})            -- show / hide the window (animated)
InfoGui:SetParameter({Collapsed = true|false})          -- collapse / expand (animated)
InfoGui:SetParameter({Title = "example"})               -- title text
InfoGui:SetParameter({Size = {x = 250, y = 400}})       -- size (UDim2 or {x, y}); with CustomSize it sets the real size
InfoGui:SetParameter({Scale = 1.2})                     -- scale (animated)
InfoGui:SetParameter({Position = UDim2.new(0.5, 0, 0.5, 0)}) -- position (UDim2 or {x, y})
InfoGui:SetParameter({TextSize = 16})                   -- text size
InfoGui:SetParameter({TweenTime = 0.3})                 -- animation time
InfoGui:SetParameter({Title = "example", Scale = 1.1})  -- several keys at once
```

### CustomSize on the fly

```lua
InfoGui:SetParameter({CustomSize = {enabled = true, corner = "top-left"}}) -- turn on, choose corner
InfoGui:SetParameter({CustomSize = {enabled = false}})                    -- turn off, AutoSize works again
InfoGui:SetParameter({CustomSize = {corner = "bottom-left"}})             -- change corner only
InfoGui:SetParameter({CustomSize = true})                                 -- shorthand: enabled, corner kept
InfoGui:SetParameter({CustomSize = false})
```

Turning the grip on keeps the window where it is and at its current size (top-left corner stays in place). Turning it off returns the anchor from `AutoSize.side` and AutoSize works again.

### SavePos on the fly

```lua
InfoGui:SetParameter({SavePos = {enabled = true, id = "InfoGui"}})  -- start saving; the window writes its CURRENT state, it does NOT load an old one
InfoGui:SetParameter({SavePos = {enabled = false}})                  -- stop saving, the file is not changed
InfoGui:SetParameter({SavePos = {id = "other_id"}})                  -- save to a new entry from now on; the old entry stays in the file
```

### Lines

```lua
InfoGui:SetLine({id = "example", text = {text = "new text"}})           -- creates the line or updates only the given fields
InfoGui:SetLine({
	{id = "example 1", text = {text = "example text 1"}},
	{id = "example 2", text = {text = "example text 2"}},
})                                                                       -- several lines at once
InfoGui:SetLine({color = Color3.fromRGB(255, 255, 255)})                 -- no id: applies the fields to ALL existing lines
InfoGui:SetLine({id = "example toggle", toggle = {value = true}})        -- changes toggle state from code (callback is NOT called)
```

```lua
InfoGui:RemoveLine("example")                  -- remove one line by id
InfoGui:RemoveLine("line1", "line2", "line3")   -- remove several lines at once
InfoGui:RemoveLine()                            -- remove ALL lines
InfoGui:GetLines()                              -- returns a list of line copies (see "Reading lines")
```

### AutoSize

```lua
InfoGui:SetAutoSize({enabled = true|false})
InfoGui:SetAutoSize({side = "down"|"up"|"left"|"right"|"down-left"|"down-right"|"up-left"|"up-right"})
InfoGui:SetAutoSize({WindowEdge = true|false})
InfoGui:SetAutoSize({WindowEdgeWithSize = true|false})
```

### Other functions

```lua
InfoGui:IsVisible()        -- returns true|false
InfoGui:Toggle()           -- switch between collapsed and expanded
InfoGui:IsCollapsed()      -- returns true|false
InfoGui:SetCustomWindow({...})    -- change style on the fly (smooth color transitions), see CustomWindow section
InfoGui:ApplyPreset(Guis.Presets.Red) -- same as :SetCustomWindow
InfoGui:Remove()           -- destroy the window
```

---

# Info Text Gui

Billboard text attached to a part / model / attachment. Great for ESP.

## How to create info text gui

Short example:

```lua
local InfoText = Guis.createInfoText({
	Name = "InfoText",
	Center = workspace.ExamplePart,
	Offset = Vector3.new(0, 3, 0),
	TextSize = 20,
	Visible = true,
	ShowWindow = false,
	Width = {auto = true, size = 300},
	ConstantSize = {enabled = false},
	Lines = {
		{id = "example", text = {text = "example text"}},
	}
})
```

### Parameters

```lua
Name         = string                       (billboard name), default: "GhostRoomESP"
Center       = Model|BasePart|Attachment    (object the text is attached to).
                                            If it is nil the lines are kept and shown as soon as you set it
                                            with :SetParameter({Center = ...})
Offset       = Vector3                      (studs offset from Center), default: Vector3.new(0, 3, 0)
TextSize     = number                       (text size), default: 20
OutlineColor = Color3                       (default outline color of all lines), default: white
OutlineSize  = number|false                 (default outline thickness of all lines), default: none
ZIndex       = number                       (render order), default: 1
TweenTime    = number                       (seconds, resize animation), default: 0.22
Visible      = true|false                   (show the text on creation), default: true
ShowWindow   = true|false                   (draw the background window behind the text), default: false

Width = {
	auto = true|false                       (true: width fits the text, false: fixed width + text wrapping), default: true
	size = number                           (fixed width in pixels, used when auto = false), default: 300
}

ConstantSize = true|false  or  {            (text scales with distance, so it stays readable far away)
	enabled  = true|false                   default: false
	minScale = number                       (scale at max distance), default: 0.1
	maxScale = number                       (scale when close), default: 1.5
	studs    = number                       (how fast the scale shrinks with distance; bigger = slower), default: 5
}

Lines        = { line, line, ... }          (see below)
Defaults     = { ... }                      (values new lines start with: color, font, outlineColor, outlineSize;
                                             a value written in the line wins; change later with :SetParameter({Defaults = {...}}),
                                             false removes the default of a key)
CustomWindow = { ... }                      (see "CustomWindow styling and presets")
```

> `minScale` and `maxScale` are read in camelCase, so write `maxScale` (not `MaxScale`) in the `ConstantSize` table.

### Line parameters

```lua
Lines = {
	{
		id = "example 1",                   -- string (unique id, used to change/remove this line)

		text = {                            -- string or table
			text = "example text",          -- string (line text), default: ""
			color = Color3.fromRGB(255, 255, 255),  -- Color3 (text color), default: white
			font = Enum.Font.GothamMedium,  -- Enum.Font, default: Enum.Font.GothamMedium
			outlineColor = Color3.fromRGB(255, 255, 255), -- Color3, default: OutlineColor
			outlineSize = 1,                -- number|false, default: OutlineSize
		},

		-- shortcuts, same as the same keys inside text = {...}
		color = Color3.fromRGB(255, 255, 255),
		outlineColor = Color3.fromRGB(255, 255, 255),
		outlineSize = 1,

		order = 1,                          -- number|false (position in the list, false = reset)
	},
}
```

## How to change info text gui

### Parameters

Every change goes through `:SetParameter`.

```lua
InfoText:SetParameter({Visible = true|false})             -- show / hide the whole text
InfoText:SetParameter({Center = workspace.ExamplePart})   -- attach to another object (Model, BasePart or Attachment)
InfoText:SetParameter({Offset = Vector3.new(0, 4, 0)})    -- offset in studs
InfoText:SetParameter({TextSize = 18})                    -- text size
InfoText:SetParameter({ZIndex = 2})                       -- render order
InfoText:SetParameter({TweenTime = 0.3})                  -- resize animation time
InfoText:SetParameter({ShowWindow = true})                -- show / hide the background window (animated)
InfoText:SetParameter({Width = {auto = false, size = 250}}) -- width mode / fixed width
InfoText:SetParameter({ConstantSize = {enabled = true, minScale = 0.2, maxScale = 1.5, studs = 5}})
InfoText:SetParameter({ConstantSize = true|false})        -- shorthand: turn ConstantSize on or off
InfoText:SetParameter({OutlineColor = Color3.fromRGB(0, 0, 0)}) -- default outline color
InfoText:SetParameter({OutlineSize = 1})                  -- default outline thickness
```

### Lines

```lua
InfoText:SetLine({id = "example", text = {text = "new text"}})   -- create / update one line
InfoText:SetLine({
	{id = "example 1", text = {text = "example text 1"}},
	{id = "example 2", text = {text = "example text 2"}},
})                                                              -- several lines at once
InfoText:SetLine({color = Color3.fromRGB(255, 255, 255)})        -- no id: applies the fields to ALL existing lines
InfoText:RemoveLine("example")                  -- remove one line by id
InfoText:RemoveLine("line1", "line2")            -- remove several lines at once
InfoText:RemoveLine()                            -- remove ALL lines
```

### Other functions

```lua
InfoText:IsVisible()             -- returns true|false
InfoText:ShowWindow(true|false)  -- same as SetParameter({ShowWindow = ...})
InfoText:IsWindowShown()         -- returns true|false
InfoText:SetCustomWindow({...})  -- change style on the fly, see CustomWindow section
InfoText:ApplyPreset(Guis.Presets.Green) -- same as :SetCustomWindow
InfoText:Remove()                -- destroy the billboard
```

---

# Radar

## How to create radar

Short example:

```lua
local Radar = Guis.createRadar({
	Name = "Radar",
	Title = "Radar",
	Position = UDim2.new(0.03, 0, 0.3, 0),
	Scale = 1,
	Size = 100,
	Range = 100,
	Center = game.Players.LocalPlayer,
	Visible = true,
	WorldView = false,
	VisibleZone = {enabled = true, shape = "circle", width = 100, color = Color3.fromRGB(70, 140, 255)},
	Targets = {
		{id = "example", target = workspace.ExamplePart, text = "example text"},
	}
})
```

### Parameters

```lua
Name         = string                       (window core name), default: "CustomRadar"
Title        = string                       (text in the title bar), default: "Radar"
Visible      = true|false                   (show the radar on creation), default: true
Position     = UDim2.new(...)               (window position), default: UDim2.new(0.03, 0, 0.3, 0)
Scale        = number                       (UI scale), default: 1
Size         = number                       (DIAMETER of the radar circle in studs; targets farther than Size/2 are pinned to the edge),
                                            default: 100
Range        = number                       (max distance in studs; farther targets are hidden), default: 100
Center       = Player|Model|BasePart|Vector3|CFrame
                                            (what the radar is centered on), default: LocalPlayer
CenterOffset = Vector3                      (offset added to the center position), default: Vector3.zero
Animated     = true|false                   (rotating sweep line, alias: Sweep), default: true
SweepSpeed   = number                       (sweep speed, degrees per second), default: 110
WorldView    = true|false                   (top-down view of the world around Center, see "WorldView"), default: false

VisibleZone  = true|false  or  {            (zone drawn around the target, see "VisibleZone")
	enabled  = true|false                   default: true
	shape    = "circle"|"triangle"          (shape of the zone), default: "circle"
	width    = number                       (circle diameter in pixels), default: 100
	rotation = number                       (triangle rotation in degrees), default: 0
	angle    = number                       (triangle angle in degrees, 1-180), default: 90
	range    = number                       (triangle length in studs), default: 10
	color    = Color3                       default: accent color
	target   = Player|Model|BasePart|Vector3|CFrame  (what the zone follows), default: LocalPlayer
}

Targets      = { target, target, ... }      (see below)
Defaults     = {                            (values targets start with when they do not set them)
	color   = Color3                        (point and label color)
	size    = number                        (point size in pixels)
	visible = true|false                    (show the point)
	text    = string                        (label)
}                                           (a value written in the target wins; change later with :SetParameter({Defaults = {...}}),
                                             false removes the default of color, size or text)
CustomWindow = { ... }                      (see "CustomWindow styling and presets")
```

All zone keys sit on the same level: `{shape = "circle", width = 150}` or `{shape = "triangle", angle = 45, range = 20, rotation = 30}`. `VisibleZone = true|false` turns the whole zone on or off.

### Target parameters

```lua
Targets = {
	{
		id = "example 1",                   -- string (unique id, used to change/remove the target)
		target = workspace.ExamplePart,     -- Player|Model|BasePart (the object to track; a character Model works too)
		text = "example text",              -- string (label above the point), default: none
		color = Color3.fromRGB(255, 255, 255), -- Color3 (point and label color), default: white
		size = 8,                           -- number (point size in pixels), default: 8
		visible = true,                     -- true|false (show the point), default: true
	},
}
```

## How to change radar

### Parameters

Every change goes through `:SetParameter`.

```lua
Radar:SetParameter({Visible = true|false})                -- show / hide the radar (animated)
Radar:SetParameter({Title = "example"})                   -- title text
Radar:SetParameter({Position = UDim2.new(0.5, 0, 0.5, 0)}) -- position (animated)
Radar:SetParameter({Scale = 1.2})                         -- scale (animated)
Radar:SetParameter({Size = 150})                          -- diameter of the circle in studs
Radar:SetParameter({Range = 200})                         -- max visible distance in studs
Radar:SetParameter({Center = workspace.ExamplePart})      -- center (Player, Model, BasePart, Vector3, CFrame)
Radar:SetParameter({CenterOffset = Vector3.new(0, 0, 0)}) -- center offset
Radar:SetParameter({Animated = true|false})               -- sweep line on / off
Radar:SetParameter({SweepSpeed = 150})                    -- sweep speed, degrees per second
Radar:SetParameter({WorldView = true|false})              -- top-down world view on / off
```

### VisibleZone on the fly

```lua
Radar:SetParameter({VisibleZone = true|false})            -- whole zone on / off
Radar:SetParameter({VisibleZone = {enabled = false}})     -- zone off, settings kept
Radar:SetParameter({VisibleZone = {shape = "triangle", angle = 45, range = 20, rotation = 30}})
Radar:SetParameter({VisibleZone = {shape = "circle", width = 150}})
Radar:SetParameter({VisibleZone = {target = workspace.ExamplePart, color = Color3.fromRGB(255, 0, 0)}})
```

Values you do not pass keep their current value.

### Targets

```lua
Radar:Set({id = "example", target = workspace.ExamplePart, text = "new text", color = Color3.fromRGB(255, 0, 0)}) -- add or update one target
Radar:Set({
	{id = "example 1", target = workspace.ExamplePart1},
	{id = "example 2", target = workspace.ExamplePart2},
})                                                                      -- several targets at once
Radar:RemoveTarget("example")                                           -- remove a target by id
Radar:Clear()                                                           -- remove all targets
```

> `:Set` replaces the whole target. Fields you do not pass go back to their defaults, so always pass `target` again (and `text` / `color` / `size` if you want to keep them).

### Other functions

```lua
Radar:IsVisible()           -- returns true|false
Radar:SetCustomWindow({...})    -- change style on the fly, see CustomWindow section
Radar:ApplyPreset(Guis.Presets.Blue) -- same as :SetCustomWindow
Radar:Remove()              -- destroy the radar
```

## VisibleZone

The zone is drawn around the point of `VisibleZone.target` on the radar. It shows what that object (an NPC for example) can see.

- **circle**: a filled circle with a border. `width` is its diameter in pixels. The circle is drawn at the target position.
- **triangle**: a sector from the target position, pointing where the target is looking. `angle` is the full opening angle (`90` = square corner, `45` = narrower, `180` = half circle). `range` is how far the sector reaches in studs. `rotation` turns the sector.

Sector parts that go outside the radar circle are hidden automatically.

## WorldView

With `WorldView = true` the radar shows a top-down view of the parts around `Center`, rotated so the camera's forward direction points up. The sweep line is hidden. Parts are drawn as colored rectangles, balls and cylinders are drawn as circles. Terrain is drawn as colored cells. Anything outside the radar circle is cut off.

The range is `Size / 2 * 5` studs, so with `Size = 100` the view reaches about 250 studs. Targets and the visible zone use `Size / 2` as the circle radius.

---

# CustomWindow styling and presets

Every window accepts a `CustomWindow` table. It is optional, anything you skip uses the default value. You can pass it on creation or change it any time with `:SetCustomWindow({...})` (partial tables are fine, colors change smoothly).

```lua
local InfoGui = Guis.createInfoGui({
	Title = "Example",
	CustomWindow = {
		Background = {color = Color3.fromRGB(14, 17, 26), transparency = 0.08},
		Accent = {color = Color3.fromRGB(70, 140, 255)},
	}
})

InfoGui:SetCustomWindow({Accent = {color = Color3.fromRGB(255, 66, 84)}})
```

## Presets

Ready-made semi-transparent glass styles in blue, green, red and dark. They work for all three windows.

```lua
local InfoGui = Guis.createInfoGui({Title = "Example", CustomWindow = Guis.Presets.Blue})
local InfoText = Guis.createInfoText({Center = workspace.ExamplePart, ShowWindow = true, CustomWindow = Guis.Presets.Green})
local Radar = Guis.createRadar({CustomWindow = Guis.Presets.Red})

InfoGui:ApplyPreset(Guis.Presets.Red) -- switch preset on the fly
```

Make your own preset:

```lua
-- Presets.Make(accent, deep, {transparency = number})
-- accent: bright main color, deep: very dark background tint, transparency: window glass (0 = solid)
local Purple = Guis.Presets.Make(Color3.fromRGB(170, 90, 255), Color3.fromRGB(18, 10, 28), {transparency = 0.3})
```

## CustomWindow keys

`Info Gui` (`I`), `Info Text Gui` (`T`), `Radar` (`R`) show where a key is used.

| Key | Fields | Default | Used in |
|---|---|---|---|
| `Background` | `color`, `transparency` | `(14,17,26)`, `0.08` (Info Text: `0.15`, Radar: `(12,14,22)`, `0.08`) | I T R |
| `Topbar` | `color`, `transparency` | `(22,26,38)`, `0.2` | I |
| `TopbarLine` | `color` (accent bar in the title) | accent color | I R |
| `Accent` | `color` (main accent: toggles, hovers, sweep) | `(70,140,255)` | I R |
| `Title` | `color` (Radar also: `transparency`) | `(245,247,255)` | I R |
| `Border` | `color`, `thickness`, `transparency` | `(70,85,125)`, `1` (Radar: `1.5`), `0.2` | I T R |
| `Corner` | `radius` | `10` (Info Text: `8`, Radar: `14`) | I T R |
| `Shadow` | `color`, `transparency`, `size` (glow width in pixels) | black, `0.55` (Info Text: `0.6`), `30` | I T R |
| `LineToggle` | `color`, `textColor` (collapse button) | `(40,46,66)`, `(215,220,235)` | I |
| `Scrollbar` | `color` | accent color | I |
| `LineText` | `color` (default line text color) | `(235,238,248)` | I |
| `Font` | `title`, `text` (`Enum.Font`) | `GothamSemibold`, `GothamMedium` | I T R |
| `ToggleImage` | `opened`, `collapsed` (asset ids for the collapse button arrow) | text arrows | I |
| `Padding` | `value` (space around the text in the window) | `8` | T |
| `Radar` | `color`, `transparency`, `sweep` (`true|false`) | `(6,8,14)`, `0.1`, `true` | R |
| `Grid` | `color` (radar rings) | `(70,80,105)` | R |
| `Crosshair` | `color` (radar cross lines) | `(60,68,90)` | R |
| `Depth` | `{strength = number}` or `number` or `false` (gradients, top shine and light edge, `false` / `0` = flat) | `{strength = 1}` | I T R |

Tip: for a glassy look keep `Background.transparency` around `0.2 - 0.4` and use the same color for `Accent` and `Shadow.color`.
