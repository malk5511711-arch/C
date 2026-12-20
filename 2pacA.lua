local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local OWNER_USERNAME = "malk_55117"
local KING_USERNAME = "hussen_1435hh"
local QUEEN_USERNAME = "Haya123ooh"

local DEVS = { ["malk_55117"] = true, ["IV_SEE"] = true, ["Fatima_093377"] = true }
local ADMINS = { ["Iraqi_2101"] = true, ["omar728555"] = true }
local tempAdmins, tempDevs, customChatTags = {}, {}, {}

local camView = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1024, 768)
local IS_MOBILE = (camView.X < 760) or ((camView.X / math.max(1, camView.Y)) > 1.85)

local STATE = {
	idToken = nil, dmTargetUser = nil, rpRemote = nil, colorRemote = nil,
	sessionStartTime = os.time() - 5, seenMsgIds = {}, activeUsersCache = {},
	globalUsersCache = {}, recentDMs = {}, announcedJoins = {}, allUsersProfiles = {},
	bubbleTimers = {}, selectedStyleIndex = 1, selectedThemeIndex = 1,
	slowModeSeconds = 1.5, lastPublicMsgTick = 0, chatLocked = false,
	myChatFrozen = false, espEnabled = true, replyingToData = nil,
	customAvatarId = "", userBioText = "2pac chat V2 user ✨",
	activeChatMode = "SERVER_PUBLIC", xp = 0, level = 1, coins = 50,
	likesCount = 0, clanTag = "", clanName = "", partnerName = "",
	partnerUserId = "", unlockedItems = {}, dailyMsgsSent = 0,
	dailyAuraUsed = false, dailyGamePlayed = false, dailyBoxClaimed = false,
	currentMyAura = "NONE", activeMySongId = "", activeMySongName = "",
	activeMyEmote = "", pinnedText = "", lastTouchTick = tick(),
	unreadTotal2P = 0, unreadPrivateDM = 0, onlineCount = 1,
	dockPosX = IS_MOBILE and 112 or 165, dockPosY = IS_MOBILE and 6 or 8,
	chatPosX = IS_MOBILE and 8 or 12, chatPosY = IS_MOBILE and 64 or 74
}

local UI, FN = {}, {}

local function isOwner(u) return tostring(u or "") == OWNER_USERNAME end
local function getRole(u)
	u = tostring(u or "")
	local ul = string.lower(u)
	if DEVS[u] or tempDevs[ul] then return "DEV" end
	if u == KING_USERNAME then return "KING" end
	if u == QUEEN_USERNAME then return "QUEEN" end
	if ADMINS[u] or tempAdmins[ul] then return "ADMIN" end
	return "USER"
end
local function isStaffRole(r) return r == "DEV" or r == "ADMIN" or r == "KING" or r == "QUEEN" end
local function formatRoleName(dName, r, rawUser, lvlNum, cTag, pPartner)
	local b = dName
	if r == "DEV" then b = dName .. " (المطور)"
	elseif r == "KING" then b = dName .. " (King)"
	elseif r == "QUEEN" then b = dName .. " (Queen)"
	elseif r == "ADMIN" then b = dName .. " (أدمن)" end
	local prefix = ""
	local tag = rawUser and customChatTags[string.lower(tostring(rawUser))]
	if tag and tag ~= "" then prefix = prefix .. "[" .. tag .. "] " end
	if cTag and tostring(cTag) ~= "" then prefix = prefix .. "🛡️[" .. tostring(cTag) .. "] " end
	if lvlNum and tonumber(lvlNum) and tonumber(lvlNum) > 1 then prefix = prefix .. "[Lv." .. tostring(lvlNum) .. "] " end
	if pPartner and tostring(pPartner) ~= "" then prefix = prefix .. "💞" end
	return prefix .. b
end

local API_KEY = "AIzaSyB0Wk7_VlCprRYRdjq37mS6v8v6R-SkDfM"
local DB_URL = "https://" .. "pac-chat-6822a-default-rtdb" .. ".firebaseio.com"
local AUTH_HOST = "identitytoolkit" .. "." .. "googleapis" .. "." .. "com"

local NAME_STYLES = {
	{ name = "ذهبي ملكي", hex = "#ffd166", color = Color3.fromRGB(255, 209, 102) },
	{ name = "سماوي نيون", hex = "#64d2ff", color = Color3.fromRGB(100, 210, 255) },
	{ name = "أحمر ياقوتي", hex = "#ff4d6d", color = Color3.fromRGB(255, 77, 109) },
	{ name = "أخضر زمردي", hex = "#06d6a0", color = Color3.fromRGB(6, 214, 160) },
	{ name = "بنفسجي نيون", hex = "#c77dff", color = Color3.fromRGB(199, 125, 255) },
	{ name = "وردي ملكي", hex = "#ff6eb4", color = Color3.fromRGB(255, 110, 180) }
}

local THEMES = {
	{ name = "زجاجي داكن V2", bg = Color3.fromRGB(13, 15, 22), head = Color3.fromRGB(20, 23, 34), stroke = Color3.fromRGB(100, 210, 255), trans = 0.14 },
	{ name = "ذهبي ملكي", bg = Color3.fromRGB(22, 18, 13), head = Color3.fromRGB(34, 28, 19), stroke = Color3.fromRGB(255, 215, 0), trans = 0.14 },
	{ name = "نيون سايبربانك", bg = Color3.fromRGB(20, 12, 34), head = Color3.fromRGB(34, 18, 56), stroke = Color3.fromRGB(255, 70, 210), trans = 0.12 },
	{ name = "زجاجي شفاف", bg = Color3.fromRGB(18, 22, 30), head = Color3.fromRGB(26, 32, 44), stroke = Color3.fromRGB(180, 230, 255), trans = 0.34 }
}

local SETTINGS_FILE = "2pac_chat_v2_data.json"
FN.saveLocalSettings = function()
	if writefile then
		pcall(function()
			writefile(SETTINGS_FILE, HttpService:JSONEncode({
				style = STATE.selectedStyleIndex, theme = STATE.selectedThemeIndex,
				bio = STATE.userBioText, avatar = STATE.customAvatarId,
				xp = STATE.xp, level = STATE.level, coins = STATE.coins, likes = STATE.likesCount,
				clanTag = STATE.clanTag, clanName = STATE.clanName,
				partnerName = STATE.partnerName, partnerUserId = STATE.partnerUserId,
				unlockedItems = STATE.unlockedItems,
				dockPosX = STATE.dockPosX, dockPosY = STATE.dockPosY,
				chatPosX = STATE.chatPosX, chatPosY = STATE.chatPosY
			}))
		end)
	end
end

if isfile and readfile and isfile(SETTINGS_FILE) then
	pcall(function()
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if type(d) == "table" then
			STATE.selectedStyleIndex = NAME_STYLES[tonumber(d.style) or 1] and (tonumber(d.style) or 1) or 1
			STATE.selectedThemeIndex = THEMES[tonumber(d.theme) or 1] and (tonumber(d.theme) or 1) or 1
			STATE.userBioText = tostring(d.bio or STATE.userBioText)
			STATE.customAvatarId = tostring(d.avatar or "")
			STATE.xp = tonumber(d.xp) or 0
			STATE.level = math.max(1, tonumber(d.level) or 1)
			STATE.coins = tonumber(d.coins) or 50
			STATE.likesCount = tonumber(d.likes) or 0
			STATE.clanTag = tostring(d.clanTag or "")
			STATE.clanName = tostring(d.clanName or "")
			STATE.partnerName = tostring(d.partnerName or "")
			STATE.partnerUserId = tostring(d.partnerUserId or "")
			STATE.unlockedItems = type(d.unlockedItems) == "table" and d.unlockedItems or {}
			STATE.dockPosX = tonumber(d.dockPosX) or STATE.dockPosX
			STATE.dockPosY = tonumber(d.dockPosY) or STATE.dockPosY
			STATE.chatPosX = tonumber(d.chatPosX) or STATE.chatPosX
			STATE.chatPosY = tonumber(d.chatPosY) or STATE.chatPosY
		end
	end)
end

local requestFunc = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
FN.sendRequest = function(url, method, bodyTable)
	if not requestFunc then return nil end
	local ok, res = pcall(function()
		return requestFunc({
			Url = url, Method = method or "GET",
			Headers = { ["Content-Type"] = "application/json" },
			Body = (method == "GET") and nil or (bodyTable and HttpService:JSONEncode(bodyTable) or "{}")
		})
	end)
	if ok and res and res.Body then
		local decOk, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
		if decOk then return data end
	end
	return nil
end

FN.authFirebase = function()
	local res = FN.sendRequest("https://" .. AUTH_HOST .. "/v1/accounts:signUp?key=" .. API_KEY, "POST", { returnSecureToken = true })
	if res and res.idToken then STATE.idToken = res.idToken return true end
	return false
end

for _, old in ipairs(playerGui:GetChildren()) do
	if old.Name == "2PAC_CHAT_UI" or string.sub(old.Name, 1, 11) == "2PAC_BUBBLE" or string.sub(old.Name, 1, 11) == "2PAC_LOGESP" then old:Destroy() end
end

for _, v in ipairs(RS:GetDescendants()) do
	if v:IsA("RemoteEvent") then
		if v.Name == "1RPNam1eTex1t" then STATE.rpRemote = v
		elseif v.Name == "1RPNam1eColo1r" then STATE.colorRemote = v end
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "2PAC_CHAT_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui
UI.gui = gui

FN.playClickSound = function()
	pcall(function()
		local s = Instance.new("Sound", gui)
		s.SoundId = "rbxassetid://6895079853"
		s.Volume = 0.35
		s.PlaybackSpeed = 1.25
		s:Play()
		game:GetService("Debris"):AddItem(s, 1.5)
	end)
end

FN.playNotifSound = function(pitch, customId)
	pcall(function()
		local snd = Instance.new("Sound", gui)
		snd.SoundId = customId or "rbxassetid://6026984224"
		snd.Volume = customId and 1 or 0.5
		snd.PlaybackSpeed = pitch or 1.1
		snd:Play()
		game:GetService("Debris"):AddItem(snd, 3)
	end)
end

local dynamicIsland = Instance.new("Frame", gui)
dynamicIsland.Size = UDim2.new(0, IS_MOBILE and 155 or 195, 0, IS_MOBILE and 22 or 26)
dynamicIsland.AnchorPoint = Vector2.new(0.5, 0)
dynamicIsland.Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 34 or 42)
dynamicIsland.BackgroundColor3 = Color3.fromRGB(10, 11, 16)
dynamicIsland.BackgroundTransparency = 0.06
dynamicIsland.ZIndex = 40
Instance.new("UICorner", dynamicIsland).CornerRadius = UDim.new(1, 0)
local diStroke = Instance.new("UIStroke", dynamicIsland)
diStroke.Color = Color3.fromRGB(100, 210, 255)
diStroke.Thickness = 1.4
UI.dynamicIsland = dynamicIsland

local diLabel = Instance.new("TextLabel", dynamicIsland)
diLabel.Size = UDim2.new(1, -16, 1, 0)
diLabel.Position = UDim2.new(0, 8, 0, 0)
diLabel.BackgroundTransparency = 1
diLabel.Text = "👑 2pac V2 • جاهز"
diLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
diLabel.Font = Enum.Font.GothamBold
diLabel.TextSize = IS_MOBILE and 9.5 or 11
diLabel.TextTruncate = Enum.TextTruncate.AtEnd
diLabel.ZIndex = 41

