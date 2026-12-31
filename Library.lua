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
local cells = {home=0,layers=1,sliders=2,search=3,down=4,close=5,minus=6,check=7,plus=8,sparkles=9,activity=10,clock=11,grid=12,bell=13,settings=14,folder=15,keyboard=16,palette=17,save=18,list=19,user=20,info=21,trash=22,play=23,moon=24,target=25,resize=26,restore=27,undo=28,image=29,bolt=30,chart=31,eye=32,["rotate-ccw"]=33,kraken=34,["gpo-monster"]=35,["gpo-world"]=36,["gpo-player"]=37,["gpo-movement"]=38}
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
            local path="Aetheris-Original-White-Logo-GPO-Visuals-2.png"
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
    local gameIcon=nested and (ico=="gpo-monster" or ico=="gpo-world" or ico=="gpo-player" or ico=="gpo-movement")
    local iconSize=gameIcon and 24 or (nested and 16 or 18)
    page.icon=icon(w,f,ico,x+(gameIcon and -4 or 0),(34-iconSize)*.5,iconSize,muted)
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
function Window.png() return "iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAYAAABccqhmAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOwQAADsEBuJFr7QAAioFJREFUeF7tnQeYZEX1twUBxQSGvzlhVsSIKJIEEUEkqaCIREGC5LB+ooQlCciSEQRJkg0sUTIsOWeEZUmKZMks7E7H732rq9rbPR1nenZmdvs3z3nu7Ur3dk+dU6dOnTr1uj766KOPPvroGOVyeS7oh9ARkX5gWswecfCs+aAfQQdF8n6+mN1HH32MFGC0d0GXQfUw7V2x2IiA9heE/h/0BFQP08xbMBafZeCZ80ArQe+OSSMGnvFBaHFoNWhp6DPQvDG7jz5GDnS0T0EPQM1g3qdi8Z6BNj8C7Qu9ALXDK9Ah0Edi9REHz9rDB4OpMamnoN1PQgdAD/qQBngROhX6XqzSRx+9BZ3L0eY5KOF2yI6pUPA+wTJLx2rDAu18BbJj56EsXoJkiIWgj0GToJehLKxzCvTl2NyIgWec4QNFTOoJaE6NxylWzrY7xFXQiH/nPuYg0KF+DM2wd0VcCL0tZpv/FugcMyIGoPVidteg7pLQuVAJyuIpaHfo7bFoFaS9FdoGehSqxzXQKlBTOwV5qvF7QX/pgI6HFopVrXselNCofJZ8xjyxalNQRsF6P5SF3/84aHtoHWhLaH/oDigL/1frxKb66AX++te/zrX99tu/fsqUKfP885//nNvPKR3y8zzmkzTLjGEjDTqRxj4ZLsuIf4QGdWDSXg+pemfh57ljkZag3LzQBtDdUD3ugtaH2hr6LBPLWqceqZ1Bc2bSVrBAFzgmVrXuQ5WkjrFCrNoQ5H8aympbtr821PS3JO+L0AVQFpvF7D6Ggsjcr7/++utl7I6Q6nA7rgUBnecN0EmhG1VQgH4Vs5uCMr+Asiq7o978MbshyH8bdImF62Dad6Guf0vrQCtCl0L1MG2BWDSAz++B6kfcZpgOrR6rWlcNo1P4jPfEqoNA3ttjmYSzoLfE7Lag7NZQ+v2dOiwXs/roFDLx7rvvPo/XmPS63/zmN/Mfd9xxS55++un/7y9/+ctpZ5xxxjVcbz/11FOvh/765z//+TeHHHLI4muuuWYYHamrVtDR6DfWQKd5BzTFHhRhh181ZrcFZWVa5+kJ10FNLeTk/TKUqsBO29O5O201siVsG7OHDdrqmQ2AJv5QaSngbKjrPkQdtZyEf0FvjFl9tIIMD70+MT4q/XzHHnvst2D6I0h7aPLkyaWzzz67fOaZZ1bp73//eyDyvBYRBjcdddRRjg62lbSBcQM6y8ehqfacCJfXvhqzOwZ1vgD92wYiVGM/E7NrQPphoUQFThuq9oVegTbfDP3eB0QcHbOGDdo6ttJk+ZWYNCRQX6NqMvj5e701ZnUN6h4ZWqlgh5jcRzPAqHMzegdpy+j/jhNOOGG7v/3tb3eec845gem5LzPKFxEIA8ccc0wOJs8feeSR+eOPPz5/0kkn5U4++eQBrkXaKSkMKPuP3//+9x+O7dVoE2MVdJRPQM+GLlOB1v0PxuyuYd3YRoJtfyJmV0HayiH3f3BZaz/oA7HIkEEbqvYa3rJzarFGLDJs0JarERrnqtOCoYD6rmYkrB2ThwTq66/h7yjUAsb1lHREkUbpPffcc4FTTjllR0by/8D4Mn0Jps6feOKJA1AeoVBgGqAQKP7hD38owuDF/fffv3jYYYcVySsqIBAIOe7zagVoDs9Q7kfpGQoZ78ci7CBQllm1bHc892wG24htJfiMQZ2RNG0HTjWycDXhBOjzsVjHoI4OMkdD2dUL8Rq0dSw2psB7TQtvWC4/DQ27r9BGdjrxxZjcRxYwZZizH3744cvCsNNkfOb2gZFh9ByjffGPf/xjkdE+ECN/+Gy6n/fbb7/ir3/96+KvfvWr4l577RXSESIKg9wZZ5xRVHM4+uij9+ERYeVgrAoBOojLTglnQj2butgWNNmGIxo6C5GuMdClvMcsVIe2S3mCfJcQNTxqtMziv5DORO+PRTsGdVaHdDD6U0zqOWhbbSnh2Jg8LNCO3okJ28TkcY+eqDKRGUMnh6G3gFHzzulV5WHivCM8QqF48MEHFw844IDigQceWDzooIPCddKkSeHefIXA7373u+K6665bXGONNYpbb711KHPaaacpCPKnnnpq7qyzznJKcA5TgeAq65TA61gCHUR//oSfxOSewTYrTQf8ICY3BPku5a0H/dPCdVCDMK/6G3I/N6Rw0NhYD+fSCpU3xeJdg7qn2RAoxqSeg7a/UXlEwPYxeVigHT0oE/aPyXMmGNUdheZ2DV9KS3sw+w4wffmII44oMFLnuS/+6U9/Kh5yyCGBsffZZ59Ae++9dxjhvZq+7777hnSvConddtutuOSSSxaXWGKJ4kYbbRTKaROgvQLaxIBTAu7vR2MI1u0kfMYK+G3WDN2kgjVj8iCQp6agsLB8lkxr6gYcyyTUtM/nhr70fJax9Xm/GqrHI5C+/ztBjdbhr4fcsFSjcfH53ZDPauTL8GWo/ntJVcESiwbwsVn5VtRwdYP0VaGEn8XkYYF2XMpN+HNMnnPgKH/FFVfYubJaQ7hffPHFXw+jHwLTl3fdddfc5ptvXthwww2Lv/3tb8P8nvTioYceGpic/OJvfvObQN7vvPPOxT322CPkyfimqSVsuummxY997GNBEPzsZz8L+QoBbQZoGU4JymgGL6E1BJ/tsSQE+I3snAkNBQDpe0L13nlZmDcxFq8B6U3b53NbX3ryHCH/BhUt2ATmuW6+ZKw2COSlFY49YlIAn78EtWo7IBbvuHwDWOdLsZkqSFsm5FawRUweFmhHA2jCoTF53ELGTdQWfGGNWtWyV1999SLXXHPNly6//PLPnXjiiR9AhT8DRi7/6Ec/yn3ve98rfP/73y9++9vfLi699NLFH//4x8VddtklGPnUBLxOnDgxzPUnTJhQ3GyzzYo/+clPiptsskkQAHvuuWfI8yrzv+Md7yguv/zyRYRKMBKiAQTiubnTTz9dG8NrTB+W972i9+Cog9+qpQAgzZG/FfMnWOaTsVoVpLUSAFrpE26BVPEb/i6ku1KhcUtjXoKGPj0UPx2L1YD0NEXIOhuNNQGQtcHsF5OHBdr5eqW5gJ1j8rhFx8zvyO8VpnwD6v4GTzzxxCXPPvvsi88///yM55577sUnn3zyWdLKt9xyS96RXuZdbbXViossskjxE5/4RPHTn/508ctf/nJx5ZVXLv7yl78MKr/agOq+o/+OO+5YXHXVVYtf+tKXit/5zneKW2yxRVUTUIt45zvfWfzc5z4X6m+zzTZhiqBW4SqBNgGnA2gG/yYvGKTS+44m6CDtBEDWRuByleWzlF3CGjTHJ61p+3z+HPR8yPkftIhvCjX0IiT9jZDbYr/ZpoyrC1m/BuGzPhuLVUHaaE4BdIVOux3viMnDAu3sUmkuYKWYPHtDZuLLzgVTznP//fcfOHPmzHKhUCgNDAwUX3vtteKMGTPC5zzI5XJF7ovm/etf/yped911xZ122qn40Y9+tPjud7+7+MEPfrC42GKLBWbfYIMNirvvvnsw/qna/7//9/+Ka665ZvH9739/YHY1gm233Takf+ELXyi+9a1vLX7jG98orr322kEwKDzUBlxG1NDo6gBTkOPiO4/6ygC/mZ0zoZEAGOl8l+1cLqzXMp6BdoM6jjVgWcjO73JaFrb9D6ihQ1IzUH7EjYCC9vVWTBjWsh31tXndF1qq7JR8Q8yavcEXDZrCtGnT/g5jl6dPnz7w8ssv51588cXiK6+8UuBzAUFQePXVV4vcB6FAehACkuWuuuqqwOxf//rXi+95z3uK733ve4N2sOKKKxY33njjMP93VNfQp/X/Ax/4QPFd73pXmEK4CqBWMM888xQ/9alPhTpqCBoQFQ7W1W8AQVBwuXC//fZb1vcebSHA7zaqAiCBPFV8vQGzKr6YCf0Zasq85OmQY91G/gTW7dqfQFBvxJcBBe1/D0q4ICYPCdTfuNJMQE+WFcc8+KKBiVDtt4LpyzB2nmsB1b/4wgsvFF966aXA4FBJAYA2IPOXFAAKA/MoHwSBguGhhx4KS31LLbVU8UMf+lDx4x//ePGLX/xi8bvf/W6Y/8vUTg00+DnvV1AoNBQAahCmLb744kE7cOqgdqFdQPvCAQcckGMaUD7xxBPP951HexrAbzcmBEACZbTWuxMx65konEO7VXiJWNSy+vrL4I3iBigQhuzNOKvBu17ui0cMyWGJek6pkheg9pHgkTpbw6U9r2efffYizPGfh6HLTz/9dIG5f2L6IoKg5FWGl9G9yugKA4VDSlcYeDXNfNoJKwDaBz784Q8rCEraCFZaaaVgENRA6AqAc//555+/+JWvfCWU897pgLaALbfcsrjddtsFA6NaBO0VNDAiBApoBN/w3UdTC6CTjJoA4HNTV1rS9CR0Hf8RqB63QhoN66Hr67bQIF960hzNfVZ1P38vMdz2qacwS96LCrQNYlZHoPwikBpPwm9j1uwNvmhgnrvuuusgmLf83HPPDci4//3vf4vPPPNMIIRBSVIjSKN9VhhIiflTWhICahBoFk4NSs75F1544WAfcMT/wQ9+UNxqq60Cczvqv+1tbwsawxve8IbiJz/5yTA10DdAG4HOQj/84Q+D4KCtgdNOO01bwIG+OwJg1FYE+P1GUwBowReq2Q1DeZHucq6BSW6GmkGB4L75ho5WpH8I8hnijzG5p6Dd1P6Q1W7qGuwjawtxY09LGwj5zvlV+7ORkWxj41hk9sVuu+0WmJ859cdR25+BwcuPP/54ASo+8cQTxQcffLD46KOPaugroR0UJYWDTC0pHGT47Mgvea+gQJiEe6cGXEs333xzcf311w/Gv6997WvFRRddtPjNb34z2ANU/2V8jYDzzTdfEAROIdZee+2SKwoKADUHpw1bbLGFG4rKJ5xwwp28fui0ozUVoKOMpgDIbgd21NMY9pWYPQjkfQvSMGf0H+l0qOm+d/JcsjO2QTa01i9jdk8R2xZnxKQhgfqbQdkpjdMZBYEbp/Tw01vSdf7FIA2eyeCXkASIU6afx2ZnTyT1/+KLL170gQceyMH0pYcffrhw//33F9EIil7vvffe4p133lmcOnVqiTLFxx57rPif//ynqJB46qmnko2g5FVmT5qBUwjTFARJYDhleOSRR0raBxzd1QY+//nPV5cO/Tz33HMH0hagliDjazdQW7DO6quvrhAp7LXXXtoBXt1ll10+5ndIOxJnNegkoykA3APQKHCHkYb12utaKFoHMi5Bo0AjPqtmyzGfuwkIkkVNgI9KUku0DAiSBeWWg7JbqjuB0wcFws+h5KegMNg8Njv74cADDwyq80UXXfS9adOmlWHOwu233150pL7++uuD6n7DDTeEe68IghKCoHjPPfeoHZRcAlQYqAmoMThtcJrgyJ+YX2HgfdagqMZgm7r/vu997yt+5CMfCdqAhj+nAbxScYEFFghpaSlRfwM1AlcHfvrTnxb0QTjuuOPKBxxwwFJ+h9FyDKKDZDeObBSTqyBtuAJgo0pWwKA1adJcB28WysswYYYL6zQkmI5Ed0L1uAfaEOpFSLAsqiG+4ud2aBkSLAvK6suwI6RdoxVU/Y1LUDX4ce9vPvsLgaQBMJJ+EeZ+FcYuXXfddYVbb701LOldeeWVxSuuuCIIBAWA6VdffXW4WlaijaKagcLg3//+dxAGyYaQRn+Z388KBjUDNQcFg23K3PoNuBKgg5CqP69UfPOb3xyMgq4cwPBBQ1AArLDCCtoMCttss03hqKOOKk+aNOlbfodRFADvi51EPAzZeWTqRAdCCd5n89rl21Yy4vmM98bHNgT57YKCviMWrYK0WRkUNEs1QT65T/A92pbvBtRzKuN3NCKyU5pDoZ0hQ581XOcnffYXAmnevMMOO7z9xhtv/Ceje5mROX/OOecEC71qtw45evDps+823WuvvTZMCSgfGBiBUeK+pLbgdEGNQGGgEFAYJMZPzC+RVuJzSU1AAaFfwFve8pYgCFwynHfeeYMdwOnBsssuG95BxlcAaCv44Q9/WNh6661Lf/jDH/IIgBB1Z5RXAtw/P9I4Mj6uLSirp53hwerDYjvaKWSMXmRYcBkiG4JMOH/WTtB1NKPhIDy5gmHZAHoJ3iU7HfA6yBV53CNNAyZPnvwrmLh8/vnnF3bfffe8Xn3656+zzjrBP19GdA7uerxbeS+++OLiNddcEwgtoaRmoKZwxx13BEHw8MMPB3K0VwjI+GoC8RpWFUxXUGhP0NHH6YAORG9605uKc801V1g+dJqgP0ASAL7DGmusUdhpp53Kf/zjH1/43e9+F0bF0TICCjqGYbMUAvUjby9gm0dBXW/Lpc57IUf+Tg8GcVVh0H6EWQGe23Cz0WiD90lCYPYUABnMCxNNMrAH6nZp4YUXDh53rrkzQpcM3KFGoGHOufn3v//9kiP3hRdeWERoBCHAlKHklMGpg7aEu+++W6NfmBq4mpDVBuK0oIQAKKkpSPoMLLjggmH+z/sE24BCaK211gojvxuOlltuOQVAXiPg0UcffRvlggAbTQGQQAeR4bQJZNV4aUKk+vREzfJtqyPDVyvQhgdl/Ap6HKrHqB0NlgXPb7rdeLTBO6lRzdaHhgTmcavvYYcdttaKK654lctsF1xwQcGAnU4JdOF1g47r8hrkEAQlnXUcmZ0uXHTRRcXLL788CITLLrssaQelm266KdgJHnrooVJaOVALSHYCP7uyIN13333Fn//854H5XQn48Ic/XNAwqOBRAMj8GgF//OMfD6D6l3nHtCdgVOb/4w10Yg197vV3A5JTgf7hoH1UMReMGqQvI/g+119/fRmGzmkMlKGPOOKIsDFHv/xf/OIXMmFJA52GOklBoMPOueeeGwyICoRLL720OGXKlGAvcGqQ/ApcMdCnQOZ35NdmoPuw9gOFyEILLaQQKDANydm2BkCfJfMrDNZdd90cmkkZobS+79sXAH30MUykFYF//OMfCzNqv6Q9gGtBxp08ebJ78oN/f9rR50Yd7QMu06mau+nns5/9rFODsL+fdoKdgOlBPmkFtBdGeW0DyVjoyK82oGAwb+rUqQYQLb/lLW95+jOf+cxRCIAy8/7CKqusUpTWXnvtwmabbVZGU5l+4IEHhki5o+UD0Ecfsw1QBQMT3XzzzX+95557ynfeeWdu2rRpYfQ+/fTT3Y8fAne6rVcG1yagQVDPPJ11HJ0VBAoBo/uQbujvVw31fd555+URBoVkNNSPwLZdPkwagbYChQ1CIsc7lLfffvvTP/jBD36YacartFvW8u/U46c//WnOgCS8yw3hxfvoo4/hAXU/qNBcV0YTKEN5GVTjnQY+l/8UAIboUgtwf77bfo3y42Yd1/I11Kmqf+tb39I+kF9sscXKyy+//BnUOZc2FAI5bQpcS04RFCzaBtQEfJZTAAXA1VdfnUMIlE855ZTg548GcPWSSy5ZRvXP+Yz1119/gKmIKwCHmd9X//voozk07rW0jifr+X777femu+6661ZG5TIMmXd+LoOeffbZhugOAsDwXC4BGr3XFQCj+SQhoPHO5Tq1AVT2PHN2Vfd/rbTSSh//3e9+t+tJJ530moKA9vJpeqAguO2224JGoNuxUwAEQx4toXzooYdu5XshUHZTmCBcBpxybLrppjkNgAiiEACyLwD66GMYYAQODHTrrbduL/NDOeflWupd29eoB5MFAeAhHsb2dy+/jkHu6zdqj9MBd/W5XXe99dZLQiCHul6GdrV9Ru0fuG5PW2XaHFCwoBEEY6EORXHPQUE7gVoAzwgBKldfffWvfu1rXxtACyitu+66BZ/DswsIlVHfCtxHH+MaafSHIT/CKPykAuBf//pXQRde5+cy6FlnnVWdAigAtAM4DXBZ0KmA9gADdagJGNXH7bru+GPELqy55prlDTfc8IlVV101xPBjqrAw2sMUw3ohAHJnnnlmaF/Lv34D1157bZ5recqUKXduu+221VDXSy+99GUIgTIawADpZYTJUzvttNM7zUvTlz766KMxmk4B0uiPGn70gw8+WGYenlP1f+GFF9wTEOb/+gEoAHQKcgqgADBQpw5CagEG/tSLT03A1QF9BRQC7vFfbbXVDBtehqrHY5P/IYTGxQiTMu0W9DFQCKht3HLLLQNoAuVLL700hMg+7rjjgp/2Uksttf43vvENDYEDaABl6t951FFHfVK/BfPLQ9j1NjuD32NYjivDrT+7gN+g4bkL4wlNGSMt+8HoSySj36OPPlpwk47r9ZdccklQ/z3uy9N6PPjDwJxGA1YAGJ/PFQFDf7s0qCagEFAT0B9AmwAMm0dt16L/yNprr131aPvqV7/6JtKuQKgoBPIKGJg+f//995fRAJ5EyCwSi74ObeGHCItrv/e975W++c1vFnRE4r1mPv744y/ed999/0CT+Jrl+Cf1pwKA3yGF3Za63s9unUz92dr1tRX47jpNeVaCaHruwrgFX2ou189huMsd/R9++OGcTjluzkGtDuq/KrrMqQA46aSTggBQA/CcPx2DtAUoBNQEdBJSCHhASDIMuotvrbXWyum3/6tf/Wp3n8t9OHP9Jz/5ybaUN6jHzMmTJ+d0OvI9uO5tvrjwwgv3Qjj5bm42KqgpuBHJmAMzZswoGakYLeZ56ocAoUmozcng/5qNu9+VELBsrCPmWAHA95b5z/ZHiLg/Zs0eSPNm1O6N3AHI6J9zOc7dee7310KfjH8KAOf/xuZ3GVABoCFQLUAhoCaQnQ7oFpzOAFAL0HGHa3m33XZ7HPW9qkoxTVj/N7/5jScBFxj93UdQRuDs/Ytf/CJsekHzWAdmLyMU8v/9739zKeyY0YUMLIKmoq1ipkKAqcuNG2644QLW4581x08H+A263spKmTljD3wb8L1l/uyBrG6l/lzMHv9Ihj/U73cw+sP702SgvFZ/ffM1yDn31/svO/prAMwKALUAlwQl79UGJk2aVF0edGOPWoDhvtZZZ53gvIOAmBBeAmyyySbvZ8pwEPWnnHjiiachTNbYfffdk1/6XNdee+2VTgkUTr5XCjdmnEHJ+xhvIMe7l5myhOPEk11jNEGHGfU5OPU7Zmjy+swP+N6zN/OLxCA33njjPo7+zKPDsp8jrHv6ZX6X6Jz76wGo8U83YA2ACgAPANUOINMrCBQMpikI0sqAy4MKgaQFbLDBBnlGdgXAY6S9z+cnQQRU28N90kxo7xPcv3DrrbcqnAppaiLTe4XxQ0hydxXy7jmuxjEIjkH8w0Z1GsDzx8wcnPptGZu0PvMDvve4Z36ZKFFDpDnyeeed9+U77rhj+r333ltCxS7IVAoB5/1a5XX8Sap/Gv2TAFADkBQC5qXlQYWA0wJtAmllwOVB9wwoBNZff/0cQsEQXmG/NwJgHii8j+9lXIL0fgier6ABvIqQcidhQY9EmV1B4L4BtxJLvrMawlNPPVWm/BHW5Z82VgSA8Dqqc3DaaMrg3PeZH/C9Z4uRvyXzi8RgN91005mM/GH0d4uuln+X/Rz5NfxlR3/n/jJ/VgNAABRkfgWF5VwhUAgoGPQRyC4Pbr/99mH34MYbb1xAGJTREB6F/s/3iFpA9Z3T+9Hewozor1x22WVlhEBBD0H3CkjuHZDxvbpacffddw888cQT5SuvvDIYD8fIFKBrxqLMiDEjbQ1qG+ozP+B7z/5qv0jqNYyyhpt9oLz+946sMpLMr5U9jf5p6S+p/64ASAgBA4VU1+9h4qoQsJxTA42CaXnQVQHDeusbgCYwoOUfIbGX70LdGmaNAuF1CIwFzj333LunTJlSRgjkjUHoPgGvCgNXAryHQgRjvssrPPvb1k1CZLRBJ+qYwcgbcWakzfpnSKJnz6Md1809pqs+sMlQybY6ChBCua4DilBW5s9a+w2Y0vCk5HGNxFj6+zOi3qGzDYyTd/TX+OdWXUd+nX7Sur+jf1b9j1RAILgc99pVV10VhIDGwlTH8mkqoD2A5wUtQL8Adw5uuummhS233LKMcHhq4sSJH8q+W0JiYKYYa/Ou5QsvvDCPMCgYV0ADpbsJ3V7s7kLeYaZLh1dcccXJ1uGfV9PWaIP3acvYpM2ykZi2fVZifNHT59HWHqHV3qKjEGGUSyHFXLvvNAry7M/8Io3+MNGOqMyO/jn35Gtd5z6M+goAR/M093dEl6HVAKIWUCC9TJmHJkyYsP0//vGPkoJDIZAVHJbVPuDyoFOBFD/AFQHtAUwFcggFtYBdfCfaq1fZAxN/7nOfm4f3mqwWgMApnH/++Z4MnKN8TjdiNJngNowQuHLrrbce9biAzUCnasrg3M8y5he0PzsLgOzZBDJ2UyFgXiyTMPsyfwqWgZq+ECPqMwqAadOmFZxD6/brzjwFgMyvKi8TZwWAlM7np1wZQRAOXoTJ70SwhL3+Th+sr/BQc1BbyE4F3DqsFuBUAE2goD//gQce+ATCIRw+2YBxw+fFF198ft7nGISMU4ESI7/PC1dG/RkInuP23XffsKowloOC0LkGMTo0GsyffV4SBD17Nu2M5hTgk9BjUILHmQ8K+U3anDHnT8jM/Y+S+ZlDDzj315ruvFqmVwDIvN7L/DKxpBDwsyMvQqCMSn/9euutN7/tMaL/UiMdjJiDKcNUQCGQpgLaCxQCTgX0EnTHoELADUMIghxp5SOOOOJ3tkW9ei2gKhS22267+SdNmvTdY4899nDe6XTe82zeZVvqf918/nlz7RaPOBvL4D3rLfzZ+xE9gor2R10AzQrwHVoKAe7nLOZP82nU58VvuummAaP0PvDAAwWt6VrSVd9V3aUkAGRgSQFgmuq9S3s69uy6667hEA7xf//3fwvCwA8Yveeiiy5ynl5dQbC+wkN7gKsC1lcL2GGHHZIQCGG9Dz300Kdh7oa2AGEa/6Cmar3fr1G9DmCdRLMMfJesEBCjwvwxq2XeeAXfoaEQgOYs5s9grquvvvpSR/+pU6eGMF8G5HTffRr9kwDICgGZ2esuu+yS23HHHd2C+ycb8wQeyXtG8l+j/rt9N6f7cCN7gM5C2gNcFtQWoBBwaZCRPbf//vuXm60IZDCXPgJqMonh033MHwpGRQAIOl3W0WfUmD+BtNlRCHwayoZAd74/Z8z5E5Lqf8kll6yjsQwBkHMJTeOfwTjTaJ1lfgkGC8t7GvIcqWHy8l577fXEAQccEI6fdq6dRt0lllji/XvvvfdTqPxqAQWNgtmlRKcPriI4FVAL0DvQqYAegmgABfcCoAX8l6lFaLuD0Xw4DJut6309zTLQ+UZ8uy3td8zY5M0JQiBh9mf+xEgw7duuueaaf951110KgDyjZlD93XvvSC+zy6hJEMi8zuW13LvtdvPNN8/B4DLpFrHd6iidtABG9L2Y7+vhl7O+ocC92p7PcCqgA5FLg9oC9AtQE/Bwz5133nmAtj3nf1/byrY/wqhn/kSzBejgXTM0ZeYEITDbMH/LDpsZ/Xe57bbbyrfeemtOg58OP0b6kfGz5Iit+i6zOkc3rJdn8DtCo6bfAqMmQ0r1mdQL98stt9xHUPGfMU4/jF1wBcBYAgoBhYtTAVcRtAe4KqBfgEJA2nXXXcMx32gIzxx88MEfzbY7C5F+y0TjGnTw/nbgDPgOCoFpkWabkb9pZ03LYaeccspCjP7PwvwKgBDf3y2/Ht2VRn/JEd8NQBrrNtxww8D8eu15+i6agIdvrGx7acTPIqWhzh+iFrD77rsPMLcPS38uDUo+y6mAQsCpgJuFFAIaBSXuc0ceeaRRfg+2Ld5pVmkB9Rj3zC9kWkjm7Yr5E6yTqT/HBgQZt0jGscsvv/xP8XCPnJF3U9RdGTKp/I76knNzQ3gl5t9qq61yuuzC/KfaFkzZ0OCWhM2KK674Geb4L6oFTJgwoaDXn4LA+X/SBJI9QIOgHoJOM9w6zLXA9KGMAHmRacKnsu32MTTAuP2QYLMpWqqpWsu9wnTLMfqXbrjhhhBl19Ffw5+qeRIAMr7quVF2Y7z9sGlnyy23LMDEOuq8yoj9BdtrJgBE0gKYJhyOml9m2pCT+d0B6KEhMrlTDEn/AI2LGgT1ElQbkPicY/pRRks4xLZGUQvoo48xjZYCIGLuyy677Ar96K+//vqce/zjhpnA8Kr9Mr8qvwwq83uwhyG9ddfdYYcdQtz9I444Yn8ba8eMabReZZVVPofQmE7d0o477ujOvyBUPMtPrcKdgj7bqYCxAwwgoiDQUYh3KZBfQgi8wn2IB9hK6PTRRx91SIY/Rv/1rr322vLVV1+dRwiEgzd0/NHlV1Vc5tca/8Mf/rA68sv8uunCuPmJEydqlHsYhgzhu2DEtnPjxKxMJY49/vjjy7/+9a9zevxtsskmYVqx+uqrFxEUhgsrqYHoZKQ9wJUBhYFaAdpD7u9//3sZIXVsts0++uijDRKTMpouiJo/zZN1oLwHbhjjTy1AtZ9yYR3eUdmAnYbrUlV35N9pp520zOdgSufjW8Z2O1LFkxaAUFmEd5j++9//vsRz3PkXlhPVNH70ox+Fg0M33XTT4BykNpLdaYhmUCDNuIDT0QSCh1Zy+HGPv8S8tGOyfHIcsq0hYKj1+uhj1iKN/ueff/5vZP6rrroqR1pgfAWAo79eeRrnHI1lfkfmpPbL/LvsskseFd4ovTcygg9a9muHZAtACziGNsqM9jmFjVMBhYDCZu211w7Cx6uGx7jPIAgDCSGV4zuU0VKCFjBMb78aIBTmfuaZZ+bhGa8fhlDoo4+xhdSZUas/eumllz4D86v+F9JxWzfffHNQtZ3ny/yeryczJubXK8/QXXvttZdr+KrgTZf9WiFpAVy/dMQRR7x22GGHlWByff7DczQwusyYlhrVCny22oBLkQoCpgDGGighBGYgRBZjarAg3+krTGO+c9ddd/0MgbDt/fffv/tDDz100L///e+joRMZ6U+A/vjwww8fNm3atP0efPDBHR944IF1EXzfueKKKz6LNrJgeME69IVAH+MFLTtqGiUvuOCCY2X+K6+8Mmd4LxnfXX8a31S/Pa9P5pf5VPud8+uXL/PvvffeOcqVGZHPta2hMkcSGrT3R+b6BgE1DmDw/NPBSEGgRuA0QMOgQsh3MYiotgl9FPRSvPHGG0sw/dN33333U3w/YxeUH3/88fLTTz9dNgDoiy++WH755ZfLr732WnlgYKBcLLpk/T+USqVyPp8vv/rqq2VDij/55JP/RkichYD4LUJxadp6a3jhPvoYJ5AhBzEljBqYH7X2G4yUA0bNcfS/9tprg9ef836Nfa7xy/wa/DTMJebXG891eObtJTSImVA4ZSe1KxQGiWJSUyQtABX/84cffvgrRx11lJuICjr86PrriO/RYQiKIHhcCtQO4L4EBFcQWrfffnsRpg+hvoxazLX0yCOP5J544okZMP9rL7300mswf55rEAYKBsro72Bo8OJ55533HFrENDSKG7lejjZxNvgreWdffPHF1yEoHyb9nuOOO+7XvG84pAQMSeCNRyAfvwgdAR0OhWXeZiB/Ieg4aPWY1DWoa4yAXaANobCVfFaD57qr9GvQltCekN9JMoDJL6GvQmO6DwQBUM+E6aXp1Oek0f+aa64xUGZRYeBcW0u/6rZTgMT8MqLM7xr9pEmTBmhX41uIqpvsCQndCABBuVCf9o9XCzjwwANzjvDuBnTZLy0H6n3ovgFHfZnf9/Xq+7t6YdSif/3rXzNhfJm/xAheNpSZ35N2B5hmPLb//vtfxnOOnDBhwnZ8rxWY4uhObCeb+53vfOf8EydOXAihtjKCcLeTTz751BNPPPGvTIcmMD1ZincZt+e9DRX0F70EX4MSvG8qBMg7NpQql1+JSV2DujJ/wgExeZaA530EOgzKbg9uhv9Ah0IfjtVHFYHhIzVEYlRGt1UNmwUj5WGOMIoaMFPDW/LuS+v82ZFfpoT5C8cee6zM/zTz7aa++J0KgGh5DxFcePaXaXPmSSedVIIKbhNWzTduQCLDkCsE3EWoAGAUzzPXH7jvvvsKbl9GGJRg3jLMOh2N4UbefRLfYW2+05cRakmND+914YUXzkd7X2J035HR/nR+jwcQKMYU1K5xK8z/CzSOEIFoTgWd+yh7eh2OitmDQN4ZlSLlckzqGlR9pNJCwCMxeUTBcxaEJkEzfWiXmAH9HgonTY0G7NDtmC3kL7/88vOi1t4QR/+8o6dWf9XtFVZYITB+duSX+T22yzP8YH7X4I3mowDYyfYajf7xtiW0rMv88ePrmIIsyRx+8kUXXRSiBcn4MGYg712VkPmNIcB7FxBaORg/59xfhnUpEiH1H975DN59fZj946jrg0JDMcX4IFOIDWDw0xAw/4lxCqUyU4CZjPSnoh0sFosHaDPRVtHpd5udQKe+3R4O3BX3ROW2fFvMDuDze6BsfL0spkMdTwco60aceozohhza/wzkxp8sHoXUBFaEzH9zJN/vu5B5agBZ+BuM2uahJAQS1SAxKsy0iaM/lHP019vPNfWll146ON5ocZf5Nb6lkV/md7MOKnTe0ZWR+G7y32x79UzRaOTPfuYHcm5VZXxG8K9PmzbtbB2P3IcgoysAHO29qvYnxtdWQZkBlyvJ1/NQB6KneZfjN9tss+9lRvga7Lrrrv+HZrHBqaeeeh7v8hK/gc8xHkEJbch2DD1+/DbbbPNJy/u+Mv3uu+/uQSSDfstZDX4v58R7Reo4hPVwwbOMiDMAifMhI+UI06oBNLlfIaQ2xzGxaFtQdttKlRpsE7N7DtpeFnohPKUCmdrNTTUDWyNQxv/LxlB2umBby8QiI4r6junnRDVInfhPf/rT22GkB9Lor8ef6vTKK69c/Pa3vx2W+rS2p5HfkF4Z5tcvIAczOp/+me3Vj/4JPq8R4/DD6HATjH4w2Gdg+lOefPJJD/L0iG8P/BzwfTTMwZwhlLeq/nXXXZfnWTnT/vznP5dR7XNbbbXVxbznBptvvnk4METQts8N7SPMXn/IIYcsRfnDmU48weheZsQvTZ48WZ+BGX4XvpcnEF9CWyFWoEijffw4JsD3MnZ9wkoxecTBs5z/Jyh89q7cBnwxFkuMYP5fIEfOBD8fDy0Ui7YFZS+wIihEEhfE7J6Cdh3Zs8xv+K+3xOwakN50sxPpb4Wy0YNsc0Q1gSyz19MgJEZlNP21zM9cNyz7ueFHK/8yyywTPO7ixp5gcU9qvxtvZH60hMD8jMqX2BZfsOGzmjB+8Mzznue+4/HHH9//hRdemK5V/plnnikwBckxBSi4nKeBL8Xyd35Puu6+JVRzR/v/IpgOh2r+EQceeOB8jtbeIxTeePjhh/8UNf86XYhlfLSWEu+Vp50BpjADu+22W3nbbbd9fuutt94kNABk+rHG+An8fka7TVgzJo84eJZW+ATfYa3KbcAGsVgNSB+yDYAqb4ReDZXL5Wuh6yq3wfDY09UA2nPOn1X7D4GqK1lZkJ7dLt1wu7N1IdtIcDowojaBlkyfkBiSkVCnn6c1cqH+Fxjpwt76b33rW8XvfOc7Yc0/LbfJ/O6/l/ndAHTccccFK7wjMky1dGx30I9Vz/x+5keoMtXDDz+8Noz/8MyZM12XLzz33HO5Rx99VLU+WPFV7TVIIpgKvGfOnYB6GjLiP44a/5u99947hPOmzaBh8P5Vxvf+mGOO2RBBdY8rCU5VTj755AJXVyzyCLEC3y/H9Ka8xRZbXMPI/wnrjWXGT+D7jpYAOLjyyIBPQAbPTDgoFqsB6SnO/9SY1DGo43w7YVdot8ptwHdjsZ6A9jT4JTjyN2R+QV5Hvz95CoGsJhA2x40UOhIAafRnznsoI6zMP+C6OcwR1P7vfve7xeWXXz5oAhMmTKhhfvfhG5oLhsqhljv3P9G2VJO9toLP5QcIz7733ns/9dRTT53rufwe0/3888/nEAQFw4wriNREjDugJV/GNxLQvvvuW+Y9Hofpd2LUfoftyPSJYdP3EgiolVHp7yBfx6QSn/Oq+DB/wU1DqPgFBFx+gw02cOQ/CmER1vIpbxstf7+xAH7H0RIAV1YeWX4FsnNLL5sApsRiNSDd6YBTlq6XTKlzEJSwGPT1ym3AgbHYsEFbLvUla79z/oZqfwL5Hf/+5DsdSCHFXB3o+RJh6rBZAZClKujggVFhikWYS7+Cel1mhA2BOFddddUw8isAJFV/5/wTJ04MzO/WW5nHUVSr/8UXX/wsnz9ue8l5pxFkUhgvjMr77bffvIz6OzLSv6yHHaN+DubPe7Iwqr+nDBc9xde4A6j8RvnJ82y9AZ9HAOyeZXyZ1ecqfBLzn3baaZ+GziGvfMYZZ5ScpiCwjBMQtBYF2iqrrJLnuxYY+UtoADtYTwGSfpvxADrRLBcAPEftLc2Pr4nJpl9TSQp5Nf1tuKC9+0LL5fJ/oSRwnjEB3BuLDRu0pQU/YaOY3BSU6er3p8wmlaIBIV7FSKEp84s0UjP6nxy3+4ZIP7rULrfccsWVVlopMP9qq60WXG9lfrf9GodPf3v34TtvdonszDPPnGhb2ZFXyJzxNjwvzfWvuuqqL8HYV8Hs5Weffdbz+nOeKYgwCMd0e8SYJw3xTnk0jRzCwvP/BiZNmnQkVI37L+OnZ6S2mTLMe/nll29/9tlnv+wc/5RTTsk76ushKPPrrOR3YnpTgPnLG2200WvM98M/zilD9p3HA+hEs1QA8AyZ34CfCZNilnlZ1VkbQU9+S9r5UGixglNisumnVpICQiTo4YA2/G5p+U6DZU1/bgTKdCsA1ILSyoDP6Fl/yzbkfZZqQCcPzM8IuZRGNZf87rrrroLedc77Zf4VV1wxkN5/qv3J88599zITI3mekd/RfxqMUx2NvdYjCQbzec62jzzyyGsewc0I73HiBc8V8Kz+6dOnB+a/7rrrCn/4wx+MIKx7bxmmv/Lggw8O1njbgMKI72d/QIRL0Cp4zmfQFq656KKLPHPQ7cBhxDduge/tPoHFF1+8uOSSSxYQbuW11lrrJUb/YDmnvXHH/ILvP2ICgPbmhTRybQA5558CZS3jWuKzFn+t4ck6LyxrHevahm3NG4t3DOpsCiWsF5NNX7+SFLBpTB4yaEP33oSORmfKdf37U0636YSvxOSeINuBE/MP6tQ8NKTBKOfBbGVG/jzMEtT+xPgu/33ve98Lm20OPPDAwPzuAtQvQAv6Oeeck9NnYPLkyevaVv3oL2SoNDJT9gPM5891I46nCUE5Nxep4qeRXyMfI35+1113zWngQ9t4AsZfLzF7lvFFVqvgfqObbrrp5cj8Od5RI1/YFUh7xaWWWqq4yCKLBAGAkMutvvrqjv7B0k+bbU9/Havgf9lTAUAb+vbr4XcblNb5G0FGD+c6ZmFazGsG27Rtn9Fy70AC5ZLxzPDi4eBW4X1ME2fG5CGDNraoNBWwYkxuCcoNRQB4RmFCT8Ol1wuAQUiMitr+PZf9nPerBcAEgfFleplfNZk5cpj7y/gu92n0O/XUU/XAy6n6X3jhhRp7Gj5H5uTLBWblOT9AyDyl770eenfffXdBw55nCnigqFZ+5vSuPDjql5xmMOqfuM8++7zf+o2s8YnxeY/5afMovocOPG7/zfHdAuOrqRirYOGFFy4uuuiiQbuJ05rcuuuuW95uu+2COpkVKmMJ/H6qi+0OxzwQSvC+UZlELQ/HJE/mz/r210Mjn/N8Vf3qyF8P8hzpLWPZZBhshJq9A9w3+r5a+5NAuS4WrYI0hYl4CWqqXZCnAe5bULbtmt+De/0VEsJKUDtQznYSOhUAWY/Gjk4r7hSJGb02ZEzhUdmo7tchDHSyycNcgfk1/sn0Xg208ZOf/CQY/dxwo/VddZoRv3DBBRdoLCyfeOKJy9seo3WVObOjPiPw/DD/kYz8ahmO8MHByOPEUP9LPL+kcDGeP9MM5/tGDv4PzP8968uYjvreZ8GPFr4bguRDaBJX6SXI98kpAGR+lwgRJuE7oe4HzUahpj+DS5o//vGPCzo2bbvttqVddtklnE/Ic8acELBzhC7SWzTtcORlVVNde/Xu2weyk7vM1/VvZJ1Y1zZsyzaT27A4LBZt931dZx/k6ESabSY09LIjXZtFduqSRfX34N4dfQktrf8JlMsKAP0TlopZTUGZt4TSFYQj8nqFpkwv0uh/7rnn/ljD35133pnXou+ob3APR30ZxC2/7vlHRQ7WftX+U045JZzTR13P0tfp5yTbcqT3Knbbbbe5k5UfhvwSz7jNcwRuuOEG/fLdmBMOEiE9jPgaF436i5ApuNWXacapCIP3WF+DXKORmR8sfEemDgsjSKbRriq/TjwFVX0dlnx/R3oFgN9J8vuZrk0jbmPO7bDDDmXe+WLbU3B5HUvgu/YFQAXPQevHYjUgfZlQooJ9YnIVpK0MpWlCI2QFQNqtKDqK8UC55AiUxWVQU0FA3ttCqQo6doVuBztwIlHToVMH33DDDd/APBm+vNX5e96RXpI5JLf7qja75VeXX0d9md/5NPP+gmv+TBleRCP4bGw3dAoFQRIGV1xxxcYw5iuq5S7hObc3mhACKEwnDPNtZB+YfIARvwzzTof5f2Fd26tX97PgBwvf49JLL0UWnVtGeMxUkLg70Z2Kjuy+fyK1mPR9UvASVzoMMooGkN9zzz0VPKvaZqvnjgb4rrN6CvAFqNMpQNM4/+bFMu2mAHr2hajNgvtG31cGbzoak6ehUvVf1GxEEqQlj0GnEb+Fsm23mgKEMyU6AWWXgGT6elwKDXJ1Jk0344SwgtYtEqO3ohqk0R+m39JRk885GUHmd5uv5Ogoo6RQWx624VxaK7o771CxjQ+gv/zuqU0FC4wffkQExTvJP1nhoiWf/DDqKwBcOvTMAPcSeOSX832EgZtt7oYJgwtls1E/iyRwJk6c+B2ER0F13yVJBYvTFVV/dy8qZHyeRkxjF0re69NgNCGFG+8RBMABBxxwA89NhsBBv91YBh3IjpzQCyOgQmBWGAGPhKrMPxzQzpmQaGUkPCsmNwVlDOaR0PW+CuosBdULgkEjPGkKnoTNYnLXqGf27OeUFpBGfzr7Aoyc09wbv9dee+VleiP7JMZXNXaETAyjq69zagmVP6/V3/owWYiLJzMm5j///PMXRdX/p8yvcHEDj/N9pw8yne066sp0PptRXyv/qczBg0+0zO+1EyQhsMceexyLkCrznu4JCNqKUxanNZ4W5PIl7QeBoOOPWodXg4uqNbib0RWHSZMmaXsITh+0Paa0gHagA/VUAGRBe50sA1b937kfkWXAdqDNzaCEZsuEQcNsBcosWikaUJ2adAvqKggugfSSHLTdmbQ/QAk9PS4tMH9i+IQ0+p999tk7wZh6xuXc158CakrO99UIHKH1+zfKj6Mro33Yfovq76Yc/ejD0hnX+ZLKf9VVV23BKD9DYxxMP8CoX+AdAsPbtvNyR2SYLqc/AQyrpf/X1pWZu1W90/fjHT+I4HgMxnZPgC6+QWPxqtFSAWaYMJ+pMGC+HwRCZPzwWeOjHoaUvQNtZNyF9KIDjZgAaASeobNMdiNQM0cgGX6W/I48pyeOQpTJOgJ57XhQ6hS2CSVHoH9DPfuNbChRFYlZjF4DAz+uCg8zFtzaK2O6v9+r6rEMm+bnMkwc+d1zH1R/ri77vd5w2LaJyv8uphNn3HPPPR4XXmCen3dbrqNrMrbZrqsMjMIDOvXAaC/AcGHOzbsNOZBGEhq8588RAmUEVy75LPDeJactCgKnHu5bMF1PRiMX+d30bPSqsxHaQk4jJAKgq/MLxgLoQLNUAAieM8tdgduB5/XEVZiyhvFK2Dgm9wy0mXVqCgfYjijS6I+Kvu+dd95pTL0B58CSqrnkiC/jO+qrLrv2j0ocAm4w7w9bcN2Ke9xxx1WXWS688MLF0CamPvjggzr25FD/C87BNbpJahQypMKG9oKxj1H/XqYhYf04qvzD6iRJeDCaX4jQKW+88cY5NQ6/g/4KagNqMfr+6wmof4EaQTpMVFIo/P73vw9LkJR5ZOeddw4xBIYqmGY16EQ9FwC042athSGDeYRdlvUgXdVeZDcDeS+uiMVmGXhmTzYLUfbDkBt1hBt3ehbxmba0/qcVEI2twa29V7DD1nTaZFBjTvwpGPQF5sllOnhBBnGU1xAm03uf5sSOjDBpmLsbfEPVX29Bpg+nhUbBlClTNp86der0//znP+WHHnpowLKO+C61aXFPdgRG6QIq94DGPt7hAu7faf2hjLAyZD1Tpu/H9/gC3+klnql3X0Hbhu/gyK9tQGHgO6oNOC1QuCkIDGbiVe2A98udcMIJHiu+i20O5R1HA3SiXhsBPw/dEVqrQCPa0VCI8pTA5yzDucz3qcptQM9253UKntmz7cKUN4ZfgsuWw+4LtKGAPMcGI/aNWT3DoBErzdEZwf/o/JzRLqfam50LS94zIgf12PmyI7mjJ/UKegsy+r/C6PkZGG6eW2+99YSnnnoqBOtAEOTUINwyLPNrUNSuENX+PM8Jln4Y7iimHMH402i+L2PrTFTP4PVolJ/aQ8vYbcKECeUNNtgg59TD5UyXNd3CrOuyy5gKAY2ErhhoKFQQ6OLsFWFRgPk9xuxpBEPYptnufcYC6Eg9EwDUXwByXtoIR8diAXx2jp9gMJAfV24DGq7ZjyR4Zs8ChlDe3yEbx7BpQJBOYF0ou8twKvS2mN0TDOqodN7wwieffLLW+ZmMbiUYu6DKq+qb5sKO9kkVlvEnTZoURk5Vf/ffu2R42mmn7cJ8/8OM+ncZqefhhx8eQI12Q02V+R35NSwqEBiR87atWg1j/8r3kFHbLfEJfpi5ECzzWL5DBgxlEDBvQou5bauttlII5H0fhYDef/oI6MZMe8Eu4D3qfkltwO/qVVfnI488Msd3VQiEuRnlx7wWwO/Vs5Bg1N+q0kyAS2vGtHs4fBq8xKbbcILhwLIeeR35+PcaPLdnIcOop7tudsXD/QhdTweoo9p/rg1EPA917GMwZKTR/9prr/2Le/3p5DnnwKq7Mrnqb1YFzoyEYaSkTt7DMc4666z7GT13YtR/wdNzJk+enGOOX9CvXk87GUz135Ff5mc6oaVfg9pLCIkf+A4wUsOddimN576HZyzHqDxIKlpGRpSaCZCkBaDNLI8WUEL9L6CNFJIWkDwd/b5qNi4XahdQG9A2IDk9OOaYYwqkl0866aSXeaeFbZPnDlnyzwrQmbQq68AiDctqTf1joISwPMs1u399hVAQcO8SYQqcoZqcmK8mKOisBM/tadBQ6rp3ICsEtAn4e7T9nS0DafDLej3K/CMfFDQx/3nnnbfc1VdfXWLU87z80NFVfyVHvUSOfnEEDH7/qsu66yo4mAY8PnPmzFemTZtmkMyckYIc9dNuQRnMEVanG0bgAZisjBB5CIGSTgVqauyTub0iPN5w/vnn74/G8ewFF1xwMc/f8c9//vNSCCoNcjV1rWOb9RpFEgKo/MdwX15vvfVyCiYdnWR+39XQ5to/FAJ6NyoEXC70O3tVMyAtR/seapqOFR/zWkCvQOfMzpvt6MbGy4axCt6fCXxOG3Hs5KmjD/LGm1Xg2T0PG259qD6suUuEnoak9qVXn779kvc6+bjOX394iGp/z0f+hozFg0I68/dLUeUd0UIMPUd2O71kZ0+dPzGA6XrVue5/zTXXhLMAX3nllRJqcYGRvjrqy0yO/DKXxjbDaiEcZqJhON+/gSlFODCjU+ZJ74vqvzZaxytMWVxy1ID39BlnnHEJAmw33m9FpihVFTRBIeBzkiMR7/GeHXfc8RGmBAqBvHsa0s5G4xwsu+yywUahANA4mH6PRDB+wd+AfFcGlrBN2h/TWkCvwP9BA2Az779boZrfgc9dHQwyK8DzH6m8RsAjMXlYoB1tAvtDaXWgG2iD2Bfq+Zy/IfOnZT8Yfy137MG8eY1g7ve3w9vxJdVgO3oiBUTy+6de2Kp799136xtQWGaZZQqO/DK+I7+7Bd005JzfZT5G1TyM73zfgzPCPKmbkZOy1R2EMP1HbrnllvPdQYgGUtLfn2lIiN7LOz6HIJiCtrIH2sFKTDVqBELSApiGrIsQCLYAlyTVUnxn318hYKRjDZZuF9ZfwKukfUBSYKIlGDg0uI/OKQJA0FFVW+uFwL+gz8UiVZBWv324xrd/NMDzs/78Pd1qS3suEWoQzIY3bwaNqXpA9nSpL6Eh88tIXtdff/03wsS3Ml83Tn+e9KDW29klBUISCon8nNbO77zzzjAaOtqnUV+S+WV8Rt3gOrzNNtvkGXkLjvyMzmFZw3cYKsMk4WUbaALb33PPPa+pDTCVee3MM88MTEleGYEVQoGjaTy35557XrrrrrtO3GOPPZZF/a9KWQTAGb/85S/LvKc2i/Deai0KAAWBAs10NR9/m6wQlPgtCvxW5aOPPjrMe5NwmRNAp1UTcClNm4D+8U2NX+QtArmLUAeaUWV+wTtom/D8wO2gETk8lHZ1hPoKtDk0EXIbsTsJvTetp1F+OkZiIObtGxsZhw6ccxMPgqDq0++6uEwuJcGQhIOqv4JAtd7TgNxHL7NIjqCOpMnDb8stt8xNnDjRjTQzGImD/zXtDdmzL0H7RSbYxyIIgavcu8B9nu8yk/ZzaClh+6/2hr333rusJ6B+DDvssMNjMOpkaKNNNtlkDbSXlzfeeOOyBkF9AxQCTgUUZJLfz++kbcTfAsYvKQQlhGIQODzrKl5ljmH+PsYpEuMxz18QZrkfZi+fffbZeefSevTp0iuD69tPetjdlwSCaRdffHFYEZAxZH6X+GR8R00ZR4u6W21hqALM7zKgzP8YQmDJ+PyextRLQgDt4g233Xbbr6ZOnfqi24t5V410eZmU0btw0EEH6duQQwAUNP5tu+22Zd6vjBCb/otf/OLVzTffPKwKqLEoBGT4ZBPwu/k9s0IAhtfmkbSiIATQhtbxXcjvC4I+Zgm6ZqQ0+jPy7+yBmC7XOZf3OC2ZWx99KSsQZHy9/RQMeu6lUT+NkDKKzOF8WQ+7TTfdNMecPw/jlxEANzLyphOAR4Qx/E5JEFx99dWfRBM4y30HU6ZMUXANoLUUnLO7qqF7L1OBvMuQW221VQ7mL22wwQYyf9jr4FUhoAajYVChloKFKOiyQgDhUorTpLwCAGFwJ1OKhucdzqlAzX0DpBW8/nx8PfLeEIuNKHiODjY6IR0A6b33I9Ni9pyD1CnpuO+B6R+FuTWgFVzKu/LKK4Mvv6QwkBQEMr55rgY4pzcUeBrxE+MndR91ekBj31577eU24hnMuw9ltA3rxCM9KvrdkhAQd95555r33nvvNLSCEAPQaY6GS+fy+jLo4KR344QJEzztJwi2tOlJIeD3UaAlHwGXCCUFnjYBV0ScHqlhRCHgVmPtDtv7/JH+vgl0ZF1rfwDp6deIDEIxaD3aNGjJWKYR2eaQl6OoOz/0K8g17WYwgs8EKO2u7Dlo21OHb4TqcQPU9cEjWVA/7YVo9PubNjpz/GZIoz9MvQcMXtZ/3yAcN954oyG2ja8fQn87cqoVKBj4XNIlOBn3ZIJk4JNBZBRH/OjV50k8buo5E8YKm3lgBJffZpm0zdoGmL4seMcdd+yDMJjuLkW0HVc6chryHMV1bFIQ6OKsbQBhFZyUFAYKAp2WnM4o4Py+KSKSgs90l0sVAk4DEDCeG+gqxKNoPqFjKZS8jhToYI6qrcJYJcgA1Wg53Bv48iYz2sC2u7aQU+cD0M020CHcU9Dz029oUyNcowg8CeGMyqGAuvV7IZrhFqijwKEjCtfBvdJBP8Eo/7wC4NZbby14pBZXD9Es3nDDDSEcl2v7punmKzMkw54qsfNjd9I5SpIXVH1HfOb4JdTq82Cab4YHAkfBkWaCRvCZCgF++PCd+b6fuf322/+mNsC9Z/jnGLnDISBOC/R4dLuve/8NAuLmJx2WsoJAYacgcPT3N0i+DQoThYDGUX5bjamuqASm8ft7HQnw3Rz5O2H+hBBXQXC/cyWpI/iMcOR5J6DsuyGXAxPUAFT5vwolRxgDaii8XoQSdCWuntLcC9CeUYsSroc8m1By9E/4fCzeMajjen8nS3wJD0I9Xd/vGmn0R+U/1GCdjPwDRt31bH+X82CQEJJLxmcUDaqtjJ6Met7LCDKEln0YJb/vvvvK+GVU6MvRDELkX8FIOiYOy8wIgiCE0GhWRAhcH6MDl2RYpgVVQaBxU0GgxqMnoDsgjX2gIJDZ9Wfwt3D/QJoeGBjFKYBGUtoz3LgnID135JFHBqmfBG+vwXdSxUwwwEa9CpooobpL0/tKUkCjOlI2aEdw1W4HyjniXhFqVOD9u2L2IJCnsEhnB4ohj8iNQHtOLxKq/dP7SlLAjjG5Y1Cnfi/ET6D63880o/0k9DSqb1dILr+MVF9EvVcd9ky9gufqTZ06NRyqqTOPATm91+1X1T4xvCQTwOha0fP68DO/L8Mc18D4bqEM7cNwY+5cfIGqX9UGHJURhj9C0N3rasGFF14YBIEaASp9STdnbQRuenKjkjEPkiAwElISBP4+XhUE5qsFuFqCADDseBmBEDzdkuDtNfg+drKEprv7Yr44IyaZ1vb4bbI6aj8Lyq1RKR7gFKPt+rplINXkhBAEphtQ53OQfgiu6xubwDZV0dMo7V6E6jZl7p0CJScmtRXn8db5LmQbW0KDHJoSyOsoLDh5bvBJ2pCa1H5QVki0IgW832v4/ScJAEb+09yzD5Pn9OB7+OGHiwqB+++/P5yxpxBwpx9z+jAXttNrIEMlzsEInr1XkvlRj29gSrAaTYaXG6uMXw+ZkR80/BYw/ZtuvPHGTdAG7tOJKAkC1/VV690A5KYnBYGxD9wuLKM7NVAQKBQVBu5vUBC4TdpVEsiDUPVMfA3NIhiB/H289hKxkySMFQGQgn+4wy5skuoElNVJKO3KuywmtwVl1TjcPlsfbrseh8YqVZCWDW3eCLZp24OmsKS1/f0SKLIslA+Fh4bboY5/y0FIzM/c9+tG4EUF9pSdggJApvfIrXTqjgYxO7nz4AmVoJh68BkM0y3CZZj8LubBP6W5YFW2Yy+++OIy/iyf57dB0/fhnWumBYz48zM12BRBcL9bmuPUwCPQci4dJkHgVmiZXEGgjUDh6F4BNSOnAQpNpxAIEpdOc7Sj0XGyz0j/g16C9x9TAoAy74BSR78wJncM6lxcqRraCMFk24Fyjtbt4A7EQasMpDnip52JrbBrrFIFaR0LAEGxH0LPhgpDg1rE0GwIqfPRyf+G2lum8+c8YPOJJ54oPv744+GsPZf+HOWc+3qFNOzlDj300JK++6j996Hq6sUXtm86r40j/lhj/I5RLwhg+jciBNbhN7o9agTh4FDm9wNp1cCpARpQNaS4EZK22267EDZNUltSYLh0esEFF4RDUREk4ey4XmtIvPdYEwDZ0Fo7xeSOQR2XDBMWi8lNQRn9C9IWXJcTV4WMNmw7p0B/hFaDmgpf86DVY1nrWNeIxLaVGFYjZo2/Ap+7EgCCogYiqT9yrBVpQ5gMJYQ4lF3Bua/XSy+99Dvu2VfV91z9p59+OpyuK/O71q/aHwN9FBjtPWPfLb/lXXfd9SFU3C2++tWvvsl2Mow/XtCJgKoRBExz5kVTWhMhcJVLozJxXOobQCPwZKKaqYE2ApcQ1Zii1hT2CCBUc644MBUIKq0Cx2uvwPvaSRLGggCQkRLUEruCdSpVA5xetgRlsif0/jYmNwVl3g+5BVdqGL8wC9uEEr4akwP43LUAGApoXltFwnExuXNQKXQ6OvNl+sk/99xzeU/YffHFF4MA0MvP/f0x2o3n49t59d57irnuhEUXXTRs7hiHI37X7ymDoi3Nk1XXp0yZsuzVV1999lVXXTXAqK4gcA+ANoK8I72BU5Kx0CXEFD5NDUEXaurnjZWA8Aguwr00CPK/HWsCIBtbf+WY3DGos0qlakA4SboVKJNd4ts/Jg8CeW+H/gxll0y9d3R9fyw2COS5rTehZvMSn2eJABDxMaL6/+sIafS/8sorV7rrrrtU/QsvvfRSccaMGUXP2ddinQJbnHTSSR6WWUYIvMAcd6811lgjnLsnU0DjifF7AjWCOkHwBbSBwxAEzysI+K10AfZ3y+kRqCDQxVgbiqRmYFQhphF5l1zPP//8O9Zbb71gEe+VJkCH0MOvG1QDcHLv9tNusHis2hSUyZ6WEw5S7QbUWa5SNaDtUdiU0ZMxxebPQT+MWVWQJvM/YoEmcG49yN5Amq7CaZXAlYQaT0o+j30BEDH37bffPuWRRx4pw/z5XC5XpHMH5j/llFPCZpmzzz7b03tf23vvvY/5+c9/Hg5FmAMY3+/V9rs5YkuJaWHoDyEMJsLUD+tIFZ1+3GeQc8ORmpSGQKdU2gqYRpUol0dwuCwYOnWvtAA6hAzQyMW1EdyLX7Ukc+8SWadBK3SaGeRKXA/KZEfMjh2HEqiTPQfvdzG5JSin1pFGdlcRqk5ogs+O/Al3Qr+AjGOQXXY8MRYP4LOCNa1I2Hb1BKEE0sa2AHAE83rjjTeu88ADD5RR9/NF4LIfHdGNK7kLLrjAkUzVf/IOO+wQgjMmxh8p55XxinpBcNFFF70Zpl4PYXCjqwbnnHOOW6o9fzAIAqdVRhPW1Vi7AdMI3a4fQiikcOc9Eax0Cr3qfg3p2POXJuRoP2gZiTSFgHmN6ki2adudHn+ttV1oxe861h91NOqlVYTzYnJbUNYzBhMuismmO+dPwuEuqLoS4D10txnA5b6qTYD7rPPOVjG5BqSPXQGQOhdz9vlQ/W96+umny6VSKX///fcXGO1zrndr2DrhhBOuQV1dLlQCfcZvD36jcMZh+o2dZiEEVoAm85vOVBD85S9/0Y4ywNQqr8FQYUD5cFwaGkM4S6BXWsBYAZ1Thkqn+14fk7sGdZNGo4twxzsFKZv8D6bHJNOyUZAHnfdHWvacwOp5ANynkOFNDy0hb+wKgDT608k2euyxx8qo/bmpU6fK+CF4J6P+I3TM9eP6fejUkvd9dAYFgEzMP6U6kv/jH//4MlrV8WgH091liSAoIQg8RETjaoF0tyc/hdAYN2cJdAp+h2zs/0Hr5p2CurtXmgjo+MwAyjYSANkDQDaNyVWQNvsJgNSp9tlnn7dNmzbtvunTp5fvvfde9/sbPPN5OuTOaAZpe24Ikul9H0NGEARZgyFawEcRAHudf/75j0HO/TUY5k855ZQZGgT5P4TTZHuhBdApXCZyY0+7KcCgDS+mxbxGdSTbtO2WUwDyNbQ9CQmNcUPe1Ufdj8Y2hG22dQiizDahdAXNpgDO+asaBff1U4DsOQbJIUkMOtZckD42BUAa/VH9N33++efLdEydUmbSCY894IADgoHPztpn/N7D6YBMnYTwn/70p3fwu2+DQPingsCVA/0J+H+8jEAIfuYKYa9DAR1CI2AnW3qFBr+qEPA+pnUC1fKGRkDS1YLOslDEPjFryKANI+MmuFTXtK+S5+nDWSNgzWoFn7PvJsM76kv3mBBxfCwewOdvQlkj4CBNhLSxJwAoEDre/vvvvyCq/zRG/jJz/ksZ9RdN+dkO2sfIQKZm3l+1E2y11VZv4P6H/C+uShuFmI6F47OymkO34P/p2fLdoHrCLPdGrO0GNdb1BNKzx1hNg4YdXJM23gS5fTah4fmBpCsAU0x9l+wG7VgkTS0guzW5Hm5BbrQMqOtuWgYcdPw3n8eeAEij/80337zPtddea1jstdZcc82QFhm/P8+fhVAA1AncuU866aRl0ArOQCt49YQTTljaxKH+X+gQo+oIRNpHoGS11232MzFr2KCtz8Y2RcNpBWm67CY0PUCTPA8tORHKbhjy/gSo6RSDvOyyZs0RZnweWwIgdbL99ttvAVTNHQ477LCwrGEHHGeuu7Md/N+oEWRH+4MPPngxpgzf8T4jILoCHWK0BcDilawA1etGdoThUJqji0GOSKR5tHfCb2JyU1DmvZArAxoHBx0cUw/KZDcaBS06gc9jTwMQMnsaUex0XPrq/hiCAnk4an8WdIjRFgCOrE+F3JGFxsBguM6CtOxmILUFYxG4GSj5RXhWgXvqm/7e5sUylrXO/4Nsw7bcYCR6shloqIiPEe0FgNAYNdRRpY9ZAwX1cH0u6BCjKgAE6Y7CLsGlqUAvYZu2XTP6ZkGeh5K0w4XQINuEadBFFmiDYW8HHg7iY0RnAqCPOQN0iFEXAKMN3suAIJ40lKz2zXBErFIFaR7M2Qq26TLpoME0pif0zPZRD9rWFpJwUEzuo4/OGTTmi9lOACTwfjKKm5F+A30Hcp3ftLQCoEW/PipysvI/ArkPwTrWtQ3bqjnhOAvyslufn4b+DjWyYwyHbPMZKKHrUGl9zMagQ3QbFPTUWNW6zncTGtWRug4K2gjU1VegxvDmfUwbUQM17e8IJWSDgsroCTvE5K5AvXMr1WcJzo6P7aOPCugUYzIseD2omwJreAqu7yx5L9oG8hgOaN9YgwnuavxkpOwuyq7Dggvqebio302nonZTkKHANm3b/1Xb3Zh9zIGgY3jKbCdCwM6fVYHdRdjJVmLb3j1WGxKo38pQN+R9A52CZ2R399Xj4lisjz7GJ+jEjmhOBxqp8ZKurYNGENMg9743qiPZ5rBPtKENl+saWdu1zo/42YA8w7MHPBSkHtdBPT2IpI8++mgAGE07gIdzHhXJiDuzzEGNZ7ner3uvB4NK3vfEH6OPPvroY84EUlTJ3lKSk+9arRLYsqqdkvem9R2W+uhjPCLLvI0YOTJ4W+slZYIwiB/7mI1gv4AM3+1RWx4G6pFax0O/g7aFloHmjcX7GC/gnxYYnquHQYRdbZk0Gb/K0PHzpyHjsetjrROFhzNqvMoKkb5GMJuA/6M7Bd0qnLbrtsJL0N+gJWL1rkFdt/260Ufj5cbQPlCjAzsbkecBNj3AdFyDL6YEDmp6pKwKnqgrprNOvHrEc8K3IZ+Vjbpi3HaDOxiQ0cMZ6zEd8nx1XTmrcde577lx6JZbbpm3VCp9MZ/Pfw/SAWXE3DfnZPC7ukFIB6JG/+9O4Fn+X4rNtQVlXc78kxWHCdfc7atdBzMdk+CLBMaPH9vCstaJH1uCckGt55oOcnCtWHUuaQDu0zYcc4qt1gmMTuM/MuzP5toTIUA78xUKhV8Xi0WDVVRhhGRwE3ldn2DTKR555JFB59E1A8Kp6+UwvoaOKK6x/xMaKUcU29bZpa2aThndaWt+Z2BMfTWBIHShN0f6GOShmU4LboWysC/8MjbbEpTrBfNncTY0foUAL1/D+Nzr8+w6sMsuhk/2RFTJe9PMC6f/CO7bCgLLxKvnnCUnlBB1lasdMiv93dF1LeTSy88h1X+nAZtASlw1gCymQuFcOK7DEgIw1ftg8v85u5RKMn6gLPjc03Pbee47oGMKucIONF/zWw4MDHyRvPrgEnMhiHYsFktHc//2mNwS1oHOg2YVzo2PbgjyZea0NVcYRcf/d0f/Q8otCdU77BwJNe2L5L0PSv3vIcjwYKr0Ca7z16v7jchzAlJMQ9ETIWAb0F6RqrYw7uUB92I08v9vRDX1m4JCWcb/MKTkvgpqFfvNPMtYthp1hfum/7iUx7XmJBfogMptFX7Jluoc+U5HFCSXQwl2pNVj/pCMg46+MNVtNsa11IyARcpMCxqGneoWtPd+BMoDxUIxz/27Y3IV5J0CnRQ/VjF9+vT3kl6A7ue+k3Prsufwuyd/pDajuNElIfxP6kG6I3uW+Y3j1y6Q6MehGkEoSPPgDg8xSdgrZg0Cedmw3xvGZNMTOt4+S1ltVI+HWhUMSwhYN7aRsELMMk+bR7eo1m8ICiSmfA+kxDBYZNrtJAyrZEdRLZe8T9FXhWWtY91wLBjXhkIgpXNNAsAh1eAJaWj1C64dCgPuHa3qbQ/hcywS2oQ03Ajb8d1WSXmhUBeAud3R1ZL5EyUhkMvlmu477xQIklNtC0be28/PP//8AnwMHYnrm3jeS7C5Me/DYatctU2EY5+L+aKWcesOEhD1oFh2O+qnY3LPQdvZ03oGbUclzTl/Vu031mBLoU2+WmLqK7vF5CpI07D8SsitoOFGJNIdvROquxXjZ9HV/nnKa5TOGi096GQoU7N65lewBJ4S3DttSZpLJ7gfqtavARkyV5p7/wzy+KMER3fVqu0gl1sMuazklbw3zTzLZLUE2/hZffsJfG4kANJVl8umBy42AuWr0w6ubsP0x5EegJzCDHqHVoCh5ofRgjTn2pDp68myMN6xsYkhwecWC4UwYtJWiI7L7Ydp/ybyluX6Y/ME92shcJbmej15H7IswmO/mKdwbmk/IH9MBKQgLav1OfIH5uf6Luh86L9QDZPz+alTTjnlitNOO81gH0/F5BqQ7m69FGREO8KbY1YVpPVUAAjqdKwJkO5gK3NKQQhbFqpn/pER0DQsY8g8Lp9lAxjaCQ2H7Py+rQptmVjWOlmVzzbNqzKo8HO8qrrL9BqLJBnpTMhOYbAF13uDkY1ru1HB7xIMTVzTOfFqAXvEtI61ABjqG1bm2pUA4Hovl44FTT2o67QjhMhCAMzk+b8ynTSnWLb/AukliXvDTJk2JZb5NeWD7YT7J7hvOfJQbJAA4FatSg1ub+9jsunOOV1//3hMMm2hmFYdXblvVj+hhqH47FJfsvc4589uNtodgfb4qaeeKpP7+1bVfe7PMU/ivqltgbyslhNOVMqCtGYCwNUloeBoNLWpp5o5Nvf1QqBhwFHSV6hkB1jeUOuzhvkFjYeX5rqbTwMyjGp89pSTLOO+E5JppXBGnagr45qobaTpQZDeXLM/UHpuCooQGKgF0pSiEyFgJ/Qa5u/gCSjMpbl2xJx0LI2bMpI0iNkbUSzvszq23DcCzP1H20rg855QNSx19nmCvEcgd/RVwecjY3NNQbFGAiDbIVeKyaanOWc1/j33xsATr8SkVvUT6gVANiT4RjE5gM8TMgJAZA8m/T9I6/8eUNP1d/KcPqW4fA/E5CpIayYA/lpJ6go1c2w+KwSSYdDBrcovCaTZV7PnDmRXYkac+ZOqpdpvbHMZ1sCI4YfmGubZ8d7dUP7g2RNRvTctMZdfJo3sC0O2ZZu2naYD6ZnBYQdyFHH+p/3AkcCrUwltDM7hvJ4DGWnF8m0ZmDLpnVeG1C6U5ttk89qBjhemJjBSVwKAufl9sYkhg2YWpJ0r4/P3p+1wykz98xKFcoXiBZR1lcQ6U1544YVOTsNpJACSSurUKRt8wzmnv2P1+GzuFd7+j7JCoVn9hKoA4N7/Zzqa25G2RkPjs4PNBZAa0ZC3E1PXlZGE+si8zQSA0w+FQNaO0AoN59ikNTw6LAvS61V+MeLMnxj1K1Ay9CkpvxLTZebEpC6VuFyk4Skrobw3zTyjs1jWOokBbTtJX5+R2k7PDszMVUcM13RVB+spu6rQ0ehtuUhuIU2HQ1wW85pqEDD9KqjNe0OrUe6NzMWdewbGS9d6UkBky/A5HJzB55/Rzl7MQNuecU+1uShbMzq8+uqr7ydtR8SXcefbCKFievbxfN6p9EqppiO+/PLLduZBvx1po2oD4D7rBHZoTB4yaKOhzYB7/QcSanwD+NxQAPQKtllpOqBp++QpBJImMLLML3hAmvd72EFCOMOca5pHJ0Y1moiMLLO7J9tz1CTvVQ39wYPFmmuqk9pYD0rQsSfYA8wTfo63PUV6BldtCHKpvgEfiGmDngnjpIgzAXzerJArhPPiEAzIgkLVIYn7wHjxY7mQL0yHWWXA11yKo7xrz1VQtuUBlRSZm7p/oI27oINzudwycUQPc3xh++m59WRegnVIm6xxsFQsHUre3byPavag70zaaAuALSpJASvG5CGDNhraDLg6uCTUzMX5PCYEgCDfQddlyUFLvyMCHuQILfOq5pwY09LonUbnD0A62sjojvRVby7ufWFjmikYPIAhWO65prqpLYWM6qPGwS+aJrhP5VyyWSbeKyDqqaORPwvqpGdPgIRTkXA0FdeqABIzZsxYCKapjKKFwn0wzRN89l3ng6GmQsWBgYHPM9wf5C0URn7oZcptChfqLw6nh/VnPetk2PsRDGHeTpmn+DzIAp0F+Z+1bctnQdo51NcyHuBzfVeJl4ipIf3vCA2DY9SAdL7ejIYBOchuKQBITh2yRqPgszHvgzaXwGeniO7TaDjFIj0hKwCcPiZ8KiabrvamEbbtwRtZUL6hzYCr08eEP4fCEXweMwKgG9CWv7d2KtvvhL4cq/4PJOplJhQCLukFFT7mJQYKxrCItWKaP2gwdHGtLkuBdWJaqhuYF1KV18nDEc0lQ9PSCJ1VA0PARa41DDoU0EZ6B52LhAy+XEyraZ9OUw2MWRoY+AKfl4e5gvMIjBnOzuP6dT/DUKHTkl9ilA3ehkVGfATHDd6TNQ9lnC9/mHYMGBGAAKnuU2gG6t0CnQFVA0Vy/0/zfA+e+Vc+vwopgCTv/0Je2ACDUKiehUf6mXw+E6HQ9Jx9irUTABrYRNV4xr0u2koe6asx2XQ1LNHwYM+YJ7IC4NhKUkDwJOWqAE1uvWpd1We0A2Ub2gy4d3qacHhMDuCzzJEwngRA+r07hf+vWoc6EvTSEhrftFi2EwA/jmnNBEAy9HUjANwLIHNK4RhlrqH+cJDa4JrUTDWAMB/nWiMAcrmSy5cBMM4JMTkA5loUgpcKT5N3hEzGNTHgaZCbkKxX7diCpNeTphOIeTnm9GH60QoIkWAQ4xlrU6cabx5B4lLq2xVUpKez7hRCT5OmoXMB0qtLuNwfQBu6tKrRTIvNDwLZY1EABIH7ta997YFXXnnlPm57YRtYxzYjtozJAXxuyKDcu8rg7sK0HNgJLGud6qoE92NaALj7zg6lMS94jnFNjJOdAqjeq+Y7MlWZ0/uY1vUUgGsSAF+FnF74DnreKRx6KQDsxLbtM2qMkAl8ngeGuZlrAAx0J3QkaX+DXuM+5lRAWlDB48cwPxcwmyP47yJVj47m/rT4qKagjZ9S7nmu93FVyPzRdmkzNM7zwvSAEf3fTC3ETMokgREcsPisUJB+T7nHqH+vbZLVzP12tKcArp0nhCkAVw3CLwH9KfzOwS41VFBfQ3D6X/iPDMfbJ/C5mQCQkYeKv8RmmrY/XNDW8KYAJCQG7MQIqFOH04SXIbdaOtd184PefzJ/10ZArzFfAWNHtqMnIVTDoENBaoOrSzn+492RFoI3ch1kU3CeDLO4lNMQMFlg+mYUiw0CjHj7yy+/3DJoJMXmpY1LYNiHoe2gFXmXFxQA9SD9ANq8iKvTgezyVoB1SH+c63ehnRAGj/JZTWQQY5I22kZAPTYTsj4DHhV2BLQ+NMh42SmoK/Nnzy4Y5B5NmsyRkBUAaeTv1BFIsqzI+kU0bL8bUE+BO3gOPxzQYPDMgzpZBnQOpQGwfk1UxlIADHcZMEV79Qfs2m23Hqk+5GiSYsdPjnlNOxQM8yHI0fshaAb0HMw2mVHY0bSpEKAcRQqXc7mPm6AuRMbTL7+jnXluPKJOOG+ftp6GwqjO9clSsaRKX93lRrtVrUOQd3UxX/wD17CZhqu2geCNyfXAZluKyR5tAZC1/9TMzYcD2rIvqvZXtTCgf/6gDVKkNRMACTVTu1awbKXK/35PboclAKjjbkj7lNRxjIOOQINpFO7EEcgf1VNPdf5RE1CldnVgSI5Agvusmh4YBwS3Uq4NVclOkOpy/T4kp7gzbKtsXhYw07thlL9xfZS3OMHPlPsw1zdDS5BX3VkGc9Uwf0w2/czY1iehhaGPU+8kyFUEHXQ60mooW50Xc/8X5sHvRghdwv3RtLkW1ymm5/PF07lezXM35noyV42BH+E+2B0E9y29ASnSVACQ1O1mkwTrDNoaXckKyAoAhXRyBPLa1f+c8jpruU08u3W8EWT+hsxD+pgVAJRPzC96LwAEjSZm6dQVWOOIRjMpa+zIlmnrCiz4nASQjka60Polb4ppQUPxvhtYJ9bVUOmGJNtUCwjvyrWmTT/DPGowMrFCrVzK579vHgz1TpgoqHXkOco/z2dHfD5zdfQv1AiH6vny3ptGfnCc4nNHp9cw9/WZweeAUT0cwxXuYfJQAHB/NXR5/Pg6nnF+IV/Ih/ti8ZRY/iXeP+wQbAaKtRIA4bcYIl6KzVQR00UNQ/E5GFEjNo7JbUFZmb/dacL+70+Cmi4nkjeqAoA0B01tIVJ1wxD39cz/85jVW9BwYhhV91m2GSjB9HgN21gj9oxpLgl1LAQsa514n11jDs4fXAeNwoyw74E5K4KqEP5Zb4dxnDt+FU7XCh0AQ02E4asHU1AmXEk/nPoGjQhAXZ/IbPD1M2bM+BhlPkFeEKxc74qPbAvqGfBjcxh7IJfLLckz3O1XNbrx+VLyLowfLb8caVfq/MM1x+etSgO1AUMagddqJQC6DTiRyDqDjI6kJdQLAGNOpF2kesBVA8u0AuXSb+4/Qv+H7PN1fNoKqjH4NQJlRlsAZPdOhF2D0Kxh/gQeIOMERuPayXZgPaukIW8HTiBd4SCpWaiqJbUzBGfgGoRHKNwClrFsvHeqIlP747nPwPXhhu8As7wV5gx2Chj8du53gon+LCOZJvL5/CmWJU//dkd1Ve/KPWq2S3xc1WACaOcOmZAya0Nhnzv5YcdeN6DOOdAF+XypxkuONl3aDNGTBPfz8byVSFczCA5dnYB6TQVArxEfIwYxFGlhD0OETNDJgJP62rCO5aL+aAsA905U+w5wA9usY/4seFgajUc8IEgWqQxXdxiqMvvFFQTV7Zvcy8CqS4MoFgngc1aT8N2WjOlNOxWMs0soXQeYaiYT/TR9+SjMFdR50n/CfdixR917zY9CIEwlGoE6ITBJN6DtsJavwxH329P+n2jnHTH7dS+++GIlbFihsBXXpeNzVovZbUHxMXE+PWnu2MuuwHQSEES7knCZ84MxuWtQd1QFgCBdH5ysEBAtmZ+83gUEyYJCVYblfsRCgtUjleWqBlL1uwdu7lgqFGoC8h39dSBJlnIZNRsSrO17wES7wTy67Dpav8L1TK4HcN0FegP5waGINIXKW/gcHKD4XEDd/yhlvgC5gqDw0x8g/HO4/puy1VBT3cCwXtRPW5oDaOth0g6EJnFvDLsqmH5c+eKL/xMQ7UCVbEgwp22jdj496TJBNiSYmkDT6QB5Kd6DqHHv7QbUzYYEq25Hjp/FcAXARpWUgOpSZz3Iy8YPaDvykz8UG03rkGAJFHS0zQqCngcFbQTrxavTCh1BEmQmHXUc3deFPB9Och3Z+V52yiJ0SvpabKtjyzJlF4CJteC/D/If8iKMNsXPqP1J5f9bKgsDVqYOxeLxuvpydZ/ApSS9njqfJc1l0BC2azigLT0Dm/7DyXuWdwlemt2C6mPmfHry1QCzQkCGMPDroP8hadqH9O0Qz8XkrkHdbFBQtQoZNjtqdxoUVKragoCfbeuR8KnyjJZ7G8g3ylZNgJVmoMzIBAXNggo1gqAdLGud+HFISM/japw4d9W10jzqofOGQSpCeCyu3X3hDGAoT6FxPn8R9y41yWiO/lVVmelB2mfgyDyZ/GD8hGE7HoU7RYwEvAfPmAjtzsvsznVP0jR2Dll9p66MpOY2kufTK5A7Op+eMgreeocslwh1DHK0Nr6g/h1OG4YtAAT1BzlUjQDaBmgZs+DlgyDIUJp/Z9OGxfhZ2F689V5/Aj0R9T9ITkVZyHROP3aHqnuoue9YcDWCu/9gsKz9QyYPRs0s8vl8ffQew5m1NWL10Rz8fjK3q0edCv8hTwEE9T1jQCHQzZy6U9imJxkPWxOco8APNkj74POnIIM7qF65086pQr1vt6sGPRFGuVxucUbYE6HjuG965BT5Bv8wGIcx+eaPyX0ME/wftUFpEEwuto2gttDVtuFmsB1ILcP+1e3RYJJlrWNdPw/aR9FHl+AHlKFbqo7kpxWC/sg7GyL+f7WnOOUy9qHzZPeVaIPqyG+gj3EO/tF2guATAGWnIH2m76OPPvroo48++pjtgJan9vc1yJUZVz2cAkhuInMp2JgSPTNC14O2F4F06XZrcf3ymmnmtY341Ecf4x50dNeqDfwhfSwmjwho30hS+nlkj9pqBpcK3VhUdUTrBWhPu0PW27UZXDHaNFYbFmjHqa4xEYyWtVBM7iOXyy1aKBR2K1ZCcZ1WKpR20dkmZo8KeP6XS6US71Q6jHfblPue+wCMBdAR9Rp0Pb8ed0ENIw4NFbSnD8gkqN0230Zw6dC9BQvE5oYM2nDk74T5ExQCn4/VhwTqG3Kt3gnODXYNA7vOEeDLLwjDn+yv0Qgwn0t1Lbe+jgRg+J15bs3aMe/5KIIqeCHOLuBr1Z/Y3Aj7x+LDAu3o6JM9KFS4DKgm4BKw+a7bSzoNufXcvBRXIMHlwWHF1qd+2iIv9Oob5FtiGqS3YsKuMatrUNdzDcKxcA2gMPQo/Dlr1cMRFaa63V9AVsvnC6UsJdcNyugo1PY0nF7BAJ2VJw9GoVB8lfduGQZsvICv41JbgvvvFcQyg1tWPcU46z1Yc+hGt6D+slDWFVim9jltnboo46qQ6+/Z6YJthXDzQwF1s+HEmr6DeZUiASGGw1BA3Z0qTQQYk9CQaNVYlRFuGjLM3ojZPFqCju2JNW3Pnu8VCrlC8FWvZ/x6sgyMF/z0Rxr++DwzuKvyTMN33YgAOj2fD9F41Qo8XWjcz934eu+ADPkmDHwyiJlIk2lTUBQZrqMQaPWgniN7lvk9C6F6UGinoI77VrLHbNlmS02AfGPuNXLkqfftb0UJae9AvSNR25h+lNG3ISGcI8FVe4BCMBtjQ3iC9qzTNOnYa6Fq31pkdDNQBR3+xlbecb1APl9e3m9aKjLQ1yjatTAPhov3lRj5Iw1+j1151lrQt9EGvs91Y20S/C6TEARHcD0G8qSaH5A3ywRmL8HPmd3JtlNMHgTyjL+QsEFM7hjUcc6fVfvbbgduBevGNhIU1g1tAqSnMOcjDZ/RMqQX+U3jM5DklEd396xdxE6v0OiJJ2RT2MHD4yIQAC/RuQ05ff2rr7465L3Y7cDoX5XkhXyhCD3PiPso1wclRuHHoBe5r4qHYr4YgneMFGaEU4RK2yAMT+d3COqm4cF4B/9e5n2e5fpfqGo8QgDkEBhD2hI8muDV3YCT0PT/TJ4uuwmHxeSOQR0NfgmO/MN27rINKKsJNLRRkD4uBEACWZ+E6uNOuAlO4dDyOPiOoAGLDnsizH0L179Cn6fzhh+Se+kY0yxLkuGLhnUUdisgAHbgWZtASxi2m+t7INVSN4tIhu8ygKfht/Tb/3kuVwjBP3sNnvEmBOGx/C6hs8D8r3Dr73QQGopBO/+BIDiLq8E6DykUyhtQJm4XLv27lC+FU4nGE3j1rEratHOR1/TorXagvEt9aVRzzt9S7Sffub5bW90g1s5F3OlA2mPv6kDDJULS0xSgXuWvnxK0onqVPyFNCTqZArQVAAkUUTvOrhYItagQz3JIgNENxlED0l4oFgrP0KlzjK6/g8k+9eyzz46YxZ1Hzj1z5szPBNW5UNoKubkvzz0N5rqcd7mdkfV+7h+CHoTuhcluIv1C3u84rrtCG/GO34F6rpnwvPNhdk8IytP+fwzVBaN7RkINeMcC0wCZ5y98h7W5jsudYLz3fn6fiKbLreRlw3vXHL7ZDpTXgp9QDcjRDJTJxtBrGmAjgTJZC/0hMbkhyO+YAdshNiOGFVCkFSjmVm4PsK2PFWFgnM/FYp2BCsb3C6M8TJSnk3MpVOcb3BsGO4QtoszL5KseVg8KHS5o87sw19G0O5XnDFslo41XaUYtZn+0mnAo6FBA3SVpw5N6DUbyLYTTp/isIVSN5J08I0Qh8pVh/DAVYRqgJB5yLIKxAr5Dltmqp93Ug7x0xJwI5zt2Asrq4ZeW71zq68Tab7g65/QGaGk796WMGkNaGfAZTa3n5I0rAZBAcYOauC09yzdOQbWDdDZYM+JOopM/B+OgRueWoXOHjk56in3nWQA1oPzvY/Uhw+i1tJNVvYJpIzFTtwiM2EB+oIZfJNPGx3YEmR0No3pEt+B3UAM4l7YMFbYKI/3JXMMpwAmUqWEWfkO3LldDqI8X8M7Oo3X0SXC0rp5yzL2BObJ2As+J6Hj+TlndexNajs7DAW0bvSqhlSYzLgVAAtUWhxotG/4oFmkMCsxFJ13VENkxKeDJJ598M519GmSUW+ffMusB0D9hjOkSaS2PvW4HhE3V2UJDvowv0bbXZ1D/j4WhdoTWZx69Ks9bgeu3uX6H6/dJXwfalnLGyLuSOqD4v+XBjBgp5Ao1B0O2AsXfwvcMcyzbcSWiEXjP+8jzHL/tKP97rtfwXiEA6MyZ4ZCQiy3HO50XGh5n4NX1s8/GaHRZ0DDcUlb1tExXXpmUTwe3iprIx70Ebeu2nLB5TB4E8poyIEmG4HL/QXV51/uY1nEY9FawbKXK0AUQVRXart7UOxRtFot0DpgqhEqiEy8ekwL4bJDMCVzNXuCKK64YsrpLG/PT1g4w0R2M0rZXBcx1jvnQgbzLcRKC6gRG3UTHm0a+kXF/w/WdCIDqQR2CdA/yuJWrna168EIrUM4jvsPhkDI/7+Gtwql6EIXpWU2DZz/GM6pRX/P50hq0Eda10/cqFUqzLsRzD8GrG3E4G9izHna2loFbG4E6GvMSOtbOKNvVWXmU1WMwYY+YPAjktRIA6Vi8Y2OSaekUp+pZgAkxXcxSAZBAExrJXV1JfVYNvnPb3auvlt5PB9YQ0PRAC5hxZTq+x1Hdl8sVhuUFJmhrYZ63Hu2pZZwH7cUzvgWjGfRyc5/BKP7LcC1U7rluQb2dYcinUNk/yecL+HwWguH33K9LWnfGEMAzQ7Rcnu/IHbiXtrakXef9q5HuQR1ZbSVMW3jmHyh/A9fjk+ahoJC8J+/W+IhxB17ftXpjB6piygyS956ANCS/e+o5eiZ05PRDuezx5B0dlWXbUMKgY8sSyGslABKqDO19Jamz8u1g2UqV4QuABJoKJ1RFfDsmtwcdXu8jmWBSTAogqcaIQrlzKuVKhsfuufcbTX8LBtO19nPcu+w4iHiHDWAyR/6euALTDhpAqfrP4Dc4LmYF8D4hJn0dc1+K4NA1tgJSzVNA+JH8+/kO/S2jGfCzVM9BBJ2eCJRdYmsYZ78elHtbpXjAMTF5EMib3QVAxwZaT6UxIq8j3w5+5rbK+I60dOaTUdvDUWKU9ahqT9K9OhbpGbTgV96jWIShpsNQ071m783n+uxQlif5flvzXS5Bm7iEZ1zM97gU8iyCt3PdC7qA++oUh9H9IJ+nTSBoAGgI3lOO+b85vGu+EJg/TR3Im9LuiPA5Efw02SnAp2JyS1BuKAJAN+OEiTF5EMibbQQATTSaAnS+kYhO67n6dt7fxaQAmMXDKh6HQnenk19kOoy6hJ9hqJ7siU7geUEAtIMC4Pnnn+9KFdXICbNexzP+w1UPw0fDPYIgFqkBj5mP73slZfRETOfH++yppDkV2hOqWRHgs4d19my5dFaDd0/7/2W8VmQAzK40QMobzCOh7Zq+oJzPSuhUAGSNgE2NYeSNewFA1bR3oN4IWD1KriPQcYN6ViwUrqFzfxD6JrQi6R53fWH5ivI8fF4JqnqIqYpDCoae+SajbVSPlaJtNYFBFPLyhf/GKj0B32tZvqdn7ekEdS3P3jafL/6JezWEY8n/PVfpDFT/6jILr+KpQRuQfg10QEwed+B7NNv/3w4e0tLR8WSUyzoQdeRCTLmhCIA/VIoHNLUbkDeuBQDVhrYM2Ah04u2tzVVDYHYZyFHtHujA0ozSQjDC56HVYAI3xHyC9POhc2IzQwLtvFumQrU+D5X7ABhvL9KaHgXN817mHT0n/0jIM9M8YaatNkCZd9GuB23sB+nosy9Xfarn5noYef/m2UdDJ9H+RfwUF5Guy6+bopzTP8Dny7l+nTqzbCvySIPv0sn+/3ZoGx+AMllHIK9tV5Mo05UAoEzWEchj4ofkCBSTxZgTABQfviNQFnT2zUqo+aGZDOjoCoQ40618rgf5//WaHRW7BXVdc62C+flupVxpKZ63MnmruP7vNZ8vrULaSrlc6eswYpibJwwMDLS1ENNuEHJZwNjXcJmXdrVzfI12J3F1u+8DfLedue7L5zMVCty7FImAKDzHvZoCwqEwgfojtj9ipMG7e6x2Qnb/f1L1m5FlnO50FR+AMobxStg4JjcFZbJn+XXiCrxppWjAwTG5IcgfVwKAYr1zBRZUCiNfaALQmWdAj0IPQjUecVmQNwB5CKZr4dUOwO2uXDr2DIOxPuFaOfV2gFwOrJ4ExKh7Viw2CKj/Mm0AWsNztPFj6u9Eez+BwjFhjUBxl4fe9fLLLxuJJVF1hNChp2h7pdLJCJyV0EayASICePagkFG8d83KyXgBr57d/6/W962Y1TGo01V8APLdSZhOAHLQaWmoIj9tBmp71h35Wv/Tqbu+U9O+IMhvxdBpdD0tJpmW+kMxJlUR08WICACKNNsMtHIs0j2efvppvd+c37rpx/l99Z+hs09poPQV0jR0aS13fswImF/9hfILVfXXOqStzIu4icfjp1s635Cv043Pux0mrzITaScx6i/DiByO54LRBuo9FUVpZlgeDKDOTJ69Au0EJx5BvddIvwGBoMdhW1/zBMpqTJmb9j/Luy3Ee1SWOwvF4LFYAz7znLDkByzjZqGOrNpjCXyTjvb/twN1u4oPQBlj+CX8A+r4/9QMtOH/L/zPItpuUqJMKwHg1FLfh6rXn/cxbZBvAWkJPRUAZHk6lqtUWfRmOzAN1DArTOOptM7p76RDnw5zDXIkyOVyi5LvufV3QVdSp8bVkjZb/jNnzJihlbkKmcgrwmN/2vp1uI+GPp4/yF3U55mX6vF5U8r5zzLNSxZtI8byHTwJ+Eq+0zQEyVO08Tz3oXJ6huA520EGKK2eTGz+/96jeGZsctyA1+5o/387UDcbH+DwmNwUlHHJKkRYiuhFQJDsLsOpUNu5MGW6UsFbITYjeiIASFJbHdmAIHT+t9Khj+Kq1TuocVzvJ83dcEGVgjme4l5r+GHchyguxULBACEayILVmGsOugw6kI8tPbyithCY1bVzqdJGSd/+9XmXzHJbcU/rcFtV07OjPer/o/l86Yc892RH6dReRoC03ZPPM7PbRyugrTrmr5mrIgQX4z2e4V1DOVdIK74BpT155/1IH9Z+iVkFvtrplW8Y0NRY1g7UlQETTo/JLUE53XWzIcGMQdF1AEzqqPZnjzx36tqpj8FoC4DRDwmGmv1uOvi2dFqNWV+Nyb6IG4a09Oui67n5r0JXU9YYAlWjF/lOEzwk81dQyzmXyOUqo3xiVikxGwx03IwZ+eV4zkN+LuQKl8ZqASS9kedXBFOxeAWMuAxXz+evaU8yrZNgIQiL4P8Q3qHK8v8Dz9siFq0B6R5/XdUCktARaDO7x2JjGrzqaDOAqzdZIaBNQIHcyeqAtgENfmnOL2T+joOCUrajIKDtYN1KEwEdBwml7I6VKgFusXZKNraCggoerg/A8MMPAYRK+NHrGZYR1WRV6QuNvQ9jvwBjae2sdgYY3p1qlrmWMl+kTNBI6tuSKunFo2LVhuA7zc8zqh0oMvJjtKvzzx+gpuvbFF+Ass+mel4FdYytsF8sNqbB646qABCUVxPITgeES4ROT1wB0KtPdVjyXicf1/nrDw9R7e/KDkP5bBhwBU/XQsA6UDZITMdhwimrEfrJUGswZs+w4Iyc7iFvyLQwklky0bcZ/YNaR/kN+byoxMgaAj+StwXpu3jfqB0plCsUr4qPbQgEirveAmDmB3nGwtx2HM2H+tUOBNO7LHjQUDYjjRZ4bY/aElNj0pBhG5Wmmu++awbqaBPQzTytDnQDp64yStfr39T5PBSMzj2CbS0cm+8IlP8iNGccDFKaXtKBoS1g8F0TgzcCjLoUwsI5UUtQxn9IU5sEee+lrXWh9aCurfjUfzvTlgupu9N49P3n/VWjHWXfHZOGDNuIbbVV35uBuhoTFfJG8mkHnXxcdWo77WwF6juN6IUQsI3u3G8jqOe832Ap2sc+EpNnP/Dl3gVjbwNtDW3FHN1rhkpbeWWa4NqygT9Nt/y2Ep+9dxVgwcJAQaatqR/b29K5f8jLFX7JdfZSoeYA8P/VY/ArkP/riZDbiHVV9960nh4PR3tqAvqwOD3NHgTaCVnHwaqrkb+PPvroo48++uijjz76qAJ12imAc+ItoT0hpwCSRku3FLsaNHrLYn30MScAJnPpzbn4UtD8MXnEwDM8NESPvvolvkZwqdCNRW29PccqePf3QxpOG222GgrZ1rg8lq6PMQI6kK7aGsTug7Jw+XZEDjyhXeMPGs0m6/baKVw6dG/BkOIUjgZ4VwVrcF8fAbiMaHDfceGN2scYAR3GnYGGhfufS+Ng9Py4M9rUuSc4dGXgMqCawIqQ+R6UKek09F3IvBRXIEFnopanAo8V8J4jxfxZHB0f10cfrUFnWQYKcR0y0EXXvQJpjVzB0NPj12jP5d6sK7BMrR98W488yujD4Pl82emCbXXsCtwNaNedgHpONloKlK6FFGRLxyoNQb6+MMlzVJf3DaFG6vxQyLZCAFvgM0b2FOE+xj/oJD+Csqq3ndIDLz0ANLheR1T3xfcCtOfInmV+TwmucdriswEwvgDp/it5XxNvkc8eCJo9Fdg2e64J0GZ9EI5muD9WaQjynacn9PwEadrMbvHuKO5iH3Mo6CBLQtkAJ3rhVY193Gf3+a8Qk4cN2nLOn1X7a7YDc6+qfyKUFRAJbvg5Aap6bnKvJ11wE49wOtBTmwDtqbankbsVro1VGoJ8R+qEjmIcdgPbrDQd0PP2+5hNQOfw0M1sGLgdY1YVpGXnqi0j/XQD2tLgl+DIH5jfK+SyX9N4kBkouNwvH5YDuVo3qwm0jVE4XPAMR9t6m0nLzVDk9wVAH6MPOkc4Bi7iiJhcA9JPqmQH9CTUOe241JemHM75g9rPVQbObs8V/4Tc6LNBJO/rw2IZwzAJAacDSai5OjBiS4S0nWX+rGbQFwB9jG3QMTwaPqn+quINt3qTnlWrPxqThwXayUbu2Sgmm552JgrjFK4NDXL2MQ1aB8rOyXeL2eZnA7yMyAnEtFvP/CFKVURfAPQxtkHHMCR6wroxeRDIyxqUqsw6VNBGNiy4S33B2s/VOX9S+2X+tkeqUUaDYBICCrNPxvRsWHCf0VOPQdobxPwxPaEvAPoY26BjhJgMQINa0+275L0XSoxpnSFHzRHU1703oTo6c6/BL2HtmGz6hyCnBQZtkTyLsboUyb3RqRKOj8mmH15JCujZzkHaasj8opIU0BcAfYxd0Cnct5/mrC07q6BMNm5gVdUeCqjvke0JIeArV5f6krXfOX+az8v81TDxGRiFKQgBrtoNkseiZYMw45o9GqwmaO1QQTtNmV9UkgP6AqCPsQs6hb79CRNiclNQRqNdOivfjq/lvakmQJ6Mawz7QW7DpGUPBw0Rb7gaESdhn1AQcJ81CN4G3V65DTglFrOchsGEMHXg6pQioesIRfWgjZbML0hL+S39JcjvC4A+Rg90ihUqfSPg5zG5JSi3CpSNuX4XpLHtY9CboBQNSI+4xAiGT68JO89nd/QlJOt/Q8cY7lOsRhnfkV5KU5fHYzHLZe0USavQ1z5hUAz/bkD9tswvSHfJtOYcgUYgvy8A+hg90Cm+X+kbAevH5LagrPWSJtApas6V4HM4gDYiRGriqr9/QnZVIAkAmT4JgHQmQ1YA6A6c8N2YZqjwhGNCwQYgr+lBH4L0jpi/G9BGXwD0MXqgU3yp0jcCfhuTOwLljdmnIS7rPViPbHy9mvMa+ZydAgRPPq7ZKUD1aHrufU6CQiCN/uLkWMxy+1WSAtIUQDfjhImhYAOQl6YZjY766jnzC9rpC4A+Rg90Cnf9JXQcwz4L6ulFqGOOB7QeA7mL0Bj3MrPTACHz1NgB+Gwwj4Tgp85VI2A6h1Inn2QE/CAUwq7XwbQPxDJqBSkacTMj4GamNQJ5DcOi83FEmF/QVl8A9DG6oGM4hxeuubc8y7Eb0Nb8UFqbvycmV0HaopWsgMNisun69iesE5NNVwh4ArHefZJef4H5BffrQwnHxWTTPTcgoemp0eQNEgDcjhjzC9rrC4A+Rhd0DC35CT+NycMGbWXX5XeOyVWQlnUE8ppGbA/ATNMKBcgXQoUWoIxTmZetAKybVhWyjkCGDm/qCERejQDgMqLML2izLwD6GF3QMT4BJYZz//iwT32iDQN2yHDCFYOG8e1JN4xXQvXMRe6zQkkhoDBp5Aqs2u9RWYn5RdWWwb1x/hMOjskNQX5VAIARZ35Bu30B0Mfog86RPRm44WagbkAb2gESDo3Jg0CehsR0ApBqfVoNUDtQxc9CJx+NfAa6kLxPc/4ED9hMdgOt/2n1wBODWh4aQn5WAIw48wva7guAPkYfdA7X7p8K3aSCQduBOwV1w4GvEba5YMxqCPKN4ZfwDyjtCVAIeNxaq1WGBFcbfgsl5lczOAdK2Nf0VqBMVgCIEWV+Qft9AdDH2AAdZAkoGw1I41nH0wHKavTLxgxw1F0iZjcFZTwLMHsgaH1AkE9COg01cgU2TX+C6tl53Mv82V2GagltzwqkjGG82kGhMCxnoixoqy8A+hg7oJOsBWWFwCOQ222bCgLyXLrLxp8TjtprxCJtQVnddbMRfwzmUXOMG5816C0C6S2ow5BHeNVsXuKzan84SDbCJcWOznmkXP2pxM3wUqwybNBW1vNx2Dss62GblaYD+iHB+mgPOso3oex0QGiIcyOQ595pdLNj7Qx5jr3Lh1lo0V88NtcxqPMtKCsEtAnoYtx0h2KCZSANfmnOL2T+joOCUtbToY2HoCaQDfCZJacJLd17uwFtZYOCKkD9XR21e0G2pQAXPqMfFLSPzkBn+T/IbbSdzL8T1Bys867YTNegrppA/UisQNFI6WipV5++/ZL3Ovk4Vak/PES1v+sTnkcDvGc2GtNI4cj4uD766Bx0HJcINcRlXW+zcGS5BTJ237CO5k6gHW0C+0NpdaAbaHdwR2DbOf9YAe/qkqlCIGkCvYRtHgUN2o3ZRx9dgU70dsjIO+4GdBehrr7vjNk9B227RKhB0Eg+7aDPwcFQT4TQaIB3N+CKWk4jdX4oZFvvic330cf4BJ3Y5UDjFhhrbyLkioCWf+9N61mUnz766KOPPvroo48++uijjwZg2qE9xNDl7llo6enYRx99dAAYaVycj0+bxjnMOj2dF7NmCXjel6X4sY8+xjfozOPmfHza0XGn/vjyakiykQbPctuzG5WkprEN+uijJ6CTJcccaUSWlGh3pJg/i2Gfj08bOkfdE1qrxQWxyIiDZ6nZJPR9+/sYOdDBZP50tp7o2YnACbQ5Ls7Hp+47oRSEVKTtwmLTWGzEwbP8Xgl9AdDHyIDOVc/8Z0FtffK7BW06T08Yk+fjU0/PxJtDCxV4LsENldsgCHpuZ2gGntUXAH2MLOhYhuTKMv/50LCjBDUC7Y5oh7bNStMBXbdPHd10rw61K1ALWAhK0Y6vikVnCXheXwD0MXKgU80y5he03bRD87nlWYCdgPJDZhjKe8jJlFCzAjcYGQHZ7dEJ28XiswQ8ry8A+hgZ0KFmKfML2m/YoblvexZgJ6DskBiGsgY3uSzUqkDLf1D1uf4tpFSwUKgwi8Dz+gKgj96DzrQ4lOLxC+e5P4XscO1oNcj6NQE8OkGsn5AVAB2dBdgOlG3YfitQbj7ovFCjgn9BIagpVwXDdBPBraHCLATP7Oj7kJeOZ+u53aaP2RB0lOwJPkOF8QBknI6DgVC2mQBIgT1angXYDpTtSgBQRubPxhKsMr/gXkGXsEtMnmXgmZ0KgBQsddiHofYxB4CO0gsBkOCSmwE85o3NNwVl2gmAlmcBtgNlOxYA5BtVKKveG2Tk4zE7gM9GS+oGeUgj4mKxiWGBdjoVAAltj3zvow87zDeg7Jy7mymA5X4FZa3lYjJUDe7ZCORbPyErADo6CzAL0j2dWKqeH8B9w/brQd7roewzn4Q+HbOrIM2tyddboEs8Ay0QmxkyaKPT75PQFwB9dAY6i9F3s6G1DNHdlRGQ8stD2XiCLdVk8psJgLZnASbw+btQOoREqLYHpyWubRmGdLWL7HFkMuvCMXsQyHNpcCdIgdEobmCWsp6DS8Umhgza6AuAPkYOdJheCIFshN9XoRqGzYK8ph2azy3PAhR8/jmU9cpLMM28TgSAUYcS1IK+GLOGBdrx7MMUMNWpQFdLmI1AG30B0MfIgk7TCyFgpJ6EpseOk9dRh24EymeZ36unEUn1aQmD2iftI5BHlwmZddGYNSzQjuHSslOqQ2LWsEA7fQHQx8iDjjMsV2DKvhF6xYrgupg8COQNSQBQVhffxOgaHasn+HBfn5fQSAAYCjxBdb2RGp8l1f4J0FtiE4NA3sKQ04gEpxctbSGdgnb6AqCPWQM6z7A2A1E+edE9HZMGgbyuBQDlmjJ/AmnZMgmNBIB+/llm7RQaAqvGxgTS/M00ICYoMMJRZ+1AOVchXLt/d0waBPL6AqCPWQc6kB16SNuBKe/pPmJmTBoE8roSAJSpV/t/HrMGwTwoqwHsFLNqQPpi0FWQ8/RuUOPvwOePQ9mpk0uK3WhNRhgSU2PSIJDXFwB9jA/Q+VxKFP+KSYNAXscCgPyOmT+BMlkbQEMB0A1ow5OREr4Rk03XluDqQ4LORPPF7I5A+erhpDFpEMjqC4A+xj7oePryJ2adHJMHgbxOO3TXzC8o15WG0Q60kVyStW/MH9M+AD1oYsTF0BtDhS5Anb4A6GP2AB3PuP0J68bkQSCvbYcmve2cvxko2zMBQP2PVpoJ+EtM0+f+nyGlAp2hhhR+jHp9AdDH+AedzkM6Ex6AmroEk9eyQ5M2ZOYXlO+lANih0kzA2tC7oLvDpwo8VLTp6kA7ULcvAPoYv6CzqfZnR36NasvG7IYgv2mH5vOwmF9Qp5cC4JpKM2HTk8eWeSZighGChnUeIfX7AqCPsQs6k5Fwjofq18b1+dfgl5hVyPxtQ3xRJhsSrHo+vvfQsJhfUM92EoZ8Pj51DQSS3kdBcGPlNkC7wDti0SGDNvoCoI+xCzrTMZU+1RYGz2g58idQrtH5+B73ndK8+lw7frdkWz05H5+62WlNVtC5Q7EnB6TSTl8A9DF2QWdaHUrBMLJwK7GbcdQE1oXabgPOgvJj/nx86l9UaaYG+kYMWajUg7b6AqCPOQ900jF/Pj71sx6RohoirFegvU4cgTo6GMQ2INEPCNLH+ACdNZ2Pr6+9lFXnh0K21ZPDTGjH+IgJTlU+FLN6Btps6wosyG97NJhtxLb6IcH66GO4gJEWhDwIdCL09pjcRx999DHe8LrX/X/OxqJ/r1cxCwAAAABJRU5ErkJggg==" end
atlasData="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFTlZVSAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlSPj1QGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS9/////70UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQeOb/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw5Tz4oBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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0///OQAAAAA2//97AAAAAAAAAAAYSUgYAAAAAAAAAAB9//80AAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAADcnJyAqurqwAElZWVAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPHx8cC1dXVAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAABDo////////////////////////////////5w8AAAAAB+//7FExeaebUgIAAAAAAAACUpuneDFR7f/uBwAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAOOjo4Bq6urAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANycnICVVVVAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAANsD7///////////////////////////7wDQAAAAAAAB+//////////+4CQAAAAAJuf//////////fgAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZL8/////////5UAAAAAlv/////////8kAEAAAAAkP//KAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAp//+PAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKWt7RQgp4P/5DAAADfn/3ygIRXtrKQAAAAAAAFD//+mtqqqqqqqqqqqqqqqqqqqqqqqqqqqt6v//TgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUv//jVVVVVVVVf//pgAAp///VVVVVVVVjf//UgAAAAAAAAAAAAAAAAAAA0gYAAAYSAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHT//0QAAEX//3MAAAAAAAAAAAAAAAAAs///////////////////////////////////sQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACb+/////////////3kAAHr//////////////iUAAAAAAAAAAAAAAAAAAHz/4SYm4f98AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAt///IJSXJ//8sAAAAAAAAAAAAAAAAAAV81Pz///////////////////////////zUegQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgf7//////////8gMAAAMyf///////////oAAAAAAAAAAAAAAAAAAAAB+////////fgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALv///////+6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAlUlVVVVVVVToEAAAAAAQ7VVVVVVVVUiQAAAAAAAAAAAAAAAAAAAAAB7n/////uAcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAWx//////GFQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADVpiYVAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJTi4tTAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8D////AAAAAAAAAAH///8C////A////wT///8E////A////wL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AAAH///8AAAAAAv///wT///8AAAAAAAAAAAP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56fh3A/BQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AN////z7///8AAf///wAC////Av///wAAAv///yf///9K////Uf///1D///9E////Jf///wH///8AAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T///////////GsOwAAAAAAAAAAAAAAAAAAGklVZIZYVVVVVVVVVVVVRxQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////A////wP///8E////BP///wP///8D////A////wH///8AAAAAAAAAAAAAAAP///8ANP//////////////Q////wH///8H////AAAu////iP///9L////4//////////////////////////T////Q////kv///y3///8AAAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAXMzMwv/v7+Svv7+0j7+/so////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////+9MAAAAAAAAAAAAAAMnP/////////////////////8iAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///wP///8AAAAAAAAAAAAAA////wH///8AAAAAAAAAAAAE////AE3//////////v///3D///8B////ADD///+i////9f/////////////////////////////////////////////////////////3////nP///xD///8AA////wAAAAAAAAAAAAAAAAAAAAAABv///3n8/Pza/f39/////////////////f39/cr9/f1a/Pz8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAjf398AAAAAAAAAAAAAB/7+/gAAAAAAAAAAAAAAAAV+1fz///////////////////////////zVfAUAAAAAAAAAACja////4pNIKAsLIkGDzf////drAAAAAAAAAAAAnP////////////////////////+xBgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAA////wBA/////v////////9m////AH7////4///////////////7////xf///4v///9j////UP///1H///9l////iP///9D////////////////////Y////Nv///wAD////AAAAAAAAAAAAAAAAAAAAGf7+/sn9/f3//////////////v7//f39//39/f///////////////5z9/f0AAAAAAAAAAAAAAAAAAAAAAAAAEv7+/pv+/v5z/Pr8Af///wAAAC/5+fku/v7+AAAAAf///3T8/Pya/f3+Ef///wAAAAAAAAAAAAG0//////////////////////////////////+zAAAAAAAAAEHv///jYwMAAAAAAAAAAAA8u////5cBAAAAAAAAGf7/3WFV///GVVVVVVVVVVVVZ+f//7EGAAAAAAAAAAAAAAAAAAAAAAaEhAQAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAD////AAAe////fP///8L////3////////////////////////////////////9////8L///98////Hv///wAAA////wAAAAAAAAP///8AQv//////////////af///4z///////////////////+p////MP///wAAAAAAAAAE////QP///77//////////////+////9Q////AAL///8AAAAAAAAAAAAAAAAACN/f3878/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/+/v7/////jvv7+wAAAAAAAAAAAAAAAAAAAAAAGv7+/tv9/f37/fz9Fv7+/gAAAACl/f39o/39/QAAAAAY9PT0/P39/dn9/f0Z9PT0AAAAAAAAAABR///oraqqqqqqqqqqqqqqqqqqqqqqqqqqren//1AAAAAAACjv//+vDAAAAAAAAAAjLgAAAABm9v//hAAAAAAAAEn//2EAAP//qQAAAAAAAAAAAAAn5f//sQYAAAAAAAAAAAAAAAAAAAax//9GAADx////////////////RgAAAAAAAAAD////ABf///+E////yv////n///////////////r////o////9f////X////o////+v//////////////+f///8r///+E////F////wAD////AAAAAAAD////AEL//////////f///+3////9//////////H///9Z////AAAB////BP///wT///8D////A////wT///8E////AAAD////hv/////////9////+v///03///8AA////wAAAAAAAAAAAAAAAHv8/Pz//////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8//7+/v////80+vr6AAAAAAAAAAAAAAAAAAAAAKb7+/v/////hf39/QAP7u7uBv///wAK////8fz8/PD9/P0K////AAX///8O/v7+AIf9+/3/////o/39/QAAAAAAAAAAkP//JwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAo//+PAAAAABDa//+RAgAAAAAAAAB+/f9/AAAAADfz//9SAAAAAABV//9VAAD//6kAAAAAAAAAAAAAACXk//+2BwAAAAAAAAAAAAAAAAax///lFwAAnP7/////////////2RcAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yP///8j////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAA////wBC//////////3//////////f///8f///8a////AAAAAAAAAAAAAAAD////Af///wBr/////v////7////b////Df///wH///8B////AAAAAAAAAAAAAAn+/v7l/Pz8//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////nf39/QAAAAAAAAAAAAAAAAAAAAn+/v7p/fz8/////4b9/f0AHv///8r8/PxB/v7+V/z8/P//////////Vvz8/D76+vrH/Pz8Hf7+/gCJ+/v7/////+j8/PwI////AAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACM//+vAgAUtet/AAAA6L/A6AAAAAAARfv/4gsAAAAAVf//VQAA//+pAAAAAAAAAAAAAAAAJ+X//7EGAAAAAAAX2dknAAax///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////Av///4r//////////////+n///+w////Ov///wL///8AAAAAAAAAAAL///86////sP///+n//////////////4r///8C////A////wH///8AAAP///8AQP////3////8/////P////7///+u////jP///5b///+f////Wv///wAC////AAAAAAAAAAH///8F////AHf/////////+v///4L///8AA////wAAAAAAAAAAAAA4/v7+///////+/v7+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/////9b8/PwB////AAAAAAAAAAAAAAAAAAAI////6Pz8/P/////4/f39d/7+/gDC/Pz8/////+/8/Pz+/f39/v39/e78/Pz/////wPz8/AB5/Pz8+P7+/v/////m/Pz8B/7+/gAAAAAAAACp//8AAASEhQQAAFCeIwAAIZ5SAAAEhIUEAAD//6kAAAAf+P/jDAAAgOXA/i4AALLl5bMAAAAAAACQ//99AAAAAFX//1UAAPT/4qqqqqqqqqqqqoQEAAAn5f//iAAAAAAARv//5Syx///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE////AH//////////+v///8r///9H////AAAB////AAAT////QP///0D///8T////AAAB////AABH////yv////r/////////f////wAE////AAAE////AFD//////////v////////////////////////////////////////8X////AAL///8AAAAAAAAAAf///wT///8B////zv/////////m////Fv///wAB////AAAAAAAAAAAAVPv7+////////Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/////m/Pz8CP///wAAAAAAAAAAAAAAAAAAAJn9/f3///////////////+D/f394P39/f///////////vz8/P78/Pz//////////9/9/f2B/f39////////////////l/39/QAAAAAAAAAAqf//AABG//9JAADx/58AAJv/8wAARv//SQAA//+pAAAAk///YgAAAHblwP8rAAAVg4IUAAAAAAAAD+3/2wAAAABV//9VAACr////////////////RgAAACfn//wTAAAAAASw///8///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABb///+D////zP//////////////zP///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAv///wH///8h////2v////n////4////+f////f////1////8/////X///+y////CP///wH///8B////AAAAAAAAAAAE////AEv////9////9P///2////8ABP///wAAAAAAAAAAAEL7+/v///////39/f78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////1/38/QAAAAAAAAAAAAAAAAAAAAAQ////wf38/f////+K/f39uvz8/P/////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz/////t/38/Yv9/f3/////wP39/RDv7+8AAAAAAAAAAKn//wAAF9nbGAAAnPRTAABQ858AABfZ2xgAAP//qQAAAeP/4gMAAAATt+iAAAAAAAAAAAAAAAAAAACa//80AAAAVf//VQAAFKvz////////////2RcAAAAAaP//RwAAAAAABrH////lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD////ADL////5/////////+3///8y////AAT///8C////Af///xn///+0////8P////z///////////////z////w////tP///xj///8B////Av///wT///8AMv///+3/////////+f///zL///8AA////wAB////AAz///8i////H////x////8f////H////x////8e////AAAB////AAAAAAAAAAAAAf///wH///8H////3P////////+9////AAL///8AAAAAAABN+/v7hf7+/k/+/v4I////6/38/P/////+/Pz8//////78/Pz+/Pz8/vz8/P78/Pz+/Pz8//39/f/////+/Pz8/////5D9/f0AXPz8/IT+/v5A//v/AAAAAAAAAAAB////E/7+/gAAABr19fV0/v7+oP/9///////+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/f////+f/f39dfz8/Bf+8/4AAAAU8vLyAf///wAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAADT//5IAAAAAAAAAAAAAAAAAAAAAFLXrfwAASP//awAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAGsP/lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA////wL///+h//////////////9e////AAX///8AA////wB6////7f////D///+5////b////2////+5////8f///+v///+F////AAP///8ABf///wBe//////////////+i////Av///wP///8AAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAD////AJ/////9////2P///xv///8AAv///wAAAAB8/Pz8////////////////aPz8/G/8+vz//////fv7+/X8/Pz///////////78/Pz+/Pz8///////////0/Pv8//7+/vb9/f0Y9PT0l/v7+////////////////1/8/PwAAAAAAAAAAv///5b9/f3S/v7+kP7+/j/6+vq3/fz97v39/f////////////7+/v78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P/+/v7//////////+79/f2v/Pz8Pvr6+pL+/f7T/v7+k/v7+wL///8AAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAABq//9IAAAAAAAAAAAAAAAAAAAAAIDlwP4uACL//4gAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAy////6/////P///+h////AAT///8AAf///wAb////0P////H///+0////Bf///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AAAH///8AN////z////8AAv///wL///8C////Av///wL///8B////AAAAAAAAAAAAAAAABP///wB2//////////r///86////AAP///8AAAAh9/f3/vz8/P/////X/fz85v7+/un8/PwG////2P39/f39/f0s+fn5j/79/fn9/f3+/f39//39/fL9/f1n/Pz8WP78/P////9m//z/Bf/////////Z/v7+4Pz7/P/////o/Pz8C/7+/gAAAAAAAAAp/v7++f39/f////////////////////+y/f39r/z8/P////////////39/f78/Pz+/Pz8//79/f//////////rf39/bj9/P3/////////////////////9/39/ST39/cAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAg///JgAAATgYAAAAAAAAAAAAAAB25cD/KwAI//+iAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAAc//////////r////IP///wH///8C////AAT///8AVP//////////////Vv///wAI////CP///wBX//////////////9b////AAT///8AAv///wH///8f////7////+7///9x////Af///wP///8ANP//////////////RP///wAD////AAAAAAAAAAAAAAAAAAAAAAT///8Aaf/////////+////Qv///wAD////AAAAUvv7+///////////Lv75+UT7+/uE/v39AD3+/v7/////N/7+/gCD/f39//////7+/f02+vr6AJf9+/vI/fz8AAT///+c/f39Hv///1P7+/v//////////y35+fkAAAAAAAAAAMz9/f2p/f39s/39/f//////////1f39/QA9/v7+q/79/fX9/f3+/f39/v39/fX9/f2q/f39O/7+/gDc/Pz8//////////+u/f39rvz8/Mf9/P0AAAAAAACp//8AAAAAAIL/2wAAMP39MwAA2P+GAAAAAAD//6kAAJ3//w0ABc3/9TMAAAAAAAAAAAAAE7fogAAAGP//lAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAADY///////////////9MAAAAK3/////////+P///yf///8B////Av///wAE////AFT//////////////1f///8ACP///wj///8AV///////////////XP///wAE////AAL///8B////H////+/////u////cf///wH///8D////AE3////+/////v///27///8ABP///wAAAAAAAAAAAAAAAAAAAAAE////AGr/////////+v///0D///8AA////wAAADr6+v7//////////6D9/f0AAAA0/v7+/P7+/un8/PyV/f393Pz8/P79/f3+/f39p/39/ZL9/f3/////qf39/QAAAAP///+2/f39//////r9/f0b9fX1AAAAAAAAAADj/fz8/////1n8/PyW/f39//////////+K+/v7Ef///1L7+/vs/f39///////////p/v39S/v7+w////+K/f39//////////+M/f39Yfz8/P/////a/fz8AAAAAAAAqf//AAAAAACC/9sAADD9/TMAANj/hgAAAAAA//+pAACd//8NAD3/29eSAAAAAAAAAAAAAAAAAAAAAFv//2wAAABV//9VAAAVrPT/////////////9KwUAABV//9VAAAAAAAAAAAAAAAAAAAAAAAA2P///////////////TAAAABD////7P////z///+j////AAT///8AAf///wAb////0/////D///+z////BP///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AA////wAz////8f////z///97////Af///wT///8AAAAAAAAAAAAAAAAAAAAABP///wCC/////P////H///8y////AAP///8AAAAE////y/z8/P//////////0f39/Zf9/f2s/Pz89vz8/P/9/f3////////////////+/Pz8/vz8/P////////////7+/v/////M/fz8h/39/Yf9/f3U/f39//////////+n/f39AAAAAAAAAABa/v7+7v39/df+/v7c/f39mf39/f/+/v7+/fz8//////n8/Pz/////4f38/fz8+/z4/Pz84/39/f/////3/Pz8///////9/f3//v39i/79/eT9/P3W/v7+7v39/VD///8AAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAhP//JgAM8db5XgAAAAAAAAAAAAAAAAAAAAfU//0fAAAAVf//VQAArP//////////////////qgAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAD////AKH//////////////17///8ABf///wAD////AIX////r////8v///73///9m////Z////7v////w////6////4X///8AA////wAF////AF7//////////////6L///8C////A////wL///8AG////+P////+////o////wAD////AAAAAAAAAAAAAAAAAAAAAAP///8Aq/////3////V////Ff///wAB////AAAAACT39/fZ/f39/////////////////////////////////vz8/P78/Pz+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz////////////////////////////////P/fz9FfLy8gAAAAAAAAAF////u/z8/N7+/v5x/v7+SP7+/u/9/f3//v7+/////////////////////4z9/f25/fz9q/39/Zr9/f3///////////////////////7+/uX9/f1H/v7+df7+/uL+/f22/f39BP///wAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAGv//0kAADaVXwIAAAAAAAAAAAAAAAAAAAen//+jAAAAAFX//1UAAPT/4qqqqqqqqqqqqqri//MAAFX//1UAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAA////wH///8y////+f/////////t////Mv///wAE////Av///wH///8Y////tP////P////////////////////9////8P///7T///8Y////Af///wL///8E////ADL////t//////////n///8y////AAP///8AAf///wC5/////////+L///8N////Af///wH///8AAAAAAAAAAAAAAAAAAAH///8B////DP///+H/////////r////wAC////AAAAAAAAHf7+/of+/v7d/f399/39/e39/f2v/fz95P38/P/+/v7+/Pz8/vz8/P78/Pz+/Pz8/vz8/P78/Pz9/f39vvz8/Nf9/f39/fz8/////+L+/f2H/f39Ef///wAAAAAAAAAAAAjf39+R/v39/////+n8/Pz3/Pz8/////+f8/PyM/v3+u/z8/P////////////39/f/+/v7//////////8P8/PyW/fv97/z8/P/////1/Pz86f39/f////+O/f39CN/f3wAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAA0//+UAAAAAAAAAAAAAAAAAAAAAAAAGFvU///kGQAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAAAAAAAAAAAAY/39MAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABj///94////zP////L////x////0P///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAAT///8Agv////3/////////Uv///wAE////AAAAAAAAAAAAAAAAAAAE////AEz////+////9v///23///8ABP///wAAAAAW/v7+rP39/eL+/v6g//3/Fv7+/h7///8L/v7+O/7+/vb9/f3///////////78/Pz+/Pz8/vz8/P78/Pz//////////678/PwAJf7+/iv+/v4j/v7+o/39/dj9/f2L/f39A////wAAAAAAAAAAAJ39/f3//////////6r9/f0W8/Pzu/38/Zr9/f1W/v7+wP39/ar9/f2o+/v9w/39/WT8/Pyk/f39qvz8/B/+/v62/f39//////////+X/f39AAAAAAAAAKn//wAAAACc/v////////////////6cAAAAAP//qQAAAeP/4wQAAAAAAAAAAAAAAELF+P/////////kMAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAAAAAAAAAAY/3//TAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8Af//////////6////yv///0f///8AAAH///8AABX///86////Ov///xT///8AAAH///8AAEf////K////+v////////9/////AAT///8AAAAC////ABn////m/////f///8r///8AA////wH///8AAAAAAAAAAAAAAAAB////A////wj////R/////f///+H///8U////AAH///8AAAAB////tPz8/P/////x/Pz8/////0z++/sAE/7+/uL9/f3//////fz8/O78/Pz+/f39//39/f78/P3+/fz89v38/f//////////e/z8/AAAe/z8/P/////8/fz9/////3z8/PwAAAAAAAAAAAAT8fHx9f39/f////+m/fv9AP////+k/f39AADD/f39vv39/QAAtf38/fv8+/wApf39/f/////x/f39Dv7+/gAAAAAAAACp//8AAAAA8f//////////////////8QAAAAD//6kAAACS//9kAAAAAAAAAAAAAEL7//////////2jGAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAABISEBgAAY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wL///+K///////////////p////sP///zr///8C////AAAAAAAAAAAC////Ov///7D////p//////////////+K////Av///wP///8B////AAAAAAP///8Ah///////////////g////wAF////Af///wAAAAAAAAAAAAAB////Bf///wCD//////////////+I////AAP///8AAAAAF/Pz8/r8/Pz/////Vf/8/xH///8H/v7+M////9f+/f3//////////4H9/f25/fz8/////////////v7+/////5T9/f3G/Pz8//////////+B/v3+A/+q/yL39/ck/v7+f/z8/P/////S/Pz8AAAAAAAAAAAAAC/+/v5p/v7++f38/Tz6+vrH/f39Mv7+/gAAvP39/bj9/P0AAEL+/v7B/f39Pvr6+vr9/f1t/v7+Lv75/gAAAAAAAAAAqf//AAAAAFCpqqqqqqqqqqqqqqqqqVAAAAAA//+pAAAAHvf/5Q0AAAAAAAAAAADG//64qqqpk20fAAAAAAAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAEb//7EGY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yL///8i////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAAAAC////Av///xX////k/////v////////9h////AAL///8D////AAAAAAAAAAAD////Av///wB4////+v////3////a////E////wH///8B////AAAAAA3+/v7t/Pz8/////8/9/Px1/Pz8ov39/fr9/f3//////////6X7+/sA2/z8/P/////D/fz92/z8/P////+X/f39G/X19eb9/f3//////////9D9/Pxt/v7+Wfz8/Nr8/Pz/////wP39/QAAAAAAAAAAAAAAALL9/f23/f39SPv7/gAAAGr8/Pxm////AAAG////Sf7+/sP8/Pyh/f39AAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACL//+xAgAAAAAAAAAA9/+6AAAAAAAAAAAAAAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAX5v//zv3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8AF////4T////K////+f//////////////+v///+j////1////9f///+j////6///////////////5////yv///4T///8X////AAP///8AAAAAAAAAAAP///8AQP////z////9/////v///33///8AAAH///8E////BP///wT///8E////BP///wT///8AAACH///////////////6////PP///wAC////AAAAAAAAffz8/P//////////////////////////+P7+/n/+/PwAIP////z9/f3/////WP7+/pn9/f3/////1vz8/AAb9fX1tP39/f///////////////////////////////03+/v4AAAAAAAAAAAAAAABh/Pz8/////zb6+vpy/Pz8nP39/RL+/v4AABLw8PCb/v7+bfz8/D7+/v7/////T/7+/gAAAAAAAAAAAACQ//8oAAAAAAAAAAAAAAAAAAAAAAAAAAAAACn//48AAAAAD9n//5ECAAAAAAAAAN7/7hwAAAAAAAAAAAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAAACfm/////WMAAAAAAACc/v/////////////ZFwAAAAAAAAAAA////wAAHv///3z////C////9/////////////////////////////////////f////C////fP///x7///8AAAP///8AAAAAAAAAAAAAA////wBc////9f//////////////tf///z3///8AAAAAAAAAA////z3///+7//////////z////v////UP///wAD////AAAAAAAAAAB//Pz86P7+/v/+/v7z/f39rv7+/oz9/f19/v7+B/7+/mr8/Pz/////+v39/Qz///9X/Pz8//////z9/f0g9/f3Lv7+/of+/v6E/f39zP////79/f3/////4f39/WH8/PwAAAAAAAAAAAAAAAAAGfT09M79/f3////////////////e/Pz8jv39/Y39/f3d/Pz8////////////////wf79/hLw8P4AAAAAAAAAAAAAUf//6a2qqqqqqqqqqqqqqqqqqqqqqqqqqq3q//9OAAAAAAAn7///sQ0AAAAAAAB3//+iAAAAAAAAAAAAAAAAAABJ//9iAAD//6kAAAAAAAAAAAAAqf//AABi//9JAAAAAAAAJ+X//WMAAAAAAAAA8f///////////////0YAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAAAAAAAAD////AD/////W///////////////+////y////4f///9d////Vv///1b///9r////k////9H////////////////////T////Nf///wAE////AAAAAAAAAAAAAA////8r/v7+Gf7+/if+/v7w////wP39/Rn+/v7b/fz9/////6z9/f0AD////+38/Pz/////n/39/S35+fn5/f39vP39/QP///8p/v7+Mvn5+Qr///8AAAAAAAAAAAAAAAAAAAAAWf7+/vH9/f3////////////////////////////////s/f39V/z8/AAAAAAAAAAAAAAAAACz//////////////////////////////////+xAAAAAAAAAEDv///lZQQAAAAABdX/7QAAAAAAAAAAAAAAAAAAGf7/3mJV///GVVVVVVVVVVVVVcb//1Vi3//+GAAAAAAAAAAjnlIAAAAAAAAAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAB////A////wAAAAAAAAAAAAAD////Af///wAAAAAAAAAAAAAAAAAAAAP///8AEP///5f////3//////////////////////////////////////////////////////////T///+b////Hf///wAE////AAAAAAAAAAAAAAAAAABs/Pz8/////7n9/PzF/Pz8//////r9/f0o////AABp/vz8//////////+v/Pz86f39/f////8S/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAv+fn5gv7+/oH9/f2A/f39gP/9/YP9/f2D/v7+KP///wAAAAAAAAAAAAAAAAAABXzU/P///////////////////////////NN6BAAAAAAAAAAAJ9n////jlUkoDA/V/+0AAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wP///8D////BP///wT///8D////A////wP///8B////AAAAAAAAAAAAAAAAAAAAAAAAA////wAAK////4X////M////7f/////////////////////////p////wv///4D///8n////AAAD////AAAAAAAAAAAAAAAAAAAALPn5+fn9/f3///////////////9c/Pz8AAAAAJn7+/v///////////////+u/f39Av///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPivf///////////+iAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAAACb///9I////Vf///1P///8/////H////wAAAAL///8B////AAAAAAAAAAAAAAAAAAAAAAA5+vr6of7+/p7+/v47+vr6AAAAAAAAXP7+/p/+/v55/Pz8Cf7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAekeL////////ZGAAAAAAAAAAAAAAAAAAAAAAAGElVZIZYVVVVVVVVVVVVVViGZFVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////BP///wAAAAAAAAAB////BP///wL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnqJuDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////Av///wP///8E////BP///wP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABNWyDnp6CazMBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC1/p6qqqqqnfy0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACNKSiIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB+T5P//////////45IeAAAAAAAAAAAAAAAAAAAAAAAAAGn6///////////5ZwAAAAAAAAAAAAAAAAAAAAAAAjZNIQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADT6+vp//Pz8p/39/af9/f19/vz+Mvn5+QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAx+fn5f/7+/pP9/f5n/Pz8Ev7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUdP/////0lAAAAAAAAAAAAAAAAAAAAAAAAAAEI34////////////////94sPAAAAAAAAAAAAAAAAAAAAAC36//////////////ksAAAAAAAAAAAAAAAAAAAAMNb///6wJAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEP///6T9/f3///////////////////////////////+h/f3+Dv7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB6/Pz8/v7+/v///////////////+L9/f01+vr6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAjP//////////igAAAAAAAAAAAAAAAAAAAAAAKNr////ik0goCwsnR5Pj////2ScAAAAAAAAAAAAAAAAAAAB///9iAwAAAAADZf//fgAAAAAAAAAAAAAAAAAAFOj///////iIDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEv7+/s/9/f3///////7+//77+/z++/v8/vv7/P77+/z///7//////8z9/f0Q////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS+/v7////////////////////////////////9fz8/RX+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAbv//+6RiY6b8//9rAAAAAAAAAAAAAAAAAAAAQe///+NjAwAAAAAAAAAABGTk///vPwAAAAAAAAAAAAAAAAAAp///AwAAAAAAAAP//6YAAAAAAAAAAAAAAAAAAHX//6xfy////+ZeAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGv7+/hn+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALP8+vz//////vv7/P77+/z++/v8/vv7/P77+/z++/v8/vv7/P77+/z/////rPz8/QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////2fv7/P/////p/Pz9yfz8/Kj9/f2M+/v9evz8/IX+/v4h/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEvD/9j8AAAAAQfb/7xEAAAAAAAAAAAAAAAAAKO///68MAAAAAAAAAAAAAAAADbH//+8nAAAAAAAAADFVWIZkVcb//1VVVVVVVVVV///GVWSGWFUxAAAAAAAAAACi//8LAAJj6f///8c1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABW/Pz8zf39/vX9/P35/fz9yf39/Tv6+voAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAET7+/////////79/v/+/v///////////////////////////////////v7///7+/v////87/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH78/PxW/v7+Q/7+/kz7+/tk/v7+ff78/o39/f2V+/v9m/39/YD9/f1S+/v7Gf7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGL//3UAAAAAAAB4//9gAAAAAAAAAAAAAAAAENr//5ECAAAAAAAAAAAAAAAAAAACkf//2Q8AAAAAADD9/////////////////////////////////TAAAAAAAAAAqf//AAAAAAuA+P///qIYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABM+/v7////////////////8f38/db9/f3H/f39HPX19QAAAAAAAAAAAAAAAAAAAAAAAAAAAACx/Pr8///////////9/Pv87vz7/OL8/P3c/Pv83Pz7/OT7+/zw+/v8/vz7/P//////////pf37/QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIff392/8/P6o/f3+5P38/f/////+/Pz9+/z7/PL8+/zs+/v86/z7/Pr8+/z///////////r+/v5h/Pz8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACV//8cAAAAAAAAHv//kwAAAAAAAAAAAAAAAI3//68CAAAAAAAAAAAAAAAAAAAAAAKx//+KAAAAAAAw/f////////////////////////////////0wAAAAAAAAAKn//wAAAAAAACW0////9IAHAAAAAAAAAAAAAAAAAAAAADX6+vqh/v7+zP39/av+/v4s/v7+sfz8/P///////v7+m/7+/iz+/v4ABv///wj///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAc/z6/GX+/v47/v7+JPf39xf+/v4S/v7+D////w////8R////Fv7+/iL///85/v7+Y/7+/m36+vwAAAAAAAAAAAAAAAAAAAAAAAAAAAAK////nfv7+/39/f3/////8/38/aH9/f2P/f39u/79/rb9/f2w/Pz9qP39/ZH9/f1g/Pz/7f38/f/////h/f3+Qv77/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAov//BwAAAAAAAAj//6IAAAAAAAAAAAAAAB/4/+MMAAAAAAAAAASEhQQAAAAAAAAADeX/9x4AAAAAADFVxv//VViGZFVVVVVVVVVVZIZYVf//xlUxAAAAAAAAAACp//8AAAAAAAAAAETW////2kwAAAAAAAAAAAAAAAAAAFz8/Pz/////////////////////7/z8/Or9/Pz6/f39h/37/Sb+/v4O7OzsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAL///8o+Pj4Uvv7+23+/P6I//3/p/37/b78/P3P/Pz82fz7/N38/P3c/Pz91vz8/cr9/P24/Pz8nv39/X78/Pxi/Pz8Rf7+/hz+/v4AAAAAAAAAAAAAAAAAAAAAAAAAALX8/P3p/v3++/39/eP+/v5I+/v+Zvz8///////////////////////8/Pv8ovv7/ar///9Z/vz+Cv///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIn//zIAAAAAAAA0//+IAAAAAAAAAAAAAACT//9iAAAAAAAAAABG//9JAAAAAAAAAABl//+RAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAABW/x////uyoAAAAAAAAAAAAAACD///////////7+/vv8/Pz8/f39+Pz8/P///////////vz8/Ob8/Pz/////8v7+/pX9/f0F////AAAAAAAAAAAAAAAAAAAAAAAAR/7+/pr+/f7Y/f39/fz8/P/////////////////////////////////////////////////////////////////////////////////////1/Pz8zPz8/Yr+/v46+vr6AAAAAAAAAAAAAAAAAAA8+vr6t/7+/of9/f1A////Jvj4+Br+/v4k/v7+E/7+/rv8/P3///////z8/f78+/z/////2vv7/AT///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABG//+qAAAAAAAArf//RAAAAAAAAAAAAAAB4//iAwAAAAAAAAAAF9nbGAAAAAAAAAAABOT/4gEAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAGZn9///6kQ4AAAAAAAAAAACN+/v77f39/WP8/Pw/+vr6Jv7+/hr+/v6Z+/v7//////L8/Pz/////////////////////i/39/QAAAAAAAAAAAAAAAAAAAAAu/vn+xv39/f///////////////////v/+/Pv8///////////////////////////////////////////////////////////////////////8/P3//Pz9/////////////////////7n9/f4k/v7+AAAAAAAAAAAAAAAm+Pj47v38/f///////////////+n8/Pyz/f39ff7+/k3+/v6k+/v94P7+/v///////////////6r8/PwAAABT+/v7FP///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAtL//5MLAAAMlf//0AIAAAAAAAAAAAAANf//kQAAAAAAAAAAAAAAAAAAAAAAAAAAAACU//8yAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAOcv////mVAAAAAAAAAAB////Tvv7+xfz8/MAAAAL5+fn2v39/dD9/f0X/v7+Lv7+/oz9/f3V/f399P38/fT9/P0L/v7+AAAAAAAAAAAAAAAAAAAAf/r6+v////////////7+//78+/z+/Pv8/v38/er8+/yd/fv9dPz8/F/8/PxO/vv+Rv7+/kP++/5F/v7+TP77/lv8/Pxw/Pz8jf37/cH8/Pz8/Pv8/vz8/f77+/z++/v8///+////////////bPz6/AAAAAAAAAAAAAAM////1v39/f/////++/v8//79/v//////////////////////////1/38/Zn+/f5x/v7+i/39/cT+/v5N/vv+ACX4+P66/v7+/////7T8/P0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAz9f//8Li48f//9TIAAAAAAAAAAAAAAGr//0gAAAAAAAAAAAAAAAAAAAAAAAAAAAAASv//aQAAAAAAAKn//wAAAABQniEAACGeUAAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAACYuj///9oAAAAAAAAAAAAAAAAmv37/f////85/v7+AAAAB/7+/nb8/Pz//v7+D////wS/v78AAAAAAAAAAAAAAAAAAAn+/v5z/Pz80P79/v/9/f7///////////////+y/fz9Cf7+/o7+/v6e/fv9nv37/aD7+/ug+/v9oPv7/Z/7+/2e/fv9m/7+/nv8/PwT/v7+9vz7/P////////////////78/PzN/f39avz8/Ab///8AAAAAAAAAAAAE////rP39/f/////++/v8//38/f/////7/Pv8///////////++/v8//z8/f//////////5P7+/lX8/PwAAFH7+/7v/f39///////9/f7/////Y/78/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD7q////////6D0AAAAAAAAAAAAAAACE//8kAAAAAAAAAAAAADExAAAAAAAAAAAAACf//4IAAAAAAACp//8AAAAA8/+dAACd//MAAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAPjfv/8g4AAAAAAAAAAAAAGvX1/v39/f3S/Pz8AAAAAAAAS/v7+x/+/v7X/f39a/r6/AAAAAAAAAAAAAAAAAAAAAAr/v7+Xvz8/Iz9/f20/f39hP39/UD7+/vs/Pz9afz8/Gv6+vxr/Pr8a/r6/Gv8/Pxr/Pr8avz8/Hr+/v7o+/v8Jfj4+Lf8/Pyw/v7+i/37/V38/Pwq+Pj4AAAAAAAAAAAAAAAAUfv7+////////f39/vz8/f////9s/Pz8JP7+/k/+/v7H/f39//7+/v78+/z+/Pv8//38/f///v+W/fv9yPz8/Z/9+/3///7///////77+/z++/v8/////838/P0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEHzL8/PLew8AAAAAAAAAAAAAAAAAnv//DAAAAAAAAAAAADD9/TAAAAAAAAAAAAAM//+cAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAB7//9DAAAAAAAAAAAAAGP8/Pz/////jf39/QAAAAH///8AAACy/Pz8//////z9/f4h9/f3AAAAAAAAAAAAAAAAAAAAAAAAAABA////9f38/Sr+/v4G////Bv///wb///8G////Bv///wb///9g/Pz89vv7/BD///8AAAAAAAAAAAAAAAAAAAAAAAT///+p/f3+//////////+e/f39AAAA3v38/f/////++/v8/vv7/P////+8/Pz9pvv7+//////////////+//77+/z+/Pv8/////9n8/P0t/v7+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ3//w0AAAAAAAAAAABV//9VAAAAAAAAAAAADv//mwAAAAAAAKn//wAAAAD//6kAAKn//wAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAe///RAAAAAAAAAAAAACX/f39/////3P8/PwAAf///wAAJfj4+KT+/v6K/v3+/////6v9/f3t/f39w/38/QAAAAAAAAAAAAAAAAAAAAAAAAAAOvr6+v/////9/Pz99Pv7/PT8+/z0+/v89Pv7/PT8+/z0+/v8/////+z7+/wO7OzsAAAAAAAAAAAAAAAAbvz8/Lv+/v67/Pr8uvz8/bz9/f21/f39Ef///4T9/f23/f39BP///wAAj/37/f///////v3+/vz7/P78/P3//v3+i/39/f/+/v////////z7/P77+/z//fz9/////8D9/f0V8vLyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACE//8mAAAAAAAAAAAAVf//VQAAAAAAAAAAACj//4EAAAAAAACp//8AAAAA//+pAACp//8AAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAPjfv/8g0AAAAAAAAAAAAAq/39/f////+H/f39AAAAGf7+/uX9/f3+/f39/////7n9/P0AO/r6+v////9n/Pz8AAAAAAAAAAAAAAAAAAAAAAAAADr+/v7////////////////////////////////////////////////s+/v8D+7u7gAAAAAAAAAAAAAAC+fn58b8+/zj/v7+4vz7/OL8+/zj/v7+uvz8/QAAAAAABv///8H9/P3c/v7+9Pz7/P//////////2Pv7/B/+/v6D/f394P39/f///////////////6X9/f0F////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACNKVVVVVVVVVVVJIQAAAAAAAAAAAAAAa///SQAAAAAAAAAAAFX//1UAAAAAAAAAAABK//9oAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAJj6P///2YAAAAAAAAAAAAAAJ39/f3/////xP38/Bz+/v46/v7+SP7+/tj9/f24/f39BP+//0n+/v4H/v7+AABg/Pz8/vz8/Bj///8AAAAAAAAAAAAAAAAAAAAAAAAp+Pj4/////////////Pz8//z8/f/8/P3//Pz9//z8/f/8/P3/////6/z7/AAAAAAAAAAAAAAAAAAAAAAAAABB/v7+w/39/er9/f3F/f39cPz8/Jz7+/28/f39nf39/Yv+/v6L/f39qf39/VT7+/sAAAz///9g/Pz8xP39/Yz9/f0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUdP////////////////RTwAAAAAAAAAAADT//5MAAAAAAAAAAABV//9VAAAAAAAAAAAAlv//MAAAAAAAAKn//wAAAAD//6kAAKn//wAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAADnL////5lQAAAAAAAAAAAAAAABy/Pz8//////38/Pz1/Pz8////////////////1P39/Y79/f0h/vf+LP7+/k/+/v5M+/v7JP7+/rX9/f2y/f39AAAAAAAAAAAAAAAAAAAAFv7+/lT7+/u0/v3+jP37/YT7+/37/v7+////////////////////////////////8v39/WT8/PyX/f39nP39/UD///8P////AAAAAAAAAAAU////gf7+/on9/f2H/f39iP///4D9/f0C////k/39/eH+/v6a+/v9o/v7/bn8/Py5/Pz9tv39/c38/P3Z/fz92/7+/r79/f03/v7+EP///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAjP////////////////////+KAAAAAAAAAAAB4//jBAAAAAAAAAAAVf//VQAAAAAAAAAABOT/4QEAAAAAAACp//8AAAAA//+pAACp//8AAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAGZn9///6kQ4AAAAAAAAAAAAAAABo/Pz85f79/f///////////////////////v7+/vz8/P////////////7+/v/////////////////////r/Pz8/////1T7+/sAAAAAAAAAAAAAAAAAAFD7+/v///////////////9//Pr8Pf76/kv+/v5N+/v7TP77/k37+/tN+/v+Sf7+/jf6+v6P/f39////////////////MPn5+QAAAAAAAAAAcvz6/P/////////////////////E/fz9Bf///yX+/v41/v7+jf39/cn+/v7b/f39evz8/Ij9/f2u/v7+o/v7/aD9/f2a+/v97fv7/Or9/f22/f39dvz8/Aj///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAbf//+6RiVVVVVVVVVVVipfz//2sAAAAAAAAAAJL//2QAAAAAAAAAAEn//0kAAAAAAAAAAGf//5AAAAAAAAAAqf//AAAAAP//qQAAqf//AAAAAP//qQAAAAAAAAAAAACp//8AAAAAAAAAAAAFb/H///+7KgAAAAAAAAAAAAAAAAL///+T/f39///////////3/Pz84vz8/Nz8/Pzu/Pz8////////////////////////////////+fz8/OH8/Pzk/Pz8/Pz8/P//////////fvz8/AL///8AAAAAAAAAAAAAJP7+/mP+/P5z/Pz8Xvz8/O39/f3//////////7D8/P0AAAAAAADE/Pv8///////////t/v3+V/78/nX8/PxY/v7+Hf7+/gAAAAAAAAz///8U////FPLy8hT///8U////Af///wAATf77/u39/f6k/v7+Sfv7+6f9+/3/////////////////////+vz7/P////////////////////+N/f39AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEvD/9UAAAAAAAAAAAAAAAABB9v/vEQAAAAAAAAAe9//lDQAAAAAAAAAEhIQEAAAAAAAAAA7m//YdAAAAAAAAAKn//wAAAAD9/6cAAKf//QAAAAD//6kAAAAAAAAAAAAAqf//AAAAAAAAAABE1v///9pLAAAAAAAAAAAAAAAAAAAM6enpnf39/Yf+/v5J/v7+Df7+/gAABL+/vzL++f6D/v7+uv39/cP9/f2g/f39UPv7+xDv/+8AAA3+/v5L+/v7iP///5D9+/0G////AAAAAAAAAAT///+H/f39z/7+/vr8/P3//////////6P9/f0//vr++f38/f/////5/Pv8F/Pz8wAAAAAq/vj+///////////4/f39Rvv7+6z8/P3///////////b8+/zI/f39f/z8/AP///8AAAAAAAAAAAAAAv///wL///8p/vj+If7+/rL9/P3///////38/f/+/v////////////////////7//vz7/P78+/z//v7++/38/Sb+/v4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGL//3UAAAAAAAAAAAAAAAAAAHj//2AAAAAAAAAAAIv//7YDAAAAAAAAAAAAAAAAAAAAAAKy//+IAAAAAAAAAACp//8AAAAAnPNQAABQ85wAAAAA//+pAAAAAAAAAAAAAKn//wAAAAAAACa1////9IAHAAAAAAAAAAAAAAAAAAAABv///wAAAFn8/Py1/f390f39/aj+/v5D+/v7AAAAADT6+vqc/f390v7+/sH+/v5p/Pz8AAAAA////wAAAAAAAAAj9/f3/////////////////vz7/P////+K/fv9efz8/P///////fz9/////0j7+/sAAAAAafz8/P/////+/Pv8/////2f8/Pyc+/v7///////8+/z///////////////8e////AAAAAAAAAAAZ/v7+wf38/dr9/f3o/Pz97vz7/P/9/f3//////vz7/P//////////cfz8/H/8/PzR/f39///////////+/Pv8/vz7/P////+u/Pz9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACV//8cAAAAAAAAAAAAAAAAAAAe//+UAAAAAAAAAAAP2f//kQIAAAAAAAAAAAAAAAAAAAKT///YDgAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAACp//8AAAAADID4///+ohgAAAAAAAAAAAAAAAAAAAAAAA3+/v6Y/f39xf7+/vb8/Pz/////2fz8/Lf9/f3m/f39/////+j9/P2c/f39k/39/dr9/P3/////8f38/Ln9/f3T/f39//////r9/f29/f39jv39/Qz///8AAAAAAAAAS/v7+////////Pv8/vv7/P77+/z/////jf39/l/8/Pz0/v7+//////////+D+/v9AAH///8AAKz8/P3//////////+L+/f5T+/v+pP39/f/+/v/++/v8/vv7/P/9/P3/////Qvv7+wAAAAAAAAAAZfz8/P////////////////////////7//vz7/P//////////ZPz8/AAAADb6+vrq/Pz9//7+/v78+/z//f3+//79/oP9/f6J+/v9C/7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqP//AQAAAAAAAAAAAAAAAAAAAv//qAAAAAAAAAAAACfv//+xDQAAAAAAAAAAAAAAAA6z///uJgAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAov//CwACY+n////HNQAAAAAAAAAAAAAAAAAAAAAAAAAAFvPz83D8/Px2/v7+M////wAAAf///0z7+/u0/v7+8P39/fX9/f3D/f39XPz8/Aj///8AADL+/v55/v7+d/7+/h3+/v4AAAAAAAAAAHn6+vz//////vv7/P77+/z++/v8/vz7/P////+e/f3+Qvf3+939/f3/////vPz6/AAAAAj////m/Pz8/////7/9/f0/+vr6vP39/f/////++/v8/vv7/P77+/z++/v8/////236+vwAAAAAAAAAAKv9/P3//////vz7/P///v//////////////////////avz8/AAAAAAAevz8/P/////+/Pv8/vz7/P/9/P3//////////4D9+/0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAD//6kAAAAAAAAAAAAAQO///+VlBAAAAAAAAAAABGfm///uPwAAAAAAAAAAAACn//8DAAAAAAAAAAAAAAAAAAAD//+mAAAAAAAAAAAAAHT//61iy////+ZeAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8H/v7+AAAAAAAAAAAAAAAAAAAAAACn+/v7//////77+/z++/v8/vv7/P77+/z//Pz9/////7j8/P0x+fn57/39/fH8+/wE////AAAz+vr6/////8X8/P0v+fn52v39/f/////++/v8/vv7/P77+/z++/v8/vv7/P////+Y+/v9AAAAAAAAAAn+/v7m/Pv8///////////+/Pv85P38/cH9/f2W/v7+T/7+/gAAAAAAAA/////s/fz9//////78+/z///////////v+/v6J/f39AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAA//+pAAAAAAAAAAAAAAAn2f///+OVSSgMDChKluT////YJgAAAAAAAAAAAAAAf///ZQMAAAAAAAAAAAAAAAADZv//fgAAAAAAAAAAAAAU5///////+IgNAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0Pz8/P/////++/v8/vv7/P77+/z++/v8/vv7/P/8+/z/////Q/7+/rP8+vz/////Yfz8/DT+/v40/v7+kf37/f////9q/Pr8ffz8/P/////++/v8/vv7/P77+/z++/v8/vv7/P77+/z/////wvz8/QAAAAAAAAA++vr6///////////c/fz9K/7+/gr///8AAAAAAAAAAAAAf/r6+v//////////6v39/Y/9/f0q+Pj4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgv/YAAAAAAAAAAAAAAAAAAAAANj/ggAAAAAAAAAAAAAAAA+K9/////////////////aIDgAAAAAAAAAAAAAAACz5////////////////////////+SsAAAAAAAAAAAAAAC/W///+sCQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGf70/v///////////////////////////////////////////////378+vx9/Pz8////////////////////////////////Pf7+/sf8+/z///////////////////////////////////////////n8+/wM////AAAAAAAAGP///13+/v5e/v7+Jv7+/gAAAAAAAAAAAAAAABH///+4/f3+df7+/hXy8vIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAWSQQAAAAAAAAAAAAAAAAAAB6R4v//////////4ZAdAAAAAAAAAAAAAAAAAAAAZ/n/////////////////////+WYAAAAAAAAAAAAAAAAAAjVLHwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABT///9v/Pz8bvz8/G38/Pxu+vr8bvz8/G78/Pxu/Pz8bfz8/m78/PxB+/v7Iv///27+/v5v/Pz8cPz8/HD8/Pxv/v7+afz8/BD///9e/Pn8bv7+/m78/Pxu/Pz8bvz8/G76+vxs/Pz8bfr6/G7+/v5r/Pr8Df7+/gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEyaYGenYFpMgAAAAAAAAAAAAAAAAAAAAAAAAAsfqeqqqqqqqqqqqqqqqqnfSsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAARLk1GLxMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHpHi///////////hkB0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGElVVVVVVVVVVVVVVVVVVVVVVVVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATJpgZ6dgWkyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABGCgBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABpJVVVVVVVVVVVVVVVVVVVVVVVVSRkAAAAAAAAAAAAAAAAAAAAAAAAAAB3e//+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADJz////////////////////////////+mgsAAAAAAAAAAAAAAAAAAAAAABna////5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ9nZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAJz///////////////////////////////+aAAAAAAAAAAAAAAAAAAAAABXU/////7cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//0YAAAAAAAAAAAAAAAAAAAAAAAAAABn+/91hVVVVVVVVVVVVVVVVVVVVVVVVYd7//hgAAAAAAAAAAAAAAAAAABPR///9//9nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//7AEAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9hAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAAAAAAAAAAAAAA/L///OyP/9GQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAvD///RIfn/wgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABhJdnZVVVVVVVVVVVVVVVVVVVVVSRcAAAAAAAAAAAAAAAAAAAAAALX//94dAAAAAAAAAAAAAAAAAAAAAAAAAAAESRYAAAAAAAAAMTEAAAAAAAAAFkkEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQgIERAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
return Library
