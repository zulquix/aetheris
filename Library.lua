-- Aetheris | client UI. Require as a ModuleScript or load the standalone file.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Tweens = game:GetService("TweenService")
local Http = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local Library = {Windows = {}, Themes = {Graphite = "ADADAD", Silver = "D4D4D4", Aetheris = "FFFFFF", Iris = "8076FF", Rose = "E00050", Glacier = "43BCE6"}}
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
            local path="Aetheris-Rose-Logo-1.png"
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
atlasData="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFTlZVSAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlSPj1QGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS9/////70UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQeOb/////5ngQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABw5Tz4oBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACbb////////2yYAAAAAAAAAAAAAAAAAAAAAAAAAAB+I7///////////85EfAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACC/9gAAAAAAAAAAAAAAAAAAAAAAAAAAAAljNz///////CmSgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD7t///PJSbP///tPgAAAAAAAAAAAAAAAAAAAAAAMqb7////8YwhIo3y////+6UxAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAABCV+v/////////////CMQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFf3//+4DgAADLL///leAAAAAAAAAAAAAAAAAAA8s/7////ogBEAAAAADW/i/////8RNAQAAAAAAAASEqqqqqqqqqqqqnyEAALT//6qqqqqqqqqqhAQAAAAAAAAAACbZ////6J5yW2yK0P////dbAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYD+//+ZBAAAAAADkf///5ECAAAAAAAAAAAABWDT/////9JfBgAAAAAAAAAABl/S/////9JfBQAAAABG//////////////+bAADd//////////////9GAAAAAAAAACft///dWQIAAAAAAAAvt////2gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVeHV203h2uEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB6P///x3AAAAAAAAAABm+///qgkAAAAAAAAADrv/////u0cBAAAAAAAAAAAAAAAAAUi8/////7wPAAAAF9n////////////0UAAAxP/////////////ZFwAAAAAAABHZ//+wDAAAAAAAAAAAAABu+//6QgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAn9/f+Pp2+HQ3dbdAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEsD///ROAAAAAAAAAAAAAEfx///GFgAAAAAAAGv///qlMQAAAAAAAAAAAAAAAAAAAAAAADKm+///cAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAACW//+xAgAAAAAAAAAAAAAAAF///+AIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFnq4uj///j+/+nk6j7FvcUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAI9j//+YzAAAAAAAAAAAAAAAALuH//90oAAAAAACT//+RDgAAAAAAAAAAAAAAAAAAAAAAAAAAC4v//5oAAAAAAAAAAAAAAAAAAAAAAACd//MAAAAAAAAAAAAAAAAAAAAl+v/dDQAAAAAAAAAAAAAAAAAAl///cwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOq///X7+Tp///4/f/v6u+5y8PKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJOz//88cAAAAAAAAAAAAAAAAAAAcz///7CQAAAAAS/////CJGwAAAAAAAAAAAAAAAAAAAAAXhO3///9RAAAAAAAAAAAAAAAAAAAAAAAAIZ5QAAAAAAAAAAAAAAAAAAAAjf//WQAAAAAAAAAAAAAAAAAAABTw/+ABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABY8/n5///1/P/57/f/4+Dl/9jQ1zfj2eMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAc///7QMAAAAAAAAAAAAAAAAAAAAAAy0///PAQAAAABm9P////mgLAAAAAAAAAAAAAAAACia9/////ZuAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANr/6QIAAAAAAAAAAAAAAAAAAAAAlv//LwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACf///AAACf39/1Pb29//76/L//Pb8/+Th5f/f1t+w2dLZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACb//64DAAAAAAAAAAAAAAAAAAAAAAAAA6///yYAAAAAAA5v5P/////ETQEAAAAAAAAAPKr8////64gaAAAAAAAAAAAAAAAAUPOcAAAAAAAAAAAAAAAAAAAAAAAAAAAAABz//50AAAAAAAAAAAAAAAAAAAAAAEn//28AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPcyOoxzIiKMAV/Dz9v//////7trj//z8///o5en/0srR/t7W3i7o4+gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABS//9YAAAAAAAAAAAAAAAAAAAAAAAAAABY//9SAAAAAAAAAAZe1f/////PXgQAAAJNxv/////dbwoAAAAAAAAAAAAAAAAAAKf//QAAAAAAAAAAAAAAAAAAAAAAAAAAAAA4//9yAAAAAAAAAAAAAAAAAAAAAAAf//+KAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOqqqoAAAAAAFXScpl00F6IANT4+vz//fb7/+3c5f/8/P//6+fs/9DJ0P/l3OWn3djdAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAACZSVVVVVVImAAAAAAAAVf//VQAAAARJFgAAAAJPw//////feHXd/////8dTAgAAABZJBAAAAAAxVVVVVVXG//8AAAAxVVVVVVVVVVVVVVVVMQAAAAAATv//XAAAAAAAAAAAAAAAAAAAAAAAB///ogAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANiWJ1UrFXcwAAAAAu2Hmb2tM7c4Hltcn///////Hf5//x5e7/+/n//+7q8P/RytH/1c7U/OHa4Sns5uwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAIP+/////////oEAAAAAAFX//1UAAACC/9gAAAAAAAA4rP3////////9sDwAAAAAAADY/4IAAAAw/f//////////AAAw/f////////////////0wAAAAAD///2oAAAAAAAAAAAAAAAAAAAAAABf//5IAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGStK1GYzkZzAAAACeLi4vfRMW3//dbp//3////r1t7/8+70//f3+//w7fL/0szT/9PN0//p4Oih4tziAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAACb+///////////+JQAAAABV//9VAAAAhP//zF4DAAAAAAAklvb///eZJwAAAAAAAk27//+CAAAAMP3//////////wAAMP3////////////////9MAAAAAAm//+JAAAAAAAAAAAAAAAAAAAAAAA3//96AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAy70eT73mXpEj2oOuE9Zdho3lOX7933Kf//7////28fb/69Xe//f0+f/4+P3/8u/0/9TN1P/UzdT/2NHY+uXc5CPp6fAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAABS//+NVVVVVY3//1IAAAAAVf//VQAAACru////2mcJAAAAAAAIOToJAAAAAAAIZtj////uKQAAAAAxVVVVVVXG//8AAAAxVVVVVVVVVVVVVVVVMQAAAAAABe//0AAAAAAAAAAAAAAAAAAAAAAAff//SQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACyQABz/zChb8dlVjOfuQYj/yjRq/9/Ez//18/f/8OPq/+vb5P/29Pr/8+vx//Ty+P/VztX/08zT/9TN1P/u5O2U49/lAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAAKLT+////6n8UAAAAAAAAAAAAABR96f////62KAAAAAAAAAAAAAAAp//9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAACm//8vAAAAAAAAAAAAAAAAAAAAA9f/8gcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAkrM7Y//oWpP/9TmE/7plhP/UzdP/7ufs//Dh6v/x6fH/6tfg/9y1xP/5/P//19DX/9PN0//Wz9b/3dPb9uXc5R7U7uUAAAActn+RAv9/fwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAAAAJJH2////+KIoAAAAAAAAIZH0////+aIsAAAAAAAAAAAAAAAAAFDznAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASv//twAAAAAAAAAAAAAAAAAAAGT//50AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHtm2RL6JBVonhhq7/6YOy/+1sof/jZJf/y42l/+zw8v/sytr/9OXw/92luv/TkKn//P///9nT2v/UzdT/19DX/9bO1f/r4eq+3LvKBAAAAABH0HqWXL9hfwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAAAAAAAAFoDs/////bM7AAAyovv////xkRwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC+//9uAAAAAAAAAAAAAAAAACrw//ceAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAiff385snSGPcx5lgf+/v4AAE+xTWr/4VKI/9tAev/vm8P/6ViS/9o8dv/uvdX/1oyo/+PG0//NZ4v/zH6Z//3////c1t3/1c7V/9jR2P/Y0df/3tLa/eiRsxjJVX8zzZGvzs9fhhS/M1kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAhnlAAAAAADG/f/////83M/////+BwDQAAAABQniEAAAAAAAAAAAAAAAAAAAAAAAAAAABQniEAAAAAAAAAAAAAAAAAMvf/+2AAAAAAAAAAAAAAAC35//98AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGZhHW32zRWrLzkt0uttEepXZNm/Hz2aS/78uWf+hBS3/vBNI/8Y7av/jdqf/5E6K/89Pf//hk7P/uSVS/8Rxjf/9////4Nrg/9fP1v/Z09r/29Xc/9nW2v/Yb5TQ4Gma9NJeinm/KloAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAmf/zHwAAAAAABFfL////////zVkEAAAAAAAd8/+ZAAAAAAAAAAAAAAAAAAAAAAAAAAAA8/+dAAAAAAAAAAAAAAAAAABb/v//lxQAAAAAAAAAA2Ty///+ZAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMpMAKMmwEz7/yyxf/7YrVP9tAxb9fiI3/5spS/+iDzb/wDhj/9BQf//lYpj/7mul/5IAJf+tPF7/+/D7/+Pm6//Wz9b/29Xc/9vH0f/a2dz/wHKM//Nlm+jNRHMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAAVf//VQAAAGv///umMgAAAAAAAECn4uKoQgAAAAAAADCj+v//awAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAAAAAAAAAAAAAAAAAGj7///xl0sfBhc2fdf////+//1jAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAxbYzX/+JBiOYNQABx8J5jP+ueYX/j1Rk/48ePv+fCC3/wjVh/8gtYP+HIDv/pidL/+h2of/pwtP/3tvh/9y7yf/Nmav/2N7e/8+Hov/waaDi3El/a8FHazOvZHgDqlVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAVf//VQAAAABV//9VAAAAAFX//1UAAAAOvP////+9SQEAAAAAAAAAAAAAAAABR7v/////vA4AAAAX2f///////////////9kXAAD//////////9kXAAAAAAAAAAAAQuH///////////////d9Y/3//mkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAM2bKkndYwAJaK6GkPH46vL/793l/9bIzv+4hZX/kChC/4IKJP+MACD/qCNF/81Kdf/hS4n/6Tt9/+SGrv/RYYz/0au3/+LCz//yZp3/2i5s/8crXHerNVUanE5iAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9iAAAAAFX//1UAAAAAVf//VQAAAABi//9JAAAAAAVf0v/////TYAYAAAAAAAAAAAZe0f/////UYQUAAAAARv//////////////////RgAA////////////RgAAAAAAAAAAAAAIdOD/////////8p0eAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABD/n8//hxMwi0MAAKX+/v7///////bz+P/7+f//1aKz/4hbZ/9uSFH/dig5/3QHH/+NAib/nAw0/64LPP/OMGr/3E6E/+txof+xMVj/xTpn/7khUf/Ylq5y6OTtAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGf7/3mJVVVWO//+OVVVVVY7//45VVVVi3//+GAAAAAAAAAA8s/7////ogBIAAAAADW/i/////8RNAQAAAAAAAASEqqqqqqqqqqqqqqqqhAQAAP//4qqqqqqqhAQAAAAAAAAAAAAAAAAAMG+Mo5J6SAcAAAAAAGL9//5pAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABczMzABBqDpa+XcDHJqVa3P8/v7+//n3/P/59vv/+u/z/9W2wf/CrbT/noSK/3hbYv9xR1H/eh41/40OK/98CCD/fxYv/7EnUf/YMG7/zBxc/9hVif/ZaZP/2s3V7t3f4xTl5eUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAxpfr////yjiMijPH////7pzMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAAAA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jWdw/29DTP9vHjH/OQEJ/0kHEf9OBxT/RgMN/3kGH8l8FC0NTic6AH60Nl//xCBN/4UGIfFzDyU/YRAkAAVmmWbkw11///Qvf//sAFr/3QBE/9cARv/IAEL/wQA4/8YyZv+6sbj/tKqy/7CkrP+toan/q5+n/6qepf+pnKT/qp2k/6yfp//b0dj/5tLd/8FPc/+GCif+hA4r/58LMP/EFkj8zSph7KwZRmuHLUIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACC//////////////////////////+CAAAAAAAAlP//5raGVSUCAAAAAAAAAAAAAAAAAiVVhrbm//+TAACC/////////UkAAAAAhv//PwAAAAAAYu///////4IAAJ7//wwAAAAAAAAAAABV///FPQAAAAAAAAAADP//nAAAAAAAAAAAAAAAAAAAAAAAAAAAZtKnu//zjbr/8S99/5QJLf93BhvwnhU3M0EACmsvAAJ/dDZC6uzh6//v8/b/3q7D/60AOf+zAD//tABB/7cBQ//CAUj/xwFJ/8gARP/eGGT/w6a2/7evtv+8sbn/vrO7/8C3v//IusLhbC46gTcAAf9GBxD/Tg0Y+ygHCWIPAADLjAcq/9VylP3t6e////z///z3/f/9+////////+ra4v+vi5f/gF5n/3ldZP90PUv/VBIh/z4HEes9BA3vYgka/2MGF/9PAAz/bAoez44TNNOhIUP/rDJS/4YIJ/91Fil+YxIiAAAAX5MiPf/FJFT/1zJz//Ihef/wAF7/4gBN/9gUWv/PrLz/wr/F/8CzvP+6sLj/t621/7ars/+0qbH/sqev/7Klrv+0q7P/tpCa/5krRv+VBir8hAMh/5ENLv+eGj7/lQkq/8UPRf/gPnfi32aWF/P+/gAKmUxmAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgv//////////////////////////ggAAAAAAAJT//+a2hlUlAgAAAAAAAAAAAAAAAAIlVYa25v//kwAAgv//////7V8AAAAAAD///4YAAAAAS/7///////+CAACd//8NAAAAAAAAAAAAMP3///+9PQAAAAAAAA7//5sAAAAAAAAAAAAAAAAAAAAAAAAAAHbizdr/+nWu//Aebf+SDzP/bgcajXcMJAsAAABzKgAArNG8yP/48vn/7t7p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AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADVpiYVAMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJTi4tTAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8D////AAAAAAAAAAH///8C////A////wT///8E////A////wL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AAAH///8AAAAAAv///wT///8AAAAAAAAAAAP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATVsg56fh3A/BQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8AN////z7///8AAf///wAC////Av///wAAAv///yf///9K////Uf///1D///9E////Jf///wH///8AAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfk+T///////////GsOwAAAAAAAAAAAAAAAAAAGklVZIZYVVVVVVVVVVVVRxQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////A////wP///8E////BP///wP///8D////A////wH///8AAAAAAAAAAAAAAAP///8ANP//////////////Q////wH///8H////AAAu////iP///9L////4//////////////////////////T////Q////kv///y3///8AAAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCN+P////////////////+9MAAAAAAAAAAAAAAMnP/////////////////////8iAYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAf///wP///8AAAAAAAAAAAAAA////wH///8AAAAAAAAAAAAE////AE3//////////v///3D///8B////ADD///+i////9f/////////////////////////////////////////////////////////3////nP///xD///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAV+1fz///////////////////////////zVfAUAAAAAAAAAACja////4pNIKAsLIkGDzf////drAAAAAAAAAAAAnP////////////////////////+xBgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAA////wBA/////v////////9m////AH7////4///////////////7////xf///4v///9j////UP///1H///9l////iP///9D////////////////////Y////Nv///wAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAG0//////////////////////////////////+zAAAAAAAAAEHv///jYwMAAAAAAAAAAAA8u////5cBAAAAAAAAGf7/3WFV///GVVVVVVVVVVVVZ+f//7EGAAAAAAAAAAAAAAAAAAAAAAaEhAQAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAD////AAAe////fP///8L////3////////////////////////////////////9////8L///98////Hv///wAAA////wAAAAAAAAP///8AQv//////////////af///4z///////////////////+p////MP///wAAAAAAAAAE////QP///77//////////////+////9Q////AAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABR///oraqqqqqqqqqqqqqqqqqqqqqqqqqqren//1AAAAAAACjv//+vDAAAAAAAAAAjLgAAAABm9v//hAAAAAAAAEn//2EAAP//qQAAAAAAAAAAAAAn5f//sQYAAAAAAAAAAAAAAAAAAAax//9GAADx////////////////RgAAAAAAAAAD////ABf///+E////yv////n///////////////r////o////9f////X////o////+v//////////////+f///8r///+E////F////wAD////AAAAAAAD////AEL//////////f///+3////9//////////H///9Z////AAAB////BP///wT///8D////A////wT///8E////AAAD////hv/////////9////+v///03///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAkP//JwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAo//+PAAAAABDa//+RAgAAAAAAAAB+/f9/AAAAADfz//9SAAAAAABV//9VAAD//6kAAAAAAAAAAAAAACXk//+2BwAAAAAAAAAAAAAAAAax///lFwAAnP7/////////////2RcAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yP///8j////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAA////wBC//////////3//////////f///8f///8a////AAAAAAAAAAAAAAAD////Af///wBr/////v////7////b////Df///wH///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACM//+vAgAUtet/AAAA6L/A6AAAAAAARfv/4gsAAAAAVf//VQAA//+pAAAAAAAAAAAAAAAAJ+X//7EGAAAAAAAX2dknAAax///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8D////Av///4r//////////////+n///+w////Ov///wL///8AAAAAAAAAAAL///86////sP///+n//////////////4r///8C////A////wH///8AAAP///8AQP////3////8/////P////7///+u////jP///5b///+f////Wv///wAC////AAAAAAAAAAH///8F////AHf/////////+v///4L///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAASEhQQAAFCeIwAAIZ5SAAAEhIUEAAD//6kAAAAf+P/jDAAAgOXA/i4AALLl5bMAAAAAAACQ//99AAAAAFX//1UAAPT/4qqqqqqqqqqqqoQEAAAn5f//iAAAAAAARv//5Syx///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE////AH//////////+v///8r///9H////AAAB////AAAT////QP///0D///8T////AAAB////AABH////yv////r/////////f////wAE////AAAE////AFD//////////v////////////////////////////////////////8X////AAL///8AAAAAAAAAAf///wT///8B////zv/////////m////Fv///wAB////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AABG//9JAADx/58AAJv/8wAARv//SQAA//+pAAAAk///YgAAAHblwP8rAAAVg4IUAAAAAAAAD+3/2wAAAABV//9VAACr////////////////RgAAACfn//wTAAAAAASw///8///lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABb///+D////zP//////////////zP///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAv///wH///8h////2v////n////4////+f////f////1////8/////X///+y////CP///wH///8B////AAAAAAAAAAAE////AEv////9////9P///2////8ABP///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAF9nbGAAAnPRTAABQ858AABfZ2xgAAP//qQAAAeP/4gMAAAATt+iAAAAAAAAAAAAAAAAAAACa//80AAAAVf//VQAAFKvz////////////2RcAAAAAaP//RwAAAAAABrH////lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD////ADL////5/////////+3///8y////AAT///8C////Af///xn///+0////8P////z///////////////z////w////tP///xj///8B////Av///wT///8AMv///+3/////////+f///zL///8AA////wAB////AAz///8i////H////x////8f////H////x////8e////AAAB////AAAAAAAAAAAAAf///wH///8H////3P////////+9////AAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAADT//5IAAAAAAAAAAAAAAAAAAAAAFLXrfwAASP//awAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAGsP/lJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA////wL///+h//////////////9e////AAX///8AA////wB6////7f////D///+5////b////2////+5////8f///+v///+F////AAP///8ABf///wBe//////////////+i////Av///wP///8AAAL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAD////AJ/////9////2P///xv///8AAv///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAABq//9IAAAAAAAAAAAAAAAAAAAAAIDlwP4uACL//4gAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAy////6/////P///+h////AAT///8AAf///wAb////0P////H///+0////Bf///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AAAH///8AN////z////8AAv///wL///8C////Av///wL///8B////AAAAAAAAAAAAAAAABP///wB2//////////r///86////AAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAg///JgAAATgYAAAAAAAAAAAAAAB25cD/KwAI//+iAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAAc//////////r////IP///wH///8C////AAT///8AVP//////////////Vv///wAI////CP///wBX//////////////9b////AAT///8AAv///wH///8f////7////+7///9x////Af///wP///8ANP//////////////RP///wAD////AAAAAAAAAAAAAAAAAAAAAAT///8Aaf/////////+////Qv///wAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAIL/2wAAMP39MwAA2P+GAAAAAAD//6kAAJ3//w0ABc3/9TMAAAAAAAAAAAAAE7fogAAAGP//lAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAADY///////////////9MAAAAK3/////////+P///yf///8B////Av///wAE////AFT//////////////1f///8ACP///wj///8AV///////////////XP///wAE////AAL///8B////H////+/////u////cf///wH///8D////AE3////+/////v///27///8ABP///wAAAAAAAAAAAAAAAAAAAAAE////AGr/////////+v///0D///8AA////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAACC/9sAADD9/TMAANj/hgAAAAAA//+pAACd//8NAD3/29eSAAAAAAAAAAAAAAAAAAAAAFv//2wAAABV//9VAAAVrPT/////////////9KwUAABV//9VAAAAAAAAAAAAAAAAAAAAAAAA2P///////////////TAAAABD////7P////z///+j////AAT///8AAf///wAb////0/////D///+z////BP///wAABP///7P////w////0////xr///8AAf///wAE////AKH////0////6f///y////8AA////wAz////8f////z///97////Af///wT///8AAAAAAAAAAAAAAAAAAAAABP///wCC/////P////H///8y////AAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAABEkXAAAAMTIAAAAWSgQAAAAAAP//qQAAhP//JgAM8db5XgAAAAAAAAAAAAAAAAAAAAfU//0fAAAAVf//VQAArP//////////////////qgAAVf//VQAAAAAAAAAAAAAAAAAAAAAAABZUVVVVVVVVVVVVVTEAAAAD////AKH//////////////17///8ABf///wAD////AIX////r////8v///73///9m////Z////7v////w////6////4X///8AA////wAF////AF7//////////////6L///8C////A////wL///8AG////+P////+////o////wAD////AAAAAAAAAAAAAAAAAAAAAAP///8Aq/////3////V////Ff///wAB////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//6kAAGv//0kAADaVXwIAAAAAAAAAAAAAAAAAAAen//+jAAAAAFX//1UAAPT/4qqqqqqqqqqqqqri//MAAFX//1UAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAA////wH///8y////+f/////////t////Mv///wAE////Av///wH///8Y////tP////P////////////////////9////8P///7T///8Y////Af///wL///8E////ADL////t//////////n///8y////AAP///8AAf///wC5/////////+L///8N////Af///wH///8AAAAAAAAAAAAAAAAAAAH///8B////DP///+H/////////r////wAC////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//+pAAA0//+UAAAAAAAAAAAAAAAAAAAAAAAAGFvU///kGQAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAAAAAAAAAAAAY/39MAAAAAAAAAAAAAAAAAAAAAAAAAAC////AFz////e////+v///+z///8r////AAP///8E////ABj///94////zP////L////x////0P///4P///8W////AAT///8D////ACv////s////+v///97///9c////AAL///8AAAT///8Agv////3/////////Uv///wAE////AAAAAAAAAAAAAAAAAAAE////AEz////+////9v///23///8ABP///wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAACc/v////////////////6cAAAAAP//qQAAAeP/4wQAAAAAAAAAAAAAAELF+P/////////kMAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAAAAAAAAAAY/3//TAAAAAAAAAAAAAAAAAAAAAAAAAAAAT///8Af//////////6////yv///0f///8AAAH///8AABX///86////Ov///xT///8AAAH///8AAEf////K////+v////////9/////AAT///8AAAAC////ABn////m/////f///8r///8AA////wH///8AAAAAAAAAAAAAAAAB////A////wj////R/////f///+H///8U////AAH///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACp//8AAAAA8f//////////////////8QAAAAD//6kAAACS//9kAAAAAAAAAAAAAEL7//////////2jGAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAABISEBgAAY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wL///+K///////////////p////sP///zr///8C////AAAAAAAAAAAC////Ov///7D////p//////////////+K////Av///wP///8B////AAAAAAP///8Ah///////////////g////wAF////Af///wAAAAAAAAAAAAAB////Bf///wCD//////////////+I////AAP///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqf//AAAAAFCpqqqqqqqqqqqqqqqqqVAAAAAA//+pAAAAHvf/5Q0AAAAAAAAAAADG//64qqqpk20fAAAAAAAAAABV//9VAAD//6kAAAAAAAAAAAAAqf//AABV//9VAAAAAEb//7EGY/3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH///8B////AFz////R///////////////3////u////3H///8/////IP///yL///8i////IP///z////9x////u/////f//////////////9H///9c////AAH///8B////AAAAAAAC////Av///xX////k/////v////////9h////AAL///8D////AAAAAAAAAAAD////Av///wB4////+v////3////a////E////wH///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKn//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP//qQAAAACL//+xAgAAAAAAAAAA9/+6AAAAAAAAAAAAAAAAAAAAVf//VQAA//+pAAAAAAAAAAAAAKn//wAAVf//VQAAAAAX5v//zv3//WMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///8AF////4T////K////+f//////////////+v///+j////1////9f///+j////6///////////////5////yv///4T///8X////AAP///8AAAAAAAAAAAP///8AQP////z////9/////v///33///8AAAH///8E////BP///wT///8E////BP///wT///8AAACH///////////////6////PP///wAC////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQ//8oAAAAAAAAAAAAAAAAAAAAAAAAAAAAACn//48AAAAAD9n//5ECAAAAAAAAAN7/7hwAAAAAAAAAAAAAAAAAAFX//1UAAP//qQAAAAAAAAAAAACp//8AAFX//1UAAAAAACfm/////WMAAAAAAACc/v/////////////ZFwAAAAAAAAAAA////wAAHv///3z////C////9/////////////////////////////////////f////C////fP///x7///8AAAP///8AAAAAAAAAAAAAA////wBc////9f//////////////tf///z3///8AAAAAAAAAA////z3///+7//////////z////v////UP///wAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUf//6a2qqqqqqqqqqqqqqqqqqqqqqqqqqq3q//9OAAAAAAAn7///sQ0AAAAAAAB3//+iAAAAAAAAAAAAAAAAAABJ//9iAAD//6kAAAAAAAAAAAAAqf//AABi//9JAAAAAAAAJ+X//WMAAAAAAAAA8f///////////////0YAAAAAAAAAAAAB////A////wAADf///zr///9U////bv///5T///+U////bv///1T///86////Df///wAAA////wH///8AAAAAAAAAAAAAAAAD////AD/////W///////////////+////y////4f///9d////Vv///1b///9r////k////9H////////////////////T////Nf///wAE////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACz//////////////////////////////////+xAAAAAAAAAEDv///lZQQAAAAABdX/7QAAAAAAAAAAAAAAAAAAGf7/3mJV///GVVVVVVVVVVVVVcb//1Vi3//+GAAAAAAAAAAjnlIAAAAAAAAAAFCpqqqqqqqqqqqqqoQEAAAAAAAAAAAAAAAB////A////wAAAAAAAAAAAAAD////Af///wAAAAAAAAAAAAAAAAAAAAP///8AEP///5f////3//////////////////////////////////////////////////////////T///+b////Hf///wAE////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABXzU/P///////////////////////////NN6BAAAAAAAAAAAJ9n////jlUkoDA/V/+0AAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wP///8D////BP///wT///8D////A////wP///8B////AAAAAAAAAAAAAAAAAAAAAAAAA////wAAK////4X////M////7f/////////////////////////p////wv///4D///8n////AAAD////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPivf///////////+iAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////A////wAAACb///9I////Vf///1P///8/////H////wAAAAL///8B////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAekeL////////ZGAAAAAAAAAAAAAAAAAAAAAAAGElVZIZYVVVVVVVVVVVVVViGZFVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC////BP///wAAAAAAAAAB////BP///wL///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMmmBnqJuDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB////Av///wP///8E////BP///wP///8C////AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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//////////////aIDgAAAAAAAAAAAAAAACz5////////////////////////+SsAAAAAAAAAAAAAAC/W///+sCQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARJFgAAAAAAAAAAAAAAAAAAAAAWSQQAAAAAAAAAAAAAAAAAAB6R4v//////////4ZAdAAAAAAAAAAAAAAAAAAAAZ/n/////////////////////+WYAAAAAAAAAAAAAAAAAAjVLHwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEyaYGenYFpMgAAAAAAAAAAAAAAAAAAAAAAAAAsfqeqqqqqqqqqqqqqqqqnfSsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE1bIOenoJrMwEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMMj0JAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH5Pk///////////jkh4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGklVVVVVVVVVVVVVVVVVVVVVVVVJGQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAI37X////0AoAAAAAAAAAAAAAAAAAAAAAAAAAAAAQjfj////////////////3iw8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMnP////////////////////////////6aCwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASl/3///////9CAAAAAAAAAAAAAAAAAAAAAAAAAAAo2v///+KTSCgLCydHk+P////ZJwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAnP///////////////////////////////5oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/6////++o+f/9HAAAAAAAAAAAAAAAAAAAAAAAAABB7///42MDAAAAAAAAAAAEZOT//+8/AAAAAAAAAAAAAAAAAAAAAAAAAAAAUKmqqqqqqqrF2j4AAAAAAAAAGf7/3WFVVVVVVVVVVVVVVVVVVVVVVVVh3v/+GAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABU+P//3VgIM///pwAAAAAAAAAAAAAAAAAAAAAAAAAo7///rwwAAAAFLkpKLgUAAAANsf//7ycAAAAAAAAAAAAAAAAAAAAAAAAAAPH////////////ZAAAAAAAAAEn//2EAAAAAAAAAAAAAAAAAAAAAAAAAAGL//0kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA8+v//kQkAAHj//0YAAAAAAAAAAAAAAAAAAAAAAAAQ2v//kQIAACeh7//////uoCYAAAKR///ZDwAAAAAAAAAAAAAAAAAAAAAAAACc/v//////////xQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAX5f//dAAAAACc//8RAAAAAAAAAAAAAAAAAAAAAAAAjf//rwIAAoP7///////////6gAEAArH//4oAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f///6kAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAmv//lQAAAAAAo///BQAAAAAAAAAAAAAAAAAAAAAAH/j/4wwAAqf////ViGBgiNb///+kAQAN5f/3HgAAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+//+pAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIPr/2gcAAAAAAJH//yAAAAAAAAAAAAAAAAAAAAAAAJP//2IAAIL///BZAQAAAAABW/H//38AAGX//5EAAAAAAAAAAAAAAAAAAAAAAAAAAABi/f/+af//qQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIf//10AAAAAAABi//9iAAAAAAAAAAAAAAAAAAAAAAHj/+IDACf7//AtAAAAAAAAAAAu8f/6JQAE5P/iAQAAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQD//6kAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADQ/+4EAAAAAAAAGPv/0AMAAAAAAAAAAAAAAAAAAAA1//+RAACh//9ZAAAdp+bmphwAAFz//58AAJT//zIAAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAA//+pAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAW/v+pAAAAAAAAAACo//9/AAAAAAAAAAAAAAAAAAAAav//SAAF7//VAQAd7f/////sHAAC1//tBABK//9pAAAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAP//qQAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMv//dgAAAAAAAAAAH/P//oADAAAAAAAAHUQKAAAAAIT//yQAL///hgAAp///zs///6UAAIj//y0AJ///ggAAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAD9/6cAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEb//2MAAAAAAAAAAABN/P//0mUiChZJqv3/0QYAAACe//8MAEn//2EAAOb/zwIC0P/lAABi//9IAAz//5wAAAAAAAAAAAAAAAAAAABi/f/+aQAAAAAAnPNQAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABM//9fAAAAAAAAAAAAAEzz//////////////9DAAAAnf//DQBI//9iAADm/9ACAtH/5QAAZP//RwAO//+bAAAAAAAAUPOcAAAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP//fAAAAAAAAAAAAAAAHqb6////////+f//MAAAAIT//yYAL///hwAApv//0ND//6QAAIn//y0AKP//gQAAAAAAAKf//QAAAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABL//6YAAAAAAAAAAAAAAAAAF2CPm5d0L6r//QoAAABr//9JAAXu/9YBABzs/////+wbAALY/+0EAEr//2gAAAAAAACp//8AAABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0v/wBgAAAAAAAAAAAAAAAAAAAAAAAAnx/9QAAAAANP//kwAAoP//WwAAHKXl5aQbAABf//+eAACW//8wAAAAAAAAqf//AABi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAID//1oAAAAAAAAAAAAAAAAAAAAAAABc//96AAAAAAHj/+MEACb6//EuAAAAAAAAAAAw8v/6JAAE5P/hAQAAAAAAAKn//wBi/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAk+v/eBwAAAAAAAAAAAAAAAAAAAAAL4f/8HwAAAAAAkv//ZAAAgP//8VwBAAAAAAJe8v//fAAAZ///kAAAAAAAAACp//9i/f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJX//5UAAAAAAAAAAAAAAAAAAAAAl///kgAAAAAAAB73/+UNAAGk////14lhYYnY////ogEADub/9h0AAAAAAAAAqf///f/+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAW6P//dAAAAAAAAAAAAAAAAAAAef//6BAAAAAAAAAAi///tgMAAX/6///////////5fAEAArL//4gAAAAAAAAAAKn////+aQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADv4//+WBwAAAAAAAAAAAAAJnP//9jsAAAAAAAAAAA/Z//+RAgAAJZ7t/////+2dJAAAApP//9gOAAAAAAAAAADF///////////+nAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVvj//99bBwAAAAAAAAVh3v//+lEAAAAAAAAAAAAAJ+///7ENAAAABC1JSCwEAAAADrP//+4mAAAAAAAAAAAA2f////////////EAAAAAAAAAAAAAAAAAAAAAAABJ//9iAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA66P////GofV5ieq3w////4zkAAAAAAAAAAAAAAABA7///5WUEAAAAAAAAAAAEZ+b//+4/AAAAAAAAAAAAAD7axaqqqqqqqqlQAAAAAAAAAAAAAAAAAAAAAAAAGf7/3mJVVVVVVVVVVVVVVVVVVVVVVVVi3//+GAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABWU+v/////////////4lBQAAAAAAAAAAAAAAAAAACfZ////45VJKAwMKEqW5P///9gmAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACa////////////////////////////////lwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACR/0P///////syDHQAAAAAAAAAAAAAAAAAAAAAAD4r3////////////////9ogOAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC5r+///////////////////////////+mAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAARLk1GLxMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHpHi///////////hkB0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGElVVVVVVVVVVVVVVVVVVVVVVVVJFwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAATJpgZ6dgWkyAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABGCgBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABpJVVVVVVVVVVVVVVVVVVVVVVVVSRkAAAAAAAAAAAAAAAAAAAAAAAAAAB3e//+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMTEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADJz////////////////////////////+mgsAAAAAAAAAAAAAAAAAAAAAABna////5QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMP39MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ9nZFwAAAAAAAAAAAAAAAAAAAAAAAAAAAJz///////////////////////////////+aAAAAAAAAAAAAAAAAAAAAABXU/////7cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//0YAAAAAAAAAAAAAAAAAAAAAAAAAABn+/91hVVVVVVVVVVVVVVVVVVVVVVVVYd7//hgAAAAAAAAAAAAAAAAAABPR///9//9nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ+X//7AEAAAAAAAAAAAAAAAAAAAAAAAAAABJ//9hAAAAAAAAAAAAAAAAAAAAAAAAAABi//9JAAAAAAAAAAAAAAAAAA/L///OyP/9GQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAvD///RIfn/wgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFX//1UAAAAdp+bmphwAAAAAAAAAAAAAAFX//1UAAAAAAAAAAAAAAArA///YF1v//3EAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJuX//7UHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABV//9VAAAd7f/////sHAAAAAAAAAAAAABV//9VAAAAAAAAAAAAAAm9///aGQCs//8hAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAVf//VQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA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AAAAAP//qQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAua/v///////////////////////////pgKAAAAAAAAAAAAAAAAAAAA5f///9oZAAAAAAAAAAAAAAAAAAAAAAAAAIL/2AAAAAAAADD9/TAAAAAAAADY/4IAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABhJdnZVVVVVVVVVVVVVVVVVVVVVSRcAAAAAAAAAAAAAAAAAAAAAALX//94dAAAAAAAAAAAAAAAAAAAAAAAAAAAESRYAAAAAAAAAMTEAAAAAAAAAFkkEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQgIERAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=="
return Library