local diPulseId = 0
FN.triggerDynamicIsland = function(textStr, accentCol, durationSec)
	diPulseId = diPulseId + 1
	local curId = diPulseId
	diLabel.Text = textStr
	diStroke.Color = accentCol or Color3.fromRGB(100, 210, 255)
	TweenService:Create(dynamicIsland, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, IS_MOBILE and 245 or 290, 0, IS_MOBILE and 26 or 32) }):Play()
	task.delay(durationSec or 4.5, function()
		if diPulseId == curId and dynamicIsland and dynamicIsland.Parent then
			diLabel.Text = (STATE.activeMySongName ~= "" and ("🎵 " .. STATE.activeMySongName)) or ("👑 2pac V2 • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins))
			diStroke.Color = (STATE.activeMySongName ~= "" and Color3.fromRGB(0, 210, 180)) or Color3.fromRGB(100, 210, 255)
			TweenService:Create(dynamicIsland, TweenInfo.new(0.22), { Size = UDim2.new(0, IS_MOBILE and 155 or 195, 0, IS_MOBILE and 22 or 26) }):Play()
		end
	end)
end

FN.showNiceToast = function(msgText, col) FN.playNotifSound(0.95) FN.triggerDynamicIsland(msgText, col or Color3.fromRGB(255, 209, 102), 3.5) end
FN.showCenterAnnouncement = function(senderLabel, roleType, msgText)
	FN.playNotifSound(1.35)
	local col = (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.fromRGB(255, 215, 0)
	FN.triggerDynamicIsland("📢 " .. senderLabel .. ": " .. msgText, col, 7)
end

FN.makeDraggable = function(dragHandle, targetFrame, saveKeyPrefix)
	local dragging, dragStart, startPos = false, nil, nil
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			STATE.lastTouchTick = tick()
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if saveKeyPrefix == "DOCK" then STATE.dockPosX, STATE.dockPosY = targetFrame.Position.X.Offset, targetFrame.Position.Y.Offset FN.saveLocalSettings()
					elseif saveKeyPrefix == "CHAT" then STATE.chatPosX, STATE.chatPosY = targetFrame.Position.X.Offset, targetFrame.Position.Y.Offset FN.saveLocalSettings() end
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

local dockW, dockH, btnS = IS_MOBILE and 126 or 148, IS_MOBILE and 30 or 36, IS_MOBILE and 24 or 30
local smartDock = Instance.new("Frame", gui)
smartDock.Size = UDim2.new(0, dockW, 0, dockH)
smartDock.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY)
smartDock.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
smartDock.BackgroundTransparency = 0.08
smartDock.ZIndex = 16
Instance.new("UICorner", smartDock).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", smartDock).Color = Color3.fromRGB(100, 210, 255)
FN.makeDraggable(smartDock, smartDock, "DOCK")
UI.smartDock = smartDock

local function makeDockBtn(xPos, sz, bg, txt, col, tSz)
	local b = Instance.new("TextButton", smartDock)
	b.Size = UDim2.new(0, sz, 0, sz)
	b.Position = UDim2.new(0, xPos, 0.5, -sz / 2)
	b.BackgroundColor3 = bg
	b.Text = txt
	b.TextColor3 = col or Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = tSz
	b.ZIndex = 17
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	return b
end

UI.hideAllBtn = makeDockBtn(5, btnS - 2, Color3.fromRGB(24, 27, 38), "👁️", nil, IS_MOBILE and 10.5 or 12)
UI.toggle = makeDockBtn(IS_MOBILE and 32 or 36, btnS, Color3.fromRGB(22, 26, 38), "2P", Color3.fromRGB(100, 210, 255), IS_MOBILE and 11 or 12.5)
Instance.new("UIStroke", UI.toggle).Color = Color3.fromRGB(100, 210, 255)

local badge2P = Instance.new("Frame", UI.toggle)
badge2P.Size, badge2P.Position, badge2P.BackgroundColor3, badge2P.Visible, badge2P.ZIndex = UDim2.new(0, 14, 0, 14), UDim2.new(1, -9, 0, -3), Color3.fromRGB(255, 50, 75), false, 20
Instance.new("UICorner", badge2P).CornerRadius = UDim.new(1, 0)
local badge2PLbl = Instance.new("TextLabel", badge2P)
badge2PLbl.Size, badge2PLbl.BackgroundTransparency, badge2PLbl.Text, badge2PLbl.TextColor3, badge2PLbl.Font, badge2PLbl.TextSize, badge2PLbl.ZIndex = UDim2.new(1, 0, 1, 0), 1, "0", Color3.new(1, 1, 1), Enum.Font.GothamBold, 8.5, 21

UI.aiDockBtn = makeDockBtn(IS_MOBILE and 62 or 72, btnS, Color3.fromRGB(22, 32, 46), "🤖", nil, IS_MOBILE and 12 or 14)
Instance.new("UIStroke", UI.aiDockBtn).Color = Color3.fromRGB(0, 230, 200)

UI.menuCircleBtn = makeDockBtn(IS_MOBILE and 92 or 108, btnS + 2, Color3.fromRGB(32, 28, 18), "⚡", Color3.fromRGB(255, 209, 102), IS_MOBILE and 13 or 15)
Instance.new("UIStroke", UI.menuCircleBtn).Color = Color3.fromRGB(255, 209, 102)

local quickGridFrame = Instance.new("Frame", gui)
quickGridFrame.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY + dockH + 6)
quickGridFrame.Size = UDim2.new(0, 214, 0, 164)
quickGridFrame.Visible = false
quickGridFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
quickGridFrame.ZIndex = 35
Instance.new("UICorner", quickGridFrame).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", quickGridFrame).Color = Color3.fromRGB(255, 209, 102)
UI.quickGridFrame = quickGridFrame

local qgPad = Instance.new("UIPadding", quickGridFrame)
qgPad.PaddingTop, qgPad.PaddingBottom, qgPad.PaddingLeft, qgPad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8)
local qgLayout = Instance.new("UIGridLayout", quickGridFrame)
qgLayout.CellSize, qgLayout.CellPadding, qgLayout.HorizontalAlignment = UDim2.new(0, 44, 0, 44), UDim2.new(0, 6, 0, 6), Enum.HorizontalAlignment.Center

local function makeGridCircle(iconTxt, subTxt, col)
	local b = Instance.new("TextButton", quickGridFrame)
	b.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	b.Text = ""
	b.ZIndex = 36
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 11)
	local s = Instance.new("UIStroke", b)
	s.Color = col
	local ic = Instance.new("TextLabel", b)
	ic.Size, ic.Position, ic.BackgroundTransparency, ic.Text, ic.TextSize, ic.ZIndex = UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 3), 1, iconTxt, 15, 37
	local lb = Instance.new("TextLabel", b)
	lb.Size, lb.Position, lb.BackgroundTransparency, lb.Text, lb.TextColor3, lb.Font, lb.TextSize, lb.ZIndex = UDim2.new(1, 0, 0, 13), UDim2.new(0, 0, 0, 26), 1, subTxt, col, Enum.Font.GothamBold, 9, 37
	return b, s
end

UI.extMsgsBtn = makeGridCircle("📩", "رسائل", Color3.fromRGB(255, 209, 102))
UI.extGlobalBtn = makeGridCircle("🌍", "عالمي", Color3.fromRGB(6, 214, 160))
UI.extAurasBtn = makeGridCircle("✨", "هالات", Color3.fromRGB(255, 130, 200))
UI.extMusicBtn = makeGridCircle("🎵", "أغاني", Color3.fromRGB(0, 210, 180))
UI.extDanceBtn = makeGridCircle("💃", "رقص", Color3.fromRGB(255, 165, 60))
UI.extSoundsBtn = makeGridCircle("🔊", "أصوات", Color3.fromRGB(100, 210, 255))
UI.extAvatarBtn = makeGridCircle("👤", "حسابي", Color3.fromRGB(180, 220, 255))
UI.extStyleBtn, UI.extStyleStroke = makeGridCircle("🎨", "لون", Color3.fromRGB(199, 125, 255))
UI.extCamBtn = makeGridCircle("📸", "تصوير", Color3.fromRGB(255, 105, 140))
UI.extRadarBtn = makeGridCircle("🧭", "رادار", Color3.fromRGB(80, 240, 160))
UI.extCmdsBtn = makeGridCircle("📓", "أوامر", Color3.fromRGB(255, 110, 180))
UI.extAboutBtn = makeGridCircle("👑", "عنا", Color3.fromRGB(255, 215, 0))

local badgeDM = Instance.new("Frame", UI.extMsgsBtn)
badgeDM.Size, badgeDM.Position, badgeDM.BackgroundColor3, badgeDM.Visible, badgeDM.ZIndex = UDim2.new(0, 16, 0, 16), UDim2.new(1, -11, 0, -4), Color3.fromRGB(255, 45, 75), false, 39
Instance.new("UICorner", badgeDM).CornerRadius = UDim.new(1, 0)
local badgeDMLbl = Instance.new("TextLabel", badgeDM)
badgeDMLbl.Size, badgeDMLbl.BackgroundTransparency, badgeDMLbl.Text, badgeDMLbl.TextColor3, badgeDMLbl.Font, badgeDMLbl.TextSize, badgeDMLbl.ZIndex = UDim2.new(1, 0, 1, 0), 1, "0", Color3.new(1, 1, 1), Enum.Font.GothamBold, 9, 40

local dotLightning = Instance.new("Frame", UI.menuCircleBtn)
dotLightning.Size, dotLightning.Position, dotLightning.BackgroundColor3, dotLightning.Visible, dotLightning.ZIndex = UDim2.new(0, 9, 0, 9), UDim2.new(1, -6, 0, -1), Color3.fromRGB(255, 45, 75), false, 20
Instance.new("UICorner", dotLightning).CornerRadius = UDim.new(1, 0)

FN.addUnread2P = function() STATE.unreadTotal2P = STATE.unreadTotal2P + 1 badge2PLbl.Text = tostring(STATE.unreadTotal2P) badge2P.Visible = true end
FN.clearUnread2P = function() STATE.unreadTotal2P = 0 badge2P.Visible = false end
FN.addUnreadDM = function() STATE.unreadPrivateDM = STATE.unreadPrivateDM + 1 badgeDMLbl.Text = tostring(STATE.unreadPrivateDM) badgeDM.Visible = true dotLightning.Visible = true end
FN.clearUnreadDM = function() STATE.unreadPrivateDM = 0 badgeDM.Visible = false dotLightning.Visible = false end

local circlesOpen = false
UI.menuCircleBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	circlesOpen = not circlesOpen
	UI.menuCircleBtn.Text = circlesOpen and "✕" or "⚡"
	quickGridFrame.Position = UDim2.new(0, math.clamp(smartDock.Position.X.Offset, 6, camView.X - 224), 0, smartDock.Position.Y.Offset + dockH + 6)
	quickGridFrame.Visible = circlesOpen
