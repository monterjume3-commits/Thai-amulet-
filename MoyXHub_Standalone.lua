-- ถนนพระเครื่อง | Amulet Street v2.0 (standalone single file: main + BAG ESP + built-in UI)
if game.PlaceId ~= 116750055341696 then warn("[MoyXHub] Unsupported place"); return end
-- ถนนพระเครื่อง | Amulet Street Auto Gameplay + Profit Filter + Sell Fakes
-- F8 toggles. Exclusive Auto Play / DIG; VIP admission and temporary collision handling.
local P = game:GetService("Players").LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local R = RS:WaitForChild("ShopRemotes")
local Act = R:WaitForChild("Act") :: RemoteFunction
local Push = R:WaitForChild("Push") :: RemoteEvent
local Look = R:WaitForChild("Look") :: RemoteEvent
local plot:any,counter:any,props:any,seat:any,tray:any,scanner:any,live:any,shelf:any,safe:any
local shopReady=false
local function refreshShop():boolean
    local id=P:GetAttribute("Plot")
    local plots=workspace:FindFirstChild("Plots")
    local assigned=if id~=nil and plots then plots:FindFirstChild("Plot"..tostring(id)) else nil
    plot=assigned and assigned:FindFirstChild("ShopScene")
    counter=plot and plot:FindFirstChild("Counter")
    props=plot and plot:FindFirstChild("Props")
    local function part(parent:any,group:string,name:string):any
        local g=parent and parent:FindFirstChild(group)
        local v=g and g:FindFirstChild(name)
        return if v and v:IsA("BasePart") then v else nil
    end
    seat=part(counter,"Chair","Seat");tray=part(counter,"PendingTray","Base")
    scanner=part(props,"Scanner","Body");live=part(props,"LiveSet","Table")
    shelf=part(counter,"ReturnShelf","Base");safe=part(props,"Safe","Body")
    shopReady=seat~=nil and tray~=nil
    return shopReady
end
refreshShop()
local cfg = {BuyTier = "common", BuyTierMode = "minimum", AutoNewPlayer = false, SmartStaff = true, MinBuy = 1, MaxBuy = 1000, AutoShowroom = false, AutoHaggle = false, HagglePct = 10, AutoBudget = false, Reserve = 2500, Buy = true, Sell = true, Open = true, Customer = true, Eye = true, Self = true, Scan = true, Cert = true, Store = true, AutoExpand = false, AutoGear = false, UpgradePriority = "ขยายร้านก่อน", Gear_scanSpeed = true, Gear_scanSlots = true, Gear_sign = true, Gear_tray = true, Gear_ringLight = true, Gear_liveSpeed = true, Gear_safeCap = true, AutoDig = false, AutoShovelBuy = false, AutoShovelEquip = false, AutoShovelRepair = false, AutoHire = false, Hire_host = true, Hire_runner = true, Hire_front = true, Hire_seller = true, Hire_clerk = true, FastLook = true, DirectWalk = true, UseProfitFilter = false, MinCond = 0, MinValue = 0, MinProfit = 0}
local loadModule: any = require
local lab = loadModule(RS:WaitForChild("AmuletLab"))
local shopConfig = loadModule(RS:WaitForChild("ShopConfig"))
local digConfig = loadModule(RS:WaitForChild("DigConfig"))
local function equal(a: any,b: any): boolean
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function classify(item: any): (boolean?,string)
    local model = lab.Models[item.Model]
    local spec = item.Spec
    if not model or not spec or type(spec.Features)~="table" then return nil,"ข้อมูลไม่ครบ" end
    local f = spec.Features
    local ref = lab.Genuine(item.Model).Features
    if model.Mesh then
        if type(f.Variant)~="string" then return nil,"ไม่พบพิมพ์" end
        if f.Variant ~= ref.Variant then return false,"พิมพ์ผิด: "..f.Variant end
        if f.Proc ~= nil and not equal(f.Proc,ref.Proc) then return false,"ตำหนิผิว/พิมพ์ผิด" end
    end
    for k,v in pairs(ref) do
        if f[k]==nil then return nil,"ขาดข้อมูล "..tostring(k) end
        if not equal(f[k],v) then return false,"ตำหนิผิด: "..tostring(k) end
    end
    for k in pairs(f) do
        if ref[k]==nil then return nil,"พบข้อมูลพิมพ์เพิ่มเติม "..tostring(k) end
    end
    return true,"ตรงกับพิมพ์แท้"
end
local env = getgenv()
-- Bundled mobile-ready MoyXHub dashboard.
local previous = env.MoyXHub
local previousCtl = env.MoyXCtl
local initialFarm = previous and previous.Flags and previous.Flags.Farm == true or false
local initialPaused = previous ~= nil -- pause on replacement; F8 resumes
if previous and previous.Flags then
    for k,v in pairs(cfg) do
        if type(previous.Flags[k]) == type(v) then (cfg :: any)[k] = previous.Flags[k] end
    end
end
if initialFarm then cfg.AutoDig=false end
cfg.HagglePct=10
-- The master switch exclusively owns all shop gameplay subfeatures.
local gameplayKeys={"Open","Customer","Eye","Self","Scan","Cert","Buy","Sell","Store","FastLook","DirectWalk","AutoHaggle","AutoShowroom"}
local function setGameplayFlags(v:boolean)
    for _,key in ipairs(gameplayKeys) do (cfg::any)[key]=v end
end
setGameplayFlags(initialFarm)
local function setDigFlags(v:boolean)
    cfg.AutoDig=v
    cfg.AutoShovelBuy=v
    cfg.AutoShovelEquip=v
    cfg.AutoShovelRepair=v
end
setDigFlags(cfg.AutoDig)
local gearKeys={"Gear_scanSlots","Gear_scanSpeed","Gear_liveSpeed","Gear_ringLight","Gear_sign","Gear_tray","Gear_safeCap"}
local function setGearFlags(v:boolean)
    cfg.AutoGear=v
    for _,key in ipairs(gearKeys) do (cfg::any)[key]=v end
end
setGearFlags(cfg.AutoGear)
local oldStats = {}
if previousCtl then
    for _,k in ipairs({"Real","Fake","Unknown","SelfCorrect","SelfWrong","UpgradeCount","Accepted","Attempts","LastVerdict","LastReason"}) do oldStats[k]=previousCtl[k] end
