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
local cells = {home=0,layers=1,sliders=2,search=3,down=4,close=5,minus=6,check=7,plus=8,sparkles=9,activity=10,clock=11,grid=12,bell=13,settings=14,folder=15,keyboard=16,palette=17,save=18,list=19,user=20,info=21,trash=22,play=23,moon=24,target=25,resize=26,restore=27,undo=28,image=29,bolt=30,chart=31,eye=32,["rotate-ccw"]=33,kraken=34,["gpo-monster"]=35,["gpo-world"]=36,["gpo-player"]=37,["gpo-movement"]=38,["aetheris-home"]=39,["aetheris-profiles"]=40,["aetheris-preferences"]=41,["entity-farm"]=42,["gpo-lobby"]=43}
-- Lucide 1.8.0, https://lucide.dev. Accept both canonical and legacy icon names.
cells["birdhouse"] = 39
cells["user-pen"] = 40
cells["user-cog"] = 41
cells["house"] = 0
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
            local path="Aetheris-Lobby-Gateway-8.png"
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
        obj.ImageRectOffset=name=="logo" and V(0,0) or (j>=32 and V(32*((j-32)%4),128+32*math.floor((j-32)/4)) or V(128+32*(j%4),32*math.floor(j/4)))
        obj.ImageRectSize=name=="logo" and V(128,128) or V(32,32)
    end
    return obj
end
-- Lucide eye and rotate-ccw share the native atlas and its unload lifecycle.
function Window:CreateIcon(parent,name,size,color)
    return icon(self,parent,name,0,0,size or 20,color or white)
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
function Window:stopDrag()
    local current=self.drag
    self.drag=nil
    if current and current[3] then current[3]() end
end
function Window:close()
    self:stopDrag()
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
local function drag(w,obj,fn,onState)
    local function move(pos)
        local delta=V(pos.X,pos.Y)-obj.AbsolutePosition
        fn(clamp(delta.X/math.max(1,obj.AbsoluteSize.X),0,1),clamp(delta.Y/math.max(1,obj.AbsoluteSize.Y),0,1))
    end
    obj.Active=true
    obj.InputBegan:Connect(function(i)
        if press(i) then
            w:stopDrag()
            if onState then onState(true) end
            w.drag={i,move,onState and function() onState(false) end}
            move(i.Position)
        end
    end)