end)
do
	local curTheme = THEMES[STATE.selectedThemeIndex] or THEMES[1]
	local frame = Instance.new("Frame", gui)
	frame.Size = UDim2.new(0, IS_MOBILE and 300 or 355, 0, IS_MOBILE and 225 or 275)
	frame.Position = UDim2.new(0, STATE.chatPosX, 0, STATE.chatPosY)
	frame.BackgroundColor3 = curTheme.bg
	frame.BackgroundTransparency = curTheme.trans or 0.14
	frame.BorderSizePixel = 0
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
	UI.frame = frame

	local frameStroke = Instance.new("UIStroke", frame)
	frameStroke.Color = curTheme.stroke
	frameStroke.Transparency = 0.25
	frameStroke.Thickness = 1.6
	UI.frameStroke = frameStroke
	frame.InputBegan:Connect(function() STATE.lastTouchTick = tick() end)

	local header = Instance.new("Frame", frame)
	header.Size = UDim2.new(1, 0, 0, 32)
	header.BackgroundColor3 = curTheme.head
	header.BackgroundTransparency = 0.15
	header.BorderSizePixel = 0
	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)
	UI.header = header
	FN.makeDraggable(header, frame, "CHAT")

	local title = Instance.new("TextLabel", header)
	title.Size, title.Position, title.BackgroundTransparency = UDim2.new(0, 190, 0, 16), UDim2.new(0, 10, 0, 2), 1
	title.Text = "● 2pac (1) • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins)
	title.TextColor3, title.Font, title.TextSize, title.TextXAlignment = Color3.fromRGB(255, 209, 102), Enum.Font.GothamBold, 11, Enum.TextXAlignment.Left
	UI.title = title
	FN.updateTopStatsLabel = function() title.Text = "● 2pac (" .. tostring(math.max(1, STATE.onlineCount or 1)) .. ") • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins) end

	local creditLbl = Instance.new("TextLabel", header)
	creditLbl.Size, creditLbl.Position, creditLbl.BackgroundTransparency = UDim2.new(0, 175, 0, 11), UDim2.new(0, 12, 0, 18), 1
	creditLbl.Text, creditLbl.TextColor3, creditLbl.Font, creditLbl.TextSize, creditLbl.TextXAlignment = "2pac chat V2 • by malk_55117", Color3.fromRGB(165, 175, 195), Enum.Font.GothamBold, 9, Enum.TextXAlignment.Left

	local roomBtn = Instance.new("TextButton", header)
	roomBtn.Size, roomBtn.Position, roomBtn.BackgroundColor3 = UDim2.new(0, 82, 0, 20), UDim2.new(1, -90, 0.5, -10), Color3.fromRGB(35, 42, 56)
	roomBtn.Text, roomBtn.TextColor3, roomBtn.Font, roomBtn.TextSize = "🌐 عام", Color3.fromRGB(100, 210, 255), Enum.Font.GothamBold, 10.5
	Instance.new("UICorner", roomBtn).CornerRadius = UDim.new(0, 6)
	local roomStroke = Instance.new("UIStroke", roomBtn)
	roomStroke.Color = Color3.fromRGB(100, 210, 255)
	UI.roomBtn = roomBtn
	FN.setRoomBadge = function(mode, labelText, col) STATE.activeChatMode = mode roomBtn.Text = labelText roomBtn.TextColor3 = col roomStroke.Color = col end

	local function makeSubPage(vis)
		local p = Instance.new("Frame", frame)
		p.Size, p.Position, p.BackgroundTransparency, p.Visible = UDim2.new(1, 0, 1, -60), UDim2.new(0, 0, 0, 32), 1, vis
		return p
	end
	local pageChat, pageClans, pageShop, pageQuests = makeSubPage(true), makeSubPage(false), makeSubPage(false), makeSubPage(false)
	UI.pageChat = pageChat

	local bottomNav = Instance.new("Frame", frame)
	bottomNav.Size, bottomNav.Position, bottomNav.BackgroundColor3, bottomNav.ZIndex = UDim2.new(1, -18, 0, 22), UDim2.new(0, 9, 1, -26), Color3.fromRGB(20, 23, 34), 12
	Instance.new("UICorner", bottomNav).CornerRadius = UDim.new(0, 7)
	local navLayout = Instance.new("UIListLayout", bottomNav)
	navLayout.FillDirection, navLayout.Padding, navLayout.HorizontalAlignment, navLayout.VerticalAlignment = Enum.FillDirection.Horizontal, UDim.new(0, 4), Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center

	local function makeNavTab(txt, isAct)
		local b = Instance.new("TextButton", bottomNav)
		b.Size = UDim2.new(0.238, 0, 0, 18)
		b.BackgroundColor3 = isAct and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(30, 34, 48)
		b.Text, b.TextColor3 = txt, isAct and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(210, 215, 230)
		b.Font, b.TextSize, b.ZIndex = Enum.Font.GothamBold, 9.5, 13
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
		return b
	end
	local navChatBtn, navClanBtn, navShopBtn, navQuestBtn = makeNavTab("💬 الشات", true), makeNavTab("🛡️ الكلان", false), makeNavTab("🛒 المتجر", false), makeNavTab("🎁 المهام", false)
	UI.navChatBtn = navChatBtn

	FN.switchMainPage = function(targetPage, activeBtn)
		FN.playClickSound()
		STATE.lastTouchTick = tick()
		pageChat.Visible, pageClans.Visible, pageShop.Visible, pageQuests.Visible = (targetPage == pageChat), (targetPage == pageClans), (targetPage == pageShop), (targetPage == pageQuests)
		for _, btn in ipairs({ navChatBtn, navClanBtn, navShopBtn, navQuestBtn }) do
			local act = (btn == activeBtn)
			btn.BackgroundColor3 = act and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(30, 34, 48)
			btn.TextColor3 = act and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(210, 215, 230)
		end
	end
	navChatBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageChat, navChatBtn) end)
	navClanBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageClans, navClanBtn) end)
	navShopBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageShop, navShopBtn) end)
	navQuestBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageQuests, navQuestBtn) end)

	-- صفحة الكلانات الحية
	local myClanLbl = Instance.new("TextLabel", pageClans)
	myClanLbl.Size, myClanLbl.Position, myClanLbl.BackgroundColor3, myClanLbl.TextColor3, myClanLbl.Font, myClanLbl.TextSize = UDim2.new(1, -18, 0, 22), UDim2.new(0, 9, 0, 4), Color3.fromRGB(24, 28, 40), Color3.fromRGB(100, 210, 255), Enum.Font.GothamBold, 10.5
	Instance.new("UICorner", myClanLbl).CornerRadius = UDim.new(0, 6)

	local tagBox = Instance.new("TextBox", pageClans)
	tagBox.Size, tagBox.Position, tagBox.BackgroundColor3, tagBox.TextColor3, tagBox.PlaceholderText, tagBox.Text, tagBox.Font, tagBox.TextSize = UDim2.new(0.28, 0, 0, 24), UDim2.new(0, 9, 0, 30), Color3.fromRGB(28, 32, 44), Color3.new(1, 1, 1), "شعار (4)", "", Enum.Font.GothamBold, 10
	Instance.new("UICorner", tagBox).CornerRadius = UDim.new(0, 6)

	local nameBox = Instance.new("TextBox", pageClans)
	nameBox.Size, nameBox.Position, nameBox.BackgroundColor3, nameBox.TextColor3, nameBox.PlaceholderText, nameBox.Text, nameBox.Font, nameBox.TextSize = UDim2.new(0.42, 0, 0, 24), UDim2.new(0.30, 6, 0, 30), Color3.fromRGB(28, 32, 44), Color3.new(1, 1, 1), "اسم الكلان...", "", Enum.Font.Gotham, 10
	Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 6)

	local createClanBtn = Instance.new("TextButton", pageClans)
	createClanBtn.Size, createClanBtn.Position, createClanBtn.BackgroundColor3, createClanBtn.Text, createClanBtn.TextColor3, createClanBtn.Font, createClanBtn.TextSize = UDim2.new(0.24, -8, 0, 24), UDim2.new(0.75, 2, 0, 30), Color3.fromRGB(6, 214, 160), "صنع (100🪙)", Color3.fromRGB(15, 17, 24), Enum.Font.GothamBold, 9.5
	Instance.new("UICorner", createClanBtn).CornerRadius = UDim.new(0, 6)

	local clansScroll = Instance.new("ScrollingFrame", pageClans)
	clansScroll.Position, clansScroll.Size, clansScroll.BackgroundTransparency, clansScroll.BorderSizePixel, clansScroll.ScrollBarThickness, clansScroll.CanvasSize = UDim2.new(0, 9, 0, 58), UDim2.new(1, -18, 1, -62), 1, 0, 3, UDim2.new(0, 0, 0, 0)
	local clLayout = Instance.new("UIListLayout", clansScroll)
	clLayout.Padding = UDim.new(0, 4)
	clLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() clansScroll.CanvasSize = UDim2.new(0, 0, 0, clLayout.AbsoluteContentSize.Y + 6) end)

	local function addClanRowUI(tagStr, nameStr, ownerStr)
		local row = Instance.new("Frame", clansScroll)
		row.Size, row.BackgroundColor3 = UDim2.new(1, -4, 0, 25), Color3.fromRGB(24, 27, 38)
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
		local lbl = Instance.new("TextLabel", row)
		lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment, lbl.TextTruncate = UDim2.new(1, -64, 1, 0), UDim2.new(0, 8, 0, 0), 1, "🛡️ [" .. tagStr .. "] " .. nameStr .. " • 👑" .. tostring(ownerStr or "2pac"), Color3.new(1, 1, 1), Enum.Font.GothamBold, 10, Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
		local jBtn = Instance.new("TextButton", row)
		jBtn.Size, jBtn.Position = UDim2.new(0, 50, 0, 19), UDim2.new(1, -54, 0.5, -9.5)
		jBtn.BackgroundColor3 = (STATE.clanTag == tagStr) and Color3.fromRGB(60, 65, 80) or Color3.fromRGB(0, 180, 216)
		jBtn.Text, jBtn.TextColor3, jBtn.Font, jBtn.TextSize = (STATE.clanTag == tagStr) and "عضو" or "دخول", Color3.new(1, 1, 1), Enum.Font.GothamBold, 9.5
		Instance.new("UICorner", jBtn).CornerRadius = UDim.new(0, 5)
		jBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.clanTag, STATE.clanName = tagStr, nameStr
			FN.saveLocalSettings()
			FN.renderClanPage()
			FN.showNiceToast("🛡️ انضممت إلى كلان [" .. tagStr .. "]!", Color3.fromRGB(6, 214, 160))
		end)
	end

	FN.renderClanPage = function()
		myClanLbl.Text = (STATE.clanTag ~= "") and ("كلانك الحالي: [" .. STATE.clanTag .. "] " .. STATE.clanName) or "أنت غير منضم لأي كلان حالياً"
		for _, c in ipairs(clansScroll:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		local seen = {}
		if STATE.clanTag ~= "" then seen[STATE.clanTag] = true addClanRowUI(STATE.clanTag, STATE.clanName, player.DisplayName) end
		for _, cl in ipairs({ { tag = "IRAQ", name = "أسود الرافدين 🇮🇶", owner = "malk_55117" }, { tag = "KING", name = "ملوك 2pac 👑", owner = "hussen_1435hh" }, { tag = "KURD", name = "كوردستان ❤️☀️💚", owner = "IV_SEE" } }) do
			if not seen[cl.tag] then seen[cl.tag] = true addClanRowUI(cl.tag, cl.name, cl.owner) end
		end
		if STATE.idToken and FN.fastGetJson then
			task.spawn(function()
				local cloudClans = FN.fastGetJson(DB_URL .. "/clans.json?auth=" .. STATE.idToken)
				if type(cloudClans) == "table" then
					for cTag, cInfo in pairs(cloudClans) do
						if type(cInfo) == "table" and cInfo.name and not seen[tostring(cTag)] then
							seen[tostring(cTag)] = true
							addClanRowUI(tostring(cTag), tostring(cInfo.name), tostring(cInfo.owner or "لاعب"))
						end
					end
				end
			end)
		end
	end

	createClanBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		local t, n = string.upper(tostring(tagBox.Text or ""):gsub("%s", "")), tostring(nameBox.Text or "")
		if #t < 2 or #t > 4 or n:gsub("%s", "") == "" then FN.showNiceToast("⚠️ اكتب شعار 2-4 أحرف واسم الكلان", Color3.fromRGB(255, 107, 107)) return end
		if STATE.coins < 100 and not isStaffRole(getRole(player.Name)) then FN.showNiceToast("⚠️ تحتاج 100 عملة 🪙 لصنع كلان!", Color3.fromRGB(255, 209, 102)) return end
		if not isStaffRole(getRole(player.Name)) then STATE.coins = STATE.coins - 100 end
		STATE.clanTag, STATE.clanName = t, n
		FN.saveLocalSettings()
		FN.updateTopStatsLabel()
		if STATE.idToken then
			task.spawn(function() FN.sendRequest(DB_URL .. "/clans/" .. t .. ".json?auth=" .. STATE.idToken, "PUT", { tag = t, name = n, owner = player.DisplayName }) end)
		end
		FN.renderClanPage()
		FN.showNiceToast("🎉 تم صنع ونشر كلان [" .. t .. "] للجميع!", Color3.fromRGB(6, 214, 160))
	end)
	FN.renderClanPage()

	-- المتجر والمهام
	local shopScroll = Instance.new("ScrollingFrame", pageShop)
	shopScroll.Position, shopScroll.Size, shopScroll.BackgroundTransparency, shopScroll.BorderSizePixel, shopScroll.ScrollBarThickness = UDim2.new(0, 9, 0, 4), UDim2.new(1, -18, 1, -8), 1, 0, 3
	Instance.new("UIListLayout", shopScroll).Padding = UDim.new(0, 4)
	for _, it in ipairs({
		{ id = "TITLE_LEGEND", name = "👑 لقب: أسطورة الشات", price = 80, kind = "TITLE", val = "أسطورة الشات" },
		{ id = "TITLE_BOSS", name = "🔥 لقب: زعيم السيرفر", price = 120, kind = "TITLE", val = "زعيم السيرفر" },
		{ id = "XP_BOOST", name = "⚡ حزمة +150 نقطة خبرة XP", price = 60, kind = "XP", val = 150 }
	}) do
		local row = Instance.new("Frame", shopScroll)
		row.Size, row.BackgroundColor3 = UDim2.new(1, -4, 0, 28), Color3.fromRGB(24, 27, 38)
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)
		local lbl = Instance.new("TextLabel", row)
		lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment = UDim2.new(1, -76, 1, 0), UDim2.new(0, 8, 0, 0), 1, it.name, Color3.new(1, 1, 1), Enum.Font.GothamBold, 10.5, Enum.TextXAlignment.Left
		local buyBtn = Instance.new("TextButton", row)
		buyBtn.Size, buyBtn.Position, buyBtn.BackgroundColor3 = UDim2.new(0, 64, 0, 20), UDim2.new(1, -70, 0.5, -10), STATE.unlockedItems[it.id] and Color3.fromRGB(6, 214, 160) or Color3.fromRGB(255, 209, 102)
		buyBtn.Text, buyBtn.TextColor3, buyBtn.Font, buyBtn.TextSize = STATE.unlockedItems[it.id] and "مُفعّل ✅" or (tostring(it.price) .. " 🪙"), Color3.fromRGB(15, 17, 24), Enum.Font.GothamBold, 10
		Instance.new("UICorner", buyBtn).CornerRadius = UDim.new(0, 6)
		buyBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if not STATE.unlockedItems[it.id] then
				if STATE.coins < it.price and not isStaffRole(getRole(player.Name)) then FN.showNiceToast("⚠️ رصيدك غير كافٍ!", Color3.fromRGB(255, 107, 107)) return end
				if not isStaffRole(getRole(player.Name)) then STATE.coins = STATE.coins - it.price end
				if it.kind ~= "XP" then STATE.unlockedItems[it.id] = true end
			end
			if it.kind == "TITLE" then customChatTags[string.lower(player.Name)] = it.val FN.showNiceToast("👑 تم تفعيل: " .. it.val, Color3.fromRGB(6, 214, 160))
			elseif it.kind == "XP" then STATE.xp = STATE.xp + it.val FN.showNiceToast("⚡ حصلت على +150 XP!", Color3.fromRGB(6, 214, 160)) end
			if it.kind ~= "XP" then buyBtn.Text, buyBtn.BackgroundColor3 = "مُفعّل ✅", Color3.fromRGB(6, 214, 160) end
			FN.saveLocalSettings() FN.updateTopStatsLabel()
		end)
	end

	local function makeQuestLbl(y)
		local l = Instance.new("TextLabel", pageQuests)
		l.Size, l.Position, l.BackgroundColor3, l.TextColor3, l.Font, l.TextSize = UDim2.new(1, -18, 0, 22), UDim2.new(0, 9, 0, y), Color3.fromRGB(24, 27, 38), Color3.new(1, 1, 1), Enum.Font.GothamBold, 10
		Instance.new("UICorner", l).CornerRadius = UDim.new(0, 6)
		return l
	end
	local q1Lbl, q2Lbl, q3Lbl = makeQuestLbl(6), makeQuestLbl(32), makeQuestLbl(58)
	local boxBtn = Instance.new("TextButton", pageQuests)
	boxBtn.Size, boxBtn.Position, boxBtn.BackgroundColor3, boxBtn.Text, boxBtn.TextColor3, boxBtn.Font, boxBtn.TextSize = UDim2.new(1, -18, 0, 28), UDim2.new(0, 9, 0, 86), Color3.fromRGB(255, 209, 102), "🎁 صندوق الحظ اليومي", Color3.fromRGB(18, 20, 28), Enum.Font.GothamBold, 10.5
	Instance.new("UICorner", boxBtn).CornerRadius = UDim.new(0, 7)

	FN.refreshQuestsUI = function()
		local m = math.min(5, STATE.dailyMsgsSent)
		q1Lbl.Text = (m >= 5 and "✅ " or "⏳ ") .. "1. أرسل 5 رسائل (" .. tostring(m) .. "/5)"
		q2Lbl.Text = (STATE.dailyAuraUsed and "✅ " or "⏳ ") .. "2. جرب أي هالة (" .. (STATE.dailyAuraUsed and "1/1" or "0/1") .. ")"
		q3Lbl.Text = (STATE.dailyGamePlayed and "✅ " or "⏳ ") .. "3. العب /dice أو /rps (" .. (STATE.dailyGamePlayed and "1/1" or "0/1") .. ")"
		if STATE.dailyBoxClaimed then boxBtn.Text, boxBtn.BackgroundColor3, boxBtn.TextColor3 = "🎉 تم استلام الجائزة!", Color3.fromRGB(60, 65, 80), Color3.new(1, 1, 1)
		elseif m >= 5 and STATE.dailyAuraUsed and STATE.dailyGamePlayed then boxBtn.Text, boxBtn.BackgroundColor3 = "🎁 افتح صندوق الحظ (+120 🪙)", Color3.fromRGB(6, 214, 160) end
	end
	boxBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if STATE.dailyBoxClaimed or STATE.dailyMsgsSent < 5 or not STATE.dailyAuraUsed or not STATE.dailyGamePlayed then FN.showNiceToast("⚠️ أكمل المهام الثلاث أولاً!", Color3.fromRGB(255, 209, 102)) return end
		STATE.dailyBoxClaimed = true STATE.coins = STATE.coins + 120 STATE.xp = STATE.xp + 100
		FN.saveLocalSettings() FN.updateTopStatsLabel() FN.refreshQuestsUI()
		FN.showNiceToast("🎊 مبروك! ربحت 120 🪙 و +100 XP!", Color3.fromRGB(6, 214, 160))
	end)
	FN.refreshQuestsUI()