end
local UI: any = (function()
    -- Built-in MoyXHub UI (no external library needed)
    local UIS=game:GetService("UserInputService")
    local Core=game:GetService("CoreGui")
    local old=Core:FindFirstChild("TwoKPrism")
    if old then pcall(function() old:Destroy() end) end
    local accent=Color3.fromRGB(60,220,120)
    local accent2=Color3.fromRGB(30,170,95)
    local white=Color3.fromRGB(235,255,242)
    local bg=Color3.fromRGB(10,28,18)
    local surface=Color3.fromRGB(20,48,32)
    local muted=Color3.fromRGB(156,204,176)
    local danger=Color3.fromRGB(255,120,110)
    local con:{RBXScriptConnection}={}
    local function bind(signal:RBXScriptSignal,fn:any) con[#con+1]=signal:Connect(fn) end
    local function new(class:string,parent:Instance?,props:any):any
        local o=Instance.new(class)
        for k,v in pairs(props or {}) do (o::any)[k]=v end
        o.Parent=parent
        return o
    end
    local function round(o:Instance,n:number) new("UICorner",o,{CornerRadius=UDim.new(0,n)}) end
    local function isPress(i:InputObject):boolean
        return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch
    end
    local function isMove(i:InputObject):boolean
        return i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch
    end
    local function fmt(v:number):string
        local neg=v<0
        local s=tostring(math.floor(math.abs(v)+.5))
        s=s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
        return (neg and "-" or "")..s
    end

    local root=Instance.new("ScreenGui")
    root.Name="TwoKPrism";root.ResetOnSpawn=false;root.IgnoreGuiInset=true;root.DisplayOrder=50
    local okParent=pcall(function() root.Parent=Core end)
    if not okParent or not root.Parent then root.Parent=(gethui and gethui()) or Core end

    local W,H=380,440
    local c=new("Frame",root,{Name="Container",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(W,H),BackgroundColor3=bg,BorderSizePixel=0,Active=true,Visible=false})
    round(c,12)
    local stroke=new("UIStroke",c,{Color=accent,Thickness=1.4,Transparency=.2})
    local scale=new("UIScale",c,{Scale=1})
    local header=new("Frame",c,{Name="Header",Size=UDim2.new(1,0,0,48),BackgroundColor3=surface,BorderSizePixel=0,Active=true})
    round(header,12)
    local badge=new("Frame",header,{Name="PrismMark",Position=UDim2.fromOffset(8,6),Size=UDim2.fromOffset(36,36),BackgroundColor3=accent2,BorderSizePixel=0})
    round(badge,8)
    new("TextLabel",badge,{Name="MoyMark",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text="K",Font=Enum.Font.GothamBlack,TextSize=22,TextColor3=white})
    local title=new("TextLabel",header,{Name="Title",BackgroundTransparency=1,Position=UDim2.fromOffset(52,4),Size=UDim2.new(1,-150,0,24),Text="",Font=Enum.Font.SourceSansBold,TextSize=20,TextColor3=white,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
    local statusLbl=new("TextLabel",header,{Name="Status",BackgroundTransparency=1,Position=UDim2.fromOffset(52,28),Size=UDim2.new(1,-150,0,16),Text="",Font=Enum.Font.SourceSans,TextSize=13,TextColor3=muted,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
    local function ctlBtn(txt:string,x:number,col:Color3):any
        local b=new("TextButton",header,{Name="Button_"..txt,AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,x,.5,0),Size=UDim2.fromOffset(52,32),BackgroundColor3=bg,Text=txt,Font=Enum.Font.SourceSansSemibold,TextSize=15,TextColor3=col,AutoButtonColor=true})
        round(b,8)
        return b
    end
    local minBtn=ctlBtn("ย่อ",-66,accent)
    local closeBtn=ctlBtn("ปิด",-8,danger)

    local tabBar=new("ScrollingFrame",c,{Name="Tabs",Position=UDim2.fromOffset(8,54),Size=UDim2.new(1,-16,0,34),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,ScrollingDirection=Enum.ScrollingDirection.X})
    new("UIListLayout",tabBar,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center})
    local pages=new("Frame",c,{Name="Pages",Position=UDim2.fromOffset(8,94),Size=UDim2.new(1,-16,1,-102),BackgroundTransparency=1})

    local tabs:{any}={}
    local function pick(t:any)
        for _,x in ipairs(tabs) do
            local on=x==t
            x.page.Visible=on
            x.btn.BackgroundColor3=on and accent2 or surface
            x.btn.TextColor3=on and white or muted
        end
    end

    local api:any={Root=root,Visible=false,Closed=false,ToggleKey=Enum.KeyCode.LeftAlt,Parallax=false}

    function api:Tab(name:string):any
        local btn=new("TextButton",tabBar,{Name="Tab_"..name,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,-4),Text=name,Font=Enum.Font.SourceSansSemibold,TextSize=15,BackgroundColor3=surface,TextColor3=muted,AutoButtonColor=false,LayoutOrder=#tabs+1})
        round(btn,8)
        new("UIPadding",btn,{PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)})
        local page=new("ScrollingFrame",pages,{Name="Page_"..name,Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=accent,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=false})
        new("UIListLayout",page,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
        new("UIPadding",page,{PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,8)})
        local tab:any={btn=btn,page=page,n=0}
        tabs[#tabs+1]=tab
        bind(btn.MouseButton1Click,function() pick(tab) end)
        if #tabs==1 then pick(tab) end

        function tab:Section(secName:string):any
            local sec:any={}
            local function nextOrder():number tab.n+=1;return tab.n end
            new("TextLabel",page,{Name="SecLabel",LayoutOrder=nextOrder(),Size=UDim2.new(1,0,0,24),BackgroundTransparency=1,Text=secName,Font=Enum.Font.SourceSansBold,TextSize=16,TextColor3=accent,TextXAlignment=Enum.TextXAlignment.Left})
            local function row(h:number):any
                local r=new("Frame",page,{LayoutOrder=nextOrder(),Size=UDim2.new(1,0,0,h),BackgroundColor3=surface,BorderSizePixel=0})
                round(r,8)
                return r
            end
            local function rowLabel(parent:Instance,text:string,size:UDim2)
                new("TextLabel",parent,{BackgroundTransparency=1,Position=UDim2.fromOffset(12,0),Size=size,Text=text,Font=Enum.Font.SourceSans,TextSize=15,TextColor3=white,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
            end

            function sec:Toggle(o:any):any
                local r=row(44)
                rowLabel(r,o.Name or "",UDim2.new(1,-72,1,0))
                local btn=new("TextButton",r,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",ZIndex=2})
                local track=new("Frame",r,{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(42,22),BackgroundColor3=bg,BorderSizePixel=0})
                round(track,11)
                local knob=new("Frame",track,{Position=UDim2.fromOffset(3,3),Size=UDim2.fromOffset(16,16),BackgroundColor3=muted,BorderSizePixel=0})
                round(knob,8)
                local state=o.Default==true
                local obj:any={}
                local function paint()
                    track.BackgroundColor3=state and accent2 or bg
                    knob.BackgroundColor3=state and white or muted
                    knob.Position=state and UDim2.fromOffset(23,3) or UDim2.fromOffset(3,3)
                end
                paint()
                function obj:Set(v:any,silent:boolean?)
                    v=v==true
                    if v==state then return end
                    state=v;paint()
                    if not silent and o.Callback then task.spawn(o.Callback,v) end
                end
                function obj:Get():boolean return state end
                bind(btn.MouseButton1Click,function() obj:Set(not state,false) end)
                return obj
            end

            function sec:Dropdown(o:any):any
                local opts:{any}=o.Options or {}
                local value:any=o.Default
                local r=new("Frame",page,{LayoutOrder=nextOrder(),Size=UDim2.new(1,0,0,44),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=surface,BorderSizePixel=0})
                round(r,8)
                new("UIListLayout",r,{SortOrder=Enum.SortOrder.LayoutOrder})
                local head=new("TextButton",r,{LayoutOrder=1,Size=UDim2.new(1,0,0,44),BackgroundTransparency=1,Text=""})
                rowLabel(head,o.Name or "",UDim2.new(.5,-12,1,0))
                local cur=new("TextLabel",head,{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,0),Size=UDim2.new(.5,-20,1,0),Text="",Font=Enum.Font.SourceSansSemibold,TextSize=15,TextColor3=accent,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Right})
                local list=new("Frame",r,{LayoutOrder=2,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false})
                new("UIListLayout",list,{SortOrder=Enum.SortOrder.LayoutOrder})
                local obj:any={}
                local function paint() cur.Text=(if value~=nil then tostring(value) else "—").." ▾" end
                paint()
                function obj:Set(v:any,silent:boolean?)
                    value=v;paint()
                    if not silent and o.Callback then task.spawn(o.Callback,v) end
                end
                function obj:Get():any return value end
                for i,opt in ipairs(opts) do
                    local b=new("TextButton",list,{LayoutOrder=i,Size=UDim2.new(1,0,0,34),BackgroundColor3=bg,BackgroundTransparency=.35,BorderSizePixel=0,Text=tostring(opt),Font=Enum.Font.SourceSans,TextSize=15,TextColor3=white,AutoButtonColor=true})
                    bind(b.MouseButton1Click,function() list.Visible=false;obj:Set(opt,false) end)
                end
                bind(head.MouseButton1Click,function() list.Visible=not list.Visible end)
                return obj
            end

            function sec:Slider(o:any):any
                local min:number,max:number,step:number=o.Min or 0,o.Max or 100,o.Step or 1
                if step<=0 then step=1 end
                local suffix:string=o.Suffix or ""
                local value:number=math.clamp(o.Default or min,min,max)
                local r=row(60)
                rowLabel(r,o.Name or "",UDim2.new(1,-130,0,34))
                local val=new("TextLabel",r,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,6),Size=UDim2.fromOffset(112,22),BackgroundTransparency=1,Text="",Font=Enum.Font.SourceSansSemibold,TextSize=15,TextColor3=accent,TextXAlignment=Enum.TextXAlignment.Right})
                local track=new("Frame",r,{Position=UDim2.new(0,12,0,42),Size=UDim2.new(1,-24,0,8),BackgroundColor3=bg,BorderSizePixel=0})
                round(track,4)
                local fill=new("Frame",track,{Size=UDim2.fromScale(0,1),BackgroundColor3=accent2,BorderSizePixel=0})
                round(fill,4)
                local hit=new("TextButton",r,{Position=UDim2.new(0,0,0,32),Size=UDim2.new(1,0,0,28),BackgroundTransparency=1,Text="",ZIndex=2})
                local obj:any={}
                local function paint()
                    val.Text=fmt(value)..suffix
                    fill.Size=UDim2.fromScale((value-min)/math.max(max-min,1e-9),1)
                end
                paint()
                function obj:Set(v:number,silent:boolean?)
                    v=math.clamp(math.floor((v-min)/step+.5)*step+min,min,max)
                    if v==value then paint();return end
                    value=v;paint()
                    if not silent and o.Callback then task.spawn(o.Callback,v) end
                end
                function obj:Get():number return value end
                local dragging=false
                local function fromX(x:number)
                    local w=track.AbsoluteSize.X
                    if w<=0 then return end
                    obj:Set(min+(max-min)*math.clamp((x-track.AbsolutePosition.X)/w,0,1),false)
                end
                bind(hit.InputBegan,function(i:InputObject) if isPress(i) then dragging=true;fromX(i.Position.X) end end)
                bind(UIS.InputChanged,function(i:InputObject) if dragging and isMove(i) then fromX(i.Position.X) end end)
                bind(UIS.InputEnded,function(i:InputObject) if isPress(i) then dragging=false end end)
                return obj
            end

            function sec:Button(o:any):any
                local b=new("TextButton",page,{LayoutOrder=nextOrder(),Size=UDim2.new(1,0,0,38),BackgroundColor3=accent2,Text=o.Name or "",Font=Enum.Font.SourceSansSemibold,TextSize=16,TextColor3=white,AutoButtonColor=true})
                round(b,8)
                bind(b.MouseButton1Click,function() if o.Callback then task.spawn(o.Callback) end end)
                return {}
            end
            return sec
        end
        return tab
    end

    function api:AddSettingsTab():any return self:Tab("SETTINGS") end

    local toasts=new("Frame",root,{Name="Toasts",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(300,10),BackgroundTransparency=1,ZIndex=200})
    new("UIListLayout",toasts,{Padding=UDim.new(0,6),HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder})
    function api:Notify(o:any)
        local f=new("Frame",toasts,{Size=UDim2.fromOffset(300,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=bg,BorderSizePixel=0,ZIndex=200})
        round(f,10)
        new("UIStroke",f,{Color=accent,Thickness=1,Transparency=.3})
        new("UIPadding",f,{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
        new("UIListLayout",f,{SortOrder=Enum.SortOrder.LayoutOrder})
        new("TextLabel",f,{LayoutOrder=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Text=tostring(o.Title or ""),Font=Enum.Font.SourceSansBold,TextSize=16,TextColor3=accent,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=201})
        new("TextLabel",f,{LayoutOrder=2,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Text=tostring(o.Text or ""),Font=Enum.Font.SourceSans,TextSize=14,TextColor3=white,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=201})
        task.delay(o.Duration or 4,function() if f.Parent then f:Destroy() end end)
    end

    local orb=new("TextButton",root,{Name="PrismOrb",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(52,52),BackgroundColor3=accent2,Text="K",Font=Enum.Font.GothamBlack,TextSize=26,TextColor3=white,AutoButtonColor=true,Visible=false})
    round(orb,26)
    new("UIStroke",orb,{Color=accent,Thickness=1.5})

    function api:Toggle(show:boolean?)
        local yes:boolean
        if show==nil then yes=not self.Visible else yes=show end
        self.Visible=yes;c.Visible=yes;orb.Visible=(not yes) and not self.Closed
    end
    function api:SetTitle(_name:string) title.Text="ถนนพระเครื่อง" end
    function api:SetStatus(t:any) statusLbl.Text=tostring(t) end
    function api:SetAccent(col:Color3) accent=col;stroke.Color=col end
    function api:SetScale(s:number) scale.Scale=s end
    function api:Destroy()
        self.Closed=true
        for _,x in ipairs(con) do pcall(function() x:Disconnect() end) end
        pcall(function() root:Destroy() end)
    end
    local last=""
    function api:Update(s:any,ctl:any,paused:boolean,_cfg:any)
        local cash=s and tonumber(s.Cash) or 0
        local text=(paused and "พักระบบ" or tostring(ctl.Status)).." | ฿"..string.format("%.0f",cash).." | ขุด "..tostring(ctl.DigSuccess or 0)
        if text~=last then last=text;self:SetStatus(text) end
    end

    bind(minBtn.MouseButton1Click,function() api:Toggle(false) end)
    bind(closeBtn.MouseButton1Click,function() api:Destroy() end)
    bind(orb.MouseButton1Click,function() api:Toggle(true) end)
    bind(UIS.InputBegan,function(i:InputObject,gp:boolean) if not gp and i.KeyCode==api.ToggleKey then api:Toggle() end end)

    -- drag the window by its header (mouse or touch)
    local dragStart:Vector3?,startPos:UDim2?=nil,nil
    bind(header.InputBegan,function(i:InputObject) if isPress(i) then dragStart=i.Position;startPos=c.Position end end)
    bind(UIS.InputChanged,function(i:InputObject)
        if dragStart and startPos and isMove(i) then
            local d=i.Position-dragStart
            c.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
        end
    end)
    bind(UIS.InputEnded,function(i:InputObject) if isPress(i) then dragStart=nil end end)

    -- fit smaller screens (phones / emulators)
    local cam=workspace.CurrentCamera
    local function fit()
        if not cam then return end
        local v=cam.ViewportSize
        scale.Scale=math.max(.5,math.min(1,(v.X-20)/(W+24),(v.Y-20)/(H+10)))
    end
    if cam then bind(cam:GetPropertyChangedSignal("ViewportSize"),fit);fit() end

    api:SetTitle("")
    return api
end)()
assert(UI and UI.Tab and UI.Toggle and UI.SetTitle, "MoyXHub UI unavailable")
if env.MoyXHub and env.MoyXHub.Stop then pcall(env.MoyXHub.Stop) end
if env.TwoK and env.TwoK.Stop then pcall(env.TwoK.Stop) end -- legacy hub cleanup
local old = env.MoyXCtl
if old and old.Stop then old.Stop() end
local Hub: any = {Running=true, Flags=cfg, Conns={}, UI=UI}
Hub.Flags.Farm = initialFarm
env.MoyXHub = Hub
UI:SetTitle("MoyXHub")
local alive = true
local connections: {RBXScriptConnection} = {}
local cleanup: (() -> ())? = nil
local STATE = {
    connect = function(signal: RBXScriptSignal, fn: (...any) -> ()) table.insert(connections,signal:Connect(fn)) end,
    onCleanup = function(fn: () -> ()) cleanup = fn end,
    alive = function() return alive end,
}
local function rare(v: any): boolean
    local m = lab.Models[v.Model]
    return not m or m.Tier=="legend" or m.Tier=="ancient"
end
local running = initialFarm
local data: any = nil
local lastStateAt=0
local helloPending=false
local function tutorialActive():boolean return data~=nil and data.Tutorial~=nil and data.Tutorial.Active==true end
local function readyToPlay():boolean return data~=nil and shopReady and not tutorialActive() end
local status = "Starting"
local attempts = oldStats.Attempts or 0
local accepted = oldStats.Accepted or 0
local lastAction = ""
local lastError = ""
local ctl: any = {Enabled=running and not initialPaused, Status=status, Accepted=accepted, Attempts=attempts, LastAction="", LastError=""}
env.MoyXCtl = ctl
ctl.Classify = classify
ctl.Real = oldStats.Real or 0
ctl.Fake = oldStats.Fake or 0
ctl.Unknown = oldStats.Unknown or 0
ctl.SelfCorrect = oldStats.SelfCorrect or 0
ctl.SelfWrong = oldStats.SelfWrong or 0
ctl.LastVerdict = oldStats.LastVerdict or ""
ctl.LastReason = oldStats.LastReason or ""
ctl.Stop = function()
    alive = false
    Hub.Running = false
    for _,conn in ipairs(connections) do conn:Disconnect() end
    if cleanup then cleanup() end
end
local function report(s: string)
    local changed = status ~= s
    status = s
    ctl.Status = s
    if changed and Hub.Running then pcall(function() UI:SetStatus(s) end) end
end
local paused = initialPaused
local modeEpoch=0
local tutorialEpoch=0
local tutorialRunEpoch=-1
local returnPending=false
local returnNext=0
ctl.ReturnShop={Pending=false,Attempts=0,Arrivals=0,LastSeconds=0,Speed=0}
local farmToggle:any=nil
local newPlayerToggle:any=nil
local smartStaffToggle:any=nil
local digToggle:any=nil
local featureToggles:any={}
local gearToggle:any=nil
local function setGear(v:boolean)
    setGearFlags(v)
    if gearToggle then gearToggle:Set(v,true) end
end
ctl.SetGear=setGear
local function setNewPlayer(v:boolean)
    if cfg.AutoNewPlayer~=v then
        tutorialEpoch+=1
        cfg.AutoNewPlayer=v
        if v and not running and not cfg.AutoDig and not cfg.AutoGear and not cfg.AutoExpand and not cfg.AutoHire then paused=false end
    end
    ctl.NewPlayerEnabled=cfg.AutoNewPlayer
    if newPlayerToggle then newPlayerToggle:Set(cfg.AutoNewPlayer,true) end
end
ctl.SetNewPlayer=setNewPlayer
ctl.NewPlayerEnabled=cfg.AutoNewPlayer
local function setSmartStaff(v:boolean)
    cfg.SmartStaff=v
    ctl.SmartStaffEnabled=v
    if smartStaffToggle then smartStaffToggle:Set(v,true) end
end
ctl.SetSmartStaff=setSmartStaff
ctl.SmartStaffEnabled=cfg.SmartStaff
local cancelDigInput:()->()=function() end
local function setFarm(v: boolean)
    modeEpoch+=1
    if v then
        local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        returnPending=seat~=nil and (cfg.AutoDig or (rt~=nil and rt:IsA("BasePart") and (rt.Position-seat.Position).Magnitude>35))
        returnNext=0
        ctl.ReturnShop.Pending=returnPending
        setDigFlags(false)
        cancelDigInput()
        if digToggle then digToggle:Set(false,true) end
        paused=false
    end
    running = v
    ctl.Enabled = v and not paused
    Hub.Flags.Farm = v
    setGameplayFlags(v)
    ctl.HaggleStatus=v and "เปิด • รอลูกค้า" or "ปิด Auto Play"
    ctl.ShowroomStatus=v and "เปิด • รอตรวจตู้โชว์" or "ปิด Auto Play"
    if not v then
        returnPending=false;ctl.ReturnShop.Pending=false
        if not (cfg.AutoNewPlayer and tutorialActive()) then
            local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
            local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
            if h and rt and rt:IsA("BasePart") then h:MoveTo(rt.Position);h:Move(Vector3.zero) end
        end
    end
    if farmToggle then farmToggle:Set(v,true) end
    report(v and "กำลังทำงาน" or "หยุดการทำงาน")
end
local function setDig(v:boolean)
    modeEpoch+=1
    if v then setFarm(false);paused=false end
    setDigFlags(v)
    if not v then
        cancelDigInput()
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        local root=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        if h and root and root:IsA("BasePart") then h:MoveTo(root.Position);h:Move(Vector3.zero) end
    end
    if digToggle then digToggle:Set(v,true) end
end
ctl.SetDig=setDig
-- Diagnostic controls share the same pause and FARM state as the UI.
ctl.SetFarm = setFarm
ctl.SetPaused = function(v:boolean)
    modeEpoch+=1
    if paused~=v then tutorialEpoch+=1 end
    paused=v
    if v then cancelDigInput() end
    ctl.Enabled=running and not paused
    if paused then
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        if h and rt and rt:IsA("BasePart") then h:MoveTo(rt.Position);h:Move(Vector3.zero) end
    end
    report(paused and "พักระบบ • F8 เล่นต่อ" or "กำลังทำงาน")
end
ctl.Snapshot=function() return data end
ctl.ActionOK={}
ctl.ActionRejected={}
Hub.Stop = function()
    if not Hub.Running then return end
    ctl.Stop()
    pcall(function() UI:Destroy() end)
end
STATE.connect(Push.OnClientEvent,function(kind, payload)
    if kind == "state" and type(payload)=="table" then data = payload;lastStateAt=os.clock()
    elseif kind == "verdict" and type(payload)=="table" then
        if payload.Right then ctl.SelfCorrect += 1 else ctl.SelfWrong += 1 end
        print("[Moy Eye] Server verdict",payload.Right,payload.Genuine)
    end
end)
STATE.connect(UIS.InputBegan,function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.F8 then
        if running or cfg.AutoNewPlayer or cfg.AutoExpand or cfg.AutoGear or cfg.AutoDig or cfg.AutoHire or cfg.AutoShovelBuy or cfg.AutoShovelEquip or cfg.AutoShovelRepair or cfg.AutoShowroom then
            ctl.SetPaused(not paused)
        end
    end
end)
STATE.onCleanup(function()
    running = false
    ctl.Enabled = false
    Hub.Flags.Farm=false
    setGameplayFlags(false)
    setDigFlags(false)
    setGearFlags(false)
    report("Stopped")
    local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if h then h:Move(Vector3.zero) end
end)
local tutorialBusy=false
local function tutorialCanRun():boolean
    return cfg.AutoNewPlayer and not paused and STATE.alive() and shopReady and tutorialActive()
end
local function active(): boolean
    if tutorialBusy then return tutorialCanRun() and tutorialRunEpoch==tutorialEpoch end
    return running and ctl.Enabled and not paused and STATE.alive() and readyToPlay()
end
-- Acknowledge only the game's daily profit report while Auto Play is active.
ctl.ReportsClosed=0
local lastReportClick=-100
local function closeDailyReport():boolean
    if not active() or os.clock()-lastReportClick<1 then return false end
    local shop=P.PlayerGui:FindFirstChild("ShopClient")
    local canvas=shop and shop:FindFirstChild("UIKitCanvas")
    local panel=canvas and canvas:FindFirstChild("Report")
    if not panel or not panel:IsA("GuiObject") or not panel.Visible then return false end
    if shop and shop:IsA("ScreenGui") and not shop.Enabled then return false end
    local body=panel:FindFirstChild("Body")
    local button=body and body:FindFirstChild("OK")
    local label=button and button:FindFirstChild("Label")
    if not button or not button:IsA("GuiButton") or not button.Visible or not label or not label:IsA("TextLabel") or label.Text~="รับทราบ" then return false end
    lastReportClick=os.clock()
    local listeners:any=(getconnections::any)(button.Activated)
    local invoked=false
    for _,conn in ipairs(listeners) do
        if not active() then break end
        if conn.Function then
            local ok=pcall(conn.Function)
            invoked=invoked or ok
        end
    end
    if invoked then
        task.wait(.3)
        if not panel.Visible then ctl.ReportsClosed+=1;return true end
    end
    return false
end
task.spawn(function()
    while STATE.alive() do
        local ok,err=pcall(closeDailyReport)
        if not ok then ctl.LastError=tostring(err) end
        task.wait(.4)
    end
end)
local function upgradeActive(): boolean
    return not paused and STATE.alive() and readyToPlay() and (cfg.AutoExpand or cfg.AutoGear)
end
local function extraActive(): boolean
    return not paused and STATE.alive() and readyToPlay() and (cfg.AutoDig or cfg.AutoHire)
end
local function waitFor(t: number): boolean
    local start = os.clock()
    repeat task.wait(0.1) until not active() or os.clock()-start >= t
    return active()
end
local remotePending=false
local customerVerbs={self=true,machine=true,handBack=true,buy=true,buyPost=true,pass=true,haggle=true}
ctl.FastTiming={Confirmed=0,Fallback=0,LastWait=0,TotalWait=0,Count=0}
local function captureCustomerAction(name:string,arg:any):any
    if not customerVerbs[name] or tutorialBusy or type(arg)~="table" or type(arg.i)~="number" then return nil end
    local c=data and data.Customer
    local v=c and c.Items and c.Items[arg.i]
    if not c or not v then return nil end
    return {customer=c.Id,index=arg.i,id=v.Id,stage=v.Stage,ask=v.Ask,postAsk=v.PostAsk}
end
local function customerAcknowledged(old:any):boolean
    local c=data and data.Customer
    if not data then return false end
    if not c or c.Id~=old.customer then return true end
    local v=c.Items and c.Items[old.index]
    return not v or v.Id~=old.id or v.Stage~=old.stage or v.Ask~=old.ask or v.PostAsk~=old.postAsk
end
local function waitCustomerUpdate(old:any)
    local started=os.clock()
    repeat
        if not active() then break end
        if customerAcknowledged(old) then break end
        task.wait(.05)
    until os.clock()-started>=.8
    local elapsed=os.clock()-started
    local m=ctl.FastTiming
    m.Count+=1;m.LastWait=elapsed;m.TotalWait+=elapsed
    if customerAcknowledged(old) then m.Confirmed+=1 else m.Fallback+=1 end
end
local function action(name: string, arg: any?): boolean
    if remotePending or helloPending then return false end
    local isUpgrade = name=="upgrade" or name=="buyUp"
    local isDig = name=="digBuy" or name=="digEquip" or name=="digRepair"
    if isDig and not cfg.AutoDig then return false end
    local isExtra = name=="hire" or isDig
    if isUpgrade then
        if not upgradeActive() then return false end
    elseif isExtra then
        local requiredTutorialHire=name=="hire" and arg=="host" and tutorialBusy and active() and data and data.Tutorial and data.Tutorial.Step==6
        if not extraActive() and not requiredTutorialHire then return false end
    elseif not active() then return false end
    attempts += 1
    lastAction = name
    ctl.Attempts = attempts
    ctl.LastAction = name
    local customerBefore=captureCustomerAction(name,arg)
    remotePending=true
    local ok, yes, why = pcall(function() return Act:InvokeServer(name,arg) end)
    remotePending=false
    if ok and yes then
        accepted += 1
        ctl.ActionOK[name]=(ctl.ActionOK[name] or 0)+1
        ctl.Accepted = accepted
        ctl.LastError = ""
        print("[Moy Auto] OK",name)
        if customerBefore and cfg.FastLook then waitCustomerUpdate(customerBefore)
        elseif isUpgrade or isExtra then task.wait(0.8) else waitFor(0.8) end
        return true
    end
    ctl.ActionRejected[name]=(ctl.ActionRejected[name] or 0)+1
    lastError = tostring(ok and why or yes)
    ctl.LastError = lastError
    warn("[Moy Auto] Rejected",name,lastError)
    if isUpgrade or isExtra then task.wait(3) else waitFor(3) end
    return false
end
-- Normal Humanoid navigation. No teleport or speed modification.
local Pathfinding=game:GetService("PathfindingService")
local function walkNearImpl(point:Vector3,reach:number,enabled:()->boolean,normalOnly:boolean?):boolean
    if not enabled() then return false end
    local ch=P.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    if not ch or not hum or not rt or not rt:IsA("BasePart") or hum.Health<=0 then return false end
    local root=rt :: BasePart
    local function valid():boolean
        return enabled() and P.Character==ch and root.Parent~=nil and hum.Health>0
    end
    local function stop()
        if root.Parent and hum.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
    end
    if hum.Sit then
        hum.Sit=false
        local deadline=os.clock()+1.5
        repeat task.wait(.1) until not valid() or not hum.Sit or os.clock()>=deadline
        if not valid() or hum.Sit then return false end
    end
    local targetRange=math.max(2,math.min(reach-0.7,6.5))
    if (root.Position-point).Magnitude<=targetRange then return true end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={ch};ray.RespectCanCollide=true
    local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={ch};overlap.RespectCanCollide=true
    local height=hum.HipHeight+root.Size.Y/2
    if hum.RigType==Enum.HumanoidRigType.R6 then local leg=ch:FindFirstChild("Left Leg");if leg and leg:IsA("BasePart") then height+=leg.Size.Y end end
    -- Direct movement first. Only use pathfinding if the direct trip cannot finish.
    local useDirect=normalOnly==true or cfg.DirectWalk
    if useDirect and valid() then
        local begin=root.Position
        local saved:{[BasePart]:boolean}={}
        local connection:RBXScriptConnection?=nil
        local ok=pcall(function()
            connection=game:GetService("RunService").Stepped:Connect(function()
                if not valid() or not useDirect then return end
                for _,v in ipairs(ch:GetDescendants()) do
                    if v:IsA("BasePart") and v.CanCollide then
                        if saved[v]==nil then saved[v]=true end
                        v.CanCollide=false
                    end
                end
            end)
            local timeout=os.clock()+math.clamp((begin-point).Magnitude/math.max(hum.WalkSpeed,1)*1.6+3,3,60)
            local nextMove=0
            local progressAt=os.clock()
            local progress=root.Position
            repeat
                if os.clock()>=nextMove then hum:MoveTo(point);nextMove=os.clock()+4 end
                task.wait(.08)
                if (root.Position-progress).Magnitude>=1 then progress=root.Position;progressAt=os.clock() end
                if (root.Position-point).Magnitude<=targetRange then
                    local blocked=false
                    for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(root.Position),Vector3.new(2.2,3.8,2.2),overlap)) do
                        if ob.CanCollide then blocked=true;break end
                    end
                    if not blocked then break end
                end
            until not valid() or not useDirect or os.clock()>timeout or os.clock()-progressAt>2.2 or root.Position.Y<math.min(begin.Y,point.Y)-5
        end)
        if connection then connection:Disconnect() end
        for part,value in pairs(saved) do if part.Parent then part.CanCollide=value end end
        stop()
        task.wait(.2)
        if ok and valid() and (root.Position-point).Magnitude<=targetRange then
            ctl.DirectWalkCount=(ctl.DirectWalkCount or 0)+1
            return true
        end
        ctl.DirectWalkFailed=(ctl.DirectWalkFailed or 0)+1
        if not valid() then return false end
    end
    -- Leaving a seat can place the avatar above the walkable floor. Walk off it normally first.
    local under=workspace:Raycast(root.Position,-Vector3.yAxis*(height+1),ray)
    if under and (under.Instance:IsA("Seat") or under.Instance.Name=="Seat") then
        local exits:{{pos:Vector3,score:number}}={}
        for i=0,7 do
            local angle=i*math.pi/4
            local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
            local x=root.Position+dir*5
            local hit=workspace:Raycast(x+Vector3.yAxis*2,-Vector3.yAxis*14,ray)
            if hit and hit.Normal.Y>.85 and hit.Instance.Name:lower():find("floor",1,true) and not workspace:Raycast(root.Position,dir*5,ray) then
                local pos=hit.Position+Vector3.yAxis*.1
                local standing=hit.Position+Vector3.yAxis*(height+.08)
                local blocked=false
                for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                    if ob~=hit.Instance then blocked=true;break end
                end
                if not blocked then table.insert(exits,{pos=pos,score=(standing-point).Magnitude}) end
            end
        end
        table.sort(exits,function(a,b) return a.score<b.score end)
        if exits[1] then
            hum:MoveTo(exits[1].pos)
            local t=os.clock()+2.5
            repeat task.wait(.1) until not valid() or os.clock()>t or ((root.Position-exits[1].pos)*Vector3.new(1,0,1)).Magnitude<1.5
            stop()
            if not valid() then return false end
            task.wait(.2)
        end
    end
    local candidates:{ {pos:Vector3,score:number} }={}
    for _,radius in ipairs({3.5,4.5,5.5}) do
        for i=0,7 do
            local angle=i*math.pi/4
            local x=point+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            local hit=workspace:Raycast(x+Vector3.yAxis*5,-Vector3.yAxis*16,ray)
            if hit and hit.Normal.Y>.85 then
                local standing=hit.Position+Vector3.yAxis*(height+.08)
                if (standing-point).Magnitude<=targetRange then
                    local blocked=false
                    for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                        if ob~=hit.Instance then blocked=true;break end
                    end
                    if not blocked then table.insert(candidates,{pos=hit.Position+Vector3.yAxis*.1,score=(standing-root.Position).Magnitude}) end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score<b.score end)
    local deadline=os.clock()+math.clamp((root.Position-point).Magnitude/math.max(hum.WalkSpeed,1)*3+15,18,90)
    for i=1,math.min(#candidates,10) do
        if not valid() or os.clock()>deadline then break end
        local path=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
        local ok=pcall(function() path:ComputeAsync(root.Position,candidates[i].pos) end)
        if ok and path.Status==Enum.PathStatus.Success then
            local waypoints=path:GetWaypoints()
            local blocked=false
            local index=1
            local conn=path.Blocked:Connect(function(n) if n>=index then blocked=true end end)
            for j,wp in ipairs(waypoints) do
                index=j
                if not valid() or blocked or os.clock()>deadline then break end
                if (root.Position-point).Magnitude<=targetRange then break end
                if wp.Action==Enum.PathWaypointAction.Jump then hum.Jump=true end
                hum:MoveTo(wp.Position)
                local t=os.clock()+math.clamp((root.Position-wp.Position).Magnitude/math.max(hum.WalkSpeed,1)*2+1,2,7)
                repeat
                    task.wait(.1)
                    local d=root.Position-wp.Position
                    if Vector3.new(d.X,0,d.Z).Magnitude<=2 and math.abs(d.Y)<=height+3 then break end
                until not valid() or blocked or os.clock()>t or os.clock()>deadline or (root.Position-point).Magnitude<=targetRange
                local d=root.Position-wp.Position
                if Vector3.new(d.X,0,d.Z).Magnitude>2.5 and (root.Position-point).Magnitude>targetRange then break end
            end
            conn:Disconnect()
            path:Destroy()
            if valid() and (root.Position-point).Magnitude<=targetRange then
                stop();ctl.WalkCount=(ctl.WalkCount or 0)+1;return true
            end
        else
            path:Destroy()
        end
        stop()
    end
    stop()
    return false
end
-- Temporary auto-travel speed; restore the player's original speed after every trip.
local AUTO_WALK_BONUS=2
local function walkNear(point:Vector3,reach:number,enabled:()->boolean,normalOnly:boolean?):boolean
    if not enabled() then return false end
    local ch=P.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not root:IsA("BasePart") or hum.Health<=0 then return false end
    if (root.Position-point).Magnitude<=math.max(2,math.min(reach-.7,6.5)) and not hum.Sit then return true end
    local oldSpeed=hum.WalkSpeed
    hum.WalkSpeed=oldSpeed+AUTO_WALK_BONUS
    ctl.LastAutoWalkSpeed=hum.WalkSpeed
    local ok,result=pcall(walkNearImpl,point,reach,enabled,normalOnly==true)
    if hum.Parent then hum.WalkSpeed=oldSpeed end
    if not ok then
        if root.Parent and hum.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
        ctl.LastError=tostring(result)
        return false
    end
    return result==true
end
local walkCleanup:(()->())?=nil
local function shopWalk(part:BasePart):boolean
    if not active() then return false end
    local char=P.Character
    local h=char and char:FindFirstChildOfClass("Humanoid")
    local r=char and char:FindFirstChild("HumanoidRootPart")
    if not char or not h or not r or not r:IsA("BasePart") then return false end
    if h.SeatPart then h.Sit=false;h.Jump=true;task.wait(.4) end
    local radius=if part==shelf then 10 else 6.5
    local target=part.Position
    if (r.Position-target).Magnitude<=radius and not h.SeatPart then return true end
    local flat=Vector3.new(r.Position.X-target.X,0,r.Position.Z-target.Z)
    if flat.Magnitude<.01 then return false end
    local dest=Vector3.new(target.X,r.Position.Y,target.Z)+flat.Unit*(radius-1)
    local original:{[BasePart]:boolean}={}
    for _,v in ipairs(char:GetDescendants()) do
        if v:IsA("BasePart") then original[v]=v.CanCollide end
    end
    local conn:RBXScriptConnection?=nil
    local function restore()
        if conn then conn:Disconnect();conn=nil end
        for v,value in pairs(original) do if v.Parent then v.CanCollide=value end end
        if r.Parent and h.Parent then h:MoveTo(r.Position);h:Move(Vector3.zero) end
    end
    walkCleanup=restore
    local ok,err=pcall(function()
        conn=game:GetService("RunService").Stepped:Connect(function()
            for v in pairs(original) do if v.Parent then v.CanCollide=false end end
        end)
        h:MoveTo(dest)
        local t=os.clock()
        while active() and P.Character==char and os.clock()-t<4 do
            if (shelf and r.Position.Y<shelf.Position.Y-1.4) or (r.Position-target).Magnitude<=radius then break end
            task.wait(.1)
        end
    end)
    restore()
    walkCleanup=nil
    task.wait(.25)
    if not ok then ctl.LastError=tostring(err) end
    return ok and active() and not h.SeatPart and (r.Position-target).Magnitude<=radius
end
local priorWalkStop=ctl.Stop
ctl.Stop=function() if walkCleanup then walkCleanup() end;priorWalkStop() end
local guard=R:FindFirstChild("GuardAlert")
if guard and guard:IsA("RemoteEvent") then
    STATE.connect(guard.OnClientEvent,function()
        if active() or (cfg.AutoDig and extraActive()) then
            if walkCleanup then walkCleanup() end
            setFarm(false)
            setDig(false)
            report("หยุด • เกมแจ้งเตือน")
        end
    end)
end
local function near(part:BasePart):boolean
    if not active() or not part or not part.Parent then return false end
    local ok=walkNear(part.Position,7,active,true)
    if not ok and active() then report("ไม่พบทางเดินไป "..part.Name) end
    return ok
end
local function returnShopStep():boolean
    if not active() or not returnPending or not seat then return false end
    if os.clock()<returnNext then return true end
    local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
    if not rt or not rt:IsA("BasePart") then return true end
    if (rt.Position-seat.Position).Magnitude<=8 then
        returnPending=false;ctl.ReturnShop.Pending=false;ctl.ReturnShop.Arrivals+=1
        report("กลับถึงร้านแล้ว")
        return false
    end
    ctl.ReturnShop.Attempts+=1
    report("กำลังเดินกลับร้าน")
    local epoch=modeEpoch
    local started=os.clock()
    local ok=walkNear(seat.Position,9,function() return active() and modeEpoch==epoch and returnPending end,true)
    ctl.ReturnShop.LastSeconds=os.clock()-started
    ctl.ReturnShop.Speed=ctl.LastAutoWalkSpeed or 0
    if not active() or modeEpoch~=epoch then return true end
    if ok then
        returnPending=false;ctl.ReturnShop.Pending=false;ctl.ReturnShop.Arrivals+=1
        report("กลับถึงร้านแล้ว")
    else
        returnNext=os.clock()+2
        report("กลับร้านไม่ถึง • รอลองเส้นทางใหม่")
    end
    return true
end
local function approachPrompt(part:BasePart,pr:ProximityPrompt,name:string):boolean
    local ch=P.Character
    local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    if not ch or not h or not rt or not rt:IsA("BasePart") then return false end
    local root=rt :: BasePart
    local function valid():boolean return active() and P.Character==ch and pr.Parent~=nil and pr.Enabled and h.Health>0 end
    local function shown():boolean
        local gui=P.PlayerGui:FindFirstChild("Prompt_"..name)
        return gui~=nil and (root.Position-part.Position).Magnitude<=pr.MaxActivationDistance
    end
    if shown() and not h.Sit then return true end
    if h.SeatPart or h.Sit then h.Sit=false;h.Jump=true;task.wait(.5) end
    if not valid() then return false end
    if shown() then return true end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={ch};ray.RespectCanCollide=true
    local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={ch};overlap.RespectCanCollide=true
    local candidates:{{pos:Vector3,score:number}}={}
    local height=h.HipHeight+root.Size.Y/2
    if h.RigType==Enum.HumanoidRigType.R6 then local leg=ch:FindFirstChild("Left Leg");if leg and leg:IsA("BasePart") then height+=leg.Size.Y end end
    for _,radius in ipairs({4.5,5.5,3.5}) do
        for i=0,7 do
            local angle=i*math.pi/4
            local pt=part.Position+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            local hit=workspace:Raycast(pt+Vector3.yAxis*5,-Vector3.yAxis*16,ray)
            if hit and hit.Normal.Y>.85 then
                local stand=hit.Position+Vector3.yAxis*(height+.08)
                local blocked=false
                for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                    if ob~=hit.Instance then blocked=true;break end
                end
                if not blocked and (stand-part.Position).Magnitude<=pr.MaxActivationDistance-.5 then
                    local competitor=seat and (stand-seat.Position).Magnitude or math.huge
                    local targetDist=(stand-part.Position).Magnitude
                    local penalty=if competitor<targetDist+1 then 30 else 0
                    table.insert(candidates,{pos=hit.Position+Vector3.yAxis*.1,score=(root.Position-stand).Magnitude+penalty})
                end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.score<b.score end)
    local untilAt=os.clock()+18
    for i=1,math.min(6,#candidates) do
        if not valid() or os.clock()>=untilAt then break end
        local dest=candidates[i].pos+Vector3.yAxis*height
        walkNear(dest,2.8,function() return valid() and not shown() end,true)
        if valid() and shown() then return true end
        if not valid() or os.clock()>=untilAt then break end
        local path=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
        local ok=pcall(function()path:ComputeAsync(root.Position,candidates[i].pos)end)
        if ok and path.Status==Enum.PathStatus.Success then
            for _,wp in ipairs(path:GetWaypoints()) do
                if not valid() or shown() or os.clock()>=untilAt then break end
                if wp.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
                h:MoveTo(wp.Position)
                local t=os.clock()+3
                repeat task.wait(.1) until not valid() or shown() or os.clock()>=t or ((root.Position-wp.Position)*Vector3.new(1,0,1)).Magnitude<1.5
            end
        end
        path:Destroy()
        if root.Parent then h:MoveTo(root.Position);h:Move(Vector3.zero) end
        if valid() and shown() then return true end
    end
    return valid() and shown()
end
local function prompt(part: BasePart, name: string): boolean
    if not part or not part.Parent then return false end
    local pr = part:FindFirstChild(name,true)
    if not pr or not pr:IsA("ProximityPrompt") or not pr.Enabled then return false end
    if not approachPrompt(part,pr,name) or not active() then return false end
    if name=="TakePrompt" and not tutorialBusy and ctl.StaffDelegation and ctl.StaffDelegation(data).Runner then return false end
    pr:InputHoldBegin()
    local ok=waitFor(math.max(.1,pr.HoldDuration)+.4)
    pcall(function() pr:InputHoldEnd() end)
    if not ok then return false end
    return waitFor(.5)
end
local function sit(): boolean
    local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if not seat or not seat.Parent then return false end
    if h and h.SeatPart == seat then return true end
    if not near(seat) then report("Cannot reach chair"); return false end
    local pr = seat:FindFirstChild("SitPrompt",true)
    if not pr then pr = counter.Chair:FindFirstChild("SitPrompt",true) end
    if pr and pr:IsA("ProximityPrompt") and pr.Enabled then
        pr:InputHoldBegin()
        local held=waitFor(math.max(.1,pr.HoldDuration)+.2)
        pcall(function() pr:InputHoldEnd() end)
        if not held then return false end
    elseif h then
        h:MoveTo(seat.Position)
    end
    waitFor(1)
    return h ~= nil and h.SeatPart == seat
end
local function idsWhere(items: any, pred: (any)->boolean): {any}
    local ids = {}
    for _,v in pairs(items or {}) do
        if v.Id and pred(v) then table.insert(ids,v.Id) end
    end
    return ids
end
local function atStation(part: BasePart, verb: string, ids: {any})
    if #ids > 0 then
        if near(part) then
            if verb=="collectScanner" then
                local wanted={}
                for _,id in ipairs(ids) do wanted[id]=true end
                ids=idsWhere(data and data.Scans,function(v) return v.Done and wanted[v.Id]==true and (tutorialBusy or not ctl.StaffOwnsScan or not ctl.StaffOwnsScan(data,v)) end)
            end
            if #ids>0 then action(verb,{ids=ids}) end
        else report("Cannot reach "..verb) end
        return true
    end
    return false
end
local upgradeCooldown = 0
ctl.UpgradeCount = oldStats.UpgradeCount or 0
ctl.UpgradeStatus = "ปิดระบบอัปเกรด"
local gearOrder = {"scanSlots","scanSpeed","liveSpeed","ringLight","sign","tray","safeCap"}
-- Auto budget: manual values stay intact; effective limits follow the latest cash.
local starterReserveDefault=cfg.Reserve==2500
local function budgetPlan(s:any):any
    if not cfg.AutoBudget then
        local cash=s and tonumber(s.Cash)
        local starter=starterReserveDefault and cfg.Reserve==2500 and s and (tonumber(s.Level) or 0)<=2 and cash~=nil and cash>=0
        local reserve=if starter then math.min(cfg.Reserve,math.ceil((cash or 0)*.30)) else cfg.Reserve
        return {min=cfg.MinBuy,max=cfg.MaxBuy,reserve=reserve,ready=true,starter=starter==true}
    end
    local cash=s and tonumber(s.Cash)
    if not cash or cash~=cash or cash==math.huge or cash==-math.huge then return {min=1,max=0,reserve=0,ready=false} end
    cash=math.max(0,math.floor(cash))
    local reserve=math.min(5000000,math.ceil(cash*.30))
    local max=math.max(0,math.min(5000000,math.floor(cash*.50),cash-reserve))
    return {min=1,max=max,reserve=reserve,cash=cash,ready=true}
end
ctl.BudgetPlan=budgetPlan
local function reserveFor(s:any):number
    local p=budgetPlan(s)
    return p.ready and p.reserve or math.huge
end

local function upgradePlan(s: any): (string?,any?,string)
    if not s or (s.Tutorial and s.Tutorial.Active) then return nil,nil,"รอผ่านบทสอน" end
    local budget = math.max(0,(s.Cash or 0)-reserveFor(s))
    local nextStage = s.Next
    local stageReady = cfg.AutoExpand and nextStage and not nextStage.Blocked and (s.Level or 0)>= (nextStage.Level or math.huge)
    local function gearPlan(): (string?,any?,string)
        if not cfg.AutoGear then return nil,nil,"ปิดอัปเกรดอุปกรณ์" end
        for _,id in ipairs(gearOrder) do
            local u = shopConfig.UpgradeById[id]
            if u and Hub.Flags["Gear_"..id] then
                local level = (s.Up or {})[id] or 0
                if level < shopConfig.UpgradeCap(u,s.Stage) then
                    local cost = shopConfig.UpgradePrice(u,level)
                    if cost<=budget then return "buyUp",id,u.Name.." ฿"..tostring(cost) end
                end
            end
        end
        return nil,nil,"อุปกรณ์เต็มหรือเงินไม่พอ"
    end
    if cfg.UpgradePriority=="อุปกรณ์ก่อน" then
        local verb,arg,desc=gearPlan()
        if verb then return verb,arg,desc end
    end
    if stageReady then
        if nextStage.Cost<=budget then return "upgrade",nil,nextStage.Name.." ฿"..tostring(nextStage.Cost) end
        if cfg.UpgradePriority=="ขยายร้านก่อน" then
            return nil,nil,"เก็บเงินขยายร้าน: ขาด ฿"..tostring(math.max(0,nextStage.Cost-budget))
        end
    end
    local verb,arg,desc=gearPlan()
    if verb then return verb,arg,desc end
    if cfg.AutoExpand then
        if not nextStage then return nil,nil,"ร้านขั้นสูงสุดแล้ว" end
        if nextStage.Blocked then return nil,nil,"ยังไม่ผ่านเงื่อนไขตู้โชว์" end
        if not stageReady then return nil,nil,"เลเวลยังไม่ถึง" end
        return nil,nil,"เก็บเงินขยายร้าน"
    end
    return nil,nil,desc
end
ctl.UpgradePlan = upgradePlan
local function tryUpgrade(s: any): boolean
    if not upgradeActive() then return false end
    if os.clock()<upgradeCooldown then return false end
    local verb,arg,desc=upgradePlan(s)
    ctl.UpgradeStatus=desc
    if not verb then return false end
    upgradeCooldown=os.clock()+12
    report("อัปเกรด: "..desc)
    if action(verb,arg) then
        ctl.UpgradeCount+=1
        UI:Notify({Title="อัปเกรดสำเร็จ",Text=desc,Duration=4})
        upgradeCooldown=os.clock()+5
    end
    return true
end
-- Staff and excavation, sharing the same main worker.
local extraNext,digNext,staffNext,shovelNext=0,0,0,0
local digFails=0
local digCooldown:{[Instance]:number}={}
local activeDigPrompt:ProximityPrompt?=nil
local digKeyHeld=false
ctl.DigStatus="ปิดระบบขุด";ctl.DigSuccess=0;ctl.DigAttempts=0;ctl.HireCount=0;ctl.ShovelStatus="รอข้อมูล";ctl.Boxes=0
STATE.connect(Push.OnClientEvent,function(kind,payload)
    if kind=="digChest" then ctl.Boxes+=1;ctl.DigStatus="ได้รับผลขุด / กล่อง" end
end)
local digWalkCleanup:(()->())?=nil
ctl.DigWalk={Attempts=0,Reached=0,Restored=0,Active=false}
local function stopDigInput()
    if activeDigPrompt then pcall(function() (activeDigPrompt :: ProximityPrompt):InputHoldEnd() end);activeDigPrompt=nil end
    if digKeyHeld then pcall(function() keyrelease(0x45) end);digKeyHeld=false end
end
cancelDigInput=function()
    stopDigInput()
    if digWalkCleanup then digWalkCleanup() end
end
local priorStop=ctl.Stop
ctl.Stop=function() cancelDigInput();priorStop() end
local function extraWait(t:number,digOnly:boolean?):boolean
    local deadline=os.clock()+t
    repeat
        if not extraActive() or (digOnly and not cfg.AutoDig) then stopDigInput();return false end
        task.wait(.08)
    until os.clock()>=deadline
    return true
end
local function promptPoint(pr:ProximityPrompt):Vector3?
    local a=pr.Parent
    if a and a:IsA("Attachment") then return a.WorldPosition end
    if a and a:IsA("BasePart") then return a.Position end
    return nil
end
-- DIG uses regular pathfinding and the same temporary +2 walking bonus as FARM.
local function walkExtra(point:Vector3,reach:number,onlyDig:boolean?):boolean
    local epoch=modeEpoch
    local function enabled() return extraActive() and modeEpoch==epoch and (not onlyDig or cfg.AutoDig) end
    if not enabled() then return false end
    if not onlyDig then return walkNear(point,reach,enabled,true) end
    local char=P.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not root:IsA("BasePart") or hum.Health<=0 then return false end
    ctl.DigWalk.Attempts+=1
    ctl.DigWalk.Active=true
    ctl.DigWalk.Speed=hum.WalkSpeed+2
    local originalSpeed=hum.WalkSpeed
    local cancelled=false
    local function restore()
        if cancelled then return end
        cancelled=true
        if hum.Parent then hum.WalkSpeed=originalSpeed end
        if hum.Parent and root.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
        ctl.DigWalk.Active=false
        ctl.DigWalk.Restored+=1
    end
    digWalkCleanup=restore
    local ok=walkNear(point,reach,function() return not cancelled and enabled() end,true)
    local arrived=ok and not cancelled and enabled()
    restore()
    digWalkCleanup=nil
    if arrived then ctl.DigWalk.Reached+=1 end
    return arrived
end
local function staffPlan(s:any):any
    if not s or not s.Staff or not cfg.AutoHire then return nil end
    local wages=0
    for _,v in ipairs(shopConfig.Staff) do if (s.Staff.Hired or {})[v.Id] then wages+=shopConfig.StaffWage(v,s.Stage) end end
    local budget=(s.Cash or 0)-reserveFor(s)-(s.Staff.Owed or 0)-wages*2
    for _,id in ipairs({"host","runner","seller","front","clerk"}) do
        for _,v in ipairs(shopConfig.Staff) do
            if v.Id==id and Hub.Flags["Hire_"..id] and not (s.Staff.Hired or {})[id] and (s.Stage or 0)>=(v.Stage or 1) and (s.Level or 0)>=(v.Level or 1) and budget>=shopConfig.StaffWage(v,s.Stage)*2 then return v end
        end
    end
    return nil
end
ctl.StaffPlan=staffPlan
local function staffTick(s:any):boolean
    if not cfg.AutoHire or os.clock()<staffNext then return false end
    local v=staffPlan(s);if not v then return false end
    staffNext=os.clock()+12;report("จ้างพนักงาน: "..v.Name)
    if action("hire",v.Id) then ctl.HireCount+=1;UI:Notify({Title="จ้างสำเร็จ",Text=v.Name.." • "..v.Role,Duration=4}) end
    return true
end
local function shovelPlan(s:any):(string?,string?,string)
    if not s or not s.Dig then return nil,nil,"รอข้อมูลพลั่ว" end
    local d=s.Dig;local owned=d.Own or {};local best:any=nil
    for _,v in ipairs(digConfig.Shovels) do if owned[v.Key] and (not best or v.Index>best.Index) then best=v end end
    if cfg.AutoShovelBuy then for i=#digConfig.Shovels,1,-1 do local v=digConfig.Shovels[i];if not v.Robux and v.Price>0 and not owned[v.Key] and (not best or v.Index>best.Index) and (s.Cash or 0)-v.Price>=reserveFor(s) then return "digBuy",v.Key,"ซื้อ "..v.Name end end end
    if cfg.AutoShovelEquip and best and d.Equip~=best.Key then return "digEquip",best.Key,"สวม "..best.Name end
    local equipped=d.Equip and digConfig.ByKey[d.Equip]
    if cfg.AutoShovelRepair and equipped and equipped.Repair>0 and (d.Dur or {})[equipped.Key]==0 and (s.Cash or 0)-equipped.Repair>=reserveFor(s) then return "digRepair",equipped.Key,"ซ่อม "..equipped.Name end
    return nil,nil,equipped and equipped.Name or "ยังไม่ได้ใส่พลั่ว"
end
ctl.ShovelPlan=shovelPlan
local function shovelTick(s:any):boolean
    if not cfg.AutoDig or os.clock()<shovelNext then return false end
    local verb,id,desc=shovelPlan(s);ctl.ShovelStatus=desc
    if not verb or not id then return false end
    shovelNext=os.clock()+12
    local uncle=workspace:FindFirstChild("DigUncle");local pr=uncle and uncle:FindFirstChild("UnclePrompt",true)
    if not pr or not pr:IsA("ProximityPrompt") then report("ไม่พบร้านพลั่ว");return false end
    local pt=promptPoint(pr)
    if not pt or not walkExtra(pt,pr.MaxActivationDistance,true) then report("เข้าร้านพลั่วไม่ได้");return true end
    report(desc)
    if action(verb,id) then shovelNext=os.clock()+5;UI:Notify({Title="พลั่ว",Text=desc.." สำเร็จ",Duration=4}) end
    return true
end
local function diggingGui():Instance?
    local g=P.PlayerGui:FindFirstChild("DigGui");return g and g:FindFirstChild("DigPanel",true)
end
local digClicked:{[Instance]:number}={}
local digRewardUntil=0
local function activateDigButton(button:GuiButton)
    if not cfg.AutoDig or not extraActive() or not button.Visible then return end
    if os.clock()-(digClicked[button] or -100)<.7 then return end
    digClicked[button]=os.clock()
    local signals:any={button.Activated,button.MouseButton1Click}
    for _,signal in ipairs(signals) do
        local found=false
        local listeners:any=(getconnections::any)(signal)
        for _,conn in ipairs(listeners) do
            if conn.Function then found=true;pcall(conn.Function) end
        end
        if found then return end
    end
end
local function digResultStep()
    if not cfg.AutoDig or not extraActive() then return end
    local g=P.PlayerGui:FindFirstChild("DigGui")
    local chest=g and g:FindFirstChild("DigChest",true)
    local reveal=g and g:FindFirstChild("DigReveal",true)
    if chest then
        digRewardUntil=os.clock()+35
        if chest:IsA("GuiButton") then
            for _,v in ipairs(chest:GetDescendants()) do
                if v:IsA("TextLabel") and v.Text=="แตะที่ไหนก็ได้เพื่อเปิด!" then activateDigButton(chest);break end
            end
        end
    end
    if reveal then
        digRewardUntil=os.clock()+35
        if reveal:IsA("GuiButton") then activateDigButton(reveal) end
    end
    if os.clock()<digRewardUntil then
        for _,name in ipairs({"CaseOpen","ShopCaseOpen"}) do
            local case=P.PlayerGui:FindFirstChild(name)
            if case then
                for _,v in ipairs(case:GetDescendants()) do
                    if v:IsA("TextButton") and v.Text=="เยี่ยม!" then activateDigButton(v);break end
                    if v:IsA("TextLabel") and v.Text=="เยี่ยม!" and v.Parent and v.Parent:IsA("GuiButton") then activateDigButton(v.Parent);break end
                end
            end
        end
    end
    for v in pairs(digClicked) do if not v.Parent then digClicked[v]=nil end end
end
local function resultGui():boolean
    local g=P.PlayerGui:FindFirstChild("DigGui")
    return (g~=nil and (g:FindFirstChild("DigChest",true)~=nil or g:FindFirstChild("DigReveal",true)~=nil)) or P.PlayerGui:FindFirstChild("CaseOpen")~=nil
end
-- DIG: choose a real reachable prompt and count only confirmed state updates.
local function digState(s:any):(number?,number?,string?)
    local d=s and s.Dig
    if not d or type(d.Equip)~="string" then return nil,nil,nil end
    return tonumber(d.Stats and d.Stats.Digs),tonumber(d.Dur and d.Dur[d.Equip]),d.Equip
end
local function digReady(s:any):boolean
    local n,dur,equip=digState(s)
    return n~=nil and equip~=nil and dur~=nil and (dur==-1 or dur>0)
end
local function digDelta(before:number?,after:number?):number
    if before==nil or after==nil or after<=before then return 0 end
    return after-before
end
local function selectDig()
    local folder=workspace:FindFirstChild("DigMounds")
    local ch=P.Character
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    local counts={total=0,eligible=0,rejectedGround=0,cooldown=0}
    if not folder or not ch or not rt or not rt:IsA("BasePart") then return nil,nil,nil,counts end
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={ch,folder}
    ray.RespectCanCollide=true
    local target:ProximityPrompt?=nil
    local targetPt:Vector3?=nil
    local targetMound:Instance?=nil
    local best=math.huge
    for _,m in ipairs(folder:GetChildren()) do
        local pr=m:FindFirstChild("DigPrompt",true)
        if pr and pr:IsA("ProximityPrompt") and pr.Enabled then
            counts.total+=1
            local pt=promptPoint(pr)
            local hit=pt and workspace:Raycast(pt+Vector3.yAxis*40,-Vector3.yAxis*100,ray)
            if not pt or not hit or pt.Y-hit.Position.Y < -2 or pt.Y-hit.Position.Y > 8 then
                counts.rejectedGround+=1
            elseif (digCooldown[m] or 0)>os.clock() then
                counts.cooldown+=1
            else
                counts.eligible+=1
                local d=(pt-rt.Position).Magnitude
                if d<best then target=pr;targetPt=pt;targetMound=m;best=d end
            end
        end
    end
    return target,targetPt,targetMound,counts
end
ctl.DigQA=function(testWalk:boolean?)
    local pr,pt,m,counts=selectDig()
    local walkOK:boolean?=nil
    if testWalk and pr and pt and not cfg.AutoDig and not active() then
        walkOK=walkNearImpl(pt,pr.MaxActivationDistance,function() return STATE.alive() and not cfg.AutoDig and not active() end,true)
    end
    local n,dur,equip=digState(data)
    return {version="DIG-QA-2",counts=counts,target=m and m:GetAttribute("Id"),hold=pr and pr.HoldDuration,range=pr and pr.MaxActivationDistance,walkOK=walkOK,
        ready=digReady(data),digs=n,durability=dur,equip=equip,autoEnabled=cfg.AutoDig,
        tests={confirmed=digDelta(76,77)==1,unchanged=digDelta(76,76)==0,missing=digDelta(76,nil)==0,
        exhausted=not digReady({Dig={Equip="stone",Dur={stone=0},Stats={Digs=76}}}),
        unlimited=digReady({Dig={Equip="wood",Dur={wood=-1},Stats={Digs=76}}})}}
end
local useKeyboardNext=false
ctl.DigAdvance={Attempts=0,Reached=0,Overlap=0}
local function digAdvance(previousMound:Instance)
    if not cfg.AutoDig or not extraActive() or not digReady(data) then return end
    if shovelPlan(data) then return end
    local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if not h or h.WalkSpeed<=0 or diggingGui() then return end
    if previousMound.Parent then digCooldown[previousMound]=os.clock()+10 end
    local pr,pt,m=selectDig()
    if not pr or not pt or not m then return end
    ctl.DigAdvance.Attempts+=1
    if resultGui() then ctl.DigAdvance.Overlap+=1 end
    ctl.DigStatus="เดินไปกองดินถัดไป";report(ctl.DigStatus)
    if walkExtra(pt,pr.MaxActivationDistance,true) then
        ctl.DigAdvance.Reached+=1
    elseif cfg.AutoDig and extraActive() and m.Parent then
        digCooldown[m]=os.clock()+8
    end
end
local function digTick(s:any):boolean
    if not cfg.AutoDig or os.clock()<digNext then return false end
    if resultGui() then ctl.DigStatus="รอเปิดกล่อง / ผลขุดอัตโนมัติ";return true end
    if not digReady(data or s) then ctl.DigStatus="รอข้อมูล / พลั่วหมด";digNext=os.clock()+5;return false end
    for old in pairs(digCooldown) do if old.Parent==nil then digCooldown[old]=nil end end
    local pr,pt,m=selectDig()
    if not pr or not pt or not m then ctl.DigStatus="รอกองดินที่เข้าถึงได้";digNext=os.clock()+3;return false end
    ctl.DigStatus="เดินไปกองดิน";report(ctl.DigStatus)
    if not walkExtra(pt,pr.MaxActivationDistance,true) then
        digCooldown[m]=os.clock()+8;digNext=os.clock()+1;ctl.DigStatus="เดินไม่ถึงกองดิน";return true
    end
    local ch=P.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local current=promptPoint(pr)
    if not root or not root:IsA("BasePart") or not current or not pr.Parent or not pr.Enabled or not cfg.AutoDig or not extraActive() or not digReady(data) then return true end
    if (root.Position-current).Magnitude>pr.MaxActivationDistance-.2 then
        digCooldown[m]=os.clock()+3;digNext=os.clock()+1;ctl.DigStatus="อยู่นอกระยะขุด";return true
    end
    local before=digState(data)
    if before==nil then return true end
    ctl.DigAttempts+=1;ctl.DigStatus="กำลังขุด";report(ctl.DigStatus)
    local started=false
    local triggered=false
    local id=m:GetAttribute("Id")
    local promptConn=pr.Triggered:Connect(function() triggered=true end)
    local focus=false
    pcall(function() focus=isrbxactive() end)
    if useKeyboardNext and focus then
        digKeyHeld=pcall(function() keypress(0x45) end)
    end
    if not digKeyHeld then
        activeDigPrompt=pr
        pcall(function() pr:InputHoldBegin() end)
    end
    local holdEnd=os.clock()+math.max(.2,pr.HoldDuration)+.35
    repeat
        if ch and ch:GetAttribute("Digging")==id then started=true end
        if not cfg.AutoDig or not extraActive() or P.Character~=ch then break end
        task.wait(.08)
    until os.clock()>=holdEnd or not pr.Parent
    stopDigInput()
    promptConn:Disconnect()
    local deadline=os.clock()+15
    local success=false
    repeat
        local after=digState(data)
        local delta=digDelta(before,after)
        if delta>0 then
            ctl.DigSuccess+=delta;success=true;ctl.DigStatus="ขุดสำเร็จ";report(ctl.DigStatus);break
        end
        if ch and ch:GetAttribute("Digging")==id then started=true end
        if not STATE.alive() or not cfg.AutoDig or not extraActive() then break end
        task.wait(.15)
    until os.clock()>=deadline
    if success then
        digFails=0;useKeyboardNext=false
        digAdvance(m)
    else
        digFails+=1
        useKeyboardNext=not started and not triggered
        ctl.DigStatus=(started or triggered) and "ยังไม่พบผลจากเกม" or "ปุ่มขุดไม่เริ่มทำงาน"
        report(ctl.DigStatus)
        if m.Parent then digCooldown[m]=os.clock()+5 end
    end
    digNext=os.clock()+(success and 0 or (digFails>=2 and 8 or 2))
    if resultGui() then ctl.DigStatus="รอเกมเปิดกล่องและปิดผลขุด" end
    return true
end
local Market = loadModule(RS:WaitForChild("ShopMarket"))
local showroomNext=0
local function showroomWorth(s:any,v:any):number?
    if not v or not v.Model or not lab.Models[v.Model] then return nil end
    local ok,price=pcall(Market.price,s.Market,v.Model)
    if not ok or type(price)~="number" then price=lab.Models[v.Model].Price end
    if type(price)~="number" then return nil end
    return math.floor(price*shopConfig.CondMult(v.Condition or 60)/10+.5)*10
end
local function showroomPlan(s:any):any
    local sr=s and s.Showroom
    if not sr or not sr.Unlocked then return {status="ตู้โชว์ยังไม่ปลดล็อก"} end
    if type(sr.Groups)~="table" or type(sr.Items)~="table" or type(s.Safe)~="table" then return {status="รอข้อมูลตู้โชว์"} end
    local best:any=nil
    local safeCount=0
    for _,v in pairs(s.Safe) do
        safeCount+=1
        if v.Genuine==true and not v.Raw and not v.Lock and type(v.Id)=="string" then
            local price=showroomWorth(s,v)
            if price and price>0 and (not best or price>best.price or (price==best.price and v.Id<best.id)) then best={id=v.Id,price=price,model=v.Model} end
        end
    end
    if not best then return {status="รอพระแท้ที่ผ่านเครื่องตรวจในเซฟ"} end
    local occupied={}
    local lowest:any=nil
    for _,v in pairs(sr.Items) do
        if type(v.Slot)=="number" then
            occupied[v.Slot]=true
            if sr.Groups[v.Slot]=="main" and not v.Lock then
                local price=showroomWorth(s,v)
                if price and (not lowest or price<lowest.price or (price==lowest.price and v.Slot<lowest.slot)) then lowest={slot=v.Slot,price=price,id=v.Id} end
            end
        end
    end
    local free=0
    for i=1,sr.Slots or 0 do if sr.Groups[i]=="main" and not occupied[i] then free+=1 end end
    if free>0 then return {verb="showPut",arg={Ids={best.id},Group="main"},price=best.price,status="นำพระ ฿"..best.price.." เข้าตู้",id=best.id} end
    if lowest and best.price>lowest.price and safeCount<(s.SafeCap or 0) then
        return {verb="showTake",arg=lowest.slot,status="สลับ ฿"..lowest.price.." เป็น ฿"..best.price,price=best.price,oldPrice=lowest.price,id=lowest.id}
    end
    return {status="ตู้หลักจัดพระราคาสูงสุดแล้ว หรือเซฟเต็ม"}
end
ctl.ShowroomPlan=showroomPlan
ctl.ShowroomStatus="ปิดระบบจัดตู้โชว์"
local function showroomTick(s:any):boolean
    if not active() or not cfg.AutoShowroom or os.clock()<showroomNext then return false end
    local plan=showroomPlan(s)
    ctl.ShowroomStatus=plan.status
    if not plan.verb then showroomNext=os.clock()+5;return false end
    showroomNext=os.clock()+5
    report(plan.status)
    if action(plan.verb,plan.arg) then
        showroomNext=os.clock()+2
        ctl.ShowroomStatus="ส่งคำสั่งสำเร็จ • ตรวจข้อมูลใหม่"
    else
        showroomNext=os.clock()+10
        ctl.ShowroomStatus="เกมไม่อนุญาต • รอลองใหม่"
    end
    return true
end

local function extraTick(s:any):boolean
    if not extraActive() or not s or (s.Tutorial and s.Tutorial.Active) then return false end
    if resultGui() and cfg.AutoDig then ctl.DigStatus="รอเกมเปิดกล่องอัตโนมัติ";return true end
    if diggingGui() and cfg.AutoDig then report("รอจบมินิเกมขุด");return true end
    if os.clock()<extraNext then return false end
    if staffTick(s) then extraNext=os.clock()+2;return true end
    if shovelTick(s) then extraNext=os.clock()+2;return true end
    return digTick(s)
end
local haggleSeen={}
local haggleCustomer=nil
ctl.HaggleStatus="ปิดระบบต่อราคา"
local buyTierOrder:{[string]:number}={common=1,good=2,rare=3,vrare=4,legend=5,ancient=6}
local function buyTierAllowed(item:any):boolean
    local model=item and lab.Models[item.Model]
    local rank=model and buyTierOrder[model.Tier]
    local selected=buyTierOrder[cfg.BuyTier]
    if not rank or not selected then return false end
    if cfg.BuyTierMode=="exact" then return rank==selected end
    return cfg.BuyTierMode=="minimum" and rank>=selected
end
ctl.BuyTierAllowed=buyTierAllowed
local COMMISSION=tonumber(shopConfig.Commission) or 0.1
local function itemWorth(s:any,item:any):(number?,number?)
    local cond=tonumber(item and item.Condition) or tonumber(item and item.Spec and item.Spec.Condition)
    local model=item and item.Model
    if not model or not lab.Models[model] then return nil,cond end
    local ok,price=pcall(Market.price,s.Market,model)
    if not ok or type(price)~="number" then price=lab.Models[model].Price end
    if type(price)~="number" then return nil,cond end
    return price*shopConfig.CondMult(cond or 60),cond
end
local function profitAllowed(s:any,item:any,price:number?):boolean
    if not cfg.UseProfitFilter then return true end
    if not price then return false end
    local worth,cond=itemWorth(s,item)
    if not worth then return false end
    if cond and cond<cfg.MinCond then return false end
    if worth<cfg.MinValue then return false end
    return worth*(1-COMMISSION)-price>=cfg.MinProfit
end
ctl.ProfitAllowed=profitAllowed
local function buyAllowed(s:any,verdict:boolean?,price:number?,item:any):boolean
    local p=budgetPlan(s)
    return p.ready and cfg.Buy and verdict==true and buyTierAllowed(item) and profitAllowed(s,item,price) and price~=nil and price>=p.min and price<=p.max and (s.Cash or 0)-price>=p.reserve
end
local function hagglePlan(s:any,c:any,v:any,i:number,verdict:boolean?,attempted:boolean):number?
    if not cfg.AutoHaggle or attempted or not cfg.Buy or verdict~=true or not s.Cases or not s.Cases.Unlocked then return nil end
    if c.Intent=="cert" or c.Intent=="pickup" or (v.Stage~="post" and (v.Stage~="offer" or c.Intent~="sell")) then return nil end
    if type(c.Patience)=="number" and c.Patience<=1 then return nil end
    local price=tonumber(if v.Stage=="post" then v.PostAsk else v.Ask)
    local pct=tonumber(cfg.HagglePct)
    if not price or (pct~=5 and pct~=10 and pct~=20) then return nil end
    local allowed=false
    for _,n in ipairs(s.Cases.Haggle or {5,10,20}) do if n==pct then allowed=true end end
    if not allowed then return nil end
    local proposed=math.floor(price*(1-pct/100)/10+.5)*10
    if proposed>=price or not buyAllowed(s,verdict,proposed,v) then return nil end
    return pct
end
ctl.HagglePlan=hagglePlan

local vipRetry=0
local function vipWaiting(s:any):boolean
    if not s or not s.Cases or s.Cases.Accepting==false then return false end
    for _,v in pairs(s.Cases.Lounge or {}) do
        if (v.Kind=="vip" or v.Kind=="escalated") and (v.Left or 0)>0 then return true end
    end
    return false
end
local function leaveSeat()
    local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if h and (h.SeatPart or h.Sit) then h.Sit=false;h.Jump=true;task.wait(.4) end
end
local function admitVIP()
    if os.clock()<vipRetry then return end
    vipRetry=os.clock()+12
    report("รับลูกค้า VIP / ลูกค้าส่งต่อ")
    sit()
    local t=os.clock()
    repeat
        if data and data.Customer and data.Customer.Id then break end
        task.wait(.15)
    until not active() or os.clock()-t>8
    if data and data.Customer then report("รับลูกค้าแล้ว • นั่งตรวจพระ") end
end
local trayRetry=0
ctl.Tray={Attempts=0,Success=0,Failures=0,Status="รอถาด"}
local function takePending(s:any):boolean
    if os.clock()<trayRetry then return false end
    if not tray or not tray.Parent then ctl.Tray.Status="รอถาดโหลด";trayRetry=os.clock()+4;return false end
    local before=#(s.Pending or {})
    local carryBefore=#(s.Carry and s.Carry.Items or {})
    ctl.Tray.Attempts+=1
    report("รับถาดพระ")
    local held=prompt(tray,"TakePrompt")
    local untilAt=os.clock()+2
    repeat
        local now=data
        if now and (#(now.Pending or {})<before or #(now.Carry and now.Carry.Items or {})>carryBefore) then
            ctl.Tray.Success+=1;ctl.Tray.Status="รับถาดสำเร็จ";trayRetry=0;return true
        end
        if not held or not active() then break end
        task.wait(.15)
    until os.clock()>=untilAt
    ctl.Tray.Failures+=1;trayRetry=os.clock()+5
    ctl.Tray.Status=held and "ยังไม่ได้รับถาด • รอลองใหม่" or "ยังเข้าถึงถาดไม่ได้ • รอลองใหม่"
    report(ctl.Tray.Status)
    return true
end
local function staffReady(s:any,id:string):boolean
    if not cfg.SmartStaff then return false end
    local staff=s and s.Staff
    if not staff or not (staff.Hired or {})[id] then return false end
    if (tonumber(staff.Owed) or 0)>0 then return false end
    if id=="clerk" then return s.Clerk~=nil and s.Clerk.Active==true end
    local status=(staff.Status or {})[id]
    if type(status)~="string" or status=="" then return false end
    local lower=string.lower(status)
    for _,word in ipairs({"หยุด","พัก","ไม่ทำงาน","ไม่พอ","ค้างจ่าย","ลาออก","เลิกงาน","ปิดร้าน","ไม่ได้จ้าง","paused","inactive","unpaid","disabled","off duty"}) do
        if string.find(lower,word,1,true) then return false end
    end
    return true
end
local function staffOwnsPending(s:any):boolean
    return staffReady(s,"runner") and s.Staff.RunnerRaw==true
end
local function staffOwnsScan(s:any,v:any):boolean
    if not v or not v.Done then return false end
    if v.Kind=="cert" then return staffReady(s,"front") end
    if v.Kind=="buy" then return staffReady(s,"seller") end
    return false
end
ctl.StaffDelegation=function(s:any)
    return {Runner=staffOwnsPending(s),Front=staffReady(s,"front"),Seller=staffReady(s,"seller"),Clerk=staffReady(s,"clerk"),Host=staffReady(s,"host")}
end
ctl.StaffOwnsScan=staffOwnsScan
local function needsOwner(s:any):boolean
    -- A staffed counter is distinct from the owner queue; escalated cases use vipWaiting.
    return not (s and s.Staff and (s.Staff.Hired or {}).clerk and s.Clerk and s.Clerk.Active==true)
end
ctl.NeedsOwner=needsOwner
ctl.SeatedOwnerMode=true
ctl.SeatStatus=function() local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid");return {Seated=h~=nil and seat~=nil and h.SeatPart==seat,HasSeat=seat~=nil} end
local function tick()
    local s = data
    if not s then report("Waiting for state"); return end
    if s.Tutorial and s.Tutorial.Active then
        report("Tutorial "..tostring(s.Tutorial.Step).."/"..tostring(s.Tutorial.Total)..": "..tostring(s.Tutorial.Text))
        return
    end
    if not s.Open then
        report("ร้านปิด")
        if cfg.Open then action("setOpen",true) end
        return
    end
    if cfg.Customer and not s.Customer and vipWaiting(s) and os.clock()>=vipRetry then
        admitVIP()
        return
    end
    if cfg.Customer and s.Customer then
        -- Customer is the owner queue, distinct from Clerk.
        if not sit() then report("รอนั่งส่องพระ");return end
        if not data or not data.Customer or data.Customer.Id~=s.Customer.Id then return end
        s=data
        local c=s.Customer
        if haggleCustomer~=c.Id then haggleCustomer=c.Id;table.clear(haggleSeen) end
        for i,v in ipairs(c.Items or {}) do
            if v.Stage == "offer" or v.Stage == "return" or v.Stage == "post" then
                local intent = c.Intent
                local verdict: boolean?, reason: string = nil,"ปิดระบบแยกพระ"
                if cfg.Eye then verdict,reason = classify(v) end
                local word = if verdict==nil then "ไม่แน่ใจ" elseif verdict then "แท้" else "เก๊"
                ctl.LastVerdict = word
                ctl.LastReason = reason
                if verdict==nil then ctl.Unknown+=1 elseif verdict then ctl.Real+=1 else ctl.Fake+=1 end
                local model = lab.Models[v.Model]
                local know = (s.Know or {})[v.Model] or 0
                local bookNeed = model and shopConfig.BookNeed(model) or math.huge
                local canSelf = cfg.Self and verdict~=nil and know>=bookNeed and ctl.SelfWrong==0
                local verb = nil
                local ask = if v.Stage=="post" then v.PostAsk else v.Ask
                local price = tonumber(ask)
                local affordable = buyAllowed(s,verdict,price,v)
                local haggleKey=tostring(v.Id or i)
                local discount=hagglePlan(s,c,v,i,verdict,haggleSeen[haggleKey]==true)
                if v.Stage == "return" then
                    if not cfg.Cert then report("รอเปิดระบบคืนใบเซอร์"); return end
                    verb="handBack"
                elseif v.Stage == "offer" and intent ~= "sell" then
                    if canSelf then verb="self" elseif cfg.Scan then verb="machine" else report("รอเปิดระบบเครื่องตรวจ"); return end
                elseif discount then verb="haggle"
                elseif affordable then verb=if v.Stage=="post" then "buyPost" else "buy"
                else verb="pass" end
                print("[Moy Eye]",v.Model,word,reason,"book",know,bookNeed,"->",verb)
                report("Inspect "..tostring(v.Model).." | "..word.." -> "..verb)
                Look:FireServer(i)
                local t = os.clock()
                if not waitFor(cfg.FastLook and 3.1 or 3.25) then return end
                local now = data and data.Customer
                if not now or now.Id~=c.Id or not now.Items[i] or now.Items[i].Stage~=v.Stage then return end
                local args: any = {i=i,dt=os.clock()-t}
                local currentItem=now.Items[i]
                if verb=="haggle" then
                    local pct=hagglePlan(data,now,currentItem,i,verdict,haggleSeen[haggleKey]==true)
                    if not pct then return end
                    haggleSeen[haggleKey]=true
                    args={i=i,pct=pct}
                    ctl.HaggleStatus="เสนอส่วนลด "..pct.."%"
                    local success=action("haggle",args)
                    ctl.HaggleStatus=success and "ส่งข้อเสนอแล้ว • ตรวจราคาล่าสุด" or "ข้อเสนอไม่สำเร็จ • ไม่ต่อซ้ำ"
                    return
                elseif verb=="buy" or verb=="buyPost" then
                    local currentPrice=tonumber(if currentItem.Stage=="post" then currentItem.PostAsk else currentItem.Ask)
                    if not buyAllowed(data,verdict,currentPrice,currentItem) then return end
                end
                if verb=="self" then args.v=verdict end
                local ok = action(verb,args)
                if not ok and verb=="self" and cfg.Scan and active() then
                    local latest = data and data.Customer
                    if latest and latest.Id==c.Id and latest.Items[i] and latest.Items[i].Stage=="offer" then
                        action("machine",{i=i,dt=os.clock()-t})
                    end
                end
                return
            end
        end
        local done=true
        for _,v in pairs(c.Items or {}) do if v.Stage~="done" then done=false;break end end
        if done then report("Customer finished");action("dismiss");return end
    end
    local carry = s.Carry and s.Carry.Items or {}
    local raw = idsWhere(carry,function(v) return not v.Done end)
    local ready = idsWhere(s.Scans,function(v) return v.Done and not staffOwnsScan(s,v) end)
    local cert = idsWhere(carry,function(v) return v.Done and v.Kind=="cert" end)
    local sell = idsWhere(carry,function(v)
        return cfg.Sell and v.Done and v.Kind=="buy" and v.Genuine==true and not v.Lock and not rare(v)
    end)
    local store = idsWhere(carry,function(v)
        return v.Done and v.Kind=="buy" and (v.Genuine~=true or not cfg.Sell or rare(v)) and not v.Lock
    end)
    if shelf and cfg.Cert and #cert > 0 then report("Return shelf"); atStation(shelf,"toShelf",cert); return end
    if live and #sell > 0 then report("List live"); atStation(live,"listLive",sell); return end
    if safe and cfg.Store and #store > 0 and #(s.Safe or {}) < (s.SafeCap or 20) then report("Store scanned items"); atStation(safe,"toSafe",store); return end
    if scanner and cfg.Scan and #raw > 0 and #(s.Scans or {}) < (s.Slots or 1) then report("Load scanner"); atStation(scanner,"loadScanner",raw); return end
    if scanner and cfg.Scan and #ready > 0 and #carry < (s.CarryMax or 6) then report("Collect scanner"); atStation(scanner,"collectScanner",ready); return end
    if cfg.Scan and not staffOwnsPending(s) and #(s.Pending or {}) > 0 and #carry < (s.CarryMax or 6) then if takePending(s) then return end end
    if #carry >= (s.CarryMax or 6) then report("Carry full; pause for manual review"); return end
    if showroomTick(data or s) then return end
    if cfg.Customer then
        if not sit() then report("รอเข้าถึงเก้าอี้ส่องพระ");return end
        if vipWaiting(s) then report("นั่งรอลูกค้า VIP")
        elseif s.Customer then report("นั่งรอลูกค้า / ผลตรวจ")
        elseif #(s.Scans or {})>0 then report("นั่งรอผลเครื่องตรวจ "..tostring(#s.Scans).." องค์")
        elseif #carry>0 then report("นั่งรอช่องว่างสำหรับพระที่ถือ")
        else report("นั่งรอส่องพระ • พนักงานทำงานของตนเอง") end
    else report("หยุดรับลูกค้า") end
end
-- Single worker. Watchdog observes it without duplicating in-flight requests.
local watchdog:any={Checks=0,Restarts=0,Recoveries=0,LastBeat=os.clock(),BusySince=0,Status="พร้อม",Stale=false}
ctl.Watchdog=watchdog
local worker:thread?=nil
local recoveryPending=false
local recoveryEpoch=-1
local recoveryMode=""
local lastMode=""
local tutorialNext=0
ctl.TutorialAuto={Attempts=0,Accepted=0,Last=""}
local function tutorialAction(verb:string,arg:any?):boolean
    if not tutorialActive() or not active() then return false end
    ctl.TutorialAuto.Attempts+=1;ctl.TutorialAuto.Last=verb
    local ok=action(verb,arg)
    if ok then ctl.TutorialAuto.Accepted+=1 end
    return ok
end
local function tutorialTick(s:any)
    if not active() or os.clock()<tutorialNext then return end
    tutorialNext=os.clock()+2
    local t=s.Tutorial
    local step=tonumber(t.Step)
    local button=t.Button
    local carry=s.Carry and s.Carry.Items or {}
    local customer=s.Customer
    local item=customer and customer.Items and customer.Items[1]
    if step==1 then
        ctl.TutorialAuto.Last="sit";sit();return
    end
    if step==2 and item and item.Stage~="done" then
        Look:FireServer(1);tutorialAction("tutorialInspect",1);return
    end
    if (step==3 or step==4) and item and item.Stage~="done" then
        if button=="สมุด" then
            Look:FireServer(1);tutorialAction("tutorialBook");return
        end
        local verb=if step==3 and button=="รับเช่า" then "buy" elseif step==4 and button=="ไม่เอา" then "pass" else nil
        if verb then
            local id=customer.Id;Look:FireServer(1);local started=os.clock()
            if not waitFor(3.3) then return end
            local now=data
            if now and now.Tutorial and now.Tutorial.Step==step and now.Tutorial.Button==button and now.Customer and now.Customer.Id==id then
                tutorialAction(verb,{i=1,dt=os.clock()-started})
            end
        end
        return
    end
    if step==5 or step==6 or step==7 then
        if step==6 and s.Staff and not (s.Staff.Hired or {}).host then
            for _,v in ipairs(shopConfig.Staff) do
                if v.Id=="host" and (s.Level or 0)>=(v.Level or 1) and (s.Stage or 0)>=(v.Stage or 1) and (s.Cash or 0)>=shopConfig.StaffWage(v,s.Stage)*2 then
                    tutorialAction("hire","host");return
                end
            end
            ctl.TutorialAuto.Last="waitHost";return
        end
        local raw=idsWhere(carry,function(v)return not v.Done end)
        local ready=idsWhere(s.Scans,function(v)return v.Done end)
        local sell=idsWhere(carry,function(v)return v.Done and v.Kind=="buy" and v.Genuine==true end)
        local cert=idsWhere(carry,function(v)return v.Done and v.Kind=="cert" end)
        if step==7 and shelf and #cert>0 then ctl.TutorialAuto.Last="toShelf";atStation(shelf,"toShelf",cert);return end
        if step==6 and live and #sell>0 then ctl.TutorialAuto.Last="listLive";atStation(live,"listLive",sell);return end
        if scanner and #raw>0 and #(s.Scans or {})<(s.Slots or 1) then ctl.TutorialAuto.Last="loadScanner";atStation(scanner,"loadScanner",raw);return end
        if scanner and #ready>0 then ctl.TutorialAuto.Last="collectScanner";atStation(scanner,"collectScanner",ready);return end
        if tray and #(s.Pending or {})>0 and #carry<(s.CarryMax or 6) then ctl.TutorialAuto.Last="TakePrompt";takePending(s);return end
        if step<7 then return end
        if not sit() then return end
        if not item or item.Stage=="done" then return end
        local verb=if button=="ส่งคืน" and item.Stage=="return" then "handBack" elseif item.Stage=="offer" and customer.Intent~="sell" then "machine" else nil
        if verb then
            Look:FireServer(1);local started=os.clock()
            if not waitFor(3.3) then return end
            local now=data
            if now and now.Tutorial and now.Tutorial.Step==7 and now.Customer and now.Customer.Id==customer.Id then tutorialAction(verb,{i=1,dt=os.clock()-started}) end
        end
    end
end
local function startWorker()
    worker=task.spawn(function()
        local waiting=false
        watchdog.LastBeat=os.clock()
        while STATE.alive() do
            watchdog.LastBeat=os.clock()
            refreshShop()
            ctl.ShopReady=shopReady;ctl.TutorialActive=tutorialActive();ctl.NewPlayerSupport=true
            if not data or tutorialActive() or not shopReady then
                waiting=true
                if not data then report("รอโหลดข้อมูลผู้เล่น")
                elseif tutorialActive() then local t=data.Tutorial;report("บทสอน "..tostring(t.Step).."/"..tostring(t.Total).." | "..tostring(t.Text))
                    if tutorialCanRun() then
                        tutorialRunEpoch=tutorialEpoch
                        tutorialBusy=true
                        local ok,err=pcall(tutorialTick,data)
                        tutorialBusy=false
                        if not ok then ctl.LastError=tostring(err);task.wait(2) end
                    end
                else report("รอร้านและอุปกรณ์โหลด") end
            elseif waiting then
                waiting=false;report(paused and "พักระบบ • F8 เล่นต่อ" or (running and "กำลังทำงาน" or "พร้อมใช้งาน"))
            end
            if readyToPlay() and (active() or upgradeActive() or extraActive()) then
                watchdog.BusySince=os.clock()
                local ok, err = pcall(function()
                    if active() and returnShopStep() then return end
                    if active() and data and cfg.Customer and (data.Customer or vipWaiting(data)) then tick();return end
                    if extraActive() and data and extraTick(data) then return end
                    if upgradeActive() and data and tryUpgrade(data) then return end
                    if active() then tick() end
                end)
                watchdog.BusySince=0
                if not ok then ctl.LastError = tostring(err);stopDigInput();warn("[Moy Auto]",err);task.wait(3) end
            end
            watchdog.LastBeat=os.clock()
            if recoveryPending then
                recoveryPending=false
                if modeEpoch==recoveryEpoch and ((recoveryMode=="DIG" and cfg.AutoDig and not running) or (recoveryMode=="FARM" and running and not cfg.AutoDig)) then
                    ctl.SetPaused(false);watchdog.Recoveries+=1
                end
            end
            task.wait(cfg.FastLook and 0.2 or 0.6)
        end
    end)
end
local function workSignature(s:any): (string,boolean)
    if not s then return "no-state",false end
    local parts={tostring(s.Open),"staff:"..tostring(staffOwnsPending(s))..":"..tostring(staffReady(s,"front"))..":"..tostring(staffReady(s,"seller"))}
    local actionable=not s.Open or vipWaiting(s)
    if cfg.Customer then
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        if not h or h.SeatPart~=seat then actionable=true end
    end
    if s.Customer then
        table.insert(parts,tostring(s.Customer.Id))
        for _,v in pairs(s.Customer.Items or {}) do
            table.insert(parts,tostring(v.Id or v.Model)..":"..tostring(v.Stage))
            if v.Stage=="offer" or v.Stage=="return" or v.Stage=="post" then actionable=true end
        end
    end
    for _,v in pairs(s.Scans or {}) do
        table.insert(parts,"scan:"..tostring(v.Id)..":"..tostring(v.Done))
        if v.Done and not staffOwnsScan(s,v) and cfg.Scan then actionable=true end
    end
    for _,v in pairs(s.Carry and s.Carry.Items or {}) do
        table.insert(parts,"carry:"..tostring(v.Id)..":"..tostring(v.Done))
        actionable=true
    end
    for _,v in pairs(s.Pending or {}) do
        table.insert(parts,"pending:"..tostring(v.Id))
        if cfg.Scan and not staffOwnsPending(s) then actionable=true end
    end
    table.sort(parts)
    return table.concat(parts,"|"),actionable
end
ctl.WatchdogPlan=workSignature
local function digSignature(s:any):(string,boolean,string)
    if not s or not s.Dig then return "no-state",false,"รอข้อมูลขุด" end
    local n,dur,equip=digState(s)
    local verb=shovelPlan(s)
    local reward=resultGui()
    local panel=diggingGui()~=nil
    local signature=table.concat({tostring(n),tostring(dur),tostring(equip),tostring(reward),tostring(panel)}, "|")
    if reward then return signature,true,"รอเปิด / ปิดผลขุด" end
    if panel then return signature,true,"รอผลมินิเกมขุด" end
    if verb then return signature,true,"จัดการพลั่ว" end
    if not digReady(s) then return signature,false,"รอพลั่วพร้อม" end
    local pr=selectDig()
    if not pr then return signature,false,"รอกองดินที่เข้าถึงได้" end
    return signature,true,"ขุดต่อเนื่อง"
end
ctl.DigWatchdogPlan=digSignature
local lastSignature=""
local lastProgress=os.clock()
startWorker()
task.spawn(function()
    local nextHello=0
    while STATE.alive() do
        if not helloPending and not remotePending and os.clock()>=nextHello and (not data or os.clock()-lastStateAt>45) then
            nextHello=os.clock()+8;helloPending=true
            task.spawn(function()
                pcall(function() Act:InvokeServer("hello") end)
                helloPending=false
            end)
        end
        task.wait(1)
    end
end)
task.spawn(function()
    while STATE.alive() do
        task.wait(5)
        if not STATE.alive() then break end
        watchdog.Checks+=1
        local now=os.clock()
        local mode=if cfg.AutoDig then "DIG" elseif running then "FARM" else "OFF"
        watchdog.Mode=mode
        if mode~=lastMode then lastMode=mode;lastSignature="";lastProgress=now end
        if not readyToPlay() then
            lastProgress=now;lastSignature="";watchdog.Stale=false
            watchdog.Status=if tutorialActive() then "รอผ่านบทสอน" else "รอข้อมูล / ร้าน"
            continue
        end
        if mode=="OFF" or (paused and not recoveryPending) then
            lastProgress=now
            watchdog.Status="หยุด / พัก"
            watchdog.Stale=false
            continue
        end
        if worker and coroutine.status(worker)=="dead" and not remotePending then
            watchdog.Restarts+=1
            watchdog.Status="เริ่มลูปใหม่หลังลูปเดิมจบ"
            startWorker()
        elseif watchdog.BusySince>0 and now-watchdog.BusySince>(mode=="DIG" and 50 or 45) then
            watchdog.Stale=true
            if remotePending then
                watchdog.Status="รอเซิร์ฟเวอร์ตอบ • ไม่ส่งคำสั่งซ้ำ"
            elseif not recoveryPending then
                recoveryPending=true
                recoveryMode=mode
                if walkCleanup then walkCleanup() end
                ctl.SetPaused(true)
                recoveryEpoch=modeEpoch
                watchdog.Status="หยุดการเดิน / ขุด • รอลูปเดิมคืนการควบคุม"
            end
        else
            local signature,work,detail
            if mode=="DIG" then signature,work,detail=digSignature(data)
            else signature,work=workSignature(data);detail="มีงาน • ลูปทำงาน"
                if returnPending and seat then
                    local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
                    signature="return:"..tostring(rt and rt:IsA("BasePart") and math.floor((rt.Position-seat.Position).Magnitude/4) or -1)
                    work=true;detail="ตรวจการเดินกลับร้าน"
                end
            end
            if signature~=lastSignature then lastSignature=signature;lastProgress=now end
            watchdog.Stale=work and now-lastProgress>30
            if watchdog.Stale then
                watchdog.Status="มีงานค้าง • ตรวจซ้ำตามลูป"
                if mode=="DIG" and watchdog.BusySince==0 and not remotePending and not resultGui() and not diggingGui() then
                    -- Retry selection, not an unconfirmed server-side action.
                    digNext=0
                    lastProgress=now
                    watchdog.Recoveries+=1
                end
            elseif work then watchdog.Status=detail
            else watchdog.Status=mode=="DIG" and detail or "รอตามปกติ" end
        end
    end
end)
do
local Farm = UI:Tab("FARM")
local Main = Farm:Section("ระบบเล่นอัตโนมัติ")
farmToggle=Main:Toggle({Name="เล่นอัตโนมัติ",Default=running,Callback=setFarm})
newPlayerToggle=Main:Toggle({Name="ช่วยผู้เล่นใหม่อัตโนมัติ",Default=cfg.AutoNewPlayer,Callback=setNewPlayer})
smartStaffToggle=Main:Toggle({Name="แบ่งงานพนักงานอัตโนมัติ",Default=cfg.SmartStaff,Callback=setSmartStaff})
local function flag(section: any, name: string, desc: string, key: string)
    featureToggles[key]=section:Toggle({Name=name,Default=Hub.Flags[key],Callback=function(v: boolean) Hub.Flags[key]=v end})
end
local Trade = UI:Tab("TRADE")
local T = Trade:Section("รับเช่าและปล่อยเช่า")
local buyTierLabels={"Common","Good","Rare","Very Rare","Legend","Ancient"}
local buyTierKeys={Common="common",Good="good",Rare="rare",["Very Rare"]="vrare",Legend="legend",Ancient="ancient"}
local defaultBuyTier="Common"
for label,key in pairs(buyTierKeys) do if key==cfg.BuyTier then defaultBuyTier=label end end
if not buyTierOrder[cfg.BuyTier] then cfg.BuyTier="common" end
if cfg.BuyTierMode~="exact" then cfg.BuyTierMode="minimum" end
T:Dropdown({Name="ระดับพระที่จะรับซื้อ",Options=buyTierLabels,Default=defaultBuyTier,Callback=function(v:string)
    if buyTierKeys[v] then cfg.BuyTier=buyTierKeys[v] end
end})
T:Dropdown({Name="เงื่อนไขระดับรับซื้อ",Options={"ระดับที่เลือกขึ้นไป","เฉพาะระดับที่เลือก"},Default=cfg.BuyTierMode=="exact" and "เฉพาะระดับที่เลือก" or "ระดับที่เลือกขึ้นไป",Callback=function(v:string)
    if v=="เฉพาะระดับที่เลือก" then cfg.BuyTierMode="exact" elseif v=="ระดับที่เลือกขึ้นไป" then cfg.BuyTierMode="minimum" end
end})
T:Toggle({Name="กรองตามกำไร/สภาพ/มูลค่า",Default=cfg.UseProfitFilter,Callback=function(v:boolean) cfg.UseProfitFilter=v end})
T:Slider({Name="สภาพขั้นต่ำ",Min=0,Max=100,Step=1,Default=cfg.MinCond,Suffix="",Callback=function(v:number) cfg.MinCond=v end})
T:Slider({Name="มูลค่าขั้นต่ำ",Min=0,Max=300000,Step=1000,Default=cfg.MinValue,Suffix=" ฿",Callback=function(v:number) cfg.MinValue=v end})
T:Slider({Name="กำไรขั้นต่ำ (หลังคอมมิชชัน)",Min=-100000,Max=300000,Step=1000,Default=cfg.MinProfit,Suffix=" ฿",Callback=function(v:number) cfg.MinProfit=v end})
local function sellFakes()
    local ok,res=pcall(function() return Act:InvokeServer("sellFakes") end)
    print("[MoyXHub] sellFakes ->",ok and tostring(res) or ("error: "..tostring(res)))
    pcall(function() UI:Notify({Title="ขายพระเก๊",Text=ok and tostring(res) or "ไม่สำเร็จ",Duration=4}) end)
end
ctl.SellFakes=sellFakes
if not pcall(function() T:Button({Name="ขายพระเก๊ในเซฟ",Callback=sellFakes}) end) then
    local sellToggle:any=nil
    sellToggle=T:Toggle({Name="ขายพระเก๊ในเซฟ (กดแล้วเด้งกลับ)",Default=false,Callback=function(v:boolean)
        if v then sellFakes();task.defer(function() if sellToggle then sellToggle:Set(false,true) end end) end
    end})
end
local budgetSliders={}
local function manualBudget(key:string,v:number)
    if not cfg.AutoBudget then if key=="Reserve" then starterReserveDefault=false end;cfg[key]=math.clamp(math.floor(v),key=="Reserve" and 0 or 1,5000000) end
end
budgetSliders.MinBuy=T:Slider({Name="ราคาซื้อขั้นต่ำ",Min=1,Max=5000000,Step=1,Default=cfg.MinBuy,Suffix=" ฿",Callback=function(v:number) manualBudget("MinBuy",v) end})
budgetSliders.MaxBuy=T:Slider({Name="ราคาซื้อสูงสุด",Min=1,Max=5000000,Step=1,Default=cfg.MaxBuy,Suffix=" ฿",Callback=function(v:number) manualBudget("MaxBuy",v) end})
budgetSliders.Reserve=T:Slider({Name="เงินสำรองขั้นต่ำ",Min=0,Max=5000000,Step=1,Default=cfg.Reserve,Suffix=" ฿",Callback=function(v:number) manualBudget("Reserve",v) end})
local function syncBudget()
    local p=budgetPlan(data)
    if not p.ready then return end
    local vals={MinBuy=p.min,MaxBuy=math.max(1,p.max),Reserve=p.reserve}
    for k,v in pairs(vals) do local slider=budgetSliders[k];if slider:Get()~=v then slider:Set(v,true) end end
end
ctl.BudgetSliders=budgetSliders
T:Dropdown({Name="รูปแบบงบซื้อ",Options={"กำหนดเอง","คำนวณตามยอดเงิน"},Default=cfg.AutoBudget and "คำนวณตามยอดเงิน" or "กำหนดเอง",Callback=function(v:string) cfg.AutoBudget=v=="คำนวณตามยอดเงิน";syncBudget() end})
task.spawn(function()
    while STATE.alive() do
        if cfg.AutoBudget then pcall(syncBudget) end
        task.wait(.5)
    end
end)
local Upgrade = UI:Tab("UPGRADE")
local U = Upgrade:Section("อัปเกรดอัตโนมัติ")
flag(U,"ขยายร้านอัตโนมัติ","ตรวจเงิน เลเวล และเงื่อนไขตู้โชว์","AutoExpand")
gearToggle=U:Toggle({Name="อัปเกรดอุปกรณ์อัตโนมัติ",Default=cfg.AutoGear,Callback=setGear})
U:Dropdown({Name="ลำดับความสำคัญ",Options={"ขยายร้านก่อน","อุปกรณ์ก่อน"},Default=cfg.UpgradePriority,Callback=function(v: string) cfg.UpgradePriority=v end})
local Dig=UI:Tab("DIG")
local D=Dig:Section("ขุดพระและเปิดกล่อง")
digToggle=D:Toggle({Name="ขุดพระอัตโนมัติ",Default=cfg.AutoDig,Callback=setDig})
task.spawn(function()
    while STATE.alive() do
        local ok,err=pcall(digResultStep)
        if not ok then ctl.LastError=tostring(err) end
        task.wait(.25)
    end
end)
local Staff=UI:Tab("STAFF")
local ST=Staff:Section("ระบบจ้างพนักงาน")
flag(ST,"จ้างพนักงานอัตโนมัติ","ตรวจเลเวลและเงินสำรองก่อนจ้าง","AutoHire")
local SJ=Staff:Section("เลือกพนักงาน")
flag(SJ,"น้องแพร • คนไลฟ์","ดูแลการไลฟ์ขายพระ","Hire_host")
flag(SJ,"น้องต้น • คนยกถาด","ปลดล็อกร้านระดับ 2","Hire_runner")
flag(SJ,"เจ๊แต๋ว • ผู้ช่วยไลฟ์","ปลดล็อกร้านระดับ 2","Hire_seller")
flag(SJ,"น้องมิว • เด็กหน้าร้าน","ปลดล็อกร้านระดับ 3","Hire_front")
flag(SJ,"น้องเมย์ • ลูกน้องหน้าร้าน","ปลดล็อกร้านระดับ 3","Hire_clerk")
end
-- ESP: attach client-only highlights and labels to actual customer tray models.
;(function()
    local E=UI:Tab("ESP"):Section("Amulet ESP")
    local enabled=false
    local rareOnly=false
    local labels=true
    local folder=Instance.new("Folder")
    folder.Name="MoyAmuletESP3D"
    folder.Parent=workspace
    local active:any={}
    local rows:any={}
    local rank={common=1,good=2,rare=3,vrare=4,legend=5,ancient=6}
    local rarity:any=loadModule(RS:WaitForChild("ShopRarity"))
    local dark=Color3.fromRGB(18,18,24)
    local stopped=false
    local function remove(i:any)
        local x=active[i]
        if not x then return end
        x.highlight:Destroy()
        x.billboard:Destroy()
        active[i]=nil
    end
    local function clear()
        for i in pairs(active) do remove(i) end
        rows={}
    end
    local function describe(item:any,i:number):any
        if type(item)~="table" or item.Stage=="done" then return nil end
        local model=lab.Models[item.Model]
        if not model or (rareOnly and (rank[model.Tier] or 0)<3) then return nil end
        local verdict:any=item.Genuine
        local why="ข้อมูลจากเกม"
        if type(verdict)~="boolean" then
            verdict=nil
            if item.Spec and type(item.Spec.Features)=="table" then
                local ok,result,detail=pcall(classify,item)
                if ok then verdict=result;why=tostring(detail) else why="ข้อมูลพิมพ์ไม่ครบ" end
            else why="ยังไม่มีข้อมูลยืนยัน" end
        end
        local price=tonumber(item.PostAsk or item.Ask)
        local priceText=if price then ("฿%.0f"):format(price) elseif tonumber(model.Price) then ("อ้างอิง ฿%.0f"):format(model.Price) else "ไม่ทราบราคา"
        return {index=i,model=item.Model,name=model.Name,tier=model.TierName or model.Tier,tierKey=model.Tier,verdict=verdict,why=why,price=priceText}
    end
    local function create(i:number,body:BasePart):any
        local h=Instance.new("Highlight")
        h.Name="AmuletHighlight_"..i
        h.Adornee=body
        h.FillTransparency=.32
        h.OutlineTransparency=.04
        h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent=folder
        local b=Instance.new("BillboardGui")
        b.Name="AmuletLabel_"..i
        b.Adornee=body
        b.Size=UDim2.fromOffset(106,44)
        b.StudsOffset=Vector3.new(0,.74,0)
        b.AlwaysOnTop=true
        b.LightInfluence=0
        b.MaxDistance=24
        b.Parent=folder
        local frame=Instance.new("Frame")
        frame.Size=UDim2.fromScale(1,1)
        frame.BackgroundColor3=Color3.fromRGB(14,34,22)
        frame.BackgroundTransparency=.08
        frame.BorderSizePixel=0
        frame.Parent=b
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,6);corner.Parent=frame
        local stroke=Instance.new("UIStroke")
        stroke.Thickness=1.1;stroke.Parent=frame
        local bar=Instance.new("Frame")
        bar.Name="RarityBar";bar.Size=UDim2.new(0,4,1,-4);bar.Position=UDim2.fromOffset(2,2);bar.BorderSizePixel=0;bar.Parent=frame
        local barCorner=Instance.new("UICorner");barCorner.CornerRadius=UDim.new(0,2);barCorner.Parent=bar
        local dot=Instance.new("Frame")
        dot.Name="VerdictDot";dot.Size=UDim2.fromOffset(7,7);dot.Position=UDim2.new(1,-12,0,7);dot.BorderSizePixel=0;dot.Parent=frame
        local dotCorner=Instance.new("UICorner");dotCorner.CornerRadius=UDim.new(1,0);dotCorner.Parent=dot
        local function line(y:number,height:number,size:number):TextLabel
            local t=Instance.new("TextLabel")
            t.BackgroundTransparency=1
            t.Position=UDim2.new(0,9,0,y)
            t.Size=UDim2.new(1,-17,0,height)
            t.TextSize=size;t.Font=Enum.Font.SourceSansSemibold
            t.TextColor3=Color3.fromRGB(232,255,240)
            t.TextTruncate=Enum.TextTruncate.AtEnd
            t.Parent=frame
            return t
        end
        local title=line(2,16,11)
        title.Name="Rarity";title.Size=UDim2.new(1,-25,0,16);title.TextXAlignment=Enum.TextXAlignment.Left
        local price=line(18,24,17);price.Name="Price";price.Font=Enum.Font.SourceSansBold
        return {body=body,highlight=h,billboard=b,frame=frame,stroke=stroke,title=title,price=price,bar=bar,dot=dot}
    end
    local function refresh()
        if stopped or not enabled then clear();return end
        local customer=data and data.Customer
        local char=P.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local plots=workspace:FindFirstChild("Plots")
        local id=P:GetAttribute("Plot")
        local own=plots and id~=nil and plots:FindFirstChild("Plot"..tostring(id))
        local scene=own and own:FindFirstChild("ShopScene")
        local desk=scene and scene:FindFirstChild("Counter")
        if not customer or not desk or not root or not root:IsA("BasePart") then clear();return end
        local seen={}
        local nextRows={}
        for i,item in ipairs(customer.Items or {}) do
            local row=describe(item,i)
            local model=desk:FindFirstChild("Tray"..tostring(i))
            local body=model and model:FindFirstChild("Body")
            if row and model and model:IsA("Model") and model:GetAttribute("TrayHidden")~=true
                and model:GetAttribute("AmuletModel")==item.Model and body and body:IsA("BasePart")
                and body:GetAttribute("TrayIndex")==i and body.LocalTransparencyModifier<.95
                and body.Transparency<.95 and (root.Position-body.Position).Magnitude<=24 then
                local color=if row.verdict==true then Color3.fromRGB(45,224,115) elseif row.verdict==false then Color3.fromRGB(255,65,76) else Color3.fromRGB(170,177,188)
                local x=active[i]
                if x and x.body~=body then remove(i);x=nil end
                if not x then x=create(i,body);active[i]=x end
                x.highlight.FillColor=color;x.highlight.OutlineColor=color
                local style=rarity[row.tierKey] or rarity.common
                local tierColor=style.Color
                x.stroke.Color=tierColor
                x.title.TextColor3=tierColor
                x.frame.BackgroundColor3=dark:Lerp(style.B,.25)
                x.bar.BackgroundColor3=tierColor
                x.dot.BackgroundColor3=color
                local names={common="COMMON",good="GOOD",rare="RARE",vrare="VERY RARE",legend="LEGEND",ancient="ANCIENT"}
                x.title.Text=names[row.tierKey] or tostring(row.tier)
                x.price.Text=row.price
                local amount=tonumber(row.price:match("^฿(%d+)$"))
                if amount then local formatted=tostring(math.floor(amount)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","");x.price.Text="฿"..formatted end
                local cam=workspace.CurrentCamera
                local small=cam and (cam.ViewportSize.X<760 or cam.ViewportSize.Y<500)
                x.billboard.Size=if small then UDim2.fromOffset(88,37) else UDim2.fromOffset(106,44)
                x.title.TextSize=if small then 10 else 11
                x.price.TextSize=if small then 14 else 17
                x.price.Position=UDim2.fromOffset(9,if small then 14 else 18)
                x.price.Size=UDim2.new(1,-17,0,if small then 21 else 24)
                x.billboard.Enabled=labels
                seen[i]=true
                row.adornee=body:GetFullName()
                table.insert(nextRows,row)
            end
        end
        for i in pairs(active) do if not seen[i] then remove(i) end end
        rows=nextRows
    end
    local toggle=E:Toggle({Name="ESP ดูพระลูกค้า",Default=false,Callback=function(v:boolean)
        enabled=v;if not v then clear() else refresh() end
    end})
    local filter=E:Toggle({Name="แสดงเฉพาะ Rare ขึ้นไป",Default=false,Callback=function(v:boolean)
        rareOnly=v;refresh()
    end})
    local labelToggle=E:Toggle({Name="ป้ายข้อมูลเหนือองค์พระ",Default=true,Callback=function(v:boolean)
        labels=v;refresh()
    end})
    ctl.AmuletESP={Toggle=toggle,Filter=filter,Labels=labelToggle,State=function()
        return {enabled=enabled,rareOnly=rareOnly,labels=labels,shown=#rows,rows=rows,status=if not enabled then "Off" elseif #rows>0 then "Highlighting tray amulets" else "Waiting for visible tray amulets"}
    end}
    local prior=ctl.Stop
    ctl.Stop=function()
        if not stopped then stopped=true;enabled=false;clear();folder:Destroy() end
        prior()
    end
    task.spawn(function()
        while STATE.alive() and not stopped do
            local ok,err=pcall(refresh)
            if not ok then warn("[Moy ESP]",err);clear() end
            task.wait(.25)
        end
    end)
end)()
-- Settings: cross-platform idle response; no simulated OS keyboard/mouse.
;(function()
    local settings=UI:AddSettingsTab()
    local section=settings:Section("ANTI-AFK")
    local enabled=false
    local stopped=false
    local count=0
    local lastError=""
    local lastIdle=0
    local busy=false
    local vu=game:GetService("VirtualUser")
    local function onIdle(seconds:number)
        if stopped or not enabled or not STATE.alive() or busy then return end
        busy=true
        lastIdle=seconds
        local ok,err=pcall(function()
            vu:CaptureController()
            vu:ClickButton2(Vector2.zero)
        end)
        if ok then count+=1;lastError="" else lastError=tostring(err) end
        busy=false
    end
    local connection=P.Idled:Connect(onIdle)
    local toggle=section:Toggle({Name="กันหลุด AFK (Anti-AFK)",Default=false,Callback=function(v:boolean)
        enabled=v
    end})
    ctl.AntiAFK={Toggle=toggle,State=function()
        return {enabled=enabled,connected=connection.Connected,attempts=count,lastIdle=lastIdle,lastError=lastError,mode="Player.Idled / VirtualUser"}
    end}
    local prior=ctl.Stop
    ctl.Stop=function()
        if not stopped then stopped=true;enabled=false;connection:Disconnect() end
        prior()
    end
end)()
local prismRoot = UI.Root
if prismRoot then
    STATE.connect(prismRoot.AncestryChanged,function(_, parent)
        if parent==nil and alive then ctl.Stop() end
    end)
end
report(paused and "พักระบบ • F8 เล่นต่อ" or (running and "กำลังทำงาน" or "พร้อมใช้งาน"))
task.spawn(function()
    while STATE.alive() do
        if UI.Visible then
            local ok,err=pcall(function() UI:Update(data,ctl,paused,cfg) end)
            if not ok then warn("[MoyXHub UI]",err) end
        end
        task.wait(.5)
    end
end)
-- Reconcile after Prism applies its saved widget settings.
setGameplayFlags(running)
setDigFlags(cfg.AutoDig and not running)
setGearFlags(cfg.AutoGear)
if gearToggle then gearToggle:Set(cfg.AutoGear,true) end
if digToggle then digToggle:Set(cfg.AutoDig,true) end
if newPlayerToggle then newPlayerToggle:Set(cfg.AutoNewPlayer,true) end
if smartStaffToggle then smartStaffToggle:Set(cfg.SmartStaff,true) end
-- BAG ESP (รวมจาก MoyBag.lua เป็นไฟล์เดียว)
do
local env = getgenv()
env.MoyBagModule = function(ctx)
    local UI, STATE, ctl, lab, equal = ctx.UI, ctx.STATE, ctx.ctl, ctx.lab, ctx.equal
    local P, R, RS = ctx.Player, ctx.ShopRemotes, ctx.ReplicatedStorage
        local GuiService=game:GetService("GuiService")
        local RunService=game:GetService("RunService")
        local Root=UI.Root
        if not Root then return end
        local envG:any=getgenv()
        local B=UI:Tab("BAG"):Section("ESP ในกระเป๋า")
        local S:any={Enabled=false,GenuineOnly=false,Badges=true,Hook=true,Data=nil,Owner="",By=nil,NameList={},Slots={},
            Counts={a=0,g=0,f=0,u=0},Painted=0,HookState="ยังไม่ติดตั้ง",Pushes=0,Captures=0}
        local stopped=false
        local links:{RBXScriptConnection}={}
        local function link(signal:RBXScriptSignal,fn:any):RBXScriptConnection
            local c=signal:Connect(fn);links[#links+1]=c;return c
        end
        local color={
            bg=Color3.fromRGB(10,28,18),surface=Color3.fromRGB(20,48,32),
            purple=Color3.fromRGB(60,220,120),cyan=Color3.fromRGB(30,170,95),
            white=Color3.fromRGB(235,255,242),muted=Color3.fromRGB(156,204,176),
            green=Color3.fromRGB(45,224,115),red=Color3.fromRGB(255,65,76),amber=Color3.fromRGB(255,198,109),gray=Color3.fromRGB(170,177,188),
        }
        local Models:any=lab.Models or {}

        --===================== ตรวจแท้/เก๊ (ตรรกะเดียวกับแผงเดิม) =====================
        local function modelOf(item:any):string?
            if type(item.Model)=="string" then return item.Model end
            if type(item.Spec)=="table" and type(item.Spec.Model)=="string" then return item.Spec.Model end
            return nil
        end
        local function featOf(item:any):any
            if type(item.Spec)=="table" and type(item.Spec.Features)=="table" then return item.Spec.Features end
            if type(item.Features)=="table" then return item.Features end
            return nil
        end
        local function trueSpec(model:string):any
            if type(lab.Genuine)=="function" then
                local ok,g=pcall(lab.Genuine,model)
                if ok and type(g)=="table" then return g end
            end
            return Models[model]
        end
        local function verdict(item:any):(string,string,any)
            local model=modelOf(item)
            local meta=model and Models[model] or nil
            local mine=featOf(item)
            local gen=model and trueSpec(model) or nil
            local genF=gen and type(gen.Features)=="table" and gen.Features or nil
            if type(mine)~="table" then
                if type(item.Genuine)=="boolean" then
                    return (item.Genuine and "genuine" or "fake"),"ธงจากเซิร์ฟเวอร์",meta
                end
                return "unknown","ไม่มี Features ให้เทียบ",meta
            end
            if type(genF)~="table" then return "unknown","ไม่มีตำราเทียบ",meta end
            local diffs={}
            for k,v in pairs(genF) do
                local mv=mine[k]
                if mv==nil then diffs[#diffs+1]=tostring(k).."=ขาด"
                elseif typeof(v)=="number" and typeof(mv)=="number" then
                    if math.abs(v-mv)>0.011 then diffs[#diffs+1]=tostring(k) end
                elseif type(v)=="table" or type(mv)=="table" then
                    if not equal(v,mv) then diffs[#diffs+1]=tostring(k) end
                elseif v~=mv then diffs[#diffs+1]=tostring(k) end
            end
            for k in pairs(mine) do if genF[k]==nil then diffs[#diffs+1]=tostring(k).."=เกิน" end end
            if #diffs==0 then return "genuine","ตรงตำรา",meta end
            return "fake","เพี้ยน: "..table.concat(diffs,","),meta
        end

        --===================== รับข้อมูลกระเป๋า (ดักอ่านอย่างเดียว) =====================
        local function looksLikeBag(t:any):boolean
            if type(t)~="table" or type(t.Items)~="table" then return false end
            return t.Cap~=nil or t.Used~=nil or t.UserId~=nil
        end
        local function ingest(t:any)
            if stopped or not looksLikeBag(t) then return end
            local by:any={}
            local counts={a=0,g=0,f=0,u=0}
            for _,it in ipairs(t.Items) do
                if type(it)=="table" then
                    local model=modelOf(it)
                    if it.K=="a" or (model and Models[model]) then
                        local state,note,meta=verdict(it)
                        local nm=meta and meta.Name
                        counts.a+=1
                        if state=="genuine" then counts.g+=1 elseif state=="fake" then counts.f+=1 else counts.u+=1 end
                        if type(nm)=="string" then
                            local e=by[nm]
                            if not e then e={n=0,g=0,f=0,u=0};by[nm]=e end
                            e.n+=1
                            if state=="genuine" then e.g+=1 elseif state=="fake" then e.f+=1 else e.u+=1 end
                        end
                    end
                end
            end
            local list={}
            for nm in pairs(by) do list[#list+1]=nm end
            table.sort(list,function(a:string,b:string) return #a>#b end)
            S.Data=t;S.By=by;S.NameList=list;S.Counts=counts
            S.Owner=tostring(t.Name or t.Owner or (t.UserId and ("UserId "..tostring(t.UserId))) or "กระเป๋า")
            S.Captures+=1
        end
        local function sinkFromReturn(res:any)
            for i=1,res.n or #res do
                local v=res[i]
                if looksLikeBag(v) then ingest(v);return end
            end
        end
        envG.__MoyBagSink=function(res:any) if S.Hook then sinkFromReturn(res) end end

        -- (1) ฟัง RemoteEvent ที่เกี่ยวกับกระเป๋า (ปลอดภัย: แค่รับค่า)
        local function watchEvent(o:Instance)
            if o:IsA("RemoteEvent") and string.find(string.lower(o.Name),"bag",1,true) then
                link(o.OnClientEvent,function(a:any,b:any)
                    S.Pushes+=1
                    if looksLikeBag(a) then ingest(a) elseif looksLikeBag(b) then ingest(b) end
                end)
            end
        end
        pcall(function() for _,o in ipairs(R:GetDescendants()) do watchEvent(o) end end)
        pcall(function() for _,o in ipairs(RS:GetChildren()) do watchEvent(o) end end)

        -- (2) ดักค่าที่ InvokeServer คืนมา (ตอนเกมเรียกเองจากปุ่มส่องกระเป๋า) ติดตั้งครั้งเดียวต่อเซสชัน
        local function installHook():boolean
            if envG.__MoyBagHookInstalled then return true end
            if type(hookmetamethod)~="function" or type(getnamecallmethod)~="function" then return false end
            local ok=pcall(function()
                local oldNC:any
                local wrap:any=newcclosure or function(f:any) return f end
                oldNC=hookmetamethod(game,"__namecall",wrap(function(self:any,...)
                    if getnamecallmethod()=="InvokeServer" and typeof(self)=="Instance" and self.ClassName=="RemoteFunction" then
                        local res=table.pack(oldNC(self,...))
                        local sink=envG.__MoyBagSink
                        if sink then task.defer(function() pcall(sink,res) end) end
                        return table.unpack(res,1,res.n)
                    end
                    return oldNC(self,...)
                end))
            end)
            if ok then envG.__MoyBagHookInstalled=true end
            return ok
        end
        S.HookState=installHook() and "ดักข้อมูลได้" or "executor ไม่รองรับ hook (ใช้ได้เฉพาะเมื่อเกมส่ง BagPush)"

        --===================== หาช่องพระบนหน้าจอ =====================
        local function stripRich(s:string):string
            s=s:gsub("<[^>]+>","")
            s=s:gsub("^%s+",""):gsub("%s+$","")
            return s
        end
        local function visible(o:Instance):boolean
            local x:Instance?=o
            while x and x~=game do
                if x:IsA("GuiObject") then if not (x::any).Visible then return false end
                elseif x:IsA("ScreenGui") then return (x::any).Enabled end
                x=x.Parent
            end
            return true
        end
        local function hasLayout(o:Instance?):boolean
            return o~=nil and (o:FindFirstChildOfClass("UIGridLayout")~=nil or o:FindFirstChildOfClass("UIListLayout")~=nil or o:FindFirstChildOfClass("UIPageLayout")~=nil)
        end
        local function slotOf(label:GuiObject):GuiObject
            local p=label.Parent
            if not (p and p:IsA("GuiObject")) then return label end
            if hasLayout(p.Parent) then return p end
            if hasLayout(p) then return label end
            local x:Instance?=p
            while x and x.Parent and not x:IsA("ScreenGui") do
                if x:IsA("GuiObject") and hasLayout(x.Parent) then return x::any end
                x=x.Parent
            end
            return p
        end
        local function matchName(text:string,names:any,by:any):string?
            if by[text] then return text end
            for _,nm in ipairs(names) do if string.find(text,nm,1,true) then return nm end end
            return nil
        end
        local function scan()
            if not S.By or #S.NameList==0 then S.Slots={};return end
            local pg=P:FindFirstChildOfClass("PlayerGui")
            if not pg then return end
            local byContainer:any={}
            local seen:any={}
            for _,d in ipairs(pg:GetDescendants()) do
                if (d:IsA("TextLabel") or d:IsA("TextButton")) then
                    local raw=(d::any).Text
                    if raw~="" and #raw<90 then
                        local nm=matchName(stripRich(raw),S.NameList,S.By)
                        if nm and visible(d) then
                            local slot=slotOf(d::any)
                            if not seen[slot] then
                                seen[slot]=true
                                local c=slot.Parent
                                if c then
                                    local bucket=byContainer[c]
                                    if not bucket then bucket={};byContainer[c]=bucket end
                                    bucket[#bucket+1]={slot=slot,name=nm}
                                end
                            end
                        end
                    end
                end
            end
            -- หน้ากระเป๋า = กลุ่มช่องที่ใหญ่ที่สุด (กันไปปนกับชื่อพระที่โผล่ในหน้าอื่น เช่น หน้าลูกค้า)
            local best,bestN=nil,0
            for _,bucket in pairs(byContainer) do if #bucket>bestN then best,bestN=bucket,#bucket end end
            local need=math.min(2,#S.NameList)
            S.Slots=(best and bestN>=need) and best or {}
        end

        --===================== วาดทับ (overlay แยกจากเกม ไม่แตะ UI ของเกม) =====================
        local parentGui:any=Root.Parent or game:GetService("CoreGui")
        pcall(function() if gethui then parentGui=gethui() end end)
        local oldOv=parentGui:FindFirstChild("MoyBagOverlay");if oldOv then oldOv:Destroy() end
        local overlay=Instance.new("ScreenGui")
        overlay.Name="MoyBagOverlay";overlay.ResetOnSpawn=false;overlay.IgnoreGuiInset=true
        overlay.DisplayOrder=9990;overlay.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;overlay.Parent=parentGui
        local pool:any={}
        local function makeBox():any
            local f=Instance.new("Frame")
            f.BorderSizePixel=0;f.Active=false;f.Visible=false;f.Parent=overlay
            local st=Instance.new("UIStroke");st.Thickness=2;st.Parent=f
            local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=f
            local tag=Instance.new("TextLabel")
            tag.BackgroundColor3=color.bg;tag.BackgroundTransparency=.1;tag.BorderSizePixel=0
            tag.AnchorPoint=Vector2.new(1,0);tag.Position=UDim2.new(1,-3,0,3);tag.Size=UDim2.fromOffset(34,16)
            tag.Font=Enum.Font.SourceSansBold;tag.TextSize=13;tag.Active=false;tag.Parent=f
            local tc=Instance.new("UICorner");tc.CornerRadius=UDim.new(0,4);tc.Parent=tag
            return {frame=f,stroke=st,tag=tag}
        end
        local function stateOf(name:string):(string,string)
            local e=S.By and S.By[name]
            if not e then return "unknown","?" end
            if e.g>0 and e.f==0 and e.u==0 then return "genuine","แท้" end
            if e.f>0 and e.g==0 and e.u==0 then return "fake","เก๊" end
            if e.u>0 and e.g==0 and e.f==0 then return "unknown","?" end
            return "mixed","ปน"
        end
        local function clipped(slot:GuiObject):(Vector2?,Vector2?)
            local minp,maxp=slot.AbsolutePosition,slot.AbsolutePosition+slot.AbsoluteSize
            local x:Instance?=slot.Parent
            while x and x:IsA("GuiObject") do
                local g:any=x
                if g.ClipsDescendants then
                    local a,b=g.AbsolutePosition,g.AbsolutePosition+g.AbsoluteSize
                    minp=Vector2.new(math.max(minp.X,a.X),math.max(minp.Y,a.Y))
                    maxp=Vector2.new(math.min(maxp.X,b.X),math.min(maxp.Y,b.Y))
                end
                x=x.Parent
            end
            if maxp.X-minp.X<6 or maxp.Y-minp.Y<6 then return nil,nil end
            return minp,maxp
        end
        local function hideAll() for _,b in pairs(pool) do b.frame.Visible=false end end
        local function render()
            if not S.Enabled or #S.Slots==0 then hideAll();S.Painted=0;return end
            local used:any={}
            local painted=0
            for _,entry in ipairs(S.Slots) do
                local slot=entry.slot
                if slot.Parent and visible(slot) then
                    local minp,maxp=clipped(slot)
                    local box=pool[slot]
                    if minp and maxp then
                        if not box then box=makeBox();pool[slot]=box end
                        local screen=slot:FindFirstAncestorOfClass("ScreenGui")
                        local inset=(screen and (screen::any).IgnoreGuiInset) and Vector2.zero or GuiService:GetGuiInset()
                        local st=stateOf(entry.name)
                        local col=if st=="genuine" then color.green elseif st=="fake" then color.red elseif st=="mixed" then color.amber else color.gray
                        local f=box.frame
                        f.Position=UDim2.fromOffset(minp.X+inset.X,minp.Y+inset.Y)
                        f.Size=UDim2.fromOffset(maxp.X-minp.X,maxp.Y-minp.Y)
                        f.BackgroundColor3=col
                        box.stroke.Color=col
                        local dim=S.GenuineOnly and st~="genuine"
                        f.BackgroundTransparency=dim and .12 or .8
                        if dim then f.BackgroundColor3=Color3.fromRGB(12,10,18) end
                        box.tag.Visible=S.Badges
                        box.tag.Text=(st=="genuine" and "แท้") or (st=="fake" and "เก๊") or (st=="mixed" and "ปน") or "?"
                        box.tag.TextColor3=col
                        f.Visible=true
                        used[slot]=true
                        painted+=1
                    end
                end
            end
            for slot,box in pairs(pool) do
                if not used[slot] then
                    box.frame.Visible=false
                    if not slot.Parent then box.frame:Destroy();pool[slot]=nil end
                end
            end
            S.Painted=painted
        end
        link(RunService.RenderStepped,function() if not stopped then pcall(render) end end)

        --===================== แผงสถานะเล็ก ๆ =====================
        local chip=Instance.new("Frame")
        chip.Name="MoyBagStatus";chip.Size=UDim2.fromOffset(330,50);chip.Position=UDim2.fromOffset(8,44)
        chip.BackgroundColor3=color.bg;chip.BackgroundTransparency=.06;chip.BorderSizePixel=0;chip.Visible=false;chip.ZIndex=100;chip.Parent=Root
        do
            local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,10);c.Parent=chip
            local s=Instance.new("UIStroke");s.Color=color.purple;s.Thickness=1.2;s.Transparency=.25;s.Parent=chip
        end
        local chipLbl=Instance.new("TextLabel")
        chipLbl.BackgroundTransparency=1;chipLbl.Position=UDim2.fromOffset(10,3);chipLbl.Size=UDim2.new(1,-20,1,-6)
        chipLbl.Font=Enum.Font.SourceSansSemibold;chipLbl.TextSize=15;chipLbl.TextColor3=color.cyan
        chipLbl.TextWrapped=true;chipLbl.TextXAlignment=Enum.TextXAlignment.Left;chipLbl.TextYAlignment=Enum.TextYAlignment.Center
        chipLbl.ZIndex=101;chipLbl.Parent=chip
        local function status():string
            if not S.Data then return "รอข้อมูลกระเป๋า · กด 'ส่องกระเป๋า' ในเกมได้เลย ("..S.HookState..")" end
            local n=#S.Slots
            if n==0 then return string.format("%s · พระ %d (แท้ %d/เก๊ %d) · ยังไม่เห็นหน้ากระเป๋า — เปิดกระเป๋าค้างไว้ หรือกดปุ่ม ดัมพ์โครงสร้าง",S.Owner,S.Counts.a,S.Counts.g,S.Counts.f) end
            return string.format("%s · พระ %d · แท้ %d · เก๊ %d · ระบายสี %d/%d ช่อง%s",S.Owner,S.Counts.a,S.Counts.g,S.Counts.f,S.Painted,n,S.GenuineOnly and " · เฉพาะแท้" or "")
        end

        --===================== ปุ่มดัมพ์โครงสร้าง (ไว้ให้ผมปรับให้ตรงกับเกม) =====================
        local function dump()
            local L:{string}={}
            local function add(s:string) L[#L+1]=s end
            add("== MoyBag dump ==")
            add("hook="..S.HookState.." captures="..S.Captures.." pushes="..S.Pushes)
            add("data="..(S.Data and (S.Owner.." amulets="..S.Counts.a) or "none"))
            local names:any={}
            for nm,m in pairs(Models) do if type(m)=="table" and type(m.Name)=="string" then names[#names+1]=m.Name end end
            table.sort(names,function(a:string,b:string) return #a>#b end)
            local by:any={};for _,nm in ipairs(names) do by[nm]=true end
            local pg=P:FindFirstChildOfClass("PlayerGui")
            local hits=0
            if pg then
                for _,d in ipairs(pg:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and (d::any).Text~="" and #(d::any).Text<90 then
                        local nm=matchName(stripRich((d::any).Text),names,by)
                        if nm and visible(d) then
                            hits+=1
                            if hits<=30 then
                                local chain={}
                                local x:Instance?=d
                                for _=1,7 do
                                    if not x or x:IsA("PlayerGui") then break end
                                    local lay=hasLayout(x) and "[layout]" or ""
                                    chain[#chain+1]=x.ClassName..":"..x.Name..lay
                                    x=x.Parent
                                end
                                add(string.format("#%d \"%s\" slot=%s | %s",hits,nm,slotOf(d::any):GetFullName(),table.concat(chain," < ")))
                            end
                        end
                    end
                end
            end
            add("visible name labels: "..hits)
            local text=table.concat(L,"\n")
            print(text)
            local copied=false
            if type(setclipboard)=="function" then copied=pcall(setclipboard,text) end
            pcall(function() UI:Notify({Title="ดัมพ์โครงสร้างหน้ากระเป๋า",Text=copied and "คัดลอกแล้ว วางส่งให้ผมได้เลย" or "พิมพ์ที่ Console แล้ว (F9)",Duration=5}) end)
        end

        --===================== สวิตช์ใน Prism =====================
        B:Toggle({Name="ESP ในกระเป๋า (ระบายสีแท้/เก๊ในหน้ากระเป๋า)",Default=false,Callback=function(v:boolean)
            S.Enabled=v;chip.Visible=v
            if not v then hideAll() end
        end})
        B:Toggle({Name="แท้เท่านั้น (ทำให้ช่องที่ไม่แท้มืดลง)",Default=false,Callback=function(v:boolean) S.GenuineOnly=v end})
        B:Toggle({Name="แสดงป้าย แท้/เก๊ มุมช่อง",Default=true,Callback=function(v:boolean) S.Badges=v end})
        B:Toggle({Name="ดักอ่านข้อมูลกระเป๋าจากเกม",Default=true,Callback=function(v:boolean) S.Hook=v end})
        if not pcall(function() B:Button({Name="ดัมพ์โครงสร้างหน้ากระเป๋า",Callback=dump}) end) then
            local t:any=nil
            t=B:Toggle({Name="ดัมพ์โครงสร้างหน้ากระเป๋า (กดแล้วเด้งกลับ)",Default=false,Callback=function(v:boolean)
                if v then task.spawn(dump);task.defer(function() if t then t:Set(false,true) end end) end
            end})
        end

        --===================== ลูปสแกน =====================
        task.spawn(function()
            while STATE.alive() and not stopped do
                if S.Enabled then
                    local ok,err=pcall(scan)
                    if not ok then warn("[Moy BagESP]",err) end
                    chipLbl.Text=status()
                end
                task.wait(0.5)
            end
        end)

        local prior=ctl.Stop
        ctl.Stop=function()
            if not stopped then
                stopped=true;S.Enabled=false;envG.__MoyBagSink=nil
                for _,c in ipairs(links) do pcall(function() c:Disconnect() end) end
                pcall(function() overlay:Destroy() end)
                pcall(function() chip:Destroy() end)
            end
            prior()
        end
end
end
do
    local bagFn=env.MoyBagModule
    if type(bagFn)=="function" then
        local okBag,errBag=pcall(bagFn,{UI=UI,STATE=STATE,ctl=ctl,lab=lab,equal=equal,Player=P,ShopRemotes=R,ReplicatedStorage=RS})
        if not okBag then warn("[MoyBag]",errBag) end
    end
end
UI:Toggle(true)

do
    local ok,err=pcall(function()
        local E=getgenv()
        local C=E.MoyXCtl
        local Root=game:GetService("CoreGui"):FindFirstChild("TwoKPrism")
        if not C or not Root then return end
        local prior=Root:FindFirstChild("MoyLiveStats")
        if prior then prior:Destroy() end
        local UIS=game:GetService("UserInputService")
        local cam=workspace.CurrentCamera
        local color={
            bg=Color3.fromRGB(10,28,18), surface=Color3.fromRGB(20,48,32),
            purple=Color3.fromRGB(60,220,120), cyan=Color3.fromRGB(30,170,95),
            white=Color3.fromRGB(235,255,242), muted=Color3.fromRGB(156,204,176),
            green=Color3.fromRGB(110,236,179), amber=Color3.fromRGB(255,198,109)
        }
        local links={}
        local alive=true
        local function new(class, parent, props)
            local obj=Instance.new(class)
            for k,v in pairs(props or {}) do obj[k]=v end
            obj.Parent=parent
            return obj
        end
        local function connect(signal, fn)
            local conn=signal:Connect(fn); links[#links+1]=conn; return conn
        end
        local function rounded(obj,n)
            new("UICorner",obj,{CornerRadius=UDim.new(0,n)})
        end
        local W,H=300,365
        local panel=new("Frame",Root,{
            Name="MoyLiveStats",Size=UDim2.fromOffset(W,H),
            Position=UDim2.fromOffset(8,36),BackgroundColor3=color.bg,
            BackgroundTransparency=.04,BorderSizePixel=0,Active=true,ZIndex=100
        })
        rounded(panel,12)
        local stroke=new("UIStroke",panel,{Color=color.purple,Thickness=1.2,Transparency=.2})
        new("UIGradient",stroke,{Color=ColorSequence.new(color.purple,color.cyan),Rotation=25})
        local scale=new("UIScale",panel,{Scale=1})
        local function syncVisibility()
            local hub=E.MoyXHub
            local visible=E.MoyXCtl==C and hub~=nil and hub.Flags~=nil and hub.Flags.Farm==true
            if panel.Visible~=visible then panel.Visible=visible end
        end
        syncVisibility()
        connect(game:GetService("RunService").Heartbeat,syncVisibility)
        local function label(parent,name,txt,x,y,w,h,sz,col,bold)
            return new("TextLabel",parent,{
                Name=name,Text=txt,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
                BackgroundTransparency=1,Font=bold and Enum.Font.SourceSansSemibold or Enum.Font.SourceSans,
                TextSize=sz,TextColor3=col,TextXAlignment=Enum.TextXAlignment.Left,
                TextYAlignment=Enum.TextYAlignment.Center,ZIndex=103,TextTruncate=Enum.TextTruncate.AtEnd
            })
        end
        local header=new("Frame",panel,{Name="StatsHeader",Size=UDim2.fromOffset(W,38),BackgroundColor3=color.surface,BorderSizePixel=0,Active=true,ZIndex=101})
        rounded(header,10)
        label(header,"MonitorHeading","K  |  AUTO PLAY LIVE",12,0,235,38,19,color.white,true)
        local toggle=new("TextButton",header,{Name="CollapseStats",Text="−",Position=UDim2.fromOffset(260,6),Size=UDim2.fromOffset(32,26),BackgroundColor3=color.bg,TextColor3=color.cyan,Font=Enum.Font.SourceSansBold,TextSize=23,ZIndex=105,AutoButtonColor=true})
        rounded(toggle,6)
        local body=new("Frame",panel,{Name="StatsBody",Position=UDim2.fromOffset(0,39),Size=UDim2.fromOffset(W,H-39),BackgroundTransparency=1,ZIndex=101})
        local live=label(body,"LiveState","● กำลังตรวจสอบ",12,3,276,23,17,color.green,true)
        local work=label(body,"CurrentWork","รอสถานะ",12,27,276,42,17,color.white,true)
        work.TextWrapped=true;work.TextTruncate=Enum.TextTruncate.None;work.TextYAlignment=Enum.TextYAlignment.Top
        local info=label(body,"HealthInfo","",12,69,276,19,14,color.muted,false)
        local function metric(name,caption,x,y)
            local box=new("Frame",body,{Name=name.."Tile",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(134,51),BackgroundColor3=color.surface,BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=102})
            rounded(box,7)
            label(box,name.."Caption",caption,9,3,116,17,14,color.muted,false)
            return label(box,name.."Value","—",9,19,116,28,22,color.white,true)
        end
        local done=metric("Accepted","คำสั่งสำเร็จ",12,94)
        local eye=metric("Inspected","ตรวจเองผ่าน",154,94)
        local bought=metric("Bought","ซื้อพระ",12,151)
        local returned=metric("Returned","คืนพระ",154,151)
        local queues=label(body,"QueueInfo","ถาด 0  |  ตรวจ 0  |  ถือ 0",12,208,276,21,15,color.cyan,true)
        local workers=label(body,"StaffInfo","พนักงาน —",12,231,276,19,14,color.muted,false)
        local last=label(body,"LastActionInfo","ล่าสุด: —",12,252,276,19,15,color.white,false)
        local errors=label(body,"ErrorInfo","คำเตือน: 0",12,273,276,20,14,color.muted,false)
        local watch=label(body,"WatchdogInfo","Watchdog —",12,295,276,20,14,color.muted,false)
        local collapsed=false
        local function bounds(x,y)
            local v=cam and cam.ViewportSize or Vector2.new(800,600)
            local sc=scale.Scale
            return math.clamp(x,4,math.max(4,v.X-W*sc-4)),math.clamp(y,4,math.max(4,v.Y-(collapsed and 38 or H)*sc-44))
        end
        local function move(x,y)
            x,y=bounds(x,y);panel.Position=UDim2.fromOffset(x,y)
        end
        local function fit(initial)
            local v=cam and cam.ViewportSize or Vector2.new(800,600)
            scale.Scale=math.min(1,math.max(.55,(v.X-12)/W),math.max(.55,(v.Y-55)/H))
            if initial then move(v.X-W*scale.Scale-12,44)
            else move(panel.Position.X.Offset,panel.Position.Y.Offset) end
        end
        fit(true)
        if cam then connect(cam:GetPropertyChangedSignal("ViewportSize"),function() fit(false) end) end
        connect(toggle.Activated,function()
            collapsed=not collapsed;body.Visible=not collapsed
            panel.Size=UDim2.fromOffset(W,collapsed and 38 or H)
            toggle.Text=collapsed and "+" or "−"
            fit(false)
        end)
        local dragging, dragInput, startPos, origin=false,nil,nil,nil
        connect(header.InputBegan,function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
                dragging=true;dragInput=input;startPos=input.Position;origin=panel.Position
            end
        end)
        connect(UIS.InputChanged,function(input)
            if not dragging then return end
            if input==dragInput or (dragInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then
                local d=input.Position-startPos;move(origin.X.Offset+d.X,origin.Y.Offset+d.Y)
            end
        end)
        connect(UIS.InputEnded,function(input)
            if dragging and (input==dragInput or input.UserInputType==Enum.UserInputType.MouseButton1) then dragging=false;dragInput=nil end
        end)
        connect(panel.Destroying,function()
            alive=false
            for _,cn in ipairs(links) do cn:Disconnect() end
            table.clear(links)
        end)
        local names={self="ตรวจพระเอง",machine="ส่งเข้าเครื่องตรวจ",handBack="คืนพระ",buy="ซื้อพระ",buyPost="ซื้อหลังตรวจ",pass="ผ่านรายการ",haggle="ต่อราคา",dismiss="จบลูกค้า",loadScanner="ใส่เครื่องตรวจ",collectScanner="เก็บผลตรวจ",toShelf="คืนเข้าชั้น",listLive="ส่งโต๊ะไลฟ์",toSafe="เก็บเข้าตู้"}
        local function number(n) return math.max(0,tonumber(n) or 0) end
        local elapsed,lastTick,updates=0,os.clock(),0
        local function timefmt(t)
            t=math.floor(t);return string.format("%02d:%02d:%02d",math.floor(t/3600),math.floor(t/60)%60,t%60)
        end
        local function update()
            local t=os.clock()
            local enabled=C.Enabled==true
            if enabled then elapsed+=math.max(0,t-lastTick) end
            lastTick=t;updates+=1
            local wd=C.Watchdog or {}
            local stale=wd.Stale==true
            local state=C.Snapshot and C.Snapshot()
            local seat=C.SeatStatus and C.SeatStatus()
            local acts=C.ActionOK or {}
            local denied=0
            for _,v in pairs(C.ActionRejected or {}) do denied+=number(v) end
            live.Text=not enabled and "● พัก / ปิด Auto Play" or stale and "● ตรวจพบงานค้าง" or "● AUTO PLAY กำลังทำงาน"
            live.TextColor3=not enabled and color.muted or stale and color.amber or color.green
            work.Text=tostring(C.Status or "รอข้อมูล")
            info.Text=(seat and seat.Seated and "นั่งส่องพระ" or "ไม่ได้อยู่บนเก้าอี้").."  •  "..timefmt(elapsed)
            done.Text=tostring(number(C.Accepted)).." / "..tostring(number(C.Attempts))
            eye.Text=tostring(number(acts.self))
            bought.Text=tostring(number(acts.buy)+number(acts.buyPost))
            returned.Text=tostring(number(acts.handBack))
            if state then
                queues.Text=string.format("ถาด %d  |  ตรวจ %d  |  ถือ %d",#(state.Pending or {}),#(state.Scans or {}),#(state.Carry and state.Carry.Items or {}))
                local count=0
                if C.StaffDelegation then
                    local staff=C.StaffDelegation(state)
                    for _,v in pairs(staff or {}) do if v==true then count+=1 end end
                end
                workers.Text="พนักงานรับผิดชอบ "..count.."/5  •  เงิน "..string.format("%.0f",number(state.Cash))
            else queues.Text="รอข้อมูลร้าน";workers.Text="พนักงาน —" end
            local verb=tostring(C.LastAction or "")
            last.Text="ล่าสุด: "..(names[verb] or (verb~="" and verb or "—"))
            errors.Text="คำสั่งถูกปฏิเสธ: "..denied..(C.LastError and C.LastError~="" and " • "..tostring(C.LastError) or "")
            errors.TextColor3=denied>0 and color.amber or color.muted
            local beat=wd.LastBeat and math.max(0,t-wd.LastBeat)
            watch.Text="Watchdog: "..(stale and "ค้าง" or "ปกติ").."  •  "..(beat and string.format("Beat %.1fs",beat) or "—")
            watch.TextColor3=stale and color.amber or color.muted
            panel:SetAttribute("Updates",updates)
            panel:SetAttribute("EnabledNow",enabled)
            panel:SetAttribute("MonitorStatus",tostring(C.Status))
            panel:SetAttribute("AcceptedNow",number(C.Accepted))
        end
        task.spawn(function()
            while alive and panel.Parent and E.MoyXCtl==C do
                local success=pcall(update)
                if not success then
                    live.Text="● รออ่านข้อมูลใหม่";live.TextColor3=color.amber
                end
                task.wait(.5)
            end
            if panel.Parent then panel:Destroy() end
        end)
    end)
    if not ok then warn("[Moy Stats]",err) end
end
