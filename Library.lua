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
local cells = {home=0,layers=1,sliders=2,search=3,down=4,close=5,minus=6,check=7,plus=8,sparkles=9,activity=10,clock=11,grid=12,bell=13,settings=14,folder=15,keyboard=16,palette=17,save=18,list=19,user=20,info=21,trash=22,play=23,moon=24,target=25,resize=26,restore=27,undo=28,image=29,bolt=30,chart=31,eye=32,["rotate-ccw"]=33}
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
            local path="Aetheris-Rose-Logo-2.png"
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
    w:SetAccent(o.Accent or o.Theme or "Rose")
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
function Window.png() return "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" end
atlasData="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFTlZVSAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlSPj1QGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS9/////70UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQeOb/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw5Tz4oBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAABP///9ywN13WfQAZZdGDpPn+rtb//6nR//eRvf/RUH3/kBY4/6MQPf+xFkX/xzpp/99zn//qgrL/8IS0//Cjy//Xe6L/42eV/+53pv/2hbb/32CQ/9BNelKrPl0KmUxmAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9iAAAAAFX//1UAAAAAVf//VQAAAABi//9JAAAAAAVf0v/////TYAYAAAAAAAAAAAZe0f/////UYQUAAAAARv//////////////////RgAA////////////RgAAAAAAAAAAAAAIdOD/////////8p0eAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABn0o9b/oCJFi1sAC6z+2Pb//9Hu//rG4//+1e//33+j/54dRv90DSz/hw8y/5wLNf+vFUT/tBxM/74qXf/VZZL/5I21//aYw/+/SXH/0mWO/8lLd//tbp2A8Zm9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGf7/3mJVVVWO//+OVVVVVY7//45VVVVi3//+GAAAAAAAAAA8s/7////ogBIAAAAADW/i/////8RNAQAAAAAAAASEqqqqqqqqqqqqqqqqhAQAAP//4qqqqqqqhAQAAAAAAAAAAAAAAAAAMG+Mo5J6SAcAAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADrajtgA0ulh1/IsPL82YUmj//9Lt//vO6f/71O3/8tnq/+l+p//uXZP/uTll/30UM/9uDCv/iAkw/7ctWP+hHUb/jRc7/7s7Z//faJf/42+d//CRvP/sirX/8X+q9PGRtxvZqbwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAxpfr////yjiMijPH////7pzMAAAAAAAAAAAAAAAAAAAAAAAAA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CRH/JAIE/4YUMP+iIEj/SQAR/UkrNP7enrv//9n0//3h8//75fX//eP4//7O7P/fj7L/ozJX/4sYOv+JFTb/SAMQ/1cJGv9jCCD/VgMW/pYROaiWIUQTGhoaAIq6O2f/yyda/4kKKu13Eik3ahIpAAWZzJnlynmZ//6Ivv/6Y6L/8kWI/+5Bgf/kPHv/4zx9/99Igv/RUH//0Et8/8tHd//HRXT/xERz/8RDcf/FQ3H/yUJy/8pLev/skrb/+nuq/85Pev+cIED3nBxB/7QkUf/kQnr23lGE8bQuV1eJKUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACC//////////////////////////+CAAAAAAAAlP//5raGVSUCAAAAAAAAAAAAAAAAAiVVhrbm//+TAACC/////////UkAAAAAhv//PwAAAAAAYu///////4IAAJ7//wwAAAAAAAAAAABV///FPQAAAAAAAAAADP//nAAAAAAAAAAAAAAAAAAAAAAAAAAAWtekvf/1r9T/9n2y/7cpV/+eEDr4tzBXSlYKGHU4AgZwdCI25PyaxP//qtT/7qLJ/9Y/fP/fQYD/4UOE/+RFh//qSY3/8EyQ//BLjv/1Z6X/3mGS/9tShf/dWIv/3lmM/+Ncj//nYZHjdxwyjDIBB/9GBxH/UA4a/ywHCv8ZAAD/ghQ2/+ppnP/9ttf//9Xw//zm9P/+6Pj//+j8/++z0f/EWYD/oSRL/5siSP+SHED/aAwl/0oCFN1CAg7edAwn/3YIJv9mAR39iRM1xZ0gRM2rK1L/sDVZ/4gNL/99GC9uahIpAAAAWJwxUf/ERXX/4Heo//2Auf/7XJ//91GT/+9Ukv/iXpH/31yO/9xXif/XU4P/00+A/9BMff/NSXr/zEh5/81Hef/PTn//xU93/6okTf+1I07znhs+/54cQ/+rIkr/sBlE/9g0bf/uYpnT7IGvC/7+/gAGqn9/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgv//////////////////////////ggAAAAAAAJT//+a2hlUlAgAAAAAAAAAAAAAAAAIlVYa25v//kwAAgv//////7V8AAAAAAD///4YAAAAAS/7///////+CAACd//8NAAAAAAAAAAAAMP3///+9PQAAAAAAAA7//5sAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAACItAACunjla/9x5oP//osr//5jC//qFsv/4eKj/7liN/+lPiP/tV5T/7U+M/+JBfv/YOHT/0jVv/84ybP/GL2f/wi9n/8VAdP+4KV3/rh5Q/68iU/+wI1X/nRdE/6AkTv/ZUYX/5qnH/+RGgP+dDTb/jR5A/+JxnOjha5N/7nigIv/D6AAAAAAAAAAAAAAAAAAAAAAAAACD/v//////////yQwAAA3K///////////+ggAAAAAAAAAAAAAAABvL/////////////9AeAAAAAAAAAAAAAAAAAAAAAAAAAAABvf///////7sAAAAAAAAAAAAAAAAAACzQ///////////MJAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFtDc3PL0tNL/+nuz//iCuP/5iLz/9o2+//l8sv/4da3/82ag/99Oh//OQXX/vCxc/74+a//vj7j/mSVK/0YBEf9VBBr/TgYY/2UDHf+DDTH/oytQ/8lPev/3can/yENx/5wjRvqKFz2Kgxs7Oh4AAD8QAAAmDQAAANhSHin/VgES/6QgRHqjOFUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIBrCSP/pjtf/+WFrv//o83//5rE//mFsv/yZZj/6k+H/+5Lif/zUZD/6UmF/9w8ef/SNG//yC9o/8ErY/+/NGn/xk17/8NCcv+0Ilb/phhI/6UeTf/ZR37/5YOu/9xbiP+sEUL/ewMo/1sDGv9zDSr/lB5D/7AzW/ayS2yuu198Trpyhgy/lKoAAAAAAAAAAAAAAAAAAAAm/v////////////95AAB6//////////////4lAAAAAAAAAAAAABbg///ugjMMDDSD8P//3hUAAAAAAAAAAAAAAAAAAAAAAAAALv//xyQkyP//LAAAAAAAAAAAAAAAAA/i/////////////9wOAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAITryNz//5rM//d3sv/6iLz/+JDA//iIuv/5frL/+XSu//Vlov/oT4z/4kF9/99TiP+4UHX/0G2Q/14DHv9DARb/RAIX/2sLJf9QBRX/UwQW/3ABH/9/Diz/kyRE/9xVh//wWZGvuzhkAAAADQBOE6RpLTz/dg4q/4MPMP+LLEmvnS5QDP+U1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA7pDxa/30PKv9kCCH/qUls/++Uu///rNX/+4m3//Rsnf/uXZL/60qH//NOjv/xUY//60uI/9w8ev/ILmf/vCVc/7smW//BR3L/3WyZ/9hRhf/PRnn/84u2/+Fhkf++F0r/aQ8m/28JJf9aCSD/gyVC/7Y7ZaSsWHQvOwAASHscOEKSSVwSqX+NAAAAAAAAAAAAAAAAAAAAUv//jVVVVVVVVf//pwAAp///VVVVVVVVjf//UgAAAAAAAAAAAAG///+/FAAAAAAAABbB//+7AAAAAAAAAAAAAAAAAAAAAAAAAHb//0QAAET//3QAAAAAAAAAAAAAAABt//+uWFVVVVVYu///nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABPW8fHv8qvN//x2sf/4hbr/+Y6///qXxP/6iLv/+n61//t4sv/4ZaH/9VGT/+xnn/+dLVX/kTVV/5pAXv9aAB3/Wggj/1QGIf9VAxz/Xwcd/0AFEf9FARD/XwQb/3IOKP+fIUX/xUJw9exlm6DnXo9euDNcY5czT62dM1X/kQwy/4sNMf+mHkj/aRQq/3MaMOiaNVR0nkFeHplEVQH///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUJkpSf+MIj3/OgMKni0AAKB3FjT/tFd4//iawv//k8D/93en/+9pm//sU43/8UyK/+1Qjf/qTIv/3z56/8QuZP+3JVn/rRdJ/6IjTf+0UXj/v1yC/+GJrv/BKFj/gQst/2YKIv95ES//kiJH/7hIb//SWYXj1XebBP///wAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAD//6kAAKn//wAAAAAAAFX//1UAAAAAAAAAAABR///KCQAAAAAAAAAACcz//04AAAAAAAAAAAAAAAAqa31GCSzi//gLAAAN+f/gKwlHfWwqAAAAAAAAnv//DAAAAAAAAA7g//6JVVVVVVVVVVVVVVIqAwAAAAAAAAAAAAAAAAAAAAAAAAB+6sTa//+Sxv/4e7P/+Yy///mdyv/7lMP/+4i7//p/tP/6cq3//3Cu/+t3qv+fMlr/fAYs/48sT/98GTr/bwst/28LLP9uCir/eRMy/4QSNP9lBB//UAgY/z0EDv9NBBX/fRo1/4wWN/+1LVz/31CF/+xdkf/UQnD/pSBH/40gP/+KI0H5oB1FcmYCGE1FAAlfWwogfHsnPXF8Jjwdez1GAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFaRKUf/rDNZ/2caK4IXAAAAZEIAALeFIUD/wmKE//aKtP/5g7H/73Kg/+tekv/wVI//60iH/+hFgf/eO3f/with/68gU/+FByv/iRE1/91cjf/HMGL/dAQi/2wNJv9hDyX/Yw4p/602Xf/ESXL/zFZ+/+NolXrZlrMAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAA//+pAACp//8AAAAAAABV//9VAAAAAAAAAAAAwP/8KwAAAAAAAAAAAAAt/P+9AAAAAAAAAAAAAAGT/f////////+SAAAAAJT//////////ZMBAAAAAKn//wAAAAAAAAAAQfv//////////////////88rAAAAAAAAAAAAAAAAAAAAAAAPzP/u6vGkx//9erX/+Iq+//mey//7nsv/+5HB//qIuf/6e7H//4W8/+J9q/+YKVH/iA04/4wWP/+EETj/fhE2/4ASN/+FEjj/iRM6/6EeSP+mG0i2kRpBpUAJFP9FBhL/QgIP/0EAC/9SABD/ewYo/3oPLP+oKVb/yT9v/60yWv+kK1H4nBpAT4EdOgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAELjTX/coipN/5keQv+MJEHZNAAFUiIJDEwuBgoASFEAB8CIK0f/vFd6/+t5pP/2fan/7mWX//NalP/xTo3/4UF+/8swZ/+0Jlj/z0t7/+1zpv+zMF3/eAko/3cOK/+DJkH/PgEU/1MEH/+YMlb/1lmG/81QfP/aXYvr2XugEO///wAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAP//qQAAqf//AAAAAAAAVf//VQAAAAAAAAAAEvv/uAAAAAAAAAAAAAAAALr/+xAAAAAAAAAAAAB9//////////+2CAAAAAAJt///////////fgAAAACp//8AAAAAAAAAAABT7P//////////////////4A4AAAAAAAAAAAAAAAAAAAAAdOm/1f//kMT/+IS5//mey//7qdP/+53J//uTw//7i7z//5fH/9l5ov+WHkf/jQ88/5IZRP+RGED/jhY+/5IYQv+XGUT/pRlJ/7AdTNCjHkhSmCtNAHsUAAL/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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADVpiYVAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJTi4tTAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8D////AAAAAAAAAAH///8C////A////wT///8E////A////wL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AAAH///8AAAAAAv///wT///8AAAAAAAAAAAP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56fh3A/BQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AN////z7///8AAf///wAC////Av///wAAAv///yf///9K////Uf///1D///9E////Jf///wH///8AAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T///////////GsOwAAAAAAAAAAAAAAAAAAGklVZIZYVVVVVVVVVVVVRxQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////A////wP///8E////BP///wP///8D////A////wH///8AAAAAAAAAAAAAAAP///8ANP//////////////Q////wH///8H////AAAu////iP///9L////4//////////////////////////T////Q////kv///y3///8AAAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////+9MAAAAAAAAAAAAAAMnP/////////////////////8iAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///wP///8AAAAAAAAAAAAAA////wH///8AAAAAAAAAAAAE////AE3//////////v///3D///8B////ADD///+i////9f/////////////////////////////////////////////////////////3////nP///xD///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAV+1fz///////////////////////////zVfAUAAAAAAAAAACja////4pNIKAsLIkGDzf////drAAAAAAAAAAAAnP////////////////////////+xBgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAA////wBA/////v////////9m////AH7////4///////////////7////xf///4v///9j////UP///1H///9l////iP///9D////////////////////Y////Nv///wAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAG0//////////////////////////////////+zAAAAAAAAAEHv///jYwMAAAAAAAAAAAA8u////5cBAAAAAAAAGf7/3WFV///GVVVVVVVVVVVVZ+f//7EGAAAAAAAAAAAAAAAAAAAAAAaEhAQAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAD////AAAe////fP///8L////3////////////////////////////////////9////8L///98////Hv///wAAA////wAAAAAAAAP///8AQv//////////////af///4z///////////////////+p////MP///wAAAAAAAAAE////QP///77//////////////+////9Q////AAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABR///oraqqqqqqqqqqqqqqqqqqqqqqqqqqren//1AAAAAAACjv//+vDAAAAAAAAAAjLgAAAABm9v//hAAAAAAAAEn//2EAAP//qQAAAAAAAAAAAAAn5f//sQYAAAAAAAAAAAAAAAAAAAax//9GAADx////////////////RgAAAAAAAAAD////ABf///+E////yv////n///////////////r////o////9f////X////o////+v//////////////+f///8r///+E////F////wAD////AAAAAAAD////AEL//////////f///+3////9//////////H///9Z////AAAB////BP///wT///8D////A////wT///8E////AAAD////hv/////////9////+v///03///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAkP//JwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAo//+PAAAAABDa//+RAgAAAAAAAAB+/f9/AAAAADfz//9SAAAAAABV//9VAAD//6kAAAAAAAAAAAAAACXk//+2BwAAAAAAAAAAAAAAAAax///lFwAAnP7/////////////2RcAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yP///8j////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAA////wBC//////////3//////////f///8f///8a////AAAAAAAAAAAAAAAD////Af///wBr/////v////7////b////Df///wH///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACM//+vAgAUtet/AAAA6L/A6AAAAAAARfv/4gsAAAAAVf//VQAA//+pAAAAAAAAAAAAAAAAJ+X//7EGAAAAAAAX2dknAAax///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////Av///4r//////////////+n///+w////Ov///wL///8AAAAAAAAAAAL///86////sP///+n//////////////4r///8C////A////wH///8AAAP///8AQP////3////8/////P////7///+u////jP///5b///+f////Wv///wAC////AAAAAAAAAAH///8F////AHf/////////+v///4L///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAASEhQQAAFCeIwAAIZ5SAAAEhIUEAAD//6kAAAAf+P/jDAAAgOXA/i4AALLl5bMAAAAAAACQ//99AAAAAFX//1UAAPT/4qqqqqqqqqqqqoQEAAAn5f//iAAAAAAARv//5Syx///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE////AH//////////+v///8r///9H////AAAB////AAAT////QP///0D///8T////AAAB////AABH////yv////r/////////f////wAE////AAAE////AFD//////////v////////////////////////////////////////8X////AAL///8AAAAAAAAAAf///wT///8B////zv/////////m////Fv///wAB////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AABG//9JAADx/58AAJv/8wAARv//SQAA//+pAAAAk///YgAAAHblwP8rAAAVg4IUAAAAAAAAD+3/2wAAAABV//9VAACr////////////////RgAAACfn//wTAAAAAASw///8///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABb///+D////zP//////////////zP///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAv///wH///8h////2v////n////4////+f////f////1////8/////X///+y////CP///wH///8B////AAAAAAAAAAAE////AEv////9////9P///2////8ABP///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAF9nbGAAAnPRTAABQ858AABfZ2xgAAP//qQAAAeP/4gMAAAATt+iAAAAAAAAAAAAAAAAAAACa//80AAAAVf//VQAAFKvz////////////2RcAAAAAaP//RwAAAAAABrH////lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD////ADL////5/////////+3///8y////AAT///8C////Af///xn///+0////8P////z///////////////z////w////tP///xj///8B////Av///wT///8AMv///+3/////////+f///zL///8AA////wAB////AAz///8i////H////x////8f////H////x////8e////AAAB////AAAAAAAAAAAAAf///wH///8H////3P////////+9////AAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAADT//5IAAAAAAAAAAAAAAAAAAAAAFLXrfwAASP//awAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAGsP/lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA////wL///+h//////////////9e////AAX///8AA////wB6////7f////D///+5////b////2////+5////8f///+v///+F////AAP///8ABf///wBe//////////////+i////Av///wP///8AAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAD////AJ/////9////2P///xv///8AAv///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAABq//9IAAAAAAAAAAAAAAAAAAAAAIDlwP4uACL//4gAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAy////6/////P///+h////AAT///8AAf///wAb////0P////H///+0////Bf///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AAAH///8AN////z////8AAv///wL///8C////Av///wL///8B////AAAAAAAAAAAAAAAABP///wB2//////////r///86////AAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAg///JgAAATgYAAAAAAAAAAAAAAB25cD/KwAI//+iAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAAc//////////r////IP///wH///8C////AAT///8AVP//////////////Vv///wAI////CP///wBX//////////////9b////AAT///8AAv///wH///8f////7////+7///9x////Af///wP///8ANP//////////////RP///wAD////AAAAAAAAAAAAAAAAAAAAAAT///8Aaf/////////+////Qv///wAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAIL/2wAAMP39MwAA2P+GAAAAAAD//6kAAJ3//w0ABc3/9TMAAAAAAAAAAAAAE7fogAAAGP//lAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAADY///////////////9MAAAAK3/////////+P///yf///8B////Av///wAE////AFT//////////////1f///8ACP///wj///8AV///////////////XP///wAE////AAL///8B////H////+/////u////cf///wH///8D////AE3////+/////v///27///8ABP///wAAAAAAAAAAAAAAAAAAAAAE////AGr/////////+v///0D///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAACC/9sAADD9/TMAANj/hgAAAAAA//+pAACd//8NAD3/29eSAAAAAAAAAAAAAAAAAAAAAFv//2wAAABV//9VAAAVrPT/////////////9KwUAABV//9VAAAAAAAAAAAAAAAAAAAAAAAA2P///////////////TAAAABD////7P////z///+j////AAT///8AAf///wAb////0/////D///+z////BP///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AA////wAz////8f////z///97////Af///wT///8AAAAAAAAAAAAAAAAAAAAABP///wCC/////P////H///8y////AAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAhP//JgAM8db5XgAAAAAAAAAAAAAAAAAAAAfU//0fAAAAVf//VQAArP//////////////////qgAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAD////AKH//////////////17///8ABf///wAD////AIX////r////8v///73///9m////Z////7v////w////6////4X///8AA////wAF////AF7//////////////6L///8C////A////wL///8AG////+P////+////o////wAD////AAAAAAAAAAAAAAAAAAAAAAP///8Aq/////3////V////Ff///wAB////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAGv//0kAADaVXwIAAAAAAAAAAAAAAAAAAAen//+jAAAAAFX//1UAAPT/4qqqqqqqqqqqqqri//MAAFX//1UAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAA////wH///8y////+f/////////t////Mv///wAE////Av///wH///8Y////tP////P////////////////////9////8P///7T///8Y////Af///wL///8E////ADL////t//////////n///8y////AAP///8AAf///wC5/////////+L///8N////Af///wH///8AAAAAAAAAAAAAAAAAAAH///8B////DP///+H/////////r////wAC////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAA0//+UAAAAAAAAAAAAAAAAAAAAAAAAGFvU///kGQAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAAAAAAAAAAAAY/39MAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABj///94////zP////L////x////0P///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAAT///8Agv////3/////////Uv///wAE////AAAAAAAAAAAAAAAAAAAE////AEz////+////9v///23///8ABP///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAACc/v////////////////6cAAAAAP//qQAAAeP/4wQAAAAAAAAAAAAAAELF+P/////////kMAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAAAAAAAAAAY/3//TAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8Af//////////6////yv///0f///8AAAH///8AABX///86////Ov///xT///8AAAH///8AAEf////K////+v////////9/////AAT///8AAAAC////ABn////m/////f///8r///8AA////wH///8AAAAAAAAAAAAAAAAB////A////wj////R/////f///+H///8U////AAH///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAA8f//////////////////8QAAAAD//6kAAACS//9kAAAAAAAAAAAAAEL7//////////2jGAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAABISEBgAAY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wL///+K///////////////p////sP///zr///8C////AAAAAAAAAAAC////Ov///7D////p//////////////+K////Av///wP///8B////AAAAAAP///8Ah///////////////g////wAF////Af///wAAAAAAAAAAAAAB////Bf///wCD//////////////+I////AAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAFCpqqqqqqqqqqqqqqqqqVAAAAAA//+pAAAAHvf/5Q0AAAAAAAAAAADG//64qqqpk20fAAAAAAAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAEb//7EGY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yL///8i////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAAAAC////Av///xX////k/////v////////9h////AAL///8D////AAAAAAAAAAAD////Av///wB4////+v////3////a////E////wH///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACL//+xAgAAAAAAAAAA9/+6AAAAAAAAAAAAAAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAX5v//zv3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8AF////4T////K////+f//////////////+v///+j////1////9f///+j////6///////////////5////yv///4T///8X////AAP///8AAAAAAAAAAAP///8AQP////z////9/////v///33///8AAAH///8E////BP///wT///8E////BP///wT///8AAACH///////////////6////PP///wAC////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQ//8oAAAAAAAAAAAAAAAAAAAAAAAAAAAAACn//48AAAAAD9n//5ECAAAAAAAAAN7/7hwAAAAAAAAAAAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAAACfm/////WMAAAAAAACc/v/////////////ZFwAAAAAAAAAAA////wAAHv///3z////C////9/////////////////////////////////////f////C////fP///x7///8AAAP///8AAAAAAAAAAAAAA////wBc////9f//////////////tf///z3///8AAAAAAAAAA////z3///+7//////////z////v////UP///wAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUf//6a2qqqqqqqqqqqqqqqqqqqqqqqqqqq3q//9OAAAAAAAn7///sQ0AAAAAAAB3//+iAAAAAAAAAAAAAAAAAABJ//9iAAD//6kAAAAAAAAAAAAAqf//AABi//9JAAAAAAAAJ+X//WMAAAAAAAAA8f///////////////0YAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAAAAAAAAD////AD/////W///////////////+////y////4f///9d////Vv///1b///9r////k////9H////////////////////T////Nf///wAE////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACz//////////////////////////////////+xAAAAAAAAAEDv///lZQQAAAAABdX/7QAAAAAAAAAAAAAAAAAAGf7/3mJV///GVVVVVVVVVVVVVcb//1Vi3//+GAAAAAAAAAAjnlIAAAAAAAAAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAB////A////wAAAAAAAAAAAAAD////Af///wAAAAAAAAAAAAAAAAAAAAP///8AEP///5f////3//////////////////////////////////////////////////////////T///+b////Hf///wAE////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABXzU/P///////////////////////////NN6BAAAAAAAAAAAJ9n////jlUkoDA/V/+0AAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wP///8D////BP///wT///8D////A////wP///8B////AAAAAAAAAAAAAAAAAAAAAAAAA////wAAK////4X////M////7f/////////////////////////p////wv///4D///8n////AAAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPivf///////////+iAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAAACb///9I////Vf///1P///8/////H////wAAAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAekeL////////ZGAAAAAAAAAAAAAAAAAAAAAAAGElVZIZYVVVVVVVVVVVVVViGZFVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////BP///wAAAAAAAAAB////BP///wL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnqJuDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////Av///wP///8E////BP///wP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE1bIOenoJrMwEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMMj0JAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH5Pk///////////jkh4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGklVVVVVVVVVVVVVVVVVVVVVVVVJGQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAI37X////0AoAAAAAAAAAAAAAAAAAAAAAAAAAAAAQjfj////////////////3iw8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMnP////////////////////////////6aCwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASl/3///////9CAAAAAAAAAAAAAAAAAAAAAAAAAAAo2v///+KTSCgLCydHk+P////ZJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAnP///////////////////////////////5oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/6////++o+f/9HAAAAAAAAAAAAAAAAAAAAAAAAABB7///42MDAAAAAAAAAAAEZOT//+8/AAAAAAAAAAAAAAAAAAAAAAAAAAAAUKmqqqqqqqrF2j4AAAAAAAAAGf7/3WFVVVVVVVVVVVVVVVVVVVVVVVVh3v/+GAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABU+P//3VgIM///pwAAAAAAAAAAAAAAAAAAAAAAAAAo7///rwwAAAAFLkpKLgUAAAANsf//7ycAAAAAAAAAAAAAAAAAAAAAAAAAAPH////////////ZAAAAAAAAAEn//2EAAAAAAAAAAAAAAAAAAAAAAAAAAGL//0kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8+v//kQkAAHj//0YAAAAAAAAAAAAAAAAAAAAAAAAQ2v//kQIAACeh7//////uoCYAAAKR///ZDwAAAAAAAAAAAAAAAAAAAAAAAACc/v//////////xQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAX5f//dAAAAACc//8RAAAAAAAAAAAAAAAAAAAAAAAAjf//rwIAAoP7///////////6gAEAArH//4oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f///6kAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAmv//lQAAAAAAo///BQAAAAAAAAAAAAAAAAAAAAAAH/j/4wwAAqf////ViGBgiNb///+kAQAN5f/3HgAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+//+pAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIPr/2gcAAAAAAJH//yAAAAAAAAAAAAAAAAAAAAAAAJP//2IAAIL///BZAQAAAAABW/H//38AAGX//5EAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+af//qQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIf//10AAAAAAABi//9iAAAAAAAAAAAAAAAAAAAAAAHj/+IDACf7//AtAAAAAAAAAAAu8f/6JQAE5P/iAQAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQD//6kAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADQ/+4EAAAAAAAAGPv/0AMAAAAAAAAAAAAAAAAAAAA1//+RAACh//9ZAAAdp+bmphwAAFz//58AAJT//zIAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAA//+pAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAW/v+pAAAAAAAAAACo//9/AAAAAAAAAAAAAAAAAAAAav//SAAF7//VAQAd7f/////sHAAC1//tBABK//9pAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAP//qQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMv//dgAAAAAAAAAAH/P//oADAAAAAAAAHUQKAAAAAIT//yQAL///hgAAp///zs///6UAAIj//y0AJ///ggAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAD9/6cAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEb//2MAAAAAAAAAAABN/P//0mUiChZJqv3/0QYAAACe//8MAEn//2EAAOb/zwIC0P/lAABi//9IAAz//5wAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAAAnPNQAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABM//9fAAAAAAAAAAAAAEzz//////////////9DAAAAnf//DQBI//9iAADm/9ACAtH/5QAAZP//RwAO//+bAAAAAAAAUPOcAAAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP//fAAAAAAAAAAAAAAAHqb6////////+f//MAAAAIT//yYAL///hwAApv//0ND//6QAAIn//y0AKP//gQAAAAAAAKf//QAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABL//6YAAAAAAAAAAAAAAAAAF2CPm5d0L6r//QoAAABr//9JAAXu/9YBABzs/////+wbAALY/+0EAEr//2gAAAAAAACp//8AAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0v/wBgAAAAAAAAAAAAAAAAAAAAAAAAnx/9QAAAAANP//kwAAoP//WwAAHKXl5aQbAABf//+eAACW//8wAAAAAAAAqf//AABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAID//1oAAAAAAAAAAAAAAAAAAAAAAABc//96AAAAAAHj/+MEACb6//EuAAAAAAAAAAAw8v/6JAAE5P/hAQAAAAAAAKn//wBi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAk+v/eBwAAAAAAAAAAAAAAAAAAAAAL4f/8HwAAAAAAkv//ZAAAgP//8VwBAAAAAAJe8v//fAAAZ///kAAAAAAAAACp//9i/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJX//5UAAAAAAAAAAAAAAAAAAAAAl///kgAAAAAAAB73/+UNAAGk////14lhYYnY////ogEADub/9h0AAAAAAAAAqf///f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAW6P//dAAAAAAAAAAAAAAAAAAAef//6BAAAAAAAAAAi///tgMAAX/6///////////5fAEAArL//4gAAAAAAAAAAKn////+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADv4//+WBwAAAAAAAAAAAAAJnP//9jsAAAAAAAAAAA/Z//+RAgAAJZ7t/////+2dJAAAApP//9gOAAAAAAAAAADF///////////+nAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVvj//99bBwAAAAAAAAVh3v//+lEAAAAAAAAAAAAAJ+///7ENAAAABC1JSCwEAAAADrP//+4mAAAAAAAAAAAA2f////////////EAAAAAAAAAAAAAAAAAAAAAAABJ//9iAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA66P////GofV5ieq3w////4zkAAAAAAAAAAAAAAABA7///5WUEAAAAAAAAAAAEZ+b//+4/AAAAAAAAAAAAAD7axaqqqqqqqqlQAAAAAAAAAAAAAAAAAAAAAAAAGf7/3mJVVVVVVVVVVVVVVVVVVVVVVVVi3//+GAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABWU+v/////////////4lBQAAAAAAAAAAAAAAAAAACfZ////45VJKAwMKEqW5P///9gmAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACR/0P///////syDHQAAAAAAAAAAAAAAAAAAAAAAD4r3////////////////9ogOAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARLk1GLxMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHpHi///////////hkB0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGElVVVVVVVVVVVVVVVVVVVVVVVVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATJpgZ6dgWkyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABGCgBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABpJVVVVVVVVVVVVVVVVVVVVVVVVSRkAAAAAAAAAAAAAAAAAAAAAAAAAAB3e//+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADJz////////////////////////////+mgsAAAAAAAAAAAAAAAAAAAAAABna////5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ9nZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAJz///////////////////////////////+aAAAAAAAAAAAAAAAAAAAAABXU/////7cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//0YAAAAAAAAAAAAAAAAAAAAAAAAAABn+/91hVVVVVVVVVVVVVVVVVVVVVVVVYd7//hgAAAAAAAAAAAAAAAAAABPR///9//9nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//7AEAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9hAAAAAAAAAAAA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AAAAAAC5/////9kYAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAVf//VQAAAAAAAP//qQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAua/v///////////////////////////pgKAAAAAAAAAAAAAAAAAAAA5f///9oZAAAAAAAAAAAAAAAAAAAAAAAAAIL/2AAAAAAAADD9/TAAAAAAAADY/4IAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABhJdnZVVVVVVVVVVVVVVVVVVVVVSRcAAAAAAAAAAAAAAAAAAAAAALX//94dAAAAAAAAAAAAAAAAAAAAAAAAAAAESRYAAAAAAAAAMTEAAAAAAAAAFkkEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQgIERAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
return Library
