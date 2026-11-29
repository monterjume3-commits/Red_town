-- Red Town | ROLEPLAY1 : custom UI (ลาก/ย่อขยาย/พับ/ซ่อนได้) + เก็บของจากรถ + ขายของ
if getgenv().TwoK then pcall(function() getgenv().TwoK.Stop() end) end
local Hub = { Running = true, Flags = { Enabled = true, Chunk = 10, Delay = 0.3, AutoDelay = 6, Car = "ทุกคัน", SellQty = 0, CarGap = 0.5, Busy = false, RiceQty = 50, RiceFruit = "mango", AutoRice = false, RiceEvery = 3 }, Conns = {} }
getgenv().TwoK = Hub

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local plr = Players.LocalPlayer

-- หมายเหตุ: ห้าม require AccessPlayer หลังสร้าง GUI (มัน hook แล้วทำให้ Instance.new พัง) -> อ่าน PlayerData ตรงๆ
local okMM, MM = pcall(require, RS.Packages.MainModule)
local Eco  = okMM and MM("Eeconomy") or nil
local CarS = okMM and MM("CarStoreZ") or nil

local function conn(c) table.insert(Hub.Conns, c) return c end
local function pd() return plr:FindFirstChild("PlayerData") end
local function money() local p = pd() return p and (p:GetAttribute("Money") or 0) or 0 end
local function attrs(p) return p and p:GetAttributes() or {} end

--==== THEME ====
local C = {
    bg = Color3.fromRGB(15, 15, 20),
    panel = Color3.fromRGB(25, 25, 33),
    panel2 = Color3.fromRGB(37, 37, 48),
    accent = Color3.fromRGB(92, 132, 255),
    text = Color3.fromRGB(236, 236, 244),
    sub = Color3.fromRGB(148, 148, 166),
    stroke = Color3.fromRGB(52, 52, 68),
}
local FB = Enum.Font.GothamBold
local FM = Enum.Font.GothamMedium
local F  = Enum.Font.Gotham

local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = o
    return c
end
local function stroke(o, col)
    local s = Instance.new("UIStroke")
    s.Color = col or C.stroke
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
    return s
end
local function mkLabel(parent, txt, pos, size, font, col, xalign)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Position = pos
    l.Size = size
    l.Font = font or F
    l.TextSize = 13
    l.TextColor3 = col or C.text
    l.TextXAlignment = xalign or Enum.TextXAlignment.Left
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.Text = txt
    l.Parent = parent
    return l
end

--==== GUI ====
local gui = Instance.new("ScreenGui")
gui.Name = "2KRoleplay"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
Hub.Gui = gui

local DEFAULT_SIZE = UDim2.fromOffset(330, 470)
local main = Instance.new("Frame")
main.Name = "Main"
main.Size = DEFAULT_SIZE
main.Position = UDim2.new(0, 24, 0, 90)
main.BackgroundColor3 = C.bg
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = true
main.Parent = gui
corner(main, 12)
stroke(main, C.stroke)

-- title bar
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.Size = UDim2.new(1, 0, 0, 38)
bar.BackgroundColor3 = C.panel
bar.BorderSizePixel = 0
bar.Parent = main
corner(bar, 12)

local title = mkLabel(bar, "2K | ROLEPLAY1", UDim2.new(0, 12, 0, 0), UDim2.new(1, -110, 1, 0), FB, C.text, Enum.TextXAlignment.Left)
title.TextSize = 14

local function barBtn(txt, xoff, col, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(28, 26)
    b.Position = UDim2.new(1, xoff, 0.5, -13)
    b.BackgroundColor3 = C.panel2
    b.AutoButtonColor = true
    b.Text = txt
    b.Font = FB
    b.TextSize = 13
    b.TextColor3 = col
    b.BorderSizePixel = 0
    b.Parent = bar
    corner(b, 7)
    b.MouseButton1Click:Connect(cb)
    return b
end

-- body
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Body"
scroll.Position = UDim2.new(0, 0, 0, 38)
scroll.Size = UDim2.new(1, 0, 1, -60)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = C.panel2
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = main

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 6)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = scroll

local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 14)
pad.Parent = scroll

local status = mkLabel(main, "พร้อมใช้งาน", UDim2.new(0, 12, 1, -20), UDim2.new(1, -24, 0, 16), FM, C.sub, Enum.TextXAlignment.Left)
status.TextSize = 12

