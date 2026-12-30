-- Aetheris | client UI. Require as a ModuleScript or load the standalone file.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Tweens = game:GetService("TweenService")
local Http = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local Library = {Windows = {}, Themes = {Graphite = "ADADAD", Silver = "D4D4D4", Aetheris = "FFFFFF", Iris = "8076FF", Rose = "F46C98", Glacier = "43BCE6"}}
local Window, Page, Section, Control = {}, {}, {}, {}
for _, t in {Window, Page, Section, Control} do t.__index = t end

local U, V, offset = UDim2.new, Vector2.new, UDim2.fromOffset
local hex, white, black = Color3.fromHex, Color3.new(1,1,1), Color3.new()
local ink, dim, muted, edge = hex("F1F1F1"), hex("C5C5C5"), hex("919191"), hex("222222")
local base, side, field = hex("030303"),hex("090909"),hex("141414")
local radius = {window=10, panel=10, popup=7, control=5}
local font = "rbxasset://fonts/families/BuilderSans.json"
local function face(weight) return Font.new(font,Enum.FontWeight[weight or "Medium"]) end
local function new(kind,parent,props)
    local o = Instance.new(kind)
    for k,v in props do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o,r) return new("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
local function stroke(o,color,trans)
    return new("UIStroke",o,{Color=color or edge,Transparency=trans or 0,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function frame(p,x,y,w,h,c,r)
    local o=new("Frame",p,{BorderSizePixel=0,Position=offset(x,y),Size=typeof(w)=="UDim2" and w or offset(w,h),
        BackgroundColor3=c or white,BackgroundTransparency=c and 0 or 1})
    if r then round(o,r) end
    return o
end
local function gradient(o,a,b,degrees)
    return new("UIGradient",o,{Color=ColorSequence.new(a,b),Rotation=degrees or 90})
end
local function shadow(o,r)
    for i=1,3 do
        local f=frame(o,-i,2-i,U(1,2*i,1,2*i),0,black,r+i)
        f.BackgroundTransparency=.79+i*.045
        f.ZIndex=0
    end
end
local function label(p,str,x,y,w,h,size,color,weight,align)
    return new("TextLabel",p,{Text=str or "",Position=offset(x,y),Size=typeof(w)=="UDim2" and w or offset(w,h),
        BackgroundTransparency=1,FontFace=face(weight),TextSize=size or 14,TextColor3=color or ink,
        TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment[align or "Left"]})
end
local function right(o,x,y)
    o.AnchorPoint=V(1,0)
    o.Position=U(1,-x,0,y)
    return o
end
local function hit(p,callback)
    local btn=new("TextButton",p,{Text="",BackgroundTransparency=1,Size=U(1,0,1,0),AutoButtonColor=false,ZIndex=5})
    if callback then btn.Activated:Connect(callback) end
    return btn
end
local function box(p,placeholder,x,y,w,h)
    return new("TextBox",p,{BackgroundTransparency=1,Text="",ClearTextOnFocus=false,PlaceholderText=placeholder,
        FontFace=face(),TextColor3=ink,PlaceholderColor3=muted,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,
        Position=offset(x,y),Size=typeof(w)=="UDim2" and w or offset(w,h),ClipsDescendants=true})
end
local function inputField(p,placeholder,x,y,w,h,accent,inset)
    local bg=frame(p,x,y,w,h,field,radius.control)
    local line=stroke(bg,edge,.73)
    local b=box(bg,placeholder,inset or 10,0,U(1,-(inset or 10)-9,1,0),0)
    b.Focused:Connect(function() accent:animate(line,{Color=accent.Accent,Transparency=.58}) end)
    b.FocusLost:Connect(function() accent:animate(line,{Color=edge,Transparency=.73}) end)
    return b,bg,line
end
local function scroll(p,x,y,size)
    return new("ScrollingFrame",p,{BackgroundTransparency=1,BorderSizePixel=0,Position=offset(x,y),Size=size,
        ScrollBarThickness=2,ScrollBarImageColor3=hex("525252"),ScrollBarImageTransparency=.32,
        ScrollingDirection=Enum.ScrollingDirection.Y,ElasticBehavior=Enum.ElasticBehavior.Never,CanvasSize=offset(0,0)})
end
local function inside(o,pos)
    local a,b=o.AbsolutePosition,o.AbsoluteSize
    return pos.X>=a.X and pos.Y>=a.Y and pos.X<a.X+b.X and pos.Y<a.Y+b.Y
end
local function press(i) return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch end
local function invoke(fn,...)
    if fn then task.spawn(fn,...) end
end

-- Shared raster atlas. The original transparent mark occupies the upper left quadrant.
local cells = {home=0,layers=1,sliders=2,search=3,down=4,close=5,minus=6,check=7,plus=8,sparkles=9,activity=10,clock=11,grid=12,bell=13,settings=14,folder=15,keyboard=16,palette=17,save=18,list=19,user=20,info=21,trash=22,play=23,moon=24,target=25,resize=26,restore=27,undo=28,image=29,bolt=30,chart=31}
-- Lucide 1.8.0, https://lucide.dev. Accept both canonical and legacy icon names.
cells["house"]=0
cells["sliders-horizontal"]=2
cells["chevron-down"]=4
cells["x"]=5
cells["layout-grid"]=12
cells["list-checks"]=19
cells["trash-2"]=22
cells["move-diagonal"]=26
cells["square"]=27
cells["undo-2"]=28
cells["zap"]=30
cells["chart-no-axes-column"]=31
local atlasData
local function prepareAtlas(w)
    if getcustomasset and writefile then
        local ok,asset=pcall(function()
            local path="Aetheris-Mono-Lucide-1.8.0.png"
            if not (isfile and isfile(path)) then
                writefile(path,buffer.tostring(game:GetService("EncodingService"):Base64Decode(buffer.fromstring(w.png()))))
            end
            return getcustomasset(path)
        end)
        if ok and asset then w.asset=asset return end
    end
    local ok,err=pcall(function()
        local bytes=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(atlasData))
        local rgba=buffer.create(256*256*4)
        local j=0
        for i=0,65535 do
            local a=buffer.readu8(bytes,j)
            j+=1
            if a>0 then
                if i%256<128 then
                    buffer.copy(rgba,i*4,bytes,j,3)
                    j+=3
                else buffer.writeu32(rgba,i*4,0xffffff) end
                buffer.writeu8(rgba,i*4+3,a)
            end
        end
        local img=game:GetService("AssetService"):CreateEditableImage({Size=V(256,256)})
        w.atlas=img
        img:WritePixelsBuffer(V(0,0),V(256,256),rgba)
        w.image=Content.fromObject(img)
    end)
    if not ok then warn("Aetheris artwork unavailable",err) end
end
local function icon(w,p,name,x,y,n,c)
    local id=w.Icons[name] or (name=="logo" and w.Logo)
    if type(name)=="string" and name:find("://",1,true) then id=name end
    if not id and name~="crosshair" and not w.image and not w.asset then
        return new("ImageLabel",p,{BackgroundTransparency=1,Position=offset(x,y),Size=offset(n,n)})
    end
    local obj=new("ImageLabel",p,{BackgroundTransparency=1,Position=offset(x,y),Size=offset(n,n),
        ImageColor3=c or white,ScaleType=Enum.ScaleType.Fit})
    if id then obj.Image=id
    elseif name=="crosshair" then
        -- Keep the navigation row's normal ImageColor3 selection tween.
        local ring=frame(obj,2,2,U(1,-4,1,-4),0,nil,n)
        local outline=stroke(ring,obj.ImageColor3)
        outline.Thickness=1.5
        local ticks={}
        local length=math.round(n*.28)
        for _,side in ipairs({0,1}) do
            local h=frame(obj,0,0,length,1.5,obj.ImageColor3,1)
            h.AnchorPoint=V(side,.5)
            h.Position=U(side,0,.5,0)
            local v=frame(obj,0,0,1.5,length,obj.ImageColor3,1)
            v.AnchorPoint=V(.5,side)
            v.Position=U(.5,0,side,0)
            table.insert(ticks,h)
            table.insert(ticks,v)
        end
        obj:GetPropertyChangedSignal("ImageColor3"):Connect(function()
            outline.Color=obj.ImageColor3
            for _,tick in ipairs(ticks) do tick.BackgroundColor3=obj.ImageColor3 end
        end)
    else
        if w.image then obj.ImageContent=w.image else obj.Image=w.asset end
        local j=cells[name] or cells.grid
        obj.ImageRectOffset=name=="logo" and V(0,0) or V(128+32*(j%4),32*math.floor(j/4))
        obj.ImageRectSize=name=="logo" and V(128,128) or V(32,32)
    end
    return obj
end
function Window:animate(o,props,duration,after,delay)
    if self.dead then return end
    local old=self.motion[o]
    if old then self.motion[o]=nil old:Cancel() end
    local tween=Tweens:Create(o,TweenInfo.new(duration or .15,Enum.EasingStyle.Quart,Enum.EasingDirection.Out,0,false,delay or 0),props)
    self.motion[o]=tween
    tween.Completed:Once(function(state)
        if self.motion[o]~=tween then return end
        self.motion[o]=nil
        if not self.dead and state==Enum.PlaybackState.Completed and after then after() end
    end)
    tween:Play()
end
function Window:watch(signal,fn)
    table.insert(self.events,signal:Connect(fn))
end
function Window:paint(obj,fn)
    self.styles[obj]=fn
    fn(self,obj)
    obj.Destroying:Once(function() self.styles[obj]=nil end)
    return obj
end
function Window:SetAccent(c)
    if c=="Axiom" then c="Aetheris" end
    if type(c)=="string" then c=hex(Library.Themes[c] or c) end
    self.Accent=c
    self.Light=c:Lerp(white,.42)
    self.Deep=c:Lerp(black,(c.R==c.G and c.G==c.B) and .08 or .16)
    for obj,fn in self.styles do if obj.Parent then fn(self,obj) end end
    if self.current then
        local current=self.current
        local tab=(current.sub and current.sub.folded) and current.sub or current
        self:animate(tab.icon,{ImageColor3=white})
        for _,bind in self.binds do bind:render() end
    end
end
Window.SetTheme=Window.SetAccent
function Window:fill(o,subtle)
    local g=gradient(o,white,white,12)
    self:paint(g,function(w)
        g.Color=subtle and ColorSequence.new(side:Lerp(w.Accent,.07),side:Lerp(w.Accent,.015))
            or ColorSequence.new(w.Deep,w.Accent)
    end)
    return g
end
function Window:tint(o)
    return self:paint(o,function(w)
        if o:IsA("ImageLabel") then o.ImageColor3=w.Light else o.TextColor3=w.Light end
    end)
end
function Window:hover(btn,bg,normal,over)
    btn.MouseEnter:Connect(function() self:animate(bg,{BackgroundTransparency=over or .8}) end)
    btn.MouseLeave:Connect(function() self:animate(bg,{BackgroundTransparency=normal or 1}) end)
end
function Window:action(p,txt,style,ico,fn)
    local primary=style=="Primary"
    local danger=style=="Destructive"
    local contrast=style=="Confirm"
    local normal=contrast and ink or primary and hex("202020") or field
    local corner=(contrast or style=="Cancel") and 8 or 6
    local bg=frame(p,0,0,U(1,0,1,0),0,normal,corner)
    local border=stroke(bg,white,.975)
    local over=frame(bg,0,0,U(1,0,1,0),0,white,corner)
    over.BackgroundTransparency=1
    gradient(over,white,hex("555555"),90)
    if danger and not ico then ico="trash" end
    local color=contrast and base or danger and hex("F2BCBC") or ink
    local caption=label(bg,txt,0,0,U(1,ico and -36 or -12,1,0),0,14,color,"SemiBold","Center")
    caption.AnchorPoint=V(.5,.5)
    caption.Position=U(.5,ico and 10 or 0,.5,0)
    local glyph
    if ico then
        glyph=icon(self,bg,ico,0,0,15,color)
        glyph.AnchorPoint=V(1,.5)
        local function align()
            local half=math.ceil(caption.TextBounds.X/(2*self.scale.Scale*self.zoom.Scale))
            glyph.Position=U(.5,3-half,.5,0)
        end
        caption:GetPropertyChangedSignal("TextBounds"):Connect(align)
        align()
    end
    local b=hit(bg,fn)
    local function hover(on)
        self:animate(over,{BackgroundTransparency=on and .91 or 1},.13)
        self:animate(border,{Transparency=on and .88 or .975},.14)
        if glyph then self:animate(glyph,{Size=on and offset(17,17) or offset(15,15)},.16) end
    end
    b.MouseEnter:Connect(function() hover(true) end)
    b.MouseLeave:Connect(function() hover(false) end)
    b.InputBegan:Connect(function(i)
        if press(i) then self:animate(bg,{Position=offset(2,1),Size=U(1,-4,1,-2),BackgroundColor3=contrast and dim or hex("282828")},.075) end
    end)
    b.InputEnded:Connect(function(i)
        if press(i) then self:animate(bg,{Position=offset(0,0),Size=U(1,0,1,0),BackgroundColor3=normal},.17) end
    end)
    return bg
end

-- Transient UI lives above the scrolling content and uses viewport coordinates.
function Window:close()
    self.drag=nil
    if self.listening then
        local obj=self.listening
        self.listening=nil
        obj:render()
    end
    if self.popup then
        if self.popupClose then self.popupClose() self.popupClose=nil end
        local old=self.popup
        local pane=self.popupPanel
        self.popup=nil
        self.popupPanel=nil
        if pane and pane.Parent and not self.dead then
            old.Interactable=false
            old.Active=false
            pane.Active=false
            old.ZIndex=49
            if old.BackgroundTransparency<1 then self:animate(old,{BackgroundTransparency=1},.1) end
            self:animate(pane,{Size=offset(pane.Size.X.Offset,0)},.1,function() old:Destroy() end)
        else old:Destroy() end
    end
    self.tipOwner=nil
    self.tooltip.Visible=false
    self:updateCursor()
end
function Window:open(anchor,width,height,modal)
    self:close()
    local shield=hit(self.host)
    shield.InputBegan:Connect(function(i) if press(i) and not modal and shield:FindFirstChild("Frame") and not inside(shield.Frame,i.Position) then self:close() end end)
    shield.ZIndex=50
    self.popup=shield
    if modal then
        shield.BackgroundColor3=black
        self:animate(shield,{BackgroundTransparency=.40},.15)
    end
    local sz=self.host.AbsoluteSize
    local scale=math.max(.1,math.min(1,(sz.X-14)/width,(sz.Y-14)/height))
    local x,y=(sz.X-width*scale)/2,(sz.Y-height*scale)/2
    if anchor then
        local a=anchor.AbsolutePosition-self.host.AbsolutePosition
        x=a.X+anchor.AbsoluteSize.X-width*scale
        y=a.Y+anchor.AbsoluteSize.Y+6
        if y+height*scale>sz.Y-5 then y=a.Y-height*scale-6 end
    end
    local pop=frame(shield,math.clamp(x,5,math.max(5,sz.X-width*scale-5)),math.clamp(y,5,math.max(5,sz.Y-height*scale-5)),width,0,hex("0E0E0E"),modal and 13 or radius.popup)
    pop.Active=true
    pop.ClipsDescendants=true
    self.popupPanel=pop
    stroke(pop,modal and hex("303030") or edge)
    local zoom=new("UIScale",pop,{Scale=scale})
    if modal then
        pop.AnchorPoint=V(.5,.5)
        pop.Position=U(.5,0,.5,0)
        pop.Size=offset(width,height)
        zoom.Scale=scale*.94
        self:animate(zoom,{Scale=scale},.18)
        shield.Activated:Connect(function(input)
            if self.popupPanel==pop and input and press(input) and not inside(pop,input.Position) then self:close() end
        end)
    else
        self:animate(pop,{Size=offset(width,height)},.16)
    end
    return pop
end
function Window:Confirm(title,msg,fn,style,anchor,accept)
    if accept=="Unload" then
        local f=self:open(nil,272,116,true)
        local mark=frame(f,15,17,36,36,field,10)
        stroke(mark,white,.92)
        icon(self,mark,"logo",3,3,30)
        label(f,title.."?",63,14,196,22,16,ink,"Bold")
        label(f,"Run the script again to reopen it.",63,36,196,19,13,dim)
        frame(f,15,64,242,1,edge)
        self:action(frame(f,14,75,118,29),"Cancel","Cancel",nil,function()
            if self.popupPanel==f then self:close() end
        end)
        self:action(frame(f,140,75,118,29),accept,"Confirm",nil,function()
            if self.popupPanel~=f then return end
            self:close()
            invoke(fn)
        end)
        return
    end
    local detail=msg and msg~="" and msg~="Continue?"
    local width,height=detail and 252 or 214,detail and 111 or 78
    local f=self:open(anchor,width,height,false)
    if anchor then
        local scale=f.UIScale.Scale
        local x=anchor.AbsolutePosition.X-self.host.AbsolutePosition.X+(anchor.AbsoluteSize.X-width*scale)/2
        f.Position=offset(math.clamp(x,5,math.max(5,self.host.AbsoluteSize.X-width*scale-5)),f.Position.Y.Offset)
    end
    local question=detail and title or (title:sub(-1)=="?" and title or title.."?")
    label(f,question,12,8,width-24,22,14,ink,"SemiBold",detail and "Left" or "Center")
    if detail then label(f,msg,12,29,width-24,34,13,dim).TextWrapped=true end
    local buttonWidth=(width-28)/2
    self:action(frame(f,10,height-38,buttonWidth,28),"Cancel",nil,nil,function() self:close() end)
    self:action(frame(f,18+buttonWidth,height-38,buttonWidth,28),accept or "Confirm","Primary",nil,function()
        if self.popupPanel~=f then return end
        self:close()
        invoke(fn)
    end)
end
local function noop() end
function Window:SetNotifications(enabled)
    self.notifications=enabled==true
    if not self.notifications then
        for _,dismiss in table.clone(self.activeToasts) do dismiss() end
    end
end
function Window:Notify(title,msg,seconds)
    if self.dead or not self.notifications then return noop end
    local o=frame(self.toasts,0,0,276,66)
    local f=frame(o,290,0,276,66,hex("141414"),radius.popup)
    stroke(f)
    self:tint(icon(self,f,"info",13,14,18))
    label(f,title,40,6,224,22,15,ink,"SemiBold")
    label(f,msg,40,28,224,30,13,dim).TextWrapped=true
    local line=frame(f,12,63,252,2,white,2)
    self:fill(line)
    self:animate(f,{Position=offset(0,0)},.22)
    local duration=math.max(.3,seconds or 3)
    local function dismiss()
        if not self.activeToasts[o] then return end
        self.activeToasts[o]=nil
        local timer=self.motion[line]
        if timer then self.motion[line]=nil timer:Cancel() end
        if not self.dead and o.Parent then
            self:animate(f,{Position=offset(290,0)},.16,function() o:Destroy() end)
        end
    end
    self.activeToasts[o]=dismiss
    f.MouseEnter:Connect(function() self:updateCursor() end)
    hit(f,dismiss)
    self:animate(line,{Size=offset(0,2)},duration,dismiss)
    return dismiss
end
local function tipPosition(row,origin,sz,width,height,x)
    local a,b=row.AbsolutePosition-origin,row.AbsoluteSize
    local anchor=math.clamp(x,a.X,a.X+b.X)
    local left=math.floor(anchor+10)
    local top=a.Y+b.Y+6
    if left+width>sz.X-8 then
        left=math.floor(anchor-width-10)
    end
    if top+height>sz.Y-8 then
        top=a.Y-height-6
    end
    return math.clamp(math.floor(left),8,sz.X-width-8),math.clamp(math.floor(top),8,sz.Y-height-8)
end

function Window:tip(o,txt)
    if not txt or txt=="" then return end
    local hoverX
    local function leave()
        if self.tipOwner~=o or self.dead then return end
        self.tipOwner=nil
        self.tooltip.Visible=false
    end
    o.MouseMoved:Connect(function(x)
        if self.tipOwner==o then hoverX=x end
    end)
    o.MouseEnter:Connect(function(xAtEnter)
        hoverX=xAtEnter
        if self.dead or self.popup or not self.visible or self.minimized then return end
        local t=self.tooltip
        t.Visible=false
        self.tipOwner=o
        local ticket={}
        self.tipTicket=ticket
        local function current()
            return not self.dead and self.tipOwner==o and self.tipTicket==ticket
                and self.visible and not self.minimized and not self.popup and o.Visible and o.Parent
        end
        task.delay(.23,function()
            if not current() then return end
            local sz=self.host.AbsoluteSize
            if sz.X<64 or sz.Y<48 then return end
            local limit=math.min(244,math.floor(sz.X)-40)
            local params=Instance.new("GetTextBoundsParams")
            params.Text=tostring(txt)
            params.Font=self.tipText.FontFace
            params.Size=self.tipText.TextSize
            params.Width=limit
            local service=game:GetService("TextService")
            local ok,bounds=pcall(service.GetTextBoundsAsync,service,params)
            params:Destroy()
            if not current() then return end
            if not ok then
                bounds=service:GetTextSize(tostring(txt),14,Enum.Font.GothamMedium,V(limit,10000))
            end
            local width=math.min(limit,math.ceil(bounds.X)+3)+24
            local height=math.min(sz.Y-16,math.max(30,math.ceil(bounds.Y)+16))
            local origin=self.host.AbsolutePosition
            local anchorX=hoverX or (o.AbsolutePosition.X+o.AbsoluteSize.X/2)
            local x,y=tipPosition(o,origin,sz,width,height,anchorX-origin.X)
            x,y=x-4,y-4
            self.tipText.Text=tostring(txt)
            t.Size=offset(width+8,height+8)
            t.Position=offset(x,y+3)
            t.GroupTransparency=1
            t.Visible=true
            self:animate(t,{GroupTransparency=0,Position=offset(x,y)},.14)
        end)
    end)
    o.MouseLeave:Connect(leave)
    o:GetPropertyChangedSignal("AbsolutePosition"):Connect(leave)
    o:GetPropertyChangedSignal("Visible"):Connect(leave)
    o.Destroying:Connect(leave)
end

local function clamp(v,a,b)
    v=tonumber(v)
    if not v or v~=v then return a end
    return math.clamp(v,a,b)
end
function Control:OnChanged(fn)
    self.opts.Callback=fn
    return self
end
function Control:Get() return self.Value,self.Alpha or self.Index end
function Control:SetValue(value,extra,silent)
    if self.normalize then value,extra=self:normalize(value,extra) end
    local changed=self.Value~=value or (self.kind=="color" and self.Alpha~=extra)
    self.Value=value
    if self.kind=="color" then self.Alpha=extra self.w.Flags[self.id.."_alpha"]=extra end
    if self.kind=="combo" then self.Index=extra end
    self.w.Flags[self.id]=value
    if self.Binder then self.Binder.Active=value self.Binder:render() end
    if self.render then self:render() end
    if changed and not silent then invoke(self.opts.Callback,value,extra) end
    return self
end
Control.Set=Control.SetValue
function Control:SetVisible(v)
    self.visible=v
    self.node.Visible=v
    self.w:close()
    if self.inline then self.owner:arrange() else self.section:layout() end
    return self
end
function Control:SetDisabled(v)
    self.disabled=v
    self.node.Interactable=not v
    self.mask.Visible=v
    self.w:close()
    for _,k in self.w.binds do if k==self or k.owner==self then k:activate(not v and k.Mode=="Always") end end
    return self
end
function Control:arrange()
    local x=0
    for _,child in self.extras do
        if child.visible then
            right(child.node,x,0)
            x+=child.width+7
        end
    end
    self.main.Size=U(1,-x,1,0)
end
local function control(sec,id,opt,kind,height,owner,width)
    local w=sec.w
    w.uid+=1
    id=id or ("@"..w.uid)
    assert(not w.Options[id],"Duplicate Aetheris ID: "..id)
    local node=frame(owner and owner.node or sec.body,0,0,U(owner and 0 or 1,owner and width or 0,0,height))
    node.Name=id
    local mask=frame(node,0,0,U(1,0,1,0),0,hex("101010"),radius.control)
    mask.BackgroundTransparency=.42
    mask.ZIndex=20
    mask.Visible=false
    local c=setmetatable({w=w,section=sec,opts=opt,kind=kind,id=id,height=height,node=node,mask=mask,
        visible=true,owner=owner,inline=owner~=nil,width=width,extras={}},Control)
    w.Options[id]=c
    if owner then table.insert(owner.extras,c) owner:arrange()
    else
        table.insert(sec.rows,c)
        sec.lastItem=c
        sec:layout(c)
    end
    w:tip(node,opt.Tooltip)
    if opt.Visible==false then c:SetVisible(false) end
    if opt.Disabled then c:SetDisabled(true) end
    return c
end
-- Rounded falloff behind bright controls. No external textures or per-frame loops.
local falloff={.070,.062,.050,.041,.029,.020,.013,.008}
local function glow(w,source,radius,amount)
    local layers={}
    for i,spread in {1,2,3,4,5,6,7,9} do
        local pad=spread*2
        local f=frame(source,-spread,-spread,U(1,pad,1,pad),0,w.Accent,radius+spread)
        f.ZIndex=0
        f.BackgroundTransparency=1
        layers[i]=f
    end
    local function sync()
        local strength=amount*(1-source.BackgroundTransparency)
        for i,f in layers do
            f.BackgroundTransparency=1-strength*falloff[i]
        end
    end
    w:paint(source,function(win)
        for _,f in layers do f.BackgroundColor3=win.Accent end
    end)
    source:GetPropertyChangedSignal("BackgroundTransparency"):Connect(sync)
    sync()
end
function Section:AddToggle(id,o)
    local c=control(self,id,o,"checkbox",25)
    local w=c.w
    local main=frame(c.node,0,0,U(1,0,1,0))
    c.main=main
    local bg=frame(main,0,4,16,16,field,4)
    local border=stroke(bg,hex("1E1E1E"))
    local fill=frame(bg,0,0,16,16,white,4)
    fill.BackgroundTransparency=1
    local lit=false
    w:fill(fill)
    local mark=icon(w,bg,"check",2,2,14,black)
    mark.AnchorPoint=V(.5,.5)
    mark.Position=U(.5,0,.5,0)
    local text=label(main,o.Text or id,25,0,U(1,-25,1,0),0,14,ink)
    local function toggle()
        if c.Binder and c.Binder.Mode=="Always" then return end
        c:SetValue(not c.Value)
    end
    local b=hit(main,toggle)
    b.MouseEnter:Connect(function() w:animate(border,{Color=c.Value and white or hex("555555")}) end)
    b.MouseLeave:Connect(function() w:animate(border,{Color=c.Value and w.Accent or hex("1E1E1E")}) end)
    function c:Toggle() toggle() end
    function c:normalize(v) return v==true end
    function c:render()
        local n=self.Value and 12 or 0
        if self.Value and not lit then glow(w,fill,4,1.32) lit=true end
        w:animate(mark,{Size=offset(n,n),Rotation=self.Value and 0 or -32,ImageTransparency=self.Value and 0 or 1},.19)
        w:animate(fill,{BackgroundTransparency=self.Value and 0 or 1})
        w:animate(text,{TextColor3=self.Value and ink or hex("DDDDDD")})
        w:animate(border,{Color=self.Value and w.Deep or hex("202020"),Transparency=self.Value and .72 or .1})
    end
    w:paint(bg,function(win)
        local color=win.Accent.G>.62 and hex("353535") or white
        if mark:IsA("ImageLabel") then mark.ImageColor3=color else mark.TextColor3=color end
        c:render()
    end)
    c:SetValue(o.Default,nil,true)
    if o.Keybind then c:AddKeybind(o.Keybind.Id or id.."_key",o.Keybind) end
    if o.Color then c:AddColorPicker(id.."_color",{Default=o.Color}) end
    return c
end
function Control:AddKeybind(id,o) self.Binder=self.section:AddKeybind(id,o,self) return self.Binder end
function Control:AddColorPicker(id,o)
    self.Colors=self.Colors or {}
    local c=self.section:AddColorPicker(id,o,self)
    table.insert(self.Colors,c)
    return c
end
function Control:SetColor(v,a,i) self.Colors[i or 1]:SetValue(v,a) end
function Control:SetKey(v) self.Binder:SetValue(v) end
local function track(p,y,height)
    return frame(p,0,y,U(1,0,0,height),0,hex("1D1D1D"),3)
end
local function drag(w,obj,fn)
    local function move(pos)
        local delta=V(pos.X,pos.Y)-obj.AbsolutePosition
        fn(clamp(delta.X/math.max(1,obj.AbsoluteSize.X),0,1),clamp(delta.Y/math.max(1,obj.AbsoluteSize.Y),0,1))
    end
    obj.Active=true
    obj.InputBegan:Connect(function(i)
        if press(i) then w.drag={i,move} move(i.Position) end
    end)
end
function Section:AddSlider(id,o)
    local c=control(self,id,o,"slider",40)
    local w=c.w
    local lo,hi=o.Min or 0,o.Max or 100
    assert(hi>=lo,"Slider maximum below minimum")
    local step=o.Increment or o.Step or 10^-(o.Rounding or 0)
    assert(step>0,"Slider increment must be positive")
    local places=o.Rounding or #(tostring(step):match("%.(%d+)") or "")
    local format=o.Format or ("%."..math.min(places,8).."f")
    local valueText=function(value)
        return (o.Prefix or "")..string.format(format,value)..(o.Suffix or "")
    end
    local measure=game:GetService("TextService")
    local minimum=measure:GetTextSize(valueText(lo),13,Enum.Font.BuilderSansMedium,V(10000,1000)).X
    local maximum=measure:GetTextSize(valueText(hi),13,Enum.Font.BuilderSansMedium,V(10000,1000)).X
    local valueWidth=math.clamp(math.ceil(math.max(minimum,maximum))+18,56,144)
    label(c.node,o.Text or id,0,0,U(1,-valueWidth-12,0,20),0,14)
    local b,bg=inputField(c.node,"",0,0,valueWidth,18,w,5)
    right(bg,0,0)
    b.Size=U(1,-10,1,0)
    b.TextXAlignment=Enum.TextXAlignment.Center
    b.TextSize=13
    b.TextColor3=dim
    local rail=frame(c.node,0,19,U(1,0,0,21))
    local bar=track(rail,8,6)
    bar.BackgroundColor3=field
    local filled=track(bar,0,6)
    filled.BackgroundColor3=white
    w:fill(filled)
    glow(w,filled,3,.80)
    local knob=frame(filled,0,0,12,12,ink,7)
    knob.AnchorPoint=V(.5,.5)
    stroke(knob,black,.88)
    local function expand(on)
        w:animate(knob,{Size=on and offset(15,15) or offset(12,12)},.13)
        w:animate(b,{TextColor3=on and ink or dim},.13)
    end
    rail.MouseEnter:Connect(function() expand(true) end)
    rail.MouseLeave:Connect(function() expand(false) end)
    function c:normalize(v)
        v=clamp(v,lo,hi)
        return v==hi and hi or clamp(lo+math.round((v-lo)/step)*step,lo,hi)
    end
    function c:render()
        local t=hi==lo and 0 or (self.Value-lo)/(hi-lo)
        w:animate(filled,{Size=U(t,0,1,0),BackgroundTransparency=t>0 and 0 or 1},.095)
        knob.Position=U(1,0,.5,0)
        b.Text=valueText(self.Value)
    end
    drag(w,rail,function(t) c:SetValue(lo+(hi-lo)*t) end)
    b.Focused:Connect(function() b.Text=tostring(c.Value) end)
    b.FocusLost:Connect(function() c:SetValue(tonumber(b.Text) or c.Value) end)
    return c:SetValue(o.Default or lo,nil,true)
end
function Section:AddInput(id,o)
    local c=control(self,id,o,"text",51)
    label(c.node,o.Text or id,0,0,U(1,0,0,21),0,14)
    local b,bg,line=inputField(c.node,o.Placeholder or "",0,21,U(1,0,0,26),0,c.w,o.Icon and 32 or 10)
    if o.Icon then icon(c.w,bg,o.Icon,9,6,14,dim) end
    function c:render() b.Text=self.Value end
    function c:normalize(v)
        v=tostring(v or "")
        if o.Validate and not o.Validate(v) then
            self.w:animate(line,{Color=self.w.Light,Transparency=.22})
            return self.Value or ""
        end
        return v
    end
    b.FocusLost:Connect(function() c:SetValue(b.Text) end)
    return c:SetValue(o.Default or "",nil,true)
end
function Section:AddButton(o)
    local c=control(self,o.Id,o,"button",32)
    function c:Press()
        if self.disabled then return end
        if o.Confirm then self.w:Confirm(o.Text,type(o.Confirm)=="string" and o.Confirm or nil,o.Callback,o.Style,self.node,o.ConfirmText)
        else invoke(o.Callback) end
    end
    self.w:action(frame(c.node,0,2,U(1,0,0,28)),o.Text,o.Style,o.Icon,function() c:Press() end)
    return c
end

function Section:AddDropdown(id,o)
    local c=control(self,id,o,o.Multi and "multi" or "combo",51)
    local w=c.w
    label(c.node,o.Text or id,0,0,U(1,0,0,21),0,14)
    local bg=frame(c.node,0,21,U(1,0,0,26),0,field,6)
    local line=stroke(bg,edge,.73)
    local title=label(bg,"",8,0,U(1,-32,1,0),0,14)
    local chevron=right(icon(w,bg,"down",0,6,15,muted),7,6)
    local function highlight(on)
        w:animate(bg,{BackgroundColor3=on and hex("222222") or field},.12)
        w:animate(title,{Position=offset(on and 10 or 8,0)},.13)
    end
    bg.MouseEnter:Connect(function() highlight(true) end)
    bg.MouseLeave:Connect(function() if not c.refresh then highlight(false) end end)
    function c:normalize(v)
        if o.Multi then
            local result={}
            for _,s in self.Values do
                if type(v)=="table" and (table.find(v,s) or v[s]==true) then table.insert(result,s) end
            end
            return result
        end
        if type(v)=="number" then v=self.Values[v] end
        local index=table.find(self.Values,v)
        if not index and not o.AllowNull then index=1 end
        return self.Values[index],index
    end
    function c:render()
        local value=o.Multi and table.concat(self.Value,", ") or self.Value
        title.Text=value and value~="" and value or o.Placeholder or "None"
        title.TextColor3=(value and value~="") and ink or dim
        if self.refresh then self.refresh() end
    end
    function c:SetItems(items,selected,silent)
        if self.refresh then w:close() end
        self.Values={}
        local unique={}
        for _,item in items do
            local s=tostring(item)
            if not unique[s] then unique[s]=true table.insert(self.Values,s) end
        end
        return self:SetValue(selected or self.Value,nil,silent)
    end
    c.SetValues=c.SetItems
    function c:GetItems() return table.clone(self.Values) end
    function c:Open()
        if self.disabled then return end
        local width=math.max(180,math.floor(bg.AbsoluteSize.X))
        local count=math.clamp(#self.Values,1,8)
        local rowHeight=24
        local pop=w:open(bg,width,39+count*rowHeight)
        pop.BackgroundColor3=field
        highlight(true)
        w:animate(chevron,{Rotation=180})
        w:animate(line,{Color=hex("535353")})
        local query,queryFrame=inputField(pop,"search...",4,4,width-8,27,w,27)
        queryFrame.BackgroundColor3=side
        icon(w,query.Parent,"search",8,7,13,muted)
        local list=scroll(pop,4,35,offset(width-8,count*rowHeight))
        local matches={}
        local pool={}
        local none=label(list,"No matches",8,0,width-32,rowHeight,13,muted)
        local function refresh()
            if not list.Parent then return end
            local first=math.floor(list.CanvasPosition.Y/rowHeight)
            none.Visible=#matches==0
            for i,row in pool do
                local item=matches[first+i]
                row.value=item
                row.bg.Visible=item~=nil
                if item then
                    row.bg.Position=offset(0,(first+i-1)*rowHeight)
                    row.text.Text=item
                    local on=(o.Multi and table.find(c.Value,item)) or c.Value==item
                    if on and not row.check.Visible then
                        row.check.Size=offset(7,7)
                        w:animate(row.check,{Size=offset(14,14)},.16)
                    end
                    row.check.Visible=not not on
                    row.bg.BackgroundTransparency=on and .65 or 1
                    row.text.TextColor3=on and white or hex("E3E3E3")
                end
            end
        end
        for index=1,count+1 do
            local row={}
            row.bg=frame(list,0,0,width-12,rowHeight,white,4)
            w:fill(row.bg,true)
            row.text=label(row.bg,"",8,0,width-50,rowHeight,14,ink,"Medium")
            row.text.TextTransparency=1
            w:animate(row.text,{TextTransparency=0},.13,nil,(index-1)*.015)
            row.check=w:tint(right(icon(w,row.bg,"check",0,5,14),7,5))
            local hover=frame(row.bg,0,0,U(1,0,1,0),0,white,radius.control)
            hover.BackgroundTransparency=1
            local button=hit(row.bg,function()
                if not row.value then return end
                if o.Multi then
                    local t=table.clone(c.Value)
                    local index=table.find(t,row.value)
                    if index then table.remove(t,index) else table.insert(t,row.value) end
                    c:SetValue(t)
                else
                    w:close()
                    c:SetValue(row.value)
                end
            end)
            w:hover(button,hover,1,.955)
            table.insert(pool,row)
        end
        local function filter()
            table.clear(matches)
            for _,item in c.Values do
                if item:lower():find(query.Text:lower(),1,true) then table.insert(matches,item) end
            end
            list.CanvasPosition=V(0,0)
            list.CanvasSize=offset(0,#matches*rowHeight)
            refresh()
        end
        self.refresh=refresh
        query:GetPropertyChangedSignal("Text"):Connect(filter)
        list:GetPropertyChangedSignal("CanvasPosition"):Connect(refresh)
        w.popupClose=function()
            c.refresh=nil
            highlight(false)
            w:animate(chevron,{Rotation=0})
            w:animate(line,{Color=edge,Transparency=.73})
        end
        filter()
    end
    hit(bg,function() c:Open() end)
    return c:SetItems(o.Values or {},o.Default,true)
end

local function chip(c,width)
    if not c.inline then label(c.node,c.opts.Text or c.id,0,0,U(1,-width-8,1,0),0,14) end
    local f=right(frame(c.node,0,2,width,22,field,radius.control),0,2)
    stroke(f,edge,.65)
    return f
end
function Section:AddColorPicker(id,o,owner)
    local c=control(self,id,o,"color",28,owner,35)
    local w=c.w
    local bg=chip(c,35)
    local preview=frame(bg,3,3,29,16,white,radius.control)
    function c:normalize(v,a)
        if type(v)=="string" then v=hex(v) end
        return v or white,clamp(a or self.Alpha or 1,0,1)
    end
    function c:render()
        preview.BackgroundColor3=self.Value
        preview.BackgroundTransparency=1-self.Alpha
        if self.sync then self.sync() end
    end
    function c:Open()
        if self.disabled then return end
        local p=w:open(bg,252,268)
        local h,s,v=self.Value:ToHSV()
        local sv=frame(p,13,13,226,125,white,radius.control)
        local a=gradient(sv,white,white,0)
        local shade=frame(sv,0,0,226,125,black,radius.control)
        gradient(shade,white,white).Transparency=NumberSequence.new(1,0)
        local function cursor(parent)
            local ring=frame(parent,0,0,11,11,nil,9)
            ring.AnchorPoint=V(.5,.5)
            local l=stroke(ring,white)
            l.Thickness=2
            return ring
        end
        local dot=cursor(sv)
        local hue=frame(p,13,151,226,10,white,radius.control)
        local keys={}
        for i=0,6 do table.insert(keys,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1))) end
        new("UIGradient",hue,{Color=ColorSequence.new(keys)})
        local hueDot=cursor(hue)
        local alpha=frame(p,13,174,226,10,white,radius.control)
        local opacity=gradient(alpha,field,white,0)
        local alphaDot=cursor(alpha)
        local swatch=frame(p,13,198,32,26,white,radius.control)
        local code=inputField(p,"HEX",53,198,102,26,w)
        local percent=label(p,"",160,198,79,26,13,dim,"Medium","Right")
        local rgb={}
        for i,k in {"R","G","B"} do
            local entry,panel=inputField(p,"0",13+(i-1)*78,231,70,25,w,24)
            label(panel,k,7,0,15,25,12,muted)
            rgb[i]=entry
        end
        local editing=false
        local function sync()
            if not editing then h,s,v=c.Value:ToHSV() end
            a.Color=ColorSequence.new(white,Color3.fromHSV(h,1,1))
            dot.Position=U(s,0,1-v,0)
            hueDot.Position=U(h,0,.5,0)
            alphaDot.Position=U(c.Alpha,0,.5,0)
            opacity.Color=ColorSequence.new(field,c.Value)
            swatch.BackgroundColor3=c.Value
            code.Text="#"..c.Value:ToHex():upper()
            percent.Text=math.round(c.Alpha*100).."% alpha"
            for i,n in {c.Value.R,c.Value.G,c.Value.B} do rgb[i].Text=tostring(math.round(n*255)) end
        end
        c.sync=sync
        w.popupClose=function() c.sync=nil end
        local function change(t)
            editing=true
            c:SetValue(Color3.fromHSV(h,s,v),t or c.Alpha)
            editing=false
        end
        drag(w,sv,function(x,y) s=x v=1-y change() end)
        drag(w,hue,function(x) h=x change() end)
        drag(w,alpha,change)
        code.FocusLost:Connect(function()
            local str=code.Text:match("^#?(%x%x%x%x%x%x)$")
            if str then c:SetValue(hex(str)) else sync() end
        end)
        for _,entry in rgb do
            entry.FocusLost:Connect(function()
                local function channel(i) return clamp(rgb[i].Text,0,255) end
                c:SetValue(Color3.fromRGB(channel(1),channel(2),channel(3)))
            end)
        end
        sync()
    end
    hit(bg,function() c:Open() end)
    return c:SetValue(o.Default or w.Accent,o.Alpha or 1,true)
end
local function keyName(k)
    return k and k.Name:gsub("MouseButton","M"):gsub("Left","L"):gsub("Right","R") or "None"
end
local function bindKey(i)
    if i.UserInputType==Enum.UserInputType.Keyboard then return i.KeyCode end
    if i.UserInputType.Name:match("^MouseButton") then return i.UserInputType end
end
-- Floating keybind tray. Rows follow assigned keys and the same state as their controls.
local function trayRow(w,action)
    local row=frame(w.keyList,0,0,U(1,-2,0,25),0,hex("111111"),2)
    local key=label(row,"",2,0,25,25,13,ink,"Bold","Center")
    local name=label(row,action,31,0,U(1,-68,1,0),0,13,dim)
    local state=right(label(row,"",0,0,28,25,12,muted,"SemiBold","Right"),7,0)
    local function update(binding,on)
        local text=keyName(binding)
        local width=math.clamp(6+6*#text,43,77)
        key.Size=offset(width,25)
        key.Text=text
        name.Position=offset(width+6,0)
        name.Size=U(1,-width-43,1,0)
        state.Text=on and "On" or "Off"
        state.TextColor3=on and white or muted
        name.TextColor3=on and ink or dim
    end
    return {node=row,update=update}
end
function Window:layoutKeys()
    local y=0
    local function place(row,visible)
        row.node.Visible=visible
        if visible then
            row.node.Position=offset(0,y)
            y+=28
        end
    end
    for _,binding in self.binds do
        if binding.trayRow then
            place(binding.trayRow,binding.Value~=nil and binding.Value~=self.key and binding.Mode~="Always")
        end
    end
    local empty=y==0
    self.emptyKeys.Visible=empty
    self.keyList.Visible=not empty
    local height=empty and 24 or math.min(y,math.max(28,self.host.AbsoluteSize.Y-70))
    self.keys.Size=offset(194,38+height)
    self.keyList.CanvasSize=offset(0,y)
    self.keys.Visible=self.showKeys
end
local function uptime(seconds)
    if seconds<60 then return seconds.."s up",1 end
    local minutes=math.floor(seconds/60)
    if minutes<60 then return minutes.."m up",60-seconds%60 end
    return string.format("%dh %02dm up",math.floor(minutes/60),minutes%60),60-seconds%60
end

function Window:ShowWatermark(visible)
    self.watermarkEnabled=visible
    visible=visible and not (self.strip and self.visible and not self.minimized)
    if self.badgeTimer then task.cancel(self.badgeTimer) self.badgeTimer=nil end
    self.badge.Visible=visible
    if not visible or self.dead then return end
    local function refresh()
        self.badgeTimer=nil
        if self.dead or not self.badge.Visible then return end
        local age=os.clock()-self.startedAt
        local text,delay=uptime(math.floor(age))
        self.badgeTime.Text=text
        self.badgeTimer=task.delay(math.max(.05,delay-age%1),refresh)
    end
    refresh()
end

-- Draw behind an opaque face so the halo never washes out the text.
local function overlayGlow(holder,r)
    for i,spread in ipairs({1,2,3,5,7,10,13}) do
        local ring=frame(holder,-spread,-spread,U(1,spread*2,1,spread*2),0,white,r+spread)
        ring.BackgroundTransparency=1-.085*(1-i/8)^1.4
        ring.Interactable=false
        ring.ZIndex=0
    end
end

local function createWatermark(w,title,enabled)
    local badge=frame(w.host,0,0,182,34)
    badge.Name="SessionWatermark"
    badge.AnchorPoint=V(.5,0)
    badge.Position=U(.5,0,0,24)
    badge.ZIndex=2
    overlayGlow(badge,17)
    local pill=frame(badge,0,0,U(1,0,1,0),0,white,17)
    pill.ZIndex=2
    gradient(pill,hex("111111"),hex("040404"))
    local rim=stroke(pill,hex("404040"),.2)
    icon(w,pill,"logo",9,5,24)
    local name=label(pill,title,39,0,138,34,14,white,"Bold")
    local dot=frame(pill,100,15,4,4,dim,2)
    local clock=label(pill,"",112,0,128,34,13,dim,"Medium")
    right(frame(pill,0,0,1,14,hex("303030")),36,10)
    local expand=right(frame(pill,0,0,26,26,white,13),6,4)
    expand.BackgroundTransparency=1
    local corners=frame(expand,0,0,12,12)
    corners.AnchorPoint=V(.5,.5)
    corners.Position=U(.5,0,.5,0)
    for _,x in ipairs({0,1}) do
        for _,y in ipairs({0,1}) do
            for _,size in ipairs({V(5,1.5),V(1.5,5)}) do
                local line=frame(corners,0,0,size.X,size.Y,ink,1)
                line.AnchorPoint=V(x,y)
                line.Position=U(x,0,y,0)
            end
        end
    end
    local open=hit(pill,function() w:Expand() end)
    open.Name="ExpandMenu"
    local light=frame(pill,0,0,U(1,0,1,0),0,white,17)
    light.BackgroundTransparency=1
    light.Interactable=false
    light.ZIndex=0
    local pulse=Tweens:Create(light,TweenInfo.new(.82,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
        {BackgroundTransparency=.86})
    w.badgePulse=pulse
    local hovering=false
    local function hover(on)
        if hovering==on or w.dead then return end
        hovering=on
        if on then
            light.BackgroundTransparency=.96
            pulse:Play()
        else
            pulse:Cancel()
            light.BackgroundTransparency=1
        end
        w:animate(expand,{BackgroundTransparency=on and .91 or 1},.14)
        w:animate(corners,{Size=on and offset(14,14) or offset(12,12)},.14)
        w:animate(rim,{Color=on and hex("BBBBBB") or hex("404040")},.14)
    end
    open.MouseEnter:Connect(function() hover(true) w:updateCursor() end)
    w:watch(Input.WindowFocusReleased,function() hover(false) end)
    w.gui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if not w.gui.Enabled then hover(false) end
    end)
    open.MouseLeave:Connect(function() hover(false) end)
    badge:GetPropertyChangedSignal("Visible"):Connect(function()
        if not badge.Visible then hover(false) end
    end)
    local function fit()
        local width=math.clamp(math.ceil(name.TextBounds.X),1,138)
        local tw=math.max(30,math.ceil(clock.TextBounds.X))
        dot.Position=offset(39+width+9,14)
        clock.Position=offset(39+width+21,0)
        badge.Size=offset(39+width+21+tw+48,34)
    end
    name:GetPropertyChangedSignal("TextBounds"):Connect(fit)
    clock:GetPropertyChangedSignal("TextBounds"):Connect(fit)
    w.badge,w.badgeTime=badge,clock
    w:ShowWatermark(enabled)
    fit()
end

local function createFooter(w,main,o)
    local footer=frame(main,0,0,0,27,hex("070707"))
    w.footer=footer
    footer.Name="Footer"
    frame(footer,0,0,U(1,0,0,1),0,hex("1C1C1C"))
    local gameName=label(footer,o.GameName or (game.PlaceId==0 and "Studio" or "Roblox"),12,1,U(.5,-83,0,26),0,12,dim)
    local invite=label(footer,o.FooterText or "discord.gg/aetherishub",0,1,140,26,12,dim,"Medium","Center")
    invite.AnchorPoint=V(.5,0)
    invite.Position=U(.5,0,0,1)
    local date=right(label(footer,"",0,0,75,26,12,dim,"Medium","Right"),12,1)
    local function updateDate()
        w.dateTimer=nil
        if w.dead then return end
        local now=DateTime.now()
        local t=now:ToLocalTime()
        date.Text=now:FormatLocalTime("MM/DD/YY","en-us")
        local remaining=86400-(t.Hour*3600+t.Minute*60+t.Second)
        w.dateTimer=task.delay(math.clamp(remaining,1,3600),updateDate)
    end
    updateDate()
    w:watch(Input.WindowFocused,function()
        if w.dateTimer then task.cancel(w.dateTimer) end
        updateDate()
    end)
    if not o.GameName and game.PlaceId~=0 then
        task.spawn(function()
            local ok,info=pcall(function()
                return game:GetService("MarketplaceService"):GetProductInfoAsync(game.PlaceId,Enum.InfoType.Asset)
            end)
            if not w.dead and ok and info and info.Name then
                gameName.Text=info.Name
                w:tip(gameName,info.Name)
            end
        end)
    end
end

local function createKeyTray(w,enabled)
    w.keys=frame(w.host,0,0,194,38)
    w.keys.Name="KeybindTray"
    w.keys.AnchorPoint=V(0,.5)
    w.keys.Position=U(0,14,.5,0)
    w.keys.ZIndex=2
    w.keys.MouseEnter:Connect(function() w:updateCursor() end)
    overlayGlow(w.keys,radius.popup)
    local faceplate=frame(w.keys,0,0,U(1,0,1,0),0,base,radius.popup)
    stroke(faceplate,hex("343434"),.15)
    icon(w,faceplate,"zap",12,8,16,ink)
    label(faceplate,"Keybinds",35,0,147,32,14,ink,"SemiBold")
    w.keyList=scroll(faceplate,5,33,U(1,-8,1,-37))
    w.emptyKeys=label(faceplate,"No binds active",12,32,170,26,13,muted)
    w.showKeys=enabled
    w:layoutKeys()
end
function Section:AddKeybind(id,o,owner)
    local c=control(self,id,o,"keybind",28,owner,68)
    local w=c.w
    local chipBg=chip(c,68)
    local text=label(chipBg,"",0,0,44,22,12,ink,"SemiBold","Center")
    local menu=frame(chipBg,44,0,24,22)
    local arrow=icon(w,menu,"down",5,4,14,dim)
    -- Only opted-in feature bindings can appear in the tray.
    if o.ShowInTray==true then
        c.trayRow=trayRow(w,o.TrayText or o.Text or (owner and owner.opts.Text) or id)
    end
    table.insert(w.binds,c)
    function c:render()
        text.Text=w.listening==self and "..." or keyName(self.Value)
        local listening=w.listening==self
        local light= listening and w.Deep.G>.55
        text.TextColor3=light and black or ink
        arrow.ImageColor3=light and black or dim
        w:animate(chipBg,{BackgroundColor3=listening and w.Deep or field})
        if self.trayRow then
            self.trayRow.update(self.Value,self.Active)
            if self.trayKey~=self.Value or self.trayMode~=self.Mode then
                self.trayKey,self.trayMode=self.Value,self.Mode
                w:layoutKeys()
            end
        end
    end
    function c:activate(active)
        if self.disabled or (owner and owner.disabled) then active=false end
        if self.Active==active and (not owner or owner.Value==active) then return end
        self.Active=active
        if owner and owner.Value~=active then owner:SetValue(active) end
        self:render()
        invoke(o.Changed,active)
    end
    function c:SetMode(mode)
        self.Mode=({["On Hotkey"]="Hold",["Always On"]="Always"})[mode] or mode
        if self.Mode~="Always" and self.Mode~="Hold" then self.Mode="Toggle" end
        self:activate(self.Mode=="Always" or (self.Mode=="Toggle" and owner~=nil and owner.Value))
        self:render()
    end
    function c:GetMode() return self.Mode end
    function c:Listen() w:close() w.listening=self self:render() end
    hit(text,function() c:Listen() end)
    hit(menu,function()
        local popup=w:open(chipBg,140,110)
        for i,mode in {"Toggle","Hold","Always"} do
            local row=frame(popup,6,6+(i-1)*33,128,30)
            w:action(row,mode,c.Mode==mode and "Primary" or nil,nil,function() w:close() c:SetMode(mode) end)
        end
    end)
    c.Mode="Toggle"
    c:SetValue(o.Default or o.Key,nil,true)
    c:SetMode(o.Mode or "Toggle")
    return c
end

function Section:AddReadout(id,o)
    local c=control(self,id,o,"readout",24)
    local split=math.clamp(o.Split or .43,.25,.7)
    label(c.node,o.Text or id,0,0,U(split,-3,1,0),0,14,muted)
    local value=label(c.node,"",0,0,U(1-split,-3,1,0),0,14,ink,"SemiBold","Right")
    value.Position=U(split,3,0,0)
    function c:render()
        value.Text=tostring(self.Value or "—")
    end
    return c:SetValue(o.Default,nil,true)
end
function Section:AddLabel(str)
    local o=type(str)=="table" and str or {Text=str}
    local c=control(self,o.Id,o,"label",25)
    local text=label(c.node,"",0,0,U(1,0,1,0),0,14,o.Color or dim)
    function c:render() text.Text=tostring(self.Value) end
    return c:SetValue(o.Text,nil,true)
end
function Section:AddDivider()
    local c=control(self,nil,{},"divider",13)
    frame(c.node,0,6,U(1,0,0,1),0,edge)
    return c
end
function Section:AddParagraph(o)
    local c=control(self,o.Id,o,"paragraph",48)
    label(c.node,o.Title or "",0,0,U(1,0,0,23),0,14,ink,"SemiBold")
    local txt=label(c.node,"",0,24,U(1,0,0,0),0,14,dim)
    txt.TextWrapped=true
    txt.TextTruncate=Enum.TextTruncate.None
    local generation=0
    local function resize()
        generation+=1
        local ticket=generation
        task.defer(function()
            if ticket~=generation or self.w.dead then return end
            local params=Instance.new("GetTextBoundsParams")
            params.Text=txt.Text
            params.Font=txt.FontFace
            params.Size=txt.TextSize
            params.Width=math.max(10,math.floor(txt.AbsoluteSize.X/self.w.scale.Scale)-3)
            local bounds=game:GetService("TextService"):GetTextBoundsAsync(params)
            params:Destroy()
            if ticket~=generation or self.w.dead then return end
            local h=math.ceil(bounds.Y)+6
            txt.Size=U(1,0,0,h)
            c.height=h+32
            self:layout()
        end)
    end
    local lastWidth
    txt:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if lastWidth~=txt.AbsoluteSize.X then lastWidth=txt.AbsoluteSize.X resize() end
    end)
    function c:render() txt.Text=self.Value resize() end
    return c:SetValue(o.Text,nil,true)
end
function Section:AddStatus(o)
    local c=control(self,o.Id,o,"status",27)
    local dot=frame(c.node,1,10,7,7,o.Color or ink,5)
    local t=label(c.node,"",17,0,U(1,-17,1,0),0,14,dim)
    function c:render() t.Text=self.Value end
    function c:SetStatus(v,color) dot.BackgroundColor3=color or dot.BackgroundColor3 self:SetValue(v) end
    return c:SetValue(o.Text,nil,true)
end
function Section:AddProgress(o)
    local c=control(self,o.Id,o,"progress",41)
    label(c.node,o.Text,0,0,U(1,-50,0,20),0,14)
    local value=self.w:tint(right(label(c.node,"",0,0,48,20,13,ink,"SemiBold","Right"),0,0))
    local fill=track(track(c.node,26,6),0,6)
    fill.BackgroundColor3=white
    self.w:fill(fill)
    function c:normalize(v) return clamp(v,0,1) end
    function c:render()
        value.Text=math.round(self.Value*100).."%"
        self.w:animate(fill,{Size=U(self.Value,0,1,0)},.2)
    end
    return c:SetValue(o.Default or 0,nil,true)
end
function Section:AddTable(o)
    local c=control(self,o.Id,o,"table",26)
    local function row(y,values,header)
        local f=frame(c.node,0,y,U(1,0,0,header and 22 or 24),0,not header and field or nil,5)
        local x=0
        for i,col in o.Columns do
            local width=o.Widths and o.Widths[i] or 1/#o.Columns
            local l=label(f,tostring(values[i] or ""),0,0,U(width,-10,1,0),0,header and 12 or 13,header and muted or ink,
                header and "SemiBold" or "Medium",i==1 and "Left" or "Right")
            l.Position=U(x,5,0,0)
            x+=width
        end
        return f
    end
    row(0,o.Columns,true)
    local rows={}
    function c:render()
        for _,r in rows do r:Destroy() end
        table.clear(rows)
        for i,v in self.Value do table.insert(rows,row(23+(i-1)*26,v)) end
        self.height=24+26*#rows
        self.section:layout()
    end
    c.SetRows=c.SetValue
    return c:SetValue(o.Rows or {},nil,true)
end
function Section:AddBanner(o)
    local h=o.Height or 80
    local c=control(self,o.Id,o,"banner",h+9)
    local f=frame(c.node,0,1,U(1,0,0,h),0,white,radius.panel)
    stroke(f,white,.965)
    self.w:paint(gradient(f,white,white,0),function(w,g)
        g.Color=ColorSequence.new(o.From or hex("141414"),o.To or hex("303030"))
    end)
    if o.Image then
        local photo=new("ImageLabel",f,{Image=o.Image,Size=U(1,0,1,0),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop})
        round(photo,radius.panel)
        gradient(photo,white,white,0).Transparency=NumberSequence.new(.95,.05)
    else
        local emblem=right(icon(self.w,f,"logo",0,0,h-8),10,4)
        f.MouseEnter:Connect(function() self.w:animate(emblem,{Position=U(1,-8,0,2),Rotation=4},.22) end)
        f.MouseLeave:Connect(function() self.w:animate(emblem,{Position=U(1,-10,0,4),Rotation=0},.22) end)
    end
    local headline=label(f,o.Text or "",14,o.Subtitle and h/2-22 or h/2-14,U(1,-h-32,0,27),0,20,white,"Bold")
    headline.FontFace=Font.new("rbxasset://fonts/families/Oswald.json",Enum.FontWeight.Bold)
    label(f,o.Subtitle or "",15,h/2+4,U(1,-h-34,0,19),0,13,dim)
    return c
end

-- Each page owns its canvas. The two columns measure independently.
function Page:layout()
    local width=self.w.width-self.w.sidebar-20
    local narrow=width<524
    local col=narrow and width or math.floor((width-9)/2)
    local y={4,4}
    for _,s in self.sections do
        local i=narrow and 1 or s.column
        s.root.Position=offset(2+(i-1)*(col+9),y[i])
        s.root.Size=offset(col,s.height)
        y[i]+=s.height+9
    end
    self.canvas.CanvasSize=offset(0,math.max(y[1],y[2])+4)
end
function Section:layout(added)
    local y=0
    if added then
        y=self.bodyHeight or 0
        added.node.Position=offset(0,y)
        y+=added.height+3
    else
        for _,c in self.rows do
            if c.visible then
                c.node.Position=offset(0,y)
                c.node.Size=U(1,0,0,c.height)
                y+=c.height+3
            end
        end
    end
    self.bodyHeight=y
    self.full=self.head+y+12
    if not self.collapsed then
        local tween=self.w.motion[self.heightValue]
        if tween then tween:Cancel() self.w.motion[self.heightValue]=nil end
        self.height=self.full
        self.page:layout()
    end
end
function Section:SetCollapsed(v,instant)
    self.collapsed=v
    if self.w.popup then self.w:close() end
    local nextHeight=v and self.head or self.full
    self.w:animate(self.arrow,{Rotation=v and -90 or 0})
    self.heightValue.Value=self.height
    self.w:animate(self.heightValue,{Value=nextHeight},instant and 0 or .19)
    if instant then self.height=nextHeight self.page:layout() end
end
function Page:section(title,ico,column,options)
    local w=self.w
    local o=options or {}
    local head=(o.Description or o.Subtitle) and 56 or 40
    local root=frame(self.canvas,0,0,0,0)
    root.Name=title
    local f=frame(root,0,0,U(1,0,1,0),0,white,radius.panel)
    f.ClipsDescendants=true
    gradient(f,hex("0D0D0D"),hex("0A0A0A"))
    local line=stroke(f,hex("161616"),.76)
    local plain=o.PlainIcon or #self.sections==0
    local tile=frame(f,12,(head-23)/2,23,23,not plain and white or nil,radius.control)
    if not plain then gradient(tile,hex("353535"),hex("252525")) end
    icon(w,tile,ico or "layers",plain and 1 or 4,plain and 1 or 4,plain and 21 or 15,ink)
    label(f,title,43,head==40 and 0 or 7,U(1,-80,0,head==40 and 40 or 23),0,14,ink,"Bold")
    if head>47 then label(f,o.Description or o.Subtitle,43,29,U(1,-66,0,18),0,13,dim) end
    local arrow=right(icon(w,f,"down",0,0,16,muted),13,(head-16)/2)
    local body=frame(f,13,head+2,U(1,-26,0,0))
    local value=new("NumberValue",root,{Value=head+18})
    local s=setmetatable({page=self,w=w,root=root,panel=f,title=title,body=body,column=column,head=head,
        arrow=arrow,rows={},height=head+18,heightValue=value,line=line},Section)
    table.insert(self.sections,s)
    value.Changed:Connect(function(h)
        if not w.dead and (w.motion[value] or s.collapsed or math.round(h)==s.full) then s.height=math.round(h) self:layout() end
    end)
    local header=hit(frame(f,0,0,U(1,0,0,head)),function() s:SetCollapsed(not s.collapsed) end)
    local function hover(on)
        w:animate(tile,{Position=offset(on and 14 or 12,(head-23)/2)},.15)
        w:animate(line,{Transparency=on and .19 or .76},.16)
    end
    header.MouseEnter:Connect(function() hover(true) end)
    header.MouseLeave:Connect(function() hover(false) end)
    s:layout()
    if o.Banner then s:AddBanner(o.Banner) end
    if o.Collapsed then s:SetCollapsed(true,true) end
    return s
end
function Page:AddLeftSection(title,ico,o) return self:section(title,ico,1,o) end
function Page:AddRightSection(title,ico,o) return self:section(title,ico,2,o) end
local function makePage(w,name)
    local canvas=scroll(w.content,0,0,U(1,0,1,0))
    canvas.Visible=false
    canvas.Name=name
    return setmetatable({w=w,name=name,canvas=canvas,sections={},subs={}},Page)
end
-- Each navigation entry is built once. Nested pages share the same sidebar
-- and full-height content area as regular pages.
local function navMotionPreference(w)
    local ok,reduced=pcall(function() return game:GetService("GuiService").ReducedMotionEnabled end)
    w.navReducedMotion=ok and reduced==true
end
local function navAnimate(w,obj,props,seconds,after,delay,instant)
    if instant or w.navReducedMotion then
        local old=w.motion[obj]
        if old then w.motion[obj]=nil old:Cancel() end
        for key,value in props do obj[key]=value end
        if after and not w.dead then after() end
    else
        w:animate(obj,props,seconds,after,delay)
    end
end
local function navRow(page,ico)
    local w=page.w
    local nested=page.sub~=nil
    local slot=frame(w.nav,0,0,U(1,-4,0,34))
    slot.Name=page.name
    slot.ClipsDescendants=true
    page.bg=slot
    local f
    if nested then
        f=new("CanvasGroup",slot,{Name="Row",BackgroundTransparency=1,BorderSizePixel=0,
            AnchorPoint=V(.5,.5),Position=U(.5,0,0,17),Size=U(1,0,0,34),GroupTransparency=0})
        page.navReveal=new("NumberValue",slot,{Name="Reveal",Value=page.sub.folded and 0 or 1})
        page.navReveal.Changed:Connect(function()
            if not w.dead then w:navLayout() end
        end)
    else
        f=frame(slot,0,0,U(1,0,0,34))
        f.AnchorPoint=V(.5,.5)
        f.Position=U(.5,0,0,17)
    end
    page.navBody=f
    page.pressScale=new("UIScale",f,{Scale=1})
    if nested then
        page.selection=frame(f,0,1,U(1,0,1,-2),0,white,7)
        page.selection.BackgroundTransparency=1
        page.selectionBorder=stroke(page.selection,white,1)
        page.selectedDot=frame(f,0,0,5,5,white,3)
        page.selectedDot.AnchorPoint=V(.5,.5)
        page.selectedDot.Position=U(1,-15.5,0,17)
        page.selectedDot.BackgroundTransparency=1
        page.dotScale=new("UIScale",page.selectedDot,{Scale=1})
    end
    local hover=frame(f,0,1,U(1,0,1,-2),0,white,7)
    hover.BackgroundTransparency=1
    local mark=frame(f,0,0,3,0,white,2)
    mark.AnchorPoint=V(0,.5)
    mark.Position=U(0,0,.5,0)
    w:paint(mark,function(win) mark.BackgroundColor3=win.Accent end)
    page.indicator=mark
    local x=nested and 20 or 10
    page.icon=icon(w,f,ico,x,nested and 9 or 8,nested and 16 or 18,muted)
    page.label=label(f,page.name,x+25,0,U(1,-x-(nested and 55 or 28),1,0),0,14,hex("A7A7A7"),"Medium")
    local button=hit(f,function()
        if nested then
            w:SelectTab(page.sub,page)
        elseif page.arrow and w.current and w.current.sub==page and not page.folded then
            page:SetFolded(true)
        else
            w:SelectTab(page)
        end
    end)
    button.Name="Select"
    local function shift(on)
        page.hovered=on
        navMotionPreference(w)
        local selected=page.navState=="selected"
        local textX=x+25+(selected and 2 or 0)
        navAnimate(w,hover,{BackgroundTransparency=on and .94 or 1},.16)
        navAnimate(w,page.label,{Position=offset(textX+(on and not w.navReducedMotion and 3 or 0),0),
            TextColor3=on and white or selected and ink or page.navState=="parent" and dim or hex("A7A7A7")},.17)
        if not on then navAnimate(w,page.pressScale,{Scale=1},.18) end
    end
    button.MouseEnter:Connect(function() shift(true) end)
    button.MouseLeave:Connect(function() shift(false) end)
    local function press(active)
        navMotionPreference(w)
        navAnimate(w,page.pressScale,{Scale=active and not w.navReducedMotion and .975 or 1},active and .09 or .18)
    end
    local function pressInput(input)
        return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch
            or input.KeyCode==Enum.KeyCode.ButtonA
    end
    button.InputBegan:Connect(function(input) if pressInput(input) then press(true) end end)
    button.InputEnded:Connect(function(input) if pressInput(input) then press(false) end end)
end

local function paintRow(page,selected,parent)
    local state=selected and "selected" or parent and "parent" or "idle"
    if state==page.navState then return end
    page.navState=state
    local w=page.w
    navMotionPreference(w)
    page.label.FontFace=face(selected and "SemiBold" or "Medium")
    local textX=(page.sub and 45 or 35)+(selected and 2 or 0)
    navAnimate(w,page.label,{Position=offset(textX+(page.hovered and not w.navReducedMotion and 3 or 0),0),
        TextColor3=selected and ink or parent and dim or hex("A7A7A7")},.19)
    navAnimate(w,page.icon,{ImageColor3=selected and white or parent and dim or muted},.19)
    navAnimate(w,page.indicator,{Size=offset(3,selected and not page.sub and 18 or 0)},.2)
    if page.selection then
        navAnimate(w,page.selection,{BackgroundTransparency=selected and .89 or 1},.22)
        navAnimate(w,page.selectionBorder,{Transparency=selected and .86 or 1},.22)
        navAnimate(w,page.selectedDot,{BackgroundTransparency=selected and 0 or 1},.15)
        if selected and not w.navReducedMotion then
            page.dotScale.Scale=.65
            navAnimate(w,page.dotScale,{Scale=1.3},.11,function()
                if page.navState=="selected" then navAnimate(w,page.dotScale,{Scale=1},.19) end
            end)
        else
            navAnimate(w,page.dotScale,{Scale=1},.14)
        end
    end
end

function Page:SetFolded(folded,instant)
    if not self.arrow then return end
    folded=folded==true
    if self.folded==folded and not instant then return end
    self.folded=folded
    local w=self.w
    navMotionPreference(w)
    navAnimate(w,self.arrow,{Rotation=folded and -90 or 0},.24,nil,nil,instant)
    if w.current and w.current.sub==self then
        paintRow(self,folded,not folded)
        paintRow(w.current,not folded,false)
    end
    for i,sub in self.subs do
        local delay=folded and math.min((#self.subs-i)*.012,.06) or math.min((i-1)*.028,.14)
        navAnimate(w,sub.navReveal,{Value=folded and 0 or 1},folded and .19 or .29,
            i==#self.subs and function() w:revealNav() end or nil,delay,instant)
    end
    w:navLayout()
    w:revealNav()
end

function Page:AddSubTab(name,ico)
    local w=self.w
    local sub=makePage(w,name)
    sub.sub=self
    table.insert(self.subs,sub)
    if not self.arrow then
        self.folded=false
        self.arrow=right(icon(w,self.bg,"down",0,0,14,muted),7,10)
        self.label.Size=U(1,-60,1,0)
    end
    navRow(sub,ico or "layers")
    if w.current==self then w:SelectTab(self,sub) else w:navLayout() end
    return sub
end
Page.AddSubtab=Page.AddSubTab
-- A tab group exposes the same page builder through AddTab.
Page.AddTab=Page.AddSubTab

function Window:revealPage()
    local page=self.current
    if not page or self.minimized then return end
    local y=page.canvas.CanvasPosition.Y/self.scale.Scale
    local n=0
    for _,section in page.sections do
        local top=section.root.Position.Y.Offset
        if top+section.height>=y and top<y+self.height then
            section.panel.Position=offset(0,9)
            self:animate(section.panel,{Position=offset(0,0)},.22,nil,math.min(n,5)*.022)
            n+=1
        end
    end
    self.content.GroupTransparency=.42
    self:animate(self.content,{GroupTransparency=0},.21)
end
function Window:SelectTab(tab,sub)
    if type(tab)=="string" then tab=self.tabs[tab] end
    if not tab or tab.w~=self then return end
    if tab.sub then sub,tab=tab,tab.sub end
    if type(sub)=="string" then
        for _,s in tab.subs do if s.name==sub then sub=s break end end
    end
    if sub~=nil and (type(sub)~="table" or (sub~=tab and sub.sub~=tab)) then return end
    local page=sub or tab.active or tab.subs[1] or tab
    self:close()
    if tab.category.collapsed then tab.category:SetCollapsed(false) end
    if tab.folded then tab:SetFolded(false) end
    local prev=self.current
    if prev==page then self:revealNav() return end
    if prev then
        prev.canvas.Visible=false
        paintRow(prev,false,false)
        if prev.sub and prev.sub~=tab then paintRow(prev.sub,false,false) end
    end
    if page~=tab then tab.active=page end
    self.current=page
    self.crumb.Text=page.sub and tab.name or tab.category.name
    self.title.Text=page.name
    if page.sub then paintRow(tab,false,true) end
    paintRow(page,true,false)
    self:revealNav()
    page:layout()
    page.canvas.Visible=true
    self:revealPage()
end
function Window:SelectSubtab(name)
    if self.current then self:SelectTab(self.current.sub or self.current,name) end
end

function Window:revealNav()
    local page=self.current
    if not page or self.minimized then return end
    if page.sub and page.sub.folded then page=page.sub end
    if not page.bg.Visible then return end
    local nav=self.nav
    local top=page.bg.Position.Y.Offset*self.scale.Scale
    local bottom=top+34*self.scale.Scale
    local y=nav.CanvasPosition.Y
    local height=nav.AbsoluteWindowSize.Y
    if height<1 then return end
    if top<y then nav.CanvasPosition=V(0,top)
    elseif bottom>y+height then nav.CanvasPosition=V(0,bottom-height) end
end

function Window:navLayout()
    local y=0
    local function place(page,visible,reveal,interactive)
        reveal=visible and (reveal or 1) or 0
        page.bg.Visible=reveal>.001
        page.bg.Interactable=visible and interactive~=false and reveal>.1
        if reveal>0 then
            page.bg.Position=offset(0,y)
            page.bg.Size=U(1,-4,0,34*reveal)
            y+=36*reveal
        end
        if page.navReveal then
            page.navBody.GroupTransparency=1-reveal
            page.navBody.Position=U(.5,self.navReducedMotion and 0 or -10*(1-reveal),0,17)
        end
    end
    for _,group in self.categories do
        group.head.Position=offset(0,y)
        y+=31
        for _,tab in group.tabs do
            place(tab,not group.collapsed)
            for _,sub in tab.subs do
                place(sub,not group.collapsed,sub.navReveal.Value,not tab.folded)
            end
        end
        y+=8
    end
    self.nav.CanvasSize=offset(0,math.max(0,y-8))
end

function Window:AddCategory(name)
    if self.categoryMap[name] then return self.categoryMap[name] end
    local g={name=name,tabs={},w=self}
    table.insert(self.categories,g)
    self.categoryMap[name]=g
    g.head=frame(self.nav,0,0,U(1,-4,0,31))
    label(g.head,name,10,0,U(1,-34,1,0),0,12,muted,"Medium")
    local arr=right(icon(self,g.head,"down",0,9,13,muted),9,9)
    function g:SetCollapsed(v)
        self.collapsed=v
        self.w:animate(arr,{Rotation=v and -90 or 0})
        self.w:navLayout()
    end
    hit(g.head,function() g:SetCollapsed(not g.collapsed) end)
    function g:AddTab(title,ico) return self.w:AddTab(title,ico,name) end
    self:navLayout()
    return g
end
function Window:AddTab(name,ico,category)
    assert(not self.tabs[name],"Duplicate tab "..name)
    local subs=type(ico)=="table" and ico or {}
    if type(ico)~="string" then ico="grid" end
    local group=category or "Workspace"
    local g=self.categoryMap[group] or self:AddCategory(group)
    local tab=makePage(self,name)
    tab.category=g
    table.insert(g.tabs,tab)
    self.tabs[name]=tab
    navRow(tab,ico)
    for _,s in subs do tab:AddSubTab(s) end
    self:navLayout()
    if not self.current then self:SelectTab(tab) end
    return tab
end
-- Groups reuse nested pages, including folding and last-selected-page behavior.
function Window:AddTabGroup(name,ico,category)
    return self:AddTab(name,ico or "layers",category)
end
function Window:Search(query)
    local out={}
    query=query:lower()
    for _,c in self.Options do
        local s=c.section
        local name=c.opts.Text or c.opts.Title or c.id
        local page=s.page
        local tab=page.sub or page
        local hay=table.concat({name,c.id,s.title,tab.name,page.name,tab.category.name}," "):lower()
        if c.visible and not c.inline and c.kind~="divider" and hay:find(query,1,true) then table.insert(out,c) end
    end
    table.sort(out,function(a,b) return a.id<b.id end)
    return out
end
function Window:Locate(c)
    self:close()
    local s=c.section
    local tab=s.page.sub or s.page
    tab.category:SetCollapsed(false)
    self:SelectTab(tab,s.page)
    s:SetCollapsed(false,true)
    local target=s.page.canvas
    local function reveal()
        if self.dead or self.current~=s.page then return end
        local scale=self.scale.Scale
        target.CanvasPosition=V(0,math.max(0,(s.root.Position.Y.Offset+c.node.Position.Y.Offset-22)*scale))
        self:revealNav()
    end
    reveal()
    if self.motion[self.zoom] then
        self.motion[self.zoom].Completed:Once(function() task.defer(reveal) end)
    end
    s.line.Color=self.Accent
    self:animate(s.line,{Color=hex("161616")},.8)
end
local function attachSearch(w,bar)
    local area=right(frame(bar,0,0,216,30,hex("0E0E0E"),15),46,10)
    area.Name="Search"
    local border=stroke(area,edge,.22)
    local glass=icon(w,area,"search",12,8,14,muted)
    local search=box(area,"Search...",34,0,U(1,-48,1,0),0)
    local function highlight(on)
        w:animate(border,{Color=on and hex("525252") or edge,Transparency=on and 0 or .22},.16)
        w:animate(glass,{ImageColor3=on and ink or muted},.14)
        w:animate(area,{BackgroundColor3=on and field or hex("0E0E0E")},.16)
    end
    search.Focused:Connect(function() highlight(true) end)
    search.FocusLost:Connect(function() highlight(false) end)
    hit(frame(area,0,0,34,30),function() search:CaptureFocus() end)
    local results=scroll(w.host,0,0,offset(252,225))
    results.BackgroundColor3=hex("0E0E0E")
    results.BackgroundTransparency=0
    results.ZIndex=40
    results.Visible=false
    round(results,11)
    stroke(results)
    local pool,found={},{}
    local function refresh()
        local first=math.floor(results.CanvasPosition.Y/43)
        for i,row in pool do
            local c=found[first+i]
            row.c=c
            row.f.Visible=c~=nil or (#found==0 and i==1)
            row.f.Position=offset(3,(first+i-1)*43)
            row.name.Text=c and (c.opts.Text or c.opts.Title or c.id) or "No results"
            row.path.Text=c and (c.section.page.name.."  /  "..c.section.title) or ""
        end
    end
    local function hide()
        results.Visible=false
        search.Text=""
    end
    w.hideResults=hide
    for _=1,6 do
        local row={f=frame(results,0,0,242,42,white,radius.control)}
        row.f.BackgroundTransparency=1
        row.name=label(row.f,"",9,2,224,21,14)
        row.path=label(row.f,"",9,22,224,17,12,dim)
        w:hover(hit(row.f,function()
            if row.c then local c=row.c hide() w:Locate(c) end
        end),row.f,1,.93)
        table.insert(pool,row)
    end
    local function update()
        if search.Text=="" then results.Visible=false return end
        found=w:Search(search.Text)
        local h=math.clamp(#found,1,5)*43
        local pos=area.AbsolutePosition-w.host.AbsolutePosition
        results.Position=offset(math.max(0,pos.X+area.AbsoluteSize.X-252),math.max(0,math.min(pos.Y+area.AbsoluteSize.Y+5,w.host.AbsoluteSize.Y-h-3)))
        results.Size=offset(252,h)
        results.CanvasSize=offset(0,#found*43)
        results.CanvasPosition=V(0,0)
        results.Visible=true
        refresh()
    end
    results:GetPropertyChangedSignal("CanvasPosition"):Connect(refresh)
    search:GetPropertyChangedSignal("Text"):Connect(update)
    search.Focused:Connect(update)
    search.FocusLost:Connect(function(enter)
        if enter and found[1] and results.Visible then local c=found[1] hide() w:Locate(c) end
    end)
    w.results,w.searchArea=results,area
end
function Window:layoutTitle()
    local compact=self.width<655
    self.crumb.Visible=not compact
    self.sep.Visible=not compact
    local sep=14+math.ceil(self.crumb.TextBounds.X/self.scale.Scale)
    self.sep.Position=offset(sep,18)
    local start=compact and 10 or sep+16
    self.title.Position=offset(start,0)
    local searchWidth=math.clamp(math.round((self.width-self.sidebar)*.37),140,252)
    self.searchArea.Size=offset(searchWidth,30)
    self.title.Size=U(1,-start-searchWidth-59,1,0)
end
function Window:SetWindowSize(width,height)
    if self.popup then self:close() end
    local sz=self.host.AbsoluteSize
    if sz.X<10 or sz.Y<10 then return end
    self.requested=V(width,height)
    local clearance=self.strip and 86 or 0
    local scale=math.min(1,(sz.X-10)/484,(sz.Y-10)/(340+clearance))
    self.scale.Scale=math.max(.1,scale)
    self.width=math.clamp(width,484,math.max(484,(sz.X-10)/self.scale.Scale))
    self.height=math.clamp(height,340,math.max(340,(sz.Y-10)/self.scale.Scale-clearance))
    self.sidebar=self.width<670 and 146 or 168
    self.panel.Size=offset(self.width,self.minimized and 60 or self.height)
    self.side.Size=U(0,self.sidebar,1,0)
    self.bar.Position=offset(self.sidebar,0)
    self.bar.Size=U(1,-self.sidebar,0,49)
    self.content.Position=offset(self.sidebar+7,46)
    self.content.Size=U(1,-self.sidebar-10,1,self.footer and -79 or -52)
    if self.footer then
        self.footer.Position=U(0,self.sidebar,1,-27)
        self.footer.Size=U(1,-self.sidebar,0,27)
    end
    self:layoutTitle()
    if self.current then self.current:layout() end
    self:move()
end
function Window:SetSizePreset(name)
    local sizes={Compact={724,468}, Default={760,560}, Large={900,600}}
    local size=assert(sizes[name],"Unknown menu size: "..tostring(name))
    self:SetWindowSize(size[1],size[2])
end
function Window:move()
    self.panel.Position=U(.5,0,.5,0)
end
-- Single screen-space layer. Snow sits behind the controls, independent of UI scale.
local function makeFlake(parent,size,large)
    local node=frame(parent,0,0,size,size)
    node.AnchorPoint=V(.5,.5)
    if large then
        for angle=0,120,60 do
            local stem=frame(node,0,0,1,size,white,1)
            stem.AnchorPoint=V(.5,.5)
            stem.Position=U(.5,0,.5,0)
            stem.Rotation=angle
            if size>=13 then
                for _,side in {-1,1} do
                    for _,sign in {-1,1} do
                        local twig=frame(stem,0,0,1,math.floor(size*.23),white,1)
                        twig.AnchorPoint=V(.5,.5)
                        twig.Position=U(.5,sign*size*.075,.5+side*.31,0)
                        twig.Rotation=-sign*side*45
                    end
                end
            end
        end
    else
        node.BackgroundColor3=white
        round(node,size)
    end
    return node
end
local function snowPool(w)
    local flakes={}
    local rng=Random.new()
    for i=1,96 do
        local large=i%4==0
        local depth=rng:NextNumber()
        local size=large and math.floor(9+depth*9) or math.floor(2+depth*3)
        local node=makeFlake(w.shade,size,large)
        local parts=large and node:GetDescendants() or {node}
        local alpha=(large and .36 or .19)+depth*.31
        local pixels={}
        for _,part in parts do
            if part:IsA("Frame") then
                part.BackgroundTransparency=1
                table.insert(pixels,part)
            end
        end
        flakes[i]={node=node,large=large,pixels=pixels,alpha=alpha,
            x=rng:NextNumber(),y=rng:NextNumber(),phase=rng:NextNumber(0,6.283),
            speed=23+depth*49,wind=6+depth*10,spin=rng:NextNumber(-24,24)}
    end
    return flakes
end
function Window:stopSnow()
    if self.snowStep then self.snowStep:Disconnect() self.snowStep=nil end
end
function Window:updateBackdrop()
    local shade=self.shade
    local show=self.visible and not self.minimized and self.gui.Enabled
    shade.Active=show
    shade.Modal=show
    shade.Interactable=show
    if show then shade.Visible=true end
    if show and self.snowEnabled and not self.snowStep then
        self.flakes=self.flakes or snowPool(self)
        local time=0
        local function step(dt)
            dt=math.min(dt,.06)
            time+=dt
            local size=shade.AbsoluteSize
            local width,height=size.X+48,size.Y+48
            local count=math.clamp(math.floor(width*height/20000),24,#self.flakes)
            local fade=math.clamp((1-shade.BackgroundTransparency)/.16,0,1)
            for i,f in self.flakes do
                local node=f.node
                if node.Visible~=(i<=count) then node.Visible=i<=count end
                if i>count then continue end
                f.y=(f.y+dt*f.speed/height)%1
                local x=(f.x*width+time*5+f.wind*math.sin(time*.84+f.phase))%width
                node.Position=offset(x-24,f.y*height-24)
                if f.large then node.Rotation=f.phase*57+f.spin*time end
                if f.fade~=fade then
                    for _,part in f.pixels do part.BackgroundTransparency=1-f.alpha*fade end
                    f.fade=fade
                end
            end
        end
        step(0)
        self.snowStep=RunService.RenderStepped:Connect(step)
    elseif not self.snowEnabled then
        self:stopSnow()
        if self.flakes then for _,f in self.flakes do f.node.Visible=false end end
    end
    self:animate(shade,{BackgroundTransparency=show and 1-self.dimAmount or 1},show and .32 or .18,function()
        if not show then
            shade.Visible=false
            self:stopSnow()
        end
    end)
end
function Window:SetSnow(enabled)
    self.snowEnabled=enabled
    self:updateBackdrop()
end
function Window:SetDim(amount)
    self.dimAmount=math.clamp(amount,.05,.98)
    if self.shade.Active then self:animate(self.shade,{BackgroundTransparency=1-self.dimAmount},.105) end
end
function Window:syncStrip()
    if not self.strip then return end
    local show=self.visible and not self.minimized
    self:ShowWatermark(self.watermarkEnabled)
    if show then self.strip.Visible=true end
    self:animate(self.strip,{GroupTransparency=show and 0 or 1,Position=U(.5,0,0,show and -14 or -9)},.16,function()
        self.strip.Visible=show
    end)
end

function Window:SetVisible(v)
    self.visible=v
    self:syncStrip()
    self:updateBackdrop()
    if not v then self:releaseCursor() end
    self:close()
    self.hideResults()
    if v then self.panel.Visible=true self:revealPage() end
    self.surface.Interactable=v
    self:updateCursor()
    self:animate(self.surface,{GroupTransparency=v and 0 or 1},.18,function() self.panel.Visible=self.visible end)
    self:animate(self.zoom,{Scale=v and 1 or .95},v and .27 or .18)
end
function Window:Expand()
    if self.dead then return end
    if self.minimized then self:Minimize(false) end
    if not self.visible then self:SetVisible(true) end
end
function Window:Toggle()
    if self.visible and not self.minimized then self:SetVisible(false) else self:Expand() end
end
function Window:SetToggleKey(key) self.key=key self:layoutKeys() end
function Window:Minimize(v)
    self:close()
    self.hideResults()
    if v==nil then v=not self.minimized end
    self.minimized=v
    self:syncStrip()
    self:updateBackdrop()
    self:updateCursor()
    if self.motion[self.panel] then self.motion[self.panel]:Cancel() end
    self.content.Visible=not v
    if not v then self:revealPage() end
    if self.footer then self.footer.Visible=not v end
    self.nav.Visible=not v
    self.profile.Visible=not v
    self.searchArea.Visible=not v
    self:animate(self.panel,{Size=offset(self.width,v and 60 or self.height)},.19)
    self:move()
end
function Window:ShowKeybinds(v) self.showKeys=v self:layoutKeys() end
function Window:Unload(alreadyDestroying)
    if self.dead then return end
    self.dead=true
    if self.hopTimer then task.cancel(self.hopTimer) self.hopTimer=nil end
    if self.badgePulse then self.badgePulse:Cancel() self.badgePulse:Destroy() end
    table.clear(self.activeToasts)
    self:stopSnow()
    if self.badgeTimer then task.cancel(self.badgeTimer) self.badgeTimer=nil end
    if self.dateTimer then task.cancel(self.dateTimer) self.dateTimer=nil end
    self:releaseCursor()
    for _,event in self.events do event:Disconnect() end
    for _,t in self.motion do t:Cancel() end
    table.clear(self.motion)
    table.clear(self.styles)
    if not alreadyDestroying then self.gui:Destroy() end
    if self.atlas then self.atlas:Destroy() end
    Library.Windows[self]=nil
    if Library.current==self then
        Library.current=next(Library.Windows)
        local w=Library.current
        Library.Options,Library.Flags,Library.ConfigIgnore=w and w.Options or {},w and w.Flags or {},w and w.ConfigIgnore or {}
    end
end
Window.Destroy=Window.Unload
local order=100
local function focus(w)
    if Library.current==w then return end
    if Library.current then Library.current:releaseCursor() Library.current:close() Library.current.hideResults() end
    order+=1
    w.gui.DisplayOrder=order
    Library.current=w
    Library.Options,Library.Flags,Library.ConfigIgnore=w.Options,w.Flags,w.ConfigIgnore
end
-- One pointer owner across all windows. Restore the caller's previous mouse setting.
local cursorOwner,previousIcon
local cursorStep="AetherisCursor_"..Http:GenerateGUID(false)
-- Reuse a short chain of rounded strokes. Only advance it on rendered frames.
local function advanceTrail(w,point,dt)
    local tail=w.tail
    if not tail then return end
    if tail.target==point and tail.still then return end
    local reset=not tail.target or (point-tail.target).Magnitude>180 or dt>.15
    tail.target=point
    tail.still=true
    local follow=dt/(dt+.008)
    local head=point
    for _,piece in ipairs(tail) do
        local back=reset and head or piece.point:Lerp(head,follow)
        local delta=head-back
        local length=delta.Magnitude
        local part=piece.part
        if length>.25 then
            if length>6 then
                delta=delta*(6/length)
                length=6
                back=head-delta
            end
            local middle=(head+back)*.5
            part.Position=offset(middle.X,middle.Y)
            part.Size=offset(length+piece.width,piece.width)
            part.Rotation=math.deg(math.atan2(delta.Y,delta.X))
            part.BackgroundTransparency=1-piece.opacity*math.min(1,length/1.8)
            part.Visible=true
            tail.still=false
        else
            part.Visible=false
            back=head
        end
        piece.point=back
        head=back
    end
end
local function drawPointer(dt)
    local owner=cursorOwner
    if not owner then return end
    local point=owner:updateCursor()
    if point then
        advanceTrail(owner,point,dt)
        if not owner.cursorFX.Visible then owner.cursorFX.Visible=true end
    end
end
function Window:releaseCursor()
    if self.dot then self.dot.Visible=false end
    if self.cursorFX then self.cursorFX.Visible=false self.tail.target=nil end
    if cursorOwner==self then
        cursorOwner=nil
        RunService:UnbindFromRenderStep(cursorStep)
        Input.MouseIconEnabled=previousIcon
    end
end
local function overUI(w,point)
    if w.visible and (w.drag or (w.shade.Active and inside(w.host,point))
        or inside(w.panel,point) or (w.popupPanel and inside(w.popupPanel,point))
        or (w.results.Visible and inside(w.results,point))
        or (w.strip and w.strip.Visible and inside(w.stripFace,point))) then return true end
    if w.badge.Visible and inside(w.badge,point) then return true end
    if w.keys.Visible and inside(w.keys,point) then return true end
    if w.tooltip.Visible and inside(w.tooltip,point) then return true end
    for slot in pairs(w.activeToasts) do
        local toast=slot:FindFirstChildOfClass("Frame")
        if toast and toast.Visible and inside(toast,point) then return true end
    end
    return false
end
function Window:updateCursor()
    if self.dead or not self.dot or not self.gui.Enabled or not Input.MouseEnabled or self.blurred then
        self:releaseCursor()
        return
    end
    local point=Input:GetMouseLocation()-game:GetService("GuiService"):GetGuiInset()
    if not overUI(self,point) then self:releaseCursor() return end
    if cursorOwner~=self then
        if cursorOwner and cursorOwner.gui.DisplayOrder>self.gui.DisplayOrder and overUI(cursorOwner,point) then return end
        if cursorOwner then cursorOwner:releaseCursor() end
        previousIcon=Input.MouseIconEnabled
        cursorOwner=self
        -- The game can restore its pointer after mouse events, even when stationary.
        RunService:BindToRenderStep(cursorStep,Enum.RenderPriority.Last.Value+1,drawPointer)
    end
    if Input.MouseIconEnabled then Input.MouseIconEnabled=false end
    local p=point-self.host.AbsolutePosition
    local at=offset(p.X,p.Y)
    if self.dot.Position~=at then
        self.dot.Position=at
        self.halo.Position=at
    end
    if not self.dot.Visible then self.dot.Visible=true end
    return p
end
function Window:SetCursor(enabled)
    if not enabled then
        self:releaseCursor()
        if self.dot then self.dot:Destroy() self.dot=nil end
        if self.cursorFX then self.cursorFX:Destroy() end
        self.cursorFX,self.halo,self.tail=nil,nil,nil
    elseif not self.dot then
        local fx=frame(self.host,0,0,U(1,0,1,0))
        fx.Name="PointerEffects"
        fx.ZIndex=99
        fx.Visible=false
        fx.Interactable=false
        self.cursorFX=fx
        self.tail={}
        for i=1,12 do
            local width=5.4-i*.34
            local part=frame(fx,0,0,0,0,white,5)
            part.AnchorPoint=V(.5,.5)
            part.Visible=false
            self.tail[i]={part=part,width=width,opacity=.48*(1-i/13)}
        end
        local halo=frame(fx,0,0,0,0)
        self.halo=halo
        for i=1,9 do
            local size=7+i*2.6
            local ring=frame(halo,0,0,size,size,white,20)
            ring.AnchorPoint=V(.5,.5)
            ring.BackgroundTransparency=1-.095*(1-i/10)^1.6
        end
        local dot=frame(self.host,0,0,7,7,white,9)
        dot.Name="AetherisCursor"
        dot.AnchorPoint=V(.5,.5)
        dot.ZIndex=100
        dot.Visible=false
        dot.Interactable=false
        stroke(dot,black,.64)
        self.dot=dot
        self:updateCursor()
    end
end
local function connectInput(w)
    w:watch(Input.WindowFocused,function() w.blurred=false w:updateCursor() end)
    w.gui:GetPropertyChangedSignal("Enabled"):Connect(function() w:updateBackdrop() w:updateCursor() end)
    w.panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() w:updateCursor() end)
    w.panel.MouseEnter:Connect(function() w:updateCursor() end)
    w.panel.MouseLeave:Connect(function() w:updateCursor() end)
    w:watch(Input.InputBegan,function(i,processed)
        if w.dead then return end
        local key=bindKey(i)
        if Library.current~=w and w.listening then w:close() end
        if w.listening and key then
            local k=w.listening
            w:close()
            if key==Enum.KeyCode.Backspace or key==Enum.KeyCode.Delete then k:SetValue(nil)
            elseif key~=Enum.KeyCode.Escape then k:SetValue(key) end
            return
        end
        if press(i) and w.results.Visible and not inside(w.results,i.Position) and not inside(w.searchArea,i.Position) then w.hideResults() end
        if key==Enum.KeyCode.Escape then w:close() w.hideResults() return end
        if not key or processed or Input:GetFocusedTextBox() then return end
        if key==w.key then
            if Library.current==w or not Library.current or Library.current.key~=key then w:Toggle() end
            return
        end
        for _,c in w.binds do
            if c.Value==key and not c.disabled and c.Mode~="Always" then
                local active=c.Active
                if c.owner then active=c.owner.Value end
                c:activate(c.Mode=="Hold" or not active)
            end
        end
    end)
    w:watch(Input.InputChanged,function(i)
        if i.UserInputType==Enum.UserInputType.MouseMovement then w:updateCursor() end
        local d=w.drag
        if d and (i==d[1] or (d[1].UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
            d[2](i.Position)
        end
    end)
    w:watch(Input.InputEnded,function(i)
        if w.drag and (i==w.drag[1] or (press(i) and i.UserInputType==Enum.UserInputType.MouseButton1)) then w.drag=nil w:updateCursor() end
        local key=bindKey(i)
        if key then for _,c in w.binds do if c.Value==key and c.Mode=="Hold" then c:activate(false) end end end
    end)
    w:watch(Input.WindowFocusReleased,function()
        w.blurred=true
        w:releaseCursor()
        w.drag=nil
        for _,c in w.binds do if c.Mode=="Hold" then c:activate(false) end end
    end)
end


local function addProfileTier(w,profile,tier)
    local premium=type(tier)=="string" and string.lower(tier)=="premium"
    local title=premium and "Premium" or "Freemium"
    local accent=premium and hex("FFDA91") or hex("DEE3EB")
    local name=label(profile,player.DisplayName,45,10,U(1,-45,0,19),0,14,ink,"SemiBold")
    local handle=label(profile,"@"..player.Name,45,30,U(1,-45,0,16),0,12,muted)
    local badge=frame(profile,45,0,66,17,white,9)
    badge.Name="TierBadge"
    gradient(badge,premium and hex("45341C") or hex("2A2D32"),premium and hex("201708") or hex("111215"))
    stroke(badge,accent,premium and .51 or .74)
    local gem=frame(badge,7,6,5,5,accent,1)
    gem.Rotation=45
    if premium then
        frame(badge,9,4,1,9,accent,1)
        frame(badge,5,8,9,1,accent,1)
    end
    label(badge,title,14,0,48,17,11,accent,"SemiBold","Center")

    -- Keep long display names readable by moving the pill below the handle.
    local function fit()
        local scale=w.scale.Scale*w.zoom.Scale
        local width=math.ceil(name.TextBounds.X/scale)
        local inline=width>0 and width+6+66<=name.AbsoluteSize.X/scale
        name.Position=offset(45,inline and 11 or 4)
        handle.Position=offset(45,inline and 31 or 22)
        badge.Position=inline and offset(45+width+6,12) or offset(45,41)
    end
    name:GetPropertyChangedSignal("TextBounds"):Connect(fit)
    name:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
end

function Library:CreateWindow(o)
    o=o or {}
    order+=1
    local w=setmetatable({startedAt=os.clock(),Icons=o.Icons or {},Logo=o.Logo~="" and o.Logo or nil,uid=0,key=o.ToggleKey or Enum.KeyCode.RightShift,
        notifications=o.Notifications~=false,activeToasts={},
        tabs={},categories={},categoryMap={},Options={},Flags={},ConfigIgnore={},binds={},styles={},motion={},events={},
        ConfigFolder=o.ConfigFolder or (isfolder and isfolder("Axiom/configs") and "Axiom/configs" or "Aetheris/configs"),Storage=o.Storage},Window)
    w:SetAccent(o.Accent or o.Theme or "Aetheris")
    prepareAtlas(w)
    local parent=o.Parent or (gethui and gethui()) or player:WaitForChild("PlayerGui")
    if o.SingletonId then
        for _,previous in parent:GetChildren() do
            if previous:IsA("ScreenGui") and previous:GetAttribute("AetherisWindowId")==o.SingletonId then previous:Destroy() end
        end
    end
    local gui=new("ScreenGui",parent,{Name=o.Name or "Aetheris",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
        ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,SafeAreaCompatibility=Enum.SafeAreaCompatibility.None,DisplayOrder=order})
    w.gui=gui
    if o.SingletonId then gui:SetAttribute("AetherisWindowId",o.SingletonId) end
    gui.Destroying:Once(function()
        if not w.dead then w:Unload(true) end
    end)
    w.host=frame(gui,0,0,U(1,0,1,0))
    w.dimAmount=math.clamp(o.Dim or .72,.05,.98)
    w.snowEnabled=o.Snow~=false
    w.shade=new("TextButton",w.host,{Name="Backdrop",Text="",AutoButtonColor=false,
        BackgroundColor3=black,BackgroundTransparency=1,BorderSizePixel=0,
        Selectable=false,Size=U(1,0,1,0),ZIndex=1})
    local panel=frame(w.host,0,0,760,560)
    panel.ZIndex=3
    panel.AnchorPoint=V(.5,.5)
    panel.Position=U(.5,0,.5,0)
    w.scale=new("UIScale",panel,{Scale=1})
    w.panel=panel
    local wrapper=frame(panel,0,0,U(1,0,1,0))
    wrapper.AnchorPoint=V(.5,.5)
    wrapper.Position=U(.5,0,.5,0)
    w.zoom=new("UIScale",wrapper,{Scale=.935})
    shadow(wrapper,radius.window)
    local main=new("CanvasGroup",wrapper,{BackgroundColor3=base,GroupTransparency=1,Size=U(1,0,1,0),BorderSizePixel=0,Active=true})
    round(main,radius.window)
    stroke(main,hex("202020"))
    w.surface=main
    local sidebar=frame(main,0,0,U(0,179,1,0),0,side)
    w.side=sidebar
    local brand=frame(sidebar,0,0,U(1,-1,0,61))
    icon(w,brand,"logo",14,14,33)
    label(brand,o.Title or "Aetheris",55,11,U(1,-60,0,23),0,17,ink,"Bold")
    label(brand,o.Version or "v1.0",56,34,U(1,-61,0,15),0,12,muted,"Medium")
    w.nav=scroll(sidebar,9,61,U(1,-14,1,-124))
    w.nav:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if not w.dead then w:revealNav() end end)
    local profile=frame(sidebar,12,0,U(1,-24,0,63))
    profile.Position=U(0,12,1,-63)
    w.profile=profile
    frame(profile,0,0,U(1,0,0,1),0,edge)
    local image=new("ImageLabel",profile,{BackgroundColor3=field,Position=offset(2,14),Size=offset(35,35),
        Image="rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150"})
    round(image,18)
    stroke(image,edge)
    stroke(frame(profile,28,40,9,9,ink,5),side).Thickness=2
    addProfileTier(w,profile,o.Tier)
    w.bar=frame(main,179,0,U(1,-179,0,60))
    w.crumb=label(w.bar,"",10,0,110,49,16,ink,"SemiBold")
    w.sep=icon(w,w.bar,"down",0,18,13,muted)
    w.sep.Rotation=-90
    w.title=label(w.bar,"",90,0,140,49,16,ink,"Bold")
    w.crumb:GetPropertyChangedSignal("TextBounds"):Connect(function() w:layoutTitle() end)
    w.content=new("CanvasGroup",main,{BackgroundTransparency=1,Size=U(1,-194,1,-69),Position=offset(190,61)})
    if o.Footer~=false then createFooter(w,main,o) end
    do
        local holder=right(frame(w.bar,0,0,28,28,white,14),10,11)
        holder.Name="Close"
        holder.BackgroundTransparency=1
        local glyph=icon(w,holder,"close",6,6,16,dim)
        local button=hit(holder,function() w:SetVisible(false) end)
        w:hover(button,holder,1,.91)
        button.MouseEnter:Connect(function() w:animate(glyph,{Rotation=90,ImageColor3=white},.21) end)
        button.MouseLeave:Connect(function() w:animate(glyph,{Rotation=0,ImageColor3=dim},.18) end)
    end
    attachSearch(w,w.bar)
    local tip=new("CanvasGroup",w.host,{Name="Tooltip",BackgroundTransparency=1,BorderSizePixel=0,
        Visible=false,Interactable=false,ZIndex=70})
    w.tooltip=tip
    local bubble=frame(tip,4,4,U(1,-8,1,-8),0,nil,9)
    shadow(bubble,9)
    local fill=frame(bubble,0,0,U(1,0,1,0),0,white,9)
    gradient(fill,hex("141414"),hex("080808"))
    stroke(fill,hex("393939"),.28)
    w.tipText=label(fill,"",12,0,U(1,-24,1,0),0,14,ink,"Medium")
    w.tipText.TextWrapped=true
    createWatermark(w,o.Title or "Aetheris",o.Watermark~=false)
    createKeyTray(w,o.KeybindTray~=false)
    w.toasts=frame(w.host,0,0,276,0)
    w.toasts.Position=U(1,-292,1,-16)
    w.toasts.ZIndex=80
    new("UIListLayout",w.toasts,{Padding=UDim.new(0,8),VerticalAlignment=Enum.VerticalAlignment.Bottom,SortOrder=Enum.SortOrder.LayoutOrder})
    local size=o.Size or offset(760,560)
    w.width,w.height,w.sidebar=760,560,168
    w.requested=V(size.X.Offset+size.X.Scale*w.host.AbsoluteSize.X,size.Y.Offset+size.Y.Scale*w.host.AbsoluteSize.Y)
    local function fit()
        w:layoutKeys()
        w:close()
        w:SetWindowSize(w.requested.X,w.requested.Y)
    end
    w.host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    connectInput(w)
    Library.Windows[w]=true
    focus(w)
    main.InputBegan:Connect(function(i) if press(i) then focus(w) end end)
    w:SetVisible(true)
    w:SetCursor(o.Cursor~=false)
    return w
end

-- Configs are plain data. Native clients can supply a storage adapter.
local saved={checkbox=true,slider=true,text=true,combo=true,multi=true,color=true,keybind=true}
function Window:GetConfig()
    local data={}
    for id,c in self.Options do
        if saved[c.kind] and not self.ConfigIgnore[id] and c.opts.Save~=false then
            local item={t=c.kind,v=c.Value}
            if c.kind=="color" then item.v={c.Value.R,c.Value.G,c.Value.B,c.Alpha}
            elseif c.kind=="keybind" then
                item.v=nil
                item.mode=c.Mode
                if c.Value then item.key={enum=tostring(c.Value.EnumType),name=c.Value.Name} end
            elseif c.kind=="multi" then item.v=table.clone(c.Value) end
            data[id]=item
        end
    end
    return data
end
local function applyKey(c,item)
    local k=item.key
    c:SetValue(k and Enum[k.enum][k.name] or nil)
    c:SetMode(item.mode)
end
local function applyColor(c,v) c:SetValue(Color3.new(v[1],v[2],v[3]),v[4]) end
function Window:ApplyConfig(data)
    if type(data)~="table" then return false,"Invalid profile" end
    if data.Enabled and not data.Notifications and not self.Options.Enabled and self.Options.Notifications then
        data=table.clone(data)
        data.Notifications=data.Enabled
    end
    local ok,err=pcall(function()
        for id,item in data do
            local c=self.Options[id]
            if c and saved[c.kind] and not self.ConfigIgnore[id] and c.opts.Save~=false and item.t==c.kind then
                if c.kind=="color" then applyColor(c,item.v)
                elseif c.kind=="keybind" then applyKey(c,item)
                else
                    c:SetValue(item.v)
                    if c.Binder and item.mode then applyKey(c.Binder,item) end
                    if c.Colors and item.colors then
                        for i,v in item.colors do if c.Colors[i] then applyColor(c.Colors[i],v) end end
                    end
                end
            end
        end
    end)
    return ok,err
end
local memory={}
local function validName(name)
    return type(name)=="string" and #name<=60 and name:match("^[%w_%-][%w_ %-]*$")~=nil
end
function Window:StorageMode()
    if self.Storage then return "Custom" end
    if writefile and readfile and makefolder and isfolder and listfiles and delfile then return "Local" end
    return "Session only"
end
function Window:storage(method,name,contents)
    if self.Storage then return self.Storage[method](name,contents) end
    local folder=self.ConfigFolder
    local path=folder.."/"..name
    if self:StorageMode()=="Session only" then
        memory[folder]=memory[folder] or {}
        local m=memory[folder]
        if method=="list" then local out={} for k in m do table.insert(out,k) end return out end
        if method=="read" then return assert(m[name],"Profile not found") end
        m[name]=contents
        return
    end
    local prefix=""
    for part in folder:gmatch("[^/]+") do
        prefix=prefix=="" and part or prefix.."/"..part
        if not isfolder(prefix) then makefolder(prefix) end
    end
    if method=="list" then return listfiles(folder) end
    if method=="read" then return readfile(path) end
    if method=="delete" then return delfile(path) end
    return writefile(path,contents)
end
function Window:ListConfigs()
    local ok,files=pcall(self.storage,self,"list","")
    self.storageReadable=ok and type(files)=="table"
    local names={}
    if self.storageReadable then
        for _,path in files do
            local name=path:match("([^/\\]+)%.json$")
            if validName(name) then table.insert(names,name) end
        end
    end
    table.sort(names)
    return names
end
function Window:SaveConfig(name)
    if not validName(name) then return false,"Invalid profile name" end
    return pcall(function() self:storage("write",name..".json",Http:JSONEncode(self:GetConfig())) end)
end
function Window:LoadConfig(name)
    if not validName(name) then return false,"Invalid profile name" end
    local ok,data=pcall(function() return Http:JSONDecode((self:storage("read",name..".json"))) end)
    if not ok then return false,data end
    return self:ApplyConfig(data)
end
function Window:DeleteConfig(name)
    if not validName(name) then return false,"Invalid profile name" end
    return pcall(self.storage,self,"delete",name..".json")
end
function Window:SetAutoloadConfig(name)
    if name~="" and not validName(name) then return false end
    return pcall(self.storage,self,"write","autoload.txt",name)
end
function Window:GetAutoloadConfig()
    local ok,v=pcall(self.storage,self,"read","autoload.txt")
    return ok and validName(v) and v or nil
end

-- Optional panels for the Home page. All readouts are local to this window.
local function runtimeName()
    if RunService:IsStudio() then return "Roblox Studio", "Studio" end
    if type(identifyexecutor)=="function" then
        local ok,name,version=pcall(identifyexecutor)
        if ok and type(name)=="string" and name:find("%S") then
            local v=type(version)=="string" or type(version)=="number"
            return name,v and tostring(version) or "Not reported"
        end
    end
    return "Not reported","Not reported"
end

-- Keep the readout aligned with the panel at every display scale.
local function attachStrip(w,title)
    if w.strip then return end
    -- CanvasGroup clips children. Reserve space for the glow on every side.
    local group=new("CanvasGroup",w.panel,{Name="SessionStrip",Size=offset(438,56),
        AnchorPoint=V(.5,.75),Position=U(.5,0,0,-9),GroupTransparency=1,
        BackgroundTransparency=1,BorderSizePixel=0,Interactable=false,ZIndex=4})
    local holder=frame(group,14,14,U(1,-28,1,-28),0)
    overlayGlow(holder,8)
    local strip=frame(holder,0,0,U(1,0,1,0),0,base,8)
    stroke(strip,hex("343434"),.15)
    label(strip,title or "Aetheris",12,0,64,28,14,ink,"Bold")
    frame(strip,78,12,5,5,dim,3)
    local username=label(strip,player.Name,90,0,146,28,13,ink,"SemiBold")
    local ping=label(strip,"— ms",0,0,58,28,13,dim,"Medium","Center")
    local fps=label(strip,"— FPS",0,0,64,28,13,ink,"SemiBold","Center")
    local players=label(strip,"",0,0,79,28,13,dim,"Medium","Center")
    local dividers={}
    for i=1,3 do dividers[i]=frame(strip,0,9,1,10,hex("333333")) end
    local function fit()
        local x=99+math.clamp(math.ceil(username.TextBounds.X/w.scale.Scale),32,146)
        for i,metric in ipairs({ping,fps,players}) do
            dividers[i].Position=offset(x,9)
            metric.Position=offset(x+1,0)
            x=x+metric.Size.X.Offset+1
        end
        group.Size=offset(x+5+28,56)
    end
    username:GetPropertyChangedSignal("TextBounds"):Connect(fit)
    w.scale:GetPropertyChangedSignal("Scale"):Connect(fit)
    w.strip,w.stripFace,w.stripStats=group,strip,{Ping=ping,FPS=fps,Players=players}
    w:SetWindowSize(w.requested.X,w.requested.Y)
    fit()
    w:syncStrip()
end

local function selectServer(rows,current,lowest,skip)
    local choice,count=nil,0
    for _,server in ipairs(rows) do
        if type(server)=="table" and type(server.id)=="string" and server.id~="" and server.id~=current
            and not skip[server.id] and type(server.playing)=="number" and type(server.maxPlayers)=="number"
            and server.playing>0 and server.playing<server.maxPlayers then
            count=count+1
            if not choice or (lowest and server.playing<choice.playing)
                or (not lowest and math.random(count)==1) then choice=server end
        end
    end
    return choice
end

local function findServer(w,lowest,skip)
    local url=("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullGames=true&limit=100")
        :format(game.PlaceId,lowest and "Asc" or "Desc")
    local cursor=""
    for _=1,3 do
        if w.dead then return nil end
        local body=game:HttpGet(url..cursor)
        local data=Http:JSONDecode(body)
        if type(data)~="table" or type(data.data)~="table" then error("Invalid server response") end
        local chosen=selectServer(data.data,game.JobId,lowest,skip)
        if chosen then return chosen.id end
        if type(data.nextPageCursor)~="string" or data.nextPageCursor=="" then break end
        cursor="&cursor="..Http:UrlEncode(data.nextPageCursor)
    end
end

local function buildServers(page)
    local w=page.w
    local section=page:AddRightSection("Servers","layers")
    local service=game:GetService("TeleportService")
    local status=section:AddStatus({Id="ServerStatus",Text="Ready",Color=hex("83D6A1")})
    local pending,failed={},{}
    local active=nil
    local function finish(request,message)
        if w.dead or active~=request then return end
        if w.hopTimer then task.cancel(w.hopTimer) w.hopTimer=nil end
        active=nil
        if request.target then failed[request.target]=os.clock()+45 end
        for _,button in ipairs(pending) do button:SetDisabled(false) end
        status:SetStatus(message,hex("E2B67D"))
    end
    w:watch(service.TeleportInitFailed,function(p,_,_,place,options)
        if p~=player or not active or not active.target or place~=game.PlaceId then return end
        if options and options.ServerInstanceId~="" and options.ServerInstanceId~=active.target then return end
        finish(active,"Join failed. Try again.")
    end)
    local function start(mode)
        if w.dead or active then return end
        if RunService:IsStudio() or game.PlaceId<=0 or game.JobId=="" then
            status:SetStatus("Requires a live server",hex("E2B67D"))
            return
        end
        local request={}
        active=request
        for _,button in ipairs(pending) do button:SetDisabled(true) end
        status:SetStatus("Finding a server...",w.Accent)
        w.hopTimer=task.delay(18,function()
            w.hopTimer=nil
            finish(request,"Timed out. Try again.")
        end)
        for id,expires in pairs(failed) do if expires<=os.clock() then failed[id]=nil end end
        local ok,target=true,game.JobId
        if mode~="rejoin" then ok,target=pcall(findServer,w,mode=="low",failed) end
        if w.dead or active~=request then return end
        if not ok then finish(request,"Server list unavailable") return end
        if not target then finish(request,"No other open servers") return end
        request.target=target
        status:SetStatus("Joining server...",w.Accent)
        local sent=pcall(function() service:TeleportToPlaceInstance(game.PlaceId,target,player) end)
        if not sent then finish(request,"Could not join. Try again.") end
    end
    local function action(id,title,ico,mode)
        table.insert(pending,section:AddButton({Id=id,Text=title,Icon=ico,Confirm=true,ConfirmText="Join",
            Callback=function() start(mode) end}))
    end
    action("ServerHop","Server hop","move-diagonal","hop")
    action("LowestServer","Join lowest player server","user","low")
    action("Rejoin","Rejoin current server","undo","rejoin")
    return section
end

function Page:BuildHome(o)
    o=o or {}
    local w=self.w
    if o.Strip~=false then attachStrip(w,o.Brand) end
    local session=self:AddLeftSection("Session","user")
    session:AddBanner({
        Text=o.Title or "AETHERIS", Subtitle="@"..player.Name, Height=80,
        From=o.From or hex("050505"), To=o.To or hex("2B2B2B"),
    })
    local elapsed=session:AddReadout("SessionAge",{Text="Uptime",Default="00:00:00"})
    session:AddReadout("ServerKind",{Text="Server",Default=RunService:IsStudio() and "Studio"
        or (game.PrivateServerId~="" and "Private" or "Public")})
    local population=session:AddReadout("Population",{Text="Players"})
    local capacity=session:AddProgress({Text="Server capacity"})
    local function refreshPlayers()
        if w.dead then return end
        local count,limit=#Players:GetPlayers(),math.max(1,Players.MaxPlayers)
        population:SetValue(("%d / %d"):format(count,limit))
        if w.stripStats then w.stripStats.Players.Text=count..(count==1 and " player" or " players") end
        capacity:SetValue(count/limit)
    end
    w:watch(Players.PlayerAdded,refreshPlayers)
    w:watch(Players.PlayerRemoving,function() task.defer(refreshPlayers) end)
    refreshPlayers()

    local performance=self:AddLeftSection("Performance","activity")
    local fps=performance:AddReadout("FrameRate",{Text="Frame rate"})
    local ping=performance:AddReadout("NetworkPing",{Text="Ping"})
    local resolution=performance:AddReadout("Resolution",{Text="Viewport"})
    local frames,period=0,0
    local function refresh()
        local age=math.floor(os.clock()-w.startedAt)
        elapsed:SetValue(("%02d:%02d:%02d"):format(math.floor(age/3600),math.floor(age/60)%60,age%60))
        if period>0 then fps:SetValue(("%d FPS"):format(math.round(frames/period))) end
        local ok,latency=pcall(function() return player:GetNetworkPing() end)
        ping:SetValue(ok and type(latency)=="number" and ("%d ms"):format(math.round(latency*1000)) or "Unavailable")
        if w.stripStats then
            w.stripStats.Ping.Text=ping.Value=="Unavailable" and "— ms" or ping.Value
            w.stripStats.FPS.Text=period>0 and fps.Value or "— FPS"
        end
        local size=w.host.AbsoluteSize
        resolution:SetValue(("%d × %d"):format(size.X,size.Y))
    end
    refresh()
    w:watch(RunService.RenderStepped,function(dt)
        if w.dead or not w.visible or w.minimized or (w.current~=self and not w.strip) or not w.gui.Enabled then
            frames,period=0,0
            return
        end
        frames=frames+1
        period=period+dt
        if period>=1 then refresh() frames,period=0,0 end
    end)

    local runtime=self:AddRightSection("Runtime","bolt",{PlainIcon=true})
    local name,version=runtimeName()
    runtime:AddReadout("ExecutorName",{Text="Executor",Default=name,Tooltip=name})
    runtime:AddReadout("ExecutorVersion",{Text="Version",Default=version,Tooltip=version})
    local isVolt=name:lower():match("^%s*volt%s*$")~=nil
    runtime:AddReadout("ExecutorSupport",{
        Text="Support",Default=isVolt and "100% supported" or "Not sure",
        Tooltip="Preset by executor name. No UNC test was run.",
    })
    runtime:AddReadout("ClientInput",{Text="Input",Default=Input.KeyboardEnabled and "Keyboard"
        or (Input.TouchEnabled and "Touch" or "Gamepad")})
    runtime:AddReadout("PlaceId",{Text="Place ID",Default=tostring(game.PlaceId)})
    runtime:AddReadout("PlaceVersion",{Text="Place version",Default=tostring(game.PlaceVersion)})

    local servers=buildServers(self)
    return {Session=session,Performance=performance,Runtime=runtime,Servers=servers}
end

function Page:BuildProfiles()
    local w=self.w
    local save=self:AddLeftSection("Save profile","save")
    local name=save:AddInput("ProfileName",{Text="Name",Default="Default",Save=false})
    local saved=self:AddRightSection("Saved profiles","folder")
    local list=saved:AddDropdown("Profile",{Text="Profile",Values={},Save=false})
    local status
    local function report(message,ok,err)
        local text=ok and message or tostring(err or "Profile unavailable")
        status:SetStatus(text,ok and hex("83D6A1") or hex("E9A187"))
        w:Notify("Profiles",text)
        return ok
    end
    local load,delete,startup
    local function refresh(selected)
        local names=w:ListConfigs()
        list:SetItems(names,selected)
        for _,item in ipairs({list,load,delete,startup}) do item:SetDisabled(#names==0) end
    end
    save:AddButton({Text="Save profile",Icon="save",Style="Primary",Callback=function()
        if report("Profile saved",w:SaveConfig(name.Value)) then refresh(name.Value) end
    end})
    status=save:AddStatus({Text=w:StorageMode()=="Session only" and "Session only" or "Ready"})
    load=saved:AddButton({Text="Load profile",Icon="play",Callback=function()
        report("Profile loaded",w:LoadConfig(list.Value))
    end})
    delete=saved:AddButton({Text="Delete profile",Icon="trash-2",Style="Destructive",
        ConfirmText="Delete",Confirm="Delete the selected profile?",Callback=function()
            local target=list.Value
            if report("Profile deleted",w:DeleteConfig(target)) then
                if w:GetAutoloadConfig()==target then w:SetAutoloadConfig("") end
                refresh()
            end
        end})
    saved:AddDivider()
    startup=saved:AddButton({Text="Load on startup",Callback=function()
        report("Startup profile set",w:SetAutoloadConfig(list.Value))
    end})
    saved:AddButton({Text="Clear startup profile",Callback=function()
        report("Startup profile cleared",w:SetAutoloadConfig(""))
    end})
    refresh()
    return {Name=name,List=list,Refresh=refresh}
end

function Window:LoadAutoloadConfig()
    local name=self:GetAutoloadConfig()
    if not name then return false,"No startup profile" end
    return self:LoadConfig(name)
end

-- Millionware constructor aliases.
function Window:AddSection(tab,sub,title,column)
    local page=self.tabs[tab] or self:AddTab(tab)
    if sub then for _,s in page.subs do if s.name==sub then page=s break end end end
    return page:section(title,"layers",column==2 and 2 or 1)
end
function Section:Checkbox(txt,default,fn,opt)
    opt=opt or {}
    local c=self:AddToggle(opt.flag or txt,{Text=txt,Default=default,Callback=fn})
    if opt.keybind then c:AddKeybind(c.id.."_key",{Default=opt.keybind,Mode=opt.mode}) end
    if opt.color then
        for i,v in type(opt.color)=="table" and opt.color or {opt.color} do
            c:AddColorPicker(c.id.."_color"..(i>1 and i or ""),{Default=v,Alpha=opt.alpha,Callback=opt.colorCallback})
        end
    end
    if opt.options then
        local sub=self.page:section(txt,"sliders",self.column,{Collapsed=true})
        opt.options(sub)
    end
    return c
end
function Section:Slider(txt,low,high,default,fn,opts)
    opts=opts or {}
    return self:AddSlider(opts.flag or txt,{Text=txt,Min=low,Max=high,Default=default,Callback=fn,Format=opts.format,Rounding=opts.rounding or (opts.isInt and 0 or 2)})
end
function Section:SliderInt(t,a,b,d,f,fmt,id) return self:Slider(t,a,b,d,f,{format=fmt,flag=id,isInt=true}) end
function Section:SliderFloat(t,a,b,d,f,fmt,id) return self:Slider(t,a,b,d,f,{format=fmt,flag=id,rounding=tonumber((fmt or ""):match("%%%.(%d+)f")) or 2}) end
function Section:Combo(t,list,d,f,id) return self:AddDropdown(id or t,{Text=t,Values=list,Default=d,Callback=f}) end
function Section:MultiCombo(t,list,d,f,id) return self:AddDropdown(id or t,{Text=t,Values=list,Default=d,Multi=true,Callback=f}) end
function Section:ColorPicker(t,d,f,a,id) return self:AddColorPicker(id or t,{Text=t,Default=d,Callback=f,Alpha=a}) end
function Section:Keybind(t,d,f,id,o) return self:AddKeybind(id or t,{Text=t,Default=d,Callback=f,Mode=o and o.mode}) end
function Section:TextInput(t,d,f,p,id) return self:AddInput(id or t,{Text=t,Default=d,Callback=f,Placeholder=p}) end
function Section:Button(t,f) return self:AddButton({Text=t,Callback=f}) end
function Section:Spacing(px) return control(self,nil,{},"space",px) end
function Section:SetItemVisible(c,v) c:SetVisible(v) end
Section.Label=Section.AddLabel
Section.Separator=Section.AddDivider
for _,method in {"AddTab","AddSection","SelectTab","SelectSubtab","SetAccent","SetTheme","Toggle","SetToggleKey",
    "SetVisible","SetWindowSize","Notify","GetConfig","ApplyConfig","ListConfigs","LoadConfig","SaveConfig",
    "DeleteConfig","SetAutoloadConfig","GetAutoloadConfig"} do
    Library[method]=function(self,...)
        local w=self.current or self:CreateWindow()
        self.ConfigIgnore=w.ConfigIgnore
        return w[method](w,...)
    end
end
function Library:Unload()
    for w in self.Windows do w:Unload() end
    self.Options,self.Flags={},{}
end
Library.Destroy=Library.Unload

--[[
ISC License

Copyright (c) 2026 Lucide Icons and Contributors

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

---

The following Lucide icons are derived from the Feather project:

airplay, alert-circle, alert-octagon, alert-triangle, aperture, arrow-down-circle, arrow-down-left, arrow-down-right, arrow-down, arrow-left-circle, arrow-left, arrow-right-circle, arrow-right, arrow-up-circle, arrow-up-left, arrow-up-right, arrow-up, at-sign, calendar, cast, check, chevron-down, chevron-left, chevron-right, chevron-up, chevrons-down, chevrons-left, chevrons-right, chevrons-up, circle, clipboard, clock, code, columns, command, compass, corner-down-left, corner-down-right, corner-left-down, corner-left-up, corner-right-down, corner-right-up, corner-up-left, corner-up-right, crosshair, database, divide-circle, divide-square, dollar-sign, download, external-link, feather, frown, hash, headphones, help-circle, info, italic, key, layout, life-buoy, link-2, link, loader, lock, log-in, log-out, maximize, meh, minimize, minimize-2, minus-circle, minus-square, minus, monitor, moon, more-horizontal, more-vertical, move, music, navigation-2, navigation, octagon, pause-circle, percent, plus-circle, plus-square, plus, power, radio, rss, search, server, share, shopping-bag, sidebar, smartphone, smile, square, table-2, tablet, target, terminal, trash-2, trash, triangle, tv, type, upload, x-circle, x-octagon, x-square, x, zoom-in, zoom-out

The MIT License (MIT) (for the icons listed above)

Copyright (c) 2013-present Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]
function Window.png() return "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" end
atlasData="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFTlZVSAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlSPj1QGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS9/////70UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQeOb/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw5Tz4oBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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0///OQAAAAA2//97AAAAAAAAAAAYSUgYAAAAAAAAAAB9//80AAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAADcnJyAqurqwAElZWVAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cC1dXVAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAABDo////////////////////////////////5w8AAAAAB+//7FExeaebUgIAAAAAAAACUpuneDFR7f/uBwAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAOOjo4Bq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANycnICVVVVAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAANsD7///////////////////////////7wDQAAAAAAAB+//////////+4CQAAAAAJuf//////////fgAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZL8/////////5UAAAAAlv/////////8kAEAAAAAkP//KAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAp//+PAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKWt7RQgp4P/5DAAADfn/3ygIRXtrKQAAAAAAAFD//+mtqqqqqqqqqqqqqqqqqqqqqqqqqqqt6v//TgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUv//jVVVVVVVVf//pgAAp///VVVVVVVVjf//UgAAAAAAAAAAAAAAAAAAA0gYAAAYSAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHT//0QAAEX//3MAAAAAAAAAAAAAAAAAs///////////////////////////////////sQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACb+/////////////3kAAHr//////////////iUAAAAAAAAAAAAAAAAAAHz/4SYm4f98AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAt///IJSXJ//8sAAAAAAAAAAAAAAAAAAV81Pz///////////////////////////zUegQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgf7//////////8gMAAAMyf///////////oAAAAAAAAAAAAAAAAAAAAB+////////fgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALv///////+6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAlUlVVVVVVVToEAAAAAAQ7VVVVVVVVUiQAAAAAAAAAAAAAAAAAAAAAB7n/////uAcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAWx//////GFQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADVpiYVAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJTi4tTAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56fh3A/BQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T///////////GsOwAAAAAAAAAAAAAAAAAAGklVZIZYVVVVVVVVVVVVRxQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////+9MAAAAAAAAAAAAAAMnP/////////////////////8iAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAV+1fz///////////////////////////zVfAUAAAAAAAAAACja////4pNIKAsLIkGDzf////drAAAAAAAAAAAAnP////////////////////////+xBgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAG0//////////////////////////////////+zAAAAAAAAAEHv///jYwMAAAAAAAAAAAA8u////5cBAAAAAAAAGf7/3WFV///GVVVVVVVVVVVVZ+f//7EGAAAAAAAAAAAAAAAAAAAAAAaEhAQAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABR///oraqqqqqqqqqqqqqqqqqqqqqqqqqqren//1AAAAAAACjv//+vDAAAAAAAAAAjLgAAAABm9v//hAAAAAAAAEn//2EAAP//qQAAAAAAAAAAAAAn5f//sQYAAAAAAAAAAAAAAAAAAAax//9GAADx////////////////RgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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/1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAAACfm/////WMAAAAAAACc/v/////////////ZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUf//6a2qqqqqqqqqqqqqqqqqqqqqqqqqqq3q//9OAAAAAAAn7///sQ0AAAAAAAB3//+iAAAAAAAAAAAAAAAAAABJ//9iAAD//6kAAAAAAAAAAAAAqf//AABi//9JAAAAAAAAJ+X//WMAAAAAAAAA8f///////////////0YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACz//////////////////////////////////+xAAAAAAAAAEDv///lZQQAAAAABdX/7QAAAAAAAAAAAAAAAAAAGf7/3mJV///GVVVVVVVVVVVVVcb//1Vi3//+GAAAAAAAAAAjnlIAAAAAAAAAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABXzU/P///////////////////////////NN6BAAAAAAAAAAAJ9n////jlUkoDA/V/+0AAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPivf///////////+iAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAekeL////////ZGAAAAAAAAAAAAAAAAAAAAAAAGElVZIZYVVVVVVVVVVVVVViGZFVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnqJuDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABNWyDnp6CazMBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1/p6qqqqqnfy0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACNKSiIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB+T5P//////////45IeAAAAAAAAAAAAAAAAAAAAAAAAAGn6///////////5ZwAAAAAAAAAAAAAAAAAAAAAAAjZNIQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE1bIOenoJrMwEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMMj0JAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH5Pk///////////jkh4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGklVVVVVVVVVVVVVVVVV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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABGCgBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABpJVVVVVVVVVVVVVVVVVVVVVVVVSRkAAAAAAAAAAAAAAAAAAAAAAAAAAB3e//+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADJz////////////////////////////+mgsAAAAAAAAAAAAAAAAAAAAAABna////5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ9nZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAJz///////////////////////////////+aAAAAAAAAAAAAAAAAAAAAABXU/////7cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//0YAAAAAAAAAAAAAAAAAAAAAAAAAABn+/91hVVVVVVVVVVVVVVVVVVVVVVVVYd7//hgAAAAAAAAAAAAAAAAAABPR///9//9nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//7AEAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9hAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAAAAAAAAAAAAAA/L///OyP/9GQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAvD///RIfn/wgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAdp+bmphwAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAArA///YF1v//3EAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAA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"
return Library