end
function Section:AddSlider(id,o)
    local c=control(self,id,o,"slider",46)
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
    local valueWidth=math.clamp(math.ceil(math.max(minimum,maximum))+8,28,144)
    label(c.node,o.Text or id,0,0,U(1,-valueWidth-12,0,20),0,14)
    local b,bg,valueLine=inputField(c.node,"",0,0,valueWidth,21,w,5)
    bg.Name="SliderValueField"
    b.Name="SliderValue"
    bg.BackgroundTransparency=1
    valueLine.Transparency=1
    right(bg,0,0)
    b.Size=U(1,-6,1,0)
    b.Position=offset(3,0)
    b.TextXAlignment=Enum.TextXAlignment.Right
    b.TextSize=13
    b.FontFace=face("SemiBold")
    b.TextColor3=ink
    local rail=frame(c.node,0,21,U(1,0,0,25))
    rail.Name="SliderRail"
    local bar=frame(rail,28,11,U(1,-56,0,3),0,hex("303036"),2)
    bar.Name="SliderTrack"
    local filled=track(bar,0,3)
    filled.Name="SliderFill"
    w:paint(filled,function(win) filled.BackgroundColor3=win.Accent end)
    local thumb=frame(bar,0,0,0,0)
    thumb.Name="SliderHandle"
    local knob=frame(thumb,0,0,11,11,ink,6)
    knob.Name="SliderThumb"
    knob.AnchorPoint=V(.5,.5)
    local knobLine=stroke(knob,black,.45)
    local halo=frame(knob,0,0,21,21,w.Accent,11)
    halo.Name="SliderHalo"
    halo.AnchorPoint=V(.5,.5);halo.Position=U(.5,0,.5,0)
    halo.BackgroundTransparency=1;halo.ZIndex=0
    local area=frame(rail,28,0,U(1,-56,1,0))
    area.Name="SliderHit"
    area.ZIndex=3
    local hovered,editing=false,false
    local function feedback()
        local active=c.dragging or editing
        local hot=hovered or active
        w:animate(knob,{Size=active and offset(13,13) or hot and offset(12,12) or offset(11,11)},.13)
        w:animate(halo,{BackgroundTransparency=active and .93 or hot and .97 or 1},.13)
        w:animate(b,{TextColor3=ink},.13)
        w:animate(bg,{BackgroundTransparency=editing and .1 or 1},.13)
        w:animate(valueLine,{Color=hex("505050"),Transparency=editing and .45 or 1},.13)
        w:animate(knobLine,{Color=black,Transparency=active and .2 or .45},.13)
    end
    c.node.MouseEnter:Connect(function() hovered=true;feedback() end)
    c.node.MouseLeave:Connect(function() hovered=false;feedback() end)
    w:paint(halo,function(win)
        halo.BackgroundColor3=win.Accent
        knob.BackgroundColor3=win.Accent
    end)
    local function stepButton(direction)
        local holder=frame(rail,0,3,20,20,hex("202024"),10)
        holder.Name=direction<0 and "SliderDecrease" or "SliderIncrease"
        if direction>0 then right(holder,0,3) end
        local glyph=label(holder,direction<0 and "-" or "+",0,0,U(1,0,1,0),0,13,dim,"SemiBold","Center")
        local buttonHovered=false
        w:paint(glyph,function(win) glyph.TextColor3=buttonHovered and win.Accent or dim end)
        local button=hit(holder,function()
            if c.disabled or hi==lo then return end
            w:stopDrag()
            local nextValue=direction<0 and math.max(lo,c.Value-step) or math.min(hi,c.Value+step)
            -- The maximum can sit between increments; stepping back still moves one notch.
            if direction<0 and c.Value==hi then
                nextValue=math.max(lo,lo+(math.ceil((hi-lo)/step)-1)*step)
            end
            c:SetValue(nextValue)
        end)
        button.Name="SliderStepButton"
        button.MouseEnter:Connect(function()
            buttonHovered=true
            w:animate(holder,{BackgroundColor3=hex("303035")},.12)
            w:animate(glyph,{TextColor3=w.Accent},.12)
        end)
        button.MouseLeave:Connect(function()
            buttonHovered=false
            w:animate(holder,{BackgroundColor3=hex("202024")},.12)
            w:animate(glyph,{TextColor3=dim},.12)
        end)
        return holder,glyph
    end
    local decrease,decreaseGlyph=stepButton(-1)
    local increase,increaseGlyph=stepButton(1)
    function c:normalize(v)
        v=clamp(v,lo,hi)
        return v==hi and hi or clamp(lo+math.round((v-lo)/step)*step,lo,hi)
    end
    function c:render()
        local t=hi==lo and 0 or (self.Value-lo)/(hi-lo)
        local fillProps={Size=U(t,0,1,0),BackgroundTransparency=t>0 and 0 or 1}
        local thumbProps={Position=U(t,0,.5,0)}
        if self.dragging then
            for object,properties in pairs({[filled]=fillProps,[thumb]=thumbProps}) do
                if w.motion[object] then w.motion[object]:Cancel();w.motion[object]=nil end
                for key,value in pairs(properties) do object[key]=value end
            end
        else
            w:animate(filled,fillProps,.12)
            w:animate(thumb,thumbProps,.12)
        end
        if not b:IsFocused() then b.Text=valueText(self.Value) end
        decreaseGlyph.TextTransparency=self.Value<=lo and .55 or 0
        increaseGlyph.TextTransparency=self.Value>=hi and .55 or 0
    end
    drag(w,area,function(t) c:SetValue(lo+(hi-lo)*t) end,function(active)
        c.dragging=active;feedback()
    end)
    b.Focused:Connect(function() editing=true;b.Text=tostring(c.Value);feedback() end)
    b.FocusLost:Connect(function() editing=false;c:SetValue(tonumber(b.Text) or c.Value);feedback() end)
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
    local row=frame(w.keyList,0,0,U(1,-2,0,22),0)
    row.Name="KeybindRow"
    local dot=frame(row,0,9,4,4,muted,2)
    dot.Name="Status"
    local name=label(row,action,12,0,U(1,-66,1,0),0,13,muted,"Medium")
    name.Name="FeatureName"
    local cap=right(frame(row,0,0,40,22),0,0)
    cap.Name="Keycap"
    local text=label(cap,"",0,0,U(1,0,1,0),0,12,muted,"Medium","Right")
    text.Name="Key"
    local keyWidth,lastBinding,lastState
    local function update(binding,on)
        if lastBinding==binding and lastState==on then return end
        lastBinding,lastState=binding,on
        local value=keyName(binding)
        keyWidth=math.clamp(6+6.5*#value,22,86)
        cap.Size=offset(keyWidth,22)
        text.Text=value
        name.Size=U(1,-keyWidth-23,1,0)
        local color=on and white or muted
        w:animate(name,{TextColor3=color},.14)
        w:animate(text,{TextColor3=color},.14)
        w:animate(dot,{BackgroundColor3=color},.14)
    end
    return {node=row,update=update,width=function()
        return math.max(name.TextBounds.X,#action*6.4)+(keyWidth or 32)+36
    end}
end
function Window:layoutKeys()
    local y,width=0,198
    for _,binding in self.binds do
        local row=binding.trayRow
        if row then
            local visible=binding.Value~=nil and binding.Value~=self.key and binding.Mode~="Always"
            row.node.Visible=visible
            if visible then
                row.node.Position=offset(0,y)
                y+=24
                width=math.max(width,row.width())
            end
        end
    end
    local empty=y==0
    self.emptyKeys.Visible=empty
    self.keyList.Visible=not empty
    local availableWidth=self.host.AbsoluteSize.X>0 and math.max(160,self.host.AbsoluteSize.X-28) or 270
    width=math.min(math.clamp(math.ceil(width),198,270),availableWidth)
    local availableHeight=self.host.AbsoluteSize.Y>0 and math.max(24,self.host.AbsoluteSize.Y-100) or y
    local height=empty and 26 or math.min(y,availableHeight)
    self:animate(self.keys,{Size=offset(width,44+height)},.14)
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
    w.keys=frame(w.host,0,0,198,70)
    w.keys.Name="KeybindTray"
    w.keys.AnchorPoint=V(0,.5)
    w.keys.Position=U(0,14,.5,0)
    w.keys.ZIndex=2
    w.keys.MouseEnter:Connect(function() w:updateCursor() end)
    local faceplate=frame(w.keys,0,0,U(1,0,1,0),0,base,7)
    faceplate.Name="Panel"
    stroke(faceplate,hex("303137"),.3)
    icon(w,faceplate,"keyboard",11,8,16,ink)
    label(faceplate,"Keybinds",34,0,U(1,-45,0,32),0,13,ink,"SemiBold")
    frame(faceplate,11,32,U(1,-22,0,1),0,hex("27282D"))
    w.keyList=scroll(faceplate,11,37,U(1,-22,1,-44))
    w.emptyKeys=label(faceplate,"No keybinds assigned.",11,34,U(1,-22,0,26),0,12,muted)
    w.emptyKeys.Name="EmptyState"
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
        value.Text=tostring(self.Value or "-")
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
local function navLabelX(page)
    if page.isGroup then return page.sub and 20 or 10 end
    return page.sub and 45 or 35
end
local function groupNav(page)
    page.isGroup=true
    page.icon.Visible=false
    local x=navLabelX(page)
    page.label.Size=U(1,-x-32,1,0)
    navMotionPreference(page.w)
    navAnimate(page.w,page.label,{Position=offset(x+(page.navState=="selected" and 2 or 0),0)},0,nil,nil,true)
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
    local gameIcon=nested and (ico=="gpo-monster" or ico=="gpo-world" or ico=="gpo-player" or ico=="gpo-movement" or ico=="entity-farm" or ico=="gpo-lobby")
    local iconSize=gameIcon and 18 or (nested and 16 or 18)
    page.icon=icon(w,f,ico,x+(gameIcon and -1 or 0),(34-iconSize)*.5,iconSize,muted)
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
        local textX=navLabelX(page)+(selected and 2 or 0)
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
    local textX=navLabelX(page)+(selected and 2 or 0)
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
    groupNav(self)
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
    if self.attachments then self:SetWindowSize(self.requested.X,self.requested.Y) end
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
    local tab=self:AddTab(name,ico or "layers",category)
    groupNav(tab)
    return tab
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
    local extent=0
    for _,dock in ipairs(self.attachments or {}) do
        local active=(not dock.Page or dock.Page==self.current) and not self.minimized
        dock.Root.Visible=active
        if active then
            local width=math.clamp(sz.X-20-484-extent-dock.Gap,dock.MinWidth,dock.Width)
            dock.Root.Position=U(1,extent+dock.Gap,0,0)
            dock.Root.Size=U(0,width,1,0)
            extent+=dock.Gap+width
        end
    end
    self.dockExtent=extent
    local scale=math.min(1,(sz.X-20)/(484+extent),(sz.Y-10)/(340+clearance))
    self.scale.Scale=math.max(.1,scale)
    self.width=math.clamp(width,484,math.max(484,(sz.X-20)/self.scale.Scale-extent))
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
-- Docks share the window's zoom, scale, lifetime and coordinate space.
function Window:AttachPanel(root,options)
    options=options or {}
    self.attachments=self.attachments or {}
    local dock={Root=root,Page=options.Page,Width=options.Width or 300,
        MinWidth=options.MinWidth or 240,Gap=options.Gap or 14}
    table.insert(self.attachments,dock)
    root.Parent=self.surface.Parent
    root.ZIndex=3
    local function fade()
        if root:IsA("CanvasGroup") then root.GroupTransparency=self.surface.GroupTransparency end
    end
    local fadeConnection=self.surface:GetPropertyChangedSignal("GroupTransparency"):Connect(fade)
    table.insert(self.events,fadeConnection)
    local owner=self
    function dock:Destroy()
        if self.dead then return end
        self.dead=true;fadeConnection:Disconnect()
        local index=table.find(owner.attachments,self)
        if index then table.remove(owner.attachments,index) end
        if not owner.dead then owner:SetWindowSize(owner.requested.X,owner.requested.Y) end
    end
    fade()
    self:SetWindowSize(self.requested.X,self.requested.Y)
    return dock
end
function Window:move()
    local sz=self.host.AbsoluteSize
    local scale=self.scale.Scale
    local extra=(self.dockExtent or 0)*scale
    local halfWidth=self.width*scale*.5
    local halfHeight=(self.minimized and 60 or self.height)*scale*.5
    local shift=self.dragOffset or V(0,0)
    local x=math.clamp(sz.X*.5-extra*.5+shift.X,10+halfWidth,math.max(10+halfWidth,sz.X-10-halfWidth-extra))
    local y=math.clamp(sz.Y*.5+shift.Y,10+halfHeight,math.max(10+halfHeight,sz.Y-10-halfHeight))
    self.panel.Position=offset(x,y)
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
    if self.attachments then
        local previousSize=self.panel.Size
        self:SetWindowSize(self.requested.X,self.requested.Y)
        self.panel.Size=previousSize
    end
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
    self:stopDrag()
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
    if w.visible and not w.minimized then
        for _,dock in ipairs(w.attachments or {}) do
            if dock.Root.Visible and inside(dock.Root,point) then return true end
        end
    end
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
        if not key or Input:GetFocusedTextBox() then return end
        -- The menu key stays available when Roblox consumes it; feature binds still respect processed input.
        if key==w.key then
            if Library.current==w or not Library.current or Library.current.key~=key then w:Toggle() end
            return
        end
        if processed then return end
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
        if w.drag and (i==w.drag[1] or (press(i) and i.UserInputType==Enum.UserInputType.MouseButton1)) then w:stopDrag() w:updateCursor() end
        local key=bindKey(i)
        if key then for _,c in w.binds do if c.Value==key and c.Mode=="Hold" then c:activate(false) end end end
    end)
    w:watch(Input.WindowFocusReleased,function()
        w.blurred=true
        w:releaseCursor()
        w:stopDrag()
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
    local dragHandle=new("TextButton",w.bar,{Name="WindowDrag",Text="",AutoButtonColor=false,
        BackgroundTransparency=1,Size=U(1,0,1,0),Selectable=false})
    dragHandle.InputBegan:Connect(function(i)
        if not press(i) or w.dead then return end
        focus(w)
        w:stopDrag()
        local start=V(i.Position.X,i.Position.Y)
        local initial=w.dragOffset or V(0,0)
        w.drag={i,function(position)
            w.dragOffset=initial+V(position.X,position.Y)-start
            w:move()
        end}
    end)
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
    local ping=label(strip,"- ms",0,0,58,28,13,dim,"Medium","Center")
    local fps=label(strip,"- FPS",0,0,64,28,13,ink,"SemiBold","Center")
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
            w.stripStats.Ping.Text=ping.Value=="Unavailable" and "- ms" or ping.Value
            w.stripStats.FPS.Text=period>0 and fps.Value or "- FPS"
        end
        local size=w.host.AbsoluteSize
        resolution:SetValue(("%d x %d"):format(size.X,size.Y))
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
function Window.png() return "iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAYAAABccqhmAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOvAAADrwBlbxySQAAnVJJREFUeF7tnQecJUXxxwVBxQRG/JsxK2YxoICCiARFFEERSQoiCJJBUXIQkCNKECRzJJWc45GzRAlHOEWy5HS3L/6/397ucV5+b/ft7d7xfnyKmek0s++6qqurq6tfMcAAAwwwwABdo1qtzgGtCB0Q6QemxewxB+96FfRDaO9I3r8qZg8wwABjBRjtrdBFUD1Me2ssNiag/fmg30APQ/Uwzbz5YvGZBt45F7QM9PaYNGbgHe+GFoa+By0GfQyaO2YPMMDYgY72EegeqBXM+0gs3jfQ5vug3aCnoU54HtoXel+sPubgXTv6YnBXTOoraPfD0J7Qvb6kCZ6BjoOWjVUGGKC/oHM52jwJJdwE2TEVCt4nWGaxWG1UoJ3PQ3bsIpTHs5AMsQD0AWgS9ByUh3UmQ5+LzY0ZeMeJvlDEpL6A5tR4nGIVbLtLXAaN+d88wMsIdKgfQdPtXRHnQm+M2ea/HjrdjIghaPWY3TOouwh0BlSB8ngU2h56UyyagbQ3QBtBD0D1uAL6LtTSTkGeavzO0Eld0BHQArGqdc+EEpqVz5PvmCtWbQnKKFjvhvLw7z8c2hRaFdoA2gO6GcrDf6tVY1MD9AN//etf59h0001fOWXKlLn++c9/zulzSod8nst8kmaaMWysQSfS2CfD5Rnxz1BDBybtlZCqdx4+zxmLtAXl5obWhG6D6nErtAbU0dBnmVjWOvVI7TTMmUlbygI94NBY1br3DSd1jaVi1aYg/6NQXtuy/VWglr8leZ+BzoHy+GXMHmAkiMz9yquvvlrG7gqpDreztCCg87waOiZ0o2GUoK1idktQ5hdQXmV31JsnZjcF+W+ELrBwHUz7NtTzb2kdaGnoQqgeps0biwbwPD9UP+K2wgvQCrGqddUwuoXvmD9WbQB5b4plEk6FXh+zO4Kyv4bS7+/UYYmYNUC3kIm33377ubzGpFf87ne/m+fwww9f5IQTTvjNSSeddPyJJ554BdebjjvuuKuhvx599NG/23fffRdeaaWVwuhIXbWCrka/iQY6zZuhKfagCDv88jG7Iygr0zpPT7gKamkhJ+9XodQw7LR9nbvTVjNbwsYxe9Sgrb7ZAGjiwOGWAk6Deu5D1FHLSfgX9JqYNUA7yPDQKxPjo9K/6rDDDvsGTH8AafedcsopldNOO6168sknZ/T3v/89EHleywiD6w4++GBHB9tK2sAsAzrLB6G77DkRLq99IWZ3Dep8Gvq3DUSoxn4sZteA9P1DiWE4bcjsC/0Cbb4O+qMviDgkZo0atHXYcJPV52PSiEB9jarJ4Ofv9YaY1TOoe1BoZRibxeQBWgFGnZPRO0hbRv83H3nkkZv87W9/u+X0008PTM99lVG+jEAYOvTQQwswefGggw4qHnHEEcVjjjmmcOyxxw5xLdNORWFA2bP/+Mc/vje2V6NNTFTQUT4EPRG6zDC07r87ZvcM68Y2Emz7QzE7A2nLhdz/wWWt3aF3xSIjBm2o2mt4y8+pxfdjkVGDtlyN0DiXTQtGAuq7mpGwSkweEaivv4a/o1ALmKWnpGOKNErvtNNO806ePHlzRvL/wPgyfQWmLh511FFDUBGhUGIaoBAoH3jggWUYvLzHHnuU999//zJ5ZQUEAqHAfVGtAM3hccr9ML1DIeP9RIQdBMozq5btrueerWAbsa0E39HQGUnTduBUIw9XE46EPhmLdQ3q6CBzCJRfvRAvQb+OxSYU+K6p4Qur1cegUfcV2shPJz4TkwfIA6YMc/Y//elPi8OwU2V85vaBkWH0AqN9+c9//nOZ0T4QI394Nt3n3Xffvfzb3/62vNVWW5V33nnnkI4QURgUTjzxxLKawyGHHLIrrwgrBxNVCNBBXHZKOBnq29TFtqBTbDiiqbMQ6RoDXcp70EJ16LiUJ8h3CVHDo0bLPP4L6Uz0zli0a1BnBUgHo7/EpL6DttWWEg6LyaMC7eidmLBRTJ7l0RdVJjJj6OQw9PowatE5vao8TFx0hEcolPfZZ5/ynnvuWd5rr73Ke++9d7hOmjQp3JuvEPjDH/5QXm211crf//73y7/+9a9DmeOPP15BUDzuuOMKp556qlOC05kKBFdZpwReJxLoIPrzJ/w4JvcNtjncdMAPYnJTkO9S3urQPy1cBzUI87LfkPs5IYWDxsZ6OJdWqLw2Fu8Z1D3ehkA5JvUdtP2V4VcEbBqTRwXa0YMyYY+Y/PIEo7qj0Jyu4UtpaQ9m3wymrx5wwAElRuoi9+W//OUv5X333Tcw9q677hpol112CSO8V9N32223kO5VIbHddtuVF1lkkfLXvva18s9+9rNQTpsA7ZXQJoacEnB/NxpDsG4n4TNRwG+zUugmw1gpJjeAPDUFhYXl82RaSzfgWCahpn2em/rS8yxj6/N+OVSPaZC+/1tAzdbhr4bcsFSjcfH8dsh3NfNl+BxU/3dJmWCJRQN4bFW+HTVd3SB9eSjhpzF5VKAdl3ITjo7JLx84yl9yySV2rrzWEO4XXnjhV8Lo+8L01W233baw3nrrldZaa63y73//+zC/J7283377BSYnv/y73/0ukPdbb711eccddwx5Mr5pagnrrrtu+QMf+EAQBD/96U9DvkJAmwFahlOCKprBs2gNwWd7IgkBfiM7Z0JTAUD6TlC9d14e5u0Qi9eA9Jbt89zRl548R8i/QWULtoB5rpsvEqs1gLy0wrFjTArg+bNQu7YDYvGuyzeBdT4bm8lA2tdD7jDWj8mjAu1oAE3YLybPspBxE3UEf7BGrazs5Zdf/qkrrrjisxdffPEnjjrqqHehwp8II1d/+MMfFpZddtnSd77znfI3v/nN8mKLLVb+0Y9+VN5mm22CkU9NwOsOO+wQ5vpbbrll+Ze//GX5xz/+cXmdddYJAmCnnXYKeV5l/je/+c3lJZdcsoxQCUZCNIBAvLdwwgknaGN4ienDkn5X9B4cd/BbtRUApDnyt2P+BMt8OFbLQFo7AaCVPuEGSBW/6e9CuisVGrc05iVo6NND8aOxWA1IT1OEvLPRRBMAeRvM7jF5VKCdLw83F7B1TJ5l0TXzO/J7hSlfjbq/5sMPP3zBE0888cxTTz01/cknn3zmkUceeYK06g033FB0pJd5v/e975U/9alPlT/0oQ+VP/rRj5Y/97nPlZdbbrnyr371q6Dyqw2o7jv6b7755uXll1++/NnPfrb8rW99q7z++utnmoBaxFve8pbyJz7xiVB/o402ClMEtQpXCbQJOB1AM/g3ecEglb53PEEH6SQA8jYCl6ssn6f8ElbDHJ+0lu3z/AnoqZDzP2gRXxdq6kVI+msgt8V+tUMZVxfyfg3Cd308FstA2nhOAXSFTrsdb47JowLtbDPcXMAyMXn2hszEHzsHTDnX3XffvdeMGTOqpVKpMjQ0VH7ppZfK06dPD89FUCgUytyXzfvXv/5Vvuqqq8pbbLFF+f3vf3/57W9/e/nd7353+Utf+lJg9jXXXLO8/fbbB+Ofqv1vfvOb8korrVR+5zvfGZhdjWDjjTcO6Z/+9KfLb3jDG8pf+cpXyqusskoQDAoPtQGXETU0ujrAFOTw+M3jvjLAb2bnTGgmAMY632U7lwvrtYzHoe2grmMNWBay87uclodtnw01dUhqBcqPuRFQ0L7eigmjWrajvjavO0NLwzslXx2zZm/whwZNYerUqX+HsasvvPDC0HPPPVd45plnys8//3yJ5xKCoPTiiy+WuQ9CgfQgBCTLXXbZZYHZv/zlL5fnn3/+8jve8Y6gHSy99NLltddeO8z/HdU19Gn9f9e73lV+61vfGqYQrgKoFcw111zlj3zkI6GOGoIGRIWDdfUbQBCUXC7cfffdF/e7x1sI8LuNqwBIIE8VX2/AvIovZkBHQy2ZlzwdcqzbzJ/Auj37EwjqjfkyoKD9ZaGEc2LyiED9tYebCejLsuKEB39oYCJU+w1h+iqMXeRaQvUvP/300+Vnn302MDhUUQCgDcj8FQWAwsA8ygdBoGC47777wlLfoosuWn7Pe95T/uAHP1j+zGc+U/72t78d5v8ytVMDDX7O+xUUCg0FgBqEaQsvvHDQDpw6qF1oF9C+sOeeexaYBlSPOuqos/zm8Z4G8NtNCAGQQBmt9e5EzHsmCufQbhX+WixqWX39ZfBmcQMUCCP2ZpzZ4Fsv9sMjRuSwRD2nVMkLUPtI8EidreHSntfTTjvtU8zxn4Khq4899liJuX9i+jKCoOJVhpfRvcroCgOFQ0pXGHg1zXzaCSsA2gfe+973Kggq2giWWWaZYBDUQOgKgHP/eeaZp/z5z38+lPPe6YC2gA022KC8ySabBAOjWgTtlTQwIgRKaARf8dvHUwugk4ybAOC5pSstaXoSuo4/DarHjZBGw3ro+rox1OBLT5qjue/K9vP3E6Ntn3oKs+S9qEBbM2Z1Bcp/ClLjSfh9zJq9wR8amOfWW2/dG+atPvnkk0My7n//+9/y448/HghhUJHUCNJonxcGUmL+lJaEgBoEmoVTg4pz/gUXXDDYBxzxf/CDH5Q33HDDwNyO+m984xuDxvDqV7+6/OEPfzhMDfQN0Eags9CKK64YBAdtDR1//PHaAvby2xEA47YiwO83ngJAC75QzW4ayot0l3MNTHI91AoKBPfNN3W0Iv09kO8Qf47JfQXtpvZHrHZT12AfeVuIG3va2kDId86v2p+PjGQba8cisy+22267wPzMqT+I2v44DF596KGHSlD54YcfLt97773lBx54QENfBe2gLCkcZGpJ4SDD50d+yXsFBcIk3Ds14Fq5/vrry2ussUYw/n3xi18sL7TQQuWvfvWrwR6g+i/jawR81ateFQSBU4hVVlml4oqCAkDNwWnD+uuv74ai6pFHHnkLnx867XhNBego4ykA8tuBHfU0hn0+ZjeAvG9AGuaM/iOdALXc906eS3bGNsiH1vpVzO4rYtvixJg0IlD/l1B+SuN0RkHgxik9/PSWdJ3/S5AGz2TwS0gCxCnTz2OzsyeS+n/++ecvdM899xRg+sr9999fuvvuu8toBGWvd9xxR/mWW24p33XXXRXKlB988MHyf/7zn7JC4tFHH002gopXmT1pBk4hTFMQJIHhlGHatGkV7QOO7moDn/zkJ7OlQ5/nnHPOQNoC1BJkfO0GagvWWWGFFRQipZ133lk7wIvbbLPNB/wb0o7EmQ06yXgKAPcANAvcYaRhvfZ6ForWgYxL0CzQiO+q2XLMcy8BQfKoCfAxnNQWbQOC5EG5JaD8lupu4PRBgfBzKPkpKAzWi83Ofthrr72C6nzeeectO3Xq1CrMWbrpppvKjtRXX311UN2vueaacO8VQVBBEJRvv/12tYOKS4AKAzUBNQanDU4THPkT8ysMvM8bFNUYbFP33//7v/8rv+997wvagIY/pwF8UnneeecNaWkpUX8DNQJXB37yk5+U9EE4/PDDq3vuueei/g3j5RhEB8lvHPlZTM5A2mgFwM+GswIa1qRJcx28VSgvw4QZLqzbkGA6Et0C1eN2aC2oHyHB8shCfMXnTmgbEiwPyurLsDmkXaMdVP2NS5AZ/Lj3N5/9hUDSABhJPwNzvwhjV6666qrSjTfeGJb0Lr300vIll1wSBIICwPTLL788XC0r0UZZzUBh8O9//zsIg2RDSKO/zO+zgkHNQM1BwWCbMrd+A64E6CCk6s8nlV/3utcFo6ArBzB80BAUAEsttZQ2g9JGG21UOvjgg6uTJk36hn/DOAqA/4udRNwP2Xlk6kR7QQne5/M65dtWMuL5jnfE1zYF+Z2Cgr45Fs1A2swMCpqnmiCf3Cf4HR3L9wLqOZXxbzQislOa/aCtIUOfNV3nJ332FwJp3rzZZpu96dprr/0no3uVkbl4+umnBwu9arcOOXrw6bPvNt0rr7wyTAkoHxgYgVHhvqK24HRBjUBhoBBQGCTGT8wvkVbhuaImoIDQL+D1r399EAQuGc4999zBDuD0YPHFFw/fIOMrALQVrLjiiqVf//rXlQMPPLCIAAhRd8Z5JcD982ONg+LrOoKyetoZHqw+LLajnULG6EWGBZch8iHIhPNn7QQ9RzMaDcKbhzEqG0A/wbfkpwNeG1yRZ3mkacApp5yyFUxcPeuss0rbb799Ua8+/fNXXXXV4J8vIzoHdz3erbznn39++YorrgiEllBRM1BTuPnmm4MguP/++wM52isEZHw1gXgNqwqmKyi0J+jo43RAB6LXvva15TnmmCMsHzpN0B8gCQC/4fvf/35piy22qP75z39++g9/+EMYFcfLCCjoGIbNUgjUj7z9gG0eDPW8LZc674Ac+bs9GMRVhYb9CDMDvLfpZqPxBt+ThMDsKQBymBsmmmRgD9TtyoILLhg87lxzZ4SuGLhDjUDDnHPz73znOxVH7nPPPbeM0AhCgClDxSmDUwdtCbfddptGvzA1cDUhrw3EaUEFAVBRU5D0GZhvvvnC/J/vCbYBhdDKK68cRn43HC2xxBIKgKJGwEMOOeQflAsCbDwFQAIdRIbTJpBX46UtI9WnJ2qVb1tdGb7agTY8KGMr6CGoHuN2NFgevL/lduPxBt+kRjVbHxoSmMetvvvvv//KSy+99GUus51zzjklA3Y6JdCF1w06rstrkEMQVHTWcWR2unDeeeeVL7744iAQLrrooqQdVK677rpgJ7jvvvsqaeVALSDZCXx2ZUG68847yz//+c8D87sS8N73vrekYVDBowCQ+TUC/uhHPxpC9a/yjWlPwLjM/2c10Ik19LnX3w1ITgUGh4MOkGEOGDVIX0bwXa+++uoqDF3QGChDH3DAAWFjjn75v/jFL2TCigY6DXWSgkCHnTPOOCMYEBUIF154YXnKlCnBXuDUIPkVuGKgT4HM78ivzUD3Ye0HCpEFFlhAIVBiGlKwbQ2AvkvmVxisttpqBTSTKkJpDb93IAAGGGCUSCsCZ5999oKM2s9qD+BaknFPOeUU9+QH//60o8+NOtoHXKZTNXfTz8c//nGnBmF/P+0EOwHTg2LSCmgvjPLaBpKx0JFfbUDBYN5dd91lANHq61//+sc+9rGPHYwAqDLvL333u98tS6usskrpl7/8ZRVN5YW99torRModLx+AAQaYbYAqGJjo+uuv/+vtt99eveWWWwpTp04No/cJJ5zgfvwQuNNtvTK4NgENgnrm6azj6KwgUAgY3Yd0Q3+/aKjvM888s4gwKCWjoX4Etu3yYdIItBUobBASBb6huummm57w7ne/+71MM16k3aqWf6ceP/nJTwoGJOFbrgkfPsAAA4wOqPtBhea6HJpAFSrKoBrvNPC5/KcAMESXWoD78932a5QfN+u4lq+hTlX9G9/4hvaB4pe+9KXqkksueSJ1zqANhUBBmwLXilMEBYu2ATUB3+UUQAFw+eWXFxAC1cmTJwc/fzSAyxdZZJEqqn/Bd6yxxhpDTEVcAdjf/IH6P8AAraFxr611PFnPd99999feeuutNzIqV2HIovNzGfS0004zRHcQAIbncgnQ6L2uABjNJwkBjXcu16kNoLIXmbOruv9rmWWW+eAf/vCHbY855piXFAS0V0zTAwXBP/7xj6AR6HbsFADBUERLqO63334b+l0IlO0UJgiXIacc6667bkEDIIIoBIAcCIABBhgFGIEDA914442byvxQwXm5lnrX9jXqwWRBAHiIh7H93cuvY5D7+o3a43TAXX1u11199dWTECigrlehbW2fUfsHrtvTVpU2hxQsaATBWKhDUdxzUNJOoBbAO0KAyhVWWOELX/ziF4fQAiqrrbZayffw7hJCZdy3Ag8wwCyNNPrDkO9jFH5EAfCvf/2rpAuv83MZ9NRTT82mAAoA7QBOA1wWdCqgPcBAHWoCRvVxu647/hixSyuttFJ1rbXWenj55ZcPMfyYKiyI9jDFsF4IgMLJJ58c2tfyr9/AlVdeWeRanTJlyi0bb7xxFup6scUWuwghUEUDGCK9ijB5dIsttniLeWn6MsAAAzRHyylAGv1Rww+59957q8zDC6r+Tz/9tHsCwvxfPwAFgE5BTgEUAAbq1EFILcDAn3rxqQm4OqCvgELAPf7f+973DBtehbLjscl/D0LjfIRJlXZL+hgoBNQ2brjhhiE0geqFF14YQmQffvjhwU970UUXXeMrX/mKhsAhNIAq9W85+OCDP6zfgvnVEex6m53B7zEqx5XR1p9dwG/Q9NyFWQktGSMt+8HoX0tGvwceeKDkJh3X6y+44IKg/nvcl6f1ePCHgTmNBqwAMD6fKwKG/nZpUE1AIaAmoD+ANgEYtojarkV/2iqrrJJ5tH3hC194LWmXIFQUAkUFDExfvPvuu6toAI8gZD4Vi74CbWFFhMWVyy67bOWrX/1qSUckvmvGQw899Mydd955NprEFy3HP9JgKgD4HVLYbann/ezWydWfrV1f24G/Xacpz0oQLc9dmGXBHzWH6+cw3MWO/vfff39Bpxw356BWB/VfFV3mVAAcc8wxQQCoAXjOn45B2gIUAmoCOgkpBDwgJBkG3cW38sorF/Tb32qrrbb3vdyHM9d//OMfb0x5g3rMOOWUUwo6HfkdXHcxX5x77rk7I5z8NjcbldQU3IhkzIHp06dXjFSMFvMU9UOA0CTUXs7g3zUfd78nIWDZWEe8bAUAf7fMf5o/QsTdMWv2QJo3o3b/zB2AjP4Fl+Pcned+fy30yfinAHD+b2x+lwEVABoC1QIUAmoC+emAbsHpDAC1AB13uFa32267h1DfM1WKacIav/vd7zwJuMTo7z6CKgJnl1/84hdh0wuax6owexWhUPzvf/9bSGHHjC5kYBE0FW0VMxQCTF2uXWuttea1Hv9YL/vpAL9Bz1tZKfPy2APfAfzdMn/+QFa3Un8iZs/6SIY/1O83M/rD+1NloKJWf33zNcg599f7Lz/6awDMCwC1AJcEJe/VBiZNmpQtD7qxRy3AcF+rrrpqcN5BQGwZPgKss84672TKsDf1pxx11FHHI0y+v/322ye/9DmuvPLKS50SKJz8rhRuzDiDkvcx3kCBb68yZQnHiSe7xniCDjPuc3Dqd83Q5A2YH/B3z97MLxKDXHvttbs6+jOPDst+jrDu6Zf5XaJz7q8HoMY/3YA1ACoAPABUO4BMryBQMJimIEgrAy4PKgSSFrDmmmsWGdkVAA+S9n++PwkioNoe7pNmQnsf4v7pG2+8UeFUSlMTmd4rjB9CkrurkG8vcDWOQXAM4h9sXKcBvH/CzMGp35GxSRswP+DvnuWZXyZK1BRpjnzmmWd+7uabb37hjjvuqKBil2QqhYDzfq3yOv4k1T+N/kkAqAFICgHz0vKgQsBpgTaBtDLg8qB7BhQCa6yxRgGhYAivsN8bATAXFL7H7zIuQfo+BM/n0QBeREi5k7CkR6LMriBw34BbiSW/WQ3h0UcfrVL+AOvyjzZRBIDwOq5zcNpoyeDcD5gf8HfPFiN/W+YXicGuu+66kxn5w+jvFl0t/y77OfJr+MuP/s79Zf68BoAAKMn8CgrLuUKgEFAw6COQXx7cdNNNw+7Btddeu4QwqKIhPAC9ze+IWkD2zen7aG9BRvTnL7rooipCoKSHoHsFJPcOyPheXa247bbbhh5++OHqpZdeGoyHE2QK0DNjUWbMmJG2GtqGBswP+Ltnf7VfJPUaRvm+m32gov73jqwyksyvlT2N/mnpL6n/rgBICAEDhWTr9zBxJgQs59RAo2BaHnRVwLDe+gagCQxp+UdI7Oy3ULeGWaNAeAUCY94zzjjjtilTplQRAkVjELpPwKvCwJUA76EQwZi/5Xne/U3rJiEy3qATdc1g5I05M9Jm/Tsk0bf30Y7r5h7TVR/YZKRkW10FCKFczwFFKCvz5639BkxpelLyLI3EWPr7M6LerLMNjFN09Nf451ZdR36dftK6v6N/Xv2PVEIguBz30mWXXRaEgMbCVMfyaSqgPYD3BS1AvwB3Dq677rqlDTbYoIpweHSHHXZ4T/7bEhIDM8VYhW+tnnvuuUWEQcm4Ahoo3U3o9mJ3F/INM1w6vOSSS461Dv94NW2NN/iejoxN2kwbiWnbdyXGF319H23tGFrtL7oKEUa5FFLMtftuoyDP/swv0ugPE22OyuzoX3BPvtZ17sOorwBwNE9zf0d0GVoNIGoBJdKrlLlvyy233PTss8+uKDgUAnnBYVntAy4POhVI8QNcEdAewFSggFBQC9jGb6K9epU9MPEnPvGJufiuU9QCEDils846y5OBC5Qv6EaMJhPchhECl/76178e97iArUCnasng3M805he0PzsLgPzZBDJ2SyFgXiyTMPsyfwqWgZq+ACPq4wqAqVOnlpxD6/brzjwFgMyvKi8T5wWAlM7np1wVQRAOXoTJb0GwhL3+Th+sr/BQc1BbyE8F3DqsFuBUAE2gpD//Xnvt9TDCIRw+2YRxw/PCCy88D99zKELGqUCFkd/3hSuj/nQEz+G77bZbWFWYyEFB6FwNjA6NB/Pn35cEQd/eTTvjOQX4MPQglOBx5g0hv0l7ecz5E3Jz/4NlfubQQ879taY7r5bpFQAyr/cyv0wsKQR8duRFCFRR6a9effXV57E9RvRfaaSDEQswZZgKKATSVEB7gULAqYBegu4YVAi4YQhBUCCtesABB/zBtqhXrwVkQmGTTTaZZ9KkSd8+7LDD/sQ3ncB3nsa3bEz9L5vPP94c28UjziYy+M56C3/+fkyPoKL9cRdAMwP8DW2FAPcvL+ZP82nU54Wvu+66IaP03nPPPSWt6VrSVd9V3aUkAGRgSQFgmuq9S3s69my77bbhEA7xtre9bT4Y+B6j95x33nnO07MVBOsrPLQHuCpgfbWAzTbbLAmBENZ7v/32ewzmbmoLEKbxD9RSrffva1avC1gn0UwDf0teCIhxYf6Y1TZvVgV/Q1MhAL28mD+HOS6//PILHf3vuuuuEObLgJzuu0+jfxIAeSEgM3vdZpttCptvvrlbcP9iY57AI3nPSP5b1H+37xZ0H25mD9BZSHuAy4LaAhQCLg0yshf22GOPaqsVgRzm0EdATSYxfLqP+SPBuAgAQafLO/qMG/MnkDY7CoGPQvkQ6M73Xx5z/oSk+l9wwQWraixDABRcQtP4ZzDONFrnmV+CwcLynoY8R2qYvLrzzjs/vOeee4bjp51rp1H3a1/72jt32WWXR1H51QJKGgXzS4lOH1xFcCqgFqB3oFMBPQTRAEruBUAL+C9Ti9B2F6P5aBg2X9f7epppoPON+XZb2u+ascl7OQiBhNmf+RMjwbRvvOKKK/556623KgCKjJpB9XfvvSO9zC6jJkEg8zqX13Lvttv11luvAIPLpOvHdrNROmkBjOg7M9/Xw69gfUOBe7U93+FUQAcilwa1BegXoCbg4Z5bb731EG17zv9utpVvf4xRz/yJZgvQwXtmaMq8HITAbMP8bTtsbvTf5h//+Ef1xhtvLGjw0+HHSD8yfp4csVXfZVbn6Ib18gx+R2jU9Btg1GRIyd5JvXC/xBJLvA8V/3Hj9MPYJVcAjCWgEFC4OBVwFUF7gKsC+gUoBKRtt902HPONhvD4Pvvs8/58uzMR6bdMNEuDDj7YDpwDf4NCYGqk2Wbkb9lZ03LY5MmTF2D0fwLmVwCE+P5u+fXorjT6S474bgDSWLfWWmsF5tdrz9N30QQ8fGM520sjfh4pDXV+X7WA7bfffoi5fVj6c2lQ8l1OBRQCTgXcLKQQ0CgocV846KCDjPK7j23xTTNLC6jHLM/8QqaFZN6emD/BOrn6L9uAILMsknHs4osv/ks83KNg5N0UdVeGTCq/o77k3NwQXon5N9xww4IuuzD/cbYFUzY1uCVhs/TSS3+MOf4zagFbbrllSa8/BYHz/6QJJHuABkE9BJ1muHWYa4npQxUB8gzThI/k2x1gZIBxByHBZlO0VVO1lnuF6ZZg9K9cc801Icquo7+GP1XzJABkfNVzo+zGePth084GG2xQgol11HmREfvTttdKAIikBTBN+BNqfpVpQ0Hmdwegh4bI5E4xJP0DNC5qENRLUG1A4rnA9KOKlrCvbY2jFjDAABMabQVAxJwXXXTRJfrRX3311QX3+McNM4HhVftlflV+GVTm92APQ3rrrrvZZpuFuPsHHHDAHjbWiRnTaP3d7373EwiNF6hb2Xzzzd35F4SKZ/mpVbhT0Hc7FTB2gAFEFAQ6CvEtJfIrCIHnuQ/xANsJnQEGGKAOyfDH6L/6lVdeWb388suLCIFw8IaOP7r8qorL/FrjV1xxxWzkl/l104VxizvssINGufthyBC+C0bsODdOzMpU4rAjjjii+tvf/ragx98666wTphUrrLBCGUFhuLCKGohORtoDXBlQGKgVoD0U/v73v1cRUofl2xxggAE6IDEpo+l8qPlTPVkHKnrghjH+1AJU+ykX1uEdlQ3YabguVXVH/i222ELLfAGmdD6+QWy3K1U8aQEIlU/xDS/88Y9/rPAed/6F5UQ1jR/+8Ifh4NB11103OAepjeR3GqIZlEgzLuALaALBQys5/LjHX2Je2jVZPjkO2dYIMNJ6Awwwc5FG/7POOut3Mv9ll11WIC0wvgLA0V+vPI1zjsYyvyNzUvtl/m222aaICm+U3msZwRuW/Toh2QLQAg6ljSqjfUFh41RAIaCwWWWVVYLw8arhMe4zCMJAQkgV+BuqaClBCxilt18NEApzPv7443PxjleOQigMMMDEQurMqNXvv/DCCx+H+VX/S+m4reuvvz6o2s7zZX7P15MZE/PrlWforp133tk1fFXwlst+7ZC0AK6fPeCAA17af//9KzC5Pv/hPRoYXWZMS41qBb5bbcClSAUBUwBjDVQQAtMRIl9iajAff9PnmcZ869Zbb/0pAmHju+++e/v77rtv73//+9+HQEcx0h8J/fn+++/ff+rUqbvfe++9m99zzz2rIfi+dckll3wcbWS+8IF1GAiBAWYVtO2oaZQ855xzDpP5L7300oLhvWR8d/1pfFP99rw+mV/mU+13zq9fvsy/yy67FChXZUQ+w7ZGyhxJaNDen5nrGwTUOIDB808HIwWBGoHTAA2DCiG/xSCi2ib0UdBL8dprr63A9I/ddtttj/L3Gbug+tBDD1Ufe+yxqgFAn3nmmepzzz1Xfemll6pDQ0PVctkl6/+hUqlUi8Vi9cUXX6waUvyRRx75N0LiVATE7xGKi9HWG8IHDzDALAIZsoEpYdTA/Ki1X2GkHDJqjqP/lVdeGbz+nPdr7HONX+bX4KdhLjG/3niuwzNvr6BBzIDCKTupXaEwSBSTWiJpAaj4n/zTn/70/MEHH+wmopIOP7r+OuJ7dBiCIggelwK1A7gvAcEVhNZNN91UhulDqC+jFnOtTJs2rfDwww9Ph/lfevbZZ1+C+YtcgzBQMFBGfwdDg5fPPPPMJ9EipqJRXMv1YrSJ08BfyTvt/PPPvwpBeT/ptx9++OG/5XvDISVgRAJvVgTy8TPQAdCfoLDM2wrkLwAdDq0Qk3oGdY0RsA20FhS2ks9s8F53lX4R2gDaCfJvkgxg8ivoC9CE7gNBANQzYfpoOvXpafS/4oorDJRZVhg419bSr7rtFCAxv4wo87tGP2nSpCHa1fgWouome0JCLwJAUC7Up/0j1AL22muvgiO8uwFd9kvLgXofum/AUV/m93u9+v2uXhi16F//+tcMGF/mrzCCVw1l5t9Ju0NMMx7cY489LuI9B2255Zab8HctxRRHd2I72Zxvectb5tlhhx0WQKgthyDc7thjjz3uqKOO+ivToS2ZnizKt8yy572NFPQXvQRfghK8bykEyDsslKpWn49JPYO6Mn/CnjF5poD3vQ/aH8pvD26F/0D7Qe+N1ccVgeEjNUViVEa35Q2bBSMVYY4wihowU8Nb8u5L6/z5kV+mhPlLhx12mMz/GPPtlr743QqAaHkPEVx49+doc8YxxxxTgUpuE1bNN25AIsOQKwTcRagAYBQvMtcfuvPOO0tuX0YYVGDeKsz6AhrDtXz7JP6GVfibPodQS2p8+K5zzz33VbT3WUb3zRntT+D3uAeBYkxB7Ro3wvy/QOMIEYherqBzH2xPr8PBMbsB5J04XKRajUk9g6rThlsImBaTxxS8Zz5oEjTDl/aI6dAfoXDS1HjADt2J2UL+kksuOTdq7TVx9C86emr1V91eaqmlAuPnR36Z32O7PMMP5ncN3mg+CoAtbK/Z6B9v20LLuswfH1/BFGQR5vCnnHfeeSFakIwPYwby3lUJmd8YAnx3CaFVgPELzv1lWJciEVL/4ZtP5NvXgNk/iLreEBqKKca7mUKsCYMfj4D5T4xTKFWZAsxgpD8O7eBLsXiANhNtFd3+bbMT6NQ32cOBu+IeHr6t/iNmB/A8P5SPr5fHC1DX0wHKuhGnHmO6IYf2Pwa58SePByA1gaUh818Xye/7NmSeGkAe/gbjtnkoCYFENUiMCjOt4+gPFRz99fZzTX2xxRYLjjda3GV+jW9p5Jf53ayDCl10dGUkvo3819lePVM0G/nzz/xAzq0yxmcE//LUqVNP0/HIfQgyugLA0d6ran9ifG0VlBlyuZJ8PQ91IHqMbznil7/85bK5Eb4G22677dvQLNY87rjjzuRbnuU38D3GI6igDdmOoceP2GijjT5seb9Xpt9+++09iKTht5zZ4PdyTrxzpK5DWI8WvMuIOEOQOAsyUo4wLQugyf1SIbU1Do1FO4KyGw9XqcFGMbvvoO3FoafDW4YhU7u5qWZgawbK+O+yNpSfLtjW12ORMUV9x/Q5UQ1SJ/7LX/7yJhjpnjT66/GnOr3ccsuVv/nNb4alPq3taeQ3pFeO+fULKMCMzqd/anv1o3+C72vGOPwwOtwEox8M9jGYfvIjjzziQZ4e8e2Bn0N+j4Y5mDOE8lbVv+qqq4q8q2Da0UcfXUW1L2y44Ybn851rrrfeeuHAEEHbvje0jzB75b777rso5f/EdOJhRvcqI37llFNO0Wdgun8Lf5cnEF9AWyFWoEijfXycEODvMnZ9wjIxeczBu5z/Jyh8dhm+DfhMLJYYwfyTIEfOBJ+PgBaIRTuCsudYEZQiiXNidl9Bu47seeY3/NfrY3YNSG+52Yn0N0D56EG2OaaaQJ7Z66kBiVEZTX8r8zPXDct+bvjRyv/1r389eNzFjT3B4p7UfjfeyPxoCYH5GZUvsC3+wKbvasH4wTPPe9775oceemiPp59++gWt8o8//niJKUiBKUDJ5TwNfCmWv/N70nX3raCaO9r/F8H0J6jmH2KvvfZ6laO19wiF1/zpT3/6CWr+VboQy/hoLRW+q0g7Q0xhhrbbbrvqxhtv/NSvf/3rdUIDQKafaIyfwO9ntNuElWLymIN3aYVP8BtWHr4NWDMWqwHpI7YBUOU10IuhcrV6JXTV8G0wPPZ1NYD2nPPn1f59oWwlKw/S89ulm253ti5kGwlOB8bUJtCW6RMSQzIS6vTzmEYu1P8SI13YW/+Nb3yj/K1vfSus+aflNpnf/fcyvxuADj/88GCFd0SGqRaL7Tb8WPXM7zM/QsZU999//yow/v0zZsxwXb705JNPFh544AHV+mDFV7XXIIlgKvGdBXcC6mnIiP8QavzvdtlllxDOmzaDhsH3Z4zv/aGHHroWgup2VxKcqhx77LElrq5YFBFiJf6+AtOb6vrrr38FI/+HrDeRGT+Bv3e8BMA+w68M+BBk8MyEvWOxGpCe4vzfFZO6BnWcbydsC203fBvw7VisL6A9DX4JjvxNmV+Q19XvT55CIK8JhM1xY4WuBEAa/Znz7scIK/MPuW4OcwS1/9vf/nZ5ySWXDJrAlltuWcP87sM3NBcMVUAtd+5/lG2pJnttB9/LDxDefccdd3zk0UcfPcNz+T2m+6mnniogCEqGGVcQqYkYd0BLvoxvJKDddtutync8BNNvwaj9ZtuR6RPDpr9LIKCWQ6W/mXwdkyo8F1XxYf6Sm4ZQ8UsIuOKaa67pyH8wwiKs5VPeNtr+fhMB/I7jJQAuHX5l9XnIzi09ZwKYEovVgHSnA05Zel4ypc7eUMKXoC8P3wbsFYuNGrTlUl+y9jvnb6r2J5Df9e9PvtOBFFLM1YG+LxGmDpsXAHnKQAcPjApTfIq59POo11VG2BCIc/nllw8jvwJAUvV3zr/DDjsE5nfrrczjKKrV//zzz3+C5w/aXnLeaQaZFMYLo/Luu+8+N6P+5oz0z+lhx6hfgPmLniyM6u8pw2VP8TXuACq/UX6KvFtvwKcQANvnGV9m9b0Kn8T8xx9//Eeh08mrnnjiiRWnKQgs4wQErUWB9t3vfrfI31pi5K+gAWxmPQVI+m1mBdCJZroA4D1qb2l+fEVMNv2K4aSQV9PfRgvauzO0XK3+F0oC53ETwB2x2KhBW1rwE34Wk1uCMj39/pRZZ7hoQIhXMVZoyfwijdSM/sfG7b4h0o8utUsssUR5mWWWCcz/ve99L7jeyvxu+zUOn/727sN33uwS2cknn7yDbeVHXiFzxtvwvjTXv+yyyz4LY18Gs1efeOIJz+sveKYgwiAc0+0RY540xDcV0TQKCAvP/xuaNGnSQVAW91/GT+9IbTNlmPviiy/e9LTTTnvOOf7kyZOLjvp6CMr8Oiv5NzG9KcH81Z/97GcvMd8P/3BOGfLfPCuATjRTBQDvkPkN+JkwKWaZl1edtRH05beknfeEFocxOSabftxwUkCIBD0a0IZ/W1q+02BZ05+bgTK9CgC1oLQy4Dv61t/yDXmfpxrQyQPzM0IuqlHNJb9bb721pHed836Zf+mllw6k959qf/K8c9+9zMRIXmTkd/SfCuNko7HXeiTBYD7v2XjatGkveQQ3I7zHiZc8V8Cz+l944YXA/FdddVXpwAMPNIKw7r1VmP7SffbZJ1jjbQMKI77P/oAIl6BV8J6PoS1ccd5553nmoNuBw4hv3AK/230CCy+8cHmRRRYpIdyqK6+88rOM/sFyTnuzHPML/v4xEwC0NzekkWtNyDn/FChvGdcSn7f4aw1P1nlhWetY1zZsa+5YvGtQZ10oYfWYbPoaw0kB68bkEYM2dO9N6Gp0plzPvz/ldJtO+HxM7gvyHTgxf0On5qUhDUY5E2arMvIXYZag9ifGd/lv2WWXDZtt9tprr8D87gLUL0AL+umnn17QZ+CUU05ZzbbqR38hQ6WRmbLvYj5/hhtxPE0IKri5SBU/jfwa+Rjxi9tuu21BAx/axsMw/uqJ2fOML/JaBfc/u+66656LzF/gGzXyhV2BtFdedNFFy5/61KeCAEDIFVZYYQVH/2Dpp82Op79OVPBv2VcBQBv69uvh9w8orfM3g4weznXMw7SY1wq2adu+o+3egQTKJeOZ4cXDwa3C+5gmTo7JIwZtrD/cVMDSMbktKDcSAeAZhQl9DZdeLwAakBgVtX1Zl/2c96sFwASB8WV6mV81mTlymPvL+C73afQ77rjj9MArqPqfe+65Gnuavkfm5I8LzMp7foCQeVTfez30brvttpKGPc8U8EBRrfzM6V15cNSvOM1g1D9q1113faf1m1njE+PzHfPQ5sH8HTrwuP23wN8WGF9NxVgFCy64YHmhhRYK2k2c1hRWW2216iabbBLUybxQmUjg91Nd7HQ45l5QgvfNyiRqezgmeTJ/3re/Hhr5nOer6mcjfz3Ic6S3jGWTYbAZavYOcN/s79XanwTKVbFoBtIUJuJZqKV2QZ4GuG9A+bZrfg/u9VdICCtBnUA520noVgDkPRq7Oq24WyRm9NqUMYVHZaO6X4Uw0MmmCHMF5tf4J9N7NdDGj3/842D0c8ON1nfVaUb80jnnnKOxsHrUUUctaXuM1hlz5kd9RuB5YP6DGPnVMhzhg4ORx4mh/ld4f0XhYjx/phnO940c/B+Yf1nry5iO+t7nwY8W/jYEyXvQJC7TS5C/p6AAkPldIkSYhL8JdT9oNgo1/Rlc0vzRj35U0rFp4403rmyzzTbhfELeM+GEgJ0jdJH+omWHIy+vmuraq3ffrpCd3GW+nn8j68S6tmFbtpnchsX+sWinv9d19gZHJ9JsM6Gplx3p2izyU5c8st+De3f0JbS1/idQLi8A9E9YNGa1BGVeH0oPIxyR1y+0ZHqRRv8zzjjjRxr+brnllqIWfUd9g3s46ssgbvl1zz8qcrD2q/ZPnjw5nNNHXc/S1+nnGNtypPcqtttuuzmTlR+G/Czv+IfnCFxzzTX65bsxJxwkQnoY8TUuGvUXIVNyqy/TjOMQBvNbX4Ncs5GZHyz8jUwdFkSQTKVdVX6deEqq+jos+f2O9AoA/ybJv890bRpxG3Nhs802q/LN59uegsvrRAJ/60AADONJaI1YrAakfz2UGMauMTkDactBaZrQDHkBkHYriq5iPFAuOQLlcRHUUhCQ98ZQahhdu0J3gh04kajp0KmDr7XWWq9mngxf3uj8vehIL8kcktt9VZvd8qvLr6O+zO98mnl/yTV/pgzPoBF8PLYbOoWCIAmDSy65ZG0Y83nVcpfwnNsbTQgBFKYThvk2sg9MPsSIX4V5X4D5f2Fd26tX9/PgBwt/x4UXXogsOqOK8JihIHF3ojsVHdn9/kRqMenvScFLXOkwyCgaQHGnnXZS8Cxvm+3eOx7gb53ZU4BPQ91OAVrG+Tcvluk0BdCzL0RtFtw3+3tl8JajMXkaKlX/Rc1GJEFa8hh0GvF7KN92uylAOFOiG1D2a5BMX48LoQZXZ9J0M04IK2i9IjF6O6pBGv1h+g0cNXkuyAgyv9t8JUdHGSWF2vKwDefSWtHdeYeKbXwA/eW3T20qWGD88CMiKN5C/rEKFy355IdRXwHg0qFnBriXwCO/nO8jDNxscxtMGFwoW436eSSBs8MOO3wL4VFS3XdJUsHidEXV392LChnfpxHT2IWS9/o0GE1I4cZ3BAGw5557XsN7kyGw4bebyKAD2ZET+mEEVAjMDCPgQVDG/KMB7ZwMiXZGwlNjcktQxmAeCT3vq6DOolC9IGgY4UlT8CT8Mib3jHpmzz+ntIA0+tPZ52XknOre+J133rko0xvZJzG+qrEjZGIYXX2dU0uo/EWt/taHyUJcPJkxMf9ZZ521EKr+P2V+hYsbeJzvO32Q6WzXUVem892M+lr5j2MOHnyiZX6v3SAJgR133PEwhFSV73RPQNBWnLI4rfG0IJcvaT8IBB1/1Dq8GlxUrcHdjK44TJo0SdtDcPqg7QmlBXQCHaivAiAP2utmGTDzf+d+TJYBO4E2fwkltFomDBpmO1BmoeGiAdnUpFdQV0FwAaSXZMN2Z9IOhBL6elxaYP7E8Alp9D/ttNO2gDH1jCu4rz8F1JSc76sROELr92+UH0dXRvuw/RbV3005+tGHpTOur0oq/2WXXbY+o/x0jXEw/RCjfolvCAxv287LHZFhuoL+BDCslv7fWldm7lX1Tn8f3/huBMeDMLZ7AnTxDRqLV42WCjDDhPlOhQHz/SAQIuOHZ42PehhS9ma0kVkupBcdaMwEQDPwDp1l8huBWjkCyfAz5XfkPX1xFKJM3hHIa9eDUrewTSg5Av0b6ttvZEOJMiRmMXoNDPyQKjzMWHJrr4zp/n6vqscybJqfyzBx5HfPfVD9ubrs90rDYdsmKv9bmU6cePvtt3tceIl5ftFtuY6uydhmu64yMAoP6dQDoz0Nw4U5N9824kAaSWjwnT9HCFQRXIXks8B3V5y2KAicerhvwXQ9GY1c5N+mZ6NXnY3QFgoaIREAPZ1fMBFAB5qpAkDwnpnuCtwJvK8vrsKUNYxXwtoxuW+gzbxTUzjAdkyRRn9U9N1uueUWY+oNOQeWVM0lR3wZ31Ffddm1f1TiEHCDeX/YgutW3MMPPzxbZjn33HO/hDZx17333qtjTwH1v+QcXKObpEYhQypsaC8Y+xj172AaEtaPo8o/qk6ShAej+bkIneraa69dUOPwb9BfQW1ALUbffz0B9S9QI0iHiUoKhT/+8Y9hCZIy07beeusQQ2Ckgmlmg07UdwFAO27WWhAymEfYZVkP0lXtRX4zkPfiklhspoF39mWzEGXfC7lRR7hxp28Rn2lL639aAdHYGtza+wU7bE2nTQY15sQfgUGfZp5cpYOXZBBHeQ1hMr33aU7syAiThrm7wTdU/fUWZPpwfGgUTJkyZb277rrrhf/85z/V++67b8iyjvgutWlxT3YERukSKveQxj6+4Rzu32L9kYywMmQ9U6a/j7/j0/xNz/JOvftK2jb8Bkd+bQMKA79RbcBpgcJNQWAwE69qB3xf4cgjj/RY8W1scyTfOB6gE/XbCPhJ6ObQ2jA0oh0ChShPCTznGc5lvo8M3wb0bXdet+CdfdsuTHlj+CW4bDnqvkAbCsjTbTBit5jVNzSMWGmOzgj+Z+fnjHYF1d78XFjynhE5qMfOlx3JHT2pV9JbkNH/eUbPj8Fwc914441HPvrooyFYB4KgoAbhlmGZX4OidoWo9hd5T7D0w3AHM+UIxp9m830ZW2eiegavR7P81B5axnZbbrlldc011yw49XA502VNtzDruuwypkJAI6ErBhoKFQS6OHtFWJRgfo8xewzBELZpdvqeiQA6Ut8EAPXnhZyXNsMhsVgAz87xEwwG8qPh24Cma/ZjCd7Zt4AhlPd3yMcxbBkQpBtYF8rvMrwLemPM7gsaOiqdN3zwscceq3V+BqNbBcYuqfKq+qa5sKN9UoVl/EmTJoWRU9Xf/fcuGR5//PHbMN9/L6P+rUbquf/++4dQo91QkzG/I7+GRQUCI3LRtlWrYeyt/A4ZtdMSn+CHmQPBMpflu2TAUAYB81q0mH9suOGGCoGi36MQ0PtPHwHdmGkv2AW8R92vqA34t3rV1fmggw4q8LcqBMLcjPITXgvg9+pbSDDqbzjcTIBLa8a0uz88NS6x6TacYDiwvEdeVz7+/Qbv7VvIMOrprptf8XA/Qs/TAeqo9p9hAxFPQV37GIwYafS/8sorT3KvP5284BxYdVcmV/3Nq8C5kTCMlNQpejjGqaeeejej5xaM+k97es4pp5xSYI5f0q9eTzsZTPXfkV/mZzqhpV+D2rMIiR/4DTBS0512KY33zs87lmBUbpCKlpERpVYCJGkBaDNLogVUUP9LaCOlpAUkT0f/XjUblwu1C6gNaBuQnB4ceuihJdKrxxxzzHN804K2yXtHLPlnBuhMWpV1YJFGZbWm/qFQQlie5Zrfv75UKAi4d4kwBc5QTU7MVxMUdGaC9/Y1aCh13TuQFwLaBPw9Ov7OloE0+OW9HmX+sQ8Kmpj/zDPPXOLyyy+vMOp5Xn7o6Kq/kqNeIke/OAIGv3/VZd11FRxMAx6aMWPG81OnTjVIZsFIQY76abegDOYIq9MNI/AQTFZFiNyHQEmnArU09sncXhEerz7rrLP2QON44pxzzjmf929+9NFHL4qg0iBXU9c6tlmvUSQhgMp/KPfV1VdfvaBg0tFJ5vdbDW2u/UMhoHejQsDlQv9mr2oGpBVo30NN07HiE14L6BfonPl5sx3d2Hj5MFbB+zOB57QRx06eOnqDN97MAu/ue9hw60P1Yc1dIvQ0JLUvvfr07Ze818nHdf76w0NU+/s+8jdlLF4U0pm/X4gq74gWYug5stvpJTt76vyJAUzXq851/yuuuCKcBfj8889XUItLjPTZqC8zOfLLXBrbDKuFcJiBhuF8/xqmFOHAjG6ZJ30vqv8qaB3PM2VxyVED3mMnnnjiBQiw7fi+pZmiZCpogkLA9yRHIr5j/s0333waUwKFQNE9DWlno3EOFl988WCjUABoHEy/RyIYv+RvQL4rA1+zTdqf0FpAv8C/gwbAVt5/N0I1vwPPPR0MMjPA+6cNf0bAtJg8KtCONoE9oLQ60Au0QewG9X3O35T507IfjL+yO/Zg3qJGMPf72+Ht+JJqsB09kQIi+f1TL2zVve222/QNKH39618vOfLL+I787hZ005Bzfpf5GFWLML7zfQ/OCPOkXkZOymY7CGH6991www1nuYMQDaSivz/TkBC9l298EkEwBW1lR7SDZZhq1AiEpAUwDVkNIRBsAS5JqqX4zX6/QsBIxxos3S6sv4BXSfuApMBESzBwaHAffbkIAEFHVW2tFwL/gj4Ri2QgrX77cI1v/3iA9+f9+fu61Zb2XCLUIJgPb94KGlP1gOzrUl9CU+aXkbyuscYar4GJb2S+bpz+IulBrbezSwqEJBQS+ZzWzm+55ZYwGjrap1FfkvllfEbd4Dq80UYbFRl5S478jM5hWcNvGCnDJOFlG2gCm95+++0vqQ0wlXnp5JNPDkxJXhWBFUKBo2k8udNOO1247bbb7rDjjjsujvqfSVkEwIm/+tWvqnynNovw3WotCgAFgQLNdDUff5u8EJT4LUr8VtVDDjkkzHuTcHk5gE6rJuBSmjYB/eNbGr/I+xTkLkIdaMaV+QXfoG3C8wM3gcbk8FDa1RHq89B60A6Q24jdSei9aX2N8tM1EgMxb1/byDh04IKbeBAEmU+/6+IyuZQEQxIOqv4KAtV6TwNyH73MIjmCOpImD78NNtigsMMOO7iRZjojcfC/pr0Re/YlaL/IBfv4FELgMvcucF/kb5lB+wW0lLD9V3vDLrvsUtUTUD+GzTbb7EEY9RToZ+uss8730V6eW3vttasaBPUNUAg4FVCQSf59/k3aRvwtYPyKQlBCKAaBw7su41NeNsw/wCyKxHjM8+eDWe6G2aunnXZa0bm0Hn269Mrg+vaTHnb3JYFg2vnnnx9WBGQMmd8lPhnfUVPG0aLuVlsYqgTzuwwo8z+IEFgkvr+vMfWSEEC7ePU//vGPre66665n3F7Mt2qkK8qkjN6lvffeW9+GAgKgpPFv4403rvJ9VYTYC7/4xS9eXG+99cKqgBqLQkCGTzYB/zb/zrwQgOG1eSStKAgBtKFV/RbyB4JggJmCnhkpjf6M/Ft7IKbLdc7lPU5L5tZHX8oLBBlfbz8Fg557adRPI6SMInM4X9bDbt111y0w5y/C+FUEwLWMvOkE4DFhDP+mJAguv/zyD6MJnOq+gylTpii4htBaSs7ZXdXQvZepQNFlyA033LAA81fWXHNNmT/sdfCqEFCD0TCoUEvBQhR0eSGAcKnEaVJRAYAwuIUpRdPzDl+uQM19NaQVvP58fD3yXh2LjSl4jw42OiHtCem990PTYvbLB6lT0nHnh+kfgLk1oJVcyrv00kuDL7+kMJAUBDK+ea4GOKc3FHga8RPjJ3UfdXpIY9/OO+/sNuLpzLv3Y7QN68RjPSr6tyUhIG655ZaV7rjjjqloBSEGoNMcDZfO5fVl0MFJ78Ytt9zS036CYEubnhQC/j0KtOQj4BKhpMDTJuCKiNMjNYwoBNxqrN1hU98/1n9vAh1Z19ofQHr6NSODUDSsR5sGLRLLNCPbHPFyFHXngbaCXNNuBSP4bAml3ZV9B2176vC1UD2ugXo+eCQP6qe9EM1+f9PGZ47fCmn0h6l3hMGr+u8bhOPaa681xLbx9UPob0dOtQIFA88VXYKTcU8mSAY+GURGccSPXn2exOOmnpNhrLCZB0Zw+W2mSdu8bYDpy3w333zzrgiDF9yliLbjSkdBQ56juI5NCgJdnLUNIKyCk5LCQEGg05LTGQWcf2+KiKTgM93lUoWA0wAEjOcGugrxAJpP6FgKJa9jBTqYo2q7MFYJMkAWLYd7A19eZ0YH2HbPFnLqvAu63ga6hHsK+n76DW1qhGsWgSchnFE5ElC3fi9EK9wAdRU4dEzhOrhXOuiHGOWfUgDceOONJY/U4uohmuVrrrkmhONybd803XxlhmTYUyV2fuxOOkdJ8oKq74jPHL+CWn0mTPPV8ELgKDjWTNAMvlMhwA8f/mb+3o/ddNNNf1Mb4N4z/AuM3OEQEKcFejy63de9/wYBcfOTDkt5QaCwUxA4+vsbJN8GhYlCQOMov63GVFdUAtP493sdC/C3OfJ3w/wJIa6C4H7r4aSu4DvCkefdgLJvh1wOTFADUOX/ApQcYQyoofB6BkrQlTg7pbkfoD2jFiVcDXk2oeTon/DJWLxrUMf1/m6W+BLuhfq6vt8z0uiPyr+fwToZ+YeMuuvZ/i7nwSAhJJeMzygaVFsZPRn1vJcRZAgt+zBKcbfddpPxq6jQF6MZhMi/gpF0QhyWmRMEQQih0SyNELg6RgeuyLBMCzJBoHFTQaDGoyegOyCNfaAgkNn1Z/C3cP9Amh4YGMUpgEZS2jPcuCcgPXnQQQcFqZ8Eb7/B36SKmWCAjXoVNFFCtkvT++GkgGZ1pHzQjuCq3QmUc8S9JNQYhvdvjdkNIE9hkc4OFCMekZuB9pxeJGT90/vhpIDNY3LXoE79XogfQ/W/n2lG+0noa1TfnpBcfhmpPoN6rzrsmXolz9W76667wqGaOvMYkNN73X5V7RPDSzIBjK4VvagPP/P7KsxxBYzvFsrQPgw34c7FF6j6mTbgqIww/CGC7g5XC84999wgCNQIUOkrujlrI3DTkxuVjHmQBIGRkJIg8PfxqiAwXy3A1RIEgGHHqwiE4OmWBG+/wd9jJ0toubsv5osTY5JpHY/fJqur9vOg3PeHiwc4xei4vm4ZSDU5IQSB6QXU+QSkH4Lr+sYmsE1V9DRKuxch26bMvVOg5MSktuI83jrfhmxjA6jBoSmBvK7CgpPnBp+kDalJ7Q7lhUQ7UsD7d42+/yQBwMh/vHv2YfKCHnz3339/WSFw9913hzP2FALu9GNOH+bCdnoNZKjEBRjBs/cqMj/q8TVMCb5Hk+HjJirj10Nm5AcNvwVM/9prr712HbSBO3UiSoLAdX3VejcAuelJQWDsA7cLy+hODRQECkWFgfsbFARuk3aVBPIgVD0TX0KzCEYgfx+v/UTsJAkTRQCk4B/usAubpLoBZXUSSrvyLorJHUFZNQ63z9aH267HfrFKBtLyoc2bwTZtu2EKS1rH3y+BIotDxVB4ZLgJ6vq3bEBifua+XzYCLyqwp+yUFAAyvUdupVN3NIjZyZ0HbzkcFFMPPoNhukW4CpPfyjz4JzQXrMp27IUXXljGn+nz/A5o+T18c820gBF/HqYG6yII7nZLc5waeARawaXDJAjcCi2TKwi0ESgc3SugZuQ0QKHpFAJB4tJpgXY0Op7iO9K/QT/B908oAUCZN0Opo58bk7sGdc4frhraCMFkO4Fyjtad4A7EhlUG0hzx087Edtg2VslAWtcCQFBsReiJUGFkUIsYmQ0hdT46+d9Qe6t0/oIHbD788MPlhx56KJy159Kfo5xzX6+Qhr3CfvvtV9F3H7X/TlRdvfjC9k3ntXHEn2iM3zXqBQFM/xqEwKr8RjdFjSAcHMr8fiitGjg1QAPKQoobIWmTTTYJYdMktSUFhkun55xzTjgUFUESzo7rt4bEd080AZAPrbVFTO4a1HHJMOFLMbklKKN/QdqC63Li8pDRhm1nMvRn6HtQS+FrHrRCLGsd6xqR2LYSw2rErPFX4LknASAoaiCS+iPH2pE2hFOghBCHsic49/V64YUXfss9+6r6nqv/2GOPhdN1ZX7X+lX7Y6CPEqO9Z+y75be67bbb3oeKu/4XvvCF19pOjvFnFXQjoGoEAdOcudGUVkIIXObSqEwcl/qG0Ag8mahmaqCNwCVENaaoNYU9AgjVgisOTAWCSqvA8dov8L12koSJIABkpAS1xJ5gneGqAU4v24Iy+RN6fx+TW4Iy74Tcgis1jV+Yh21CCV+IyQE89ywARgKa11aRcHhM7h5UCp2OznyRfvJPPvlk0RN2n3nmmSAA9PJzf3+MduP5+HZevfceZa675UILLRQ2d8yCI37P3ymDoi3NlVfXp0yZsvjll19+2mWXXTbEqK4gcA+ANoKiI72BU5Kx0CXEFD5NDUEXauoXjZWA8Aguwv00CPJvO9EEQD62/nIxuWtQ57vDVQPCSdLtQJn8Et8eMbkB5L0JOhrKL5l67+j6zlisAeS5rTehZvMSzzNFAIj4GpH9+3WFNPpfeumly9x6662q/qVnn322PH369LLn7GuxToEtjjnmGA/LrCIEnmaOu/P3v//9cO6eTAHNSozfF6gR1AmCT6MN7I8geEpBwG+lC7C/W0GPQAWBLsbaUCQ1A6MKMY0ouuR61lln3bz66qsHi3i/NAE6hB5+vSALwMm92097wcKxaktQJn9aTjhItRdQZ4nhqgEdj8KmjJ6MKTZ/AVoxZmUgTeafZoEWcG7dYG8gTVfhtErgSkKNJyXPE18ARMx50003TZk2bVoV5i8WCoUynTsw/+TJk8NmmdNOO83Te1/aZZddDv35z38eDkV4GTC+f1fHv80RW0pMC0O/B2GwA0x9v45U0enHfQYFNxypSWkIdEqlrYBpVIVyRQSHy4KhU/dLC6BDyADNXFybwb34mSWZe5fIug1aodNMgytxPSiTHzG7dhxKoE7+HLw/xOS2oJxaRxrZXUXInNAEz478CbdAv4CMY5BfdjwqFg/gWcGaViRsOztBKIG0iS0AHMG8Xnvttavec889VdT9Yhm47EdHdONK4ZxzznEkU/U/ZbPNNgvBGRPjj5XzyqyKekFw3nnnvQ6mXh1hcK2rBqeffrpbqj1/MAgCp1VGE9bVWLsB0wjdru9DKKRw530RrHQKvep+C+nYc1ILcrRvWEYiTSFgXrM6km3adrfHX2ttF1rxe471Rx2NemkV4cyY3BGU9YzBhPNisunO+ZNwuBXKVgK8h24zA7jcl9kEuM8772wYk2tA+sQVAKlzMWd/Far/dY899li1UqkU77777hKjfcH1bg1bRx555BWoq0uESmDA+J3BbxTOOEy/sdMshMBS0Cn8pjMUBCeddJJ2lCGmVkUNhgoDyofj0tAYwlkC/dICJgronDJUOt336pjcM6ibNBpdhLveKUjZ5H/wQkwyLR8FueG8P9Ly5wRm5wFwn0KGtzy0hLyJKwDS6E8n+9mDDz5YRe0v3HXXXTJ+CN7JqD+NjrlGXL8PnVryfoDuoACQiflHyUbys88++3NoVUegHbzgLksEQQVB4CEiGldLpLs9+VGExixzlkC34HfIx/5vWDfvFtTdfriJgK7PDKBsMwGQPwBk3ZicgbTZTwCkTrXrrru+cerUqXe+8MIL1TvuuMP9/gbPfIoOuTWaQdqeG4Jkej/AiBEEQd5giBbwfgTAzmedddaDkHN/DYbFyZMnT9cgyL9DOE22H1oAncJlIjf2dJoCNGx4MS3mNasj2aZtt50CkK+h7RFIaIwb8a4+6r4/tiFss6NDEGU2CqWH0WoK4Jw/0yi4r58C5M8xSA5JouFYc0H6xBQAafRH9V/3qaeeqtIxdUqZQSc8bM899wwGPjvrgPH7D6cDMnUSwn/5y1/ezO++EQLhnwoCVw70J+Df4zkEQvAzVwh7HQnoEBoBu9nSKzT4ZULA+5jWDVTLmxoBSVcLOtVCEbvGrBGDNoyMm+BSXcu+Sp6nD+eNgDWrFTznv02Gd9SXbjch4ohYPIDnr0J5I2CDJkLaxBMAFAgdb4899pgP1X8qI3+VOf+FjPoLpfx8Bx1gbCBTM+/P7AQbbrjhq7lfkX+Ly9JGIaZj4fisvObQK/j39Gz5XpCdMMu9EWt7QY11PYH0/DFWU6FRB9ekjddCbp9NaHp+IOkKwBRT3yW7hh2LpKkF5Lcm18MtyM2WAXXdTcuADcd/8zzxBEAa/a+//vpdr7zySsNir7zSSiuFtMj4g3n+TIQCoE7gznnMMcd8Ha3gRLSCF4888sjFTBzpvwsdYlwdgUh7H5Ss9rrNfixmjRq09fHYpmg6rSBNl92ElgdokuehJUdB+Q1D3h8JtZxikJdf1qw5wozniSUAUifbfffd50XV3Gz//fcPyxp2wFnMdXe2g/82agT50X6fffb5ElOGb3mfExA9gQ4x3gJg4eGsANXrZnaE0VCao4sGRyTSPNo74XcxuSUo8w7IlQGNgw0Hx9SDMvmNRkGLTuB54mkAQmZPI4qdjstA3Z9AUCCPRu3Pgw4x3gLAkfXRkDu20BgYDNd5kJbfDKS2YCwCNwMlvwjPKnBPfcvf27xYxrLW+Q1kG7blBiPRl81AI0V8jegsAITGqJGOKgPMHCioR+tzQYcYVwEgSHcUdgkuTQX6Cdu07ZrRNw/yPJSkE86FGmwTpkHnWaADRr0deDSIrxHdCYABXh6gQ4y7ABhv8F0GBPGkoWS1b4UDYpUMpHkwZzvYpsukDYNpTE/om+2jHrStLSRh75g8wADdM2jMF7OdAEjg+2QUNyP9DvoW5Dq/aWkFQIt+fVTkZOWfBrkPwTrWtQ3bqjnhOA/y8lufH4P+DjWzY4yGbPNxKKHnUGkDzMagQ/QaFPS4WNW6zncTmtWReg4K2gzU1VegxvDmfUwbUwM17W8OJeSDgsroCZvF5J5AvTOGq88UnBZfO8AAw6BTTMiw4PWgbgqs4Sm4frPkvegYyGM0oH1jDSa4q/HDkfK7KHsOCy6o5+Gi/m06FXWagowEtmnb/lt13I05wMsQdAxPme1GCNj58yqwuwi72Ups29vHaiMC9dsZ6ka8b6Bb8I787r56nB+LDTDArAk6sSOa04Fmaryka2vDCGIa5N73ZnUk2xz1iTa04XJdM2u71vkxPxuQd3j2gIeC1OMqqK8HkQwwwABNAKNpB/BwzoMjGXFnpjmo8S7X+3Xv9WBQyfu++GMMMMAAA7w8gRRVsreV5OS7VqsEtqxqp+S9aQOHpQEGmBWRZ95mjBwZvKP1kjJBGMTHAWYj2C8gw3d71JaHgXqk1hHQH6CNoa9Dc8fiA8wq4B8tMDxXD4MIu9pyaTJ+xtDx+aOQ8dj1sdaJwsMZNV7lhchAI5hNwL+jOwXdKpy267bDs9DfoK/F6j2Dum77daOPxsu1oV2hZgd2NiPPA2x5gOksDf4wJXBQ0yPlVfBEPTGddeLVI54Tvgn5rnzUFeO2G9zBgIwezliPFyDPV9eVM4u7zn3fjUM33HDD3JVK5TPFYnFZSAeUMXPffDmD39UNQjoQNfv37gae5f/Z2FxHUNblzL9YcZRwzd2+2nMw0wkJ/pDA+PGxIyxrnfjYFpQLaj3XdJCDa8Wqc0kDcJ+24ZhTbLVuYHQa/yHD/myufRECtPOqUqn023K5bLCKDEZIBteR1/MJNt1i2rRpDefRtQLCqeflMP4MHVFcY/8nNFaOKLats0tHNZ0yutPW/M7AmPpqAkHoQq+L9AHIQzOdFtwI5WFf+FVsti0o1w/mz+M0aNYVAnx8DeNzr8+z68Auuxg+2RNRJe9NMy+c/iO47ygILBOvnnOWnFBC1FWudsi89HdH15WQSy8/h1T/nQasAylx1QDyuAsK58JxHZUQgKn+Dyb/n7NLpSLjB8qD576e28573wwdWiqUNqP5mt9yaGjoM+TVB5eYA0G0eblcOYT7N8XktrAOdCY0s3BGfHVTkC8zp625wig6/nt39W9IuUWgeoedg6CWfZG8/4NS/7sPMjyYKn2C6/z16n4z8pyAFNNQ9EUI2Aa0c6TMFsa9POBejGb+/82opn5LUCjP+O+FlNyXQe1iv5lnGctmUVe4b/kPl/K41pzkAu05fJvBP7KtOke+0xEFycVQgh1phZg/IuOgoy9M9Q8b41ppRcAiVaYFTcNO9QraeycC5Z5yqVzk/u0xOQN5k6Fj4mOGF1544R2kl6C7ue/m3Lr8OfzuyR+rzShudEkI/yb1IN2RPc/8xvHrFEj0g1CNIBSkeXCHh5gk7ByzGkBePuz3WjHZ9ISut89SVhvVQ6HWMEYlBKwb20hYKmaZp82jV2T1m4ICiSnnh5QYBotMu52EYZXsKKrlkvcp+qqwrHWsG44F49pUCKR0rkkAOKQaPCENrf6Bq4TCgHtHq3rbQ3iORUKbkIYbYTt+23dTXijUA2Bud3S1Zf5ESQgUCoWW+867BYLkONuCkXfx+amnnpqXx9CRuL6W9z0LmxvzPhy2ylXbRDj2uVwsaxm3boOAqAfF8ttRPxqT+w7azp/W07AdlTTn/Hm131iDbYU2+WqJqa9sF5MzkKZh+fmQO4ymG5FId/ROyHYrxmfR0/55ymuUzhstPehkJFOzeuZXsASeEtw7bUmaSze4G8rq14AMmSvNvX8KefxRgqO7atUmkMsthlxW8krem2aeZfJagm38tL79BJ6bCYB01eWy5YGLzUD5bNrB1W2Y/jjSPZBTmIZvaAcYah4YLUhzrk2Zvp4sC+MdFpsYEXxvuVQKIyZthei43L6X9q8jb3GuPzJPcL8yAmcxrleT9x7LIjx2j3kK57b2A/InREAK0vJanyN/YH6ub4XOgv4L1TA5z49Onjz5kuOPP95gH4/G5BqQ7m69FGREO8LrYlYG0voqAAR1utYESHewlTmlIIQtC9Uz/9gIaBqWMWQel8/yAQzthIZDdn7fUYW2TCxrnbzKZ5vmZQwqfI5XVXeZXmORJCOdDNkpDLbgem8wsnHtNCr4twRDE9d0TrxawI4xrWstAIb6ipW59iQAuN7BpWtBUw/qOu0IIbIQADN4/1amk+YUy/afJr0icW+YKdOmxDK/pXywnXD/MPdtRx6KNQgAbtWq1OB28T4mm+6c0/X3D8Yk0xaIadnoyn2r+gk1DMWzS33J3uOcP7/ZaHsE2kPHHXecTO7vm6n73J9unsR9S9sCeXktJ5yolAdprQSAq0tCwdFsalNPNXNs7uuFQNOAo6QvNZwdYHlDrc8c5hc0Hj6a63a+DcgwqvH5U07yjPsWSKaVwhl1oq6Ma6K2kaYHQXpzzf9A6b0pKEJgoDZIU4puhICd0GuYv4OHoTCX5toVc9KxNG7KSFIDszejWN53dW25bwaY+8+2lcDzTlAWljr/PkHeNMgdfRl4Pig21xIUayYA8h1ymZhseppzZvHvuTcGnng+JrWrn1AvAPIhwX8WkwN43jInAET+YNK3QVr/d4Rarr+T5/QpxeW7JyZnIK2VAPjrcFJPqJlj86wQSIZBB7eMXxJIs6/mzx3Ir8SMOfMnVUu139jmMqyBEcMPzTXMs+O9u6H8wfMnonpvWmIu/5g0si8I2ZZt2naaDqR3BocdyFHE+Z/2A0cCr04ltDE4h/N6OmSkFct3ZGDKpG9eDlK7UJpvlM/rBDpemJrASD0JAObmd8YmRgyamY92Lo3v34O2wykz9e9LFMqVyudQ1lUS60x5+umnuzkNp5kASCqpU6d88A3nnP6O2fHZ3Cu8/TfKC4VW9RMyAcC9/57paG5H2hoNjWcHm3MgNaIRbyemrisjCfWReVsJAKcfCoG8HaEdms6xSWt6dFgepNer/GLMmT8x6uehZOhTUn4+psvMiUldKnG5SMNTXkJ5b5p5RmexrHUSA9p2kr6+I7Wd3h2YmauOGK7pqg7WU35VoavR23KR3EKaDoe4KOa11CBg+u+iNu8CfY9yr2Eu7twzMF661pMCIl+G53BwBs8/pZ2dmYF2POOeanNQtmZ0ePHFF99J2uaIL+POdxBC5fTuI3jeovJ8paYjPvfcc3bmht+OtHG1AXCfdwLbLyaPGLTR1GbAvf4DCTW+ATw3FQD9gm0ONx3Qsn3yFAJJExhb5he8IM37PewgIZxhzjXNoxOjGk1ERpbZ3ZPtOWqS96qG/uDBYs011UltrA4l6NgT7AHmCZ/jbV+R3sFVG4Jcqm/Au2JawzthnBRxJoDnX5YKpXBeHIIBWVDKHJK4D4wXH6ulYukFmFUGfMmlOMq79pyBsm0PqKTInNQ9kDZuhfYpFApfjyN6mOML20/vrSfzEqxD2ikaByvlyn7k3cb3qGY3/M2kjbcAWH84KWDpmDxi0EZTmwFXB5eEmrk4zxNCAAjyHXRdlmxY+h0T8CJHaJlXNeeomJZG7zQ6vwvS0UZGd6TPvLm494ONaaZg8ACGYLnnmuqmthQyqo8aBz9jmuA+lXPJ5uvxXgFRT12N/HlQJ717S0g4FQlHU3HNBJCYPn36AjDN8ChaKt0J0zzMs9/6KhjqLqg8NDT0SYb7vb2FwsgPPUe5deFC/cXh9LD+rGedDHs3giHM2ynzKM8NFug8yP+4bVs+D9JOp76W8QDf67dKfERMDel/R2gYHKMGpPPnTW8akIPstgKA5NQhazQKno15H7S5BJ6dIrpPo+kUi/SEvABw+pjwkZhsutqbRtiOB2/kQfmmNgOuTh8Tjg6FI3ieMAKgF9CWv7d2Ktvvhj4Xq/4PJOplJhQCLukFFT7mJQYKxrCIlWOaP2gwdHHNlqXAqjEt1Q3MC6nK6+ThiOaSoWlphM6rgSHgItcaBh0JaCN9g85FQgZfIqbVtE+nyQJjVoaGPs3zkjBXcB6BMcPZeVy/7DMMFTot+RVG2eBtWGbER3Bc4z1Zc1HG+fJ7aceAEQEIkGyfQitQ7wboRCgLFMn9P83zO3jnX3l+EVIASd6fRF7YAINQyM7CI/1knk9GKLQ8Z59inQSABjaRGc+410VbySN9ISabroYlmh7sGfNEXgAcNpwUEDxJuSpAk1uvWlf2jk6gbFObAfdOTxP+FJMDeJY5EmYlAZB+727hv1etQx0JemkJjW9aLDsJgB/FtFYCIBn6ehEA7gWQOaVwjDLXUH80SG1wTWqmGkCYj3OtEQCFQsXlywAY58iYHABzLQTBS6XHyDtAJuOaGPB4yE1I1ss6tiDplaTpBGJegTl9mH60A0IkGMR4xyrUyeLNI0hcSn2Tgor0dNadQugx0jR0zkt6toTL/Z60oUurGs3U2HwDyJ6IAiAI3C9+8Yv3PP/883dy2w/bwKq2GbFBTA7guSmDcu8qg7sL03JgN7CsdbJVCe4ntABw950dSmNe8BzjmhgnPwVQvVfNd2TKmNP7mNbzFIBrEgBfgJxe+A163ikc+ikA7MS27TtqjJAJPM8Fw1zPNQAGugU6iLS/QS9xH3OGQVpQweNjmJ8LmM0R/A+RsqOjuT8+vqolaOMnlHuK651cFTJ/tl3aDI3zvjA9YET/N1MLMYMySWAEByyeFQrSHyn3IPXvsE2yWrnfjvcUwLXzhDAF4KpB+FmgP4V/c7BLjRTU1xCc/i38hwzH2yfw3EoAyMgjxUmxmZbtjxa0NbopAAmJAbsxAurU4TThOcitls513fyg95/M37MR0GvMV8DYke3oSQjVMOhIkNrg6lKO//DuSAvBG7k22BScJ8MsLuU0BUwWmL4VxWINgBFveu6559oGjaTY3LRxAQx7P7QJtDTf8rQCoB6k70mb53F1OpBf3gqwDukPcf02tAXC4AGe1UQaGJO08TYC6rGZkPcZ8KiwA6A1oAbjZbegrsyfP7ugwT2aNJkjIS8A0sjfrSOQZFmR94to2n4voJ4Ct3EOPxrQYPDMg7pZBnQOpQGwfk1UxlIAjHYZMEV79Qfs2W23Hqk+5GiSYsefEvNadigY5j2Qo/d90HToSZjtFEZhR9OWQoByFCldzOVOboK6EBlPv/yudua58Yg64bx92noMCqM610cq5YoqfbbLjXYzrUOQd3m5WD6Qa9hMw1XbQPDG5LpXqy3FZI+3AMjbf2rm5qMBbdkXVfszLQzon9+wQYq0VgIgoWZq1w6WHa7yv9+T21EJAOq4G9I+JXUd46Ar0GAahbtxBPJH9dRTnX/UBFSpXR0YkSOQ4D6vpgfGAcGtlGtTVbIbpLpcvwPJKe4M2zCflwfM9HYY5W9cH+ArjvSZcu/l+jroa+RlO8tgrhrmj8mmnxzb+jC0IPRB6h0DuYqgg05XWg1ls3kx9ycxD347QugC7g+hzZW5TjG9WCyfwPVy3rs212O5agx8H/fB7iC4b+sNSJGWAoCkXjebJFinYWv0cFZAXgAopJMjkNee/s0pr7OW28TzW8ebQeZvyjykT1gBQPnE/KL/AkDQaGKWbl2BNY5oNJPyxo58mY6uwILnJIB0NNKF1j/yupgWNBTve4F1Yl0NlW5Isk21gPCtXGva9BnmUYORiRVq1Uqx+B3zYKi3wERBrSPPUf4pnh3xeebq6F+qEQ7Z+fLem0Z+cJziuavTa5j7+s7gc8CoHo7hCvcweSgAuL8cujg+voJ3nFUqlorhvlyeHMs/y/eHHYKtQLF2AiD8FiPEs7GZDDFd1DAUz8GIGrF2TO4Iysr8nU4T9t/+GKjlciJ54yoASHPQ1BYiZRuGuK9n/p/HrP6ChhPDqLrPtM1ACabHa9jGGrFTTHNJqGshYFnrxPv8GnNw/uDaMAozws4Pcw4LqlL4x3oTjOPc8QtwulboABhqBxg+O5iCMuFK+p+ob9CIANT1HZgNvnL69OkfoMyHyAuCleut8ZUdQT0DfqwHYw8VCoVFeIe7/TKjG88XkndufLT8EqRdqvMP1wLPG1aGagOGNAOf1U4A9BpwIpF1GoyOpCXUCwBjTqRdpHrAZYFl2oFy6Tf3H0L/h/z7dXzaEKox+DUDZcZbAOT3ToRdg9DMYf4EXiDjBEbj2s12YD2rpBFvB04gXeEgqVmoqiW1MwRn4BqERyjcBpaxbLx3qiJT++O5z8D14abfALO8AeYMdgoY/Cbut4CJjpaRTBPFYnGyZcnTv91RXdV7+B412yU+rmowAbRzs0xImVWgsM+d/LBjrxdQ53TonGKxUuMlR5subYboSYL7V/G+ZUhXMwgOXd2Aei0FQL8RXyMaGIq0sIchQiboZsBJfW1Ux3JRf7wFgHsnsr4D3MA285g/D16WRuMxDwiSRyrD1R2Gqsz+4QqCbPsm9zKw6lIDxSIBPOc1Cb9tkZjeslPBONuE0nWAqWYw0U/Tl/fDXEGdJ/3H3Icde9S9w/woBMJUohmoEwKT9ALaDmv5Ohxxvynt/4V23hyzX/HMM88Mhw0rlTbkulh8z/didkdQfEKcT0+aO/byKzDdBATRriRc5nx3TO4Z1B1XASBI1wcnLwREW+Ynr38BQfKgUMaw3I9ZSLB6pLJc1UAyv3vg5o5FQ6EWIN/RXweSZCmXUfMhwTp+B0y0Hcyjy66j9fNcT+a6J9dtoFeTHxyKSFOovJ7n4ADFcwl1//2U+TTkCoLCT3+A8I/D9d+UzUJN9QLDelE/bWkOoK37SdsLmsS9MewyMP249Jln/icgOoEq+ZBgTtvG7Xx60mWCfEgwNYGW0wHyUrwHUePe2wuomw8Jlm1Hjs9itALgZ8MpAdlSZz3Iy8cP6Djykz8SG037kGAJFHS0zQuCvgcFbQbrxavTCh1BEmQmHXUc3VeDPB9Och3Z+V5+yiJ0SvpibKtryzJl54WJteD/H+Q/yDMw2hSfUfuTyv+3VBYGHJ46lMtH6OrL1X0CF5L0Sup8nDSXQUPYrtGAtvQMbPkPTt4TfEvw0uwVVJ8w59OTrwaYFwIyhIFfG/4NSdM+pG+HeDIm9wzq5oOCqlXIsPlRu9ugoFJmCwI+29a08DT8jrZ7G8g3ylZNgJVWoMzYBAXNgwo1gqATLGud+DgipPdxNU6cu+raaR710HnDIBUhPBbX3v7gHGAoT6FxPn8e9y41yWiO/pmqzPQg7TNwZD6F/GD8hGG7HoW7RYwEvCPv2AHano/ZnutOpGnsHLH6Tl0ZSc1tLM+nVyB3dT49ZRS89Q5ZLhHqGORobXxB/TucNoxaAAjqNzhUjQE6BmiZsODjgyDIUZp/59NGxfh52F689V5/Aj0R9T9ITkV5yHROP7aHsj3U3HctuJrB3X8wWN7+IZMHo2YexWKxPnqP4cw6GrEGaA1+P5nb1aNuhf+IpwCC+p4xoBDoZU7dLWzTk4xHrQm+rMAP1qB98PwRyOAOqlfutHOqUO/b7apBX4RRoVBYmBH2KOhw7lseOUW+wT8MxmFMvnli8gCjBP+O2qA0CCYX22ZQW+hp23Ar2A6klmH/6vVoMMmy1rGuzw37KAboEfyAMnRb1ZH8tEIwGHlnQ8R/X+0pTrmMfeg82X0l2qC68hsYYBYH/9B2guATAOWnIAOmH2CAAQYYYIABZmOg7agFLVIZ9k3Qb2HxmDVbI/7dX4RcmXHVwymA5CYyl4KNKdE3I3Q9aPtTkC7dbi2uX14zzbyOEZ8GGGBEoHMZNVhPQ1cYMpBGUvlsrtlhHWMNXutatYE/pA/E5DEB7RtJSj+P/FFbreBSoRuLMke0foD2tDvkvV1bwRWjdWO1UYF2nOoaE8FoWQvE5Nkb/KEfoyMv4agWaYkZM2b0HBrZOtYtFouLS7GdMXNzHRoa+hzv2K5cruxfMkBon30A7Ay0+T0YPXmJyfgB8dGlx8d5XIXbsRwF9Rp0Pb8et0JNIw6NFLSnD8gkqNM232Zw6dC9BfPG5kYM2nDk74b5ExQCn4zVRwTqG3Kt3gnODXZNA7vOFqDzLkUnbrq1k7yuR7fp06c7OjXAtsG3YrG+AYbfOs+Ignc9UCgUghfiaEHTr6a9vWLTacS/nqvRfsIOQK7h/Vw8Ffggrn23itN8/YnNzbBHLD4q0I6OPvmDQoXLgGoCLgGb77q9pNOQW8/NS3EFElweHFVsfeqnLfJCr74G3xLTIL0VE7aNWT2Dup5rEI6FawKFoUfhz36rHnRcHX10tHkauh+aRkf+F+mXc20bTisPQ2/FOta1HcmIRTJm2GLcLyBQskjC9SiVyi/28t31oAnnvJ/lm91YFUB7Mvgkrtl5fyTrcrwjlISAEuIWLgvz2BdtgHZcaktQSB8LyQxuWfUU47z3YM2hG72C+otDeVdgmdr3dHTqooyrQq6/56cLthXCzY8E1M2HE2v5DeYNFwkIMRxGAupuMdxEgDEJDYmWxaqMcNOQYfbGTNtrCzqXJ9Z0PHu+F8CkQdLSeXWi8B9S99Ts/AHe9wbo55Tbto628UreWlAWdz/Uv+EG2zBEd9gdaLmYPWrQ3BzFYim4q8Lshu+6lvecUCyGaLxqBZ4uNKK5G02q8v+K9sKGKO5l6v9wabrLL5ZXg7rHstbhfohbO9Oolkip/2YoCFBg4JMGZiJNpk1BUWS4rkKg1YN6jux55vcshOyg0G5BHfet5I/Zss22mgD5xtxr5shT79vfjhLS3oF6R6KOMf0oo29DQujPXLUHKATzMTaEJ2j3RdPsCnTslZnn3lhmdDNQBZ3s2nbecb2AtpMA2CEmZaAjz096PrZbU1DGka9h1CU9BAbhHQ0nw44GtKfgWRn6JtrAd7iuXSlVtuF9kxAEB3A9FPKkmh+Q11Fg8omO+u+gbBaNlnuaKJ/KteNR6ZRR+5lsHetaEbjRJ5z3EIv1BOrld7JtEZMbQJ7xFxLWjMldgzrO+fNqf8ftwO1g3dhGgsK6qU2A9BTmfKzhO9qG9CK/ZXwGkpzy6O6et4so8BUaffGEbAk7eHhdBALgWTqXIaevfvHFF0e8FzsBhglMSnt/iEkZTDMPhquJxVdPsX6DACHNeZN5Iz5cMo/p4RShykYIwxP4HYK6aXgwQ3Lx33NoBk9w/S+UGY9gygLf2HJLMEUcxZflG1MAU7/XkF6bxCIZyEoOUVINY/OsKvoL6oY9E9RXghgh2B2bPTMUddyAk9Dy35k8XXYT9o/JXYM6GvwSHPlH7dxlG1BeE2hqoyB9lhAACWR9GKqPO+EmOIVD2+Pgu4IGLDrMUXScG7j+FfoknTf8kNxLh5pmWZIMXzSqo7AF7W9u+1y3jkkZ+I6apa92KBfLJ8RqGWgzxObjumlMGhFo4rUIwsP4nuERtlR+nlt/p70r5YpBO89GEJzK1WCd+5ZK1TUpE7cLV/5dKVbCqUT1IHtuyqsqZuD3LfO9DRuPyJqLvOUpv4/v4N79EDXM4jPpHhaSgeeidbj2tE+BqnmVtGXnIq/l0VudQHmX+tKo5py/rdpPvlNEt7ZqN+rkIu50IK2euDrQdImQ9DQFqFf566cE7ahe5U9IU4JupgAdBUACRZaE8qsFQi0qxLMcEex0w+38D6Q9TW98nA5UgMH+QCf6yBNPPNE22GSv4DXuw/+xEW5iUgbeezJ5jmRH8zG/4Xs2gpz7S97/hjyNUY6aDQdwUNWoOT+GRv3NMPhZMLsnBBVp7z+G6oLRPSOhBoz+JbQameckpgUuz7XcCUbeN2grGfGCcPEK1QSEIFlBEQJ+JlgOnMY1b/9QAAQDJXnchraETNY0Ik0rUH5324moOQgkD/Ly4b1rDt/sBMprwU/IAnK0AmXyMfRaBthIoEzeQr9vTG4K8rtmwE6IzYhRBRRpB4pp5/IA2/pYEQbG+UQs1h2o4FzRTiXTO2JwKWXzDe5VtUPYIso8R77qYWaoGyvwzkt4Vzh/nve+ujI0rH2IoaEhtwoH5qKMx3RlgTL7BTQiPe88qdepyDdmzJjxEZ41hH4IegtCIUQh4irjB0ZmGqAk7ioWAW28h7Y9Deg+7rfk6gqCnH1gLOK/jUydDjn19/dI4HAssFfKZuot2WoJjpAKgCF+P+0St0J3kf7xWKwr0ESe2bLTbupBXjpiToTzHbsBZZ3OpOU7l/q6sfYbrs45vQFaOs59KaPGkFYGfEdLewh5s5QASKC4QU3clp6fyjgF1Q7S3cCHejuJTvIkHebndPqv01lCRyc9xb7zLIAaUP6PsfqYgfdeiuYRlvC4/w1M9kLIADw/A4WYfXzLnoisC0JGnyCzo8ZnR3QL3qcGcAa/je6432WkP5ZrOAU4gTI1zMJvqKqehVCvB3mq0K+FPCbcObsC4JKY/Yrbb7/9VbQZIhST/ggXhdIXuXe51LKuEgT1njw1hcCQXJ2C2LYjRc/70anjPFpHnwRH67y2YWCOvJ3AcyK6nr9TVvfehLaj82hA20avSminycySAiCBai7/Nls2/GEs0hwUmINOurwhsmNSwCOPPPI6OtFUyCi380Of5n5P6J8wxgsSaW2PvR4t6PiX+c54vxWUHbvEvX4DSQAcCPVNAPCbvJ72whyLEV1F2tsG8BvcSZ7n+G1C+T9yvYL5fggAOmNGOCTkfMuhIZwZGm4Dis1BGwY3kXkfoG6Yd/P4Wp6NVyizq3HImB5dfkIsq8EwHM5iHZ5vjWVvsqzpIwX19bPPx2h0WdAw3FJe9bRMS+ZqBsqng1tFTeTjfoK2dVtOWC8mN4C8lgxIkiG43H+QLe96H9O6DoPeDpYdrjJyAURV+4arN/UORb+MRboHI28IlURfWjgmBdjJYLwtuZo97yWXXDLi0FudQCe+hHeF0M+86zWq/SED8H6jzYaRjTKXwYznhYxRgjb1HwjLcTI/7Xqrip95K5qu2p/AtzzIN2Rz7GKx8n3aCOvaTMWHy5Rq5/X1oIgCIPzmXI3vH7wgefSk4WtiukJ3M2h9SMZ3aqagcpR3z4DxDE13avDX0PAoQbtGHM4H9qyHna1t4NZmoE6YqkR07epK2Z7OyqOsHoMJO8bkBpDXTgCkY/EOi0mmpVOcskEpIaaLmSoAEmjCqEqurqQ+qwbfvR3sxRcr76QDaQhoeaAFWsNydDSPo7qzUCiNygusFcrDR2OrVl/Pe/blui1XtZA9S4XSdly1iBsuTOboi7cff1eIlkt7jtyBe3nvBvytzvv1y/egjjDnl4KAoBQC80DKX8P1iBRcSkEheU/ejfEVTUERGTh43nHVeBdGxZi+ItQQs4+0GdA6sZy2AtVA07XjNCyLjhQ06Vq9sQNVMWUGyXtXWUbkd089R8+Erpx+KJc/nryro7JsG0poOLYsgbx2AiAhY2jvh5O6K98Jlh2uMnoBkEBTYRUs4psxuTPo8HofyQSTYlIASTVGFMqdPlyuYnjsvu5cotn56Mjv5huC1107UOaflH0nt/3YBIIGUMn+MWj78JgVAMOHmPR1zH0hgiOsRgSQGrSE/+Xfzfd13DJKmW+F6sMCIPMDIEnmdprxJFdXIWRwbSD5sxN0DdZ91Pp6A/44Zk1I8JnZOYigKx93yuWX2Lpa1aDcG4eLBxwakxtA3uwuALo20Kp6G5HXkW8zn7nNGH/GjBnObY+li4bRmbIeVe1JupfHIiMG7S7EO7eivXMhHY4urj7zjMd1maal3zP7A3kPnWB5PuNN3HsyztPQOZTXFfYLsdmWoO6vKXsB2sQFMOn51L0Q8iwC29vZtrjPpjiM7nvzbAz+YQ0ADcF7yjH/N4ffrFiqmTqQN6XTEeEJfMsClFf9dw5fM1rRlJqAJxj/ENILsUbgku/UJf2bqBn090jpPoPPzE8BPhKT24JyIxEAuhkntNSKyJttBABNNJsCdL+RiA7kufp2pBrvPDqVh1U8BIXuTicP827dgn2GoUa0J5qqr6HNmhj1PE8vlSqbc92Z9x5H25tz3Zi59MbcbxJpC9KOh7blXiFRoybzrGdZduhiHho5YdarqPsfrg9I4R5BEIvUwHb4e92Bdy9l0/nxMrtLbE6FdoJqVgR4du2+6+VS2tGI9y+uCoArYnJX8D3UcYXC9z7GddRbk2kz7f+X8dqRATB70gApbzCPhI5r+oJyviuhWwGQNwK2NIaRN8sLAKpqBFR7rzcCZkfJdQU6UFDPyqXSFXSkd0NfhZYm3eOuz61eEtabl4EyDzEYcE1IwdCzb/LQ0JB7rwNoX0K9Lq7I1SOQugJlPS3Hc+FDGzn0HA+Av2tx2lCj0AnqStrduFgs/4V7NYTDyP8jV+lEvjNbZuFdnhq0JulXQGH1ohdQ36XAi/xorg/znq5XWaiiEL2TOlzK4ZTlkYK2Wu3/7wQPaenqeDLK5R2IunIhptxIBMCBw8UDWtoNyJulBQDVRrYM2Ax04k2tzVVDYH4ZyI55O7RXZXplATrbJ6HvwQRuiPkQ6WdBp8dmugYC4NOhccQH9VGxgwPbcrw8WJ/5huDz34piGY/KcrlGzcRLujYVAKS/lXd40MbukI4+u3HVp1om3J+8f8P0h0DH0PZ5/BTnka7Lr5uinNPfw/PFXL9Mnflis6MC7bgSELzjuKq+dSW8rMd36FSkI5ErANlx4r2CtrrZ/98JHeMDUCbvCOS142oSZXoSAJTJOwK512JEjkAxWUw4AUDx0TsC5UFn/yUMmEWgSaBjBUaMj+G5HuT/12t+VOwGtLUAdYP6nt7BdVXoipTWjiyDsDiT++D6mdK4agxrupGFeX8QcnnA2L5vbupo59DZxj34bve9h7a25robzycrFLg/clhAlJ7kXk0B4VDSY29E+yOop/qmIc/jz5Ih0CAYpnciNTLDSFlPG4InNqe8lp2+HpT1WO2E/P7/pOq3Iss43ekpPgBlDOOVsHZMbgnK5M/y68YVeN3hogH7xOSmIH+WEgAU658rsKBSGPlCE4DOzBycuXGpdC9U4xGXB3m6nHoIpmvhWQfgdlsubR1R6KjzQItB76F8WDfnGpgXzl6/XCwGZxfT2pFl+PYDuP9tKh+vT9D2O6N3Y81mGLJdHnrrc889ZySWRBmz6NCDIqLV/VgE2jLlYjkfICKglNv1l8B31KycdAPe8TZoeUjVWy1ERlaXP8K0OnKLsZRPc7oUmIl7VwgUXKZ/F+q4nVhQNb//X63vGzGra1Cnp/gA5LuTMJ0A5KDT1lBFftoMJHXaDKT1P5266zeFI+Nagfx2DJ1G12y/iffDSdVyTMoQ08WYCACKtNoMtFws0jsee+wxvd+c37rpx/l99o+hs09lqPJ50jR0aS13fswIWFzh6erTmfprHdLcjbYbDOPx000NcAkwaIiCwnVD2gtnvdGGFxkpqOfey9DtKJbZAoHhMUw2Ei7UN07A8Np6qbJxfG1HUDyMnpUZlY9TfwE0g+HlTqYUDYoPzwiCsOTnt1PGZbqurNqCFrTeB0effsMPom09AzvaEije1f7/TqBuT/EBKGMMv4SzoY57AjqBNvz3C/9mER03KVGmnQDQFqXvQ+b1531Ma/AtIC2hrwKALE/HcpUqj/5sB6aBGmaFoTyV1jm9THQCjN3gSMDIuhD5nltvJ7uUOjWulrTZ9h+TNsNecOptwr0He2ag3SNJV8XpCpRdDeZLR4QH0MaBpIftxtw3xBuoB3+DJwFfStmpzPUfhamf4j60JYOHG+D3QjoiZScTJyEQ7kvlk2OTHUFxrff+xk5X8qQqX5+WeSN6X5cn1dShXcmNMx0dbSjT1f7/TqBuPj7An2JyS1DGJau8r0c/AoLkdxneBXWcC1OmJxW8HWIzoi8CgCS11bENCEKHeQOd5WCuWr2DGsf1btLcDRdUKZjjUe61hu/PfYjiwtzb9XoNZMFqzLUAXQQZ0LJtx6NMCPjBO8PyDNd3Qe8myd2J70fALMqzbV3It1zIu7TCh/tEpF1EmQuhT0F6670PcuXiXbZJmTCvpV5LN9AEyua3jw4jjvDxyd+kZq7KN34JhjcybyjnCumwb0Blp2KxvDvpHUff+L2rQqtBnjXodY14n1H8Tf29uA3/Vvn8VCe1Ibkduavw3ZQL062Iru0G9aCuDJjQEKOhGSinu24+JJgxKHoOgEkd1f78crJT1259DMZbAIx/SLDnn3/+7XTwjek4GrMyRxru3TCkpf9MOp7n5r8IXU5ZYwhkRi/ynSZ4SOZWUNs5l6CN5LjifGol593UWx6m+nIs0jOi0HBl4rt838q07QEOrizsHIu0BEIt+D8Ehs9Y/n+gvfVj0RqQ7vHXmRZAO6G8YCrUl2hENKWlfwnb5Oro3/Ec+V5As+PNAN+A8kJAm4ACuZvVAW0DGvzSnF/I/F0HBaVsV0FAO8G6w00EdB0klLJBU41wR6dTsokVFFTwci3Oow8/BGBOD3tsChh5kVisa8D0YRmwGWDS38diTcHfNA/Mm3WgyMgP8o06/xwItVzfpvi8lH0i1fMqqKNBbvdYbFSgOQXA91K70Ooxqy+g2XEVAILyagL1rt8uETo9cQVArz7VYcl7nXxc568/PES1v2s7jKB8Pgy4gqdnIWAdKB8kputgtJTVCO1272ZQ9Z/9woLTifX1Pw26EboeJr0h3p/94osvBhW+F9CecQycMtjGDbn2DK7Ztj0EjrveAmDmeymfBRzpBtTPOhDvc1lw7xkzZvS+HNMCNOu6eRBwfJsCYI2Y1RfQrEdtibti0ohhG8NNtd591wrU0SagZphWB3qBU1cZpef1b+p8EvJwj37BtrLdq92A8p+BXl4Hg0wU8CMbldf58+pQT6OHoP6bmPefS90tuvX97wW0rwBYkvY19MkcXXnCdQvaU412lA2xBUYD24htjXirOHU1JmoQNJJPJ+jk46pTx2lnO1DfaUQ/hIBt9OZ+G0E95/0GS3E17X0xeYABhqcpaBZ7QPtxP3upgy0AEyj4Pg95Tp9TRrcR66ruvWk9BSLpBNpTE9CHRZtAOgS0W7LONlBPI/8AAwwwwAADDDDAAOMK1DdXOfRF6HmphTpzvvTSS+/xGpMGGCX8d4CcE28AeYiMUwBJo6Vbio1bOH7LYrMz/GFhBmPrf5V7DVAeh92XJcBOiO92x2E45hv60Fj+Q9O2m4CMP3A5965J9/yu7bbbbs5isfhN2nDp8FfVV8w+HZPfw6U35+KLQj0dMjIS8A4PDdGjr36JrxlcKnQvRNPDP2YF8O1GtNJw2myz1UjItkZ2jicVlbrvpSN7xl3Y4Sfo1LqguUTmIZhjIgh4jYz/Ld7jcl7m+si9a+qe/utaeF8ZizYXpO1/+B4YeNRHidOGP77ffOX06ZVeAl6O+qQl2pjDUOLxcVSgLQOCaBALYclzMAR4z6HGuwHtGn9QF/G822u3cHXEvQWjDg03s8C3Kli7jnvRI1xGNNBs99G7KSwDfoXOmznF8JwhPUdmfEus1hfQtEsg+c0k2bvjo8/ud9eFuC9CgPY+R3vhGK9SF0eIUf4tUMelMtoKOxNp+xHKd3UoB4LDDVCHc11x2rRpQRjQRE/TCd71Rt5tnAIjB/d0GEgC73RnoGHh8nvM69H0uLPRgDZ17skfFCpcBlQTcGu0+R6UKek09G3IPDWAPHQmansq8EQB3zlWzJ/HIfF1nUGn0TknjPrcy+huVNkOWpd7o/AGv2SzIDffjHr3lqAdBU+I6CNsH5zO1bh9HpntWYVJALn1bsNYdcSgKWP/hXVmmMZgn924nRr5qKlLcB58n+HTg/rKO+7573//23HZDsYPB6UK6rgR6XDaqTmvoROo6uaizHec+1Npd3luuxKYlPs6lGl9EbroulcgrZErGEZ9MGwetOdW4rwrsEytH3zH/kUZfRg8ny8/XbCtrl2BewHt6pCl52SzpUDpSkhBtlis0hTkG8wjDW4GtFkLaqbOj4RsKwSwBb6j86YhChkTIIRrpuNxG+LUZ+ok92FqAIVQ3JTRI63hIMuRgHbeyPtCLDOuOrusErMCSFZAfIe8EKGIq/HvRzbHiaCN7NQYJhhduexS5wyoq0NIKJftSuO+45ZUyuzN3zQZwbEKtAn3C8WsDJQ5kG9tGUKLV3loiKHBjKW4I2J6HwO5xuy2oK4nCedVbzulB156wpDGtoSGcxhHA9pzZM8zv7EcazaS8WwADCNH6f4reV8Tb5FnDwTNnwpsm33XBGizPghHK9wdqzQF+WGqGNHyBOmRgjbzW7w7x12kw7yFzvMcVzts0zMBaEhG/Cj5hp/i8r9jrEaK2KYdTaFio02ZhWzDY4dNE1wVPiPWAqg7P0yWgleoAbT8B9Cll/Lu2Hu7fzf0kveQB3G0nOPTZhZ1qDwc8KRt6DDaPaFUKG0QHzPwDndJ/gTKdrpR9jTa/xFpNRoCWZ4kdCPXnqYOlF8Eygc40QsvM/Zxn5+aLRWTRw3acs6fV/trtgNzr6p/FJQXEAlu+DkSyjw3uXcaaRsJTgf6ahOgPdX2bFraBlfGKk1BviN1Ql89O4VtDjcd0Ll9OlPwh+eqer9VTG4ARVwqM2S2HdFjq3qPPZYDzRgLT1dO25OxW0pt8jy0JAmfkce+K5XCjwNjhn9I2torZtUAJtuYvGt53+sg56EB3LszT2YzcGrTk20Zqe24tu1FA2NTKUx9Be8RoRDgnb8nLWM+8vJBM2rAr5AdiMLjZymbDkqZVilUujqxh+IeupkPA7d5zMpAWn6u2jbSTy+grRATIsKRPzC/V8gpURYDoQ0UXO6XD9McrtbNawIdYxSOFrzD0bbeZtJ2MxT5E0cAUMBROIRQ5qoAWC1mNYAiRrEZjhxcLj9D2Z7mqfWgGQVAak/mbulLT55nFmpY41I+LSb3DJgsaBJcaari3/xsoVCoOUuAvHAqL+8J0wNuX4nAMEyasQ9CZ4Opg5pPWs3uPJK+QD01hfCOWKZp2HTaMHzXYZTfEdqLe6dh7+fqEuzapP0TeoH6hkbfMVCpsilpz3N/E7QKpPFPLeFw0o1DsCfP2zU7dr0evCscSRZxQEyuAenHDGcH9OVkaNpxqS9NOZzzB7Wfqwyc354rjBjlRp81I3lfHxbLGIZJCDgdSELN1YExWyKk7Tzz5zWDWUcACDpNOLGVq9zVck5MEeeZxtS33L+5jGpdmPYUALvGdyt8vhSzamA58j5CWSPecCl3b92sA/XdVx2YU/Ke9p7l3hBiQWWkjPEKfY+husPIhAC4nzJXe2+oNPIu44v95q+aRrlXkr8a6cPbg2mb+9A+jL6iZfIgeY5yqWzg0aN8hrF/RVu3U+9UKDPmcT+lUiwuSzkDsDhNW9ZgKDHbfLcuH0P6bbQRgpbwfDLpN3nfClQ1+EpS/VXFmy7vkp5Xq98fk0cF2slsJCDTorhPOxOFcQoNbNJgxDQN0nCcn5OHA2MF9/kAL2NyAjHt1jO/+xMSZjkB4OgapCZXR1l3ddX88Dwbufbb5Nvpvfw9Zo0KtKujUQBtakltmMOSpoU7xP2jmFOFGkNhL6i8WHkXbYXRBybJhIAg3cNPDnLuz/XSkFYqT+F9n6fcc5CHd5in05Dlz+bZw0E8TSjENhT5drkaP67hmHDSPP47HDTCtWGeS3snkm6Qlr24/rpULD3K1YM/NiDPsxA24urvVYPUFlff23LEJi9EZYpop/XlDUpNpzy9gDZk3rR850pMsPZzdc6f1H6Zv+ORapTRIJiEgMIsGD255sOC+44GITIa0F4D88f0hFlLAFDIEdaz7wPoPNdwcV+8gQ4kveWWo8OlZUKPoFo8Vh8VaM7RVAeTpIEYn14DUXr360kOe+5j/n1cMgcHku1Q9cKq7T+4B4zaHm1lzAqjmxTAcwF6zHxB3os864dgJOTQ4cxjJP4Xz9n5Cfn20A1CGvcN82pBltGWjIT0O+qp2nudBP2HBrzfh7yw/Mb9qeViOJBEOtM08l7iXkFg2PJ/Q7tx/3uuO5C3NW23dZwiL/zmQINay2VQ8t4BJca0zqiWf6kftM2IbHTmPthNIjIBz70u1k4L9E+RPIsxW4rk3uhUCUfEZNOzlR7Qt52DtNWU+cVwUsCsJQAEBV9Lx9HoFXouHckOZlzAo6GrTBNkG/tvv1itL6DNL9Nm3vvPDn0C5LmABrcMoJyC59uxmt/s6oCx/D/sfXw2NqBHiLcVArTrvLEGMFA2cov8M+UD1aeL+ucEyredqsRvv4lyd4RrsXysAUp4TseC++/h/vDMms2zDkkrIwlvD2VKwTHra5TVX+ImnkNbaDEtYxtQTQ0vfW/bziook48bmKnaIwH11x9uJiCdhOxSX9KC1KTCvx1XmT84a9XBaVYQAlz9d08ei5YNwoxr/miwmqC1IwXttGR+MZwcMOsJAEHHmZ+OZKDNYQtZhPdA1d9os32fU/EKNRCPIHswvqf+3X6PAThXjlVSHb35XJ7TN0BD2A+598AODYpfi0VbAqYNmgDXh2GcLCQV9TOm7kSWTeD+btI8y9+/Ycv4mpagjHNc35W0ir35DuPCGWD04FgsgLLGPMz+Ju49TzAYzLgeC4XovmgloS3abDlNIlvf/oSO30kZjXZOKYT/NlreW2oC5Mm4xrBvcBsmLX84aFhK5WpEnIRdQ0HAfd4gqMv2TcO3AZNjMctpGEwIUweuTikSeo5QVA/aaMv8grSU39ZfgvyJKQAEFWSsn0FG4n0Y8uTd+6ETSWvrL09dpfHcnjXA1XlYT2vStO9S3y6Qo+ITkMx8KzRp+vTpWZRbv9H2taJzbQDtqKrrTeb3tNUEKPtlRt2vU/5m3nMV18tCI4D7pkyfKBaTAf2tbob5LqM93VS7OsOeOrvSzjTKz8u9R455tqBHlQXDYB5oB3pj/tF7yqe/aQ4EhcyvDeIa2rrj6aefno/7B5BMLYOhUn8pKOHnMbktKPddKH8C0K2QxrYPQK+FUjQg7RKJEQyfXrM/gefgcBaRrP9NHWO4T27pMn7Q8KA0dXkoFrNc3k6RtAr7YEJDDP9eQP2OzC9IbzhHoBnIn7gCIA8qz0uH9h+24wYQyr0aWo/OdzWkCq/6qmV9ROGhqOupOW+jfo0Q8Zn0z0A/oMOH6KncC7WEoLkAXl/2zAJP0vEwygYhQPpHIacOc8f5sgz/t5hnmO0QqJF2aogy2ajP1aXBcB4/1yupI75JljaTj3TyxHO0p95V3nMdNiyWyteGzDogXIxzGMrWg7phZOR6YXy+jnZOCplNQNHvWD6i6xiDlLVe0gS6Rc25EjyHZd+I4CbNNfOzAPlVgSQAZPokANKZDHkBoDtwQpgicjVUeMKhoWATkNfyoA9BelfM3wtoY2IKAAo7sqYfuoFisQaQ5wm12Zoy92F0hAncyaejS1tNgPyu3su95T5Gm1n8Nt7BY2D2TSEt49dzzUZnbvX6q1nnF0NDQ5+FSZ4iP7PAU3c6zyGIqMFJuc888GCqGVD2Xsr+jfzgt1AZGvoMz/l3qjU97mqC+a0g41KuzHdcxH0wtHFtOFuvMlRZkPSXINf/G+b2pLtnXuGh5uNuSo2a18fsBlD0s5aPaBs1uR6U1yVcQ1zD8Wg5ZL8TqNGGeM5PAcLfwjU/BcgOcuHe9yQoBNLoLzJnMO7DSVIRaQqgm3HCDqFgE5CXphnNjvrqO/ML2pk4AoACQZ2mY80POc9MZ9UpGQP5DH1r6tSpDWvF5Mv84XQfysiNL0AXQ+FcQZJmMMI2jWVPtgweRkvb5z68y2u6Nx0K7yUtCYCwfEa6qridIn9MmXsLPEAhgPvnuDQIAEHZ/Fn1AZSvmb9RZvNysXgs73kYuoP8k7jW7B7k+fxYPQNpHX28aUtLv3sMpkBOI7RdvAd6C/XVQlTvp0LaFPx7bbeINuB3HMmza+Fveumll94Hw1v3Aq4uW9rm3vE1DaCOu/4Suo5hnwf19CLUMWdvyH9/dxHqZCUzp+VJmadGe+Q5/5sHD0muGgFDfwE6+SQjoAFagl9FHUwLgpqrfShFI25lBAwH0DQDeU3DovM4JswvaGtiCAAy/fE+QGfx1J9mP3QGOhVFhuegCSTXM79n23teuWr6ojw7oqoFHB2rZKCMQmcZ8hQWLfeA2yyUvZck2w67B20bqvmHIVmHnJ/EfB2H2p5WS9ltKXMIjOOcNoDv0U01zU/fShm1C9Ntb2XSksOQhrjsHHrK3UDan7n+1vx2oJyBPvXuc2lvj1jPQ0218isAdFg6krxbuR8KXXD4Hf6eCoCjKbeaHn9c34xQ0EfgYNL1BrRNR9qWUzfy0t/rmntf4ggI2poHSmvzt8fkDKQ5JUvINjdxr29/wqox2XSFgCcQ66ciuXqThXrnfg0o4fCYbHr27wJa2mTIaxAA3I4Z8wvaG38BQIbGPpePwlyXeyFDuSOvGc2gbOYuSpVmzJ/tYiNZY9TTpLl+XuM0RJ5ORb+zrrA61OrdvvfAWDXV/UGsZ50aN9uYL5MmAeA/ZidD4FegH8FcRgYKOxO59+TjO6Cg6nKlyDAXcu8S6U1cw8oB93pFbgT9hDd+MjbbFpT9RGgsB9rT068h5gBpHyZPX4TnmtkVyH8beYnpMrSbgpAdTiOO+ElMHjVoK78uv3VMzkCaWlxyBPKaRmwPwEzTCv+WT4cKbUAZpzJqeMK6aVUh7whk6PCW//7k1QgALmPK/II2J4QAeC+dJoz6dCCZ9EaubkZJ58zlyZj5bhkNI8oDDzzg6JVnfr0HMzdey5EWJDrpzkuzEZEkBU84C1+YT9mTuW5oeh3VvJerdT9I+XzcgrBhh8fMcYi0i3P5Lh829SqzHgWyzTiU9YBQfQ+y3YKC5yAAJO/z4Nkpz0lQ2IwjuHcTT9tRlWmR0xyX7ULb3nN1ObNp0BHyrqLdS+Nj+C3ibRIA4Yhv20Kb8da//zuxSAPINtRaYjj3j4860hNt+O8gwwlXDJrGtyc9HGkekZ25yH1eKCkEFCYNzEuamqsaUmJ+kdkyuDfOf8I+MbkpyM8EABhz5he0O74CgER98EPHp5NwW/4zt12pgZRX7Q2WXO6t3Iz588Lhfi7ZpiGSXfIKvu5cdez5UczqCKooAD4JObKrHQi1B51hFBgepBn85M0AlpGpvhKbqAHF9DJchzqToTCC8ux3qWbfCpMah6D+nDaZ9jzKLcObp1k2JltPNfwvMKHf0pahKBM0IBlWivfPek5jLFID2t6R/BonHKoE5ohnO2YCQIr3Tb0QEyiSPxm46WagXkAb2gESWjqLkachMZ0ApFqfVgPUDlTx89DJRyOfgS4k79OcP8EDNsNvwVXrf1o9UJC3PTSE/LwAGHPmF7Q9vgKAzuk8M0hPOtYtMbkjKO78O1icuTZlfp7DakDMfyifL3jO7//veHR3PajqN7h9+RfUz/zv84ht38NlHajhePNmqLxUeQ91MscTREDw5mI01apehJmehoKQ4Dl4+PF8bSgMeI8Gva5DpSFcwrtoo0YA0EZTAUB6OkHZIB2eJ5etjlgHodQgAPjObE7cDBRxiTdMeSLaCox2oG4IhRZhm21jIJCf3+p8NpT2BCgEdNBqt8qQ4GrD76HE/GoGp0MJHYOxUCYvAMSYMr+g/XHXAAwCERiFy29ickdQ1t2AYSmGqwar+pFfTSK0C7QJNIy8lEn7/1URPxaTewZ1FQTBFiC4DzaDeK+GUHOcdztQNmM6visdd36aGoD3MNTW0N0Ig5sRDO5VCIeYkhbWpCl7Xqxe01Y7UDet3dcLgKYxFkhXG/krjK7vgRrKE1xlFBnm9dw30wDC7sV2oNjXoLwRVuNZ19MBymr0y8cMcNTt6IVJGc8CzB8IWh8QRB8NnYaauQKbphaaBWXhXubP7zJUS+gYr4IyhvHqBH/PUTkT5UFb464BpP3/ouVOsDwoPof+5XQ8GY1LOSwfmQ7VMD/3agYLh4p1IC/t/9dltitmaQaacDqwEOQ0wvVxbQjGL/TekfobsWhbwCSrQdmSHfdh3wNXIyCvSHtuPlqAq3YS2/44f+BjQ0NDn+c5TKMQCtl5+NT7DYKjrcckZfxOmTgwq+Q94LZU8++BoFmUqUbYmZhA2X9SVs/Av2noqxSDw5PfV9+e9peOO/hoUqNpXghMg1xpaSkIyHPpLh9/TiiAvx+LdARlddfN74Q0mEdNDEWeNeh9CtJbUIchj/CqcS7jWbU/89kALil2dc4j5fJCqB2ejVVGDdrKez6OeodlPWxzuOmAxmA0dIy8AOjKE4zijrjBuMLVf2jX6fX+c3ttV8wvyA+jBVe9rzoHLGwD6vtNLiuFdf74/Gmo6Zy/GfiOfWEw/cwX4T5skYXVNY6+lXY+TNouMHSmacBQK5OmFjM3QsCw4kHrIH2TuJHnoUqp9dIjRY2/mGeaGjDCT4nl9HfI75DzN3Mq8lhoKILkOUkLfg9cw8ifB+25marBkFYPyngGRH46IBSkbgTy3DuNbnasrSH3KwSNIwct+i3/3VuBOp7FkBcC2gR0Me7oQWoZyD6Z5vxC5u86KChlnU4aD0FNQP+FZuQ0oa17by+grXxQUPuCv6ujdj/IthTgwnc08hgdO6i2XEW3vuDuyXeuZkc04o3+5ydDeYu8YcJCgIxWoEwKl6WPwKiCe/YDfINMnvcG1Gj5RfN41ElJA5sjXYDTAtNCZRCfs2i61J/Kc0tbgHmUMZyYx5ffirBxr8NF/HpHkTYJ8nfVqJWB52N5z3IyOPB/rn0HdRndZ36YPGN8yhZo807oaspdZ9skdxUbj3K6XruNtpv5d4Kag3UaYh50C+qqCdSPxAoUjZSOlnr16dsvee8A5lSl/vAQ1f6uRv7xBt+Zj8Y0Vjgovq4WdAx96WVAqeO+fhpSzc9cK+lUWYejvrqmS3mqym2ZX1Dmt5Br+45MLR1VZib4jnfAXL/gu9xR2BDGm3xXTe6izEUxqQbPP/988opbs1n9PGwr3nrvPoRvU2db2tfDMNv6zLPxCHT2yebTPP8vmnG5/Djlr+RqJGB3RF7Os6HDnDvXjPj1z51AeZcItS/kXW/z8N/fZU9j943qaO4E2tEmsAeUVgd6gXYHdwSOKkblzATf6pKpQiDjpT7CNg2g05q/6CiGveoqyisNKQA+QHmNa/S1MMGUifWlv5C833DNvLPagbKvoqwuvrOEpE6AUXVR7squ0AtoM7lCLw2tDC0LKaCbnupCuvsCfs7191w347sMKjJmmhTf9ybIyDvuBnQXoa6+fT0YJg/adolQg2A4t6ED9DlwOtYXITQe4NsNuKKW00ydHwnZ1qhidTYFjTq//jlMfwtkzACdefoSI26AAepB33LQMW6BsfZ2gFwR0IDsvWl9i/IzQA/ghx9VSKgBBhhggAEGGGCAAQaYdYD2qz3E0OXuWWjr6TjAAAN0ARhp4pyP3wa0aZzDvP/GmTFrpoD3fU6KjwMMMGuDzjyxzsdvA9rRcSd/jqHIQpKNNXiX257dqCR1FW9ygAFGDDpZcsyR+r+kBGh3rJg/jxGfIJVAGzpHhRDsdTgnFhlz8C41m4S+7x0YYIAMdDCZP5wSFdG3E4ETaHNinY/fAtR9C5SCkIq0XVg0Pe9xLMC7/LsSBgJggLEBnaue+U+FRhTVuR1o03l6wvifj98E1NMzMR8Lwv0i4cAWoCCYaW7svGsgAAYYW9CxDMmVZ/6zoFFHCWoG2h3TDm2bw00H9Nw+dXTTDWHaI9QCFoBStOPLYtGZAt43EAADjB3oVDON+QVtt+zQPLc9C7AbUH7EDEN5DzmZEmoOww1G7vUIgWgjNonFZwp430AADDA2oEPNVOYXtN+0Q3Pf8SzAbkDZETEMZQ1ukh29DrT8B1Wf699CyjAWCBVmEnjfQAAM0H/QmQzhnuLxC+e5hlS3w3UiT1Oyftvdj80Q6yfkBUBXZwF2AmWbtt8OlHsVFE5ejvgXFIKaclUwhLMowI2hwkwE7+zq7yEvHc/Wd7vNALMh6Cj5E3xGCuMByDhdBwOhbCsBkAJ7tD0LsBMo25MAoIzMn48lmDG/4F5Bl7BNTJ5p4J3dCoAULHXUh6EO8DIAHaUfAiDBJTcDeMwdm28JynQSADJ9EgANZwF2AmW7FgDkG1Uor94bZOSDMTuAZ6Ml9QIjRWtErAmIO1LQTrcCIKHjke8DDGCH+QqUn3P3MgWw3FZQ3louToE6nQVp/YS8AOjqLMA8SPd0YikfaKVp+/Ugz3Mk8u/0kJyPxuwMpLk1OTturgc8DnUVjakdaKPbvydhIAAG6A50FiMI5UNrGfatJyMg5ZeE8vEE26rJ5LcSAB3PAkzg2WPY0yEkQrU9OC1x7cgwpKtd5I8jk1kXjNkNIM+lwS0gBUazuIF5ynsOLhqbGDFoYyAABhg70GH6IQTyEX5fhFpGiCKvZYfmue1ZgILnn0N5r7wE08zrRgAYdShBLegzMWtUoB2D1KaAqU4FelrCbAbaGAiAAcYWdJp+CAEj9SS0PHacvK46dDNQPs/8Xj2NSKpPS2hon7T3QZ5LIWTW7EzL0YB2DJeWn1LtG7NGBdoZCIABxh50nFG5AlPWU4sM9y6uiskNIG9EAoCyuvgmRtfomJ3gw319XkIzAWAo8ATV9WZqfJ5U+7eEwonRzUDegpDTiASnF21tId2CdgYCYICZAzrPqDYDUT550dWcX5AHeT0LAMq1ZP4E0vJlEpoJAP3888zaLTQENkRYJs3fLJyyHaHA6Cp0HuVchXDtvuUhOeQNBMAAMw90IDv0iLYDU97TfcSMmNQA8noSAJSpV/tbnmVhHpTXALaIWTUg/UvQZVB2uGuXqPF34PmDUH7q5JJiL1qTEYbEXTGpAeQNBMAAswbofC4lin/FpAaQ17UAIL9r5k+gTN4G0FQA9ALa8GSkhOzUKe61Jbj6kKAzUVenbCdQPjucNCY1gKyBABhg4oOOpy9/YtZTYnIDyOu2Q/fM/IJyPWkYnUAbySVZ+8Y8Me1d0L0mRpwPvSZU6AHUGQiAAWYP0PHCwa8RLQ+dJa9jhya945y/FSjbNwFA/fcPNxNwUkzT5z5/NL3OUCMKP0a9gQAYYNYHnS4cHBvhEWctXYLJa9uhSRsx8wvK91MAbDbcTMAq0FuhcIR8hIeKtlwd6ATqDgTAALMu6Gyq/fmRX6Na2/MmyW/ZoXkeFfML6vRTAFwx3EzY9OSxZZ6JmGCEoFGdR0j9gQAYYOKCzmQknCOg+rVxff41+CVmFTJ/xxBflMmHBMvOx/ceGhXzC+rZTsKIQoIJ6hoIJH2PguDa4dsA7QJvjkVHDNoYCIABJi7oTIcO96mOMHhGx5OmBeWanY/vcd8pzavvteP3SrY1DRK2M5qgoPlpTV7QuUOxLwek0s5AAAwwcUFnWgFKwTDycCuxm3HUBDwotuM24DwoP37n43cJ6p833EwN9I0YsVCpB20NBMAALz/QScf3fPwuQP28R6TIQoT1C7TXjSNQVweD2AYkBgFBBpg1QGdN5+Pray/l1fmRkG315TAT2jE+YoJTlffErL6BNju6AgvyOx4NZhuxrUFIsAEGGC1gpPkgDwLdAXpTTB5ggAEGmNXwilf8Pyox3RfV0lBgAAAAAElFTkSuQmCC" end
atlasData="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFTlZVSAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlSPj1QGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS9/////70UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQeOb/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw5Tz4oBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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0///OQAAAAA2//97AAAAAAAAAAAYSUgYAAAAAAAAAAB9//80AAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAADcnJyAqurqwAElZWVAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cC1dXVAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAABDo////////////////////////////////5w8AAAAAB+//7FExeaebUgIAAAAAAAACUpuneDFR7f/uBwAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAOOjo4Bq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANycnICVVVVAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAANsD7///////////////////////////7wDQAAAAAAAB+//////////+4CQAAAAAJuf//////////fgAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZL8/////////5UAAAAAlv/////////8kAEAAAAAkP//KAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAp//+PAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKWt7RQgp4P/5DAAADfn/3ygIRXtrKQAAAAAAAFD//+mtqqqqqqqqqqqqqqqqqqqqqqqqqqqt6v//TgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUv//jVVVVVVVVf//pgAAp///VVVVVVVVjf//UgAAAAAAAAAAAAAAAAAAA0gYAAAYSAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHT//0QAAEX//3MAAAAAAAAAAAAAAAAAs///////////////////////////////////sQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACb+/////////////3kAAHr//////////////iUAAAAAAAAAAAAAAAAAAHz/4SYm4f98AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAt///IJSXJ//8sAAAAAAAAAAAAAAAAAAV81Pz///////////////////////////zUegQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgf7//////////8gMAAAMyf///////////oAAAAAAAAAAAAAAAAAAAAB+////////fgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALv///////+6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAlUlVVVVVVVToEAAAAAAQ7VVVVVVVVUiQAAAAAAAAAAAAAAAAAAAAAB7n/////uAcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAWx//////GFQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADVpiYVAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJTi4tTAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8D////AAAAAAAAAAH///8C////A////wT///8E////A////wL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AAAH///8AAAAAAv///wT///8AAAAAAAAAAAP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56fh3A/BQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AN////z7///8AAf///wAC////Av///wAAAv///yf///9K////Uf///1D///9E////Jf///wH///8AAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T///////////GsOwAAAAAAAAAAAAAAAAAAGklVZIZYVVVVVVVVVVVVRxQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////A////wP///8E////BP///wP///8D////A////wH///8AAAAAAAAAAAAAAAP///8ANP//////////////Q////wH///8H////AAAu////iP///9L////4//////////////////////////T////Q////kv///y3///8AAAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAXMzMwv/v7+Svv7+0j7+/so////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////+9MAAAAAAAAAAAAAAMnP/////////////////////8iAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///wP///8AAAAAAAAAAAAAA////wH///8AAAAAAAAAAAAE////AE3//////////v///3D///8B////ADD///+i////9f/////////////////////////////////////////////////////////3////nP///xD///8AA////wAAAAAAAAAAAAAAAAAAAAAABv///3n8/Pza/f39/////////////////f39/cr9/f1a/Pz8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAjf398AAAAAAAAAAAAAB/7+/gAAAAAAAAAAAAAAAAV+1fz///////////////////////////zVfAUAAAAAAAAAACja////4pNIKAsLIkGDzf////drAAAAAAAAAAAAnP////////////////////////+xBgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAA////wBA/////v////////9m////AH7////4///////////////7////xf///4v///9j////UP///1H///9l////iP///9D////////////////////Y////Nv///wAD////AAAAAAAAAAAAAAAAAAAAGf7+/sn9/f3//////////////v7//f39//39/f///////////////5z9/f0AAAAAAAAAAAAAAAAAAAAAAAAAEv7+/pv+/v5z/Pr8Af///wAAAC/5+fku/v7+AAAAAf///3T8/Pya/f3+Ef///wAAAAAAAAAAAAG0//////////////////////////////////+zAAAAAAAAAEHv///jYwMAAAAAAAAAAAA8u////5cBAAAAAAAAGf7/3WFV///GVVVVVVVVVVVVZ+f//7EGAAAAAAAAAAAAAAAAAAAAAAaEhAQAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAD////AAAe////fP///8L////3////////////////////////////////////9////8L///98////Hv///wAAA////wAAAAAAAAP///8AQv//////////////af///4z///////////////////+p////MP///wAAAAAAAAAE////QP///77//////////////+////9Q////AAL///8AAAAAAAAAAAAAAAAACN/f3878/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/+/v7/////jvv7+wAAAAAAAAAAAAAAAAAAAAAAGv7+/tv9/f37/fz9Fv7+/gAAAACl/f39o/39/QAAAAAY9PT0/P39/dn9/f0Z9PT0AAAAAAAAAABR///oraqqqqqqqqqqqqqqqqqqqqqqqqqqren//1AAAAAAACjv//+vDAAAAAAAAAAjLgAAAABm9v//hAAAAAAAAEn//2EAAP//qQAAAAAAAAAAAAAn5f//sQYAAAAAAAAAAAAAAAAAAAax//9GAADx////////////////RgAAAAAAAAAD////ABf///+E////yv////n///////////////r////o////9f////X////o////+v//////////////+f///8r///+E////F////wAD////AAAAAAAD////AEL//////////f///+3////9//////////H///9Z////AAAB////BP///wT///8D////A////wT///8E////AAAD////hv/////////9////+v///03///8AA////wAAAAAAAAAAAAAAAHv8/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8//7+/v////80+vr6AAAAAAAAAAAAAAAAAAAAAKb7+/v/////hf39/QAP7u7uBv///wAK////8fz8/PD9/P0K////AAX///8O/v7+AIf9+/3/////o/39/QAAAAAAAAAAkP//JwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAo//+PAAAAABDa//+RAgAAAAAAAAB+/f9/AAAAADfz//9SAAAAAABV//9VAAD//6kAAAAAAAAAAAAAACXk//+2BwAAAAAAAAAAAAAAAAax///lFwAAnP7/////////////2RcAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yP///8j////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAA////wBC//////////3//////////f///8f///8a////AAAAAAAAAAAAAAAD////Af///wBr/////v////7////b////Df///wH///8B////AAAAAAAAAAAAAAn+/v7l/Pz8//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////nf39/QAAAAAAAAAAAAAAAAAAAAn+/v7p/fz8/////4b9/f0AHv///8r8/PxB/v7+V/z8/P//////////Vvz8/D76+vrH/Pz8Hf7+/gCJ+/v7/////+j8/PwI////AAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACM//+vAgAUtet/AAAA6L/A6AAAAAAARfv/4gsAAAAAVf//VQAA//+pAAAAAAAAAAAAAAAAJ+X//7EGAAAAAAAX2dknAAax///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////Av///4r//////////////+n///+w////Ov///wL///8AAAAAAAAAAAL///86////sP///+n//////////////4r///8C////A////wH///8AAAP///8AQP////3////8/////P////7///+u////jP///5b///+f////Wv///wAC////AAAAAAAAAAH///8F////AHf/////////+v///4L///8AA////wAAAAAAAAAAAAA4/v7+///////+/v7+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/////9b8/PwB////AAAAAAAAAAAAAAAAAAAI////6Pz8/P/////4/f39d/7+/gDC/Pz8/////+/8/Pz+/f39/v39/e78/Pz/////wPz8/AB5/Pz8+P7+/v/////m/Pz8B/7+/gAAAAAAAACp//8AAASEhQQAAFCeIwAAIZ5SAAAEhIUEAAD//6kAAAAf+P/jDAAAgOXA/i4AALLl5bMAAAAAAACQ//99AAAAAFX//1UAAPT/4qqqqqqqqqqqqoQEAAAn5f//iAAAAAAARv//5Syx///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE////AH//////////+v///8r///9H////AAAB////AAAT////QP///0D///8T////AAAB////AABH////yv////r/////////f////wAE////AAAE////AFD//////////v////////////////////////////////////////8X////AAL///8AAAAAAAAAAf///wT///8B////zv/////////m////Fv///wAB////AAAAAAAAAAAAVPv7+////////Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/////m/Pz8CP///wAAAAAAAAAAAAAAAAAAAJn9/f3///////////////+D/f394P39/f///////////vz8/P78/Pz//////////9/9/f2B/f39////////////////l/39/QAAAAAAAAAAqf//AABG//9JAADx/58AAJv/8wAARv//SQAA//+pAAAAk///YgAAAHblwP8rAAAVg4IUAAAAAAAAD+3/2wAAAABV//9VAACr////////////////RgAAACfn//wTAAAAAASw///8///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABb///+D////zP//////////////zP///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAv///wH///8h////2v////n////4////+f////f////1////8/////X///+y////CP///wH///8B////AAAAAAAAAAAE////AEv////9////9P///2////8ABP///wAAAAAAAAAAAEL7+/v///////39/f78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////1/38/QAAAAAAAAAAAAAAAAAAAAAQ////wf38/f////+K/f39uvz8/P/////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////t/38/Yv9/f3/////wP39/RDv7+8AAAAAAAAAAKn//wAAF9nbGAAAnPRTAABQ858AABfZ2xgAAP//qQAAAeP/4gMAAAATt+iAAAAAAAAAAAAAAAAAAACa//80AAAAVf//VQAAFKvz////////////2RcAAAAAaP//RwAAAAAABrH////lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD////ADL////5/////////+3///8y////AAT///8C////Af///xn///+0////8P////z///////////////z////w////tP///xj///8B////Av///wT///8AMv///+3/////////+f///zL///8AA////wAB////AAz///8i////H////x////8f////H////x////8e////AAAB////AAAAAAAAAAAAAf///wH///8H////3P////////+9////AAL///8AAAAAAABN+/v7hf7+/k/+/v4I////6/38/P/////+/Pz8//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8//39/f/////+/Pz8/////5D9/f0AXPz8/IT+/v5A//v/AAAAAAAAAAAB////E/7+/gAAABr19fV0/v7+oP/9///////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/f////+f/f39dfz8/Bf+8/4AAAAU8vLyAf///wAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAADT//5IAAAAAAAAAAAAAAAAAAAAAFLXrfwAASP//awAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAGsP/lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA////wL///+h//////////////9e////AAX///8AA////wB6////7f////D///+5////b////2////+5////8f///+v///+F////AAP///8ABf///wBe//////////////+i////Av///wP///8AAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAD////AJ/////9////2P///xv///8AAv///wAAAAB8/Pz8////////////////aPz8/G/8+vz//////fv7+/X8/Pz///////////78/Pz+/Pz8///////////0/Pv8//7+/vb9/f0Y9PT0l/v7+////////////////1/8/PwAAAAAAAAAAv///5b9/f3S/v7+kP7+/j/6+vq3/fz97v39/f////////////7+/v78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/+/v7//////////+79/f2v/Pz8Pvr6+pL+/f7T/v7+k/v7+wL///8AAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAABq//9IAAAAAAAAAAAAAAAAAAAAAIDlwP4uACL//4gAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAy////6/////P///+h////AAT///8AAf///wAb////0P////H///+0////Bf///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AAAH///8AN////z////8AAv///wL///8C////Av///wL///8B////AAAAAAAAAAAAAAAABP///wB2//////////r///86////AAP///8AAAAh9/f3/vz8/P/////X/fz85v7+/un8/PwG////2P39/f39/f0s+fn5j/79/fn9/f3+/f39//39/fL9/f1n/Pz8WP78/P////9m//z/Bf/////////Z/v7+4Pz7/P/////o/Pz8C/7+/gAAAAAAAAAp/v7++f39/f////////////////////+y/f39r/z8/P////////////39/f78/Pz+/Pz8//79/f//////////rf39/bj9/P3/////////////////////9/39/ST39/cAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAg///JgAAATgYAAAAAAAAAAAAAAB25cD/KwAI//+iAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAAc//////////r////IP///wH///8C////AAT///8AVP//////////////Vv///wAI////CP///wBX//////////////9b////AAT///8AAv///wH///8f////7////+7///9x////Af///wP///8ANP//////////////RP///wAD////AAAAAAAAAAAAAAAAAAAAAAT///8Aaf/////////+////Qv///wAD////AAAAUvv7+///////////Lv75+UT7+/uE/v39AD3+/v7/////N/7+/gCD/f39//////7+/f02+vr6AJf9+/vI/fz8AAT///+c/f39Hv///1P7+/v//////////y35+fkAAAAAAAAAAMz9/f2p/f39s/39/f//////////1f39/QA9/v7+q/79/fX9/f3+/f39/v39/fX9/f2q/f39O/7+/gDc/Pz8//////////+u/f39rvz8/Mf9/P0AAAAAAACp//8AAAAAAIL/2wAAMP39MwAA2P+GAAAAAAD//6kAAJ3//w0ABc3/9TMAAAAAAAAAAAAAE7fogAAAGP//lAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAADY///////////////9MAAAAK3/////////+P///yf///8B////Av///wAE////AFT//////////////1f///8ACP///wj///8AV///////////////XP///wAE////AAL///8B////H////+/////u////cf///wH///8D////AE3////+/////v///27///8ABP///wAAAAAAAAAAAAAAAAAAAAAE////AGr/////////+v///0D///8AA////wAAADr6+v7//////////6D9/f0AAAA0/v7+/P7+/un8/PyV/f393Pz8/P79/f3+/f39p/39/ZL9/f3/////qf39/QAAAAP///+2/f39//////r9/f0b9fX1AAAAAAAAAADj/fz8/////1n8/PyW/f39//////////+K+/v7Ef///1L7+/vs/f39///////////p/v39S/v7+w////+K/f39//////////+M/f39Yfz8/P/////a/fz8AAAAAAAAqf//AAAAAACC/9sAADD9/TMAANj/hgAAAAAA//+pAACd//8NAD3/29eSAAAAAAAAAAAAAAAAAAAAAFv//2wAAABV//9VAAAVrPT/////////////9KwUAABV//9VAAAAAAAAAAAAAAAAAAAAAAAA2P///////////////TAAAABD////7P////z///+j////AAT///8AAf///wAb////0/////D///+z////BP///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AA////wAz////8f////z///97////Af///wT///8AAAAAAAAAAAAAAAAAAAAABP///wCC/////P////H///8y////AAP///8AAAAE////y/z8/P//////////0f39/Zf9/f2s/Pz89vz8/P/9/f3////////////////+/Pz8/vz8/P////////////7+/v/////M/fz8h/39/Yf9/f3U/f39//////////+n/f39AAAAAAAAAABa/v7+7v39/df+/v7c/f39mf39/f/+/v7+/fz8//////n8/Pz/////4f38/fz8+/z4/Pz84/39/f/////3/Pz8///////9/f3//v39i/79/eT9/P3W/v7+7v39/VD///8AAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAhP//JgAM8db5XgAAAAAAAAAAAAAAAAAAAAfU//0fAAAAVf//VQAArP//////////////////qgAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAD////AKH//////////////17///8ABf///wAD////AIX////r////8v///73///9m////Z////7v////w////6////4X///8AA////wAF////AF7//////////////6L///8C////A////wL///8AG////+P////+////o////wAD////AAAAAAAAAAAAAAAAAAAAAAP///8Aq/////3////V////Ff///wAB////AAAAACT39/fZ/f39/////////////////////////////////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz////////////////////////////////P/fz9FfLy8gAAAAAAAAAF////u/z8/N7+/v5x/v7+SP7+/u/9/f3//v7+/////////////////////4z9/f25/fz9q/39/Zr9/f3///////////////////////7+/uX9/f1H/v7+df7+/uL+/f22/f39BP///wAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAGv//0kAADaVXwIAAAAAAAAAAAAAAAAAAAen//+jAAAAAFX//1UAAPT/4qqqqqqqqqqqqqri//MAAFX//1UAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAA////wH///8y////+f/////////t////Mv///wAE////Av///wH///8Y////tP////P////////////////////9////8P///7T///8Y////Af///wL///8E////ADL////t//////////n///8y////AAP///8AAf///wC5/////////+L///8N////Af///wH///8AAAAAAAAAAAAAAAAAAAH///8B////DP///+H/////////r////wAC////AAAAAAAAHf7+/of+/v7d/f399/39/e39/f2v/fz95P38/P/+/v7+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz9/f39vvz8/Nf9/f39/fz8/////+L+/f2H/f39Ef///wAAAAAAAAAAAAjf39+R/v39/////+n8/Pz3/Pz8/////+f8/PyM/v3+u/z8/P////////////39/f/+/v7//////////8P8/PyW/fv97/z8/P/////1/Pz86f39/f////+O/f39CN/f3wAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAA0//+UAAAAAAAAAAAAAAAAAAAAAAAAGFvU///kGQAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAAAAAAAAAAAAY/39MAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABj///94////zP////L////x////0P///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAAT///8Agv////3/////////Uv///wAE////AAAAAAAAAAAAAAAAAAAE////AEz////+////9v///23///8ABP///wAAAAAW/v7+rP39/eL+/v6g//3/Fv7+/h7///8L/v7+O/7+/vb9/f3///////////78/Pz+/Pz8/vz8/P78/Pz//////////678/PwAJf7+/iv+/v4j/v7+o/39/dj9/f2L/f39A////wAAAAAAAAAAAJ39/f3//////////6r9/f0W8/Pzu/38/Zr9/f1W/v7+wP39/ar9/f2o+/v9w/39/WT8/Pyk/f39qvz8/B/+/v62/f39//////////+X/f39AAAAAAAAAKn//wAAAACc/v////////////////6cAAAAAP//qQAAAeP/4wQAAAAAAAAAAAAAAELF+P/////////kMAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAAAAAAAAAAY/3//TAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8Af//////////6////yv///0f///8AAAH///8AABX///86////Ov///xT///8AAAH///8AAEf////K////+v////////9/////AAT///8AAAAC////ABn////m/////f///8r///8AA////wH///8AAAAAAAAAAAAAAAAB////A////wj////R/////f///+H///8U////AAH///8AAAAB////tPz8/P/////x/Pz8/////0z++/sAE/7+/uL9/f3//////fz8/O78/Pz+/f39//39/f78/P3+/fz89v38/f//////////e/z8/AAAe/z8/P/////8/fz9/////3z8/PwAAAAAAAAAAAAT8fHx9f39/f////+m/fv9AP////+k/f39AADD/f39vv39/QAAtf38/fv8+/wApf39/f/////x/f39Dv7+/gAAAAAAAACp//8AAAAA8f//////////////////8QAAAAD//6kAAACS//9kAAAAAAAAAAAAAEL7//////////2jGAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAABISEBgAAY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wL///+K///////////////p////sP///zr///8C////AAAAAAAAAAAC////Ov///7D////p//////////////+K////Av///wP///8B////AAAAAAP///8Ah///////////////g////wAF////Af///wAAAAAAAAAAAAAB////Bf///wCD//////////////+I////AAP///8AAAAAF/Pz8/r8/Pz/////Vf/8/xH///8H/v7+M////9f+/f3//////////4H9/f25/fz8/////////////v7+/////5T9/f3G/Pz8//////////+B/v3+A/+q/yL39/ck/v7+f/z8/P/////S/Pz8AAAAAAAAAAAAAC/+/v5p/v7++f38/Tz6+vrH/f39Mv7+/gAAvP39/bj9/P0AAEL+/v7B/f39Pvr6+vr9/f1t/v7+Lv75/gAAAAAAAAAAqf//AAAAAFCpqqqqqqqqqqqqqqqqqVAAAAAA//+pAAAAHvf/5Q0AAAAAAAAAAADG//64qqqpk20fAAAAAAAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAEb//7EGY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yL///8i////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAAAAC////Av///xX////k/////v////////9h////AAL///8D////AAAAAAAAAAAD////Av///wB4////+v////3////a////E////wH///8B////AAAAAA3+/v7t/Pz8/////8/9/Px1/Pz8ov39/fr9/f3//////////6X7+/sA2/z8/P/////D/fz92/z8/P////+X/f39G/X19eb9/f3//////////9D9/Pxt/v7+Wfz8/Nr8/Pz/////wP39/QAAAAAAAAAAAAAAALL9/f23/f39SPv7/gAAAGr8/Pxm////AAAG////Sf7+/sP8/Pyh/f39AAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACL//+xAgAAAAAAAAAA9/+6AAAAAAAAAAAAAAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAX5v//zv3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8AF////4T////K////+f//////////////+v///+j////1////9f///+j////6///////////////5////yv///4T///8X////AAP///8AAAAAAAAAAAP///8AQP////z////9/////v///33///8AAAH///8E////BP///wT///8E////BP///wT///8AAACH///////////////6////PP///wAC////AAAAAAAAffz8/P//////////////////////////+P7+/n/+/PwAIP////z9/f3/////WP7+/pn9/f3/////1vz8/AAb9fX1tP39/f///////////////////////////////03+/v4AAAAAAAAAAAAAAABh/Pz8/////zb6+vpy/Pz8nP39/RL+/v4AABLw8PCb/v7+bfz8/D7+/v7/////T/7+/gAAAAAAAAAAAACQ//8oAAAAAAAAAAAAAAAAAAAAAAAAAAAAACn//48AAAAAD9n//5ECAAAAAAAAAN7/7hwAAAAAAAAAAAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAAACfm/////WMAAAAAAACc/v/////////////ZFwAAAAAAAAAAA////wAAHv///3z////C////9/////////////////////////////////////f////C////fP///x7///8AAAP///8AAAAAAAAAAAAAA////wBc////9f//////////////tf///z3///8AAAAAAAAAA////z3///+7//////////z////v////UP///wAD////AAAAAAAAAAB//Pz86P7+/v/+/v7z/f39rv7+/oz9/f19/v7+B/7+/mr8/Pz/////+v39/Qz///9X/Pz8//////z9/f0g9/f3Lv7+/of+/v6E/f39zP////79/f3/////4f39/WH8/PwAAAAAAAAAAAAAAAAAGfT09M79/f3////////////////e/Pz8jv39/Y39/f3d/Pz8////////////////wf79/hLw8P4AAAAAAAAAAAAAUf//6a2qqqqqqqqqqqqqqqqqqqqqqqqqqq3q//9OAAAAAAAn7///sQ0AAAAAAAB3//+iAAAAAAAAAAAAAAAAAABJ//9iAAD//6kAAAAAAAAAAAAAqf//AABi//9JAAAAAAAAJ+X//WMAAAAAAAAA8f///////////////0YAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAAAAAAAAD////AD/////W///////////////+////y////4f///9d////Vv///1b///9r////k////9H////////////////////T////Nf///wAE////AAAAAAAAAAAAAA////8r/v7+Gf7+/if+/v7w////wP39/Rn+/v7b/fz9/////6z9/f0AD////+38/Pz/////n/39/S35+fn5/f39vP39/QP///8p/v7+Mvn5+Qr///8AAAAAAAAAAAAAAAAAAAAAWf7+/vH9/f3////////////////////////////////s/f39V/z8/AAAAAAAAAAAAAAAAACz//////////////////////////////////+xAAAAAAAAAEDv///lZQQAAAAABdX/7QAAAAAAAAAAAAAAAAAAGf7/3mJV///GVVVVVVVVVVVVVcb//1Vi3//+GAAAAAAAAAAjnlIAAAAAAAAAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAB////A////wAAAAAAAAAAAAAD////Af///wAAAAAAAAAAAAAAAAAAAAP///8AEP///5f////3//////////////////////////////////////////////////////////T///+b////Hf///wAE////AAAAAAAAAAAAAAAAAABs/Pz8/////7n9/PzF/Pz8//////r9/f0o////AABp/vz8//////////+v/Pz86f39/f////8S/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAv+fn5gv7+/oH9/f2A/f39gP/9/YP9/f2D/v7+KP///wAAAAAAAAAAAAAAAAAABXzU/P///////////////////////////NN6BAAAAAAAAAAAJ9n////jlUkoDA/V/+0AAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wP///8D////BP///wT///8D////A////wP///8B////AAAAAAAAAAAAAAAAAAAAAAAAA////wAAK////4X////M////7f/////////////////////////p////wv///4D///8n////AAAD////AAAAAAAAAAAAAAAAAAAALPn5+fn9/f3///////////////9c/Pz8AAAAAJn7+/v///////////////+u/f39Av///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPivf///////////+iAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAAACb///9I////Vf///1P///8/////H////wAAAAL///8B////AAAAAAAAAAAAAAAAAAAAAAA5+vr6of7+/p7+/v47+vr6AAAAAAAAXP7+/p/+/v55/Pz8Cf7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAekeL////////ZGAAAAAAAAAAAAAAAAAAAAAAAGElVZIZYVVVVVVVVVVVVVViGZFVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////BP///wAAAAAAAAAB////BP///wL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnqJuDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////Av///wP///8E////BP///wP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///zz///99/v7+f/7+/kH+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABNWyDnp6CazMBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1/p6qqqqqnfy0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////G/7+/q79/f3////////////////9/v7+tv39/SP+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACNKSiIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB+T5P//////////45IeAAAAAAAAAAAAAAAAAAAAAAAAAGn6///////////5ZwAAAAAAAAAAAAAAAAAAAAAAAjZNIQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACj///9C/v7+Qf7+/kH+/v5C/v7+J/j4+AAAAAAAAAAAAAAAACf4+PhC/v7+Qfv7+0H7+/tC/v7+KPj4+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAx+fn5f/7+/pP9/f5n/Pz8Ev7+/gAAAAAAAAAAAAAAAAAAAAAAAAAC////T/7+/uX9/f3///////////7+/v7+/v7+///////////q/f39Wf7+/gH///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAUdP/////0lAAAAAAAAAAAAAAAAAAAAAAAAAAEI34////////////////94sPAAAAAAAAAAAAAAAAAAAAAC36//////////////ksAAAAAAAAAAAAAAAAAAAAMNb///6wJAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEb+/v77/f39//////////////////////////8j/v7+AAAAAAAAAAAAACP39/f///////////////////////////v9/f1F+/v7AAAAAAAAAAAAAAAAAAAAAAAAAAB6/Pz8/v7+/v///////////////+L9/f01+vr6AAAAAAAAAAAAAAAAAAAAAAAH/v7+jv39/f///////////f7+/sv9/f1H/v7+Qv7+/sH9/f3+/v7+//////z+/v6X/f39Df7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAjP//////////igAAAAAAAAAAAAAAAAAAAAAAKNr////ik0goCwsnR5Pj////2ScAAAAAAAAAAAAAAAAAAAB///9iAwAAAAADZf//fgAAAAAAAAAAAAAAAAAAFOj///////iIDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACF/f39/////+/8/Pze/Pz83/z8/OD+/v7D/f39Ff7+/gAAAAAAAAAAAAAV8vLyw/39/eD+/v7e/f393vz8/PD8/Pz/////g/39/QAAAAAAAAAAAAAAAAAAAAAAAABS+/v7////////////////////////////////9fz8/RX+/v4AAAAAAAAAAAAAAAAAAAH///8w////yv39/f///////////P7+/o39/f0H/v7+AAAD////gv7+/v7+/v7//////v7+/tH9/f05/v7+Af///wAAAAAAAAAAAAAAAAAAAAAAbv//+6RiY6b8//9rAAAAAAAAAAAAAAAAAAAAQe///+NjAwAAAAAAAAAABGTk///vPwAAAAAAAAAAAAAAAAAAp///AwAAAAAAAAP//6YAAAAAAAAAAAAAAAAAAHX//6xfy////+ZeAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGv7+/hn+/v4AAAAAAAAAAAAAAAAAAAAAAAAAf/z8/P////+G/f39BP///wX///8F////AAAN/v7+Y/7+/n78/Px+/Pz8fvz8/H78/Px9/Pz8fvz8/GH+/v4L/v7+AAAF////Bf/MzAT///+H/f39/////378/PwAAAAAAAAAAAAAAAAAAAAAAAAB////2fv7/P/////p/Pz9yfz8/Kj9/f2M+/v9evz8/IX+/v4h/v7+AAAAAAAAAAAAAAAAAAL///9r/v7+9f39/f/////+/v7+4/39/U/+/v4AAAAAAAL///9G/v7+2/39/f7+/v7/////+f39/XX+/v4C////AAAAAAAAAAAAAAAAAAAAEvD/9j8AAAAAQfb/7xEAAAAAAAAAAAAAAAAAKO///68MAAAAAAAAAAAAAAAADbH//+8nAAAAAAAAADFVWIZkVcb//1VVVVVVVVVV///GVWSGWFUxAAAAAAAAAACi//8LAAJj6f///8c1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABW/Pz8zf39/vX9/P35/fz9yf39/Tv6+voAAAAAAAAAAAAAAAAAAAAAAH/8/Pz/////gf39/QAAAAAX/v7+1P39/f//////////////////////////////////////////0f39/RX+/v4AAAAAg/39/f////99/Pz8AAAAAAAAAAAAAAAAAAAAAAAAAH78/PxW/v7+Q/7+/kz7+/tk/v7+ff78/o39/f2V+/v9m/39/YD9/f1S+/v7Gf7+/gAAAAAAAAAAAf///xj///+s/v7+///////////9/v7+sP39/Rr+/v4AAAAAAAAAABX+/v6l/f39/f7+/v/////9/f39s/39/SD///8B////AAAAAAAAAAAAAAAAAGL//3UAAAAAAAB4//9gAAAAAAAAAAAAAAAAENr//5ECAAAAAAAAAAAAAAAAAAACkf//2Q8AAAAAADD9/////////////////////////////////TAAAAAAAAAAqf//AAAAAAuA+P///qIYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABM+/v7////////////////8f38/db9/f3H/f39HPX19QAAAAAAAAAAAAAAAAAAAACD+/v9/////4f9/f0AAAAAh/39/f/////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P////+B/f39AAAAAIj9/f3/////gP39/QAAAAAAAAAAAAAAAAAAAAAAIff392/8/P6o/f3+5P38/f/////+/Pz9+/z7/PL8+/zs+/v86/z7/Pr8+/z///////////r+/v5h/Pz8AAAAAAAAAv///0r+/v7h/f39///////////x/f39cf7+/gAAAAAB////Av///wL///8B////AAAAA////2b////t/f39//////7+/v7l/f39VP7+/gL///8AAAAAAAAAAAAAAACV//8cAAAAAAAAHv//kwAAAAAAAAAAAAAAAI3//68CAAAAAAAAAAAAAAAAAAAAAAKx//+KAAAAAAAw/f////////////////////////////////0wAAAAAAAAAKn//wAAAAAAACW0////9IAHAAAAAAAAAAAAAAAAAAAAADX6+vqh/v7+zP39/av+/v4s/v7+sfz8/P///////v7+m/7+/iz+/v4ABv///wj///8AAAAAAAAAAAAAAAAAAAAAdPz8/P////96/Pz8AAAAAK79/f3/////////////////////////////////////////////////////qP37/QAAAAB7/Pz8/////3L8/PwAAAAAAAAAAAAAAAAAAAAK////nfv7+/39/f3/////8/38/aH9/f2P/f39u/79/rb9/f2w/Pz9qP39/ZH9/f1g/Pz/7f38/f/////h/f3+Qv77/gAAAAAABf///4b9/f3////////////////9/v7+XPz8/AAAAAAE////Tv7+/pD9/f2R/f39U/7+/gL///8AAAAC////S/7+/v////////////////v+/v6Q/f39Cf7+/gAAAAAAAAAAAAAAov//BwAAAAAAAAj//6IAAAAAAAAAAAAAAB/4/+MMAAAAAAAAAASEhQQAAAAAAAAADeX/9x4AAAAAADFVxv//VViGZFVVVVVVVVVVZIZYVf//xlUxAAAAAAAAAACp//8AAAAAAAAAAETW////2kwAAAAAAAAAAAAAAAAAAFz8/Pz/////////////////////7/z8/Or9/Pz6/f39h/37/Sb+/v4O7OzsAAAAAAAAAAAAAAAAAAAAAAAAAA////9Y/v7+EvDw8AAAAACu/f39/v7+/qL9/f14//z8b/z8/H38/Px9/Pz8b/z8/Hj8/Pym/f39/////6f9/f0AAAAAEv7+/lj+/v4O/v7+AAAAAAAAAAAAAAAAAAAAALX8/P3p/v3++/39/eP+/v5I+/v+Zvz8///////////////////////8/Pv8ovv7/ar///9Z/vz+Cv///wAAAAAAAED////+/v7+//////3+/v7//////f7+/mP+/v4AAAAF////pf39/f////////////////3+/v6x/f39C/7+/gAAAv///1L+/v7//////v39/f3+/v7+/v7++P7+/lX///8AAAAAAAAAAAAAAIn//zIAAAAAAAA0//+IAAAAAAAAAAAAAACT//9iAAAAAAAAAABG//9JAAAAAAAAAABl//+RAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAABW/x////uyoAAAAAAAAAAAAAACD///////////7+/vv8/Pz8/f39+Pz8/P///////////vz8/Ob8/Pz/////8v7+/pX9/f0F////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAv/z8/J/9/f0AB/7+/iz++f4AACv5+fkK////AKf9/f24/f39AAAAAAAAAAAAAAAAAAAAAAAAAAA8+vr6t/7+/of9/f1A////Jvj4+Br+/v4k/v7+E/7+/rv8/P3///////z8/f78+/z/////2vv7/AT///8AAAAAAAAAAAAd/v7+1/39/d39/f12/v7+9f39/f7+/v6W/f39AAAC////dv7+/v///////////P7+/vz+/v7+/v7+/P7+/or9/f0AAAT///+E/v7+//////n9/f19/Pz80v39/dj9/f0p/v7+AAAAAAAAAAAAAABG//+qAAAAAAAArf//RAAAAAAAAAAAAAAB4//iAwAAAAAAAAAAF9nbGAAAAAAAAAAABOT/4gEAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAGZn9///6kQ4AAAAAAAAAAACN+/v77f39/WP8/Pw/+vr6Jv7+/hr+/v6Z+/v7//////L8/Pz/////////////////////i/39/QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMH8/PyD/fv9AHj8/Pz0/Pv8AADw/Pz8f/z8/ACM/f39u/38/AAAAAAAAAAAAAAAAAAAAAAAAAAm+Pj47v38/f///////////////+n8/Pyz/f39ff7+/k3+/v6k+/v94P7+/v///////////////6r8/PwAAABT+/v7FP///wAAAAAAAAj///8K////Av///+X9/f3+/v7+v/39/QAABtTU1Nf8/Pz/////5/39/Tz///81/v7+3/39/f7+/v7j/f39Cf7+/gAF////rf39/f/////t/f39CP///wX///8K////AAAAAAAAAAAAAAAAAtL//5MLAAAMlf//0AIAAAAAAAAAAAAANf//kQAAAAAAAAAAAAAAAAAAAAAAAAAAAACU//8yAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAOcv////mVAAAAAAAAAAB////Tvv7+xfz8/MAAAAL5+fn2v39/dD9/f0X/v7+Lv7+/oz9/f3V/f399P38/fT9/P0L/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAADC/Pz8jP39/QB3/Pz88/z8/AAA7/z8/H/8/PwAlv39/bv9/f0AAAAAAAAAAAAAAAAAAAAAAAAM////1v39/f/////++/v8//79/v//////////////////////////1/38/Zn+/f5x/v7+i/39/cT+/v5N/vv+ACX4+P66/v7+/////7T8/P0AAAAAAAAAAAH////C/f39/////+L9/f0H/v7+AAr////o/f39/v7+/rv9/f0C////Bv///6j9/f3/////8f39/Rb+/v4AB/7+/tL9/f3+/v7+z/39/QL///8AAAAAAAAAAAAAAAAAAAAz9f//8Li48f//9TIAAAAAAAAAAAAAAGr//0gAAAAAAAAAAAAAAAAAAAAAAAAAAAAASv//aQAAAAAAAKn//wAAAABQniEAACGeUAAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAACYuj///9oAAAAAAAAAAAAAAAAmv37/f////85/v7+AAAAB/7+/nb8/Pz//v7+D////wS/v78AAAAAAAAAAAAAAAAAAAAAAAAAAAAAv/39/br8/PwACP///yv5+fkAACn+/v4K////AML8/Py5/fz9AAAAAAAAAAAAAAAAAAAAAAAE////rP39/f/////++/v8//38/f/////7/Pv8///////////++/v8//z8/f//////////5P7+/lX8/PwAAFH7+/7v/f39///////9/f7/////Y/78/gAAAAAAAAAB////mv39/f/////6/f39I/7+/gAD////yP39/f/////0/f39c/7+/mr+/v7x/v7+/v7+/tb8/PwF////Af///xn+/v7x/v7+/P7+/qv9/f0AAAAAAAAAAAAAAAAAAAAAAD7q////////6D0AAAAAAAAAAAAAAACE//8kAAAAAAAAAAAAADExAAAAAAAAAAAAACf//4IAAAAAAACp//8AAAAA8/+dAACd//MAAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAPjfv/8g4AAAAAAAAAAAAAGvX1/v39/f3S/Pz8AAAAAAAAS/v7+x/+/v7X/f39a/r6/AAAAAAAAAAAAAAAAAAAAAAAAAAAAIr9+/v/////y/z8/JH9/f1+/Pz8jP39/Yz9/f1//Pr8kP39/cz9/f3/////g/39/QAAAAAAAAAAAAAAAAAAAAAAUfv7+////////f39/vz8/f////9s/Pz8JP7+/k/+/v7H/f39//7+/v78+/z+/Pv8//38/f///v+W/fv9yPz8/Z/9+/3///7///////77+/z++/v8/////838/P0AAAAAAAAAAf///27+/v7//////f7+/kj+/v4AAf///1P+/v78/v7+//////////////////////j+/v5l/v7+AAL///85/v7+//////v+/v6B/f39AAAAAAAAAAAAAAAAAAAAAAAAEHzL8/PLew8AAAAAAAAAAAAAAAAAnv//DAAAAAAAAAAAADD9/TAAAAAAAAAAAAAM//+cAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAB7//9DAAAAAAAAAAAAAGP8/Pz/////jf39/QAAAAH///8AAACy/Pz8//////z9/f4h9/f3AAAAAAAAAAAAAAAAAAAAAAAAABD///8c/v7+2f39/f//////////////////////////////////////////1f39/Rr+/v4P////AAAAAAAAAAAAAAAAAAAAAAT///+p/f3+//////////+e/f39AAAA3v38/f/////++/v8/vv7/P////+8/Pz9pvv7+//////////////+//77+/z+/Pv8/////9n8/P0t/v7+AAAAAAAAAABF/v7+//////3+/v5x/v7+AAAC////cf7+/u39/f37/v7++/7+/vD9/f19/Pz8AAAD////X/7+/v/////5/v7+WP7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ3//w0AAAAAAAAAAABV//9VAAAAAAAAAAAADv//mwAAAAAAAKn//wAAAAD//6kAAKn//wAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAe///RAAAAAAAAAAAAACX/f39/////3P8/PwAAf///wAAJfj4+KT+/v6K/v3+/////6v9/f3t/f39w/38/QAAAAAAAAAAAAAAAAAAAAA0/v7+d/z8/Lj9/f3x/f39vv39/RH/8PB3/v7+p/39/az9/f2s/Pz8rPz8/Kz9/f2o/f39d/z8/BH////D/f397/39/bf9/f11/v7+M////wAAAAAAAAAAbvz8/Lv+/v67/Pr8uvz8/bz9/f21/f39Ef///4T9/f23/f39BP///wAAj/37/f///////v3+/vz7/P78/P3//v3+i/39/f/+/v////////z7/P77+/z//fz9/////8D9/f0V8vLyAAAAAAAAAAAAIf7+/vr9/f3+/v7+nP39/QAAAAH///8d/v7+VP7+/lb+/v4h/v7+AAAABP///4r9/f3/////+P39/TH+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACE//8mAAAAAAAAAAAAVf//VQAAAAAAAAAAACj//4EAAAAAAACp//8AAAAA//+pAACp//8AAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAPjfv/8g0AAAAAAAAAAAAAq/39/f////+H/f39AAAAGf7+/uX9/f3+/f39/////7n9/P0AO/r6+v////9n/Pz8AAAAAAAAAAAAAAAAAAj///+z/f39////////////////9/39/XT8/P6E/f39pv7+/nT8/Pxw/v7+cP78/nH8/Pxx/Pz8dfz8/Kf+/v5+/v7+d/z8/Pz9/f3///////////////+v/f39Bv///wAAAAAAC+fn58b8+/zj/v7+4vz7/OL8+/zj/v7+uvz8/QAAAAAABv///8H9/P3c/v7+9Pz7/P//////////2Pv7/B/+/v6D/f394P39/f///////////////6X9/f0F////AAAAAAAAAAAAAAf+/v7g/f39/v7+/sT9/f0AAAAAAAAAAAAAAAX///+z/f39//7+/un9/f0S/v7+AAAAAAAAAAAAAAAAAAAAACNKVVVVVVVVVVVJIQAAAAAAAAAAAAAAa///SQAAAAAAAAAAAFX//1UAAAAAAAAAAABK//9oAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAJj6P///2YAAAAAAAAAAAAAAJ39/f3/////xP38/Bz+/v46/v7+SP7+/tj9/f24/f39BP+//0n+/v4H/v7+AABg/Pz8/vz8/Bj///8AAAAAAAAAAAAAAAAt+fn5/////////////f39/v39/VP7+/uc/f39/////////////////////////////////////////////////////439/f1b/Pz8///////9/f3//////////yj///8AAAAAAAAAAAAAAABB/v7+w/39/er9/f3F/f39cPz8/Jz7+/28/f39nf39/Yv+/v6L/f39qf39/VT7+/sAAAz///9g/Pz8xP39/Yz9/f0AAAAAAAAAAAAAAAAC////vf39/f/////m/f39C/7+/gAAAAAAAAAAAAAI////1/39/f3+/v7K/f39AAAAAAAAAAAAAAAAAAAAUdP////////////////RTwAAAAAAAAAAADT//5MAAAAAAAAAAABV//9VAAAAAAAAAAAAlv//MAAAAAAAAKn//wAAAAD//6kAAKn//wAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAADnL////5lQAAAAAAAAAAAAAAABy/Pz8//////38/Pz1/Pz8////////////////1P39/Y79/f0h/vf+LP7+/k/+/v5M+/v7JP7+/rX9/f2y/f39AAAAAAAAAAAAAAAALvn5+f////////7///39/f7+/f1L/v7+6v38/P/////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/////d/Pz8UP///////////fz9///////9/P0o////AAAAAAAU////gf7+/on9/f2H/f39iP///4D9/f0C////k/39/eH+/v6a+/v9o/v7/bn8/Py5/Pz9tv39/c38/P3Z/fz92/7+/r79/f03/v7+EP///wAAAAAAAAAAAAAAAAAAAAAAAf///5P9/f3/////+/39/Sj///8AAAAAAAAAAAAB////Hf7+/vX9/f38/v7+pP39/QAAAAAAAAAAAAAAAAAAjP////////////////////+KAAAAAAAAAAAB4//jBAAAAAAAAAAAVf//VQAAAAAAAAAABOT/4QEAAAAAAACp//8AAAAA//+pAACp//8AAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAGZn9///6kQ4AAAAAAAAAAAAAAABo/Pz85f79/f///////////////////////v7+/vz8/P////////////7+/v/////////////////////r/Pz8/////1T7+/sAAAAAAAAAAAAAACH+/v78/Pz8//////78/Pz/////W/z8/MT8/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////tP38/GX8/Pz//////vz8/P/////5/Pz8HP7+/gAAAAAAcvz6/P/////////////////////E/fz9Bf///yX+/v41/v7+jf39/cn+/v7b/f39evz8/Ij9/f2u/v7+o/v7/aD9/f2a+/v97fv7/Or9/f22/f39dvz8/Aj///8AAAAAAAAAAAAAAAAAAv///wP///9d/v7+//////3+/v5I/v7+Av///wL///8C////Av///wL///8C////Av///wL///8C////BP///zb+/v7/////+v7+/nH+/v4C////Av///wH///8AAAAAAAAAAAAAbf//+6RiVVVVVVVVVVVipfz//2sAAAAAAAAAAJL//2QAAAAAAAAAAEn//0kAAAAAAAAAAGf//5AAAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAFb/H///+7KgAAAAAAAAAAAAAAAAL///+T/f39///////////3/Pz84vz8/Nz8/Pzu/Pz8////////////////////////////////+fz8/OH8/Pzk/Pz8/Pz8/P//////////fvz8/AL///8AAAAAAAAACf7+/j7+/v4d/v7+7/z8/P/////+/Pz8/////2r+/Pyo/fv7//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/////5X9/f15/Pz8//////78/Pz/////7Pz8/Br+/v4/+vr6Cf7+/gAAAAz///8U////FPLy8hT///8U////Af///wAATf77/u39/f6k/v7+Sfv7+6f9+/3/////////////////////+vz7/P////////////////////+N/f39AAAAAAAAAAAAAAAAFf7+/k7+/v5R/v7+gP/////////+/v7+n/39/VH+/v5R/v7+Uf7+/lH+/v5S/v7+Uv7+/lH+/v5R/v7+Uf7+/lP+/v6S/f39//////v+/v6N/f39Uf7+/k3+/v4a/v7+AAAAAAAAAAAAEvD/9UAAAAAAAAAAAAAAAABB9v/vEQAAAAAAAAAe9//lDQAAAAAAAAAEhIQEAAAAAAAAAA7m//YdAAAAAAAAAKn//wAAAAD9/6cAAKf//QAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAABE1v///9pLAAAAAAAAAAAAAAAAAAAM6enpnf39/Yf+/v5J/v7+Df7+/gAABL+/vzL++f6D/v7+uv39/cP9/f2g/f39UPv7+xDv/+8AAA3+/v5L+/v7iP///5D9+/0G////AAAAAAAAAHX8/Pz/////bfz8/NX9/f3///////7+/v////+B/f39if39/f/////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P////91/Pz8mP37+/////////7+/////9H9/f1u/v7+/////3D+/P4AAAAAAAAAAAAAAv///wL///8p/vj+If7+/rL9/P3///////38/f/+/v////////////////////7//vz7/P78+/z//v7++/38/Sb+/v4AAAAAAAAAAAAABP///8j9/f3////////////////////////////////////////////////////////////////////////////////////////////////////////////////+/v7+0v39/Qv+/v4AAAAAAAAAAGL//3UAAAAAAAAAAAAAAAAAAHj//2AAAAAAAAAAAIv//7YDAAAAAAAAAAAAAAAAAAAAAAKy//+IAAAAAAAAAACp//8AAAAAnPNQAABQ85wAAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAACa1////9IAHAAAAAAAAAAAAAAAAAAAABv///wAAAFn8/Py1/f390f39/aj+/v5D+/v7AAAAADT6+vqc/f390v7+/sH+/v5p/Pz8AAAAA////wAAAAAAAACN+/v7/////3H8/Pyb+/v7////////////////oP39/W/8/Pz/////////////////////////////////////////////////////Xfz8/Lv9/P3///////////////+W/f39dPz8/P////+H/f39AAAAAAAAAAAZ/v7+wf38/dr9/f3o/Pz97vz7/P/9/f3//////vz7/P//////////cfz8/H/8/PzR/f39///////////+/Pv8/vz7/P////+u/Pz9AAAAAAAAAAAAAAX////R/f39+f7+/vn+/v75/v7++f7+/vr+/v75/v7++f7+/vn+/v75/v7++/7+/v//////////+/7+/vn+/v75/v7++f7+/vn+/v76/v7++f7+/vn+/v75/v7++f39/dv9/f0M////AAAAAAAAAACV//8cAAAAAAAAAAAAAAAAAAAe//+UAAAAAAAAAAAP2f//kQIAAAAAAAAAAAAAAAAAAAKT///YDgAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAACp//8AAAAADID4///+ohgAAAAAAAAAAAAAAAAAAAAAAA3+/v6Y/f39xf7+/vb8/Pz/////2fz8/Lf9/f3m/f39/////+j9/P2c/f39k/39/dr9/P3/////8f38/Ln9/f3T/f39//////r9/f29/f39jv39/Qz///8AAAAAAAAAh/39/f////9o/v7+ABv+/v4c/v7+IP///yD///89+vr6vf7+/rz9/f28/Pz8vP38/Lz9/f28/Pz8vPz8/Lz8/Py9/fz8vP7+/i3+/v4k/v7+H/7+/hz+/v4b/v7+AG38/Pz/////gv39/QAAAAAAAAAAZfz8/P////////////////////////7//vz7/P//////////ZPz8/AAAADb6+vrq/Pz9//7+/v78+/z//f3+//79/oP9/f6J+/v9C/7+/gAAAAAAAAAAHP7+/lv+/v5d/v7+XP7+/l3+/v5f/v7+XP7+/lz+/v5c/v7+XP7+/o79/f3//////f7+/pj9/f1c/v7+XP7+/lz+/v5d/v7+X/7+/l3+/v5c/v7+XP7+/ln+/v4i////AAAAAAAAAAAAqP//AQAAAAAAAAAAAAAAAAAAAv//qAAAAAAAAAAAACfv//+xDQAAAAAAAAAAAAAAAA6z///uJgAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAov//CwACY+n////HNQAAAAAAAAAAAAAAAAAAAAAAAAAAFvPz83D8/Px2/v7+M////wAAAf///0z7+/u0/v7+8P39/fX9/f3D/f39XPz8/Aj///8AADL+/v55/v7+d/7+/h3+/v4AAAAAAAAAAIr9/f3/////p/39/VX///9N/vv+Tv7+/jf6+voAAAAAAAAAAAAAAAAAAD36+vpP/v7+Tfv7+1b8/Pyq/f39/////4T+/f0AAAAAAAAAAKv9/P3//////vz7/P///v//////////////////////avz8/AAAAAAAevz8/P/////+/Pv8/vz7/P/9/P3//////////4D9+/0AAAAAAAAAAAAAAAAAAAAAAAH///9C/v7+//////v+/v5S/v7+AAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAQO///+VlBAAAAAAAAAAABGfm///uPwAAAAAAAAAAAACn//8DAAAAAAAAAAAAAAAAAAAD//+mAAAAAAAAAAAAAHT//61iy////+ZeAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8H/v7+AAAAAAAAAAAAAAAAAAAAAACB/f39////////////////////////////////PPr6+gAAAAAAAAAAAAAAAFD7+/v///////////////////////////////98/Pz8AAAAAAAAAAn+/v7m/Pv8///////////+/Pv85P38/cH9/f2W/v7+T/7+/gAAAAAAAA/////s/fz9//////78+/z///////////v+/v6J/f39AAAAAAAAAAAAAAAAAAAAAAAB////T/7+/v/////7/v7+Xv7+/gAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAAAAAAn2f///+OVSSgMDChKluT////YJgAAAAAAAAAAAAAAf///ZQMAAAAAAAAAAAAAAAADZv//fgAAAAAAAAAAAAAU5///////+IgNAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHP7+/rH9/f3N/f39y/39/cz8/PzN/f39tv39/Rv19fUAAAAAAAAAAAAAAAAm/v7+vf7+/s39/f3M/f39zPz8/M39/f2w/f39G/7+/gAAAAAAAAA++vr6///////////c/fz9K/7+/gr///8AAAAAAAAAAAAAf/r6+v//////////6v39/Y/9/f0q+Pj4AAAAAAAAAAAAAAAAAAAAAAAAAf///1D/////////+/7+/l/+/v4AAAAAAAAAAAAAAAAAAAAAAAAAgv/YAAAAAAAAAAAAAAAAAAAAANj/ggAAAAAAAAAAAAAAAA+K9/////////////////aIDgAAAAAAAAAAAAAAACz5////////////////////////+SsAAAAAAAAAAAAAAC/W///+sCQAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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zv39/f////9F+/v7AAAAAAAAAAAAAAAAAAAAAEn7+/v/////xf39/ST39/4AAAAAAAAAAAAACP///wAAAAAAAAAAAAAAAAAAAAAB////BtTU1AAAAAAAAAAAAAAAAAAAAAAAI37X////0AoAAAAAAAAAAAAAAAAAAAAAAAAAAAAQjfj////////////////3iw8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMnP////////////////////////////6aCwAAAAAAAAAAAAAB////OP7+/ub9/f3///////////7+/v7+/v7+/v7+/v/////+/v7+w/39/RP+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAv///3j////////////////////+/v7+/v7+/v///////////P7+/of9/f0B////AAAAAAAAAAAAAAAAAAAAAAAx/v7+7f39/f////9y/Pz8AAAAAAAAAAAT/v7+Fv7+/gAAAAAAAAAAefz8/P/////n/f39Kf7+/gAAAAAAAAAAAIH7+/ue/f39U/v7+wjf398AAv///wAAAAAAAAAAAAAADv7+/r78/Pxq/v7+Kf7+/gAAAAAAAAAAAAAAAAASl/3///////9CAAAAAAAAAAAAAAAAAAAAAAAAAAAo2v///+KTSCgLCydHk+P////ZJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAnP///////////////////////////////5oAAAAAAAAAAAAAHP7+/uv9/f3//////v7+/tH9/f1//v7+Z/7+/pD9/f3p/f39//////3+/v67/v7+A////wAAAAAAAAAAAAAAAAAAAAAAAf///1v+/v7///////////3+/v6y/f39bv7+/mv+/v6r/f39/v7+/v/////8/v7+bf7+/gAAAAAAAAAAAAAAAAAAAAAR////4v39/f/////e/Pz8BP///wAAAAAAAAAAYP///2r8/PwAAAAAAAAAAAf+/v7k/Pz8/////9v9/f0N6+vrAAAAAAAAAACD+/v7///////////u/f39nv39/Rf+/v4AAAAAAAAAAAAAAAX////p/f39//////////+w/f39Tvv7+wH///8AAAAAAAAAAAA/6////++o+f/9HAAAAAAAAAAAAAAAAAAAAAAAAABB7///42MDAAAAAAAAAAAEZOT//+8/AAAAAAAAAAAAAAAAAAAAAAAAAAAAUKmqqqqqqqrF2j4AAAAAAAAAGf7/3WFVVVVVVVVVVVVVVVVVVVVVVVVh3v/+GAAAAAAAAAAAAv///579/f3//////f7+/pr9/f0G////AAAB////Hv///8z/////////+/7+/lz+/v4AAAAAAAAAAAAAAAAAAAAAAA7+/v7o/f39//////r9/f1Z/v7+AAAAAf///0z+/v71/f39//////H9/f0Z/v7+AAAAAAAAAAAAAAAAAAAAlP39/f//////////if37/QAAAAAAAAAAALP9/f27/f39AAAAAAAAAAAAk/39/f//////////iP39/QAAAAAAAAAAj/39/aX+/v5Z/Pz8cfz8/DT+/v4AAAAAlv39/ZP9+/0AAAAAAAAG////1/39/YT+/v6C/v7+kP79/iX4+PgAAAAAAAAAAABU+P//3VgIM///pwAAAAAAAAAAAAAAAAAAAAAAAAAo7///rwwAAAAFLkpKLgUAAAANsf//7ycAAAAAAAAAAAAAAAAAAAAAAAAAAPH////////////ZAAAAAAAAAEn//2EAAAAAAAAAAAAAAAAAAAAAAAAAAGL//0kAAAAAAAAAABP+/v7y/f39//7+/tL9/f0AAAAAAAH///8n/v7+9f39/f3+/v6//f39AAAAAAAAAAAAAAAAAAAAAAH///9Y/v7+//////7+/v6I/f39AAAAAAAC////dP7+/v/////7/v7+bf7+/gAAAAAAAAAAAAAAAAAAF/7+/vb8/Pz//////////2H8/PwAAAAAAAAq+Pj4HP7+/hb+/v71/f399v39/Rb+/v4Z/v7+JP7+/gAAAAAAAHL8/Pz//////////+/9/PwQ////AAAAAAAAAKj9/f1s/Pr8AAAAABv+/v5a/v7+s/7+/v//////////sf39/Vf8/PwX/v7+AAAACv///839/f0C////AAAAAAAAAAAAAAA8+v//kQkAAHj//0YAAAAAAAAAAAAAAAAAAAAAAAAQ2v//kQIAACeh7//////uoCYAAAKR///ZDwAAAAAAAAAAAAAAAAAAAAAAAACc/v//////////xQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAA+/v7+//////3+/v53/v7+AAAAAAAABP///7f+/v7/////6P39/Q7+/v4AAAAAAAAAAAAAAAAAAAAB////kP39/f/////7/f39J/7+/gAAAAAAABr+/v71/f39/f7+/qT9/f0AAAAAAAAAAAAAAAAAAFX//Pz//////v38/P////+O/f39AAAAAABw/Pz8yf39/Qv+/v5I/v7+//////////9C/v7+Cv///8T9/f1i/v7+AAAAAACh/fv9///////9/f3/////Sfv7+wAAAAAAE/7+/p/9/f3//////////3z8/PwJ/v7+AACL/f39////////////////////////////////g/79/QAAMP///8z9/f3/////3/39/T3++v4AAAAAAAAAAAAX5f//dAAAAACc//8RAAAAAAAAAAAAAAAAAAAAAAAAjf//rwIAAoP7///////////6gAEAArH//4oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f///6kAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAB////Sv7+/v/////9/v7+Xf7+/gAAAAAAAAT///+d/f39//////D9/f0X/v7+AAAAAAAAAAAAAAAAAAAAAf///539/f3/////9f39/RX+/v4AAAAAAAAL/v7+5/39/f3+/v6x/f39AAAAAAAAAAAAAAAAAAB0/Pz8//////78/Pz//v7+8f7+/jP6+voAAAB2/Pz8/////4n9/f0AA////+L9/PzT/Pz8Af///wCT+/v7/////178/PwAAAAz////9v39/f/+/v7+/Pz8/////2f8/PwAAAAAAFH7+/ud/v7+gv39/Y79/f2e/v7+IP///xL+/v5k/v7+1f39/fT9/f10/Pz8gv7+/oL+/v5y/vz+8/39/c/+/v5Z/v7+Dv7+/lr8/Pye/v7+if39/Yz+/v5//Pz8EvDw8AAAAAAAAAAAmv//lQAAAAAAo///BQAAAAAAAAAAAAAAAAAAAAAAH/j/4wwAAqf////ViGBgiNb///+kAQAN5f/3HgAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+//+pAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAADX+/v7//////v7+/on9/f0AAAAAAAAG////xv39/f7+/v7h/f39Cf7+/gAAAAAAAAAAAAAAAAAAAAH///+G/f39//////3+/v42/v7+AAAAAAAB////Jv7+/vn9/f39/v7+mv39/QAAAAAAAAAAAAAAAAAAXv7+/v/////+/Pz8/vz8/P/////x/f39bvz8/A////8APv7+/v3+/v69/f39Av///wDe/fz8x/z8/AAEv7+/wv39/f3+/f46/v7+AAP///9d/Pz87P39/f/////+/Pz8/v39/f////9T+/v7AAAAAAH////J/fz9of39/QBr/vz+1P7+/rD8/Pzp/Pz8///////////A/Pz8Sv77+/H9/f3y/f39Sv7+/r39/Pz//////////+T8/Pyj/f390/7+/mT+/P4Arv39/c/8/PwAAAAAAAAAIPr/2gcAAAAAAJH//yAAAAAAAAAAAAAAAAAAAAAAAJP//2IAAIL///BZAQAAAAABW/H//38AAGX//5EAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+af//qQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAL/v7+5f39/f/////n/f39Fv7+/gH///8AAAAD////R/7+/v39/f39/v7+rf39/QAAAAAAAAAAAAAAAAAAAAAARP////7+/v7+/v7+qv39/QL///8AAAAABf///5j9/f3/////+/7+/ln+/v4AAAAAAAAAAAAAAAAAABv+9f74/f39//////78/Pz+/Pz8///////////l/f39l/39/Sr4+PjB/f39/////8D9/P0y/v7+8vz8/OD8/Pwq/v7+w/39/f////+2/f39H/7+/oT9/f3V/f39///////////+/Pz8/vz8/P/////z/Pz8FP///wAAAAAG////9Pz8/P/////v/Pz8/////////////////////6n9/f1w/Pz8jv7+/m78/Pzo/Pv86fz8/Gz+/v6N/f39b/z8/Kr9/f3/////////////////////7/z8/P/////z/Pz8Bf///wAAAAAAAIf//10AAAAAAABi//9iAAAAAAAAAAAAAAAAAAAAAAHj/+IDACf7//AtAAAAAAAAAAAu8f/6JQAE5P/iAQAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQD//6kAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAf///33+/v7+/v7+/v7+/sj8/Pwr/v7+A////wP///8F////S/7+/uv9/f3/////+P7+/kH+/v4AAAAAAAAAAAAAAAAAAAAAAAT////Q/f39//////7+/v6M/f39EP///wP///8D////DP///3/+/v7//////v7+/t39/f0L/v7+AAAB////Af///wAAAAH///8AAAAAAAAAf/z6/P///////f39/vz8/P78/Pz//fz9///////////6/Pz86fz8/P/9/f3/////9f38/fz8/Pz5/f398fz8/P///////f394P38/PX8/Pz////////////9/f3+/Pz8/vz8/P/+/f7/////dPz8/AAAAAAAAf///037+/t7/v7+gv39/Xv+/P6N/f394/39/Xv+/PyQ/f39+f7+/v////+w/f39i/37/Yv9/f20/f39//////b+/v6N/f39evz8/OH9/f2I/f39fPz8/IH9/f16/v7+T/v7+wH///8AAAAAAADQ/+4EAAAAAAAAGPv/0AMAAAAAAAAAAAAAAAAAAAA1//+RAACh//9ZAAAdp+bmphwAAFz//58AAJT//zIAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAA//+pAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAK////yf7+/v7+/v7/////9v39/bf9/f2i/f39xv39/f//////////+v7+/pL9/f0AAAAAAAAAAAAAAAAAAAAAAAAAN/7+/vj9/f3//////////+H9/f2o/f39p/39/dv9/f3///////////j+/v5H/v7+AAAC////Jf7+/iX+/v4C////Av///x/+/v4p/v7+Af///wAAAAAAAACk/f39//////////////////////78/Pz+/Pz8///////////+/Pz8/vz8/P///////f39//39/f/////+/Pz8/vz8/P///////////vz8/P78/Pz/////////////////////mv39/QAAAAAAAAAl/v7+z/7+/tb9/f3P/v7+pP37/T76+vrI/f39/////8n9/f1L/v7+D////wAAE/7+/lb+/v7U/v39/////8P9/P07/v7+q/39/c/+/v7W/fz9z/7+/ib4+PgAAAAAAAAW/v+pAAAAAAAAAACo//9/AAAAAAAAAAAAAAAAAAAAav//SAAF7//VAQAd7f/////sHAAC1//tBABK//9pAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAP//qQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAABf+/v68/f39/P7+/v7+/v7///////////7+/v79/v7++f7+/pH9/f0AAAAAAAAAAAAAAAAAAAAAAAAAAAH///9I/v7+5P39/f3+/v7+/v7+///////////+/v7+/P7+/ur+/v5W/v7+AAAB////Mf7+/vX9/f3x/f39Wv7+/lT+/v7t/f399f39/Tv+/v4AAAAAAAAAAH/8/Pz/////5vz8/Nn9/P3////////////9/f3+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8//39/f//////////2f39/fT8/Pz9/v7+dv7+/gAAAAAAAAAAWf7+/v/////x/Pz8/////4/9/f2t/fz9/////5j+/f4AAAA9/v7+O/7+/gAAB/7+/qf9/f3/////pP39/ZX9/f3/////8f38/P////9Z/Pz8AAAAAAAAMv//dgAAAAAAAAAAH/P//oADAAAAAAAAHUQKAAAAAIT//yQAL///hgAAp///zs///6UAAIj//y0AJ///ggAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAD9/6cAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAf///2L+/v68/v7+5v39/e/9/f3e/f39qf39/UX+/v4AAAAAAAAAAv///wX///8M6enpBP///wL///8AAAAAAAAAAAAAABr+/v6F/f39z/39/ez9/f3t/f390v39/Y39/f0i9/f3AAAB////BP///1H7+/v///////////////////////////n+/v5j/Pz8Av///wH///8AAAAAAAAAN/7+/j/6+vrQ/Pz8xv39/cL8/Pz///////////78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8//////////+8/f390P39/cL9/PxH/v7+MP///wAAAAAAAAAAAIb9/f3f/Pz8D////9v9/f3E/f39iP39/aH9/f0AAAAAkP37/Yv9/f0AAf///wABAAAApP79/oT9/f3I/f391vz8/BDv7+/i/f39hP79/QAAAAAAAEb//2MAAAAAAAAAAABN/P//0mUiChZJqv3/0QYAAACe//8MAEn//2EAAOb/zwIC0P/lAABi//9IAAz//5wAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAAAnPNQAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAA////8W/v7+Cv///wAAAAAAAAAAB/7+/mn+/v7H/f394f39/cn9/f1u/v7+BP///wAAAAAAAAAAAAAAAAAV/v7+Ff7+/gL///8AAAAC////L/7+/lL+/v7L/Pz8//////7+/v78/v7+/P7+/v7+/v79/v7+0v39/VL+/v40/v7+Af///wAAAAAn/v7+Jf7+/gX///9P+/v7/////6z8/PwAX/7+/uf+/v7///////39/f/9/f3//f39//39/f78/Pz//f39/////+L9/f1Y/Pz8AMX8/Pz+/v7+Q/7+/gX///8m/v7+Jfj4+AAAAAAAAACt/fz9xvz8/ADD/Pz8/////8n9/P0AAAAAAMz9/PzG/f39AAAAAADP/Pz8/////7z8/PwAyvz8/Kr9/P0AAAAAAABM//9fAAAAAAAAAAAAAEzz//////////////9DAAAAnf//DQBI//9iAADm/9ACAtH/5QAAZP//RwAO//+bAAAAAAAAUPOcAAAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAH///8C////Av///wL///8C////Av///wL///8C////AAAAAAAACP///5r9/f3///////////79/f3/////+/7+/p/9/f0C////AAAAAAAAAAH///8C////Av///wL///8C////Av///wL///8C////AAAB////KP////n9/f3///////////3+/v7S/f39cv7+/m/+/v7L/f39/v7+/v//////////9v7+/jP///8AAAAAMPn5+e79/P3v/v7+///////////3/f39G/7+/gAb9fX1s/7+/v//////////+Pz8/Pn8/Pz//////////6z9/f0V/v7+AC/++fn+/f39///////////v/v7+6v39/Sr4+PgAAAAAAAAAz/z8/P39/f29/fz9+/z8/P////9r/Pz8AAAAACv++f72/Pz88/z8/Cb+/v4AAAAAbPz8/P/////5/fz9vfz8/P79/f3L/fz9AAAAAAAAMP//fAAAAAAAAAAAAAAAHqb6////////+f//MAAAAIT//yYAL///hwAApv//0ND//6QAAIn//y0AKP//gQAAAAAAAKf//QAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAB////BP///xf+/v49/v7+Tv7+/lH+/v5Q////UP///1D///9R/v7+Rf7+/gfa2toAAAAACP///5v9/f3//////v7+/vT9/f2+/f397v39/f/////4/v7+Uvv7+wAAAAAAAv///wX///8m/v7+Rf7+/lD///9R/v7+UP///1D///9R/v7+Rf7+/gf+/v4AAf///yj////0/f39//////7+/v7Q/Pz8EP///wAADv7+/sf9/f3///////////L9/f0z////AAAAAABr/v7+/////////////////////6f9/f0AAAB0/v7+pP37++b8/PzW/Pz8qv39/XL8/PwAAAC6/Pz8/////////////////////2H8/PwAAAAAAAAAAJD9/f2z/v7+wP39/bz9/f31/f39Hf7+/hP+/v5f/Pz8pP7+/tr9/f39/f39//7+/v/+/v77/Pz81v38/KD9/f1b/v7+Ef///x/29vb1/fz9u/7+/sD9/P2z/v7+j/39/QAAAAAAABL//6YAAAAAAAAAAAAAAAAAF2CPm5d0L6r//QoAAABr//9JAAXu/9YBABzs/////+wbAALY/+0EAEr//2gAAAAAAACp//8AAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAC////Iv///5z9/f3s/f39//////////////////////////////////////3+/v6L/f39AAAACP///5v9/f3//////v7+/ub9/f05/v7+Av///z3+/v73/f39+/7+/qL9/f0AAAAABP///0n+/v6+/f39+P39/f////////////////////////////////3+/v6L/v7+AAAC////W/7+/v/////7/v7+af7+/gAAAAP///9a/Pz8//////n+/v5r/v7+AAAAAAAAAH78/Pya/v7+0v38/f//////////jf39/Qz///8AFP///3L8/Pz//v7++f39/Vb+/v4P////AAf+/v6W/f39///////////M/Pz8mf7+/nn8/PwAAAAAAAAAAAn+/v6C/f39i/7+/or9/f2Z/v7+7Pz8/BP+/v4T/v7+Xvz8/KD////S/f39+fz8/P///v//////+/z8/Nb9/f2i/f39Xf7+/hLw8PAS/v7+6f38/Jj+/v6J/f39i/7+/oT9/f0K////AAAAAAAA0v/wBgAAAAAAAAAAAAAAAAAAAAAAAAnx/9QAAAAANP//kwAAoP//WwAAHKXl5aQbAABf//+eAACW//8wAAAAAAAAqf//AABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAB////O/7+/uf9/f3//////v7+/vv+/v76/v7++v7+/vr+/v76/v7++v7+/vr+/v74/v7+lf39/QAACP///5v9/f3//////v7+/ub9/f00/v7+AAAQ////7/39/fz+/v6t/f39AAAAA////3v+/v7///////////3+/v77/v7++v7+/vr+/v76/v7++v7+/vr+/v74/v7+lv39/QAAA////1L+/v7/////+/7+/mf+/v4AAAAD////Vv7+/v/////5/v7+Yv7+/gH///8AAAAAAAAAOP7+/lf+/v50/Pz86P39/f/////h/Pz81vz8/Pr8/Pz//////vz8/P/+/v7/////9vz8/M/9/f3Z/Pz8/////+H9/f1v/v7+Wv7+/iz++f4AAAAAAAAAAAAq/v7+//////////////////////L8/PwW/v7+AAAAACX+/v71/Pz88vz8/CX4+PgAAAAAFf7+/vH8/Pz/////////////////////Kvj4+AAAAAAAAID//1oAAAAAAAAAAAAAAAAAAAAAAABc//96AAAAAAHj/+MEACb6//EuAAAAAAAAAAAw8v/6JAAE5P/hAQAAAAAAAKn//wBi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAHv///+z8/Pz//////P7+/s39/f18/v7+X/7+/l3+/v5d/v7+Xf7+/l3+/v5e/v7+VP7+/gr///8ACeLi4pv9/f3//////v7+/uf9/f02/v7+AAAK////oP39/f/////5/v7+efz8/AAAAf///13+/v7///////////n+/v6u/f39bf7+/l3+/v5d/v7+Xf7+/l3+/v5e/v7+VP7+/gr///8AAf///yP+/v7r/f39//////7+/v7J/f39C/7+/gP///8D////DP///779/f3//////v7+/ur9/f0t/v7+AAAAAAAL/v7+n/79/f//////////wf39/af9/f32/f39//////////////////39/f78/Pz+/Pz8//39/f////////////////T9/f2q/f39zP39/f//////////i/39/Qb///8AAAAAAAAAUPv7+////////fz8/vz8/P/////x/Pz8Fv7+/gAAAAAAxvz8/MH9/f0AAAH///8AABX+/v7w/Pz8//////78/Pz//fz9/////0z+/v4AAAAAAAAk+v/eBwAAAAAAAAAAAAAAAAAAAAAL4f/8HwAAAAAAkv//ZAAAgP//8VwBAAAAAAJe8v//fAAAZ///kAAAAAAAAACp//9i/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAf///5/9/f3//////f7+/pn9/f0G////AAAAAAAAAAAAB/7+/p39/f3//////v7+/uf9/f02/v7+AAAK////m/39/f/////+/v7+3v39/Rf+/v4AAA/////p/f39//////j9/f1X/v7+AAAAAAAAAAAAAAH///8s/v7++f7+/vr+/v7+/v7+/f7+/sP+/v5d/v7+XP7+/r39/f3//////v7+/vr+/v7x/v7+OP7+/gAAAAAADP///2X+/v6l/f398f39/f///////v7++/39/dL9/f1M+/v7y/39/f////////////////////+5/fz8Sf7+/t/+/f77/f39///////////p/f39nP7+/l38/PwH/v7+AAAAAAAAAHv8/Pz//////vz8/P78/Pz/////8fz8/Bbz8/MAAAAAAIL9/f1//Pz8AAAAAf///wAW8/Pz8Pz8/P/////+/Pz8/vz8/P////90/Pz8AAAAAAAAAJX//5UAAAAAAAAAAAAAAAAAAAAAl///kgAAAAAAAB73/+UNAAGk////14lhYYnY////ogEADub/9h0AAAAAAAAAqf///f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAABP+/v7y/v7+/////9H9/f0AAAAAAAAAAAAAAv///2z+/v7//////v7+/uf9/f02/v7+AAAK////mv7+/v/////+/v7+5f39/Tb+/v4AAABY/v7+//////7+/v6H/f39AAAAAAAAAAAAAAAAAv///z7+/v5m////1f39/f///////////////////////////v7+/tv9/f1l/v7+Q/7+/gAAAAAAAAAAAB3+9v6n/f39//////////+p/fv9AL39/P37/f397/z8/PH8/Pz/////mv39/QDJ/Pz8//////////+Q/v7+E/7+/gAAAAAAAAAAAACn+/v7//////78/Pz+/Pz8//////H8/PwW/v7+AAAAAAAb/v7+HP7+/gj///8U////Av///wAAFv7+/vD9/Pz//////vz8/P78/Pz/////nv39/QAAAAAAAAAW6P//dAAAAAAAAAAAAAAAAAAAef//6BAAAAAAAAAAi///tgMAAX/6///////////5fAEAArL//4gAAAAAAAAAAKn////+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAA8//////////7+/v54////AAAAAAAAAAAAAAb////Q/f39/////+z9/f02/v7+AAAK////mf39/f/////+/v7+5v7+/jj+/v4AAAAAkP39/f/////8/f39KP///wAAAAAAAAAAAAAAAAAAAv///1L+/v7///////////r+/v76/v7+//////n+/v5k/v7+AAAAAAAAAAAAABb+/v4AANP9/f3/////sf39/Uz7+/v/////evz8/Nn8/PzQ/fz9jP37/f////88+vr60fz8/P////+5/f39AAAW/v7+AAAAAAAAAAAAz/z8/P/////+/Pz8/vz8/P/////x/Pz8Dv7+/gAAAAAATP7+/qv9/f3i/fz8+/z8/Oz9/f1//Pz8Af///wz////w/Pz8//////78/Pz+/Pz8/////8f8/PwAAAAAAAAAADv4//+WBwAAAAAAAAAAAAAJnP//9jsAAAAAAAAAAA/Z//+RAgAAJZ7t/////+2dJAAAApP//9gOAAAAAAAAAADF///////////+nAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAASv7+/v/////+/v7+Xf7+/gAAAAAAAAAAAAH///8m+Pj4+v39/f3+/v6m/f39AAH///8K////mf39/f/////+/v7+5/39/Tn+/v4AAAAAAJ39/f3/////9P39/Rb+/v4AAAAAAAAAAAAAAAAAAAH///80/v7++P7+/vP+/v5t/v7+Z/7+/vP9/f3x/v7+QP///wAAAAAAAAAAAF38/Pxh/Pz8AADG/Pz8/////3r8/PxT/v7+3f39/SH+/v78/f398/39/Sn+/v7p/v39Mvn5+Z/9/f3/////qP37/QAAePz8/EX7+/sAAAAAAAAAZ/z8/Pv9/f3+/f39/vz8/P78/Pz+/f39/P7+/l38/PwAAAA9+vr6wf79/v///////////////9X9/f2Q/v7+rP39/Sr4+PhS/vv+/P7+/v79/f3+/Pz8/vz8/P79/f35/v7+Yvz8/AAAAAAAAAAAVvj//99bBwAAAAAAAAVh3v//+lEAAAAAAAAAAAAAJ+///7ENAAAABC1JSCwEAAAADrP//+4mAAAAAAAAAAAA2f////////////EAAAAAAAAAAAAAAAAAAAAAAABJ//9iAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAEr+/v7//////v7+/l/+/v4AAAAAAAAAAAAC////Z/7+/v/////6/v7+UP///wf+/v4b/v7+mf39/f/////+/v7+5/39/Tn+/v4AAAAAAACc/f39//////P9/f0Y////AAAAAAAAAAAAAAAAAAAAAv///zT+/v4z////AAL///8u/v7+OP7+/gAAAAAAAAAAAACR/f39zv79/jz///+H/f39/////+z9/P0U////Jf7+/oX9/f1S+/v7//////////9W/Pz8kP39/QX///8r+fn5+v39/f////9x/Pz8Pvr6+uX9/f1r/vz+AAAAAAAAAv///979/f3////////////////////////////////A/fz8ACj///+h/f39////////////////+/39/en8/PwAAAAC////x/z8/P/////+/Pz8/////////////////////9v9/PwB////AAAAAAAAAAA66P////GofV5ieq3w////4zkAAAAAAAAAAAAAAABA7///5WUEAAAAAAAAAAAEZ+b//+4/AAAAAAAAAAAAAD7axaqqqqqqqqlQAAAAAAAAAAAAAAAAAAAAAAAAGf7/3mJVVVVVVVVVVVVVVVVVVVVVVVVi3//+GAAAAABM/v7+//////7+/v5j/v7+AAAAAAAAAAAABf///7b9/f3/////9v39/YT+/v6u/f396/39/f/////+/v7+6P39/Tr+/v4AAAAAAAAAof39/f/////3/f39Gf7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJf7+/u/9/f3//////////979/f01/v7+AAX///8W/v7+Yfz8/P//////////TPv7+xb+/v4AAEz7+/vr/v7+///////////a/f39E/7+/gAAAAAAABP+/v7E/f39zf7+/tL9/f3S/fz9vf39/aH+/v2N/v7+hP7+/qL9/f3///////////////+k/f39S/v7+/78/Pz8/v7+X/7+/gL///8AF/7z/v79/Pz///////////r9/f3X/fz9x/38/cr+/v69/f39D////wAAAAAAAAAAABWU+v/////////////4lBQAAAAAAAAAAAAAAAAAACfZ////45VJKAwMKEqW5P///9gmAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAL/7+/vf+/v73/v7+Qf7+/gAAAAAAAAAAAf///yj///////////////79/f3///////////3+/v75/v7+3f39/Tr+/v4AAAAAAAAAAHn+/v74/v7+2/39/Qr///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAY////Zvz8/Fr+/v4N/v7+AAAAAAH////Y/f39vfz8/AAAAAAAF/Pz82D///9g////Df7+/gAAAAAAAAAB////AAAF////R/v7+37+/v6q/f392/z8/P//////////6f39/aL9/f07/v7+AACU/f39///////////q/f39xfz8/Nf9/f31/v7+w/39/XT8/Pwl/v7+Af///wAAAAH///8AAAAAAAAAAAAAACR/0P///////syDHQAAAAAAAAAAAAAAAAAAAAAAD4r3////////////////9ogOAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAA+/v7+Rv7+/gAAAAAAAAAAAAH///8i////+f7+/v3+/v79/f39+P7+/u79/f28/v7+eP///xv+/v4AAAAAAAAAAAAG////Uf7+/ib+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUfv7+0D///8AAAAAAAAAAAAAAAAAAAAAAAAAAAX///8m/v7+SP7+/lb+/v5K/v7+L/7+/gv+/v4AAAAAACv+/v5j/Pz8fP7+/nP8/PxN+/v7Gf7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAARLk1GLxMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHpHi///////////hkB0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGElVVVVVVVVVVVVVVVVVVVVVVVVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAv///2P+/v7R/f39vP39/V3+/v4g////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATJpgZ6dgWkyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABGCgBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABpJVVVVVVVVVVVVVVVVVVVVVVVVSRkAAAAAAAAAAAAAAAAAAAAAAAAAAB3e//+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADJz////////////////////////////+mgsAAAAAAAAAAAAAAAAAAAAAABna////5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ9nZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAJz///////////////////////////////+aAAAAAAAAAAAAAAAAAAAAABXU/////7cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//0YAAAAAAAAAAAAAAAAAAAAAAAAAABn+/91hVVVVVVVVVVVVVVVVVVVVVVVVYd7//hgAAAAAAAAAAAAAAAAAABPR///9//9nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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"
return Library