local function notify(msg)
    status.Text = msg
    local token = (Hub._tok or 0) + 1
    Hub._tok = token
    task.delay(4, function()
        if Hub._tok == token and status and status.Parent then
            status.Text = "พร้อมใช้งาน"
        end
    end)
end
Hub.Notify = notify

-- resize grip
local grip = Instance.new("TextButton")
grip.Size = UDim2.fromOffset(20, 20)
grip.Position = UDim2.new(1, -20, 1, -20)
grip.BackgroundTransparency = 1
grip.Text = "◢"
grip.Font = FB
grip.TextSize = 13
grip.TextColor3 = C.sub
grip.ZIndex = 5
grip.Parent = main

-- drag & resize
local function dragify(frame, handle, onEnd)
    local dragging, startAxis, startPos = false, nil, nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startAxis = input.Position
            startPos = frame.Position
        end
    end)
    conn(UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local d = input.Position - startAxis
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
    conn(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and onEnd then onEnd() end
            dragging = false
        end
    end))
end
dragify(main, bar)

local resizing, rAxis, rSize = false, nil, nil
grip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = true
        rAxis = input.Position
        rSize = main.AbsoluteSize
    end
end)
conn(UIS.InputChanged:Connect(function(input)
    if not resizing then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local d = input.Position - rAxis
        local w = math.clamp(rSize.X + d.X, 280, 720)
        local h = math.clamp(rSize.Y + d.Y, 200, 900)
        main.Size = UDim2.fromOffset(w, h)
        if not minimized then savedSize = main.Size end
    end
end))
conn(UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end))

-- floating orb (ซ่อน)
local orb = Instance.new("TextButton")
orb.Size = UDim2.fromOffset(48, 48)
orb.Position = UDim2.new(0, 20, 0.5, -24)
orb.BackgroundColor3 = C.accent
orb.Text = "2K"
orb.Font = FB
orb.TextSize = 16
orb.TextColor3 = Color3.new(1, 1, 1)
orb.BorderSizePixel = 0
orb.Visible = false
orb.Active = true
orb.Parent = gui
corner(orb, 24)
stroke(orb, C.accent)

--==== WIDGETS ====
local order = 0
local function nextOrder() order = order + 1 return order end

local function addHeader(txt)
    if order > 0 then
        local sp = Instance.new("Frame")
        sp.Size = UDim2.new(1, 0, 0, 4)
        sp.BackgroundTransparency = 1
        sp.LayoutOrder = nextOrder()
        sp.Parent = scroll
    end
    local l = mkLabel(scroll, string.upper(txt), UDim2.new(0, 2, 0, 0), UDim2.new(1, -4, 0, 22), FB, C.accent, Enum.TextXAlignment.Left)
    l.TextSize = 12
    l.LayoutOrder = nextOrder()
    return l
end

local function addButton(name, desc, cb)
    local h = desc and 46 or 34
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, h)
    b.BackgroundColor3 = C.panel
    b.AutoButtonColor = false
    b.Text = ""
    b.BorderSizePixel = 0
    b.LayoutOrder = nextOrder()
    b.Parent = scroll
    corner(b, 8)
    local lbl = mkLabel(b, name, UDim2.new(0, 10, 0, desc and 5 or 0), UDim2.new(1, -20, 0, desc and 20 or h), FM, C.text, Enum.TextXAlignment.Left)
    if desc then
        local d = mkLabel(b, desc, UDim2.new(0, 10, 0, 23), UDim2.new(1, -20, 0, 16), F, C.sub, Enum.TextXAlignment.Left)
        d.TextSize = 11
    end
    b.MouseButton1Down:Connect(function() b.BackgroundColor3 = C.panel2 end)
    b.MouseButton1Up:Connect(function() b.BackgroundColor3 = C.panel end)
    b.MouseLeave:Connect(function() b.BackgroundColor3 = C.panel end)
    b.MouseButton1Click:Connect(function()
        pcall(cb)
    end)
    return b
end