end
do
	local aiWin = Instance.new("Frame", gui)
	aiWin.Size, aiWin.AnchorPoint, aiWin.Position, aiWin.BackgroundColor3, aiWin.Visible, aiWin.ZIndex = UDim2.new(0, 315, 0, 260), Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), Color3.fromRGB(16, 20, 30), false, 26
	Instance.new("UICorner", aiWin).CornerRadius = UDim.new(0, 14)
	Instance.new("UIStroke", aiWin).Color = Color3.fromRGB(0, 230, 200)
	FN.makeDraggable(aiWin, aiWin)
	UI.aiWin = aiWin

	local aiTitle = Instance.new("TextLabel", aiWin)
	aiTitle.Size, aiTitle.Position, aiTitle.BackgroundTransparency, aiTitle.Text, aiTitle.TextColor3, aiTitle.Font, aiTitle.TextSize, aiTitle.TextXAlignment, aiTitle.ZIndex = UDim2.new(1, -40, 0, 28), UDim2.new(0, 14, 0, 4), 1, "🤖 مساعد 2pac AI الذكي (سريع)", Color3.fromRGB(0, 230, 200), Enum.Font.GothamBold, 12.5, Enum.TextXAlignment.Left, 27
	local aiClose = Instance.new("TextButton", aiWin)
	aiClose.Size, aiClose.Position, aiClose.BackgroundTransparency, aiClose.Text, aiClose.TextColor3, aiClose.Font, aiClose.TextSize, aiClose.ZIndex = UDim2.new(0, 24, 0, 24), UDim2.new(1, -30, 0, 6), 1, "✕", Color3.fromRGB(255, 107, 107), Enum.Font.GothamBold, 14, 27
	aiClose.MouseButton1Click:Connect(function() FN.playClickSound() aiWin.Visible = false end)

	local aiScroll = Instance.new("ScrollingFrame", aiWin)
	aiScroll.Position, aiScroll.Size, aiScroll.BackgroundTransparency, aiScroll.BorderSizePixel, aiScroll.ScrollBarThickness, aiScroll.CanvasSize, aiScroll.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -76), 1, 0, 3, UDim2.new(0, 0, 0, 0), 27
	local aiLayout = Instance.new("UIListLayout", aiScroll)
	aiLayout.Padding = UDim.new(0, 4)
	aiLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() aiScroll.CanvasSize = UDim2.new(0, 0, 0, aiLayout.AbsoluteContentSize.Y + 8) aiScroll.CanvasPosition = Vector2.new(0, aiScroll.CanvasSize.Y.Offset) end)

	local function appendAiBubble(who, txt, isBot)
		local b = Instance.new("TextLabel", aiScroll)
		b.BackgroundColor3 = isBot and Color3.fromRGB(22, 36, 46) or Color3.fromRGB(30, 34, 48)
		b.Text, b.TextColor3, b.Font, b.TextSize, b.TextWrapped, b.TextXAlignment, b.ZIndex = " " .. who .. ": " .. txt, isBot and Color3.fromRGB(160, 250, 235) or Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, true, Enum.TextXAlignment.Left, 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.Size = UDim2.new(1, -6, 0, math.max(24, math.ceil((#who + #txt + 4) / 36) * 16 + 8))
	end
	appendAiBubble("🤖 2pac AI", "هلا بيك! اسألني أي شي باللهجة العراقية أو العربية ✨", true)

	local aiInput = Instance.new("TextBox", aiWin)
	aiInput.Position, aiInput.Size, aiInput.BackgroundColor3, aiInput.TextColor3, aiInput.PlaceholderText, aiInput.Text, aiInput.Font, aiInput.TextSize, aiInput.ZIndex = UDim2.new(0, 10, 1, -34), UDim2.new(1, -72, 0, 26), Color3.fromRGB(26, 30, 42), Color3.new(1, 1, 1), "اسأل الذكاء الاصطناعي...", "", Enum.Font.Gotham, 11, 28
	Instance.new("UICorner", aiInput).CornerRadius = UDim.new(0, 7)

	local aiSendBtn = Instance.new("TextButton", aiWin)
	aiSendBtn.Position, aiSendBtn.Size, aiSendBtn.BackgroundColor3, aiSendBtn.Text, aiSendBtn.TextColor3, aiSendBtn.Font, aiSendBtn.TextSize, aiSendBtn.ZIndex = UDim2.new(1, -58, 1, -34), UDim2.new(0, 48, 0, 26), Color3.fromRGB(0, 210, 180), "اسأل", Color3.fromRGB(15, 17, 24), Enum.Font.GothamBold, 11, 28
	Instance.new("UICorner", aiSendBtn).CornerRadius = UDim.new(0, 7)

	local lastAiTick = 0
	local function getLocalBrain(q)
		local ql = string.lower(tostring(q or ""))
		if string.find(ql, "مطور") or string.find(ql, "مالك") then return "المالك هو الأسطورة malk_55117 والمطورين IV_SEE و Fatima_093377 👑"
		elseif string.find(ql, "هلو") or string.find(ql, "سلام") or string.find(ql, "مرحبا") or string.find(ql, "شلونك") then return "هلا بيك يا غالي! منور 2pac chat V2، شلون أقدر أساعدك اليوم؟ ✨"
		elseif string.find(ql, "كلان") then return "تگدر تصنع كلان خاص بيك من تبويب (🛡️ الكلان) بالأسفل وينضمون إله كل اللاعبين!"
		elseif string.find(ql, "اوامر") or string.find(ql, "أوامر") then return "اضغط على زر ⚡ بالأعلى وبعدين اختار (📓 أوامر) وراح تشوف كل أوامر السكربت!"
		elseif string.find(ql, "نكت") then return "مرة واحد دخل بروكهافن اشترى قصر ونسى يقفل الباب، طلع لقى السيرفر كله نايم بصالته 😂" end
		return nil
	end

	FN.ask2pacAI = function(promptText, onResultCallback)
		if tick() - lastAiTick < 2 then if onResultCallback then onResultCallback("⏳ انتظر ثانيتين!") end return end
		lastAiTick = tick()
		task.spawn(function()
			local url = "https://pollinations.ai" .. HttpService:UrlEncode("أجب بالعربية باختصار شديد (سطر واحد): " .. tostring(promptText))
			local reply = nil
			if requestFunc then
				local ok, res = pcall(function() return requestFunc({ Url = url, Method = "GET" }) end)
				if ok and res and res.Body and #res.Body > 1 and #res.Body < 320 and not string.find(res.Body, "<html") then reply = res.Body:gsub("\n", " ") end
			end
			if not reply then
				local ok, raw = pcall(function() return game:HttpGet(url, true) end)
				if ok and raw and #raw > 1 and #raw < 320 and not string.find(raw, "<html") then reply = raw:gsub("\n", " ") end
			end
			if not reply then reply = getLocalBrain(promptText) or ("سؤالك حلو يا " .. player.DisplayName .. "! استمتع بوقتك في 2pac chat V2 👑") end
			if onResultCallback then onResultCallback(reply) end
		end)
	end

	local function submitAiWindow()
		local q = tostring(aiInput.Text or "")
		if q:gsub("%s", "") == "" then return end
		aiInput.Text = ""
		appendAiBubble("أنت", q, false)
		FN.ask2pacAI(q, function(ans) appendAiBubble("🤖 2pac AI", ans, true) end)
	end
	aiSendBtn.MouseButton1Click:Connect(function() FN.playClickSound() submitAiWindow() end)
	aiInput.FocusLost:Connect(function(e) if e then submitAiWindow() end end)
end
do
	local profileWin = Instance.new("Frame", gui)
	profileWin.Size, profileWin.AnchorPoint, profileWin.Position, profileWin.BackgroundColor3, profileWin.Visible, profileWin.ZIndex = UDim2.new(0, 285, 0, 295), Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), Color3.fromRGB(22, 23, 30), false, 20
	Instance.new("UICorner", profileWin).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", profileWin).Color = Color3.fromRGB(100, 210, 255)
	FN.makeDraggable(profileWin, profileWin)
	UI.profileWin = profileWin

	local pwTitle = Instance.new("TextLabel", profileWin)
	pwTitle.Size, pwTitle.Position, pwTitle.BackgroundTransparency, pwTitle.Text, pwTitle.TextColor3, pwTitle.Font, pwTitle.TextSize, pwTitle.TextXAlignment, pwTitle.ZIndex = UDim2.new(1, -36, 0, 28), UDim2.new(0, 12, 0, 4), 1, "👤 بروفايلي وإعدادات الواجهة", Color3.new(1, 1, 1), Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left, 21
	local pwClose = Instance.new("TextButton", profileWin)
	pwClose.Size, pwClose.Position, pwClose.BackgroundTransparency, pwClose.Text, pwClose.TextColor3, pwClose.Font, pwClose.TextSize, pwClose.ZIndex = UDim2.new(0, 24, 0, 24), UDim2.new(1, -28, 0, 6), 1, "✕", Color3.fromRGB(255, 107, 107), Enum.Font.GothamBold, 13, 21
	pwClose.MouseButton1Click:Connect(function() FN.playClickSound() profileWin.Visible = false end)

	local bioBox = Instance.new("TextBox", profileWin)
	bioBox.Size, bioBox.Position, bioBox.BackgroundColor3, bioBox.TextColor3, bioBox.Text, bioBox.PlaceholderText, bioBox.TextWrapped, bioBox.Font, bioBox.TextSize, bioBox.ZIndex = UDim2.new(1, -24, 0, 42), UDim2.new(0, 12, 0, 34), Color3.fromRGB(30, 32, 42), Color3.new(1, 1, 1), STATE.userBioText, "اكتب نبذة عنك...", true, Enum.Font.Gotham, 11.5, 21
	Instance.new("UICorner", bioBox).CornerRadius = UDim.new(0, 8)

	local avatarBox = Instance.new("TextBox", profileWin)
	avatarBox.Size, avatarBox.Position, avatarBox.BackgroundColor3, avatarBox.TextColor3, avatarBox.Text, avatarBox.PlaceholderText, avatarBox.Font, avatarBox.TextSize, avatarBox.ZIndex = UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 82), Color3.fromRGB(30, 32, 42), Color3.new(1, 1, 1), STATE.customAvatarId, "ID صورة رمزية (اختياري)", Enum.Font.Gotham, 11, 21
	Instance.new("UICorner", avatarBox).CornerRadius = UDim.new(0, 8)

	local themeBtn = Instance.new("TextButton", profileWin)
	themeBtn.Size, themeBtn.Position, themeBtn.BackgroundColor3, themeBtn.TextColor3, themeBtn.Font, themeBtn.TextSize, themeBtn.ZIndex = UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 114), Color3.fromRGB(35, 40, 56), Color3.fromRGB(255, 209, 102), Enum.Font.GothamBold, 11, 21
	themeBtn.Text = "🎨 الثيم: " .. ((THEMES[STATE.selectedThemeIndex] or THEMES[1]).name)
	Instance.new("UICorner", themeBtn).CornerRadius = UDim.new(0, 8)
	themeBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.selectedThemeIndex = (STATE.selectedThemeIndex % #THEMES) + 1
		local th = THEMES[STATE.selectedThemeIndex] or THEMES[1]
		UI.frame.BackgroundColor3, UI.frame.BackgroundTransparency, UI.header.BackgroundColor3, UI.frameStroke.Color = th.bg, th.trans or 0.14, th.head, th.stroke
		themeBtn.Text = "🎨 الثيم: " .. th.name
		FN.saveLocalSettings()
	end)

	local resetPosBtn = Instance.new("TextButton", profileWin)
	resetPosBtn.Size, resetPosBtn.Position, resetPosBtn.BackgroundColor3, resetPosBtn.Text, resetPosBtn.TextColor3, resetPosBtn.Font, resetPosBtn.TextSize, resetPosBtn.ZIndex = UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 146), Color3.fromRGB(55, 62, 82), "🔄 إعادة ضبط أماكن الواجهة", Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, 21
	Instance.new("UICorner", resetPosBtn).CornerRadius = UDim.new(0, 8)
	resetPosBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.dockPosX, STATE.dockPosY = IS_MOBILE and 112 or 165, IS_MOBILE and 6 or 8
		STATE.chatPosX, STATE.chatPosY = IS_MOBILE and 8 or 12, IS_MOBILE and 64 or 74
		UI.smartDock.Position, UI.frame.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY), UDim2.new(0, STATE.chatPosX, 0, STATE.chatPosY)
		FN.saveLocalSettings()
		FN.showNiceToast("✅ تمت إعادة الواجهة لمكانها المثالي!", Color3.fromRGB(6, 214, 160))
	end)

	local saveProfileBtn = Instance.new("TextButton", profileWin)
	saveProfileBtn.Size, saveProfileBtn.Position, saveProfileBtn.BackgroundColor3, saveProfileBtn.Text, saveProfileBtn.TextColor3, saveProfileBtn.Font, saveProfileBtn.TextSize, saveProfileBtn.ZIndex = UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 178), Color3.fromRGB(6, 214, 160), "حفظ التعديلات", Color3.fromRGB(15, 17, 24), Enum.Font.GothamBold, 12, 21
	Instance.new("UICorner", saveProfileBtn).CornerRadius = UDim.new(0, 8)
	saveProfileBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.userBioText = bioBox.Text ~= "" and bioBox.Text or STATE.userBioText
		STATE.customAvatarId = avatarBox.Text:gsub("%D", "")
		FN.saveLocalSettings()
		profileWin.Visible = false
		FN.showNiceToast("✅ تم تحديث البروفايل!", Color3.fromRGB(6, 214, 160))
	end)

	local roleInfoLbl = Instance.new("TextLabel", profileWin)
	roleInfoLbl.Size, roleInfoLbl.Position, roleInfoLbl.BackgroundTransparency, roleInfoLbl.TextWrapped, roleInfoLbl.TextColor3, roleInfoLbl.Font, roleInfoLbl.TextSize, roleInfoLbl.ZIndex = UDim2.new(1, -24, 0, 42), UDim2.new(0, 12, 0, 212), 1, true, Color3.fromRGB(255, 209, 102), Enum.Font.GothamBold, 10.5, 21
	roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name) .. " | Lv." .. tostring(STATE.level) .. " | 🪙" .. tostring(STATE.coins) .. "\n❤️ الإعجابات: " .. tostring(STATE.likesCount) .. " | 🛡️ الكلان: " .. (STATE.clanTag ~= "" and STATE.clanTag or "بدون")
	UI.roleInfoLbl = roleInfoLbl

	local userCardWin = Instance.new("Frame", gui)
	userCardWin.Size, userCardWin.AnchorPoint, userCardWin.Position, userCardWin.BackgroundColor3, userCardWin.Visible, userCardWin.ZIndex = UDim2.new(0, 275, 0, 255), Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), Color3.fromRGB(20, 22, 30), false, 24
	Instance.new("UICorner", userCardWin).CornerRadius = UDim.new(0, 14)
	Instance.new("UIStroke", userCardWin).Color = Color3.fromRGB(255, 209, 102)
	FN.makeDraggable(userCardWin, userCardWin)

	local ucClose = Instance.new("TextButton", userCardWin)
	ucClose.Size, ucClose.Position, ucClose.BackgroundTransparency, ucClose.Text, ucClose.TextColor3, ucClose.Font, ucClose.TextSize, ucClose.ZIndex = UDim2.new(0, 24, 0, 24), UDim2.new(1, -28, 0, 6), 1, "✕", Color3.fromRGB(255, 107, 107), Enum.Font.GothamBold, 13, 25
	ucClose.MouseButton1Click:Connect(function() FN.playClickSound() userCardWin.Visible = false end)

	local ucAvatar = Instance.new("ImageLabel", userCardWin)
	ucAvatar.Size, ucAvatar.Position, ucAvatar.BackgroundColor3, ucAvatar.ZIndex = UDim2.new(0, 50, 0, 50), UDim2.new(0.5, -25, 0, 10), Color3.fromRGB(30, 32, 42), 25
	Instance.new("UICorner", ucAvatar).CornerRadius = UDim.new(1, 0)

	local ucName = Instance.new("TextLabel", userCardWin)
	ucName.Size, ucName.Position, ucName.BackgroundTransparency, ucName.TextColor3, ucName.Font, ucName.TextSize, ucName.ZIndex = UDim2.new(1, -20, 0, 18), UDim2.new(0, 10, 0, 64), 1, Color3.new(1, 1, 1), Enum.Font.GothamBold, 13, 25

	local ucStatsLbl = Instance.new("TextLabel", userCardWin)
	ucStatsLbl.Size, ucStatsLbl.Position, ucStatsLbl.BackgroundTransparency, ucStatsLbl.TextColor3, ucStatsLbl.Font, ucStatsLbl.TextSize, ucStatsLbl.ZIndex = UDim2.new(1, -20, 0, 18), UDim2.new(0, 10, 0, 84), 1, Color3.fromRGB(100, 210, 255), Enum.Font.GothamBold, 10.5, 25

	local ucBio = Instance.new("TextLabel", userCardWin)
	ucBio.Size, ucBio.Position, ucBio.BackgroundColor3, ucBio.TextColor3, ucBio.Font, ucBio.TextSize, ucBio.TextWrapped, ucBio.ZIndex = UDim2.new(1, -24, 0, 40), UDim2.new(0, 12, 0, 106), Color3.fromRGB(30, 32, 42), Color3.fromRGB(210, 215, 230), Enum.Font.Gotham, 11, true, 25
	Instance.new("UICorner", ucBio).CornerRadius = UDim.new(0, 8)

	local ucLikeBtn = Instance.new("TextButton", userCardWin)
	ucLikeBtn.Size, ucLikeBtn.Position, ucLikeBtn.BackgroundColor3, ucLikeBtn.Text, ucLikeBtn.TextColor3, ucLikeBtn.Font, ucLikeBtn.TextSize, ucLikeBtn.ZIndex = UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 152), Color3.fromRGB(255, 75, 120), "❤️ إعجاب بالبروفايل", Color3.new(1, 1, 1), Enum.Font.GothamBold, 11.5, 25
	Instance.new("UICorner", ucLikeBtn).CornerRadius = UDim.new(0, 8)

	local ucDmBtn = Instance.new("TextButton", userCardWin)
	ucDmBtn.Size, ucDmBtn.Position, ucDmBtn.BackgroundColor3, ucDmBtn.Text, ucDmBtn.TextColor3, ucDmBtn.Font, ucDmBtn.TextSize, ucDmBtn.ZIndex = UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 184), Color3.fromRGB(0, 180, 216), "📩 مراسلة خاصة (همس)", Color3.new(1, 1, 1), Enum.Font.GothamBold, 12, 25
	Instance.new("UICorner", ucDmBtn).CornerRadius = UDim.new(0, 8)

	local selectedCardUser = nil
	FN.openUserProfileCard = function(uid, uName, dName, avId)
		local uidStr = tostring(uid)
		selectedCardUser = { userId = uidStr, name = tostring(uName), displayName = tostring(dName) }
		ucName.Text = tostring(dName)
		local prof = STATE.allUsersProfiles[uidStr] or {}
		local cInfo = (prof.clanTag and prof.clanTag ~= "") and ("🛡️ [" .. tostring(prof.clanTag) .. "]") or "🛡️ بدون كلان"
		ucStatsLbl.Text = cInfo .. " • Lv." .. tostring(prof.level or 1) .. " • ❤️ " .. tostring(prof.likes or 0)
		ucBio.Text = (prof.bio and prof.bio ~= "") and prof.bio or "لا توجد نبذة"
		local finalAv = (avId and tostring(avId) ~= "") and avId or prof.avatarId
		ucAvatar.Image = (finalAv and tostring(finalAv) ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(finalAv) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. uidStr .. "&w=150&h=150")
		userCardWin.Visible = true
	end
	ucLikeBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if selectedCardUser then
			FN.pushToFirebase(player.DisplayName, selectedCardUser.userId, "#ff4d6d", "PROFILE_LIKE", selectedCardUser.userId, "", true)
			FN.showNiceToast("❤️ أرسلت إعجاباً إلى " .. selectedCardUser.displayName, Color3.fromRGB(255, 100, 150))
			userCardWin.Visible = false
		end
	end)
	ucDmBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if selectedCardUser then
			STATE.dmTargetUser = selectedCardUser
			STATE.recentDMs[selectedCardUser.userId] = selectedCardUser
			FN.setRoomBadge("PRIVATE_DM", "🔒 " .. selectedCardUser.displayName, Color3.fromRGB(255, 209, 102))
			userCardWin.Visible = false
		end
	end)

	local messages = Instance.new("ScrollingFrame", UI.pageChat)
	messages.Position, messages.Size, messages.BackgroundTransparency, messages.BorderSizePixel, messages.ScrollBarThickness, messages.ScrollBarImageColor3, messages.CanvasSize = UDim2.new(0, 8, 0, 2), UDim2.new(1, -16, 1, -46), 1, 0, 3, Color3.fromRGB(100, 210, 255), UDim2.new(0, 0, 0, 0)
	local layout = Instance.new("UIListLayout", messages)
	layout.Padding, layout.SortOrder = UDim.new(0, 2), Enum.SortOrder.LayoutOrder
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() messages.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 6) messages.CanvasPosition = Vector2.new(0, messages.CanvasSize.Y.Offset) end)

	FN.addMessageToUI = function(senderName, text, colorHex, roleType, senderUserId, avatarImgId, replyQuote, rawUsername)
		local cleanName = tostring(senderName or ""):gsub("<", ""):gsub(">", "")
		local cleanText = tostring(text or ""):gsub("<", ""):gsub(">", "")
		local isRoyal = (roleType == "KING" or roleType == "QUEEN")

		local holder = Instance.new("Frame", messages)
		holder.BackgroundColor3 = (roleType == "DEV") and Color3.fromRGB(16, 17, 24) or (isRoyal and Color3.fromRGB(30, 22, 35) or Color3.fromRGB(22, 25, 34))
		holder.BackgroundTransparency = (roleType == "DEV" or isRoyal) and 0.25 or 0.96
		Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 6)
		if roleType == "DEV" or isRoyal then Instance.new("UIStroke", holder).Color = (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.fromRGB(255, 215, 0) end

		local avatarImg = Instance.new("ImageButton", holder)
		avatarImg.Size, avatarImg.Position, avatarImg.BackgroundColor3, avatarImg.ZIndex = UDim2.new(0, 19, 0, 19), UDim2.new(0, 3, 0, 1.5), Color3.fromRGB(30, 34, 46), 4
		Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)
		avatarImg.Image = (avatarImgId and tostring(avatarImgId) ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(avatarImgId) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(tonumber(senderUserId) or player.UserId) .. "&w=150&h=150")
		avatarImg.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if senderUserId and tostring(senderUserId) ~= tostring(player.UserId) then FN.openUserProfileCard(senderUserId, rawUsername or cleanName, cleanName, avatarImgId)
			else profileWin.Visible = true end
		end)

		local namePrefix = (roleType == "DEV" and '<font color="#ffd166"><b>⚡ ' .. cleanName .. ':</b></font> ') or (roleType == "KING" and '<font color="#ffd700"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "QUEEN" and '<font color="#ff6eb4"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "ADMIN" and '<font color="#ffd166"><b>🛡️ ' .. cleanName .. ':</b></font> ') or ('<font color="' .. (colorHex or "#ffd166") .. '"><b>' .. cleanName .. ':</b></font> ')
		local label = Instance.new("TextLabel", holder)
		label.Position, label.BackgroundTransparency, label.RichText, label.TextWrapped, label.TextXAlignment, label.TextColor3, label.Font, label.TextSize = UDim2.new(0, 25, 0, 2), 1, true, true, Enum.TextXAlignment.Left, Color3.new(1, 1, 1), Enum.Font.GothamBold, 12.5
		label.Text = namePrefix .. '<font color="#ffffff">' .. cleanText .. '</font>'
		local lines = math.max(1, math.ceil((#cleanName + #cleanText + 3) / (IS_MOBILE and 34 or 42)))
		local baseH = math.max(22, lines * 16 + 2)
		label.Size = UDim2.new(1, -28, 0, lines * 16)
		holder.Size = UDim2.new(1, -4, 0, baseH)
	end

	FN.clearAllChatMessages = function() for _, c in ipairs(messages:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end end

	local input = Instance.new("TextBox", UI.pageChat)
	input.Position, input.Size, input.BackgroundColor3, input.TextColor3, input.PlaceholderText, input.ClearTextOnFocus, input.Text, input.Font, input.TextSize, input.ZIndex = UDim2.new(0, 8, 1, -30), UDim2.new(1, -76, 0, 25), Color3.fromRGB(26, 30, 42), Color3.new(1, 1, 1), "اكتب رسالتك أو /ai ...", false, "", Enum.Font.GothamBold, 11, 8
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 8)
	UI.input = input

	local send = Instance.new("TextButton", UI.pageChat)
	send.Position, send.Size, send.BackgroundColor3, send.TextColor3, send.Font, send.TextSize, send.Text, send.ZIndex = UDim2.new(1, -64, 1, -30), UDim2.new(0, 44, 0, 25), Color3.fromRGB(0, 180, 216), Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, "إرسال", 12
	Instance.new("UICorner", send).CornerRadius = UDim.new(0, 8)
	UI.send = send
end
do
	local function makePopupWin(w, h, strokeCol, zIdx)
		local f = Instance.new("Frame", gui)
		f.Size, f.AnchorPoint, f.Position, f.BackgroundColor3, f.Visible, f.ZIndex = UDim2.new(0, w, 0, h), Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), Color3.fromRGB(18, 20, 28), false, zIdx or 26
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
		Instance.new("UIStroke", f).Color = strokeCol
		FN.makeDraggable(f, f)
		return f
	end

	local function addPopupHeader(win, titleTxt, titleCol, zIdx)
		local lbl = Instance.new("TextLabel", win)
		lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment, lbl.ZIndex = UDim2.new(1, -40, 0, 28), UDim2.new(0, 12, 0, 4), 1, titleTxt, titleCol, Enum.Font.GothamBold, 12.5, Enum.TextXAlignment.Left, (zIdx or 26) + 1
		local cls = Instance.new("TextButton", win)
		cls.Size, cls.Position, cls.BackgroundTransparency, cls.Text, cls.TextColor3, cls.Font, cls.TextSize, cls.ZIndex = UDim2.new(0, 24, 0, 24), UDim2.new(1, -28, 0, 6), 1, "✕", Color3.fromRGB(255, 107, 107), Enum.Font.GothamBold, 14, (zIdx or 26) + 1
		cls.MouseButton1Click:Connect(function() FN.playClickSound() win.Visible = false end)
	end

	local msgsWindow = makePopupWin(300, 260, Color3.fromRGB(140, 90, 220), 20)
	UI.msgsWindow = msgsWindow
	addPopupHeader(msgsWindow, "📩 الرسائل الخاصة", Color3.new(1, 1, 1), 20)
	local mwList = Instance.new("ScrollingFrame", msgsWindow)
	mwList.Position, mwList.Size, mwList.BackgroundTransparency, mwList.BorderSizePixel, mwList.ScrollBarThickness, mwList.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -42), 1, 0, 3, 21
	local mwLayout = Instance.new("UIListLayout", mwList)
	mwLayout.Padding = UDim.new(0, 4)
	mwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() mwList.CanvasSize = UDim2.new(0, 0, 0, mwLayout.AbsoluteContentSize.Y + 8) end)

	FN.renderMessagesWindowList = function()
		for _, c in ipairs(mwList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local b = Instance.new("TextButton", mwList)
				b.Size, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = UDim2.new(1, -4, 0, 30), Color3.fromRGB(28, 32, 44), "  🔒 " .. p.DisplayName .. " (@" .. p.Name .. ")", Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, 22
				b.TextXAlignment = Enum.TextXAlignment.Left
				Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
				b.MouseButton1Click:Connect(function()
					FN.playClickSound()
					STATE.dmTargetUser = { userId = tostring(p.UserId), name = p.Name, displayName = p.DisplayName }
					FN.setRoomBadge("PRIVATE_DM", "🔒 " .. p.DisplayName, Color3.fromRGB(255, 209, 102))
					msgsWindow.Visible = false
				end)
			end
		end
	end

	local globalJoinWin = makePopupWin(305, 240, Color3.fromRGB(6, 214, 160), 22)
	UI.globalJoinWin = globalJoinWin
	addPopupHeader(globalJoinWin, "🌍 اللاعبين المتصلين عالمياً", Color3.fromRGB(6, 214, 160), 22)
	local gjList = Instance.new("ScrollingFrame", globalJoinWin)
	gjList.Position, gjList.Size, gjList.BackgroundTransparency, gjList.BorderSizePixel, gjList.ScrollBarThickness, gjList.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -42), 1, 0, 3, 23
	local gjLayout = Instance.new("UIListLayout", gjList)
	gjLayout.Padding = UDim.new(0, 5)
	gjLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() gjList.CanvasSize = UDim2.new(0, 0, 0, gjLayout.AbsoluteContentSize.Y + 8) end)

	FN.renderGlobalJoinList = function()
		for _, c in ipairs(gjList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for uid, uInfo in pairs(STATE.globalUsersCache) do
			if uid ~= tostring(player.UserId) then
				local row = Instance.new("Frame", gjList)
				row.Size, row.BackgroundColor3, row.ZIndex = UDim2.new(1, -4, 0, 30), Color3.fromRGB(28, 32, 44), 24
				Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)
				local lbl = Instance.new("TextLabel", row)
				lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment, lbl.ZIndex = UDim2.new(1, -66, 1, 0), UDim2.new(0, 8, 0, 0), 1, tostring(uInfo.displayName or uInfo.name), Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, Enum.TextXAlignment.Left, 25
				local jb = Instance.new("TextButton", row)
				jb.Size, jb.Position, jb.BackgroundColor3, jb.Text, jb.TextColor3, jb.Font, jb.TextSize, jb.ZIndex = UDim2.new(0, 50, 0, 22), UDim2.new(1, -56, 0.5, -11), Color3.fromRGB(40, 165, 95), "دخول", Color3.new(1, 1, 1), Enum.Font.GothamBold, 10.5, 25
				Instance.new("UICorner", jb).CornerRadius = UDim.new(0, 6)
				jb.MouseButton1Click:Connect(function()
					FN.playClickSound()
					if uInfo.jobId and uInfo.jobId ~= "" and uInfo.jobId ~= game.JobId then
						pcall(function() TeleportService:TeleportToPlaceInstance(tonumber(uInfo.placeId) or game.PlaceId, tostring(uInfo.jobId), player) end)
					else FN.showNiceToast("😊 هذا اللاعب معك بنفس السيرفر!", Color3.fromRGB(100, 210, 255)) end
				end)
			end
		end
	end

	local radarWin = makePopupWin(300, 240, Color3.fromRGB(80, 240, 160), 24)
	UI.radarWin = radarWin
	addPopupHeader(radarWin, "🧭 رادار اللاعبين في الماب", Color3.fromRGB(80, 240, 160), 24)
	local rwList = Instance.new("ScrollingFrame", radarWin)
	rwList.Position, rwList.Size, rwList.BackgroundTransparency, rwList.BorderSizePixel, rwList.ScrollBarThickness, rwList.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -42), 1, 0, 3, 25
	Instance.new("UIListLayout", rwList).Padding = UDim.new(0, 4)
	FN.renderRadarList = function()
		for _, c in ipairs(rwList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local b = Instance.new("TextButton", rwList)
				b.Size, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = UDim2.new(1, -4, 0, 28), Color3.fromRGB(28, 32, 44), "  🚀 انتقال إلى: " .. p.DisplayName, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, 26
				b.TextXAlignment = Enum.TextXAlignment.Left
				Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
				b.MouseButton1Click:Connect(function()
					FN.playClickSound()
					local h1, h2 = player.Character and player.Character:FindFirstChild("HumanoidRootPart"), p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if h1 and h2 then h1.CFrame = h2.CFrame * CFrame.new(0, 0, 3) end
				end)
			end
		end
	end

	local camWin = makePopupWin(260, 145, Color3.fromRGB(255, 105, 140), 24)
	UI.camWin = camWin
	addPopupHeader(camWin, "📸 فلاتر التصوير", Color3.fromRGB(255, 130, 160), 24)
	local cineColor = Instance.new("ColorCorrectionEffect", Lighting)
	cineColor.Enabled = false
	for idx, flt in ipairs({ { t = "🌅 فلتر غروب ذهبي", c = Color3.fromRGB(255, 220, 180), on = true }, { t = "🌌 فلتر نيون ليلي", c = Color3.fromRGB(210, 190, 255), on = true }, { t = "🔄 إضاءة طبيعية", c = Color3.new(1, 1, 1), on = false } }) do
		local b = Instance.new("TextButton", camWin)
		b.Size, b.Position, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 34 + (idx - 1) * 34), Color3.fromRGB(35, 40, 56), flt.t, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, 25
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function() FN.playClickSound() cineColor.Enabled = flt.on cineColor.TintColor = flt.c end)
	end

	local aboutWin = makePopupWin(300, 245, Color3.fromRGB(255, 215, 0), 26)
	UI.aboutWin = aboutWin
	addPopupHeader(aboutWin, "👑 عنا • 2pac chat V2", Color3.fromRGB(255, 215, 0), 26)
	local abTxt = Instance.new("TextLabel", aboutWin)
	abTxt.Size, abTxt.Position, abTxt.BackgroundTransparency, abTxt.TextColor3, abTxt.Font, abTxt.TextSize, abTxt.TextWrapped, abTxt.ZIndex = UDim2.new(1, -24, 1, -44), UDim2.new(0, 12, 0, 36), 1, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11.5, true, 27
	abTxt.Text = "المالك: @malk_55117\nالمطورين: @IV_SEE • @Fatima_093377\nالملك: @hussen_1435hh • الملكة: @Haya123ooh\n\nتيك توك:\nsandiha.1021 | ll_kurdi_ll\n\nالحقوق © 2pac chat V2"

	local cmdsWin = makePopupWin(320, 270, Color3.fromRGB(255, 110, 180), 26)
	UI.cmdsWin = cmdsWin
	addPopupHeader(cmdsWin, "📓 دفتر الأوامر السريع", Color3.fromRGB(255, 209, 102), 26)
	local cwList = Instance.new("ScrollingFrame", cmdsWin)
	cwList.Position, cwList.Size, cwList.BackgroundTransparency, cwList.BorderSizePixel, cwList.ScrollBarThickness, cwList.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -42), 1, 0, 3, 27
	local cwLayout = Instance.new("UIListLayout", cwList)
	cwLayout.Padding = UDim.new(0, 4)
	cwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() cwList.CanvasSize = UDim2.new(0, 0, 0, cwLayout.AbsoluteContentSize.Y + 8) end)

	for _, cm in ipairs({
		{ c = "/ai سؤالك", d = "🤖 سؤال الذكاء الاصطناعي" }, { c = "/partner اسم", d = "💞 طلب شراكة" },
		{ c = "/dice | /rps | /quiz", d = "🎲 ألعاب ومسابقات" }, { c = "/pin نص | /unpin", d = "📌 تثبيت رسالة (إدارة)" },
		{ c = "/2pac نص | /global نص", d = "📢 إعلان ملكي (إدارة)" }, { c = "/kick اسم | /ban اسم", d = "🔨 طرد وحظر (مطور)" },
		{ c = "/bring اسم | /tp اسم", d = "🧲 سحب وانتقال (إدارة)" }, { c = "/freeze اسم | /kill اسم", d = "🧊 تجميد وقتل (إدارة)" },
		{ c = "/jail اسم | /nuke اسم", d = "⛓️ سجن وتفجير (مطور)" }, { c = "/givedev اسم | /giveadmin اسم", d = "⚡ منح رتب (مطور)" }
	}) do
		local b = Instance.new("TextButton", cwList)
		b.Size, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.TextXAlignment, b.ZIndex = UDim2.new(1, -4, 0, 28), Color3.fromRGB(28, 32, 44), "  " .. cm.c .. " — " .. cm.d, Color3.fromRGB(255, 209, 102), Enum.Font.GothamBold, 10.5, Enum.TextXAlignment.Left, 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function() FN.playClickSound() UI.input.Text = cm.c:match("^(%S+)") .. " " cmdsWin.Visible = false UI.input:CaptureFocus() end)
	end

	local aurasWin = makePopupWin(320, 270, Color3.fromRGB(160, 100, 255), 26)
	UI.aurasWin = aurasWin
	addPopupHeader(aurasWin, "✨ الهالات المتحركة", Color3.new(1, 1, 1), 26)
	local awList = Instance.new("ScrollingFrame", aurasWin)
	awList.Position, awList.Size, awList.BackgroundTransparency, awList.BorderSizePixel, awList.ScrollBarThickness, awList.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -42), 1, 0, 3, 27
	local awLayout = Instance.new("UIListLayout", awList)
	awLayout.Padding = UDim.new(0, 4)
	awLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() awList.CanvasSize = UDim2.new(0, 0, 0, awLayout.AbsoluteContentSize.Y + 8) end)

	local AURAS = {
		{ id = "HEART", n = "💗 قلب نبض", c = Color3.fromRGB(255, 75, 165) }, { id = "CROWN", n = "👑 تاج الذهب", c = Color3.fromRGB(255, 215, 0) },
		{ id = "FIRE", n = "🔥 نار جهنم", c = Color3.fromRGB(255, 105, 25) }, { id = "BLUE_FIRE", n = "🔵 نار زرقاء", c = Color3.fromRGB(35, 165, 255) },
		{ id = "LIGHTNING", n = "⚡ برق ساطع", c = Color3.fromRGB(70, 220, 255) }, { id = "GALAXY", n = "🌌 مجرة كونية", c = Color3.fromRGB(165, 85, 255) },
		{ id = "ANGEL", n = "🕊️ هالة الملاك", c = Color3.fromRGB(235, 248, 255) }, { id = "DEMON", n = "😈 هالة الشيطان", c = Color3.fromRGB(225, 20, 45) },
		{ id = "RAINBOW", n = "🌈 قوس قزح", c = Color3.fromRGB(255, 90, 255) }, { id = "EMERALD", n = "💚 زمرد سام", c = Color3.fromRGB(10, 220, 155) },
		{ id = "ICE", n = "❄️ عاصفة جليد", c = Color3.fromRGB(130, 230, 255) }, { id = "CYBER", n = "🤖 سايبربانك", c = Color3.fromRGB(0, 255, 230) }
	}

	FN.applyPlayerAuraVisual = function(plr, auraId)
		if not plr or not plr.Character then return end
		local char = plr.Character
		for _, old in ipairs(char:GetChildren()) do if old.Name == "2PAC_AURA" then old:Destroy() end end
		if not auraId or auraId == "NONE" then return end
		local col = Color3.fromRGB(255, 209, 102)
		for _, a in ipairs(AURAS) do if a.id == auraId then col = a.c break end end
		local hl = Instance.new("Highlight", char)
		hl.Name, hl.FillColor, hl.OutlineColor, hl.FillTransparency = "2PAC_AURA", col, Color3.new(1, 1, 1), 0.6
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local pe = Instance.new("ParticleEmitter", hrp)
			pe.Name, pe.Color, pe.Rate, pe.Lifetime, pe.Speed = "2PAC_AURA", ColorSequence.new(col), 24, NumberRange.new(1, 1.6), NumberRange.new(3, 5)
		end
	end

	for _, au in ipairs(AURAS) do
		local b = Instance.new("TextButton", awList)
		b.Size, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.TextXAlignment, b.ZIndex = UDim2.new(1, -4, 0, 28), Color3.fromRGB(28, 32, 44), "  " .. au.n, au.c, Enum.Font.GothamBold, 11.5, Enum.TextXAlignment.Left, 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.currentMyAura = (STATE.currentMyAura == au.id) and "NONE" or au.id
			if STATE.currentMyAura ~= "NONE" then STATE.dailyAuraUsed = true if FN.refreshQuestsUI then FN.refreshQuestsUI() end end
			FN.applyPlayerAuraVisual(player, STATE.currentMyAura)
			FN.showNiceToast(STATE.currentMyAura == "NONE" and "✨ تم إطفاء الهالة" or ("✨ تم تشغيل: " .. au.n), au.c)
		end)
	end

	local msqWin = makePopupWin(310, 250, Color3.fromRGB(0, 210, 180), 26)
	UI.msqWin = msqWin
	addPopupHeader(msqWin, "🎵 مشغل الأغاني العالمي", Color3.fromRGB(0, 210, 180), 26)
	local mySound = Instance.new("Sound", SoundService)
	mySound.Looped, mySound.Volume = true, 1.5
	local msqList = Instance.new("ScrollingFrame", msqWin)
	msqList.Position, msqList.Size, msqList.BackgroundTransparency, msqList.BorderSizePixel, msqList.ScrollBarThickness, msqList.ZIndex = UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 1, -42), 1, 0, 3, 27
	Instance.new("UIListLayout", msqList).Padding = UDim.new(0, 4)
	for _, tr in ipairs({ { n = "⏹️ إيقاف الأغنية", id = "" }, { n = "🎵 Indila - Love Story", id = "1837879082" }, { n = "🎵 Phonk Drift Bass", id = "9045766377" }, { n = "🎵 Chill Lo-Fi Beats", id = "1841647093" }, { n = "🎵 Arabian Oud Vibes", id = "1838667168" } }) do
		local b = Instance.new("TextButton", msqList)
		b.Size, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.TextXAlignment, b.ZIndex = UDim2.new(1, -4, 0, 30), Color3.fromRGB(28, 32, 44), "  " .. tr.n, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11, Enum.TextXAlignment.Left, 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			mySound:Stop()
			STATE.activeMySongId = tr.id
			if tr.id ~= "" then mySound.SoundId = "rbxassetid://" .. tr.id mySound:Play() FN.showNiceToast(tr.n, Color3.fromRGB(0, 210, 180)) end
		end)
	end

	local danceWin = makePopupWin(290, 220, Color3.fromRGB(255, 165, 60), 26)
	UI.danceWin = danceWin
	addPopupHeader(danceWin, "💃 الرقصات والحركات", Color3.fromRGB(255, 185, 80), 26)
	for idx, dn in ipairs({ { n = "💃 رقصة الحماس", id = "507771019" }, { n = "🕺 رقصة الديسكو", id = "507776043" }, { n = "🔥 رقصة الاحتفال", id = "507777268" }, { n = "👋 تحية ملكية", id = "507770239" } }) do
		local b = Instance.new("TextButton", danceWin)
		b.Size, b.Position, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = UDim2.new(1, -24, 0, 32), UDim2.new(0, 12, 0, 36 + (idx - 1) * 38), Color3.fromRGB(28, 32, 44), "  " .. dn.n, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11.5, Enum.TextXAlignment.Left, 27
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then local a = Instance.new("Animation") a.AnimationId = "rbxassetid://" .. dn.id pcall(function() hum:LoadAnimation(a):Play() end) end
		end)
	end

	local soundboardWin = makePopupWin(290, 210, Color3.fromRGB(100, 210, 255), 26)
	UI.soundboardWin = soundboardWin
	addPopupHeader(soundboardWin, "🔊 لوحة الصوتيات", Color3.fromRGB(100, 210, 255), 26)
	for idx, sn in ipairs({ { n = "👏 تصفيق حار", id = "1837849285" }, { n = "🚨 إنذار خطير", id = "9125402735" }, { n = "🎉 صوت فوز", id = "6026984224" }, { n = "🔔 تنبيه ملكي", id = "6895079853" } }) do
		local b = Instance.new("TextButton", soundboardWin)
		b.Size, b.Position, b.BackgroundColor3, b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = UDim2.new(1, -24, 0, 32), UDim2.new(0, 12, 0, 36 + (idx - 1) * 38), Color3.fromRGB(28, 32, 44), "  " .. sn.n, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11.5, Enum.TextXAlignment.Left, 27
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function() FN.playClickSound() FN.playNotifSound(1, "rbxassetid://" .. sn.id) end)
	end
