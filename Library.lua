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
local cells = {home=0,layers=1,sliders=2,search=3,down=4,close=5,minus=6,check=7,plus=8,sparkles=9,activity=10,clock=11,grid=12,bell=13,settings=14,folder=15,keyboard=16,palette=17,save=18,list=19,user=20,info=21,trash=22,play=23,moon=24,target=25,resize=26,restore=27,undo=28,image=29,bolt=30,chart=31,eye=32,["rotate-ccw"]=33,kraken=34,["gpo-monster"]=35,["gpo-world"]=36}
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
            local path="Aetheris-Original-White-Logo-GPO-Visuals-1.png"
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
function Window.png() return "iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAYAAABccqhmAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOwgAADsIBFShKgAAAgpJJREFUeF7tnQnYXdPVx2su1VLaatVQVdpStKZWzarGmqpoqoh5qJhCfKgMxJzEPI8RMbUVQSTmSARBkJiSIFEVEkWQRPLe8fv/9t3rdt/53Pved0rO/3nWc87d0zn33r3WXnvttdf+WowYMWLEiBEZ2Wx2MdG+oqs9/ZE0n93m0LOWFv1JdKkn7pf22TFixGgriNG+I3pCVAzSvuOLtQnU/oqi/xN9KCoGaeSt6Iu3G/TMJUW7ir7nk9oMesZqoi1Ee4m2Ef1MtJTPjhGj7aCOtq7obVElkLeuL940qM01RReKZotqYY7octGavnqbQ886hwcLk31SU6F21xENEL3DQ8rgc9Gdot18lRgxmgt1LkabT0WGV0R0TIQC9wbKbOOrtQpqZ2MRHTspCvGFCIZYS/Rj0UDRl6IQ1Bkq+pVvrs2gZ9zDA4FPagrUHBoPU6wEbUfEGFGbf+cYixDUoQ4Qzad3eYwSfctnk7+86AEyPFpEB/vsuqG6W4keFGVEIWaK+oq+7YvmobRvik4UvS8qxjOiPUQV7RTKQ43vL7o3At0qWstXpe5DIkO58iHxjCV91YpQGQTrFFEIvv8tolNEB4qOF10selUUgv/qQN9UjGbgH//4x2KnnHLKEqNHj17yjTfeWJzPli7i85LkK6ndjGFtDXUijH0wXMiI14tKOrDSlhCheofg8+K+SFWo3FKi7qLXRMWYJDpEVNPQRxlfljrFsHZK5sxK24kCdeBGX5W67+aSImMnX7UslP9TUaht0X43UcXfUnkbiUaKQhzjs2M0As/cSzz33HMwdiRYHd12aUGgzrOMaIjrRjmkRKf77IpQmaNEocrOqLeszy4L5X9L9BiFi0DazqK6f0vqiHYRPS4qBmkr+KIO+ryKqHjErYS5or19VeqiYUQFz1jFVy2B8r7tyxjuFy3vs2tCZU8Q2e/P1GEHnxUjKmDivn37LsnVJ33trLPOWvaWW27Z6u677/6/e++996577rnnGV1fufPOO58T/eP2228/6/LLL99iv/32c6Oj6qIVRBr9OhvUaVYSjaYHedDh9/TZNaGyMC3zdMOzoooWcuX9zZXKgU7b1Lm72ipnSzjJZ7caaqtpNgA1cU2uJYfhorr7kOqg5RjeE33dZ8WoBhhetIQxvlT6pW+++ebtxPRXK+3dYcOGZYYPH56977778vSvf/3LkfK4piUMXrjuuusYHWjLtIEuA3WWtUWT6TkeLK9t4rMjQ3U2FP2bBjxQY3/mswug9CtdiRyYNuTtC82C2vyG6BIe4HGDz2o11NbNuSazc3xSQ1B9jKpm8OP3+qbPqhuqe61rJYeePjlGJYhRF9fo7aStRv+VbrvttpP/+c9/TnzggQcc0+s+q1E+LYHQcuONNybE5Mlrr702eeuttyaHDBmSuOOOO1p0TaudDMJAZR++5JJL1vDtFWgTnRXqKD8RfeK6TA5Y91fz2XWDur4NA23/xGfnobTdXe7/wLLWRaIf+iINQ22g2mN4C+fUYB9fpNVQW6xGYJzLTwsageqzmmHo5pMbgurjr8HvCNACuvSUtE1ho/S55567wtChQ0/VSP4fMT5MnxFTJwcPHtwiSkoopDQNQAikr7nmmrQYPH3xxRenr7zyyrTy0ggICYSE7pNoBdIcPla5P9kzEDLcd0bQQUQhs2LZjjz3rATa8G0ZeEZJZ1QatgOmGiFYTbhN9AtfLDJUBweZG0Th6gX4SnSCL9apoPea6t4wm50lanVfURvhdGIjnxwjhJjSzdmvuuqq7cWwU2F8ze0dI4vRExrt09dff31ao70jjfzuM+l8vuiii9JnnHFG+vTTT0/379/fpUuIIAwS99xzTxrN4YYbbjhfj3ArB51VCKiDsOxkuE/UtKkLbYmG0bBHWWchpWMMZCnvAwoVoeZSHlA+S4gYHjFahvivCGeiVX3RyFCdvUU4GN3kk5oOtY22ZLjZJ7cKagfvRMOJPrnLoymqjGdG18nF0MeJUZPM6VHlxcRJRngJhfRll12WHjBgQHrQoEHpSy+91F0HDhzo7slHCFxwwQXpgw46KL3PPvukTzjhBFfmrrvuQhAk77zzzsT999/PlOABTQWcqyxTAq6dCeog+PMb/uyTmwbazDXt8EefXBbKZynvYNEbFC4CGgR5+d9Q94uLEA4YG4vBXBqhspwvXjdU9y4aEtI+qelQ27/JPcLhFJ/cKqgdPCgNF/vkRRMa1RmFFmcNH7KlPTF7TzF99uqrr05ppE7qPn3TTTelL7/8csfY559/vqPzzjvPjfBcSb/wwgtdOleERJ8+fdJbbbVVesstt0wfdthhrhw2AbWXkjbRwpRA91OkMTjrtgmfzgL9Nvu5bpLDfj65BMpDU0BYUD4k0iq6AfsyhoL29bmsL70+w9j4vI8VFWO6CN//00Tl1uGfE7FhqUDj0ufviXhWOV+GX4mKvxeUFyy+qIM+Vipfjcqubih9T5Hhrz65VVA7LOUabvfJiw4Y5Z966ik6V6g1uPsttthiCTH65WL6bO/evRPHHnts6tBDD03//e9/d/N7paevuOIKx+TKT5911lmOuD/zzDPT55xzjsuD8UlDSzj66KPTP/7xj50g+Otf/+ryEQLYDKRlMCXISjP4QlqD89nuTEJAvxGd01BWACj9XFGxd14I8vr54gVQesX29bmmL73yGCH/KUpTsALIY918K1+tBMqzFY5zfJKDPv9SVK1tB188cvkyoM4vfTN5KG1bl5vDcT65VVA7GEANV/jkLgsY16gm9IUxauXLjh07doNnnnnml08++eR6gwcP/qFU+HvEyNk//elPid122y31hz/8If273/0uvc0226QPOOCA9Nlnn+2MfGgCXPv16+fm+r169Uofc8wx6T//+c/pI4880gmAc8891+VxhflXWmml9I477piWUHFGQmkAjvTcxN13342N4StNH3bkvbz3YIdDv1VVAaA0Rv5qzG+gzDq+Wh5KqyYAsNIbXhKh4pf9XZTOSgXGLYx5Bgx9eCj+1BcrgNJtihA6G3U2ARDaYC7yya2C2vl1rjmHM31yl0Vk5mfk5yqmXEbqfvcPP/zwsU8++eTzzz77bP6nn376+UcfffSJ0rIvvfRSkpEe5t1rr73SG2ywQfonP/lJ+qc//Wn6V7/6VXr33XdP/+1vf3MqP9oA6j6j/6mnnprec88907/85S/Tv//979PHHXdcXhNAi1h55ZXT6623nqt/4oknuikCWgWrBNgEmA5IM/i38pxByt63I6EOUksAhDYClqsoH1K4hFUyx1daxfb1eT3RZy7nf8AifrSorBeh0r8uYlvsb2uUYXUh9GsAPOvnvlgeSuvIKQCu0Lbb8VWf3CqonbNzzTns6pMXbsBM+rKLiSmXnDJlyqAFCxZkU6lUpqWlJf3VV1+l58+f7z4nhUQikdZ9mrz33nsv/eyzz6ZPO+209I9+9KP09773vfRqq62W3nzzzR2zd+/ePd23b19n/EO1/7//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" end
atlasData="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFTlZVSAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlSPj1QGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS9/////70UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQeOb/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw5Tz4oBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACbb////////2yYAAAAAAAAAAAAAAAAAAAAAAAAAAB+I7///////////85EfAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACC/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAljNz///////CmSgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD7t///PJSbP///tPgAAAAAAAAAAAAAAAAAAAAAAMqb7////8YwhIo3y////+6UxAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAABCV+v/////////////CMQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFf3//+4DgAADLL///leAAAAAAAAAAAAAAAAAAA8s/7////ogBEAAAAADW/i/////8RNAQAAAAAAAASEqqqqqqqqqqqqnyEAALT//6qqqqqqqqqqhAQAAAAAAAAAACbZ////6J5yW2yK0P////dbAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urA3JycgTAwMAC1dXVAaurqwABq6urAqurqwSrq6sDcnJyAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYD+//+ZBAAAAAADkf///5ECAAAAAAAAAAAABWDT/////9JfBgAAAAAAAAAABl/S/////9JfBQAAAABG//////////////+bAADd//////////////9GAAAAAAAAACft///dWQIAAAAAAAAvt////2gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwOrq6sDx8fHAAAAAAAAAAAAAAGrq6sDq6urAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB6P///x3AAAAAAAAAABm+///qgkAAAAAAAAADrv/////u0cBAAAAAAAAAAAAAAAAAUi8/////7wPAAAAF9n////////////0UAAAxP/////////////ZFwAAAAAAABHZ//+wDAAAAAAAAAAAAABu+//6QgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urBICAgAGrq6sAAAl7e3s8np6eeKioqKeqqqrEqampz6qqqsempqarpqame6KiojmRkZEEVVVVAAKrq6sCq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEsD///ROAAAAAAAAAAAAAEfx///GFgAAAAAAAGv///qlMQAAAAAAAAAAAAAAAAAAAAAAADKm+///cAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAACW//+xAgAAAAAAAAAAAAAAAF///+AIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sDq6urAaurqwAGcnJyQJ2dnZWoqKjdq6ur/q+vr/+xsbH/rq6u/66urv+urq7/ra2t/62trf+vr6/9ra2tyqamplCYmJgBAAAAAaurqwOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAI9j//+YzAAAAAAAAAAAAAAAALuH//90oAAAAAACT//+RDgAAAAAAAAAAAAAAAAAAAAAAAAAAC4v//5oAAAAAAAAAAAAAAAAAAAAAAACd//MAAAAAAAAAAAAAAAAAAAAl+v/dDQAAAAAAAAAAAAAAAAAAl///cwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKrq6sCVVVVABKAgIBxoKCg0aysrP6ysrL/sbGx/6ysrP2ioqL5nZ2d+pubm/uYmJj7l5eX+5+fn/qjo6P5pKSk/aOjo/6rq6v/r6+vtqKioh6Li4sABICAgAGrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJOz//88cAAAAAAAAAAAAAAAAAAAcz///7CQAAAAAS/////CJGwAAAAAAAAAAAAAAAAAAAAAXhO3///9RAAAAAAAAAAAAAAAAAAAAAAAAIZ5QAAAAAAAAAAAAAAAAAAAAjf//WQAAAAAAAAAAAAAAAAAAABTw/+ABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOrq6sAD4ODg3SlpaXjra2t/7Kysv6srKz7o6Oj+aGhofuhoaH8oKCg/Z6env2dnZ39lpaW/YuLi/2Kior9k5OT/aCgoP2ioqL6n5+f+6CgoP+tra3qqKioVJaWlgADq6urAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAc///7QMAAAAAAAAAAAAAAAAAAAAAAy0///PAQAAAABm9P////mgLAAAAAAAAAAAAAAAACia9/////ZuAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANr/6QIAAAAAAAAAAAAAAAAAAAAAlv//LwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASrq6sAQZSUlNqoqKj/srKy/aqqqvqfn5/6nZ2d/Zubm/2ZmZn9l5eX/ZeXl/2YmJj9mZmZ/Zubm/2Xl5f9iYmJ/Xl5ef13d3f9hISE/Zubm/2lpaX6oqKi/ampqf+srKyGmpqaAgAAAAGrq6sCq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACb//64DAAAAAAAAAAAAAAAAAAAAAAAAA6///yYAAAAAAA5v5P/////ETQEAAAAAAAAAPKr8////64gaAAAAAAAAAAAAAAAAUPOcAAAAAAAAAAAAAAAAAAAAAAAAAAAAABz//50AAAAAAAAAAAAAAAAAAAAAAEn//28AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwOrq6sAapmZmfusrKz/rq6u+aSkpPubm5v9lpaW/ZSUlP2QkJD9jIyM/Y6Ojv2Pj4/9jo6O/Y2Njf2Pj4/9lJSU/ZeXl/2Hh4f9XV1d/VFRUf1ubm79jo6O/aenp/ulpaX6pqam/7CwsLKioqIUgICAAASAgIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS//9YAAAAAAAAAAAAAAAAAAAAAAAAAABY//9SAAAAAAAAAAZe1f/////PXgQAAAJNxv/////dbwoAAAAAAAAAAAAAAAAAAKf//QAAAAAAAAAAAAAAAAAAAAAAAAAAAAA4//9yAAAAAAAAAAAAAAAAAAAAAAAf//+KAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA6qqqgL///8C1dXVAtXV1QPHx8cAc5ubm/+kpKT8lZWV+5qamv2kpKT9nJyc/ZGRkf2Hh4f9hoaG/YaGhv2FhYX9hISE/YWFhf2Hh4f9iIiI/YaGhv2IiIj9kJCQ/X9/f/08PDz9Ozs7/WJiYv2FhYX9o6Oj/KSkpPmfn5//ra2t2aSkpDGJiYkAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAACZSVVVVVVImAAAAAAAAVf//VQAAAARJFgAAAAJPw//////feHXd/////8dTAgAAABZJBAAAAAAxVVVVVVXG//8AAAAxVVVVVVVVVVVVVVVVMQAAAAAATv//XAAAAAAAAAAAAAAAAAAAAAAAB///ogAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sEv7+/Af///wAAAQAAAAADOTk5kZycnP+ampr6fn5+/Glpaf1hYWH9fHx8/ZaWlv2ampr9kpKS/YaGhv1+fn79e3t7/Xt7e/1+fn79enp6/YKCgv2Ghob9f39//X5+fv2MjIz9Z2dn/SIiIv08PDz9XFxc/YaGhv2jo6P9nZ2d+pmZmf+pqanxp6enSpeXlwADq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAIP+/////////oEAAAAAAFX//1UAAACC/9gAAAAAAAA4rP3////////9sDwAAAAAAADY/4IAAAAw/f//////////AAAw/f////////////////0wAAAAAD///2oAAAAAAAAAAAAAAAAAAAAAABf//5IAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAQAAAAAAAAAAAAAAAAH///8B////AAAtw8PDMMTExCq+vr4boaGhqY+Pj/96enr6VFRU/EpKSv1MTEz9Q0ND/T4+Pv1XV1f9fX19/YuLi/2RkZH9i4uL/YGBgf15eXn9dnZ2/WhoaP1YWFj9ZWVl/X9/f/2Dg4P9eXl5/YODg/08PDz9EhIS/URERP1paWn9ioqK/Z+fn/2fn5/6oaGh/6ioqPaqqqpElJSUAANycnIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAACb+///////////+JQAAAABV//9VAAAAhP//zF4DAAAAAAAklvb///eZJwAAAAAAAk27//+CAAAAMP3//////////wAAMP3////////////////9MAAAAAAm//+JAAAAAAAAAAAAAAAAAAAAAAA3//96AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAAAAAAAAAAAAAGrq6sAB3l5eWDV1dW75ubm8Ozs7Pfu7u7w7e3t7Ofn5//m5ub7zMzM/Zqamv15eXn9T09P/S0tLf0kJCT9Jycn/TExMf1LS0v9a2tr/YeHh/2SkpL9iIiI/Xp6ev10dHT9Tk5O/TAwMP1FRUX9ampq/X9/f/1+fn79YWFh/RMTE/0qKir9S0tL/W9vb/2QkJD9lpaW/aKiovqmpqb/ra2t4aOjoxpvb28AAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAABS//+NVVVVVY3//1IAAAAAVf//VQAAACru////2mcJAAAAAAAIOToJAAAAAAAIZtj////uKQAAAAAxVVVVVVXG//8AAAAxVVVVVVVVVVVVVVVVMQAAAAAABe//0AAAAAAAAAAAAAAAAAAAAAAAff//SQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sB////BGpqao7Z2dn/+Pj4/vz8/P35+fn99vb2//f39/78/Pz7+/v7/fr6+v38/Pz9+fn5/eDg4P3Gxsb9dXV1/SAgIP0WFhb9HBwc/TY2Nv1OTk79YGBg/YCAgP2Pj4/9hoaG/Xh4eP1VVVX9Ghoa/SoqKv1YWFj9cHBw/Xh4eP0uLi79DQ0N/Tg4OP1ZWVn9fn5+/YiIiP2Kior9np6e+aSkpP+srKyenJycAAKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAAKLT+////6n8UAAAAAAAAAAAAABR96f////62KAAAAAAAAAAAAAAAp//9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAACm//8vAAAAAAAAAAAAAAAAAAAAA9f/8gcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////AQAAAK3a2tr/+fn5+fT09Pry8vL98PDw/PPz8/z09PT89vb2/fX19f309PT99vb2/fPz8/35+fn9+fn5/fDw8P3CwsL9gICA/Tc3N/0XFxf9GBgY/S0tLf1ISEj9ZGRk/YKCgv2QkJD9hYWF/V1dXf0bGxv9FBQU/UNDQ/1ubm79RUVF/QQEBP0mJib9SEhI/Wpqav2EhIT9eHh4/YKCgv2Tk5P8np6e/aWlpUGJiYkAAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAAAAJJH2////+KIoAAAAAAAAIZH0////+aIsAAAAAAAAAAAAAAAAAFDznAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASv//twAAAAAAAAAAAAAAAAAAAGT//50AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////AG3MzMz/8vLy+/Pz8/zy8vL97u7u/e/v7/3x8fH98PDw/vDw8P319fX99/f3/vPz8/3z8/P99PT0/fDw8P3y8vL9+fn5/fb29v3d3d39lJSU/T09Pf0dHR39IyMj/S8vL/1HR0f9ZWVl/YSEhP2SkpL9XFxc/RISEv0YGBj9Nzc3/UVFRf0WFhb9EhIS/Tk5Of1YWFj9enp6/XV1df1paWn9fX19+oyMjP+jo6O1oaGhAAGrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAAAAAAAAFoDs/////bM7AAAyovv////xkRwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC+//9uAAAAAAAAAAAAAAAAACrw//ceAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1dXVAC2xsbHu5+fn//T09Pzp6en97Ozs/fDw8P3w8PD+7u7u/fDw8P3z8/P98vLy/fPz8/329vb99fX1/fHx8f3z8/P98vLy/fT09P3y8vL98fHx/fb29v3p6en9e3t7/SQkJP0eHh7+IyMj/TExMf1JSUn9aGho/YGBgf1nZ2f9ExMT/QkJCf0yMjL9Hh4e/QkJCf0uLi79S0tL/WxsbP1xcXH9V1dX/WRkZPx7e3v9kZGR/KOjoziTk5MAAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAhnlAAAAAADG/f/////83M/////+BwDQAAAABQniEAAAAAAAAAAAAAAAAAAAAAAAAAAABQniEAAAAAAAAAAAAAAAAAMvf/+2AAAAAAAAAAAAAAAC35//98AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAv///wCP0tLS//Ly8vnt7e396enp/evr6/3q6ur96urq/uzs7P7s7Oz97u7u/fDw8P3y8vL98/Pz/fLy8v3z8/P98/Pz/fT09P3y8vL98vLy/fPz8/3x8fH99vb2/e/v7/3MzMz+gICA/SoqKv0rKyv9NjY2/Tc3N/1SUlL9bW1t/VdXV/0SEhL9Dg4O/R0dHf0HBwf9JSUl/UNDQ/1iYmL9cHBw/VFRUf1TU1P9aGho+YCAgP+np6eOnJycAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAmf/zHwAAAAAABFfL////////zVkEAAAAAAAd8/+ZAAAAAAAAAAAAAAAAAAAAAAAAAAAA8/+dAAAAAAAAAAAAAAAAAABb/v//lxQAAAAAAAAAA2Ty///+ZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAn9/fwAjpaWl6t3d3f/u7u785eXl/eXl5f3m5ub93Nzc/eLi4v7g4OD95+fn/efn5/3p6en97+/v/e/v7/3q6ur98vLy/fT09P3y8vL98fHx/fHx8f3y8vL98PDw/e3t7f3y8vL9+fn5/vLy8v3Ly8v9X19f/SoqKv01NTX9NDQ0/To6Ov1dXV39RUVF/QcHB/0NDQ39BgYG/R0dHf09PT3+WVlZ/Wtra/1RUVH9SUlJ/VxcXPtqamr/l5eX0aCgoAQAAAAAAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAGv///umMgAAAAAAAECn4uKoQgAAAAAAADCj+v//awAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAAAAAAAAGj7///xl0sfBhc2fdf////+//1jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALV1dUANLq6uvrb29v+5ubm/N7e3v3Z2dn90tLS/dnZ2f3W1tb90dHR/tjY2P3b29v95OTk/ePj4/3l5eX96Ojo/e/v7/7x8fH97+/v/fLy8v3z8/P98vLy/ezs7P3v7+/98PDw/e/v7/3v7+/99fX1/t/f3/2UlJT9Q0ND/SsrK/0sLCz9MTEx/UtLS/0rKyv9AgIC/QICAv0WFhb9Nzc3/VFRUf1lZWX9UlJS/UNDQ/1QUFD8X19f/4SEhPWhoaEifX19AAJVVVUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAOvP////+9SQEAAAAAAAAAAAAAAAABR7v/////vA4AAAAX2f///////////////9kXAAD//////////9kXAAAAAAAAAAAAQuH///////////////d9Y/3//mkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADjo6OAEq5ubn/2tra/N/f3/3Pz8/9y8vL/cfHx/3MzMz9yMjI/cfHx/3IyMj+0dHR/djY2P3U1NT+3Nzc/eDg4P3j4+P96urq/ebm5v3r6+v97u7u/e3t7f3v7+/98PDw/fLy8v3v7+/97u7u/e/v7/3x8fH99PT0/cfHx/07Ozv9GRkZ/R8fH/00NDT9OTk5/Q4ODv0AAAD9Dw8P/TQ0NP1OTk79YGBg/U9PT/09PT39SEhI/FpaWv15eXn/np6ePYyMjAADcnJyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9iAAAAAFX//1UAAAAAVf//VQAAAABi//9JAAAAAAVf0v/////TYAYAAAAAAAAAAAZe0f/////UYQUAAAAARv//////////////////RgAA////////////RgAAAAAAAAAAAAAIdOD/////////8p0eAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAtXV1QAvoaGh9dHR0f7U1NT8xsbG/c3Nzf3CwsL9wcHB/b+/v/3Ly8v9yMjI/c3Nzf3Dw8P9zc3N/tTU1P7U1NT91dXV/dvb2/3g4OD94eHh/erq6v3p6en96+vr/fDw8P3v7+/97u7u/evr6/3t7e397Ozs/ejo6P3y8vL9yMjI/WBgYP0cHBz9GBgY/TAwMP0dHR39AAAA/QsLC/0yMjL9R0dH/VpaWv1LS0v9PT09/UZGRvxXV1f8b29v/5iYmECNjY0AA3JycgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGf7/3mJVVVWO//+OVVVVVY7//45VVVVi3//+GAAAAAAAAAA8s/7////ogBIAAAAADW/i/////8RNAQAAAAAAAASEqqqqqqqqqqqqqqqqhAQAAP//4qqqqqqqhAQAAAAAAAAAAAAAAAAAMG+Mo5J6SAcAAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sAEXNzc9XJycn/2NjY+8fHx/2ysrL9gYGB/VJSUv1ZWVn9dHR0/YyMjP2pqan9xcXF/dHR0f3Jycn9yMjI/sbGxv7Jycn9zMzM/dbW1v3j4+P94ODg/enp6f3q6ur96+vr/e3t7f3t7e397Ozs/ezs7P7r6+v+7e3t/fT09P3v7+/9hYWF/QwMDP0cHBz9IyMj/QUFBf0GBgb9LCws/UFBQf1ZWVn9RkZG/T09Pf1FRUX8U1NT/m5ubvuWlpYzjY2NAAKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAxpfr////yjiMijPH////7pzMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAY/3//TAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA46OjgB3r6+v/8zMzPy1tbX7gICA/SAgIP08PDz9W1tb/URERP1BQUH9Q0ND/Wlpaf2Xl5f9urq6/cTExP3ExMT+v7+//cPDw/3Ly8v90NDQ/dbW1v3e3t793t7e/ejo6P3r6+v97Ozs/e7u7v3s7Oz+7u7u/uzs7P3r6+v96enp/eXl5f2CgoL9GRkZ/RcXF/0KCgr9AQEB/SQkJP07Ozv9WFhY/UZGRv09PT39Q0ND/FFRUf91dXXvmZmZGIeHhwABq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAYgO////////////OZJQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA2P+CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABj/f0wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABQAAAI2rq6v/srKy/ktLS/wrKyv9paWl/ZGRkf6FhYX9d3d3/VJSUv03Nzf9NDQ0/kxMTP2FhYX9uLi4/bW1tf6/v7/+wcHB/b+/v/3BwcH9z8/P/dPT0/3f39/94eHh/eLi4v3r6+v97e3t/e3t7f3u7u7+6+vr/unp6f3q6ur96urq/Xt7e/0QEBD9Dw8P/QAAAP0fHx/9PDw8/VZWVv1FRUX9Pj4+/UJCQvtRUVH/hISEzpqamgMAAAAAAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGElVVVVVdnZVVVVVVVV2dlVVVVVJFwAAAAAAAAAAAAAAAAAAAAAQd+X/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABZJBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADExAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAADOTk5VpOTk8JISEj/l5eX/Le3t/2tra39srKy/ZCQkP1vb2/9YmJi/U9PT/43Nzf9Li4u/UZGRv2BgYH9ubm5/b6+vv24uLj9vb29/cTExP7ExMT+ysrK/dXV1f7d3d395eXl/ejo6P3s7Oz96enp/evr6/3o6Oj95OTk/eTk5P3X19f9Y2Nj/QAAAP0CAgL8Hh4e/Tk5Of1SUlL9RUVF/UJCQv1ISEj5V1dX/42NjZ6Xl5cAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGU42OVAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAABNXV1QCGwcHB/8fHx/q+vr79wsLC/b29vf2VlZX9iIiI/Xh4eP1mZmb+V1dX/UdHR/0yMjL9MjIy/UZGRv1wcHD9s7Oz/cLCwv25ubn9vLy8/cDAwP3Jycn90NDQ/dzc3P3i4uL95ubm/efn5/3o6Oj96urq/eDg4P3d3d394+Pj/b6+vv0hISH8AAAA+iAgIP0yMjL9S0tL/UdHR/1ISEj9UlJS+l1dXf+RkZFfkJCQAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAtXV1QArtra28crKyv/MzMz8ysrK/dDQ0P2vr6/9oaGh/ZSUlP2Ghob9eHh4/Wpqav1bW1v9Tk5O/T4+Pv0tLS39KSkp/UxMTP2Dg4P9tra2/bq6uvu1tbX9uLi4/b29vf3Kysr919fX/d7e3v3j4+P94ODg/eTk5P3p6en94uLi/dfX1/zY2Nj/np6e6QwMDJgoKCj/MjIy/ENDQ/1NTU39TU1N/FlZWf9oaGj0k5OTJI6OjgACVVVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAL///8Aq8vLy//U1NT60dHR/dra2v3Jycn9qKio/aampv2bm5v9j4+P/YODg/13d3f9aWlp/VxcXP1RUVH9SEhI/T4+Pv0pKSn9IiIi+1xcXPWfn5//r6+v+7S0tPy6urr9xMTE/cTExP3U1NT92tra/dvb2/3i4uL95ubm/d/f3/3Q0ND6ysrK/8vLy6hycnIeHBwc9S4uLv8+Pj78U1NT/U9PT/paWlr/enp6yJubmwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cAS8fHx//V1dX71dXV/dra2v3h4eH9tbW1/ampqf2mpqb9nZ2d/ZSUlP2Kior9gICA/XZ2dv1sbGz9YGBg/VZWVv1LS0v9QEBA+zc3N/82NjapREREs52dnf+1tbX6tLS0/Le3t/60tLT9wsLC/cnJyf3V1dX94+Pj/dra2v3d3d390NDQ+sPDw//KysqOpaWlAMMyMjL/PDw8+lJSUv1WVlb5X19f/4iIiJOZmZkAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAAAAAAAAAAGrq6sAComJic3S0tL/29vb+9ra2v3o6Oj91dXV/bGxsf2srKz9pqam/Z+fn/2Xl5f9jo6O/YWFhf1/f3/9dnZ2/WxsbP1jY2P9WFhY/VFRUftDQ0P/R0dH4ENDQyNJSUl+h4eH9qOjo/+1tbX7sbGx/ba2tv26urr9wsLC/c7Ozv3U1NT92dnZ/dfX1/vJycn/xMTEbZKSkgB/QEBA/zY2NvlLS0v9W1tb+mdnZ/+NjY1clJSUAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD4+PjAHLNzc3/29vb+tvb2/3k5OT97Ozs/cPDw/2zs7P9q6ur/aampv2goKD9mZmZ/ZKSkv2MjIz9hISE/X5+fv13d3f9bW1t/WRkZP1eXl79UVFR+kNDQ/9aWlp+WlpaAFKIiIjvmZmZ/6urq/mzs7P9sbGx/be3t/25ubn9yMjI/dbW1vzR0dH9ysrK+sPDwzySkpIAM1BQUPk1NTX+PDw8/F1dXf1tbW38jIyMOIeHhwACq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urAB+zs7Pn1NTU/9vb2/zg4OD98PDw/dvb2/23t7f9sLCw/ampqf2mpqb9oKCg/Zubm/2UlJT9kJCQ/YqKiv2Dg4P9fX19/XZ2dv1ubm79aGho/V9fX/xLS0v/VVVV5mFhYRpOTk4AK2BgYMCOjo7/rKys+rGxsf2urq79sLCw/b6+vv3Pz8/7xcXF/8/Pz9HAwMAWcHBwAAC9Pj4+/zU1NflbW1v/cHBw6IiIiBN1dXUAA8fHxwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAA+Pj4wCazs7O/9zc3Prd3d396Ojo/u/v7/3Gxsb9tbW1/a2trf2pqan9paWl/Z+fn/2bm5v9lpaW/ZGRkf2MjIz9h4eH/YKCgv1+fn79eHh4/W9vb/1oaGj9V1dX+k9PT/9paWl3aWlpAAAdb29vuoODg/+goKD8qamp/bKysv2wsLD9w8PD+czMzP/W1taBvLy8AAeenp4AXz09Pf84ODj5U1NT/21tbdGDg4MlmJiYAzk5OQAB////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADExAAAAAAAAAAAAAAAAAAAxMQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAESRYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAtXV1QA7xsbG+9XV1f3a2tr84uLi/fLy8v3c3Nz9u7u7/bOzs/2qqqr9p6en/aSkpP2enp79mpqa/ZaWlv2Tk5P9j4+P/YuLi/2Ghob9g4OD/X5+fv12dnb9cHBw/WNjY/tTU1P/XV1d33JychdZWVkAAAozMzO/cnJy/6Wlpfupqan9qamp+7y8vP/Z2dnnz8/PLZubmwAAU6ysrMWgoKD+SkpK/Do6Ov1iYmL4s7Oz8OXl5bbX19c1sbGxAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADD9/WMAAAAAAAAAAAAAAABj/f0wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGsP/YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8CVVVVvs/Pz//c3Nz63t7e/erq6v3v7+/9x8fH/be3t/2urq79qamp/aenp/2jo6P9np6e/Zubm/2YmJj9lZWV/ZKSkv2Pj4/9jIyM/YiIiP2Dg4P9fHx8/XZ2dv1sbGz9Wlpa+lZWVv91dXWAd3d3AAh1dXUAcFhYWP+Dg4P4oKCg+q+vr/q+vr7/3Nzchb6+vgAAhLi4uP/V1dX+3t7e/MzMzP2wsLD90dHR/fPz8/739/f/9/f37uPj40Gvr68AAtXV1QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAw/f/9YwAAAAAAAAAAAABj/f/9MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGsf//2QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cAYsPDw//Y2Nj62tra/ePj4/309PT92NjY/bq6uv2zs7P9q6ur/ampqf2mpqb9oqKi/Z2dnf2bm5v9mZmZ/ZaWlv2VlZX9k5OT/ZGRkf2MjIz9h4eH/YGBgf16enr9dHR0/WNjY/xZWVn/Y2Nj5X9/fxZtbW0AAF9oaGj/e3t7/KioqP68vLz/wcHBha6urgpmZmYAW6qqqv/R0dH73Nzc+uvr6/3z8/P99PT0/fn5+f319fX88vLy+PDw8P/39/fJ3d3dD2FhYQAB////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGL9//5pAAAAAAAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sAEqWlpdrPz8//2tra+93d3f3s7Oz96+vr/b6+vv21tbX9r6+v/ampqf2np6f9o6Oj/aCgoP2dnZ39m5ub/ZmZmf2YmJj9l5eX/ZeXl/2YmJj9kpKS/Y2Njf2FhYX9f39//Xt7e/1sbGz9XV1d+ltbW/96enp2h4eHAAAaZWVlj35+fsCXl5enoaGhUZWVlQaAgIAAAQAAAMHFxcX/2dnZ+tra2v3r6+v98fHx/fHx8f329vb99vb2/fHx8f3w8PD67+/v/+zs7FS7u7sAA+Pj4wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAADExAAAAAAAAAAAAAAAAAAAAYv3//mkAAAAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD4+PjAIbJycn/2NjY+tfX1/3k5OT98/Pz/czMzP21tbX9sbGx/aqqqv2oqKj9paWl/aGhof2fn5/9nZ2d/ZycnP2ampr9mJiY/ZmZmf2goKD9nJyc/ZeXl/2QkJD9ioqK/YSEhP1/f3/9dHR0/WNjY/tgYGD/ZmZm5IeHhxl0dHQAAaurqwACAAAAAQAAAAADx8fHACScnJzvx8fH/83Nzfzd3d396urq/e/v7/3x8fH97+/v/vDw8P3z8/P97e3t+uTk5P/t7e2Tx8fHAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39YwAAAAAAAAAAAAAAAGP9/TAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAAAAAAAAAAC1dXVADG0tLT00NDQ/tbW1vzc3Nz97+/v/eTk5P23t7f9srKy/aysrP2pqan9pqam/aOjo/2goKD9n5+f/Z2dnf2bm5v9m5ub/Zqamv2jo6P9pqam/aCgoP2cnJz9lpaW/Y+Pj/2Hh4f9goKC/X19ff1qamr9Y2Nj+l9fX/9/f3+CjIyMAASrq6sCq6urAALV1dUDjo6OAtXV1QAyqKio9cXFxf7Jycn81dXV/eHh4f3t7e396urq/enp6f3u7u797u7u/eTk5Pra2tr/6OjolcXFxQAC////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADD9//1jAAAAAAAAAAAAAGP9//0wAAAAAAAAAAAAAAAAAAAAAGL9//5pAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAAAAAAAAAAAAtXV1QCuysrK/9fX1/rX19f95eXl/fLy8v3Gxsb9sbGx/a6urv2qqqr9qKio/aWlpf2ioqL9n5+f/Z+fn/2dnZ39nJyc/Jubm/2jo6P9rKys/aioqP2kpKT9oKCg/Zubm/2UlJT9jIyM/YeHh/2CgoL9cnJy/WZmZvxkZGT/ampq4oqKihWKiooAAaurqwEAAAAAAALV1dUAK6SkpPPHx8f/vb29/MnJyf3X19f939/f/d/f3/3i4uL95OTk/eLi4v3c3Nz509PT/+bm5oXBwcEAA+Pj4wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYv3//mkAAAAAAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAYv3//mli/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8fHxwBRwcHB/9TU1PvU1NT93d3d/e3t7f3c3Nz9sbGx/bCwsP2srKz9qamp/aenp/2kpKT9oaGh/Z+fn/2enp79np6e/J2dnfylpaX9srKy/bCwsP2rq6v9qKio/aSkpP2fn5/9mJiY/ZGRkf2Li4v9hoaG/Xx8fP1ra2v9aGho+WNjY/+Dg4OElJSUAAOrq6sAAAABq6urAA9mZmbTs7Oz/8DAwPu9vb39zc3N/dDQ0P3Nzc3919fX/dHR0f3Nzc38zc3N/dnZ2fPU1NRDn5+fAALV1dUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+/v/+aQAAAAAAAAAAAAAAAAAAAAAABEpVVVVVVVVVVVVVVVVVVVVVVVVKBAAAAAAAAAAAABZJBAAAAAAAAAAAAAAGsf//5ScAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwAKiYmJ0MnJyf/W1tb72dnZ/eXl5f3s7Oz9vb29/a6urv2tra39qqqq/aenp/2lpaX9o6Oj/aCgoP2fn5/9n5+f/J+fn/yhoaH2sLCw/MLCwv2ysrL9r6+v/aqqqv2np6f9o6Oj/ZycnP2Wlpb9kJCQ/YmJif2CgoL9cHBw/WlpafxnZ2f/bGxs6IuLix2BgYEAAaurqwAAAALV1dUAWZqamv/Jycn7uLi4/LOzs/3AwMD9vr6+/cTExP24uLj8urq6+MLCwv/c3Nykv7+/AAH///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGL9//5pAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGL+///+aQAAAAAAAAAAAAAAAAAAAAAAAIL//////////////////////////4IAAAAAAAAAAADY/7AGAAAAAAAAAAAGsf//5ScAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cAdMDAwP/T09P61NTU/d7e3v3r6+v91NTU/aysrP2urq79q6ur/ampqf2mpqb9pKSk/aOjo/2hoaH9oaGh/J+fn/+mpqbdq6urcnZ2dv62trb9vb29/bKysv2tra39qqqq/aenp/2hoaH9mpqa/ZOTk/2MjIz9hoaG/Xh4eP1sbGz9ampq+mRkZP+CgoJ9lJSUAAOrq6sAAAABAAAAAAQqKiqvrKys/8DAwPywsLD5tbW1+qysrPqrq6v6sbGx+8HBwf/Pz8/BwsLCGG5ubgABq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYv3//mkAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/v///mkAAAAAAAAAAAAAAAAAAAAAAACC//////////////////////////+CAAAAAAAAAAAA2f//sQYAAAAAAAAGsf//5ScAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJVVVUAIaioqOrJycn/09PT/Nra2v3i4uL96Ojo/ba2tv2srKz9q6ur/aioqP2np6f9pqam/aSkpP2jo6P9o6Oj/aKiovqmpqb/rKysbp+fnwDRmpqa/8fHx/u0tLT9sbGx/aurq/2pqan9paWl/Z+fn/2YmJj9kZGR/YuLi/2AgID9cHBw/Wtra/xpaWn/cHBw5o6OjhyGhoYAAaurqwAAAAEAAAAACTk5OZunp6f/srKy/r29vf+4uLj+tLS0/7i4uPe/v7+era2tGYiIiAACVVVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aWL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+/v/+aQAAAAAAAAAAAAAAAAAAAAAABEpVVVVVVVVVVVVVVVVVVVVVVVVKBAAAAAAAAAAAACXk//+2BwAAAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADx8fHAJjBwcH/09PT+dfX1/3d3d396enp/dDQ0P2oqKj9rKys/ampqf2oqKj9pqam/aWlpf2lpaX9pKSk/aampvqsrKz/oqKix4mJiQleXl4Aa2xsbP+9vb36v7+//bS0tP2vr6/9q6ur/aenp/2jo6P9np6e/ZiYmP2QkJD9iIiI/Xd3d/1wcHD9bm5u+mtra/+IiIiHlZWVAAOrq6sAAAAAAaurqwAJcXFxR42NjZSdnZ2opaWlsampqXCioqI3iIiIAAH///8Cf39/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGP9//39//1jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aWL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJeT//7YHAAAGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1dXVADm1tbX5ysrK/dPT0/zb29v939/f/eTk5P2ysrL9qqqq/aqqqv2pqan9qKio/aenp/2np6f9paWl/ampqf2tra39j4+P/Xt7e0B+fn4AABAVFRXblZWV/8vLy/u5ubn9s7Oz/a6urv2qqqr9p6en/aSkpP2cnJz9lJSU/Y+Pj/2AgID9c3Nz/XBwcPxubm7/dXV16ZKSkh2NjY0AAaurqwAAAAABq6urAf///wAAAAAAAALV1dUBq6urAAAAAAAAAAAAAAAAAQAAAAEAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAY/3///1jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAYv3//mkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAl5P//tgcGr///6CoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAC8w8PD/9PT0/rY2Nj92tra/efn5/3Kysr9qKio/aysrP2qqqr9qamp/ampqf2oqKj9p6en/a6urv2np6f6fX19/3R0dJyIiIgAA3JycgNycnIAeWtra/+xsbH6wMDA/bq6uv2ysrL9ra2t/aqqqv2np6f9oaGh/ZmZmf2Tk5P9h4eH/Xh4eP1zc3P9cnJy+nFxcf+KioqElJSUAAOrq6sAAAAAAAEAAAADjo6OA8fHxwLV1dUBq6urA8fHxwLV1dUAAAAAAAAAAAAAAAAAAAEAAAABAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABj/f1jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACfl//+xsf//5ScAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8fHxwBbu7u7/8/Pz/rT09P919fX/d7e3v3g4OD9rq6u/aqqqv2qqqr9qamp/ampqf2pqan9q6ur/bCwsP2ampr8bm5u/2tra+aEhIQfjIyMAAJVVVUBq6urABo7OzvohYWF/6Ojo/y5ubn9vb29/bCwsP2srKz9qamp/aampv2goKD9mJiY/Y+Pj/1/f3/9d3d3/XR0dPx1dXX/e3t765KSkh+JiYkAAaurqwAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAABAAAAAAABAAAAAQAAAAEAAAABAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADExAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X/////5ScAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwAOjIyM1cTExP/S0tL709PT/dXV1f3k5OT9w8PD/aioqP2rq6v9qamp/aqqqv2qqqr9sLCw/a+vr/2Ghob9YmJi+mlpaf+FhYVqkpKSAAOrq6sAAANycnIAhHNzc/+enp76jIyM/bCwsP28vLz9sLCw/aqqqv2oqKj9pKSk/Z2dnf2Wlpb9iIiI/Xx8fP14eHj9eXl5+Xp6ev+SkpKInJycAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAAAAAAAYv3//mkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAn5f//5ScAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAAAAAAAAAPHx8cAfbu7u//Ozs76zc3N/dDQ0P3c3Nz929vb/aurq/2rq6v9q6ur/aurq/2srKz9srKy/aSkpP1wcHD9Xl5e+2pqav97e3vMioqKB3p6egABAAAAAAABq6urAB9CQkLqk5OT/5GRkfx4eHj9n5+f/bu7u/2wsLD9qamp/aenp/2ioqL9nJyc/ZGRkf2CgoL9fHx8/Xx8fPx+fn7/hISE6piYmCCQkJAAAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAQAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAw/f/9YwAAAAAAAAAAAABj/f/9MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACfa2icAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAAAAAAAAAJVVVUAIaWlpezExMT/zc3N/M3Nzf3Q0ND94+Pj/b+/v/2oqKj9q6ur/aurq/2vr6/9tbW1/ZSUlP1hYWH9Xl5e/WhoaPxvb2//hoaGS5CQkAADcnJyAAAAAANycnIAkXV1df+enp75gICA/XFxcf2Li4v9sbGx/bGxsf2oqKj9pqam/aKiov2YmJj9ioqK/YKCgv2AgID9gICA+oKCgv+Xl5eQmZmZAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39YwAAAAAAAAAAAAAAAGP9/TAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1dXVAJy+vr7/zMzM+srKyv3Ozs792dnZ/dfX1/2oqKj9qqqq/aqqqv2ysrL9srKy/X9/f/1XV1f9Xl5e/WhoaPptbW3/g4ODppCQkAACq6urAAAAAAACVVVVAChISEjwj4+P/5GRkfx2dnb9aWlp/XFxcf2goKD9sLCw/ampqf2mpqb9oKCg/ZOTk/2JiYn9hoaG/YWFhfyGhob/jIyM8J6eniaWlpYAAlVVVQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAxMQAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAAAAAAAAAADjo6OAEKwsLD+xMTE/MjIyP3Kysr90NDQ/eDg4P27u7v9qKio/aqqqv2ysrL9p6en/W1tbf1WVlb9X19f/WZmZvxsbGz/dnZ29Y6Oji6YmJgAAqurqwAAAAAAAANycnIAlHp6ev+cnJz6e3t7/XFxcf1jY2P9XFxc/YWFhf2srKz9rKys/aOjo/2ampr9j4+P/YyMjP2Kior9ioqK+o+Pj/+kpKSRoqKiAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAAAAAAAAAAIAAAC/vb29/8nJyfrHx8f9zMzM/dnZ2f3U1NT9p6en/aurq/2ysrL9lJSU/VxcXP1WVlb9YGBg/WRkZP1sbGz6c3Nz/42NjYqVlZUAA6urqwAAAAAAAAACVVVVACpNTU30jo6O/o2Njfx0dHT9ampq/V9fX/1SUlL9aGho/Zubm/2rq6v9oqKi/ZeXl/2SkpL9j4+P/ZCQkPyUlJT+m5ub86SkpC2UlJQAAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8fHxwBesLCw/8XFxfvDw8P9ycnJ/c7Ozv3f39/9tra2/ampqf2ysrL9iIiI/VNTU/1WVlb9X19f/WRkZP1ra2v7dHR0/4GBgd6YmJgWm5ubAAGrq6sAAAAAAAAAAAKrq6sAnX9/f/+fn5/6eXl5/W5ubv1lZWX9Xl5e/VBQUP1VVVX+gYGB/aioqP2lpaX9mJiY/ZaWlv2Xl5f9mpqa+pycnP+tra2dp6enAAKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwAQkJCQ2ru7u//ExMT7xMTE/cjIyP3Y2Nj9zMzM/aqqqv2rq6v9d3d3/VJSUv1aWlr9XV1d/WNjY/1sbGz9dXV1+nx8fP+WlpZsnp6eAAOrq6sAAAAAAAAAAAACVVVVAC1TU1P0kJCQ/ouLi/x3d3f9bGxs/WJiYv1cXFz9VFRU/UxMTP1nZ2f9mZmZ/aenp/2goKD9n5+f/Z+fn/yioqL/p6en9K6uriqkpKQAA8fHxwLV1dUD4+PjA+Pj4wP///8D////A////wP///8D////A////wP///8D////A////wP///8D////A+Pj4wLV1dUBq6urAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cAe7W1tf/ExMT6wsLC/cfHx/3MzMz92NjY/ba2tv2hoaH9aWlp/VBQUP1aWlr9Xl5e/WRkZP1sbGz9dXV1+319ff+Ojo7JoKCgB3l5eQABAAAAAAAAAAAAAAAAAANycnIAm39/f/+goKD6gYGB/Xd3d/1qamr9YmJi/V1dXf1ZWVn9UlJS/VlZWf1/f3/9pqam/aysrP2np6f9p6en+qqqqv+1tbWdsrKyAALV1dUAAAAAAAAAAAAAAAAAAAAAAAAC////BOrq6gOqqqoBq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sAIKWlpeq8vLz/wsLC/MPDw/3IyMj91tbW/cvLy/2Wlpb9YGBg/VBQUP1bW1v9XV1d/WRkZP1sbGz9dHR0/X19ffyEhIT/n5+fS6enpwADcnJyAAAAAAAAAAAAAAACVVVVADBVVVX2lZWV/pOTk/x/f3/9dXV1/WxsbP1mZmb9YWFh/WFhYf1eXl79XFxc/XR0dP2ZmZn9r6+v/aysrPytra3+sLCw97W1tTagoKAQmpqaMry8vEXOzs5c0tLScNXV1YDZ2dmP3d3dmuHh4aHh4eGg4+PjmePj45Pe3t6J2tradNzc3F3b29tF2NjYKb+/vxCLi4sAAAAAAAGrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAC1dXVAJ23t7f/wsLC+sHBwf3Gxsb9y8vL/d3d3f2bm5v9VFRU/VFRUf1bW1v9Xl5e/WNjY/1ra2v9c3Nz/X19ffqFhYX/m5ubs6ampgABq6urAAAAAAAAAAAAAAAAAANycnIAmYWFhf+oqKj6h4eH/X9/f/14eHj9cHBw/WxsbP1qamr9Z2dn/WhoaP1kZGT9Y2Nj/YSEhP2ysrL9v7+//cPDw/7Jycnpzs7O6NPT0/rV1dX/3t7e/+Xl5f/p6en/7e3t//Dw8P/y8vL/9vb2//n5+f/9/f3//////////////////v7+//v7+//19fX66+vr4efn57Dj4+N82traPtbW1g3l5eUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAAAAAACq6urADiqqqr5vLy8/cDAwPzDw8P9xcXF/dzc3P2qqqr9U1NT/VdXV/1bW1v9X19f/WVlZf1ra2v9c3Nz/Xx8fPyGhob+kJCQ+KWlpTWlpaUAAqurqwAAAaurqwGrq6sBq6urAAAAAAAAAAACVVVVACxZWVnzlJSU/5iYmPyIiIj9gICA/Xl5ef10dHT9b29v/XJycv19fX39jIyM/aCgoP2urq79wcHB/cvLy/3Pz8/81dXV/dnZ2f/Y2Nj+2dnZ+t/f3/fm5ub27e3t9vHx8fvy8vL/8fHx/+3t7f/l5eX/2dnZ/8rKyv27u7vttLS02rCwsMmsrKy+sLCwsbW1tauxsbGxu7u7xrq6ut63t7fUsLCweZ6enghVVVUAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAvlZQuAAAAAAAAACGeUAAAAAAAAAAAAAAAAAAABH1hCQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56egmszAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAABq6urAAAAAf///wCyt7e3/8LCwvrBwcH9xMTE/dPT0/3AwMD9WVlZ/VZWVv1cXFz9YGBg/WVlZf1ra2v9dHR0/Xx8fP2FhYX5jY2N/6urq5Wurq4AA8fHxwAAAAGrq6sBq6urAaurqwAAAAAAAAAAAAOrq6sAn3x8fP+oqKj6jo6O/YSEhP2Hh4f9j4+P/Zubm/2rq6v9tbW1/by8vP2/v7/9wcHB/cDAwP3BwcH9xMTE/cnJyfrU1NT44ODg+ubm5v7m5ub/4+Pj/9bW1v/CwsL5qKio5JWVlb2KioqXfHx8cXZ2dkZra2sgUFBQCQAAAAIAAAAJExMTIYGBgUulpaV/qqqqpqSkpKuhoaF2lpaWPZOTkxaPj48AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAw9v//9i4AAAAAAACd//MAAAAAAAAAAAAAAAAAAH3//4wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T//////////+OSHgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAABAAAAAAAAAAAAA8fHxwBOsbGx/8DAwPu/v7/9wsLC/cvLy/3Nzc39YmJi/VdXV/1eXl79YGBg/WRkZP1ra2v9c3Nz/Xx8fP2EhIT8jY2N/52dnemurq4gmpqaAAGrq6sAAAAAAaurqwGrq6sAAAAAAAAAAAPj4+ME1dXVADFXV1f4mpqa/qOjo/yjo6P9ra2t/bKysv2zs7P9s7Oz/bOzs/23t7f9vLy8/b29vf3AwMD7ysrK+dLS0vzX19f/09PT/sTExP+qqqr0j4+PyX19fY1zc3NZa2trMV5eXg1cXFwAAQAAAAAGuLi4MLe3t3SwsLCou7u727+/v//BwcH/uLi4zaenp2ahoaEcjIyMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAmP////+YAAAAAAAAqf//AAAAAAAAAAAAAAAAAADf///fAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////eLDwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAEAAAAAAAAAAAAAAQAAAAAFREREyLq6uv/CwsL7wcHB/cTExP3Y2Nj9eXl5/UZGRv1gYGD9YGBg/WVlZf1ra2v9c3Nz/Xp6ev2Dg4P9jY2N+peXl/+0tLR1rq6uAAPHx8cAAAABq6urAAAAAAAAAAAAA6qqqgPj4+MAADzFxcWvzs7O+rm5uf20tLT9srKy/bCwsP2wsLD9srKy/ba2tv23t7f9urq6/MHBwfrLy8v60tLS/snJyf+4uLj/lpaW43x8fKlra2tfZWVlI1xcXARVVVUAAAAAHJiYmGCgoKCnp6en462trf62trb+vb29/729vfisrKymk5OTNnZ2dgAAAALV1dUDcnJyAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAM//5eb/zgAAABfZ///////0UAAAAAAAAAAAAAAn/////ycAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACja////4pNIKAsLJ0eT4////9knAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAABAAAAAAAAAAPHx8cAZbKysv/AwMD6wMDA/cLCwv3U1NT9n5+f/T4+Pv1VVVX9YWFh/WVlZf1sbGz9c3Nz/Xx8fP2Dg4P9i4uL+5WVlf+qqqrTs7OzC2xsbAABq6urAAAAAaurqwGrq6sAAAABq6urAAAB////A////wAAN8rKyrHa2tr939/f/8zMzP22trb9tLS0/bOzs/20tLT9tbW1/be3t/26urr8w8PD+czMzP3Hx8f/s7Oz/5WVlel5eXmfbGxsSmhoaA1cXFwAAAAAABV+fn5gmpqatKampvGrq6v/srKy/7a2tv65ubn/sbGx+ZWVlZ+Dg4Mlb29vAAGrq6sC1dXVBICAgAGrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASEhAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAb5/7W2//kGAABG/////////5sAAAAAAAAAAAAAcP////9vAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEHv///jYwMAAAAAAAAAAARk5P//7z8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAQAAAAEAAAABAAAAAAAAAAGrq6sAEZycnNu6urr/wsLC+8HBwf3Ozs79vLy8/UtLS/1DQ0P9XV1d/WdnZ/1ra2v9c3Nz/Xt7e/2Dg4P9i4uL/ZWVlfqhoaH/t7e3XKioqAADx8fHAAAAAAABq6urAaurqwAAAAAD////Av///wAo1dXVpd/f3/vn5+f/6+vr/M/Pz/m8vLz9vLy8/bu7u/25ubn9uLi4/b29vfvGxsb6x8fH/bm5uf+ioqL6fX19um1tbWBra2sVaWlpAAAB////AqurqwADVVVVPZGRkZSioqLmo6Oj/6ysrP6tra3/r6+v97KysvqhoaH/i4uLu3d3dzdtbW0AAALV1dUDcnJyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9JAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAw//+Ehf//LwAABISq4v//qp8hAAAAAAAAAAAAALf//Pz/twAAAAAAAAAAAAAAAAAAAAAAAAAAACjv//+vDAAAAAAAMTEAAAAAAA2x///vJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAAAAAAADx8fHAHm1tbX/wsLC+r+/v/3Gxsb90NDQ/V9fX/0/Pz/9TExM/WZmZv1sbGz9cnJy/Xp6ev2Dg4P9ioqK/ZWVlfqfn5//t7e3u7S0tAAB////AAAAAAABq6urAAAAAAL///8D4+PjABLGxsaK5eXl9O/v7//x8fH86urq+tjY2PzFxcX9w8PD/b+/v/2+vr79xMTE+8rKyvrFxcX+ra2t/5OTk+t5eXmUc3NzMXNzcwAAAAaOjo4EgICAAAhra2talJSUxqCgoP2oqKj/rKys/qqqqvurq6v5ra2t+ZeXl/9/f3/ucHBwZW5ubgAAA3JycgNycnIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYf//VVb//2AAAAAAAKn//wAAAAAAAAAAAAAAAAj1/8XG//YJAAAAAAAAAAAAAAAAAAAAAAAAABDa//+RAgAAAAAAMP39MAAAAAAAApH//9kPAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAQAAAAAAAAAAAAABq6urACCioqLpvLy8/8HBwfzAwMD91dXV/YCAgP1AQED9RUVF/VFRUf1vb2/9cnJy/Xp6ev2CgoL9ioqK/ZSUlP2enp79q6ur/bi4uD6oqKgAAqurqwAAAAABq6urAAAAAaurqwP///8AAFne3t7e7+/v//j4+Pzw8PD67e3t/OLi4v3MzMz9ycnJ/cfHx/3Ly8v80NDQ+sHBwf2jo6P/jo6O5X19fXt+fn4ZhYWFAAH///8Bq6urBoCAgASAgIAABoCAgGGbm5vUn5+f/6ioqP+qqqr8pKSk+aqqqvurq6v8lZWV+m9vb/9lZWXEampqJHd3dwADcnJyA3JycgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJD//yQl//+PAAAAAACC/9gAAAAAAAAAAAAAAABI//9+f///RwAAAAAAAAAAAAAAAAAAAAAAAACN//+vAgAAAAAAAFX//1UAAAAAAAACsf//igAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAAAAAAAAAAAA8fHxwCStra2/8PDw/nAwMD9z8/P/aSkpP1DQ0P9R0dH/URERP1fX1/9dnZ2/Xp6ev2CgoL9ioqK/ZOTk/2dnZ36qKio/7u7u6Gzs7MAAtXV1QAAAAAAAAAAA8fHxwP///8AJtbW1rPo6Oj/9/f3/fb29vru7u787+/v/enp6f3V1dX90NDQ/dfX1/zX19f6wcHB/ZycnP+IiIjlgoKCdYWFhRKXl5cAAaurqwNycnIDcnJyA8fHxwAAS56entChoaH/q6ur/qampvuenp76oaGh/Kqqqv2ampr8bW1t+1FRUf9gYGCYcHBwCICAgAADq6urAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADB//MCAvL/wAAAAAAABEkWAAAAAAAAAAAAAAAAj///Njf//44AAAAAAAAAAAAAAAAAAAAAAAAf+P/jDAAAAAAAAABV//9VAAAAAAAAAA3l//ceAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAAAAAqurqwAtpqam8729vf+/v7/8y8vL/b29vf1OTk79RUVF/UdHR/1HR0f9bGxs/Xt7e/2BgYH9ioqK/ZKSkv2ampr8pKSk/7S0tOy6urojmpqaAAJVVVUAAAAAAAABq6urBKqqqgAFiYmJdN7e3vLt7e3/9fX1+vDw8Pvu7u797+/v/urq6v3c3Nz94eHh/eDg4PrExMT7l5eX/4qKiu6Hh4eAiIiIEpeXlwABq6urA6urqwJVVVUC1dXVA8fHxwAnp6ensqenp/+rq6v+qamp+p+fn/qdnZ39pKSk/Z6env12dnb7TU1N/E5OTv5lZWVzb29vAANycnICq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB7//EAADE/+8BAAAAAAAAAAAAAAAAAAAAAAAAANf/6wIC6v/WAAAAAAAAAAAAAAAAAAAAAAAAk///YgAAAAAAAAAAVf//VQAAAAAAAAAAZf//kQAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAABAAAAAAAAAALV1dUApLa2tv/FxcX6w8PD/c7Ozv1oaGj9QkJC/UlJSf1HR0f9T09P/Xh4eP2BgYH9iIiI/ZGRkf2ZmZn9oqKi+a2trf+9vb2Brq6uAAPHx8cAAAABq6urAAAC1dXVA+Pj4wAwwsLCwuDg4P/v7+/87Ozs+urq6v3s7Oz97e3t/e7u7v3r6+v94uLi+8PDw/qTk5P/iYmJ+YuLi5eNjY0djY2NAAGrq6sDq6urAaurqwAD4+PjAAXMzMxyvr6+8rGxsf+srKz7paWl+56env2goKD9pKSk/YWFhf1PT0/8QEBA/05OTvZiYmJVbm5uAASAgIABq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABYv//jQAAjf//YQEAAAAAAAAAAAAAAAAAAAAAAB3//6UAAKb//x8AAAAAAAAAAAAAAAAAAAAAAeP/4gMAAAAAAAAAAFX//1UAAAAAAAAAAATk/+IBAAAAAAAAAAAAAAAAAAAAAAABAAAAAAABAAAAAQAAAAEAAAABAAAAAAAAAAKrq6sAPaenp/2+vr79wsLC/NLS0v2Hh4f9QEBA/UlJSf1ISEj9SEhI/VlZWf2CgoL9h4eH/Y+Pj/2YmJj9oKCg+6qqqv+6urraurq6EoCAgAABq6urAAAAAAADx8fHAAGrq6tw0tLS9t/f3//m5ub64eHh/OXl5f3n5+f96urq/fT09P3r6+v8xsbG+paWlv2FhYX/jIyMwY2NjTeQkJAAAaurqwOrq6sCVVVVAAH///8E1dXVACjHx8fExMTE/7m5ufyrq6v6p6en/aSkpP2pqan9mJiY/WNjY/05OTn8PDw8/0dHR/FWVlZJZWVlAARVVVUBq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAUwYJDA7////C8AADH8///vwJBgMAUAAAAAAAAAAAAAAABn//9eAABf//9nAAAAAAAAAAAAAAAAAAAAADX//5EAAAAAAAAAAABV//9VAAAAAAAAAAAAlP//MgAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAEAAAABAAAAAQAAAAAAAAAB////ALS5ubn/xsbG+87Ozv2np6f9RUVF/UhISP1ISEj9S0tL/UpKSv1qamr9jo6O/Y+Pj/2Wlpb9n5+f/aioqPqysrL/wMDAXa+vrwADx8fHAAAAAAGrq6sD4+PjABvAwMCz0NDQ/97e3vzb29v629vb/d3d3f3g4OD97e3t/e7u7v3Ly8v7k5OT+n5+fv+Ojo7mkZGRXpCQkAJVVVUAA6urqwJVVVUAAALV1dUD4+PjAGLV1dXyysrK/7m5ufqrq6v8qKio/aqqqv2srKz9fn5+/T09Pf0tLS39OTk5+kBAQP9QUFBlYmJiAAZVVVUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAvmM75/////////G4AAAAAbvz////////5zpguAAAAAAAAAAAAsf/+GAAAGP7/rgAAAAAAAAAAAAAAAAAAAABq//9IAAAAAAAAAAAAVf//VQAAAAAAAAAAAEr//2kAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAABAAAAAAAAAAADx8fHAEqurq7/wsLC/MvLy/2+vr79VVVV/UhISP1KSkr9S0tL/U9PT/1NTU39e3t7/ZaWlv2VlZX9nZ2d/aampvqwsLD/vb29wLi4uAEAAAAAAAAAAALV1dUC////AFLCwsLozs7O/9bW1vrS0tL809PT/dfX1/3k5OT96Ojo/cnJyf2Xl5f6gICA/oWFhf2RkZGhjY2NGoaGhgADcnJyA3JycgAAAAPj4+MACb29vZjS0tL/y8vL/La2tvqwsLD9rq6u/aysrP2goKD9Wlpa/SsrK/00NDT9QEBA/UdHR/pPT0//XV1dpXFxcQACVVVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARKVVVVVVVVVY7//45VVVVVVVVVSgQAAAAAAAAv9v////////LEjS8AAAAAAAAwjcTy////////9i4AAARKVVVVf/z/xgAAAADO//EFAAAAAAAADUBVVVVKBAAAhP//JAAAAAAAAAAAAFX//1UAAAAAAAAAAAAn//+CAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAABAAAAAQAAAAAAAAAAAAQqKirGurq6/8fHx/vPz8/9cnJy/UhISP1OTk79TU1N/U5OTv1SUlL9WFhY/YqKiv2bm5v9nJyc/aSkpPyvr6/8t7e3/729vUShoaEAA46OjgAAAaurqwPj4+MACaqqqpfCwsL/0NDQ/c7OzvvLy8v9zs7O/dra2v7h4eH+x8fH/ZaWlvx+fn77goKC/5OTk+OQkJBKjY2NAAJVVVUDq6urAAAAAAH///8AHdPT08Lb29v/zMzM+rq6uvy2trb9rq6u/aOjo/2AgID9SEhI/Tw8PP1FRUX9S0tL/UxMTP1RUVH8V1dX/V1dXf5wcHBAfX19AAKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACC//////////////////////////+CAAAAAAAAlP//5raGVSUCAAAAAAAAAAAAAAAAAiVVhrbm//+TAACC/////////UkAAAAAhv//PwAAAAAAYu///////4IAAJ7//wwAAAAAAAAAAABV///FPQAAAAAAAAAADP//nAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAA8fHxwBXs7Oz/8XFxfvR0dH9kpKS/UpKSv1QUFD9T09P/VFRUf1TU1P9VFRU/WJiYv2ampr9n5+f/aWlpf2tra36s7Oz/8HBwaO0tLQAAtXV1QAAAn9/fwSqqqoAMLq6us7FxcX/zc3N+sjIyPvJycn90tLS/dvb2/3FxcX9l5eX/Xh4ePp7e3v8ioqK/5iYmKaPj48Xfn5+AASAgIACVVVVAAAAAAH///8AK+Dg4Nra2tr/ycnJ+aurq/yXl5f9fn5+/WZmZv1TU1P9R0dH/UhISP1PT0/9T09P/VBQUP1TU1P9WVlZ/V9fX/plZWX/c3Nzun9/fwABq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgv//////////////////////////ggAAAAAAAJT//+a2hlUlAgAAAAAAAAAAAAAAAAIlVYa25v//kwAAgv//////7V8AAAAAAD///4YAAAAAS/7///////+CAACd//8NAAAAAAAAAAAAMP3///+9PQAAAAAAAA7//5sAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAQAAAAABAAAAAAAAAaurqwAHYWFhzbm5uf/Nzc37r6+v/VJSUv1SUlL9U1NT/VNTU/1WVlb9Wlpa/VxcXP1zc3P9pKSk/aWlpf2qqqr8srKy/7u7u/C+vr4pnJycAAKrq6sAAtXV1QLV1dUAZL+/v/PJycn/y8vL+sTExP3Ly8v91tbW/cfHx/2Wlpb9cXFx/XV1dfmAgID/kJCQ9JeXl2aPj48AAqurqwNycnIAAAAAAAAB////ALO8vLz/s7Oz+IqKiv14eHj9ZGRk/V5eXv1dXV39Wlpa/VpaWv1aWlr9WFhY/VpaWv1cXFz9Xl5e/WNjY/1oaGj9bm5u+3BwcP+Dg4NOj4+PAANycnIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARKVVVVVVVVVY7//45VVVVVVVVVSgQAAAAAAAAu9v////////LEjTEAAAAAAAAxjcTy////////9S0AAARKVVVVPwwAAAAAAAAF8f/OAAAAAMb//HxVVVVKBAAAhP//JgAAAAAAAAAAAAA7vf////+8IQAAAAAo//+BAAAAAAAAAAAAAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAAAAAAPHx8cAbK+vr//Jycn6x8fH/WhoaP1SUlL9V1dX/VdXV/1ZWVn9XFxc/WFhYf1hYWH9hoaG/aysrP2pqan9sLCw+ra2tv/ExMSAsrKyAAPHx8cBq6urBNXV1QATpaWlpMTExP/Nzc38xsbG+8fHx/3S0tL9y8vL/ZmZmf1tbW39a2tr/Hh4ePqAgID/lpaW05WVlTCDg4MABICAgAJVVVUAAAAAAAAAAqurqwBFgYGB/JCQkP2jo6P9oqKi/ZaWlv2Kior9gICA/Xl5ef1xcXH9bW1t/Wpqav1paWn9aWlp/Wpqav1sbGz9cHBw/XNzc/t4eHj/g4ODyIyMjAZVVVUAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAC6Yzvn////////8bgAAAABu/P////////nOly0AAAAAAAAAAAAAAAAAAAAAAK7//hgAABj+/7AAAAAAAAAAAGv//0kAAAAAAAAAAAAAAAA9vf///5sAAAAASv//aAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAAAAQAAAAEAAAABAAAAAQAAAAAAAAGrq6sAD4ODg9q8vLz/09PT+4SEhP1XV1f9W1tb/VlZWf1cXFz9X19f/WNjY/1paWn9aWlp/ZSUlP2urq79rq6u+7S0tP/AwMDavLy8EICAgAACq6urBNXV1QA0tbW11cjIyP/Nzc36x8fH/M/Pz/3Ozs79n5+f/WxsbP1jY2P9bm5u+3h4ePuEhIT/l5eXppGRkQ99fX0ABICAgAAAAAAAAAAAAAACq6urAJ2CgoL/hoaG+pSUlP2tra39pKSk/Zqamv2SkpL9iYmJ/YKCgv19fX39eXl5/XZ2dv11dXX9dnZ2/Xd3d/14eHj9fHx8+n5+fv+NjY1ikJCQAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAFMGCQwO////wwAAAx/P//78CQYDAFAAAAAAAAAAAAAAAAAAAAAAAAAABo//9eAABf//9mAAAAAAAAAAA0//+TAAAAAAAAAAAAAAAAAAA9u/NQAAAAAJb//zAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAGrq6sAAAADx8fHAHWxsbH/z8/P+qmpqf1gYGD9YWFh/V5eXv1eXl79YmJi/WhoaP1ra2v9b29v/XR0dP2jo6P9srKy/bOzs/q7u7v/xcXFZaqqqgAGqqqqAtXV1QBqwsLC98vLy//MzMz5zs7O/NLS0v2rq6v9bm5u/V5eXv1mZmb9cXFx+nh4eP2Hh4f+lJSUeZGRkQACq6urA3JycgAAAAAAAAAAAAAAAaurqwAcdHR05ICAgP91dXX7fX19/aGhof2srKz9oaGh/ZycnP2UlJT9jIyM/YeHh/2CgoL9f39//X19ff18fHz9fn5+/X9/f/uCgoL/ioqK0JSUlAiVlZUAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABYf//jQAAjf//YAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHf//pQAApv//HwAAAAAAAAAAAeP/4wQAAAAAAAAAAAAAAAAAAAAAAAAAAATk/+EBAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAEAAAAAAAABq6urAByMjIzlxcXF/8TExPxxcXH9Z2dn/WZmZv1lZWX9ZmZm/Wpqav1ubm79cXFx/XV1df2CgoL9rq6u/bS0tPq3t7f/xMTEwLe3twMAAAAE6urqABSlpaWpycnJ/9TU1PzT09P71tbW/bm5uf14eHj9WVlZ/V9fX/1qamr9cnJy+Xl5ef+MjIzvlJSUToqKigADq6urAaurqwAAAAAAAAAAAAAAAAADcnJyAGOCgoL/gICA+mtra/1qamr9jo6O/q6urv2pqan9oaGh/ZmZmf2Tk5P9jo6O/YiIiP2EhIT9goKC/YGBgf2CgoL9hYWF+omJif+YmJhslZWVAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHv/8QAAMT/7wEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADX/+sCAur/1gAAAAAAAAAAAACS//9kAAAAAAAAAAAAAAAAAAAAAAAAAABn//+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8fHxwCItbW1/9HR0fmOjo79cHBw/XBwcP1sbGz9bGxs/W9vb/1xcXH9dHR0/Xl5ef17e3v9kJCQ/bW1tf22trb9vr6+/b+/vz+enp4AADa4uLjYz8/P/9zc3Prb29v8yMjI/YqKiv1YWFj9WFhY/WJiYv1qamr8cXFx+Xt7e/+QkJDWkZGRL4ODgwAEgICAAQAAAAAAAAAAAAAAAAAAAAAAAAGrq6sAuH5+fv94eHj6ZGRk/V5eXv15eXn9pqam/aysrP2jo6P9np6e/ZiYmP2RkZH9jIyM/YmJif2Ghob9hoaG/YiIiPuLi4v/k5OT35iYmBV6enoAAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAytGGQAAAAAAwP/zAgLz/78AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAj///Njf//44AAAAAAAAAAAAAHvf/5Q0AAAAAAAAAAAAAAAAAAAAAAAAO5v/2HQAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAAAAAlVVVQAmkpKS78jIyP+tra38enp6/Xl5ef11dXX9c3Nz/XR0dP11dXX9eHh4/Xx8fP2BgYH9g4OD/Z+fn/27u7v6u7u7/8bGxqexsbEAAGnAwMD02NjY/+Pj4/nd3d39n5+f/VlZWf1QUFD9Wlpa/WNjY/1paWn8cnJy+X19ff+Wlpa3kpKSE319fQADq6urAAAAAAAAAAAAAAAAAaurqwGrq6sAAAACVVVVAC5zc3PxeXl5/2lpafxiYmL9V1dX/WNjY/2Tk5P9ra2t/aampv2fn5/9mZmZ/ZSUlP2QkJD9jIyM/YuLi/2MjIz9jo6O+pKSkv+goKB9mZmZAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAALND///6aCwAAAI///yUm//+OAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEj//35///9HAAAAAAAAAAAAAACL//+2AwAAAAAAAAAAAAAAAAAAAAACsv//iAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAALV1dUAmb6+vv/MzMz6iIiI/YKCgv1/f3/9fX19/Xx8fP18fHz9fX19/YCAgP2EhIT9h4eH/YqKiv2srKz8vr6+/8LCwvO/v78okZGRBFVVVaDNzc3/6Ojo/Orq6vrAwMD9bGxs/URERP1QUFD9W1tb/WFhYf1qamr7cnJy+n9/f/+WlpaYkJCQBWdnZwADcnJyAAAAAAGrq6sDjo6OAaurqwAAAAAAAAABq6urAAAAAANycnIAf3t7e/92dnb6YGBg/V9fX/1WVlb9U1NT/Xp6ev2oqKj9qqqq/Z+fn/2ampr9lpaW/ZKSkv2QkJD9j4+P/ZCQkPyTk5P/mZmZ6Z6enh6Li4sAAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAD+H//////5oAAABg//9WV///XwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAI9f/Fxv/2CQAAAAAAAAAAAAAAD9n//5ECAAAAAAAAAAAAAAAAAAACk///2A4AAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAKrq6sANKSkpPjIyMj+oKCg/IqKiv2IiIj9hoaG/YSEhP2CgoL9g4OD/YaGhv2IiIj9ioqK/Y2Njf2Tk5P9tra2+sHBwf/Jycl9p6enHqWlpdLY2Nj/8fHx+d7e3vyJiYn9R0dH/URERP1QUFD9Wlpa/WBgYP1sbGz7c3Nz/YKCgv+Tk5N3jo6OAANycnICVVVVAAAAAAAAAAAB////BMDAwANycnIBq6urAAAAAAAAAAABAAAAAApnZ2fOeHh4/21tbftgYGD9Wlpa/VZWVv1MTEz9ZGRk/Z2dnf2rq6v9oaGh/Z2dnf6YmJj9lJSU/ZOTk/2UlJT9lZWV+peXl/+np6eQnp6eAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASf//SQAAAAAAAAAAAAAAAAAAAG3//65k3v/+GAAAL///hYb//y4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALf//Pz/twAAAAAAAAAAAAAAAAAn7///sQ0AAAAAAAAAAAAAAAAOs///7iYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1dXVAKrFxcX/v7+/+pSUlP2RkZH9jo6O/Y2Njf2Li4v9i4uL/YyMjP2Ojo79j4+P/ZCQkP2Tk5P9n5+f+7+/v//KysrZsLCwdaqqqu/o6Oj/8vLy+q+vr/xYWFj9QEBA/UhISP1MTEz9WVlZ/WFhYf1sbGz6dXV1/4eHh/GVlZVSiYmJAASrq6sBq6urAAAAAAGrq6sAF5CQkEKqqqoOkpKSAAAAAAGrq6sDq6urA6urqwJVVVUAAAAAAANycnIARHx8fP52dnb8Y2Nj/FtbW/1WVlb9U1NT/UpKSv1QUFD9i4uL/aysrP2kpKT9np6e/Zqamv2YmJj9mJiY/ZmZmfybm5v/np6e8qOjoyuQkJAAAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASEhAQAAAAAAAAAAAAAAAAAAACb//8PAGX//0YAAAX4/7a3//kGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw/////28AAAAAAAAAAAAAAAAAAEDv///lZQQAAAAAAAAAAARn5v//7j8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1dXVAEK0tLT+w8PD/KGhof2bm5v9mJiY/ZaWlv2Wlpb9lJSU/ZSUlP2UlJT9lZWV/ZWVlf2Xl5f9m5ub/aqqqv3FxcX/v7+/5b6+vvP4+Pj/2tra+nd3d/1DQ0P9RERE/UtLS/1KSkr9U1NT/WRkZP1tbW35eHh4/4uLi92Tk5M1j4+PAASrq6sBAAAAAAAAAAABq6urAAdhYWGKtbW17MHBwbq3t7d0qqqqPaKiohWNjY0BAAAAAAAAAaurqwSrq6sDcnJyAlVVVQAAA3JycgCbenp6/3JycvpeXl79WVlZ/VJSUv1QUFD9SkpK/UZGRv15eXn9rKys/aWlpf2enp79nJyc/Zubm/2cnJz9nZ2d+p6env+rq6udoKCgAAOrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///ZRCx//8pAAAAzv/m5v/OAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ/////8nAAAAAAAAAAAAAAAAAAAAJ9n////jlUkoDAwoSpbk////2CYAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAf///wC8wsLC/7a2tvqjo6P9o6Oj/Z+fn/2enp79np6e/Z2dnf2cnJz9m5ub/Zubm/2cnJz9np6e/aKiov2zs7P9xMTE/d3d3f7z8/P8p6en/ExMTP1AQED9SEhI/UpKSv1MTEz9UlJS/WNjY/xtbW34d3d3/5GRkciQkJAchoaGAAOrq6sAAAAAAAAAAAAB////AFnAwMDzysrK/8jIyP23t7fpra2tu6mpqX+hoaFInJycGIqKigAAAAACVVVVA6urqwSAgIAAF3d3d990dHT/Z2dn+15eXv1UVFT9T09P/U1NTf1JSUn9QUFB/Wpqav2lpaX9pqam/Z6env2enp79np6e/Z6envygoKD9oqKi+6WlpTuTk5MAAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACz5///////NAgAAAJj/////mAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADf///fAAAAAAAAAAAAAAAAAAAAAAAPivf////////////////2iA4AAAAAAAAAAAAAAAAAAAAAAAABAAAAAQAAAAAAAAAAA8fHxwBWtra2/729vfunp6f9qKio/aenp/2mpqb9paWl/aWlpf2kpKT9oqKi/aKiov2ioqL9o6Oj/aSkpP2lpaX9vb29/eTk5P3T09P8bm5u/D8/P/1DQ0P9SkpK/UtLS/1OTk79UVFR/WBgYPxxcXH7eXl5/5CQkKaOjo4NdnZ2AAOrq6sAAAAAAAAAAAAAAaurqwPj4+MAH62trbXMzMz/0NDQ/r+/v/+zs7P/sLCw/qqqqu2jo6PAnJycgpWVlUmNjY0Yh4eHAAAAA3JycgBddXV1/3R0dPtgYGD9WFhY/VNTU/1OTk79SkpK/UlJSf0/Pz/9W1tb/aCgoP2pqan9oKCg/aCgoP2hoaH9oaGh+qOjo/+srKywpKSkAAKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZ/n////gKgAAAAAv9v//9S0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAhP//ggAAAAAAAAAAAAAAAAAAAAAAAAAekeL//////////+GQHQAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAaurqwAIX19fzb29vf+vr6/7qKio/aurq/2qqqr9qamp/ampqf2oqKj9qKio/aenp/2np6f9p6en/aioqP2mpqb9rKys/dHR0f2enp79SEhI/UBAQP1ISEj9SEhI/UtLS/1RUVH9VVVV/VxcXPtvb2/8gICA/5GRkYiKiooAAaurqwKrq6sAAAAAAAAAAAAAAAAAA8fHxwABq6urcsrKyvbU1NT/yMjI9rS0tPqurq7/rKys/6urq/6ioqL/k5OT7YaGhryDg4OBfn5+QYKCgg56enoAAKl0dHT/a2tr+lxcXP1YWFj9UVFR/UxMTP1JSUn9SkpK/UNDQ/1YWFj9nJyc/aqqqv2ioqL9o6Oj/aSkpP2kpKT8pqam/6mpqUaampoAA3JycgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAsfptrDQAAAAAAAC2Uki0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAV9cQkAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnp2BaTIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cAZL6+vv+5ubn6qamp/bCwsP2vr6/9rq6u/a6urv2tra39rKys/aysrP2rq6v9qqqq/aqqqv2pqan9s7Oz/aioqP1jY2P9Pj4+/UVFRf1KSkr9SkpK/U5OTv1TU1P9WVlZ/V9fX/psbGz/gYGB94yMjF6Hh4cAA6urqwGrq6sAAAAAAAAAAAAAAAAAAAAC1dXVA+Pj4wAtvb29wtTU1P/T09P7vb29+LCwsPqrq6v5paWl/JeXl/+Li4v/hYWF/4CAgP14eHjkc3Nzr3JycmJycnJRZWVl8m5ubv9kZGT8W1tb/VdXV/1RUVH9TU1N/UtLS/1LS0v9RUVF/VNTU/2YmJj9q6ur/qSkpP2mpqb9pqam+qenp/+srKzCpaWlAwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sAEJ+fn9m9vb3/rq6u+7Gxsf23t7f9tbW1/bS0tP2zs7P9srKy/bGxsf2wsLD9rq6u/a2trf2ysrL9urq6/YyMjP1LS0v9Pj4+/UdHR/1KSkr9TExM/VFRUf1WVlb9XV1d/GRkZPlsbGz/iYmJ5IyMjDyBgYEABKurqwGrq6sAAAAAAAAAAAAAAAAAAAAAAAAD4+PjAAeRkZF3zs7O8NjY2P/Ly8v6srKy+6urq/2mpqb8nJyc+o+Pj/qCgoL8eHh4/3Jycv9wcHD/bGxs9GNjY/VmZmb+aWlp/GNjY/1cXFz9V1dX/VNTU/1PT0/9TU1N/UxMTP1HR0f9U1NT/ZiYmP2rq6v+paWl/aenp/2np6f6qKio/6ysrFuenp4AA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAADx8fHAHq5ubn/uLi4+q+vr/29vb39vLy8/bq6uv25ubn9ubm5/be3t/21tbX9tLS0/bKysv27u7v9s7Oz/Wlpaf0+Pj79RUVF/UtLS/1LS0v9T09P/VNTU/1bW1v8YmJi+mdnZ/txcXH/jIyMyYmJiSCAgIAAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cD4+PjACXDw8Ow09PT/9TU1P3AwMD5ra2t/Kmpqf2hoaH9lpaW/YmJift+fn76dXV1+m1tbf5mZmb+YGBg/WNjY/1mZmb9Y2Nj/VxcXP1ZWVn9VFRU/VFRUf1PT0/9T09P/UpKSv1TU1P9mJiY/aurq/6mpqb9qKio+6ioqP+srKzRp6enC3R0dAABq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHSYOenoJIBwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACVoyLVAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urABempqbivb29/7S0tPy/v7/9xcXF/cHBwf2+vr79vr6+/by8vP28vLz9ubm5/bu7u/3BwcH9nZ2d/VVVVf1CQkL9SkpK/UxMTP1PT0/9U1NT/VlZWf1fX1/5ZWVl/HFxcf+EhIT3hISEkoODgw9ycnIAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwPj4+MAAFXR0dHa1tbW/87Ozvy2trb6qamp/aWlpf2cnJz9j4+P/YSEhP18fHz8dnZ2/W9vb/1paWn9ZmZm/WVlZf1jY2P9X19f/VtbW/1WVlb9U1NT/VBQUP1QUFD9S0tL/VhYWP2bm5v9rKys/aampv2oqKj6qKio/62trXKioqIAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAmUlVVVVVVVTsEAAAAAAQ8VVVVVVVVUiYAAAAAAAAAAAAAAAAAAAl37v///////+12CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAXyf/////IFgAAAAAAAAAAAAAAAAAAAAMrUlVVVVVSMgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8fHxwCCu7u7/7y8vPq7u7v9y8vL/cnJyf3Gxsb9w8PD/cLCwv3AwMD9vb29/cXFxf7CwsL9f39//UhISP1LS0v9UFBQ/VFRUf1VVVX9W1tb/V9fX/pnZ2f7c3Nz/4KCgvyCgoKue3t7L3Z2dgACq6urAqurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAtXV1QPj4+MAELCwsIbQ0ND00dHR/8TExPuvr6/6qKio/aKiov2YmJj9jo6O/YSEhP19fX39eHh4/XJycv1sbGz9aWlp/WVlZf1hYWH9XV1d/VlZWf1VVVX9UlJS/VNTU/1PT0/9XV1d/Z+fn/2srKz9p6en+6mpqf+tra3iqqqqFoyMjAABq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACD/v//////////yQwAAA3K///////////+ggAAAAAAAAAAAAAAABvL/////////////9AeAAAAAAAAAAAAAAAAAAAAAAAAAAABvf///////7sAAAAAAAAAAAAAAAAAACzQ///////////MJAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAlVVVQAkqqqq7r6+vv+8vLz8zc3N/dDQ0P3Nzc39ysrK/cjIyP3Hx8f9xMTE/c3Nzf22trb9aWlp/U5OTv1TU1P9VFRU/VdXV/1eXl79Y2Nj+mlpaftxcXH/hISE/oGBgbR1dXU6YWFhAAADq6urAaurqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urA+Pj4wL///8AKL6+vqzPz8//zs7O/76+vvqsrKz7pqam/aCgoP2Wlpb9jY2N/YWFhf1+fn79d3d3/XNzc/1tbW39aWlp/WVlZf1hYWH9W1tb/VlZWf1YWFj9V1dX/VJSUv1jY2P9oqKi/aysrP2pqan6qqqq/7CwsIKoqKgAA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAm/v////////////95AAB6//////////////4lAAAAAAAAAAAAABbg///ugjMMDDSD8P//3hUAAAAAAAAAAAAAAAAAAAAAAAAALv//xyQkyP//LAAAAAAAAAAAAAAAAA/i/////////////9wOAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cAkr+/v//BwcH5y8vL/dra2v3U1NT90dHR/c/Pz/3Ly8v9zc3N/dXV1f2mpqb9Xl5e/VZWVv1dXV39Xl5e/WFhYf1lZWX6bGxs+3d3d/+IiIj/gYGBvm9vb0RQUFAAAANycnIDcnJyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urA+Pj4wH///8ASMXFxcfOzs7/zMzM/rq6uvqqqqr7paWl/aCgoP2Wlpb9jIyM/YWFhf1/f3/9eXl5/XR0dP1ubm79aWlp/WNjY/1gYGD9XV1d/VpaWv1bW1v9VlZW/Wtra/2oqKj9ra2t/Kqqqv+wsLDtrq6uJJeXlwACVVVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAUv//jVVVVVVVVf//pwAAp///VVVVVVVVjf//UgAAAAAAAAAAAAG///+/FAAAAAAAABbB//+7AAAAAAAAAAAAAAAAAAAAAAAAAHb//0QAAET//3QAAAAAAAAAAAAAAABt//+uWFVVVVVYu///nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALV1dUAL6ysrPTAwMD+xMTE/Nzc3P3c3Nz92NjY/dfX1/3T09P91tbW/dfX1/2UlJT9X19f/WFhYf1lZWX9ZWVl/Wlpafpvb2/7eHh4/4eHh/+Dg4PEbm5uR1BQUAIAAAAAAqurqwNycnIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADjo6OAv///wADq6urVMfHx9bNzc3/y8vL/ri4uPqqqqr7pqam/p+fn/2Xl5f9j4+P/YiIiP2CgoL9e3t7/XR0dP1ubm79aGho/WNjY/1gYGD9X19f/WBgYP1bW1v9dHR0/aysrP2urq76sLCw/7a2tpitra0AA8fHxwAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAAABR///KCQAAAAAAAAAACcz//04AAAAAAAAAAAAAAAAqa31GCSzi//gLAAAN+f/gKwlHfWwqAAAAAAAAnv//DAAAAAAAAA7g//6JVVVVVVVVVVVVVVIqAwAAAAAAAAAAAAAAAAAAAAAC1dXVAKfBwcH/xsbG+tfX1/3k5OT93t7e/dzc3P3Z2dn94uLi/dPT0/2Kior9Z2dn/WxsbP1ubm79b29v+nNzc/p7e3v+iYmJ/4eHh8htbW1PU1NTAwAAAAACq6urA3JycgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADx8fHAv///wAKqqqqZcnJydfMzMz/yMjI/ri4uPqqqqr6p6en/aKiov2ampr9kJCQ/YiIiP2BgYH9enp6/XR0dP1tbW39aGho/WVlZf1jY2P9ZGRk/WBgYP2AgID9s7Oz/LOzs/60tLT2s7OzMqCgoAACq6urAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAAAAwP/8KwAAAAAAAAAAAAAt/P+9AAAAAAAAAAAAAAGT/f////////+SAAAAAJT//////////ZMBAAAAAKn//wAAAAAAAAAAQfv//////////////////88rAAAAAAAAAAAAAAAAAAAC1dXVADe+vr78xsbG/c7Ozvzo6Oj95OTk/eLi4v3g4OD96Ojo/cnJyf2EhIT9dHR0/Xd3d/12dnb7d3d3+oCAgP6NjY3/ioqK0nJyclpZWVkEAAAAAAKrq6sDOTk5AQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAGrq6sD4+PjAf///wAJl5eXZ8XFxdnMzMz/ycnJ/rq6uvuqqqr6p6en/aGhof2ampr9kJCQ/YaGhv2AgID9enp6/XNzc/1ubm79ampq/Wlpaf1ra2v9Z2dn/YyMjP24uLj6tLS0/7q6uq+vr68AAtXV1QAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAAAAAAEvv/uAAAAAAAAAAAAAAAALr/+xAAAAAAAAAAAAB9//////////+2CAAAAAAJt///////////fgAAAACp//8AAAAAAAAAAABT7P//////////////////4A4AAAAAAAAAAAAAAAAAAtXV1QCsxcXF/83Nzfrj4+P96urq/ebm5v3l5eX97u7u/b6+vv2BgYH9f39//YGBgfuBgYH6hISE/pKSkv+QkJDXeHh4XltbWwYAAAAAAlVVVQNycnIBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGrq6sD4+PjAf///wAIqqqqW8zMzM/Nzc3/yMjI/7i4uPyrq6v5qKio/aKiov2YmJj9j4+P/YeHh/2AgID9eXl5/XV1df1xcXH9cHBw/XBwcP1vb2/9mpqa/bu7u/u3t7f/urq6SKenpwADcnJyAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAADf//3UAAAAAAAAAAAAAAAB3//82AAAAAAAAAAAH7//tTjF3pZlPAgAAAAAAAAJQmaV3ME7s/+4HAAAAqf//AAAAAAAAAAAAAAhAVVVVVVVVVVVVVViv//9sAAAAAAAAAAAAAAAAA46OjgBFvLy8/8rKyv3Z2dn97+/v/enp6f3r6+v97u7u/bm5uf2Kior9iIiI/IqKivqNjY39l5eX/5eXl91+fn5qZGRkCjMzMwACVVVVA3JycgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAEAAAAD4+PjAf///wAFiYmJVcbGxsLIyMj9xsbG/7q6uv2srKz5p6en/KGhof2YmJj9kJCQ/YiIiP2BgYH9e3t7/Xh4eP12dnb9dnZ2/Xd3d/2kpKT6vr6+/76+vr2zs7MAAaurqwAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAABQ//9aAAAAAAAAAAAAAAAAWv//TwAAAAAAAAAANf//fAAAAAAAAAAAGkpKGQAAAAAAAAAAfP//MwAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADf//ngAAAAAAAAAAAAAAAAH///8AvcjIyP/T09P77e3t/e3t7f3w8PD96+vr/bS0tP2VlZX9k5OT+5SUlP2enp7/pKSk6ImJiXZtbW0NNDQ0AAJVVVUDcnJyAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAGrq6sE1dXVAtXV1QAAQcDAwLHDw8P5wsLC/7u7u/6srKz6pqam+6Kiov2ampr9kZGR/YiIiP2CgoL9fn5+/X19ff18fHz9gICA/bCwsPvAwMD/v7+/W6enpwADx8fHAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAAAAAAX///SwAAAAAAAAAAAAAAAE3//10AAAAAAAAAAC7//4oAAAAAAAARov7///6vGgAAAAAAAIr//y0AAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAAAOOjo4AScHBwf/S0tL84+Pj/fHx8f339/f95+fn/a6urv2dnZ36np6e/KOjo/+urq7vlJSUhHp6ehdRUVEAAaurqwOrq6sBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD4+PjAtXV1QAALsDAwJPGxsbuwsLC/7u7u/6urq76qKio+qOjo/2bm5v9kZGR/YmJif2EhIT9hISE/YGBgf2Li4v7uLi4/8HBwdC1tbUJXl5eAAGrq6sAAAAAAAAAAAAAAAAAAAAAADv//////////////44AAJD//////////////zkAAAAAAAAAAGv//0AAAAAAAAAAAAAAAABC//9pAAAAAAAAAAAE4//6UwAAAAAR3////////+AQAAAAAFT5/+IEAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAAAAAAAAgAAAMDPz8//39/f+/Hx8f36+vr94+Pj/a6urvqlpaX7q6ur/7GxsfahoaGbhYWFH2NjYwABq6urA6urqwEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAABAAAAAAAAAAAAAAADx8fHA8fHxwGrq6sAHbi4uIHAwMDewcHB/7y8vP+wsLD8qKio+qGhofycnJz9k5OT/YyMjP2Kior9h4eH/peXl/u8vLz/wsLCaa2trQADx8fHAAAAAAAAAAAAAAAAAAAAAAAEyf////////////YrAAAs9////////////8gEAAAAAAAAAACK//8lAAAAAAAAAAAAAAAAKP//hwAAAAAAAAAAAF/+//w6AAAAov//0WZnzP//oQAAADv8//5eAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAAD4+PjAFvJycn/29vb++vr6/39/f393t7e+62trfqsrKz/t7e3/a6urq+UlJQuc3NzAAGrq6sDq6urAlVVVQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADx8fHA8fHxwGrq6sAC7m5uV7CwsLJwMDA/rq6uv+ysrL8qamp+qOjo/ycnJz9lZWV/ZKSkv2Ojo78oaGh/8PDw927u7sTh4eHAAGrq6sAAAAAAAAAAAAAAAAAAAAAAAx5p6qqqqqqqpArAAAAACyQqqqqqqqqp3kMAAAAAAAAAAAAtv/7BgAAAAAAAAAAAAAAAAf7/7QAAAAAAAAAAAAAbv//uQAAGv7/0ggAAAjT//0ZAAC7//9tAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAABq6urAAZycnLK0tLS/+np6fv+/v782dnZ+rGxsf64uLj/urq6xKCgoEKEhIQAAAOrq6sCVVVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACq6urBNXV1QGrq6sAA46OjkbAwMCvwMDA+Lq6uv+ysrL9qqqq+aSkpPuenp79mJiY/ZWVlfqrq6v/xcXFfbCwsAADx8fHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACPL/xwAAAAAAAAAAAAAAAAAAyf/wBwAAAAAAAAAAAADA//QAAEn//2YAAAAAaP//RwAA9f+/AAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAAAA+Pj4wBix8fH/+Tk5Pr6+vr62NjY/bi4uP+/v7/frq6uX5iYmAM5OTkAAqurqwKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABq6urA8fHxwH///8AADG2traft7e39Lm5uf+0tLT+qqqq+qSkpPugoKD8np6e/7m5uejAwMAejo6OAAGrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGD//34AAAAAAAAAAAAAAAAAAID//18AAAAAAAAAAAAAwP/0AABI//9nAAAAAGj//0cAAPX/vwAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAaurqwAOhoaG19ra2v/09PT61tbW/729ve63t7d6pKSkD3JycgACq6urA6urqwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAA8fHxwLV1dUAACCysrKEtLS05LW1tf+1tbX+ra2t+6ioqPelpaX/wcHBk7e3twADx8fHAAAAAAAAAAAAAAAAAAAAAA16p6qqqqqqqpAsAAAAACyQqqqqqqqqp3oMAAAAAAAAABHn//oeAAAAAAAAAAAAAAAAAAAg+v/nEAAAAAAAAAAAb///uQAAGv7/zAcAAAjT//0YAAC6//9uAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAPj4+MAZ9LS0v/u7u791dXV+Lu7u52tra0fjIyMAALV1dUDq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA46OjgPHx8cBq6urABKcnJxvra2t1bKysv+1tbX+rq6u/aysrPK7u7sqqKioAAKrq6sAAAAAAAAAAAAAAAAAAATK////////////9ywAACz3////////////yQQAAAAAAAOw//+GAAAAAAAAAAAAAAAAAAAAAIj//68DAAAAAAAAYf7//DkAAACw///TaGjU//+fAAAAOvz//l8AAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAH///8AEIqKitrk5OT/1tbWvLGxsTSkpKQAAf///wPHx8cBq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqurqwSVlZUBq6urAAdtbW1Tq6urwrGxsfqwsLD/tra2mri4uAAC1dXVAAAAAAAAAAAAAAAAAAA9//////////////+QAACR//////////////86AAAAAACT///aCQAAAAAAAAAAAAAAAAAAAAAK3P//jgAAAAAABOT/+VIAAAAAGuD////////eEAAAAABT+f/jBAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAD4+PjAIbLy8vtxcXFVpycnANVVVUAA8fHxwKrq6sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwPHx8cBq6urAAIAAAA/o6Ojqa2trfWysrI+oKCgAAKrq6sAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAf+//sKAAAAAAAAAAAAAAAAAAAAAAAACns//oeAAAAADD//4gAAAAAAAAQof3///2gEAAAAAAAAIr//y4AAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAABq6urAA+JiYlzrq6uGZOTkwADx8fHA3JycgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaurqwSVlZUC1dXVAAA2kJCQRY6OjgABq6urAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAOf//06qqqqqqqqqqqqqqqqqqqqqqqqqq0///OQAAAAA2//97AAAAAAAAAAAYSUgYAAAAAAAAAAB9//80AAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAADcnJyAqurqwAElZWVAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cC1dXVAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAABDo////////////////////////////////5w8AAAAAB+//7FExeaebUgIAAAAAAAACUpuneDFR7f/uBwAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAOOjo4Bq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANycnICVVVVAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAANsD7///////////////////////////7wDQAAAAAAAB+//////////+4CQAAAAAJuf//////////fgAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZL8/////////5UAAAAAlv/////////8kAEAAAAAkP//KAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAp//+PAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKWt7RQgp4P/5DAAADfn/3ygIRXtrKQAAAAAAAFD//+mtqqqqqqqqqqqqqqqqqqqqqqqqqqqt6v//TgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUv//jVVVVVVVVf//pgAAp///VVVVVVVVjf//UgAAAAAAAAAAAAAAAAAAA0gYAAAYSAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHT//0QAAEX//3MAAAAAAAAAAAAAAAAAs///////////////////////////////////sQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACb+/////////////3kAAHr//////////////iUAAAAAAAAAAAAAAAAAAHz/4SYm4f98AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAt///IJSXJ//8sAAAAAAAAAAAAAAAAAAV81Pz///////////////////////////zUegQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgf7//////////8gMAAAMyf///////////oAAAAAAAAAAAAAAAAAAAAB+////////fgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALv///////+6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAlUlVVVVVVVToEAAAAAAQ7VVVVVVVVUiQAAAAAAAAAAAAAAAAAAAAAB7n/////uAcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAWx//////GFQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADVpiYVAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJTi4tTAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8D////AAAAAAAAAAH///8C////A////wT///8E////A////wL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AAAH///8AAAAAAv///wT///8AAAAAAAAAAAP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56fh3A/BQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AN////z7///8AAf///wAC////Av///wAAAv///yf///9K////Uf///1D///9E////Jf///wH///8AAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T///////////GsOwAAAAAAAAAAAAAAAAAAGklVZIZYVVVVVVVVVVVVRxQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////A////wP///8E////BP///wP///8D////A////wH///8AAAAAAAAAAAAAAAP///8ANP//////////////Q////wH///8H////AAAu////iP///9L////4//////////////////////////T////Q////kv///y3///8AAAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAXMzMwv/v7+Svv7+0j7+/so////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////+9MAAAAAAAAAAAAAAMnP/////////////////////8iAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///wP///8AAAAAAAAAAAAAA////wH///8AAAAAAAAAAAAE////AE3//////////v///3D///8B////ADD///+i////9f/////////////////////////////////////////////////////////3////nP///xD///8AA////wAAAAAAAAAAAAAAAAAAAAAABv///3n8/Pza/f39/////////////////f39/cr9/f1a/Pz8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAjf398AAAAAAAAAAAAAB/7+/gAAAAAAAAAAAAAAAAV+1fz///////////////////////////zVfAUAAAAAAAAAACja////4pNIKAsLIkGDzf////drAAAAAAAAAAAAnP////////////////////////+xBgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAA////wBA/////v////////9m////AH7////4///////////////7////xf///4v///9j////UP///1H///9l////iP///9D////////////////////Y////Nv///wAD////AAAAAAAAAAAAAAAAAAAAGf7+/sn9/f3//////////////v7//f39//39/f///////////////5z9/f0AAAAAAAAAAAAAAAAAAAAAAAAAEv7+/pv+/v5z/Pr8Af///wAAAC/5+fku/v7+AAAAAf///3T8/Pya/f3+Ef///wAAAAAAAAAAAAG0//////////////////////////////////+zAAAAAAAAAEHv///jYwMAAAAAAAAAAAA8u////5cBAAAAAAAAGf7/3WFV///GVVVVVVVVVVVVZ+f//7EGAAAAAAAAAAAAAAAAAAAAAAaEhAQAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAD////AAAe////fP///8L////3////////////////////////////////////9////8L///98////Hv///wAAA////wAAAAAAAAP///8AQv//////////////af///4z///////////////////+p////MP///wAAAAAAAAAE////QP///77//////////////+////9Q////AAL///8AAAAAAAAAAAAAAAAACN/f3878/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/+/v7/////jvv7+wAAAAAAAAAAAAAAAAAAAAAAGv7+/tv9/f37/fz9Fv7+/gAAAACl/f39o/39/QAAAAAY9PT0/P39/dn9/f0Z9PT0AAAAAAAAAABR///oraqqqqqqqqqqqqqqqqqqqqqqqqqqren//1AAAAAAACjv//+vDAAAAAAAAAAjLgAAAABm9v//hAAAAAAAAEn//2EAAP//qQAAAAAAAAAAAAAn5f//sQYAAAAAAAAAAAAAAAAAAAax//9GAADx////////////////RgAAAAAAAAAD////ABf///+E////yv////n///////////////r////o////9f////X////o////+v//////////////+f///8r///+E////F////wAD////AAAAAAAD////AEL//////////f///+3////9//////////H///9Z////AAAB////BP///wT///8D////A////wT///8E////AAAD////hv/////////9////+v///03///8AA////wAAAAAAAAAAAAAAAHv8/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8//7+/v////80+vr6AAAAAAAAAAAAAAAAAAAAAKb7+/v/////hf39/QAP7u7uBv///wAK////8fz8/PD9/P0K////AAX///8O/v7+AIf9+/3/////o/39/QAAAAAAAAAAkP//JwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAo//+PAAAAABDa//+RAgAAAAAAAAB+/f9/AAAAADfz//9SAAAAAABV//9VAAD//6kAAAAAAAAAAAAAACXk//+2BwAAAAAAAAAAAAAAAAax///lFwAAnP7/////////////2RcAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yP///8j////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAA////wBC//////////3//////////f///8f///8a////AAAAAAAAAAAAAAAD////Af///wBr/////v////7////b////Df///wH///8B////AAAAAAAAAAAAAAn+/v7l/Pz8//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////nf39/QAAAAAAAAAAAAAAAAAAAAn+/v7p/fz8/////4b9/f0AHv///8r8/PxB/v7+V/z8/P//////////Vvz8/D76+vrH/Pz8Hf7+/gCJ+/v7/////+j8/PwI////AAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACM//+vAgAUtet/AAAA6L/A6AAAAAAARfv/4gsAAAAAVf//VQAA//+pAAAAAAAAAAAAAAAAJ+X//7EGAAAAAAAX2dknAAax///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////Av///4r//////////////+n///+w////Ov///wL///8AAAAAAAAAAAL///86////sP///+n//////////////4r///8C////A////wH///8AAAP///8AQP////3////8/////P////7///+u////jP///5b///+f////Wv///wAC////AAAAAAAAAAH///8F////AHf/////////+v///4L///8AA////wAAAAAAAAAAAAA4/v7+///////+/v7+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/////9b8/PwB////AAAAAAAAAAAAAAAAAAAI////6Pz8/P/////4/f39d/7+/gDC/Pz8/////+/8/Pz+/f39/v39/e78/Pz/////wPz8/AB5/Pz8+P7+/v/////m/Pz8B/7+/gAAAAAAAACp//8AAASEhQQAAFCeIwAAIZ5SAAAEhIUEAAD//6kAAAAf+P/jDAAAgOXA/i4AALLl5bMAAAAAAACQ//99AAAAAFX//1UAAPT/4qqqqqqqqqqqqoQEAAAn5f//iAAAAAAARv//5Syx///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE////AH//////////+v///8r///9H////AAAB////AAAT////QP///0D///8T////AAAB////AABH////yv////r/////////f////wAE////AAAE////AFD//////////v////////////////////////////////////////8X////AAL///8AAAAAAAAAAf///wT///8B////zv/////////m////Fv///wAB////AAAAAAAAAAAAVPv7+////////Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/////m/Pz8CP///wAAAAAAAAAAAAAAAAAAAJn9/f3///////////////+D/f394P39/f///////////vz8/P78/Pz//////////9/9/f2B/f39////////////////l/39/QAAAAAAAAAAqf//AABG//9JAADx/58AAJv/8wAARv//SQAA//+pAAAAk///YgAAAHblwP8rAAAVg4IUAAAAAAAAD+3/2wAAAABV//9VAACr////////////////RgAAACfn//wTAAAAAASw///8///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABb///+D////zP//////////////zP///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAv///wH///8h////2v////n////4////+f////f////1////8/////X///+y////CP///wH///8B////AAAAAAAAAAAE////AEv////9////9P///2////8ABP///wAAAAAAAAAAAEL7+/v///////39/f78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////1/38/QAAAAAAAAAAAAAAAAAAAAAQ////wf38/f////+K/f39uvz8/P/////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////t/38/Yv9/f3/////wP39/RDv7+8AAAAAAAAAAKn//wAAF9nbGAAAnPRTAABQ858AABfZ2xgAAP//qQAAAeP/4gMAAAATt+iAAAAAAAAAAAAAAAAAAACa//80AAAAVf//VQAAFKvz////////////2RcAAAAAaP//RwAAAAAABrH////lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD////ADL////5/////////+3///8y////AAT///8C////Af///xn///+0////8P////z///////////////z////w////tP///xj///8B////Av///wT///8AMv///+3/////////+f///zL///8AA////wAB////AAz///8i////H////x////8f////H////x////8e////AAAB////AAAAAAAAAAAAAf///wH///8H////3P////////+9////AAL///8AAAAAAABN+/v7hf7+/k/+/v4I////6/38/P/////+/Pz8//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8//39/f/////+/Pz8/////5D9/f0AXPz8/IT+/v5A//v/AAAAAAAAAAAB////E/7+/gAAABr19fV0/v7+oP/9///////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/f////+f/f39dfz8/Bf+8/4AAAAU8vLyAf///wAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAADT//5IAAAAAAAAAAAAAAAAAAAAAFLXrfwAASP//awAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAGsP/lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA////wL///+h//////////////9e////AAX///8AA////wB6////7f////D///+5////b////2////+5////8f///+v///+F////AAP///8ABf///wBe//////////////+i////Av///wP///8AAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAD////AJ/////9////2P///xv///8AAv///wAAAAB8/Pz8////////////////aPz8/G/8+vz//////fv7+/X8/Pz///////////78/Pz+/Pz8///////////0/Pv8//7+/vb9/f0Y9PT0l/v7+////////////////1/8/PwAAAAAAAAAAv///5b9/f3S/v7+kP7+/j/6+vq3/fz97v39/f////////////7+/v78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/+/v7//////////+79/f2v/Pz8Pvr6+pL+/f7T/v7+k/v7+wL///8AAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAABq//9IAAAAAAAAAAAAAAAAAAAAAIDlwP4uACL//4gAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAy////6/////P///+h////AAT///8AAf///wAb////0P////H///+0////Bf///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AAAH///8AN////z////8AAv///wL///8C////Av///wL///8B////AAAAAAAAAAAAAAAABP///wB2//////////r///86////AAP///8AAAAh9/f3/vz8/P/////X/fz85v7+/un8/PwG////2P39/f39/f0s+fn5j/79/fn9/f3+/f39//39/fL9/f1n/Pz8WP78/P////9m//z/Bf/////////Z/v7+4Pz7/P/////o/Pz8C/7+/gAAAAAAAAAp/v7++f39/f////////////////////+y/f39r/z8/P////////////39/f78/Pz+/Pz8//79/f//////////rf39/bj9/P3/////////////////////9/39/ST39/cAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAg///JgAAATgYAAAAAAAAAAAAAAB25cD/KwAI//+iAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAAc//////////r////IP///wH///8C////AAT///8AVP//////////////Vv///wAI////CP///wBX//////////////9b////AAT///8AAv///wH///8f////7////+7///9x////Af///wP///8ANP//////////////RP///wAD////AAAAAAAAAAAAAAAAAAAAAAT///8Aaf/////////+////Qv///wAD////AAAAUvv7+///////////Lv75+UT7+/uE/v39AD3+/v7/////N/7+/gCD/f39//////7+/f02+vr6AJf9+/vI/fz8AAT///+c/f39Hv///1P7+/v//////////y35+fkAAAAAAAAAAMz9/f2p/f39s/39/f//////////1f39/QA9/v7+q/79/fX9/f3+/f39/v39/fX9/f2q/f39O/7+/gDc/Pz8//////////+u/f39rvz8/Mf9/P0AAAAAAACp//8AAAAAAIL/2wAAMP39MwAA2P+GAAAAAAD//6kAAJ3//w0ABc3/9TMAAAAAAAAAAAAAE7fogAAAGP//lAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAADY///////////////9MAAAAK3/////////+P///yf///8B////Av///wAE////AFT//////////////1f///8ACP///wj///8AV///////////////XP///wAE////AAL///8B////H////+/////u////cf///wH///8D////AE3////+/////v///27///8ABP///wAAAAAAAAAAAAAAAAAAAAAE////AGr/////////+v///0D///8AA////wAAADr6+v7//////////6D9/f0AAAA0/v7+/P7+/un8/PyV/f393Pz8/P79/f3+/f39p/39/ZL9/f3/////qf39/QAAAAP///+2/f39//////r9/f0b9fX1AAAAAAAAAADj/fz8/////1n8/PyW/f39//////////+K+/v7Ef///1L7+/vs/f39///////////p/v39S/v7+w////+K/f39//////////+M/f39Yfz8/P/////a/fz8AAAAAAAAqf//AAAAAACC/9sAADD9/TMAANj/hgAAAAAA//+pAACd//8NAD3/29eSAAAAAAAAAAAAAAAAAAAAAFv//2wAAABV//9VAAAVrPT/////////////9KwUAABV//9VAAAAAAAAAAAAAAAAAAAAAAAA2P///////////////TAAAABD////7P////z///+j////AAT///8AAf///wAb////0/////D///+z////BP///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AA////wAz////8f////z///97////Af///wT///8AAAAAAAAAAAAAAAAAAAAABP///wCC/////P////H///8y////AAP///8AAAAE////y/z8/P//////////0f39/Zf9/f2s/Pz89vz8/P/9/f3////////////////+/Pz8/vz8/P////////////7+/v/////M/fz8h/39/Yf9/f3U/f39//////////+n/f39AAAAAAAAAABa/v7+7v39/df+/v7c/f39mf39/f/+/v7+/fz8//////n8/Pz/////4f38/fz8+/z4/Pz84/39/f/////3/Pz8///////9/f3//v39i/79/eT9/P3W/v7+7v39/VD///8AAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAhP//JgAM8db5XgAAAAAAAAAAAAAAAAAAAAfU//0fAAAAVf//VQAArP//////////////////qgAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAD////AKH//////////////17///8ABf///wAD////AIX////r////8v///73///9m////Z////7v////w////6////4X///8AA////wAF////AF7//////////////6L///8C////A////wL///8AG////+P////+////o////wAD////AAAAAAAAAAAAAAAAAAAAAAP///8Aq/////3////V////Ff///wAB////AAAAACT39/fZ/f39/////////////////////////////////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz////////////////////////////////P/fz9FfLy8gAAAAAAAAAF////u/z8/N7+/v5x/v7+SP7+/u/9/f3//v7+/////////////////////4z9/f25/fz9q/39/Zr9/f3///////////////////////7+/uX9/f1H/v7+df7+/uL+/f22/f39BP///wAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAGv//0kAADaVXwIAAAAAAAAAAAAAAAAAAAen//+jAAAAAFX//1UAAPT/4qqqqqqqqqqqqqri//MAAFX//1UAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAA////wH///8y////+f/////////t////Mv///wAE////Av///wH///8Y////tP////P////////////////////9////8P///7T///8Y////Af///wL///8E////ADL////t//////////n///8y////AAP///8AAf///wC5/////////+L///8N////Af///wH///8AAAAAAAAAAAAAAAAAAAH///8B////DP///+H/////////r////wAC////AAAAAAAAHf7+/of+/v7d/f399/39/e39/f2v/fz95P38/P/+/v7+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz9/f39vvz8/Nf9/f39/fz8/////+L+/f2H/f39Ef///wAAAAAAAAAAAAjf39+R/v39/////+n8/Pz3/Pz8/////+f8/PyM/v3+u/z8/P////////////39/f/+/v7//////////8P8/PyW/fv97/z8/P/////1/Pz86f39/f////+O/f39CN/f3wAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAA0//+UAAAAAAAAAAAAAAAAAAAAAAAAGFvU///kGQAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAAAAAAAAAAAAY/39MAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABj///94////zP////L////x////0P///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAAT///8Agv////3/////////Uv///wAE////AAAAAAAAAAAAAAAAAAAE////AEz////+////9v///23///8ABP///wAAAAAW/v7+rP39/eL+/v6g//3/Fv7+/h7///8L/v7+O/7+/vb9/f3///////////78/Pz+/Pz8/vz8/P78/Pz//////////678/PwAJf7+/iv+/v4j/v7+o/39/dj9/f2L/f39A////wAAAAAAAAAAAJ39/f3//////////6r9/f0W8/Pzu/38/Zr9/f1W/v7+wP39/ar9/f2o+/v9w/39/WT8/Pyk/f39qvz8/B/+/v62/f39//////////+X/f39AAAAAAAAAKn//wAAAACc/v////////////////6cAAAAAP//qQAAAeP/4wQAAAAAAAAAAAAAAELF+P/////////kMAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAAAAAAAAAAY/3//TAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8Af//////////6////yv///0f///8AAAH///8AABX///86////Ov///xT///8AAAH///8AAEf////K////+v////////9/////AAT///8AAAAC////ABn////m/////f///8r///8AA////wH///8AAAAAAAAAAAAAAAAB////A////wj////R/////f///+H///8U////AAH///8AAAAB////tPz8/P/////x/Pz8/////0z++/sAE/7+/uL9/f3//////fz8/O78/Pz+/f39//39/f78/P3+/fz89v38/f//////////e/z8/AAAe/z8/P/////8/fz9/////3z8/PwAAAAAAAAAAAAT8fHx9f39/f////+m/fv9AP////+k/f39AADD/f39vv39/QAAtf38/fv8+/wApf39/f/////x/f39Dv7+/gAAAAAAAACp//8AAAAA8f//////////////////8QAAAAD//6kAAACS//9kAAAAAAAAAAAAAEL7//////////2jGAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAABISEBgAAY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wL///+K///////////////p////sP///zr///8C////AAAAAAAAAAAC////Ov///7D////p//////////////+K////Av///wP///8B////AAAAAAP///8Ah///////////////g////wAF////Af///wAAAAAAAAAAAAAB////Bf///wCD//////////////+I////AAP///8AAAAAF/Pz8/r8/Pz/////Vf/8/xH///8H/v7+M////9f+/f3//////////4H9/f25/fz8/////////////v7+/////5T9/f3G/Pz8//////////+B/v3+A/+q/yL39/ck/v7+f/z8/P/////S/Pz8AAAAAAAAAAAAAC/+/v5p/v7++f38/Tz6+vrH/f39Mv7+/gAAvP39/bj9/P0AAEL+/v7B/f39Pvr6+vr9/f1t/v7+Lv75/gAAAAAAAAAAqf//AAAAAFCpqqqqqqqqqqqqqqqqqVAAAAAA//+pAAAAHvf/5Q0AAAAAAAAAAADG//64qqqpk20fAAAAAAAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAEb//7EGY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yL///8i////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAAAAC////Av///xX////k/////v////////9h////AAL///8D////AAAAAAAAAAAD////Av///wB4////+v////3////a////E////wH///8B////AAAAAA3+/v7t/Pz8/////8/9/Px1/Pz8ov39/fr9/f3//////////6X7+/sA2/z8/P/////D/fz92/z8/P////+X/f39G/X19eb9/f3//////////9D9/Pxt/v7+Wfz8/Nr8/Pz/////wP39/QAAAAAAAAAAAAAAALL9/f23/f39SPv7/gAAAGr8/Pxm////AAAG////Sf7+/sP8/Pyh/f39AAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACL//+xAgAAAAAAAAAA9/+6AAAAAAAAAAAAAAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAX5v//zv3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8AF////4T////K////+f//////////////+v///+j////1////9f///+j////6///////////////5////yv///4T///8X////AAP///8AAAAAAAAAAAP///8AQP////z////9/////v///33///8AAAH///8E////BP///wT///8E////BP///wT///8AAACH///////////////6////PP///wAC////AAAAAAAAffz8/P//////////////////////////+P7+/n/+/PwAIP////z9/f3/////WP7+/pn9/f3/////1vz8/AAb9fX1tP39/f///////////////////////////////03+/v4AAAAAAAAAAAAAAABh/Pz8/////zb6+vpy/Pz8nP39/RL+/v4AABLw8PCb/v7+bfz8/D7+/v7/////T/7+/gAAAAAAAAAAAACQ//8oAAAAAAAAAAAAAAAAAAAAAAAAAAAAACn//48AAAAAD9n//5ECAAAAAAAAAN7/7hwAAAAAAAAAAAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAAACfm/////WMAAAAAAACc/v/////////////ZFwAAAAAAAAAAA////wAAHv///3z////C////9/////////////////////////////////////f////C////fP///x7///8AAAP///8AAAAAAAAAAAAAA////wBc////9f//////////////tf///z3///8AAAAAAAAAA////z3///+7//////////z////v////UP///wAD////AAAAAAAAAAB//Pz86P7+/v/+/v7z/f39rv7+/oz9/f19/v7+B/7+/mr8/Pz/////+v39/Qz///9X/Pz8//////z9/f0g9/f3Lv7+/of+/v6E/f39zP////79/f3/////4f39/WH8/PwAAAAAAAAAAAAAAAAAGfT09M79/f3////////////////e/Pz8jv39/Y39/f3d/Pz8////////////////wf79/hLw8P4AAAAAAAAAAAAAUf//6a2qqqqqqqqqqqqqqqqqqqqqqqqqqq3q//9OAAAAAAAn7///sQ0AAAAAAAB3//+iAAAAAAAAAAAAAAAAAABJ//9iAAD//6kAAAAAAAAAAAAAqf//AABi//9JAAAAAAAAJ+X//WMAAAAAAAAA8f///////////////0YAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAAAAAAAAD////AD/////W///////////////+////y////4f///9d////Vv///1b///9r////k////9H////////////////////T////Nf///wAE////AAAAAAAAAAAAAA////8r/v7+Gf7+/if+/v7w////wP39/Rn+/v7b/fz9/////6z9/f0AD////+38/Pz/////n/39/S35+fn5/f39vP39/QP///8p/v7+Mvn5+Qr///8AAAAAAAAAAAAAAAAAAAAAWf7+/vH9/f3////////////////////////////////s/f39V/z8/AAAAAAAAAAAAAAAAACz//////////////////////////////////+xAAAAAAAAAEDv///lZQQAAAAABdX/7QAAAAAAAAAAAAAAAAAAGf7/3mJV///GVVVVVVVVVVVVVcb//1Vi3//+GAAAAAAAAAAjnlIAAAAAAAAAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAB////A////wAAAAAAAAAAAAAD////Af///wAAAAAAAAAAAAAAAAAAAAP///8AEP///5f////3//////////////////////////////////////////////////////////T///+b////Hf///wAE////AAAAAAAAAAAAAAAAAABs/Pz8/////7n9/PzF/Pz8//////r9/f0o////AABp/vz8//////////+v/Pz86f39/f////8S/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAv+fn5gv7+/oH9/f2A/f39gP/9/YP9/f2D/v7+KP///wAAAAAAAAAAAAAAAAAABXzU/P///////////////////////////NN6BAAAAAAAAAAAJ9n////jlUkoDA/V/+0AAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wP///8D////BP///wT///8D////A////wP///8B////AAAAAAAAAAAAAAAAAAAAAAAAA////wAAK////4X////M////7f/////////////////////////p////wv///4D///8n////AAAD////AAAAAAAAAAAAAAAAAAAALPn5+fn9/f3///////////////9c/Pz8AAAAAJn7+/v///////////////+u/f39Av///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPivf///////////+iAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAAACb///9I////Vf///1P///8/////H////wAAAAL///8B////AAAAAAAAAAAAAAAAAAAAAAA5+vr6of7+/p7+/v47+vr6AAAAAAAAXP7+/p/+/v55/Pz8Cf7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAekeL////////ZGAAAAAAAAAAAAAAAAAAAAAAAGElVZIZYVVVVVVVVVVVVVViGZFVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////BP///wAAAAAAAAAB////BP///wL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnqJuDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////Av///wP///8E////BP///wP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABNWyDnp6CazMBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1/p6qqqqqnfy0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACNKVVVVVVVVVVVJIQAAAAAAAAAAAAAAa///SQAAAAAAAAAAAFX//1UAAAAAAAAAAABK//9oAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAJj6P///2YAAAAAAAAAAAAAAJ39/f3/////xP38/Bz+/v46/v7+SP7+/tj9/f24/f39BP+//0n+/v4H/v7+AABg/Pz8/vz8/Bj///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUdP////////////////RTwAAAAAAAAAAADT//5MAAAAAAAAAAABV//9VAAAAAAAAAAAAlv//MAAAAAAAAKn//wAAAAD//6kAAKn//wAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAADnL////5lQAAAAAAAAAAAAAAABy/Pz8//////38/Pz1/Pz8////////////////1P39/Y79/f0h/vf+LP7+/k/+/v5M+/v7JP7+/rX9/f2y/f39AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAjP////////////////////+KAAAAAAAAAAAB4//jBAAAAAAAAAAAVf//VQAAAAAAAAAABOT/4QEAAAAAAACp//8AAAAA//+pAACp//8AAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAGZn9///6kQ4AAAAAAAAAAAAAAABo/Pz85f79/f///////////////////////v7+/vz8/P////////////7+/v/////////////////////r/Pz8/////1T7+/sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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qqqqqqqnfSsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE1bIOenoJrMwEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATJpgZ6dgWkyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABGCgBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABpJVVVVVVVVVVVVVVVVVVVVVVVVSRkAAAAAAAAAAAAAAAAAAAAAAAAAAB3e//+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADJz////////////////////////////+mgsAAAAAAAAAAAAAAAAAAAAAABna////5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ9nZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAJz///////////////////////////////+aAAAAAAAAAAAAAAAAAAAAABXU/////7cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//0YAAAAAAAAAAAAAAAAAAAAAAAAAABn+/91hVVVVVVVVVVVVVVVVVVVVVVVVYd7//hgAAAAAAAAAAAAAAAAAABPR///9//9nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//7AEAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9hAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAAAAAAAAAAAAAA/L///OyP/9GQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAvD///RIfn/wgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAdp+bmphwAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAArA///YF1v//3EAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQgIERAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
return Library