local function addToggle(name, default, cb)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.panel
    row.AutoButtonColor = false
    row.Text = ""
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = scroll
    corner(row, 8)
    mkLabel(row, name, UDim2.new(0, 10, 0, 0), UDim2.new(1, -70, 1, 0), FM, C.text, Enum.TextXAlignment.Left)
    local sw = Instance.new("Frame")
    sw.Size = UDim2.fromOffset(40, 20)
    sw.Position = UDim2.new(1, -50, 0.5, -10)
    sw.BackgroundColor3 = C.panel2
    sw.BorderSizePixel = 0
    sw.Parent = row
    corner(sw, 10)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(16, 16)
    knob.Position = UDim2.new(0, 2, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(200, 200, 210)
    knob.BorderSizePixel = 0
    knob.Parent = sw
    corner(knob, 8)
    local state = default and true or false
    local function render()
        if state then
            sw.BackgroundColor3 = C.accent
            knob.Position = UDim2.new(1, -18, 0.5, -8)
        else
            sw.BackgroundColor3 = C.panel2
            knob.Position = UDim2.new(0, 2, 0.5, -8)
        end
    end
    render()
    row.MouseButton1Click:Connect(function()
        state = not state
        render()
        pcall(cb, state)
    end)
    return {
        Set = function(v) state = v and true or false render() end,
        Get = function() return state end,
    }
end

local function addSlider(name, min, max, step, default, cb, unit)
    unit = unit or ""
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 62)
    row.BackgroundColor3 = C.panel
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = scroll
    corner(row, 8)
    mkLabel(row, name, UDim2.new(0, 10, 0, 8), UDim2.new(1, -170, 0, 22), FM, C.text, Enum.TextXAlignment.Left)

    -- ปุ่ม − [ ตัวเลข ] +
    local function mkStepBtn(txt, xoff)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(24, 24)
        b.Position = UDim2.new(1, xoff, 0, 7)
        b.BackgroundColor3 = C.panel2
        b.AutoButtonColor = true
        b.Text = txt
        b.Font = FB
        b.TextSize = 16
        b.TextColor3 = C.text
        b.BorderSizePixel = 0
        b.Parent = row
        corner(b, 6)
        return b
    end
    local minusBtn = mkStepBtn("-", -154)
    local plusBtn = mkStepBtn("+", -34)

    local badge = Instance.new("Frame")
    badge.Size = UDim2.fromOffset(90, 24)
    badge.Position = UDim2.new(1, -126, 0, 7)
    badge.BackgroundColor3 = C.panel2
    badge.BorderSizePixel = 0
    badge.Parent = row
    corner(badge, 6)
    local valLbl = mkLabel(badge, "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), FB, C.accent, Enum.TextXAlignment.Center)
    valLbl.TextSize = 16
    valLbl.TextTruncate = Enum.TextTruncate.None

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, -20, 0, 22)
    hit.Position = UDim2.new(0, 10, 0, 34)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 6)
    track.Position = UDim2.new(0, 0, 0.5, -3)
    track.BackgroundColor3 = C.panel2
    track.BorderSizePixel = 0
    track.Parent = hit
    corner(track, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = C.accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    corner(fill, 3)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(16, 16)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(0, 0, 0.5, 0)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = track
    corner(knob, 8)

    local value = default
    local dragging = false
    local function fmt(v)
        return tostring(math.floor(v * 100 + 0.5) / 100) .. unit
    end
    local function paintBadge()
        -- ตอนลากให้ตัวเลขเด่นขึ้น (พื้นสีฟ้า ตัวหนังสือขาว)
        badge.BackgroundColor3 = dragging and C.accent or C.panel2
        valLbl.TextColor3 = dragging and Color3.fromRGB(255, 255, 255) or C.accent
    end
    local function apply(v, fire)
        value = math.clamp(v, min, max)
        local a = (max - min) > 0 and (value - min) / (max - min) or 0
        fill.Size = UDim2.new(a, 0, 1, 0)
        knob.Position = UDim2.new(a, 0, 0.5, 0)
        valLbl.Text = fmt(value)
        if fire and cb then pcall(cb, value) end
    end
    apply(default, false)
    paintBadge()

    local function setFromX(x)
        local w = track.AbsoluteSize.X
        if w <= 0 then return end
        local a = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
        local raw = min + a * (max - min)
        local snapped = math.floor(raw / step + 0.5) * step
        apply(math.clamp(snapped, min, max), true)
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            paintBadge()
            setFromX(input.Position.X)
        end
    end)
    conn(UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end))
    conn(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            paintBadge()
        end
    end))
    minusBtn.MouseButton1Click:Connect(function() apply(value - step, true) end)
    plusBtn.MouseButton1Click:Connect(function() apply(value + step, true) end)
    return { Set = function(v) apply(v, false) end, Get = function() return value end }
end

