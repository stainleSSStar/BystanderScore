NOW=1000; CHAT={}; SENT={}; CLEARS=0; FRAMES={}; COMBAT={}; RAID=0; PARTY=0; UNITS={}; TARGETBOSS=nil; BUFFS={}
bit={band=function(a,b) local r,p=0,1 while a>0 and b>0 do if a%2==1 and b%2==1 then r=r+p end a=math.floor(a/2) b=math.floor(b/2) p=p*2 end return r end}
floor=math.floor; date=os.date
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function GetTime() return NOW end
local M={}
local function def(names) for n in names:gmatch("%S+") do M[n]=M[n] or function() end end end
-- metody istniejace w kliencie 3.3.5a, bez efektu w atrapie
def[[RegisterForClicks RegisterForDrag SetMovable SetResizable SetMinResize SetMaxResize EnableMouse EnableMouseWheel
 SetClampedToScreen StartMoving StartSizing StopMovingOrSizing SetFrameLevel SetShadowColor SetShadowOffset SetHighlightTexture SetNormalTexture SetUserPlaced]]
local function new(kind,parent,layer) local o=setmetatable({kind=kind,parent=parent,layer=layer,pts={},scripts={},shown=true,ev={},kids={},w=0,h=0},{__index=M}) if parent then table.insert(parent.kids,o) end return o end
function CreateFrame(k,name,parent) local f=new(k,parent) FRAMES[#FRAMES+1]=f if name then _G[name]=f end return f end
function M:CreateTexture(_,l) return new("Texture",self,l) end
function M:CreateFontString(_,l) return new("Font",self,l) end
function M:GetHighlightTexture() self.hlt=self.hlt or new("Texture") return self.hlt end
function M:SetScript(n,f) self.scripts[n]=f end
function M:RegisterEvent(e) self.ev[e]=true end
function M:UnregisterEvent(e) self.ev[e]=nil end
function M:Show() self.shown=true end
function M:Hide() local w=self.shown self.shown=false if w and self.scripts.OnHide then self.scripts.OnHide(self) end end
function M:IsShown() return self.shown end
function M:SetPoint(p,a,b,c,d)
 local rel,rp,x,y=self.parent,p,0,0
 if type(a)=="number" then x,y=a,b elseif a~=nil then rel=a if type(b)=="string" then rp,x,y=b,c or 0,d or 0 else x,y=b or 0,c or 0 end end
 for i,q in ipairs(self.pts) do if q[1]==p then table.remove(self.pts,i) break end end
 table.insert(self.pts,{p,rel,rp,x,y}) end
function M:SetAllPoints(r) r=r or self.parent self.pts={{"TOPLEFT",r,"TOPLEFT",0,0},{"BOTTOMRIGHT",r,"BOTTOMRIGHT",0,0}} end
function M:ClearAllPoints() self.pts={} end
function M:GetPoint() local p=self.pts[1] return p[1],p[2],p[3],p[4],p[5] end
function M:SetWidth(v) assert(type(v)=="number") self.w=v end
function M:SetHeight(v) assert(type(v)=="number") self.h=v end
function M:GetWidth() return self.w end
function M:GetHeight() return self.h end
function M:GetLeft() return 700 end
function M:GetCenter() return 0,0 end
function M:GetEffectiveScale() return 1 end
function M:SetScale(s) self.scale=s end
function M:SetFrameStrata(s) self.strata=s end
function M:SetBackdrop(b) self.bd=b end
function M:SetBackdropColor(...) self.bdc={...} end
function M:SetBackdropBorderColor(...) self.bdb={...} end
function M:SetTexture(a,b,c,d) if type(a)=="number" then self.rgba={a,b,c,d or 1} self.tex=nil else self.tex=a self.rgba=nil end end
function M:SetTexCoord(...) self.tc={...} end
function M:SetVertexColor(...) self.vc={...} end
function M:SetGradientAlpha(...) self.grad={...} end
function M:SetFont(f,s) assert(s) self.font=s end
function M:SetNumeric(on) assert(self.kind=="EditBox") self.numeric=on end
function M:SetText(t) if self.kind=="Font" then assert(self.font,"Font not set") end self.text=t and tostring(t) end
function M:SetTextColor(...) self.tcol={...} end
function M:SetJustifyH(j) self.j=j end
function M:GetStringWidth() return #(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")*(self.font or 12)*0.42 end
function M:SetStatusBarTexture(t) self.sbt=t end
function M:SetStatusBarColor(...) self.sbc={...} end
function M:SetMinMaxValues() end
function M:SetValue(v) assert(v==v) self.val=v end
UIParent=new("Frame"); UIParent.w=1100; UIParent.h=560; Minimap=CreateFrame("Frame",nil,UIParent); Minimap.w=140; Minimap.h=140; Minimap:SetPoint("TOPRIGHT",-20,-20)
TIP={} TIPTEXT=""
GameTooltip=setmetatable({},{__index=function(_,k) assert(({SetOwner=1,ClearAllPoints=1,SetPoint=1,AddLine=1,AddDoubleLine=1,Show=1,Hide=1,SetText=1})[k],k) return function(_,a,b) if k=="AddLine" or k=="AddDoubleLine" then assert(a~=nil) TIP[#TIP+1]={a,k=="AddDoubleLine" and b or nil} elseif k=="SetText" then TIPTEXT=a elseif k=="SetOwner" then TIP={} end end end})
DEFAULT_CHAT_FRAME={AddMessage=function(_,m) CHAT[#CHAT+1]=m end}
SlashCmdList={}; StaticPopupDialogs={}; UISpecialFrames={}; POPUP=false
function StaticPopup_Show(n) assert(StaticPopupDialogs[n]) POPUP=n end
function SendChatMessage(m,c,l,t) assert(#m<255 and not m:find("|")) SENT[#SENT+1]=c..":"..m end
function CombatLogClearEntries() CLEARS=CLEARS+1 end
function GetNumRaidMembers() return RAID end
function GetNumPartyMembers() return PARTY end
function IsInGuild() return 1 end
INST={"Northrend","none"}
function GetInstanceInfo() return INST[1],INST[2] end
function UnitGUID(u) return UNITS[u] and UNITS[u][1] end
function UnitName(u) if UNITS[u] then return UNITS[u][2] end end
function UnitClass(u) if UNITS[u] then return UNITS[u][3],UNITS[u][3] end end
function UnitExists(u) return UNITS[u] and 1 end
function UnitAffectingCombat(u) return COMBAT[u] end
function UnitClassification(u) return UNITS[u] and UNITS[u][4] or "normal" end
function UnitIsPlayer() end function UnitIsFriend() end function UnitIsFeignDeath() end
function UnitBuff(u,n) local c=BUFFS[u..n] if c then return n,"","",0,nil,30,NOW+20,c end end
function GetPlayerInfoByGUID() return "Mag","MAGE" end
local SP={[48066]="Power Word: Shield",[47753]="Divine Aegis",[58597]="Sacred Shield",[43010]="Fire Ward",[43039]="Ice Barrier"}
function GetSpellInfo(id) if id==0 then return end return SP[id] or ("Spell"..id),"","Interface\\Icons\\x" end
function GetCursorPosition() return 5,5 end
RAID_CLASS_COLORS={} for k,v in pairs{ROGUE={1,.96,.41},MAGE={.41,.8,.94},DEATHKNIGHT={.77,.12,.23},HUNTER={.67,.83,.45},WARLOCK={.58,.51,.79},WARRIOR={.78,.61,.43},SHAMAN={0,.44,.87},PALADIN={.96,.55,.73},PRIEST={1,1,1},DRUID={1,.49,.04}} do RAID_CLASS_COLORS[k]={r=v[1],g=v[2],b=v[3]} end
CLASS_ICON_TCOORDS={} for k in pairs(RAID_CLASS_COLORS) do CLASS_ICON_TCOORDS[k]={0,.25,0,.25} end
function fire(e,...) for _,f in ipairs(FRAMES) do if f.ev[e] then f.scripts.OnEvent(f,e,...) end end end
function vis(f) while f do if not f.shown then return false end f=f.parent end return true end
function step(t) local n=math.floor(t/0.05+0.5) for i=1,n do NOW=NOW+0.05 for _,f in ipairs(FRAMES) do if f.scripts.OnUpdate and vis(f) then f.scripts.OnUpdate(f,0.05) end end end end
function log(...) fire("COMBAT_LOG_EVENT_UNFILTERED",NOW,...) end

UNKNOWN="Nieznany" INSTTYPE="none" function IsInInstance() return INSTTYPE~="none",INSTTYPE end
getmetatable(UIParent).__index.GetFrameLevel=function() return 2 end

PETSUM=0

ERR_CHAT_PLAYER_NOT_FOUND_S="No player named '%s' is currently playing."
CHANNELS={} function GetChannelList() return unpack(CHANNELS) end
do local M=getmetatable(UIParent).__index
for n in ("SetOrientation SetValueStep SetAutoFocus SetTextInsets SetMaxLetters HighlightText"):gmatch("%S+") do M[n]=function() end end
function M:SetThumbTexture(t) self.thumb=self:CreateTexture(nil,"OVERLAY") self.thumb:SetTexture(t) self.thumb:SetPoint("LEFT",90,0) end
function M:GetThumbTexture() return self.thumb end
function M:SetFocus() FOCUS=self if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end end
function M:ClearFocus() if FOCUS==self then FOCUS=false if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end end end
local cf=CreateFrame function CreateFrame(k,...) local f=cf(k,...) if k=="Slider" then f.SetValue=function(s,v) s.val=v if s.scripts.OnValueChanged then s.scripts.OnValueChanged(s,v) end end f.GetValue=function(s) return s.val end end if k=="EditBox" then f.kind="EditBox" f.GetText=function(s) return s.text or "" end end return f end
end FOCUS=false

-- BystanderScore additions -----------------------------------------------
LOCK=false ITEMS={} LOADED={} ASKED={} NOTIFIED={} INSPECTED=false DELAY=false MOUSEOVERMENU=false FOCUSFRAME=false ADDONS={} OPENED={} CLASS="MAGE"
function InCombatLockdown() return LOCK end
do
 local M=getmetatable(UIParent).__index
 function M:RegisterForDrag() end
 function M:GetScale() return self.scale or 1 end
 function M:GetTop() return 500 end
 function M:GetFrameLevel() return 2 end
 function M:GetText() return self.text end
 function M:HookScript(n,f) assert(f) local o=self.scripts[n] self.scripts[n]=o and function(...) o(...) f(...) end or f end
 -- tooltips: lines are real font strings, like in the client
 local T={}
 function T:SetOwner() self:ClearLines() self.shown=true end
 function T:ClearLines() for i=1,self.n do _G[self.name.."TextLeft"..i].text=nil _G[self.name.."TextRight"..i].text=nil end self.n=0 self.unit=nil self.link=nil if self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end end
 function T:Hide() self:ClearLines() self.shown=false end
 function T:NumLines() return self.n end
 function T:AddLine(a,r,g,b) assert(a~=nil) assert(r==nil or type(b)=="number") self.n=self.n+1 local l=_G[self.name.."TextLeft"..self.n] l:SetText(a) l.tcol={r,g,b} end
 function T:AddDoubleLine(a,b,...) assert(a and b and select("#",...)==6) self:AddLine(a,...) local t=_G[self.name.."TextRight"..self.n] t:SetText(b) t.tcol={select(4,...)} end
 function T:SetText(t) self:ClearLines() self:AddLine(t) end
 function T:GetUnit() if self.unit then return (UnitName(self.unit)),not self.hideunit and self.unit or nil end end
 function T:GetItem() if self.link then return "Item",self.link end end
 function T:SetUnit(u) self:ClearLines() self.shown=true self.unit=u self:AddLine(UnitName(u)) if self.scripts.OnTooltipSetUnit then self.scripts.OnTooltipSetUnit(self) end end
 function T:SetItem(l) self:ClearLines() self.shown=true self.link=l self:AddLine("Item") if self.scripts.OnTooltipSetItem then self.scripts.OnTooltipSetItem(self) self.scripts.OnTooltipSetItem(self) end end
 function T:SetHyperlink(l) local id=tonumber(l:match("item:(%d+)")) ASKED[#ASKED+1]=id end
 function T:line(i) return _G[self.name.."TextLeft"..i].text,_G[self.name.."TextRight"..i].text end
 function T:find(p) for i=1,self.n do local l,r=self:line(i) if l and l:find(p) then return l,r,i end end end
 local cf=CreateFrame
 function CreateFrame(kind,name,parent,template)
  local f=cf(kind,name,parent) f.name=name
  if kind=="GameTooltip" then assert(template=="GameTooltipTemplate") f.n=0 f.shown=false for k,v in pairs(T) do f[k]=v end
   for i=1,40 do for _,s in ipairs{"Left","Right"} do local t=f:CreateFontString() t.font=12 _G[name.."Text"..s..i]=t end end end
  return f end
end
for _,n in ipairs{"GameTooltip","ItemRefTooltip","ShoppingTooltip1","ShoppingTooltip2","ShoppingTooltip3"} do CreateFrame("GameTooltip",n,nil,"GameTooltipTemplate") end
PaperDollFrame=CreateFrame("Frame","PaperDollFrame",UIParent) CharacterModelFrame=CreateFrame("Frame","CharacterModelFrame",PaperDollFrame)
InspectFrame=false InspectPaperDollFrame=false InspectModelFrame=false Examiner=false ElvUI=false
function openInspect(u) -- Blizzard_InspectUI loads on demand
 if not InspectFrame then InspectFrame=CreateFrame("Frame","InspectFrame",UIParent) InspectPaperDollFrame=CreateFrame("Frame","InspectPaperDollFrame",InspectFrame) InspectModelFrame=CreateFrame("Frame","InspectModelFrame",InspectPaperDollFrame) end
 NotifyInspect(u) InspectFrame.unit=u InspectFrame.shown=true end
LOCALIZED_CLASS_NAMES_MALE={MAGE="Mage",HUNTER="Hunter",PRIEST="Priest",WARRIOR="Warrior",DEATHKNIGHT="Death Knight",ROGUE="Rogue",DRUID="Druid"}
ITEM_QUALITY_COLORS={} for i=-1,6 do -- like FrameXML 3.3.5a: no entry for heirlooms (7)
 ITEM_QUALITY_COLORS[i]={r=.5,g=.5,b=1} end
WorldFrame={}
function GetMouseFocus() return FOCUSFRAME end
function IsAddOnLoaded(n) return ADDONS[n] end
function GetRealmName() return "Icecrown" end
function MouseIsOver() return MOUSEOVERMENU end
function ToggleCharacter(n) OPENED[#OPENED+1]=n end
function InspectUnit(u) OPENED[#OPENED+1]=u end
-- units: UNITS[token]={guid,name,class,far=,offline=,gear={slot=link}}
function UnitIsPlayer(u) return UNITS[u] and not UNITS[u].npc and 1 or nil end
function UnitIsUnit(a,b) return UNITS[a] and UNITS[b] and UNITS[a][1]==UNITS[b][1] end
function UnitIsConnected(u) return UNITS[u] and not UNITS[u].offline end
function UnitGroupRolesAssigned(u) local r=UNITS[u] and UNITS[u].role return r=="tank",r=="healer",r=="dps" end
function GetPartyAssignment(a,u) return a=="MAINTANK" and UNITS[u] and UNITS[u].mt or nil end
function UnitIsVisible(u) return UNITS[u] and not UNITS[u].far end
function CanInspect(u) return UNITS[u] and not UNITS[u].npc and not UnitIsUnit(u,"player") and not UNITS[u].enemy end
function CheckInteractDistance(u) return UNITS[u] and not UNITS[u].far end
function NotifyInspect(u) assert(not LOCK,"inspect in combat") assert(CanInspect(u)) NOTIFIED[#NOTIFIED+1]=UNITS[u][2] INSPECTED=not DELAY and UNITS[u][1] or false end
function hooksecurefunc(n,f) local o=_G[n] _G[n]=function(...) o(...) f(...) end end
function link(id,ench) return "|cffa335ee|Hitem:"..id..":"..(ench or 0)..":0:0:0:0:0:0:80|h[Item "..id.."]|h|r" end
-- the client has no link for an item it has not loaded, but shows its icon
local function gear(u,s) local x=UNITS[u] if x and x.gear and (x[1]==INSPECTED or UnitIsUnit(u,"player")) then return x.gear[s] end end
local function id(l) return l and tonumber(l:match("item:(%d+)")) end
function GetInventoryItemLink(u,s) local l=gear(u,s) return l and not LOADED[id(l)] and l or nil end
function GetInventoryItemID(u,s) return id(gear(u,s)) end
function GetInventoryItemTexture(u,s) return gear(u,s) and "icon" end
ITEMCALLS=0
function GetItemInfo(l) ITEMCALLS=ITEMCALLS+1 local i=type(l)=="number" and l or id(l) local x=ITEMS[i] if not x or LOADED[i] then return end return "Item "..i,link(i),x[1],x[2],80,"","",1,x[3],"tex" end
time=function() return 1700000000+math.floor(NOW) end
-- talents, like the 3.3.5a client: an inspect answer comes after a moment, in the order of the requests,
-- and INSPECT_TALENT_READY does not say whose it is. TALENTS[guid]={active=1,{14,57,0,ranks={["Blade Barrier"]=5}},{...}}
TALENTS={} ANSWERS={} INSPECTTALENTS=false SILENT=false
TREES={PRIEST={"Discipline","Holy","Shadow"},DEATHKNIGHT={"Blood","Frost","Unholy"},DRUID={"Balance","Feral Combat","Restoration"},MAGE={"Arcane","Fire","Frost"},HUNTER={"Beast Mastery","Marksmanship","Survival"}}
SPELLNAMES={[49182]="Blade Barrier",[49042]="Toughness",[55129]="Anticipation",[57873]="Protector of the Pack"}
function GetSpellInfo(id) return SPELLNAMES[id] end
local function classOf(guid) for _,u in pairs(UNITS) do if u[1]==guid then return u[3] end end end
local function talents(inspect) if inspect then return INSPECTTALENTS and TALENTS[INSPECTTALENTS[1]],INSPECTTALENTS and INSPECTTALENTS[2] end return TALENTS.ME,classOf("ME") end
function GetActiveTalentGroup(inspect,pet) assert(type(inspect)=="boolean" and pet==false) local t=talents(inspect) return t and t.active or 1 end
function GetNumTalentGroups(inspect) local t=talents(inspect) return t and #t or 1 end
function GetTalentTabInfo(tab,inspect,pet,group) local t,class=talents(inspect) if not class then return end local g=t and t[group] return TREES[class][tab],"icon"..tab,g and g[tab] or 0,(class..TREES[class][tab]):gsub(" ",""),0 end
function GetNumTalents(tab) return tab==1 and 4 or 0 end
function GetTalentInfo(tab,i,inspect,pet,group) local n=({"Blade Barrier","Toughness","Anticipation","Protector of the Pack"})[i] local t=talents(inspect) return n,"ic",1,1,t and t[group].ranks and t[group].ranks[n] or 0,5 end
do local ask=NotifyInspect function NotifyInspect(u) ask(u) if not SILENT and not DELAY then ANSWERS[#ANSWERS+1]={NOW+0.1,UNITS[u][1],UNITS[u][3]} end end
local st=step function step(t) for _=1,math.floor(t/0.05+0.5) do while ANSWERS[1] and NOW>=ANSWERS[1][1] do local a=table.remove(ANSWERS,1) INSPECTTALENTS={a[2],a[3]} fire("INSPECT_TALENT_READY") end st(0.05) end end end