end
do
	FN.fastGetJson = function(url)
		local ok, raw = pcall(function() return game:HttpGet(url, true) end)
		if ok and raw and raw ~= "" and raw ~= "null" then
			local decOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
			if decOk then return data end
		end
		return nil
	end

	FN.pushToFirebase = function(msgText, targetUserId, colorHex, cmdType, cmdTarget, replyQuote, isGlobal, customSenderName, customDisplay)
		if not STATE.idToken then return end
		local serverChannel = isGlobal and "GLOBAL_STREAM_CHANNEL" or ((game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId)))
		local postUrl = DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken
		task.spawn(function()
			local res = FN.sendRequest(postUrl, "POST", {
				senderId = tostring(player.UserId), senderName = customSenderName or player.Name,
				displayName = customDisplay or player.DisplayName, text = msgText or "",
				targetId = targetUserId and tostring(targetUserId) or "ALL", colorHex = colorHex or "#ffd166",
				avatarId = STATE.customAvatarId, cmdType = cmdType or "MSG", cmdTarget = cmdTarget or "",
				level = STATE.level, clanTag = STATE.clanTag, partnerName = STATE.partnerName, time = os.time()
			})
			if res and res.name then STATE.seenMsgIds[res.name] = true end
		end)
	end

	local function closeAllPopups(ex)
		for _, w in ipairs({ UI.msgsWindow, UI.globalJoinWin, UI.profileWin, UI.cmdsWin, UI.aboutWin, UI.aurasWin, UI.msqWin, UI.danceWin, UI.soundboardWin, UI.aiWin, UI.radarWin, UI.camWin }) do
			if w and w ~= ex then w.Visible = false end
		end
	end

	local function bindCircle(btn, win, extraFn)
		if not btn or not win then return end
		btn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			UI.quickGridFrame.Visible = false
			UI.menuCircleBtn.Text = "⚡"
			closeAllPopups(win)
			win.Visible = not win.Visible
			if win.Visible and extraFn then extraFn() end
		end)
	end

	UI.toggle.MouseButton1Click:Connect(function()
		FN.playClickSound()
		UI.frame.Visible = not UI.frame.Visible
		if UI.frame.Visible then FN.clearUnread2P() end
	end)

	UI.aiDockBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		closeAllPopups(UI.aiWin)
		UI.aiWin.Visible = not UI.aiWin.Visible
	end)

	UI.roomBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if STATE.activeChatMode == "PRIVATE_DM" then
			STATE.dmTargetUser = nil
			FN.setRoomBadge("SERVER_PUBLIC", "🌐 عام", Color3.fromRGB(100, 210, 255))
		else
			closeAllPopups(UI.msgsWindow)
			UI.msgsWindow.Visible = true
			FN.clearUnreadDM()
			FN.renderMessagesWindowList()
		end
	end)

	bindCircle(UI.extMsgsBtn, UI.msgsWindow, function() FN.clearUnreadDM() FN.renderMessagesWindowList() end)
	bindCircle(UI.extGlobalBtn, UI.globalJoinWin, FN.renderGlobalJoinList)
	bindCircle(UI.extAvatarBtn, UI.profileWin)
	bindCircle(UI.extCmdsBtn, UI.cmdsWin)
	bindCircle(UI.extAurasBtn, UI.aurasWin)
	bindCircle(UI.extMusicBtn, UI.msqWin)
	bindCircle(UI.extDanceBtn, UI.danceWin)
	bindCircle(UI.extSoundsBtn, UI.soundboardWin)
	bindCircle(UI.extCamBtn, UI.camWin)
	bindCircle(UI.extRadarBtn, UI.radarWin, FN.renderRadarList)
	bindCircle(UI.extAboutBtn, UI.aboutWin)

	UI.extStyleBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.selectedStyleIndex = (STATE.selectedStyleIndex % #NAME_STYLES) + 1
		local st = NAME_STYLES[STATE.selectedStyleIndex] or NAME_STYLES[1]
		UI.extStyleStroke.Color = st.color
		FN.saveLocalSettings()
		FN.showNiceToast("🎨 لون اسمك: " .. st.name, st.color)
	end)

	local uiHidden = false
	UI.hideAllBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		uiHidden = not uiHidden
		UI.toggle.Visible, UI.aiDockBtn.Visible, UI.menuCircleBtn.Visible, UI.dynamicIsland.Visible, UI.frame.Visible = not uiHidden, not uiHidden, not uiHidden, not uiHidden, not uiHidden
		UI.quickGridFrame.Visible = false
		UI.smartDock.Size = uiHidden and UDim2.new(0, 34, 0, IS_MOBILE and 30 or 36) or UDim2.new(0, IS_MOBILE and 126 or 148, 0, IS_MOBILE and 30 or 36)
		if uiHidden then closeAllPopups(nil) end
		UI.hideAllBtn.Text = uiHidden and "🙈" or "👁️"
	end)

	local function sendMessage()
		STATE.lastTouchTick = tick()
		local msg = tostring(UI.input.Text or "")
		if msg:gsub("%s", "") == "" then return end
		UI.input.Text = ""
		if not STATE.idToken then FN.showNiceToast("⏳ جاري الاتصال بالسيرفر...", Color3.fromRGB(255, 209, 102)) return end

		local myRole = getRole(player.Name)
		local isStaff = isStaffRole(myRole)
		local isDev = (myRole == "DEV")
		local lowerMsg = string.lower(msg)

		if string.sub(lowerMsg, 1, 4) == "/ai " then
			local q = string.sub(msg, 5)
			FN.addMessageToUI("🧠 سؤال لـ AI", q, "#64d2ff", myRole, player.UserId, STATE.customAvatarId)
			FN.ask2pacAI(q, function(aiReply)
				FN.addMessageToUI("🤖 2pac AI", aiReply, "#00e6c8", "DEV")
				FN.pushToFirebase(aiReply, nil, "#00e6c8", "MSG", "", "", false, "2pac AI", "🤖 2pac AI")
			end)
			return
		elseif string.sub(lowerMsg, 1, 9) == "/partner " then
			local t = string.sub(msg, 10):gsub("%s", "")
			FN.showNiceToast("💞 تم إرسال طلب شراكة إلى: " .. t, Color3.fromRGB(255, 110, 180))
			FN.pushToFirebase(player.DisplayName, nil, "#ff6eb4", "PARTNER_REQ", t, "", false)
			return
		elseif lowerMsg == "/dice" then
			STATE.dailyGamePlayed = true if FN.refreshQuestsUI then FN.refreshQuestsUI() end
			local txt = "🎲 رمى " .. player.DisplayName .. " النرد وحصل على: (" .. tostring(math.random(1, 6)) .. ")!"
			FN.addMessageToUI("🎮 ألعاب 2pac", txt, "#06d6a0", "DEV")
			FN.pushToFirebase(txt, nil, "#06d6a0", "MSG", "", "", false, "2pac chat", "🎮 ألعاب 2pac")
			return
		elseif isStaff and string.sub(msg, 1, 1) == "/" then
			if string.sub(lowerMsg, 1, 6) == "/2pac " then
				local a = string.sub(msg, 7)
				FN.showCenterAnnouncement(player.DisplayName, myRole, a)
				FN.pushToFirebase(a, nil, "#ffffff", "ANNOUNCE", "", "", false)
			elseif lowerMsg == "/clear" then FN.clearAllChatMessages() FN.pushToFirebase("", nil, "#ffd166", "CLEAR", "", "", false)
			elseif isDev and string.sub(lowerMsg, 1, 6) == "/kick " then
				local t, r = string.match(string.sub(msg, 7), "^(%S+)%s*(.*)$")
				if t then FN.pushToFirebase(r ~= "" and r or "تم طردك", nil, "#ff6b6b", "KICK", t, "", false) end
			elseif isDev and string.sub(lowerMsg, 1, 5) == "/ban " then
				local t, r = string.match(string.sub(msg, 6), "^(%S+)%s*(.*)$")
				if t and not isOwner(t) then
					task.spawn(function() FN.sendRequest(DB_URL .. "/banned/" .. string.lower(t) .. ".json?auth=" .. STATE.idToken, "PUT", { reason = r ~= "" and r or "محظور" }) end)
					FN.pushToFirebase("محظور", nil, "#ff4d6d", "KICK", t, "", true)
				end
			end
			return
		end

		STATE.dailyMsgsSent = STATE.dailyMsgsSent + 1
		if FN.refreshQuestsUI then FN.refreshQuestsUI() end
		STATE.xp, STATE.coins = STATE.xp + 20, STATE.coins + 5
		if STATE.xp >= STATE.level * 100 then STATE.xp = 0 STATE.level = STATE.level + 1 STATE.coins = STATE.coins + 25 end
		FN.updateTopStatsLabel()
		FN.saveLocalSettings()

		local st = NAME_STYLES[STATE.selectedStyleIndex] or NAME_STYLES[1]
		local dName = formatRoleName(player.DisplayName, myRole, player.Name, STATE.level, STATE.clanTag, STATE.partnerName)
		if STATE.activeChatMode == "PRIVATE_DM" and STATE.dmTargetUser then
			FN.addMessageToUI("🔒 إلى " .. STATE.dmTargetUser.displayName, msg, "#ffd166", myRole, player.UserId, STATE.customAvatarId)
			FN.pushToFirebase(msg, STATE.dmTargetUser.userId, st.hex, "MSG", "", "", true)
		else
			FN.addMessageToUI(dName, msg, st.hex, myRole, player.UserId, STATE.customAvatarId, "", player.Name)
			FN.pushToFirebase(msg, nil, st.hex, "MSG", "", "", false)
		end
	end

	UI.send.MouseButton1Click:Connect(sendMessage)
	UI.input.FocusLost:Connect(function(e) if e then sendMessage() end end)