local function addDropdown(name, opts, default, cb)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.panel
    row.AutoButtonColor = false
    row.Text = ""
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = scroll
    corner(row, 8)
    mkLabel(row, name, UDim2.new(0, 10, 0, 0), UDim2.new(1, -110, 1, 0), FM, C.text, Enum.TextXAlignment.Left)
    local valLbl = mkLabel(row, tostring(default), UDim2.new(1, -100, 0, 0), UDim2.new(0, 90, 1, 0), FM, C.accent, Enum.TextXAlignment.Right)
    local options = {}
    for _, v in ipairs(opts) do table.insert(options, v) end
    local idx = 1
    for i, v in ipairs(options) do
        if v == default then idx = i break end
    end
    local function render() valLbl.Text = tostring(options[idx] or "") end
    render()
    row.MouseButton1Click:Connect(function()
        if #options == 0 then return end
        idx = idx % #options + 1
        render()
        pcall(cb, options[idx])
    end)
    return {
        SetOptions = function(newOpts, keep)
            options = {}
            for _, v in ipairs(newOpts) do table.insert(options, v) end
            idx = 1
            for i, v in ipairs(options) do
                if v == keep then idx = i break end
            end
            render()
            if options[idx] and cb then pcall(cb, options[idx]) end
        end,
        Get = function() return options[idx] end,
    }
end

local function addKeybind(name, default, cb)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.panel
    row.AutoButtonColor = false
    row.Text = ""
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = scroll
    corner(row, 8)
    mkLabel(row, name, UDim2.new(0, 10, 0, 0), UDim2.new(1, -110, 1, 0), FM, C.text, Enum.TextXAlignment.Left)
    local key = default
    local valLbl = mkLabel(row, tostring(key):gsub("Enum.KeyCode.", ""), UDim2.new(1, -100, 0, 0), UDim2.new(0, 90, 1, 0), FM, C.accent, Enum.TextXAlignment.Right)
    local listening = false
    row.MouseButton1Click:Connect(function()
        listening = true
        valLbl.Text = "..."
    end)
    conn(UIS.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if listening then
            listening = false
            key = input.KeyCode
            valLbl.Text = (tostring(key):gsub("Enum.KeyCode.", ""))
        elseif input.KeyCode == key then
            pcall(cb, key)
        end
    end))
    return { Get = function() return key end }
end

local function addLabel(txt)
    local l = mkLabel(scroll, txt, UDim2.new(0, 2, 0, 0), UDim2.new(1, -4, 0, 18), FM, C.sub, Enum.TextXAlignment.Left)
    l.TextSize = 12
    l.LayoutOrder = nextOrder()
    return { Set = function(v) l.Text = tostring(v) end }
end

--==== LOGIC ====
local PROTECT = {}
for _, n in ipairs({
    "idcard", "phone", "fishingrod", "fishingbait", "shovel",
    "weaponbox", "weaponbox2", "armor", "aed", "repairbox", "painkiller",
    "keylv1", "keylv2", "keylv3", "keylv4", "keylv5",
    "cardsafelv1", "cardsafelv2", "cardsafelv3", "cardsafelv4", "cardsafelv5",
    "engine", "body", "gear", "wrench", "work", "steering", "speaker",
    "dagger", "machete", "poolcue", "revolver", "redhawk", "shotgun", "m4a1",
    "scubatank", "treasuremap", "supplier", "carpack", "carss1",
}) do
    PROTECT[n] = true
end

local function isSkip(k)
    local lk = string.lower(tostring(k))
    if PROTECT[lk] then return true end
    if lk == "money" or lk == "atmmoney" or lk == "exp" then return true end
    local p4, p5, p6 = string.sub(lk, 1, 4), string.sub(lk, 1, 5), string.sub(lk, 1, 6)
    if p4 == "farm" or p4 == "blue" or p4 == "fail" or p4 == "favo" then return true end
    if p5 == "admin" or p5 == "owner" or p5 == "gacha" then return true end
    if p6 == "purple" then return true end
    return false
end

local function ownCars()
    local lst, oc = {}, plr:FindFirstChild("OwnCars")
    if oc then
        for _, c in ipairs(oc:GetChildren()) do
            if c:FindFirstChild("Inventory") then table.insert(lst, c.Name) end
        end
    end
    table.sort(lst)
    return lst
end

local function carInv(name)
    local oc = plr:FindFirstChild("OwnCars")
    local m = oc and oc:FindFirstChild(name)
    return m and m:FindFirstChild("Inventory") or nil
end

