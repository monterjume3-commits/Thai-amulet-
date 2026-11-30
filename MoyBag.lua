-- MoyBag.lua | BAG ESP plugin for MoyXHub (ถนนพระเครื่อง)
-- โหลดก่อนสคริปต์หลัก (ดู Loader.lua) สคริปต์หลักจะเรียก getgenv().MoyBagModule(ctx) ตอนสร้าง UI
-- BAG ESP: ระบายสีแท้/เก๊ทับช่องพระในหน้ากระเป๋าของเกม (หาช่องเองอัตโนมัติ)
--  • ไม่เรียกเซิร์ฟเวอร์เอง: แค่ "ดักอ่าน" ข้อมูลกระเป๋าที่เกมส่งมาตอนคุณกดส่องเอง (ของตัวเอง/ของเพื่อน)
--  • จับคู่ช่องกับข้อมูลด้วย "ชื่อพระ" ไม่พึ่งลำดับ ถ้าชื่อซ้ำแล้วผลไม่ตรงกัน จะขึ้น "ปน" ไม่เดาให้
--  • หาช่องไม่เจอ = ไม่ระบายอะไร และไม่ทำให้สคริปต์หลักพัง (ใช้ปุ่ม "ดัมพ์โครงสร้าง" ส่งให้ผมปรับได้)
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
            bg=Color3.fromRGB(22,14,39),surface=Color3.fromRGB(39,28,62),
            purple=Color3.fromRGB(177,91,255),cyan=Color3.fromRGB(66,220,255),
            white=Color3.fromRGB(247,239,255),muted=Color3.fromRGB(179,166,204),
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