end

task.spawn(function()
	task.wait(0.4)
	if not FN.authFirebase() then UI.title.Text = "● فشل الاتصال" return end
	if not isOwner(player.Name) then
		local banCheck = FN.fastGetJson(DB_URL .. "/banned/" .. string.lower(player.Name) .. ".json?auth=" .. STATE.idToken)
		if type(banCheck) == "table" and banCheck.reason then player:Kick(tostring(banCheck.reason)) return end
	end

	FN.addMessageToUI("2pac chat", "تم الاتصال بنجاح في V2! 👑", "#64d2ff")
	FN.triggerDynamicIsland("👑 أهلاً بك في 2pac chat V2 • Lv." .. tostring(STATE.level), Color3.fromRGB(255, 209, 102), 4)
	if FN.renderClanPage then FN.renderClanPage() end
	local serverChannel = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))

	task.spawn(function()
		while UI.gui and UI.gui.Parent do
			pcall(function()
				local uPayload = { name = player.Name, displayName = player.DisplayName, bio = STATE.userBioText, avatarId = STATE.customAvatarId, level = STATE.level, likes = STATE.likesCount, clanTag = STATE.clanTag, partnerName = STATE.partnerName, jobId = game.JobId, placeId = game.PlaceId, lastSeen = os.time() }
				FN.sendRequest(DB_URL .. "/servers/" .. serverChannel .. "/users/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", uPayload)
				FN.sendRequest(DB_URL .. "/global_users/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", uPayload)
			end)
			task.wait(12)
		end
	end)

	local function processMsgs(msgsData, isGlobalStream)
		if type(msgsData) ~= "table" then return end
		local sorted = {}
		for id, m in pairs(msgsData) do
			if not STATE.seenMsgIds[id] and type(m) == "table" then
				STATE.seenMsgIds[id] = true
				if (m.time or 0) >= STATE.sessionStartTime then table.insert(sorted, m) end
			end
		end
		table.sort(sorted, function(a, b) return (a.time or 0) < (b.time or 0) end)
		for _, m in ipairs(sorted) do
			if tostring(m.senderId) ~= tostring(player.UserId) then
				local sRole = getRole(m.senderName)
				local sName = formatRoleName(m.displayName or m.senderName, sRole, m.senderName, m.level, m.clanTag, m.partnerName)
				local cType = m.cmdType or "MSG"
				if cType == "PROFILE_LIKE" and tostring(m.cmdTarget) == tostring(player.UserId) then
					STATE.likesCount = STATE.likesCount + 1
					FN.saveLocalSettings()
					if UI.roleInfoLbl then UI.roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name) .. " | Lv." .. tostring(STATE.level) .. " | 🪙" .. tostring(STATE.coins) .. "\n❤️ الإعجابات: " .. tostring(STATE.likesCount) .. " | 🛡️ الكلان: " .. (STATE.clanTag ~= "" and STATE.clanTag or "بدون") end
					FN.triggerDynamicIsland("❤️ أعجب " .. tostring(m.text or "لاعب") .. " ببروفايلك!", Color3.fromRGB(255, 100, 150), 4)
				elseif cType == "ANNOUNCE" and isStaffRole(sRole) then FN.showCenterAnnouncement(sName, sRole, m.text)
				elseif cType == "CLEAR" and isStaffRole(sRole) then FN.clearAllChatMessages()
				elseif cType == "KICK" and sRole == "DEV" and string.find(string.lower(player.Name), string.lower(tostring(m.cmdTarget or "")), 1, true) then player:Kick(tostring(m.text or "تم طردك"))
				elseif isGlobalStream and tostring(m.targetId) == tostring(player.UserId) then
					FN.playNotifSound(1.25)
					if not UI.msgsWindow.Visible then FN.addUnreadDM() end
					if not UI.frame.Visible then FN.addUnread2P() end
					FN.addMessageToUI("🔒 خاص من " .. sName, m.text, "#ffd166", sRole, m.senderId, m.avatarId, "", m.senderName)
				elseif m.targetId == "ALL" and cType == "MSG" then
					if not UI.frame.Visible then FN.addUnread2P() end
					FN.addMessageToUI(sName, m.text, m.colorHex or "#ffd166", sRole, m.senderId, m.avatarId, "", m.senderName)
				end
			end
		end
	end

	while UI.gui and UI.gui.Parent do
		task.wait(2.5)
		local now = os.time()
		local usersData = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/users.json?auth=" .. STATE.idToken)
		if type(usersData) == "table" then
			local cnt = 0
			for _, u in pairs(usersData) do if type(u) == "table" and u.lastSeen and (now - u.lastSeen) < 30 then cnt = cnt + 1 end end
			STATE.onlineCount = cnt
			FN.updateTopStatsLabel()
		end
		local glbUsers = FN.fastGetJson(DB_URL .. "/global_users.json?auth=" .. STATE.idToken)
		if type(glbUsers) == "table" then
			local fg = {}
			for uid, u in pairs(glbUsers) do
				if type(u) == "table" and u.lastSeen and (now - u.lastSeen) < 35 then
					fg[uid] = u
					STATE.allUsersProfiles[uid] = { bio = u.bio, avatarId = u.avatarId, level = u.level, likes = u.likes, clanTag = u.clanTag }
				end
			end
			STATE.globalUsersCache = fg
		end
		processMsgs(FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken), false)
		processMsgs(FN.fastGetJson(DB_URL .. "/servers/GLOBAL_STREAM_CHANNEL/messages.json?auth=" .. STATE.idToken), true)
	end
end)