local function carItems(name)
    local inv, t = carInv(name), {}
    if not inv then return t end
    for k, v in pairs(inv:GetAttributes()) do
        if type(v) == "number" and v > 0 and not isSkip(k) then t[k] = v end
    end
    return t
end

local function targetCars()
    local all = ownCars()
    local pick = Hub.Flags.Car
    if pick and pick ~= "ทุกคัน" and table.find(all, pick) then return { pick } end
    return all
end

-- รอจนเงื่อนไขเป็นจริง (หรือหมดเวลา) แทนการรอเวลาตายตัว กันเน็ตช้า/เซิร์ฟเวอร์ตอบช้า
local function waitUntil(cond, timeout)
    local t = 0
    while t < timeout and Hub.Running do
        if cond() then return true end
        task.wait(0.05)
        t = t + 0.05
    end
    return cond()
end
local function ackTime() return math.max(1.5, Hub.Flags.Delay * 3) end

-- ดึงของจากรถเข้าตัว (ไม่ขาย)
local function pullItemFromCar(name, item, limit)
    limit = limit or math.huge
    local inv = carInv(name)
    if not inv then return 0 end
    local got, step, guard = 0, math.max(1, math.floor(Hub.Flags.Chunk)), 0
    while Hub.Running and Hub.Flags.Enabled do
        guard = guard + 1
        if guard > 300 or got >= limit then break end
        local left = inv:GetAttribute(item) or 0
        if left <= 0 then break end
        local before = attrs(pd())[item] or 0
        pcall(function() if CarS then CarS:Fire("CarStore", name, item, math.min(left, step, limit - got)) end end)
        waitUntil(function() return (attrs(pd())[item] or 0) > before end, ackTime())
        local after = attrs(pd())[item] or 0
        task.wait(Hub.Flags.Delay)
        if after > before then
            got = got + (after - before)
        else
            step = math.floor(step / 2)
            if step < 1 then break end
        end
    end
    return got
end

local function pullCars(names)
    local total = 0
    for _, name in ipairs(names) do
        local items = carItems(name)
        for item in pairs(items) do
            if not Hub.Running or not Hub.Flags.Enabled then break end
            total = total + pullItemFromCar(name, item)
        end
    end
    return total
end

-- ดึงเป็นเซ็ต: ข้าว 1 + ผลไม้ 1 ต่อเซ็ต ตรวจรถแล้วดึงทีละ "คันเดียว" ต่อรอบ (รอบหน้าวนไปคันถัดไป)
-- ไม่ขาย ไม่วาร์ป จำนวนเซ็ตไม่เกินที่ตั้งไว้ และไม่เกินของที่มีในรถ (ข้าวกับผลไม้ได้เท่ากันเสมอ)
local riceIdx = 0
local function findItem(items, lk)
    for k, v in pairs(items) do
        if string.lower(k) == lk then return k, v end
    end
    return nil, 0
end
local function pullSetsOneCar(names, sets, fruit)
    local n = #names
    for _ = 1, n do
        riceIdx = riceIdx % n + 1
        local name = names[riceIdx]
        local items = carItems(name)
        local rk, rv = findItem(items, "rice")
        local fk, fv = findItem(items, fruit)
        if rk and fk then
            local cnt = math.min(sets, rv, fv)
            local a = pullItemFromCar(name, rk, cnt)
            local b = pullItemFromCar(name, fk, cnt)
            return a, b, name
        end
    end
    return 0, 0, nil
end

-- ขายของในตัว
local function sellBag()
    local sold, okAny, first = 0, false, true
    local a = attrs(pd())
    for k, v in pairs(a) do
        if not Hub.Running or not Hub.Flags.Enabled then break end
        if type(v) == "number" and v > 0 and not isSkip(k) then
            local m0 = money()
            pcall(function() if Eco then Eco:Fire("SellItem", k, tostring(v)) end end)
            waitUntil(function() return money() > m0 end, ackTime())
            task.wait(Hub.Flags.Delay)
            if money() > m0 then
                sold = sold + v
                okAny = true
            elseif first then
                return sold, false
            end
            first = false
        end
    end
    return sold, okAny
end

-- ขายทีละคัน: ดึงทีละก้อน -> ขายทันที (กระเป๋าไม่ล้น ไม่ยิง remote รัว) ไม่แตะของอื่นในตัว
-- cap = จำกัดจำนวนชิ้น (0 = ทั้งหมด) ; คืน pulled, sold, okAny
local function sellOneCar(name, cap)
    local inv = carInv(name)
    if not inv then return 0, 0, true end
    local pulled, sold, first = 0, 0, true
    local remain = (cap and cap > 0) and cap or math.huge
    for item in pairs(carItems(name)) do
        if not Hub.Running or not Hub.Flags.Enabled or remain <= 0 then break end
        local step, guard = math.max(1, math.floor(Hub.Flags.Chunk)), 0
        while Hub.Running and Hub.Flags.Enabled and remain > 0 do
            guard = guard + 1
            if guard > 300 then break end
            local left = inv:GetAttribute(item) or 0
            if left <= 0 then break end
            local before = attrs(pd())[item] or 0
            pcall(function() if CarS then CarS:Fire("CarStore", name, item, math.min(left, step, remain)) end end)
            waitUntil(function() return (attrs(pd())[item] or 0) > before end, ackTime())
            local got = (attrs(pd())[item] or 0) - before
            if got > 0 then
                pulled = pulled + got
                remain = remain - got
                local m0 = money()
                pcall(function() if Eco then Eco:Fire("SellItem", item, tostring(got)) end end)
                waitUntil(function() return money() > m0 end, ackTime())
                task.wait(Hub.Flags.Delay)
                if money() > m0 then
                    sold = sold + got
                elseif first then
                    return pulled, sold, false -- ไม่ใกล้จุดขาย หยุดทันที
                end
                first = false
            else
                step = math.floor(step / 2)
                if step < 1 then break end
            end
        end
        task.wait() -- คืนเฟรมให้เกม ลดแลค
    end
    return pulled, sold, true, remain
end

-- วนขายทีละคัน (กันรันซ้อนด้วย Busy)
local function sellCars(names, quiet)
    if Hub.Flags.Busy then return 0, 0, true end
    Hub.Flags.Busy = true
    local tp, ts, okAny = 0, 0, true
    local remain = (Hub.Flags.SellQty or 0) > 0 and Hub.Flags.SellQty or 0
    local ok, err = pcall(function()
        for i, name in ipairs(names) do
            if not Hub.Running or not Hub.Flags.Enabled then break end
            local cap = remain
            local p, sd, ok1 = sellOneCar(name, cap)
            tp, ts = tp + p, ts + sd
            if not quiet then notify(string.format("[%d/%d] %s | ขาย %d", i, #names, name, sd)) end
            if not ok1 then okAny = false break end
            if remain > 0 then
                remain = remain - p
                if remain <= 0 then break end
            end
            task.wait(Hub.Flags.CarGap)
        end
    end)
    Hub.Flags.Busy = false
    if not ok then warn(err) end
    return tp, ts, okAny
end

--==== CONTENT ====
local S0 = addHeader("เปิด / ปิด")
local tgEnabled = addToggle("เปิดใช้งานสคริปต์", true, function(v)
    Hub.Flags.Enabled = v
    notify(v and "สคริปต์: เปิด" or "สคริปต์: ปิด")
end)
if UIS.KeyboardEnabled and not UIS.TouchEnabled then -- มือถือไม่มีคีย์บอร์ด ซ่อนแถวปุ่มลัด
addKeybind("ปุ่มลัด เปิด/ปิด", Enum.KeyCode.F, function()
    Hub.Flags.Enabled = not Hub.Flags.Enabled
    tgEnabled.Set(Hub.Flags.Enabled)
    notify(Hub.Flags.Enabled and "สคริปต์: เปิด" or "สคริปต์: ปิด")
end)
end

addHeader("เก็บของจากรถ")
local ddCar = addDropdown("เลือกรถ", (function()
    local t = { "ทุกคัน" }
    for _, v in ipairs(ownCars()) do table.insert(t, v) end
    return t
end)(), "ทุกคัน", function(v) Hub.Flags.Car = v end)

addButton("รีเฟรชรายชื่อรถ", "อ่านรายการรถใหม่จาก OwnCars", function()
    local t = { "ทุกคัน" }
    for _, v in ipairs(ownCars()) do table.insert(t, v) end
    ddCar.SetOptions(t, Hub.Flags.Car)
    notify("พบรถ " .. (#t - 1) .. " คัน")
end)

addButton("เก็บของจากรถเข้าตัว (ไม่ขาย)", "ดึงไอเทมจากกระโปรงหลังรถมาใส่ตัว", function()
    if not Hub.Flags.Enabled then return notify("ปิดอยู่ — กดเปิดใช้งานก่อน") end
    if Hub.Flags.Busy then return notify("กำลังทำงานอยู่ — รอสักครู่") end
    Hub.Flags.Busy = true
    local okp, n = pcall(pullCars, targetCars())
    Hub.Flags.Busy = false
    n = okp and n or 0
    notify(n > 0 and ("เก็บได้ " .. n .. " ไอเทม") or "ไม่พบของบนรถ")
end)

addToggle("เก็บของอัตโนมัติ", false, function(v) Hub.Flags.AutoPull = v end)

addHeader("ดึงเซ็ตข้าวเหนียว (ข้าว 1 + ผลไม้ 1)")
addDropdown("ผลไม้ในเซ็ต", { "Mango", "Apple", "Strawberry" }, "Mango", function(v) Hub.Flags.RiceFruit = string.lower(v) end)
addSlider("จำนวนเซ็ตต่อรอบ", 1, 100, 1, 50, function(v) Hub.Flags.RiceQty = v end, " เซ็ต")
addButton("ดึงเซ็ต (ทีละคัน)", "ตรวจรถ ดึงข้าว + ผลไม้อย่างละเท่ากันจากรถ 1 คัน เด้งเข้าตัว ไม่วาร์ป ไม่ขาย", function()
    if not Hub.Flags.Enabled then return notify("ปิดอยู่ — กดเปิดใช้งานก่อน") end
    if Hub.Flags.Busy then return notify("กำลังทำงานอยู่ — รอสักครู่") end
    Hub.Flags.Busy = true
    local ok, a, b, carName = pcall(pullSetsOneCar, targetCars(), Hub.Flags.RiceQty, Hub.Flags.RiceFruit)
    Hub.Flags.Busy = false
    if not ok then a, b, carName = 0, 0, nil end
    if carName then return notify(string.format("รถ %s | ข้าว %d + %s %d", carName, a, Hub.Flags.RiceFruit, b)) end
    local seen = {}
    for _, name in ipairs(targetCars()) do
        for k in pairs(carItems(name)) do
            if #seen < 8 then table.insert(seen, k) end
        end
    end
    notify("ไม่พบรถที่มีข้าว + " .. Hub.Flags.RiceFruit .. (#seen > 0 and (" | ของในรถ: " .. table.concat(seen, ", ")) or ""))
end)
addToggle("ดึงเซ็ตอัตโนมัติ", false, function(v) Hub.Flags.AutoRice = v end)
addSlider("วนดึงทุก", 2, 60, 1, 3, function(v) Hub.Flags.RiceEvery = v end, " วิ")

addHeader("ขายของ")
addButton("ขายของบนรถ (ตามรถ/จำนวนที่เลือก)", "ขายทีละคัน ดึงแล้วขายทีละก้อน (ต้องใกล้จุดขาย)", function()
    if not Hub.Flags.Enabled then return notify("ปิดอยู่ — กดเปิดใช้งานก่อน") end
    if Hub.Flags.Busy then return notify("กำลังทำงานอยู่ — รอสักครู่") end
    local m0 = money()
    local pulled, sold, okAny = sellCars(targetCars())
    notify(string.format("ดึง %d | ขาย %d | เงิน +%d%s", pulled, sold, money() - m0, okAny and "" or " (ไม่ใกล้จุดขาย)"))
end)
addButton("ขายของในกระเป๋าตัว", "ขายไอเทมในตัว (ยกเว้นของสำคัญ)", function()
    if not Hub.Flags.Enabled then return notify("ปิดอยู่ — กดเปิดใช้งานก่อน") end
    if Hub.Flags.Busy then return notify("กำลังทำงานอยู่ — รอสักครู่") end
    Hub.Flags.Busy = true
    local m0 = money()
    local oks, sold, okAny = pcall(sellBag)
    Hub.Flags.Busy = false
    if not oks then sold, okAny = 0, false end
    notify(string.format("ขาย %d | เงิน +%d%s", sold, money() - m0, okAny and "" or " (ไม่ใกล้จุดขาย)"))
end)
addButton("ขายทั้งหมด (รถ + ตัว)", nil, function()
    if not Hub.Flags.Enabled then return notify("ปิดอยู่ — กดเปิดใช้งานก่อน") end
    if Hub.Flags.Busy then return notify("กำลังทำงานอยู่ — รอสักครู่") end
    local m0 = money()
    local pulled, sold, okCars = sellCars(targetCars())
    local sold2 = 0
    if okCars then
        Hub.Flags.Busy = true
        local oks, v = pcall(sellBag)
        Hub.Flags.Busy = false
        sold2 = oks and v or 0
    end
    notify(string.format("ดึง %d | ขาย %d | เงิน +%d", pulled, sold + sold2, money() - m0))
end)
local tgAutoSell = addToggle("ขายอัตโนมัติวนซ้ำ", false, function(v) Hub.Flags.AutoSell = v end)
addSlider("เวลาวนขาย", 2, 60, 1, 6, function(v) Hub.Flags.AutoDelay = v end, " วิ")
addSlider("จำนวนที่ขาย (0 = ทั้งหมด)", 0, 500, 5, 0, function(v) Hub.Flags.SellQty = v end, " ชิ้น")
addSlider("พักระหว่างคัน", 0, 5, 0.5, 0.5, function(v) Hub.Flags.CarGap = v end, " วิ")
addSlider("ดึงของต่อครั้ง", 1, 100, 1, 10, function(v) Hub.Flags.Chunk = v end, " ชิ้น")

addHeader("สถานะ")
local lblMoney = addLabel("เงินในตัว: " .. money())
local lblInfo = addLabel("รถ: " .. #ownCars() .. " คัน | ใกล้จุดขาย: ?")

--==== BUTTONS: minimize / hide / close ====
local minimized = false
local savedSize = DEFAULT_SIZE
local minBtn
local function setMin(v)
    minimized = v
    scroll.Visible = not v
    grip.Visible = not v
    status.Visible = not v
    if v then
        savedSize = main.Size
        main.Size = UDim2.new(0, main.AbsoluteSize.X, 0, 38)
        minBtn.Text = "▢"
    else
        main.Size = savedSize
        minBtn.Text = "▁"
    end
end
minBtn = barBtn("▁", -66, C.sub, function() setMin(not minimized) end)
barBtn("▾", -34, C.sub, function()
    main.Visible = false
    orb.Visible = true
end)
barBtn("✕", -2, Color3.fromRGB(255, 110, 110), function() Hub.Stop() end)

orb.MouseButton1Click:Connect(function()
    orb.Visible = false
    main.Visible = true
end)
dragify(orb, orb)

--==== STOP ====
function Hub.Stop()
    Hub.Running = false
    for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
    Hub.Conns = {}
    pcall(function() gui:Destroy() end)
end

--==== LOOPS ====
task.spawn(function()
    while Hub.Running do
        pcall(function()
            lblMoney.Set("เงินในตัว: " .. money())
            lblInfo.Set("รถ: " .. #ownCars() .. " คัน | สถานะ: " .. (Hub.Flags.Busy and "กำลังทำงาน" or "ว่าง"))
        end)
        task.wait(1)
    end
end)

task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Enabled and Hub.Flags.AutoPull then
            if not Hub.Flags.Busy then
                Hub.Flags.Busy = true
                pcall(function() pullCars(targetCars()) end)
                Hub.Flags.Busy = false
            end
            task.wait(2)
        else
            task.wait(0.3)
        end
    end
end)

task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Enabled and Hub.Flags.AutoSell then
            pcall(function()
                local _, _, okSell = sellCars(targetCars(), true)
                if okSell == false then
                    Hub.Flags.AutoSell = false
                    tgAutoSell.Set(false)
                    notify("ไม่ใกล้จุดขาย — ปิดขายอัตโนมัติแล้ว")
                end
            end)
            task.wait(Hub.Flags.AutoDelay)
        else
            task.wait(0.3)
        end
    end
end)

task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Enabled and Hub.Flags.AutoRice then
            if not Hub.Flags.Busy then
                Hub.Flags.Busy = true
                pcall(function() pullSetsOneCar(targetCars(), Hub.Flags.RiceQty, Hub.Flags.RiceFruit) end)
                Hub.Flags.Busy = false
            end
            task.wait(Hub.Flags.RiceEvery)
        else
            task.wait(0.3)
        end
    end
end)

conn(plr.Idled:Connect(function()
    local vu = game:GetService("VirtualUser")
    vu:CaptureController()
    vu:ClickButton2(Vector2.new())
end))

notify("โหลดเสร็จ — ลากหัวกระดาษเพื่อย้าย, ◢ มุมขวาล่างเพื่อขยาย")
print("HUB READY", #ownCars(), money())