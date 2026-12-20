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

local camView = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 400)
local IS_MOBILE = camView.X < 920

local STATE = {
	idToken = nil,
	dmTargetUser = nil,
	rpRemote = nil,
	colorRemote = nil,
	sessionStartTime = os.time() - 5,
	seenMsgIds = {},
	activeUsersCache = {},
	globalUsersCache = {},
	recentDMs = {},
	announcedJoins = {},
	allUsersProfiles = {},
	bubbleTimers = {},
	selectedStyleIndex = 1,
	selectedThemeIndex = 1,
	slowModeSeconds = 1.5,
	lastPublicMsgTick = 0,
	chatLocked = false,
	myChatFrozen = false,
	espEnabled = true,
	replyingToData = nil,
	customAvatarId = "",
	userBioText = "2pac chat V2 user ✨",
	activeChatMode = "SERVER_PUBLIC",
	xp = 0,
	level = 1,
	coins = 50,
	likesCount = 0,
	clanTag = "",
	clanName = "",
	partnerName = "",
	partnerUserId = "",
	unlockedItems = {},
	dailyMsgsSent = 0,
	dailyAuraUsed = false,
	dailyGamePlayed = false,
	dailyBoxClaimed = false,
	currentMyAura = "NONE",
	activeMySongId = "",
	activeMySongName = "",
	activeMyEmote = "",
	pinnedText = "",
	lastTouchTick = tick(),
	unreadTotal2P = 0,
	unreadPrivateDM = 0,
	onlineCount = 1,
	dockPosX = IS_MOBILE and 112 or 165,
	dockPosY = IS_MOBILE and 6 or 8,
	chatPosX = IS_MOBILE and 8 or 12,
	chatPosY = IS_MOBILE and 64 or 74
}

local UI = {}
local FN = {}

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
	local bodyStr = bodyTable and HttpService:JSONEncode(bodyTable) or "{}"
	local ok, res = pcall(function()
		return requestFunc({
			Url = url, Method = method or "GET",
			Headers = { ["Content-Type"] = "application/json" },
			Body = (method == "GET") and nil or bodyStr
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
	if old.Name == "2PAC_CHAT_UI" or string.sub(old.Name, 1, 11) == "2PAC_BUBBLE" or string.sub(old.Name, 1, 11) == "2PAC_LOGESP" then
		old:Destroy()
	end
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
dynamicIsland.Name = "DynamicIsland"
dynamicIsland.Size = UDim2.new(0, IS_MOBILE and 155 or 185, 0, IS_MOBILE and 22 or 26)
dynamicIsland.AnchorPoint = Vector2.new(0.5, 0)
dynamicIsland.Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 34 or 38)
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
diLabel.TextSize = IS_MOBILE and 9.5 or 10.5
diLabel.TextTruncate = Enum.TextTruncate.AtEnd
diLabel.ZIndex = 41

local diPulseId = 0
FN.triggerDynamicIsland = function(textStr, accentCol, durationSec)
	diPulseId = diPulseId + 1
	local curId = diPulseId
	diLabel.Text = textStr
	diStroke.Color = accentCol or Color3.fromRGB(100, 210, 255)
	TweenService:Create(dynamicIsland, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, IS_MOBILE and 245 or 285, 0, IS_MOBILE and 26 or 32)
	}):Play()

	task.delay(durationSec or 4.5, function()
		if diPulseId == curId and dynamicIsland and dynamicIsland.Parent then
			local defaultTxt = (STATE.activeMySongName ~= "" and ("🎵 " .. STATE.activeMySongName)) or ("👑 2pac V2 • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins))
			diLabel.Text = defaultTxt
			diStroke.Color = (STATE.activeMySongName ~= "" and Color3.fromRGB(0, 210, 180)) or Color3.fromRGB(100, 210, 255)
			TweenService:Create(dynamicIsland, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, IS_MOBILE and 155 or 185, 0, IS_MOBILE and 22 or 26)
			}):Play()
		end
	end)
end

FN.showNiceToast = function(msgText, col)
	FN.playNotifSound(0.95)
	FN.triggerDynamicIsland(msgText, col or Color3.fromRGB(255, 209, 102), 3.5)
end

FN.showCenterAnnouncement = function(senderLabel, roleType, msgText)
	FN.playNotifSound(1.35)
	local col = (roleType == "DEV" and Color3.fromRGB(255, 215, 0)) or (roleType == "KING" and Color3.fromRGB(255, 215, 0)) or (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.fromRGB(255, 209, 102)
	FN.triggerDynamicIsland("📢 " .. senderLabel .. ": " .. msgText, col, 7)
end

FN.updateOverheadBubble = function(plr, text, isPrivate)
	if not plr then return end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end

	local bbName = "2PAC_BUBBLE_" .. tostring(plr.UserId)
	local bb = playerGui:FindFirstChild(bbName)
	if not bb then
		bb = Instance.new("BillboardGui", playerGui)
		bb.Name = bbName
		bb.Size = UDim2.new(0, 210, 0, 44)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 2.35, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 120

		local bg = Instance.new("Frame", bb)
		bg.Name = "BubbleFrame"
		bg.Size = UDim2.new(1, 0, 1, 0)
		bg.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
		bg.BackgroundTransparency = 0.08
		bg.BorderSizePixel = 0
		Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 12)

		local stroke = Instance.new("UIStroke", bg)
		stroke.Name = "BubbleStroke"
		stroke.Color = Color3.fromRGB(100, 210, 255)
		stroke.Thickness = 1.5

		local lbl = Instance.new("TextLabel", bg)
		lbl.Name = "MsgLabel"
		lbl.Size = UDim2.new(1, -14, 1, -8)
		lbl.Position = UDim2.new(0, 7, 0, 4)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13.5
		lbl.TextWrapped = true
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	end

	bb.Adornee = head
	local bg = bb:FindFirstChild("BubbleFrame")
	local lbl = bg and bg:FindFirstChild("MsgLabel")
	local stroke = bg and bg:FindFirstChild("BubbleStroke")
	if lbl then
		if text == "" then bb.Enabled = false
		else
			bb.Enabled = true
			lbl.Text = text
			lbl.TextColor3 = isPrivate and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(255, 255, 255)
			if stroke then stroke.Color = lbl.TextColor3 end
			local timerId = (STATE.bubbleTimers[plr.UserId] or 0) + 1
			STATE.bubbleTimers[plr.UserId] = timerId
			task.delay(5.5, function()
				if STATE.bubbleTimers[plr.UserId] == timerId and bb then bb.Enabled = false end
			end)
		end
	end
end

FN.attachActionRadarESP = function(plr, cmdSummary)
	if getRole(player.Name) ~= "DEV" or not plr or plr == player then return end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end

	local espName = "2PAC_LOGESP_" .. tostring(plr.UserId)
	local bb = playerGui:FindFirstChild(espName)
	if not bb then
		bb = Instance.new("BillboardGui", playerGui)
		bb.Name = espName
		bb.Size = UDim2.new(0, 220, 0, 34)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
		bb.AlwaysOnTop = true

		local bg = Instance.new("Frame", bb)
		bg.Size = UDim2.new(1, 0, 1, 0)
		bg.BackgroundColor3 = Color3.fromRGB(45, 15, 25)
		bg.BackgroundTransparency = 0.15
		Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", bg)
		st.Color = Color3.fromRGB(255, 77, 109)
		st.Thickness = 1.5

		local lbl = Instance.new("TextLabel", bg)
		lbl.Name = "Info"
		lbl.Size = UDim2.new(1, -10, 1, 0)
		lbl.Position = UDim2.new(0, 5, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(255, 209, 102)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11.5
	end
	bb.Adornee = head
	bb.Enabled = STATE.espEnabled
	local lbl = bb:FindFirstChild("Frame") and bb.Frame:FindFirstChild("Info")
	if lbl then lbl.Text = "⚠️ نفذ: " .. cmdSummary end
end

local function setStealthTag()
	if game.PlaceId ~= 4924922222 then return end
	task.spawn(function()
		if STATE.rpRemote then
			pcall(function() STATE.rpRemote:FireServer("RolePlayName", "2pac chat") end)
			task.wait(0.2)
			pcall(function() STATE.rpRemote:FireServer("RolePlayBio", "Welcome " .. player.Name) end)
		end
		if STATE.colorRemote then
			pcall(function() STATE.colorRemote:FireServer("RolePlayNameColor", Color3.fromRGB(255, 255, 255)) end)
			task.wait(0.1)
			pcall(function() STATE.colorRemote:FireServer("RolePlayBioColor", Color3.fromRGB(0, 0, 0)) end)
		end
	end)
end
setStealthTag()
player.CharacterAdded:Connect(function() task.wait(1.2) setStealthTag() end)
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
					if saveKeyPrefix == "DOCK" then
						STATE.dockPosX = targetFrame.Position.X.Offset
						STATE.dockPosY = targetFrame.Position.Y.Offset
						FN.saveLocalSettings()
					elseif saveKeyPrefix == "CHAT" then
						STATE.chatPosX = targetFrame.Position.X.Offset
						STATE.chatPosY = targetFrame.Position.Y.Offset
						FN.saveLocalSettings()
					end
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

-- كبسولة مصغّرة للموبايل تجلس في المساحة الفارغة بدون تغطية MSQ / CMR / DM في بروكهافن
local dockW = IS_MOBILE and 126 or 148
local dockH = IS_MOBILE and 30 or 36
local btnS = IS_MOBILE and 24 or 30

local smartDock = Instance.new("Frame", gui)
smartDock.Name = "SmartFloatingDock"
smartDock.Size = UDim2.new(0, dockW, 0, dockH)
smartDock.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY)
smartDock.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
smartDock.BackgroundTransparency = 0.08
smartDock.ZIndex = 16
Instance.new("UICorner", smartDock).CornerRadius = UDim.new(1, 0)
local dockStroke = Instance.new("UIStroke", smartDock)
dockStroke.Color = Color3.fromRGB(100, 210, 255)
dockStroke.Thickness = 1.5
FN.makeDraggable(smartDock, smartDock, "DOCK")
UI.smartDock = smartDock

local hideAllBtn = Instance.new("TextButton", smartDock)
hideAllBtn.Size = UDim2.new(0, btnS - 2, 0, btnS - 2)
hideAllBtn.Position = UDim2.new(0, 5, 0.5, -(btnS - 2) / 2)
hideAllBtn.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
hideAllBtn.Text = "👁️"
hideAllBtn.TextSize = IS_MOBILE and 10.5 or 12
hideAllBtn.ZIndex = 17
Instance.new("UICorner", hideAllBtn).CornerRadius = UDim.new(1, 0)
UI.hideAllBtn = hideAllBtn

local toggle = Instance.new("TextButton", smartDock)
toggle.Size = UDim2.new(0, btnS, 0, btnS)
toggle.Position = UDim2.new(0, IS_MOBILE and 32 or 36, 0.5, -btnS / 2)
toggle.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
toggle.Text = "2P"
toggle.TextColor3 = Color3.fromRGB(100, 210, 255)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = IS_MOBILE and 11 or 12.5
toggle.AutoButtonColor = false
toggle.ZIndex = 17
Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)
local toggleStroke = Instance.new("UIStroke", toggle)
toggleStroke.Color = Color3.fromRGB(100, 210, 255)
toggleStroke.Thickness = 1.4
UI.toggle = toggle

local badge2P = Instance.new("Frame", toggle)
badge2P.Size = UDim2.new(0, 14, 0, 14)
badge2P.Position = UDim2.new(1, -9, 0, -3)
badge2P.BackgroundColor3 = Color3.fromRGB(255, 50, 75)
badge2P.Visible = false
badge2P.ZIndex = 20
Instance.new("UICorner", badge2P).CornerRadius = UDim.new(1, 0)
local b2pStroke = Instance.new("UIStroke", badge2P)
b2pStroke.Color = Color3.fromRGB(15, 17, 25)
b2pStroke.Thickness = 1.3

local badge2PLbl = Instance.new("TextLabel", badge2P)
badge2PLbl.Size = UDim2.new(1, 0, 1, 0)
badge2PLbl.BackgroundTransparency = 1
badge2PLbl.Text = "0"
badge2PLbl.TextColor3 = Color3.new(1, 1, 1)
badge2PLbl.Font = Enum.Font.GothamBold
badge2PLbl.TextSize = 8.5
badge2PLbl.ZIndex = 21

local aiDockBtn = Instance.new("TextButton", smartDock)
aiDockBtn.Size = UDim2.new(0, btnS, 0, btnS)
aiDockBtn.Position = UDim2.new(0, IS_MOBILE and 62 or 72, 0.5, -btnS / 2)
aiDockBtn.BackgroundColor3 = Color3.fromRGB(22, 32, 46)
aiDockBtn.Text = "🤖"
aiDockBtn.TextSize = IS_MOBILE and 12 or 14
aiDockBtn.ZIndex = 17
Instance.new("UICorner", aiDockBtn).CornerRadius = UDim.new(1, 0)
local aiStroke = Instance.new("UIStroke", aiDockBtn)
aiStroke.Color = Color3.fromRGB(0, 230, 200)
aiStroke.Thickness = 1.4
UI.aiDockBtn = aiDockBtn

local menuCircleBtn = Instance.new("TextButton", smartDock)
menuCircleBtn.Size = UDim2.new(0, btnS + 2, 0, btnS + 2)
menuCircleBtn.Position = UDim2.new(0, IS_MOBILE and 92 or 108, 0.5, -(btnS + 2) / 2)
menuCircleBtn.BackgroundColor3 = Color3.fromRGB(32, 28, 18)
menuCircleBtn.Text = "⚡"
menuCircleBtn.TextColor3 = Color3.fromRGB(255, 209, 102)
menuCircleBtn.Font = Enum.Font.GothamBold
menuCircleBtn.TextSize = IS_MOBILE and 13 or 15
menuCircleBtn.ZIndex = 17
Instance.new("UICorner", menuCircleBtn).CornerRadius = UDim.new(1, 0)
local mcStroke = Instance.new("UIStroke", menuCircleBtn)
mcStroke.Color = Color3.fromRGB(255, 209, 102)
mcStroke.Thickness = 1.5
UI.menuCircleBtn = menuCircleBtn

-- القائمة الشبكية السريعة (تظهر كاملة بدون قص على الموبايل والآيباد)
local quickGridFrame = Instance.new("Frame", gui)
quickGridFrame.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY + dockH + 6)
quickGridFrame.Size = UDim2.new(0, 214, 0, 164)
quickGridFrame.Visible = false
quickGridFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
quickGridFrame.BackgroundTransparency = 0.05
quickGridFrame.ZIndex = 35
Instance.new("UICorner", quickGridFrame).CornerRadius = UDim.new(0, 14)
local qgStroke = Instance.new("UIStroke", quickGridFrame)
qgStroke.Color = Color3.fromRGB(255, 209, 102)
qgStroke.Thickness = 1.5
UI.quickGridFrame = quickGridFrame

local qgPad = Instance.new("UIPadding", quickGridFrame)
qgPad.PaddingTop = UDim.new(0, 8)
qgPad.PaddingBottom = UDim.new(0, 8)
qgPad.PaddingLeft = UDim.new(0, 8)
qgPad.PaddingRight = UDim.new(0, 8)

local qgLayout = Instance.new("UIGridLayout", quickGridFrame)
qgLayout.CellSize = UDim2.new(0, 44, 0, 44)
qgLayout.CellPadding = UDim2.new(0, 6, 0, 6)
qgLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local function makeGridCircle(iconTxt, subTxt, col)
	local b = Instance.new("TextButton", quickGridFrame)
	b.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	b.Text = ""
	b.ZIndex = 36
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 11)
	local s = Instance.new("UIStroke", b)
	s.Color = col
	s.Thickness = 1.4

	local ic = Instance.new("TextLabel", b)
	ic.Size = UDim2.new(1, 0, 0, 22)
	ic.Position = UDim2.new(0, 0, 0, 3)
	ic.BackgroundTransparency = 1
	ic.Text = iconTxt
	ic.TextSize = 15
	ic.ZIndex = 37

	local lb = Instance.new("TextLabel", b)
	lb.Size = UDim2.new(1, 0, 0, 13)
	lb.Position = UDim2.new(0, 0, 0, 26)
	lb.BackgroundTransparency = 1
	lb.Text = subTxt
	lb.TextColor3 = col
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 9
	lb.ZIndex = 37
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
badgeDM.Size = UDim2.new(0, 16, 0, 16)
badgeDM.Position = UDim2.new(1, -11, 0, -4)
badgeDM.BackgroundColor3 = Color3.fromRGB(255, 45, 75)
badgeDM.Visible = false
badgeDM.ZIndex = 39
Instance.new("UICorner", badgeDM).CornerRadius = UDim.new(1, 0)
local bdmStroke = Instance.new("UIStroke", badgeDM)
bdmStroke.Color = Color3.fromRGB(16, 18, 26)
bdmStroke.Thickness = 1.4

local badgeDMLbl = Instance.new("TextLabel", badgeDM)
badgeDMLbl.Size = UDim2.new(1, 0, 1, 0)
badgeDMLbl.BackgroundTransparency = 1
badgeDMLbl.Text = "0"
badgeDMLbl.TextColor3 = Color3.new(1, 1, 1)
badgeDMLbl.Font = Enum.Font.GothamBold
badgeDMLbl.TextSize = 9
badgeDMLbl.ZIndex = 40

local dotLightning = Instance.new("Frame", menuCircleBtn)
dotLightning.Size = UDim2.new(0, 9, 0, 9)
dotLightning.Position = UDim2.new(1, -6, 0, -1)
dotLightning.BackgroundColor3 = Color3.fromRGB(255, 45, 75)
dotLightning.Visible = false
dotLightning.ZIndex = 20
Instance.new("UICorner", dotLightning).CornerRadius = UDim.new(1, 0)

FN.addUnread2P = function()
	STATE.unreadTotal2P = (STATE.unreadTotal2P or 0) + 1
	badge2PLbl.Text = STATE.unreadTotal2P > 99 and "99+" or tostring(STATE.unreadTotal2P)
	badge2P.Visible = true
end

FN.clearUnread2P = function()
	STATE.unreadTotal2P = 0
	badge2P.Visible = false
end

FN.addUnreadDM = function()
	STATE.unreadPrivateDM = (STATE.unreadPrivateDM or 0) + 1
	badgeDMLbl.Text = STATE.unreadPrivateDM > 99 and "99+" or tostring(STATE.unreadPrivateDM)
	badgeDM.Visible = true
	dotLightning.Visible = true
end

FN.clearUnreadDM = function()
	STATE.unreadPrivateDM = 0
	badgeDM.Visible = false
	dotLightning.Visible = false
end

local circlesOpen = false
menuCircleBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	circlesOpen = not circlesOpen
	menuCircleBtn.Text = circlesOpen and "✕" or "⚡"
	quickGridFrame.Position = UDim2.new(0, math.clamp(smartDock.Position.X.Offset, 6, camView.X - 224), 0, smartDock.Position.Y.Offset + dockH + 6)
	quickGridFrame.Visible = circlesOpen
end)
local curTheme = THEMES[STATE.selectedThemeIndex] or THEMES[1]
local chatW = IS_MOBILE and 300 or 355
local chatH = IS_MOBILE and 225 or 275

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.new(0, chatW, 0, chatH)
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

local title = Instance.new("TextLabel", header)
title.Size = UDim2.new(0, 190, 0, 16)
title.Position = UDim2.new(0, 10, 0, 2)
title.BackgroundTransparency = 1
title.Text = "● 2pac (1) • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins)
title.TextColor3 = Color3.fromRGB(255, 209, 102)
title.Font = Enum.Font.GothamBold
title.TextSize = 11
title.TextXAlignment = Enum.TextXAlignment.Left
UI.title = title

FN.updateTopStatsLabel = function()
	title.Text = "● 2pac (" .. tostring(math.max(1, STATE.onlineCount or 1)) .. ") • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins)
end

local creditLbl = Instance.new("TextLabel", header)
creditLbl.Size = UDim2.new(0, 175, 0, 11)
creditLbl.Position = UDim2.new(0, 12, 0, 18)
creditLbl.BackgroundTransparency = 1
creditLbl.Text = "2pac chat V2 • by malk_55117"
creditLbl.TextColor3 = Color3.fromRGB(165, 175, 195)
creditLbl.Font = Enum.Font.GothamBold
creditLbl.TextSize = 9
creditLbl.TextXAlignment = Enum.TextXAlignment.Left

local roomBtn = Instance.new("TextButton", header)
roomBtn.Size = UDim2.new(0, 82, 0, 20)
roomBtn.Position = UDim2.new(1, -90, 0.5, -10)
roomBtn.BackgroundColor3 = Color3.fromRGB(35, 42, 56)
roomBtn.Text = "🌐 عام"
roomBtn.TextColor3 = Color3.fromRGB(100, 210, 255)
roomBtn.Font = Enum.Font.GothamBold
roomBtn.TextSize = 10.5
Instance.new("UICorner", roomBtn).CornerRadius = UDim.new(0, 6)
local roomStroke = Instance.new("UIStroke", roomBtn)
roomStroke.Color = Color3.fromRGB(100, 210, 255)
roomStroke.Thickness = 1
UI.roomBtn = roomBtn

FN.setRoomBadge = function(mode, labelText, col)
	STATE.activeChatMode = mode
	roomBtn.Text = labelText
	roomBtn.TextColor3 = col
	roomStroke.Color = col
end

FN.makeDraggable(header, frame, "CHAT")

local pageChat = Instance.new("Frame", frame)
pageChat.Size = UDim2.new(1, 0, 1, -60)
pageChat.Position = UDim2.new(0, 0, 0, 32)
pageChat.BackgroundTransparency = 1
UI.pageChat = pageChat

local pageClans = Instance.new("Frame", frame)
pageClans.Size = UDim2.new(1, 0, 1, -60)
pageClans.Position = UDim2.new(0, 0, 0, 32)
pageClans.BackgroundTransparency = 1
pageClans.Visible = false
UI.pageClans = pageClans

local pageShop = Instance.new("Frame", frame)
pageShop.Size = UDim2.new(1, 0, 1, -60)
pageShop.Position = UDim2.new(0, 0, 0, 32)
pageShop.BackgroundTransparency = 1
pageShop.Visible = false
UI.pageShop = pageShop

local pageQuests = Instance.new("Frame", frame)
pageQuests.Size = UDim2.new(1, 0, 1, -60)
pageQuests.Position = UDim2.new(0, 0, 0, 32)
pageQuests.BackgroundTransparency = 1
pageQuests.Visible = false
UI.pageQuests = pageQuests

local bottomNav = Instance.new("Frame", frame)
bottomNav.Size = UDim2.new(1, -18, 0, 22)
bottomNav.Position = UDim2.new(0, 9, 1, -26)
bottomNav.BackgroundColor3 = Color3.fromRGB(20, 23, 34)
bottomNav.ZIndex = 12
Instance.new("UICorner", bottomNav).CornerRadius = UDim.new(0, 7)
local navLayout = Instance.new("UIListLayout", bottomNav)
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.Padding = UDim.new(0, 4)
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.VerticalAlignment = Enum.VerticalAlignment.Center

local function makeNavTab(txt, isAct)
	local b = Instance.new("TextButton", bottomNav)
	b.Size = UDim2.new(0.238, 0, 0, 18)
	b.BackgroundColor3 = isAct and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(30, 34, 48)
	b.Text = txt
	b.TextColor3 = isAct and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(210, 215, 230)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 9.5
	b.ZIndex = 13
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local navChatBtn = makeNavTab("💬 الشات", true)
local navClanBtn = makeNavTab("🛡️ الكلان", false)
local navShopBtn = makeNavTab("🛒 المتجر", false)
local navQuestBtn = makeNavTab("🎁 المهام", false)
UI.navChatBtn = navChatBtn

FN.switchMainPage = function(targetPage, activeBtn)
	FN.playClickSound()
	STATE.lastTouchTick = tick()
	pageChat.Visible = (targetPage == pageChat)
	pageClans.Visible = (targetPage == pageClans)
	pageShop.Visible = (targetPage == pageShop)
	pageQuests.Visible = (targetPage == pageQuests)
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

local miniPlayerBar = Instance.new("Frame", pageChat)
miniPlayerBar.Position = UDim2.new(0, 8, 0, 2)
miniPlayerBar.Size = UDim2.new(1, -16, 0, 20)
miniPlayerBar.BackgroundColor3 = Color3.fromRGB(22, 34, 42)
miniPlayerBar.Visible = false
miniPlayerBar.ZIndex = 9
Instance.new("UICorner", miniPlayerBar).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", miniPlayerBar).Color = Color3.fromRGB(0, 210, 180)
UI.miniPlayerBar = miniPlayerBar

local mpSongLbl = Instance.new("TextLabel", miniPlayerBar)
mpSongLbl.Size = UDim2.new(1, -54, 1, 0)
mpSongLbl.Position = UDim2.new(0, 8, 0, 0)
mpSongLbl.BackgroundTransparency = 1
mpSongLbl.Text = "🎵 لا يوجد مقطع"
mpSongLbl.TextColor3 = Color3.fromRGB(0, 240, 210)
mpSongLbl.Font = Enum.Font.GothamBold
mpSongLbl.TextSize = 9.5
mpSongLbl.TextXAlignment = Enum.TextXAlignment.Left
mpSongLbl.TextTruncate = Enum.TextTruncate.AtEnd
mpSongLbl.ZIndex = 10
UI.mpSongLbl = mpSongLbl

local mpPauseBtn = Instance.new("TextButton", miniPlayerBar)
mpPauseBtn.Size = UDim2.new(0, 19, 0, 16)
mpPauseBtn.Position = UDim2.new(1, -42, 0.5, -8)
mpPauseBtn.BackgroundColor3 = Color3.fromRGB(35, 50, 62)
mpPauseBtn.Text = "⏸️"
mpPauseBtn.TextSize = 9
mpPauseBtn.ZIndex = 10
Instance.new("UICorner", mpPauseBtn).CornerRadius = UDim.new(0, 4)
UI.mpPauseBtn = mpPauseBtn

local mpStopBtn = Instance.new("TextButton", miniPlayerBar)
mpStopBtn.Size = UDim2.new(0, 19, 0, 16)
mpStopBtn.Position = UDim2.new(1, -21, 0.5, -8)
mpStopBtn.BackgroundColor3 = Color3.fromRGB(190, 55, 70)
mpStopBtn.Text = "⏹️"
mpStopBtn.TextSize = 9
mpStopBtn.ZIndex = 10
Instance.new("UICorner", mpStopBtn).CornerRadius = UDim.new(0, 4)
UI.mpStopBtn = mpStopBtn

local pinBar = Instance.new("Frame", pageChat)
pinBar.Position = UDim2.new(0, 8, 0, 2)
pinBar.Size = UDim2.new(1, -16, 0, 19)
pinBar.BackgroundColor3 = Color3.fromRGB(48, 38, 18)
pinBar.Visible = false
pinBar.ZIndex = 9
Instance.new("UICorner", pinBar).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", pinBar).Color = Color3.fromRGB(255, 209, 102)
UI.pinBar = pinBar

local pinLbl = Instance.new("TextLabel", pinBar)
pinLbl.Size = UDim2.new(1, -12, 1, 0)
pinLbl.Position = UDim2.new(0, 6, 0, 0)
pinLbl.BackgroundTransparency = 1
pinLbl.Text = ""
pinLbl.TextColor3 = Color3.fromRGB(255, 225, 130)
pinLbl.Font = Enum.Font.GothamBold
pinLbl.TextSize = 9.5
pinLbl.TextXAlignment = Enum.TextXAlignment.Left
pinLbl.TextTruncate = Enum.TextTruncate.AtEnd
pinLbl.ZIndex = 10
UI.pinLbl = pinLbl

local resizeHandle = Instance.new("TextButton", frame)
resizeHandle.Size = UDim2.new(0, 18, 0, 18)
resizeHandle.Position = UDim2.new(1, -18, 1, -18)
resizeHandle.BackgroundColor3 = Color3.fromRGB(35, 42, 56)
resizeHandle.BackgroundTransparency = 0.3
resizeHandle.Text = "◢"
resizeHandle.TextColor3 = Color3.fromRGB(255, 209, 102)
resizeHandle.Font = Enum.Font.GothamBold
resizeHandle.TextSize = 11
resizeHandle.ZIndex = 14
Instance.new("UICorner", resizeHandle).CornerRadius = UDim.new(0, 5)

local resizing, resStart, startSize = false, nil, nil
resizeHandle.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		resizing = true
		resStart = input.Position
		startSize = frame.Size
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then resizing = false end
		end)
	end
end)
UIS.InputChanged:Connect(function(input)
	if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - resStart
		frame.Size = UDim2.new(0, math.clamp(startSize.X.Offset + delta.X, 265, 620), 0, math.clamp(startSize.Y.Offset + delta.Y, 200, 480))
	end
end)

task.spawn(function()
	while gui and gui.Parent do
		task.wait(1)
		if frame.Visible then
			local baseT = (THEMES[STATE.selectedThemeIndex] or THEMES[1]).trans or 0.14
			local targetT = ((tick() - STATE.lastTouchTick) > 10) and 0.62 or baseT
			TweenService:Create(frame, TweenInfo.new(0.45), { BackgroundTransparency = targetT }):Play()
		end
	end
end)
-- 1. نظام الكلانات الحي (يرفع الكلانات لقاعدة البيانات ليراها وينضم إليها كل اللاعبين)
do
	local myClanLbl = Instance.new("TextLabel", pageClans)
	myClanLbl.Size = UDim2.new(1, -18, 0, 22)
	myClanLbl.Position = UDim2.new(0, 9, 0, 4)
	myClanLbl.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
	myClanLbl.TextColor3 = Color3.fromRGB(100, 210, 255)
	myClanLbl.Font = Enum.Font.GothamBold
	myClanLbl.TextSize = 10.5
	Instance.new("UICorner", myClanLbl).CornerRadius = UDim.new(0, 6)

	local tagBox = Instance.new("TextBox", pageClans)
	tagBox.Size = UDim2.new(0.28, 0, 0, 24)
	tagBox.Position = UDim2.new(0, 9, 0, 30)
	tagBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	tagBox.TextColor3 = Color3.new(1, 1, 1)
	tagBox.PlaceholderText = "شعار (4 أحرف)"
	tagBox.Text = ""
	tagBox.Font = Enum.Font.GothamBold
	tagBox.TextSize = 10
	Instance.new("UICorner", tagBox).CornerRadius = UDim.new(0, 6)

	local nameBox = Instance.new("TextBox", pageClans)
	nameBox.Size = UDim2.new(0.42, 0, 0, 24)
	nameBox.Position = UDim2.new(0.30, 6, 0, 30)
	nameBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	nameBox.TextColor3 = Color3.new(1, 1, 1)
	nameBox.PlaceholderText = "اسم الكلان..."
	nameBox.Text = ""
	nameBox.Font = Enum.Font.Gotham
	nameBox.TextSize = 10
	Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 6)

	local createClanBtn = Instance.new("TextButton", pageClans)
	createClanBtn.Size = UDim2.new(0.24, -8, 0, 24)
	createClanBtn.Position = UDim2.new(0.75, 2, 0, 30)
	createClanBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	createClanBtn.Text = "صنع (100🪙)"
	createClanBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
	createClanBtn.Font = Enum.Font.GothamBold
	createClanBtn.TextSize = 9.5
	Instance.new("UICorner", createClanBtn).CornerRadius = UDim.new(0, 6)

	local clansScroll = Instance.new("ScrollingFrame", pageClans)
	clansScroll.Position = UDim2.new(0, 9, 0, 58)
	clansScroll.Size = UDim2.new(1, -18, 1, -62)
	clansScroll.BackgroundTransparency = 1
	clansScroll.BorderSizePixel = 0
	clansScroll.ScrollBarThickness = 3
	clansScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	local clLayout = Instance.new("UIListLayout", clansScroll)
	clLayout.Padding = UDim.new(0, 4)
	clLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		clansScroll.CanvasSize = UDim2.new(0, 0, 0, clLayout.AbsoluteContentSize.Y + 6)
	end)

	local function addClanRowUI(tagStr, nameStr, ownerStr, membersNum)
		local row = Instance.new("Frame", clansScroll)
		row.Size = UDim2.new(1, -4, 0, 25)
		row.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

		local lbl = Instance.new("TextLabel", row)
		lbl.Size = UDim2.new(1, -64, 1, 0)
		lbl.Position = UDim2.new(0, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = "🛡️ [" .. tagStr .. "] " .. nameStr .. " • 👑" .. tostring(ownerStr or "2pac")
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd

		local jBtn = Instance.new("TextButton", row)
		jBtn.Size = UDim2.new(0, 50, 0, 19)
		jBtn.Position = UDim2.new(1, -54, 0.5, -9.5)
		jBtn.BackgroundColor3 = (STATE.clanTag == tagStr) and Color3.fromRGB(60, 65, 80) or Color3.fromRGB(0, 180, 216)
		jBtn.Text = (STATE.clanTag == tagStr) and "عضو" or "دخول"
		jBtn.TextColor3 = Color3.new(1, 1, 1)
		jBtn.Font = Enum.Font.GothamBold
		jBtn.TextSize = 9.5
		Instance.new("UICorner", jBtn).CornerRadius = UDim.new(0, 5)
		jBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.clanTag = tagStr
			STATE.clanName = nameStr
			FN.saveLocalSettings()
			FN.renderClanPage()
			FN.showNiceToast("🛡️ انضممت إلى كلان [" .. tagStr .. "]!", Color3.fromRGB(6, 214, 160))
		end)
	end

	FN.renderClanPage = function()
		myClanLbl.Text = (STATE.clanTag ~= "") and ("كلانك الحالي: [" .. STATE.clanTag .. "] " .. STATE.clanName) or "أنت غير منضم لأي كلان حالياً"
		for _, c in ipairs(clansScroll:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		local seenTags = {}
		if STATE.clanTag ~= "" then
			seenTags[STATE.clanTag] = true
			addClanRowUI(STATE.clanTag, STATE.clanName, player.DisplayName, 1)
		end
		for _, cl in ipairs({
			{ tag = "IRAQ", name = "أسود الرافدين 🇮🇶", owner = "malk_55117" },
			{ tag = "KING", name = "ملوك 2pac 👑", owner = "hussen_1435hh" },
			{ tag = "KURD", name = "كوردستان ❤️☀️💚", owner = "IV_SEE" }
		}) do
			if not seenTags[cl.tag] then
				seenTags[cl.tag] = true
				addClanRowUI(cl.tag, cl.name, cl.owner, 1)
			end
		end
		if STATE.idToken and FN.fastGetJson then
			task.spawn(function()
				local cloudClans = FN.fastGetJson(DB_URL .. "/clans.json?auth=" .. STATE.idToken)
				if type(cloudClans) == "table" then
					for cTag, cInfo in pairs(cloudClans) do
						if type(cInfo) == "table" and cInfo.name and not seenTags[tostring(cTag)] then
							seenTags[tostring(cTag)] = true
							addClanRowUI(tostring(cTag), tostring(cInfo.name), tostring(cInfo.owner or "لاعب"), 1)
						end
					end
				end
			end)
		end
	end

	createClanBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		local t = string.upper(tostring(tagBox.Text or ""):gsub("%s", ""))
		local n = tostring(nameBox.Text or "")
		if #t < 2 or #t > 4 or n:gsub("%s", "") == "" then
			FN.showNiceToast("⚠️ اكتب شعار من 2-4 أحرف واسم الكلان", Color3.fromRGB(255, 107, 107))
			return
		end
		if STATE.coins < 100 and not isStaffRole(getRole(player.Name)) then
			FN.showNiceToast("⚠️ تحتاج 100 عملة 🪙 لصنع كلان!", Color3.fromRGB(255, 209, 102))
			return
		end
		if not isStaffRole(getRole(player.Name)) then STATE.coins = STATE.coins - 100 end
		STATE.clanTag = t
		STATE.clanName = n
		FN.saveLocalSettings()
		FN.updateTopStatsLabel()
		if STATE.idToken then
			task.spawn(function()
				FN.sendRequest(DB_URL .. "/clans/" .. t .. ".json?auth=" .. STATE.idToken, "PUT", {
					tag = t, name = n, owner = player.DisplayName, ownerId = tostring(player.UserId)
				})
			end)
		end
		FN.renderClanPage()
		FN.showNiceToast("🎉 تم إنشاء ونشر كلان [" .. t .. "] للجميع!", Color3.fromRGB(6, 214, 160))
	end)
	FN.renderClanPage()
end

-- 2. صفحة متجر العملات
do
	local shopScroll = Instance.new("ScrollingFrame", pageShop)
	shopScroll.Position = UDim2.new(0, 9, 0, 4)
	shopScroll.Size = UDim2.new(1, -18, 1, -8)
	shopScroll.BackgroundTransparency = 1
	shopScroll.BorderSizePixel = 0
	shopScroll.ScrollBarThickness = 3
	shopScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	local shLayout = Instance.new("UIListLayout", shopScroll)
	shLayout.Padding = UDim.new(0, 4)
	shLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		shopScroll.CanvasSize = UDim2.new(0, 0, 0, shLayout.AbsoluteContentSize.Y + 8)
	end)

	for _, it in ipairs({
		{ id = "TITLE_LEGEND", name = "👑 لقب: أسطورة الشات", price = 80, kind = "TITLE", val = "أسطورة الشات" },
		{ id = "TITLE_BOSS", name = "🔥 لقب: زعيم السيرفر", price = 120, kind = "TITLE", val = "زعيم السيرفر" },
		{ id = "XP_BOOST", name = "⚡ حزمة +150 نقطة خبرة XP", price = 60, kind = "XP", val = 150 }
	}) do
		local row = Instance.new("Frame", shopScroll)
		row.Size = UDim2.new(1, -4, 0, 28)
		row.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel", row)
		lbl.Size = UDim2.new(1, -76, 1, 0)
		lbl.Position = UDim2.new(0, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = it.name
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left

		local buyBtn = Instance.new("TextButton", row)
		buyBtn.Size = UDim2.new(0, 64, 0, 20)
		buyBtn.Position = UDim2.new(1, -70, 0.5, -10)
		buyBtn.BackgroundColor3 = STATE.unlockedItems[it.id] and Color3.fromRGB(6, 214, 160) or Color3.fromRGB(255, 209, 102)
		buyBtn.Text = STATE.unlockedItems[it.id] and "مُفعّل ✅" or (tostring(it.price) .. " 🪙")
		buyBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
		buyBtn.Font = Enum.Font.GothamBold
		buyBtn.TextSize = 10
		Instance.new("UICorner", buyBtn).CornerRadius = UDim.new(0, 6)

		buyBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if not STATE.unlockedItems[it.id] then
				if STATE.coins < it.price and not isStaffRole(getRole(player.Name)) then
					FN.showNiceToast("⚠️ رصيدك غير كافٍ!", Color3.fromRGB(255, 107, 107))
					return
				end
				if not isStaffRole(getRole(player.Name)) then STATE.coins = STATE.coins - it.price end
				if it.kind ~= "XP" then STATE.unlockedItems[it.id] = true end
			end
			if it.kind == "TITLE" then
				customChatTags[string.lower(player.Name)] = it.val
				FN.showNiceToast("👑 تم تفعيل لقب: " .. it.val, Color3.fromRGB(6, 214, 160))
			elseif it.kind == "XP" then
				STATE.xp = STATE.xp + it.val
				FN.showNiceToast("⚡ حصلت على +150 XP!", Color3.fromRGB(6, 214, 160))
			end
			if it.kind ~= "XP" then
				buyBtn.Text = "مُفعّل ✅"
				buyBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
			end
			FN.saveLocalSettings()
			FN.updateTopStatsLabel()
		end)
	end
end

-- 3. صفحة المهام اليومية
do
	local q1Lbl = Instance.new("TextLabel", pageQuests)
	q1Lbl.Size = UDim2.new(1, -18, 0, 22)
	q1Lbl.Position = UDim2.new(0, 9, 0, 6)
	q1Lbl.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	q1Lbl.TextColor3 = Color3.new(1, 1, 1)
	q1Lbl.Font = Enum.Font.GothamBold
	q1Lbl.TextSize = 10
	Instance.new("UICorner", q1Lbl).CornerRadius = UDim.new(0, 6)

	local q2Lbl = Instance.new("TextLabel", pageQuests)
	q2Lbl.Size = UDim2.new(1, -18, 0, 22)
	q2Lbl.Position = UDim2.new(0, 9, 0, 32)
	q2Lbl.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	q2Lbl.TextColor3 = Color3.new(1, 1, 1)
	q2Lbl.Font = Enum.Font.GothamBold
	q2Lbl.TextSize = 10
	Instance.new("UICorner", q2Lbl).CornerRadius = UDim.new(0, 6)

	local q3Lbl = Instance.new("TextLabel", pageQuests)
	q3Lbl.Size = UDim2.new(1, -18, 0, 22)
	q3Lbl.Position = UDim2.new(0, 9, 0, 58)
	q3Lbl.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	q3Lbl.TextColor3 = Color3.new(1, 1, 1)
	q3Lbl.Font = Enum.Font.GothamBold
	q3Lbl.TextSize = 10
	Instance.new("UICorner", q3Lbl).CornerRadius = UDim.new(0, 6)

	local boxBtn = Instance.new("TextButton", pageQuests)
	boxBtn.Size = UDim2.new(1, -18, 0, 28)
	boxBtn.Position = UDim2.new(0, 9, 0, 86)
	boxBtn.BackgroundColor3 = Color3.fromRGB(255, 209, 102)
	boxBtn.Text = "🎁 افتح صندوق الحظ اليومي (أكمل المهام)"
	boxBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
	boxBtn.Font = Enum.Font.GothamBold
	boxBtn.TextSize = 10.5
	Instance.new("UICorner", boxBtn).CornerRadius = UDim.new(0, 7)

	FN.refreshQuestsUI = function()
		local mCount = math.min(5, STATE.dailyMsgsSent)
		q1Lbl.Text = (mCount >= 5 and "✅ " or "⏳ ") .. "1. أرسل 5 رسائل في الشات (" .. tostring(mCount) .. "/5)"
		q2Lbl.Text = (STATE.dailyAuraUsed and "✅ " or "⏳ ") .. "2. جرب أي هالة متحركة (" .. (STATE.dailyAuraUsed and "1/1" or "0/1") .. ")"
		q3Lbl.Text = (STATE.dailyGamePlayed and "✅ " or "⏳ ") .. "3. العب /dice أو /rps (" .. (STATE.dailyGamePlayed and "1/1" or "0/1") .. ")"
		if STATE.dailyBoxClaimed then
			boxBtn.Text = "🎉 تم استلام جائزة صندوق الحظ اليوم!"
			boxBtn.BackgroundColor3 = Color3.fromRGB(60, 65, 80)
			boxBtn.TextColor3 = Color3.new(1, 1, 1)
		elseif mCount >= 5 and STATE.dailyAuraUsed and STATE.dailyGamePlayed then
			boxBtn.Text = "🎁 افتح صندوق الحظ الآن! (+120 🪙)"
			boxBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
		end
	end

	boxBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if STATE.dailyBoxClaimed then return end
		if STATE.dailyMsgsSent < 5 or not STATE.dailyAuraUsed or not STATE.dailyGamePlayed then
			FN.showNiceToast("⚠️ أكمل المهام الثلاث أولاً!", Color3.fromRGB(255, 209, 102))
			return
		end
		STATE.dailyBoxClaimed = true
		STATE.coins = STATE.coins + 120
		STATE.xp = STATE.xp + 100
		FN.saveLocalSettings()
		FN.updateTopStatsLabel()
		FN.refreshQuestsUI()
		FN.showNiceToast("🎊 مبروك! ربحت 120 عملة 🪙 و +100 XP!", Color3.fromRGB(6, 214, 160))
	end)
	FN.refreshQuestsUI()
end
local aiWin = Instance.new("Frame", gui)
aiWin.Size = UDim2.new(0, 315, 0, 260)
aiWin.AnchorPoint = Vector2.new(0.5, 0.5)
aiWin.Position = UDim2.new(0.5, 0, 0.5, 0)
aiWin.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
aiWin.Visible = false
aiWin.ZIndex = 26
Instance.new("UICorner", aiWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", aiWin).Color = Color3.fromRGB(0, 230, 200)
FN.makeDraggable(aiWin, aiWin)
UI.aiWin = aiWin

local aiTitle = Instance.new("TextLabel", aiWin)
aiTitle.Size = UDim2.new(1, -40, 0, 28)
aiTitle.Position = UDim2.new(0, 14, 0, 4)
aiTitle.BackgroundTransparency = 1
aiTitle.Text = "🤖 مساعد 2pac AI الذكي (سريع)"
aiTitle.TextColor3 = Color3.fromRGB(0, 230, 200)
aiTitle.Font = Enum.Font.GothamBold
aiTitle.TextSize = 12.5
aiTitle.TextXAlignment = Enum.TextXAlignment.Left
aiTitle.ZIndex = 27

local aiClose = Instance.new("TextButton", aiWin)
aiClose.Size = UDim2.new(0, 24, 0, 24)
aiClose.Position = UDim2.new(1, -30, 0, 6)
aiClose.BackgroundTransparency = 1
aiClose.Text = "✕"
aiClose.TextColor3 = Color3.fromRGB(255, 107, 107)
aiClose.Font = Enum.Font.GothamBold
aiClose.TextSize = 14
aiClose.ZIndex = 27
aiClose.MouseButton1Click:Connect(function() FN.playClickSound() aiWin.Visible = false end)

local aiScroll = Instance.new("ScrollingFrame", aiWin)
aiScroll.Position = UDim2.new(0, 10, 0, 36)
aiScroll.Size = UDim2.new(1, -20, 1, -76)
aiScroll.BackgroundTransparency = 1
aiScroll.BorderSizePixel = 0
aiScroll.ScrollBarThickness = 3
aiScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
aiScroll.ZIndex = 27
local aiLayout = Instance.new("UIListLayout", aiScroll)
aiLayout.Padding = UDim.new(0, 4)
aiLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	aiScroll.CanvasSize = UDim2.new(0, 0, 0, aiLayout.AbsoluteContentSize.Y + 8)
	aiScroll.CanvasPosition = Vector2.new(0, aiScroll.CanvasSize.Y.Offset)
end)

local function appendAiBubble(who, txt, isBot)
	local b = Instance.new("TextLabel", aiScroll)
	b.Size = UDim2.new(1, -6, 0, 26)
	b.BackgroundColor3 = isBot and Color3.fromRGB(22, 36, 46) or Color3.fromRGB(30, 34, 48)
	b.Text = " " .. who .. ": " .. txt
	b.TextColor3 = isBot and Color3.fromRGB(160, 250, 235) or Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextWrapped = true
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.ZIndex = 28
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	local lines = math.max(1, math.ceil((#who + #txt + 4) / 36))
	b.Size = UDim2.new(1, -6, 0, math.max(24, lines * 16 + 8))
end
appendAiBubble("🤖 2pac AI", "هلا بيك! اسألني أي شي باللهجة العراقية أو العربية عن السكربت أو روبلوكس ✨", true)

local aiInput = Instance.new("TextBox", aiWin)
aiInput.Position = UDim2.new(0, 10, 1, -34)
aiInput.Size = UDim2.new(1, -72, 0, 26)
aiInput.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
aiInput.TextColor3 = Color3.new(1, 1, 1)
aiInput.PlaceholderText = "اسأل الذكاء الاصطناعي..."
aiInput.Text = ""
aiInput.Font = Enum.Font.Gotham
aiInput.TextSize = 11
aiInput.ZIndex = 28
Instance.new("UICorner", aiInput).CornerRadius = UDim.new(0, 7)

local aiSendBtn = Instance.new("TextButton", aiWin)
aiSendBtn.Position = UDim2.new(1, -58, 1, -34)
aiSendBtn.Size = UDim2.new(0, 48, 0, 26)
aiSendBtn.BackgroundColor3 = Color3.fromRGB(0, 210, 180)
aiSendBtn.Text = "اسأل"
aiSendBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
aiSendBtn.Font = Enum.Font.GothamBold
aiSendBtn.TextSize = 11
aiSendBtn.ZIndex = 28
Instance.new("UICorner", aiSendBtn).CornerRadius = UDim.new(0, 7)

-- محرك ذكاء اصطناعي هجين: يتصل بالإنترنت عبر requestFunc السريعة + ردود ذكية فورية مضمونة
do
	local lastAiTick = 0
	local function getSmartLocalReply(q)
		local ql = string.lower(tostring(q or ""))
		if string.find(ql, "مطور") or string.find(ql, "مالك") or string.find(ql, "صنع") then
			return "المالك هو الأسطورة malk_55117 والمطورين IV_SEE و Fatima_093377 👑"
		elseif string.find(ql, "هلو") or string.find(ql, "سلام") or string.find(ql, "مرحبا") or string.find(ql, "شلونك") then
			return "هلا بيك يا غالي! منور 2pac chat V2، شلون أقدر أساعدك اليوم؟ ✨"
		elseif string.find(ql, "نكت") or string.find(ql, "اضحك") then
			local jokes = {
				"مرة واحد دخل بروكهافن اشترى قصر ونسى يقفل الباب، طلع لقى السيرفر كله نايم بصالته 😂",
				"واحد سأل الذكاء الاصطناعي: شلون أصير غني؟ كله: طفي روبلوكس وروح ادرس 🤣"
			}
			return jokes[math.random(1, #jokes)]
		elseif string.find(ql, "كلان") then
			return "تگدر تصنع كلان خاص بيك من تبويب (🛡️ الكلان) بالأسفل وينضمون إله كل اللاعبين!"
		elseif string.find(ql, "اوامر") or string.find(ql, "أوامر") then
			return "اضغط على زر ⚡ بالاعلى وبعدين اختار (📓 أوامر) وراح تشوف كل أوامر السكربت!"
		end
		return nil
	end

	FN.ask2pacAI = function(promptText, onResultCallback)
		if tick() - lastAiTick < 2.5 then
			if onResultCallback then onResultCallback("⏳ انتظر ثانيتين بين كل سؤال وآخر!") end
			return
		end
		lastAiTick = tick()
		task.spawn(function()
			local sysPrompt = "أنت مساعد ذكي داخل سكربت روبلوكس 2pac chat V2. المالك malk_55117 والمطورين IV_SEE و Fatima_093377. أجب باللهجة العراقية أو العربية باختصار (سطر واحد فقط)."
			local fullPrompt = HttpService:UrlEncode(sysPrompt .. "\nسؤال: " .. tostring(promptText))
			local url = "https://pollinations.ai" .. fullPrompt
			local reply = nil

			if requestFunc then
				local ok, res = pcall(function()
					return requestFunc({ Url = url, Method = "GET" })
				end)
				if ok and res and res.Body and #res.Body > 1 and #res.Body < 350 and not string.find(res.Body, "<html") then
					reply = res.Body:gsub("\n", " ")
				end
			end

			if not reply then
				local ok, raw = pcall(function() return game:HttpGet(url, true) end)
				if ok and raw and #raw > 1 and #raw < 350 and not string.find(raw, "<html") then
					reply = raw:gsub("\n", " ")
				end
			end

			if not reply then
				reply = getSmartLocalReply(promptText) or ("سؤالك حلو يا " .. player.DisplayName .. "! استمتع بوقتك في 2pac chat V2 👑")
			end

			if onResultCallback then onResultCallback(reply) end
		end)
	end
end

local function submitAiWindow()
	local q = tostring(aiInput.Text or "")
	if q:gsub("%s", "") == "" then return end
	aiInput.Text = ""
	appendAiBubble("أنت", q, false)
	FN.ask2pacAI(q, function(ans)
		appendAiBubble("🤖 2pac AI", ans, true)
	end)
end
aiSendBtn.MouseButton1Click:Connect(function() FN.playClickSound() submitAiWindow() end)
aiInput.FocusLost:Connect(function(enter) if enter then submitAiWindow() end end)

-- نافذة الرسائل الخاصة
local msgsWindow = Instance.new("Frame", gui)
msgsWindow.Size = UDim2.new(0, 305, 0, 275)
msgsWindow.AnchorPoint = Vector2.new(0.5, 0.5)
msgsWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
msgsWindow.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
msgsWindow.Visible = false
msgsWindow.ZIndex = 15
Instance.new("UICorner", msgsWindow).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", msgsWindow).Color = Color3.fromRGB(140, 90, 220)
UI.msgsWindow = msgsWindow

local mwHeader = Instance.new("Frame", msgsWindow)
mwHeader.Size = UDim2.new(1, 0, 0, 30)
mwHeader.BackgroundTransparency = 1
mwHeader.ZIndex = 16
FN.makeDraggable(mwHeader, msgsWindow)

local mwTitle = Instance.new("TextLabel", mwHeader)
mwTitle.Size = UDim2.new(0, 130, 1, 0)
mwTitle.Position = UDim2.new(0, 12, 0, 0)
mwTitle.BackgroundTransparency = 1
mwTitle.Text = "الرسائل الخاصة"
mwTitle.TextColor3 = Color3.new(1, 1, 1)
mwTitle.Font = Enum.Font.GothamBold
mwTitle.TextSize = 12.5
mwTitle.TextXAlignment = Enum.TextXAlignment.Left
mwTitle.ZIndex = 17

local mwCloseBtn = Instance.new("TextButton", mwHeader)
mwCloseBtn.Size = UDim2.new(0, 24, 0, 24)
mwCloseBtn.Position = UDim2.new(1, -28, 0.5, -12)
mwCloseBtn.BackgroundTransparency = 1
mwCloseBtn.Text = "✕"
mwCloseBtn.TextColor3 = Color3.fromRGB(255, 107, 107)
mwCloseBtn.Font = Enum.Font.GothamBold
mwCloseBtn.TextSize = 13
mwCloseBtn.ZIndex = 17
mwCloseBtn.MouseButton1Click:Connect(function() FN.playClickSound() msgsWindow.Visible = false end)

local tabsRow = Instance.new("Frame", msgsWindow)
tabsRow.Position = UDim2.new(0, 10, 0, 32)
tabsRow.Size = UDim2.new(1, -20, 0, 24)
tabsRow.BackgroundTransparency = 1
tabsRow.ZIndex = 16
local tabsLayout = Instance.new("UIListLayout", tabsRow)
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.Padding = UDim.new(0, 5)
tabsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local function makeTabBtn(txt, active)
	local b = Instance.new("TextButton", tabsRow)
	b.Size = UDim2.new(0.315, 0, 1, 0)
	b.BackgroundColor3 = active and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	b.Text = txt
	b.TextColor3 = active and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10.5
	b.ZIndex = 17
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

local tabChatsBtn = makeTabBtn("المحادثات", true)
local tabServerBtn = makeTabBtn("السيرفر", false)
local tabOnlineBtn = makeTabBtn("أونلاين", false)

local searchBox = Instance.new("TextBox", msgsWindow)
searchBox.Position = UDim2.new(0, 10, 0, 62)
searchBox.Size = UDim2.new(1, -20, 0, 24)
searchBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
searchBox.TextColor3 = Color3.new(1, 1, 1)
searchBox.PlaceholderText = "ابحث عن لاعب..."
searchBox.Text = ""
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 10.5
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ZIndex = 17
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)
Instance.new("UIPadding", searchBox).PaddingLeft = UDim.new(0, 8)

local mwList = Instance.new("ScrollingFrame", msgsWindow)
mwList.Position = UDim2.new(0, 10, 0, 92)
mwList.Size = UDim2.new(1, -20, 1, -98)
mwList.BackgroundTransparency = 1
mwList.BorderSizePixel = 0
mwList.ScrollBarThickness = 3
mwList.ScrollBarImageColor3 = Color3.fromRGB(255, 209, 102)
mwList.CanvasSize = UDim2.new(0, 0, 0, 0)
mwList.ZIndex = 16
local mwListLayout = Instance.new("UIListLayout", mwList)
mwListLayout.Padding = UDim.new(0, 4)
mwListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	mwList.CanvasSize = UDim2.new(0, 0, 0, mwListLayout.AbsoluteContentSize.Y + 8)
end)

UI.currentMwTab = "CHATS"

local function createPlayerCard(uInfo, subStatusText)
	local uidStr = tostring(uInfo.userId)
	local uName = tostring(uInfo.name or "Player")
	local dName = tostring(uInfo.displayName or uName)
	local pRole = getRole(uName)
	local pProf = STATE.allUsersProfiles[uidStr] or {}

	local card = Instance.new("TextButton", mwList)
	card.Size = UDim2.new(1, -4, 0, 40)
	card.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	card.AutoButtonColor = false
	card.Text = ""
	card.ZIndex = 17
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local av = Instance.new("ImageLabel", card)
	av.Size = UDim2.new(0, 30, 0, 30)
	av.Position = UDim2.new(0, 8, 0.5, -15)
	av.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	av.Image = (pProf.avatarId and pProf.avatarId ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(pProf.avatarId) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. uidStr .. "&w=150&h=150")
	av.ZIndex = 18
	Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)

	local nameLbl = Instance.new("TextLabel", card)
	nameLbl.Size = UDim2.new(1, -100, 0, 16)
	nameLbl.Position = UDim2.new(0, 44, 0, 4)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 11.5
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.TextColor3 = (pRole == "KING" and Color3.fromRGB(255, 215, 0)) or (pRole == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.new(1, 1, 1)
	nameLbl.Text = formatRoleName(dName, pRole, uName, pProf.level, pProf.clanTag, pProf.partnerName)
	nameLbl.ZIndex = 18

	local subLbl = Instance.new("TextLabel", card)
	subLbl.Size = UDim2.new(1, -100, 0, 13)
	subLbl.Position = UDim2.new(0, 44, 0, 21)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 9.5
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextColor3 = Color3.fromRGB(155, 160, 175)
	subLbl.Text = subStatusText
	subLbl.ZIndex = 18

	card.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.dmTargetUser = { userId = uidStr, name = uName, displayName = dName }
		STATE.recentDMs[uidStr] = { userId = uidStr, name = uName, displayName = dName, jobId = uInfo.jobId, placeId = uInfo.placeId }
		FN.setRoomBadge("PRIVATE_DM", "🔒 " .. dName, Color3.fromRGB(255, 209, 102))
		msgsWindow.Visible = false
	end)
end

FN.renderMessagesWindowList = function()
	for _, c in ipairs(mwList:GetChildren()) do
		if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
	end
	tabChatsBtn.BackgroundColor3 = (UI.currentMwTab == "CHATS") and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	tabChatsBtn.TextColor3 = (UI.currentMwTab == "CHATS") and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)
	tabServerBtn.BackgroundColor3 = (UI.currentMwTab == "SERVER") and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	tabServerBtn.TextColor3 = (UI.currentMwTab == "SERVER") and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)
	tabOnlineBtn.BackgroundColor3 = (UI.currentMwTab == "ONLINE") and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	tabOnlineBtn.TextColor3 = (UI.currentMwTab == "ONLINE") and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)

	local query = string.lower(tostring(searchBox.Text or ""):gsub("%s", ""))
	if UI.currentMwTab == "CHATS" then
		for _, info in pairs(STATE.recentDMs) do
			if query == "" or string.find(string.lower(info.name .. info.displayName), query, 1, true) then
				createPlayerCard(info, "@" .. info.name .. " • محادثة خاصة")
			end
		end
	elseif UI.currentMwTab == "SERVER" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and (query == "" or string.find(string.lower(p.Name .. p.DisplayName), query, 1, true)) then
				createPlayerCard({ userId = p.UserId, name = p.Name, displayName = p.DisplayName, jobId = game.JobId, placeId = game.PlaceId }, STATE.activeUsersCache[tostring(p.UserId)] and "🟢 متصل في 2pac chat" or "⚪ في السيرفر")
			end
		end
	elseif UI.currentMwTab == "ONLINE" then
		for uid, uInfo in pairs(STATE.globalUsersCache) do
			if uid ~= tostring(player.UserId) and (query == "" or string.find(string.lower(tostring(uInfo.name) .. tostring(uInfo.displayName)), query, 1, true)) then
				createPlayerCard({ userId = uid, name = uInfo.name, displayName = uInfo.displayName, jobId = uInfo.jobId, placeId = uInfo.placeId }, (uInfo.jobId == game.JobId) and "🟢 معك في السيرفر" or "🌐 في سيرفر آخر")
			end
		end
	end
end

tabChatsBtn.MouseButton1Click:Connect(function() FN.playClickSound() UI.currentMwTab = "CHATS" FN.renderMessagesWindowList() end)
tabServerBtn.MouseButton1Click:Connect(function() FN.playClickSound() UI.currentMwTab = "SERVER" FN.renderMessagesWindowList() end)
tabOnlineBtn.MouseButton1Click:Connect(function() FN.playClickSound() UI.currentMwTab = "ONLINE" FN.renderMessagesWindowList() end)
searchBox:GetPropertyChangedSignal("Text"):Connect(function() FN.renderMessagesWindowList() end)
local globalJoinWin = Instance.new("Frame", gui)
globalJoinWin.Size = UDim2.new(0, 315, 0, 240)
globalJoinWin.AnchorPoint = Vector2.new(0.5, 0.5)
globalJoinWin.Position = UDim2.new(0.5, 0, 0.55, 0)
globalJoinWin.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
globalJoinWin.Visible = false
globalJoinWin.ZIndex = 18
Instance.new("UICorner", globalJoinWin).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", globalJoinWin).Color = Color3.fromRGB(140, 90, 220)
UI.globalJoinWin = globalJoinWin

local gjHeader = Instance.new("Frame", globalJoinWin)
gjHeader.Size = UDim2.new(1, 0, 0, 32)
gjHeader.BackgroundTransparency = 1
gjHeader.ZIndex = 19
FN.makeDraggable(gjHeader, globalJoinWin)

local gjTitle = Instance.new("TextLabel", gjHeader)
gjTitle.Size = UDim2.new(0, 150, 1, 0)
gjTitle.Position = UDim2.new(0, 12, 0, 0)
gjTitle.BackgroundTransparency = 1
gjTitle.Text = "اللاعبين المتصلين"
gjTitle.TextColor3 = Color3.new(1, 1, 1)
gjTitle.Font = Enum.Font.GothamBold
gjTitle.TextSize = 13
gjTitle.TextXAlignment = Enum.TextXAlignment.Left
gjTitle.ZIndex = 20

local gjClose = Instance.new("TextButton", gjHeader)
gjClose.Size = UDim2.new(0, 24, 0, 24)
gjClose.Position = UDim2.new(1, -30, 0.5, -12)
gjClose.BackgroundTransparency = 1
gjClose.Text = "✕"
gjClose.TextColor3 = Color3.fromRGB(255, 107, 107)
gjClose.Font = Enum.Font.GothamBold
gjClose.TextSize = 13
gjClose.ZIndex = 20
gjClose.MouseButton1Click:Connect(function() FN.playClickSound() globalJoinWin.Visible = false end)

local gjList = Instance.new("ScrollingFrame", globalJoinWin)
gjList.Position = UDim2.new(0, 10, 0, 38)
gjList.Size = UDim2.new(1, -20, 1, -46)
gjList.BackgroundTransparency = 1
gjList.BorderSizePixel = 0
gjList.ScrollBarThickness = 3
gjList.ScrollBarImageColor3 = Color3.fromRGB(6, 214, 160)
gjList.CanvasSize = UDim2.new(0, 0, 0, 0)
gjList.ZIndex = 19
local gjListLayout = Instance.new("UIListLayout", gjList)
gjListLayout.Padding = UDim.new(0, 6)
gjListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	gjList.CanvasSize = UDim2.new(0, 0, 0, gjListLayout.AbsoluteContentSize.Y + 8)
end)

TeleportService.TeleportInitFailed:Connect(function(plr, teleportResult, errorMessage)
	if plr == player then
		local isFull = (teleportResult == Enum.TeleportResult.GameFull) or (string.find(string.lower(tostring(errorMessage)), "full") ~= nil)
		FN.showNiceToast(isFull and "✨ السيرفر ممتلئ حالياً!" or "⚠️ تعذر الدخول للسيرفر حالياً ✨", Color3.fromRGB(255, 209, 102))
	end
end)

FN.renderGlobalJoinList = function()
	for _, c in ipairs(gjList:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end
	for uid, uInfo in pairs(STATE.globalUsersCache) do
		if uid ~= tostring(player.UserId) then
			local row = Instance.new("Frame", gjList)
			row.Size = UDim2.new(1, -4, 0, 34)
			row.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
			row.ZIndex = 20
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

			local lbl = Instance.new("TextLabel", row)
			lbl.Size = UDim2.new(1, -72, 1, 0)
			lbl.Position = UDim2.new(0, 10, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 11.5
			lbl.TextColor3 = Color3.fromRGB(235, 238, 245)
			lbl.Text = tostring(uInfo.displayName or uInfo.name) .. " (@" .. tostring(uInfo.name) .. ")"
			lbl.ZIndex = 21

			local joinBtn = Instance.new("TextButton", row)
			joinBtn.Size = UDim2.new(0, 52, 0, 24)
			joinBtn.Position = UDim2.new(1, -58, 0.5, -12)
			joinBtn.BackgroundColor3 = (uInfo.jobId == game.JobId) and Color3.fromRGB(60, 65, 80) or Color3.fromRGB(40, 165, 95)
			joinBtn.Text = (uInfo.jobId == game.JobId) and "معك" or "دخول"
			joinBtn.TextColor3 = Color3.new(1, 1, 1)
			joinBtn.Font = Enum.Font.GothamBold
			joinBtn.TextSize = 11
			joinBtn.ZIndex = 21
			Instance.new("UICorner", joinBtn).CornerRadius = UDim.new(0, 6)

			joinBtn.MouseButton1Click:Connect(function()
				FN.playClickSound()
				if uInfo.jobId == game.JobId then
					FN.showNiceToast("😊 هذا اللاعب معك بنفس السيرفر!", Color3.fromRGB(100, 210, 255))
					return
				end
				if uInfo.jobId and uInfo.jobId ~= "" then
					FN.showNiceToast("🚀 جاري نقلك لسيرفر " .. tostring(uInfo.displayName or uInfo.name), Color3.fromRGB(6, 214, 160))
					pcall(function()
						TeleportService:TeleportToPlaceInstance(tonumber(uInfo.placeId) or game.PlaceId, tostring(uInfo.jobId), player)
					end)
				end
			end)
		end
	end
end

local radarWin = Instance.new("Frame", gui)
radarWin.Size = UDim2.new(0, 315, 0, 260)
radarWin.AnchorPoint = Vector2.new(0.5, 0.5)
radarWin.Position = UDim2.new(0.5, 0, 0.5, 0)
radarWin.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
radarWin.Visible = false
radarWin.ZIndex = 26
Instance.new("UICorner", radarWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", radarWin).Color = Color3.fromRGB(80, 240, 160)
FN.makeDraggable(radarWin, radarWin)
UI.radarWin = radarWin

local rwTitle = Instance.new("TextLabel", radarWin)
rwTitle.Size = UDim2.new(1, -40, 0, 30)
rwTitle.Position = UDim2.new(0, 14, 0, 4)
rwTitle.BackgroundTransparency = 1
rwTitle.Text = "🧭 رادار المشاهير والأصدقاء في الماب"
rwTitle.TextColor3 = Color3.fromRGB(80, 240, 160)
rwTitle.Font = Enum.Font.GothamBold
rwTitle.TextSize = 12.5
rwTitle.TextXAlignment = Enum.TextXAlignment.Left
rwTitle.ZIndex = 27

local rwClose = Instance.new("TextButton", radarWin)
rwClose.Size = UDim2.new(0, 24, 0, 24)
rwClose.Position = UDim2.new(1, -30, 0, 6)
rwClose.BackgroundTransparency = 1
rwClose.Text = "✕"
rwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
rwClose.Font = Enum.Font.GothamBold
rwClose.TextSize = 14
rwClose.ZIndex = 27
rwClose.MouseButton1Click:Connect(function() FN.playClickSound() radarWin.Visible = false end)

local rwList = Instance.new("ScrollingFrame", radarWin)
rwList.Position = UDim2.new(0, 10, 0, 38)
rwList.Size = UDim2.new(1, -20, 1, -46)
rwList.BackgroundTransparency = 1
rwList.BorderSizePixel = 0
rwList.ScrollBarThickness = 3
rwList.CanvasSize = UDim2.new(0, 0, 0, 0)
rwList.ZIndex = 27
local rwLayout = Instance.new("UIListLayout", rwList)
rwLayout.Padding = UDim.new(0, 5)
rwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	rwList.CanvasSize = UDim2.new(0, 0, 0, rwLayout.AbsoluteContentSize.Y + 8)
end)

FN.renderRadarList = function()
	for _, c in ipairs(rwList:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			local pRole = getRole(p.Name)
			local isPartner = (STATE.partnerUserId ~= "" and tostring(p.UserId) == STATE.partnerUserId)
			local tHrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local distStr = (myHrp and tHrp) and (tostring(math.floor((myHrp.Position - tHrp.Position).Magnitude)) .. "m") or "?"

			local row = Instance.new("Frame", rwList)
			row.Size = UDim2.new(1, -4, 0, 34)
			row.BackgroundColor3 = isPartner and Color3.fromRGB(45, 22, 38) or Color3.fromRGB(24, 28, 38)
			row.ZIndex = 28
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

			local lbl = Instance.new("TextLabel", row)
			lbl.Size = UDim2.new(1, -70, 1, 0)
			lbl.Position = UDim2.new(0, 8, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = (isPartner and "💞 " or (isStaffRole(pRole) and "👑 " or "📍 ")) .. p.DisplayName .. " (" .. distStr .. ")"
			lbl.TextColor3 = Color3.new(1, 1, 1)
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 11
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.ZIndex = 29

			local tpBtn = Instance.new("TextButton", row)
			tpBtn.Size = UDim2.new(0, 56, 0, 22)
			tpBtn.Position = UDim2.new(1, -62, 0.5, -11)
			tpBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
			tpBtn.Text = "انتقال"
			tpBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
			tpBtn.Font = Enum.Font.GothamBold
			tpBtn.TextSize = 10.5
			tpBtn.ZIndex = 29
			Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 6)
			tpBtn.MouseButton1Click:Connect(function()
				FN.playClickSound()
				if myHrp and tHrp then
					myHrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 3)
					FN.showNiceToast("🚀 انتقلت إلى " .. p.DisplayName, Color3.fromRGB(6, 214, 160))
				end
			end)
		end
	end
end

local camWin = Instance.new("Frame", gui)
camWin.Size = UDim2.new(0, 270, 0, 160)
camWin.AnchorPoint = Vector2.new(0.5, 0.5)
camWin.Position = UDim2.new(0.5, 0, 0.5, 0)
camWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
camWin.Visible = false
camWin.ZIndex = 26
Instance.new("UICorner", camWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", camWin).Color = Color3.fromRGB(255, 105, 140)
FN.makeDraggable(camWin, camWin)
UI.camWin = camWin

local cmTitle = Instance.new("TextLabel", camWin)
cmTitle.Size = UDim2.new(1, -40, 0, 28)
cmTitle.Position = UDim2.new(0, 12, 0, 4)
cmTitle.BackgroundTransparency = 1
cmTitle.Text = "📸 وضع التصوير والفلاتر"
cmTitle.TextColor3 = Color3.fromRGB(255, 130, 160)
cmTitle.Font = Enum.Font.GothamBold
cmTitle.TextSize = 12.5
cmTitle.TextXAlignment = Enum.TextXAlignment.Left
cmTitle.ZIndex = 27

local cmClose = Instance.new("TextButton", camWin)
cmClose.Size = UDim2.new(0, 24, 0, 24)
cmClose.Position = UDim2.new(1, -28, 0, 6)
cmClose.BackgroundTransparency = 1
cmClose.Text = "✕"
cmClose.TextColor3 = Color3.fromRGB(255, 107, 107)
cmClose.Font = Enum.Font.GothamBold
cmClose.TextSize = 14
cmClose.ZIndex = 27
cmClose.MouseButton1Click:Connect(function() FN.playClickSound() camWin.Visible = false end)

local cineBlur = Instance.new("BlurEffect", Lighting)
cineBlur.Size = 0
local cineColor = Instance.new("ColorCorrectionEffect", Lighting)
cineColor.Enabled = false

local function makeCamBtn(yPos, txt, col, cb)
	local b = Instance.new("TextButton", camWin)
	b.Size = UDim2.new(1, -24, 0, 30)
	b.Position = UDim2.new(0, 12, 0, yPos)
	b.BackgroundColor3 = col
	b.Text = txt
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11.5
	b.ZIndex = 28
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	b.MouseButton1Click:Connect(function() FN.playClickSound() cb() end)
end

makeCamBtn(38, "🌅 فلتر غروب ذهبي دافئ", Color3.fromRGB(210, 120, 45), function()
	cineColor.Enabled = true
	cineColor.TintColor = Color3.fromRGB(255, 220, 180)
	cineColor.Saturation = 0.35
	cineBlur.Size = 4
	FN.showNiceToast("🌅 تم تفعيل فلتر الغروب", Color3.fromRGB(255, 209, 102))
end)

makeCamBtn(74, "🌌 فلتر نيون ليلي فخم", Color3.fromRGB(110, 60, 190), function()
	cineColor.Enabled = true
	cineColor.TintColor = Color3.fromRGB(210, 190, 255)
	cineColor.Contrast = 0.25
	cineBlur.Size = 3
	FN.showNiceToast("🌌 تم تفعيل فلتر النيون الليلي", Color3.fromRGB(199, 125, 255))
end)

makeCamBtn(110, "🔄 إعادة الإضاءة الطبيعية", Color3.fromRGB(50, 56, 72), function()
	cineColor.Enabled = false
	cineBlur.Size = 0
	FN.showNiceToast("✅ تمت إعادة الإضاءة الطبيعية", Color3.fromRGB(6, 214, 160))
end)
local profileWin = Instance.new("Frame", gui)
profileWin.Size = UDim2.new(0, 285, 0, 310)
profileWin.AnchorPoint = Vector2.new(0.5, 0.5)
profileWin.Position = UDim2.new(0.5, 0, 0.5, 0)
profileWin.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
profileWin.Visible = false
profileWin.ZIndex = 20
Instance.new("UICorner", profileWin).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", profileWin).Color = Color3.fromRGB(100, 210, 255)
FN.makeDraggable(profileWin, profileWin)
UI.profileWin = profileWin

local pwTitle = Instance.new("TextLabel", profileWin)
pwTitle.Size = UDim2.new(1, -36, 0, 28)
pwTitle.Position = UDim2.new(0, 12, 0, 4)
pwTitle.BackgroundTransparency = 1
pwTitle.Text = "👤 بروفايلي وإعدادات الواجهة"
pwTitle.TextColor3 = Color3.new(1, 1, 1)
pwTitle.Font = Enum.Font.GothamBold
pwTitle.TextSize = 13
pwTitle.TextXAlignment = Enum.TextXAlignment.Left
pwTitle.ZIndex = 21

local pwClose = Instance.new("TextButton", profileWin)
pwClose.Size = UDim2.new(0, 24, 0, 24)
pwClose.Position = UDim2.new(1, -28, 0, 6)
pwClose.BackgroundTransparency = 1
pwClose.Text = "✕"
pwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
pwClose.Font = Enum.Font.GothamBold
pwClose.TextSize = 13
pwClose.ZIndex = 21
pwClose.MouseButton1Click:Connect(function() FN.playClickSound() profileWin.Visible = false end)

local bioBox = Instance.new("TextBox", profileWin)
bioBox.Size = UDim2.new(1, -24, 0, 44)
bioBox.Position = UDim2.new(0, 12, 0, 34)
bioBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
bioBox.TextColor3 = Color3.new(1, 1, 1)
bioBox.Text = STATE.userBioText
bioBox.PlaceholderText = "اكتب نبذة عنك..."
bioBox.TextWrapped = true
bioBox.Font = Enum.Font.Gotham
bioBox.TextSize = 11.5
bioBox.ZIndex = 21
Instance.new("UICorner", bioBox).CornerRadius = UDim.new(0, 8)

local avatarBox = Instance.new("TextBox", profileWin)
avatarBox.Size = UDim2.new(1, -24, 0, 26)
avatarBox.Position = UDim2.new(0, 12, 0, 84)
avatarBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
avatarBox.TextColor3 = Color3.new(1, 1, 1)
avatarBox.Text = STATE.customAvatarId
avatarBox.PlaceholderText = "ID صورة رمزية (اختياري)"
avatarBox.Font = Enum.Font.Gotham
avatarBox.TextSize = 11
avatarBox.ZIndex = 21
Instance.new("UICorner", avatarBox).CornerRadius = UDim.new(0, 8)

local themeBtn = Instance.new("TextButton", profileWin)
themeBtn.Size = UDim2.new(1, -24, 0, 26)
themeBtn.Position = UDim2.new(0, 12, 0, 116)
themeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 56)
themeBtn.Text = "🎨 الثيم: " .. ((THEMES[STATE.selectedThemeIndex] or THEMES[1]).name)
themeBtn.TextColor3 = Color3.fromRGB(255, 209, 102)
themeBtn.Font = Enum.Font.GothamBold
themeBtn.TextSize = 11
themeBtn.ZIndex = 21
Instance.new("UICorner", themeBtn).CornerRadius = UDim.new(0, 8)
themeBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	STATE.selectedThemeIndex = (STATE.selectedThemeIndex % #THEMES) + 1
	local th = THEMES[STATE.selectedThemeIndex] or THEMES[1]
	UI.frame.BackgroundColor3 = th.bg
	UI.frame.BackgroundTransparency = th.trans or 0.14
	UI.header.BackgroundColor3 = th.head
	UI.frameStroke.Color = th.stroke
	themeBtn.Text = "🎨 الثيم: " .. th.name
	FN.saveLocalSettings()
end)

local resetPosBtn = Instance.new("TextButton", profileWin)
resetPosBtn.Size = UDim2.new(1, -24, 0, 26)
resetPosBtn.Position = UDim2.new(0, 12, 0, 148)
resetPosBtn.BackgroundColor3 = Color3.fromRGB(55, 62, 82)
resetPosBtn.Text = "🔄 إعادة ضبط أماكن الواجهة"
resetPosBtn.TextColor3 = Color3.new(1, 1, 1)
resetPosBtn.Font = Enum.Font.GothamBold
resetPosBtn.TextSize = 11
resetPosBtn.ZIndex = 21
Instance.new("UICorner", resetPosBtn).CornerRadius = UDim.new(0, 8)
resetPosBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	STATE.dockPosX = IS_MOBILE and 112 or 165
	STATE.dockPosY = IS_MOBILE and 6 or 8
	STATE.chatPosX = IS_MOBILE and 8 or 12
	STATE.chatPosY = IS_MOBILE and 64 or 74
	UI.smartDock.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY)
	UI.frame.Position = UDim2.new(0, STATE.chatPosX, 0, STATE.chatPosY)
	FN.saveLocalSettings()
	FN.showNiceToast("✅ تمت إعادة الواجهة لمكانها المثالي!", Color3.fromRGB(6, 214, 160))
end)

local saveProfileBtn = Instance.new("TextButton", profileWin)
saveProfileBtn.Size = UDim2.new(1, -24, 0, 28)
saveProfileBtn.Position = UDim2.new(0, 12, 0, 180)
saveProfileBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
saveProfileBtn.Text = "حفظ التعديلات"
saveProfileBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
saveProfileBtn.Font = Enum.Font.GothamBold
saveProfileBtn.TextSize = 12
saveProfileBtn.ZIndex = 21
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
roleInfoLbl.Size = UDim2.new(1, -24, 0, 44)
roleInfoLbl.Position = UDim2.new(0, 12, 0, 214)
roleInfoLbl.BackgroundTransparency = 1
roleInfoLbl.TextWrapped = true
roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name) .. " | Lv." .. tostring(STATE.level) .. " | 🪙" .. tostring(STATE.coins) .. "\n❤️ الإعجابات: " .. tostring(STATE.likesCount) .. " | 🛡️ الكلان: " .. (STATE.clanTag ~= "" and STATE.clanTag or "بدون")
roleInfoLbl.TextColor3 = Color3.fromRGB(255, 209, 102)
roleInfoLbl.Font = Enum.Font.GothamBold
roleInfoLbl.TextSize = 10.5
roleInfoLbl.ZIndex = 21
UI.roleInfoLbl = roleInfoLbl

-- بطاقة اللاعبين المحدّثة: تعرض الكلان + المستوى + الإعجابات + زر إعجاب حقيقي + همس خاص
local userCardWin = Instance.new("Frame", gui)
userCardWin.Size = UDim2.new(0, 275, 0, 265)
userCardWin.AnchorPoint = Vector2.new(0.5, 0.5)
userCardWin.Position = UDim2.new(0.5, 0, 0.5, 0)
userCardWin.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
userCardWin.Visible = false
userCardWin.ZIndex = 24
Instance.new("UICorner", userCardWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", userCardWin).Color = Color3.fromRGB(255, 209, 102)
FN.makeDraggable(userCardWin, userCardWin)

local ucClose = Instance.new("TextButton", userCardWin)
ucClose.Size = UDim2.new(0, 24, 0, 24)
ucClose.Position = UDim2.new(1, -28, 0, 6)
ucClose.BackgroundTransparency = 1
ucClose.Text = "✕"
ucClose.TextColor3 = Color3.fromRGB(255, 107, 107)
ucClose.Font = Enum.Font.GothamBold
ucClose.TextSize = 13
ucClose.ZIndex = 25
ucClose.MouseButton1Click:Connect(function() FN.playClickSound() userCardWin.Visible = false end)

local ucAvatar = Instance.new("ImageLabel", userCardWin)
ucAvatar.Size = UDim2.new(0, 52, 0, 52)
ucAvatar.Position = UDim2.new(0.5, -26, 0, 10)
ucAvatar.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
ucAvatar.ZIndex = 25
Instance.new("UICorner", ucAvatar).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", ucAvatar).Color = Color3.fromRGB(100, 210, 255)

local ucName = Instance.new("TextLabel", userCardWin)
ucName.Size = UDim2.new(1, -20, 0, 18)
ucName.Position = UDim2.new(0, 10, 0, 66)
ucName.BackgroundTransparency = 1
ucName.TextColor3 = Color3.new(1, 1, 1)
ucName.Font = Enum.Font.GothamBold
ucName.TextSize = 13
ucName.ZIndex = 25

local ucStatsLbl = Instance.new("TextLabel", userCardWin)
ucStatsLbl.Size = UDim2.new(1, -20, 0, 18)
ucStatsLbl.Position = UDim2.new(0, 10, 0, 86)
ucStatsLbl.BackgroundTransparency = 1
ucStatsLbl.TextColor3 = Color3.fromRGB(100, 210, 255)
ucStatsLbl.Font = Enum.Font.GothamBold
ucStatsLbl.TextSize = 10.5
ucStatsLbl.ZIndex = 25

local ucBio = Instance.new("TextLabel", userCardWin)
ucBio.Size = UDim2.new(1, -24, 0, 42)
ucBio.Position = UDim2.new(0, 12, 0, 108)
ucBio.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
ucBio.TextColor3 = Color3.fromRGB(210, 215, 230)
ucBio.Font = Enum.Font.Gotham
ucBio.TextSize = 11
ucBio.TextWrapped = true
ucBio.ZIndex = 25
Instance.new("UICorner", ucBio).CornerRadius = UDim.new(0, 8)

local ucLikeBtn = Instance.new("TextButton", userCardWin)
ucLikeBtn.Size = UDim2.new(1, -24, 0, 26)
ucLikeBtn.Position = UDim2.new(0, 12, 0, 156)
ucLikeBtn.BackgroundColor3 = Color3.fromRGB(255, 75, 120)
ucLikeBtn.Text = "❤️ إعجاب بالبروفايل"
ucLikeBtn.TextColor3 = Color3.new(1, 1, 1)
ucLikeBtn.Font = Enum.Font.GothamBold
ucLikeBtn.TextSize = 11.5
ucLikeBtn.ZIndex = 25
Instance.new("UICorner", ucLikeBtn).CornerRadius = UDim.new(0, 8)

local ucDmBtn = Instance.new("TextButton", userCardWin)
ucDmBtn.Size = UDim2.new(1, -24, 0, 28)
ucDmBtn.Position = UDim2.new(0, 12, 0, 188)
ucDmBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 216)
ucDmBtn.Text = "📩 مراسلة خاصة (همس)"
ucDmBtn.TextColor3 = Color3.new(1, 1, 1)
ucDmBtn.Font = Enum.Font.GothamBold
ucDmBtn.TextSize = 12
ucDmBtn.ZIndex = 25
Instance.new("UICorner", ucDmBtn).CornerRadius = UDim.new(0, 8)

local selectedCardUser = nil
FN.openUserProfileCard = function(uid, uName, dName, avId)
	local uidStr = tostring(uid)
	selectedCardUser = { userId = uidStr, name = tostring(uName), displayName = tostring(dName) }
	ucName.Text = tostring(dName)
	local prof = STATE.allUsersProfiles[uidStr] or {}
	local cInfo = (prof.clanTag and prof.clanTag ~= "") and ("🛡️ [" .. tostring(prof.clanTag) .. "]") or "🛡️ بدون كلان"
	local pInfo = (prof.partnerName and prof.partnerName ~= "") and (" • 💞 " .. tostring(prof.partnerName)) or ""
	ucStatsLbl.Text = cInfo .. " • Lv." .. tostring(prof.level or 1) .. " • ❤️ " .. tostring(prof.likes or 0) .. pInfo
	ucBio.Text = (prof.bio and prof.bio ~= "") and prof.bio or "لا توجد نبذة"
	local finalAv = (avId and tostring(avId) ~= "") and avId or prof.avatarId
	ucAvatar.Image = (finalAv and tostring(finalAv) ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(finalAv) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. uidStr .. "&w=150&h=150")
	userCardWin.Visible = true
end

ucLikeBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	if selectedCardUser then
		local uidStr = selectedCardUser.userId
		local prof = STATE.allUsersProfiles[uidStr]
		if prof then prof.likes = (tonumber(prof.likes) or 0) + 1 end
		FN.pushToFirebase(player.DisplayName, uidStr, "#ff4d6d", "PROFILE_LIKE", uidStr, "", true)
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

local aboutWin = Instance.new("Frame", gui)
aboutWin.Size = UDim2.new(0, 330, 0, 360)
aboutWin.AnchorPoint = Vector2.new(0.5, 0.5)
aboutWin.Position = UDim2.new(0.5, 0, 0.5, 0)
aboutWin.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
aboutWin.Visible = false
aboutWin.ZIndex = 26
Instance.new("UICorner", aboutWin).CornerRadius = UDim.new(0, 14)
local abStroke = Instance.new("UIStroke", aboutWin)
abStroke.Thickness = 2
abStroke.Color = Color3.fromRGB(160, 100, 255)
FN.makeDraggable(aboutWin, aboutWin)
UI.aboutWin = aboutWin

local abHeader = Instance.new("TextLabel", aboutWin)
abHeader.Size = UDim2.new(1, -40, 0, 26)
abHeader.Position = UDim2.new(0, 14, 0, 6)
abHeader.BackgroundTransparency = 1
abHeader.Text = "عنا"
abHeader.TextColor3 = Color3.fromRGB(220, 225, 235)
abHeader.Font = Enum.Font.GothamBold
abHeader.TextSize = 13
abHeader.TextXAlignment = Enum.TextXAlignment.Left
abHeader.ZIndex = 27

local abClose = Instance.new("TextButton", aboutWin)
abClose.Size = UDim2.new(0, 24, 0, 24)
abClose.Position = UDim2.new(1, -30, 0, 6)
abClose.BackgroundTransparency = 1
abClose.Text = "✕"
abClose.TextColor3 = Color3.fromRGB(255, 107, 107)
abClose.Font = Enum.Font.GothamBold
abClose.TextSize = 14
abClose.ZIndex = 27
abClose.MouseButton1Click:Connect(function() FN.playClickSound() aboutWin.Visible = false end)

local secDevsLbl = Instance.new("TextLabel", aboutWin)
secDevsLbl.Size = UDim2.new(1, -24, 0, 22)
secDevsLbl.Position = UDim2.new(0, 12, 0, 32)
secDevsLbl.BackgroundTransparency = 1
secDevsLbl.Text = "المطورين"
secDevsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
secDevsLbl.Font = Enum.Font.GothamBold
secDevsLbl.TextSize = 14
secDevsLbl.ZIndex = 27

local function makeDevCard(yPos, username)
	local card = Instance.new("Frame", aboutWin)
	card.Size = UDim2.new(1, -28, 0, 64)
	card.Position = UDim2.new(0, 14, 0, yPos)
	card.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	card.ZIndex = 27
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	Instance.new("UIStroke", card).Color = Color3.fromRGB(70, 75, 95)

	local av = Instance.new("ImageLabel", card)
	av.Size = UDim2.new(0, 48, 0, 48)
	av.Position = UDim2.new(1, -58, 0.5, -24)
	av.BackgroundColor3 = Color3.fromRGB(15, 16, 22)
	av.Image = "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150"
	av.ZIndex = 28
	Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
	task.spawn(function()
		local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(username) end)
		if ok and uid then av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150" end
	end)

	local rLbl = Instance.new("TextLabel", card)
	rLbl.Size = UDim2.new(1, -74, 0, 22)
	rLbl.Position = UDim2.new(0, 10, 0, 10)
	rLbl.BackgroundTransparency = 1
	rLbl.Text = "المطور"
	rLbl.TextColor3 = Color3.new(1, 1, 1)
	rLbl.Font = Enum.Font.GothamBold
	rLbl.TextSize = 14
	rLbl.TextXAlignment = Enum.TextXAlignment.Right
	rLbl.ZIndex = 28

	local uLbl = Instance.new("TextLabel", card)
	uLbl.Size = UDim2.new(1, -74, 0, 18)
	uLbl.Position = UDim2.new(0, 10, 0, 34)
	uLbl.BackgroundTransparency = 1
	uLbl.Text = "@" .. username
	uLbl.TextColor3 = Color3.fromRGB(170, 175, 190)
	uLbl.Font = Enum.Font.Gotham
	uLbl.TextSize = 12
	uLbl.TextXAlignment = Enum.TextXAlignment.Right
	uLbl.ZIndex = 28
end
makeDevCard(60, "malk_55117")
makeDevCard(132, "IV_SEE")

local secTikLbl = Instance.new("TextLabel", aboutWin)
secTikLbl.Size = UDim2.new(1, -24, 0, 22)
secTikLbl.Position = UDim2.new(0, 12, 0, 204)
secTikLbl.BackgroundTransparency = 1
secTikLbl.Text = "حسابات التيك توك"
secTikLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
secTikLbl.Font = Enum.Font.GothamBold
secTikLbl.TextSize = 14
secTikLbl.ZIndex = 27

local function makeTiktokRow(yPos, tikUser)
	local box = Instance.new("Frame", aboutWin)
	box.Size = UDim2.new(1, -28, 0, 42)
	box.Position = UDim2.new(0, 14, 0, yPos)
	box.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
	box.ZIndex = 27
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	Instance.new("UIStroke", box).Color = Color3.fromRGB(100, 210, 255)

	local tLbl = Instance.new("TextLabel", box)
	tLbl.Size = UDim2.new(1, -105, 1, 0)
	tLbl.Position = UDim2.new(0, 12, 0, 0)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = "🎵 " .. tikUser
	tLbl.TextColor3 = Color3.new(1, 1, 1)
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 13
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 28

	local copyBtn = Instance.new("TextButton", box)
	copyBtn.Size = UDim2.new(0, 82, 0, 28)
	copyBtn.Position = UDim2.new(1, -90, 0.5, -14)
	copyBtn.BackgroundColor3 = Color3.new(1, 1, 1)
	copyBtn.Text = "نسخ اليوزر"
	copyBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
	copyBtn.Font = Enum.Font.GothamBold
	copyBtn.TextSize = 11.5
	copyBtn.ZIndex = 28
	Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 7)
	copyBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if setclipboard then pcall(function() setclipboard(tikUser) end) end
		FN.showNiceToast("📋 تم نسخ اليوزر: " .. tikUser, Color3.fromRGB(6, 214, 160))
	end)
end
makeTiktokRow(232, "sandiha.1021")
makeTiktokRow(282, "ll_kurdi_ll")

local footerRights = Instance.new("TextLabel", aboutWin)
footerRights.Size = UDim2.new(1, 0, 0, 20)
footerRights.Position = UDim2.new(0, 0, 1, -24)
footerRights.BackgroundTransparency = 1
footerRights.Text = "الحقوق © 2pac chat V2"
footerRights.TextColor3 = Color3.fromRGB(255, 215, 0)
footerRights.Font = Enum.Font.GothamBold
footerRights.TextSize = 11.5
footerRights.ZIndex = 27
local logsWin = Instance.new("Frame", gui)
logsWin.Size = UDim2.new(0, 350, 0, 290)
logsWin.AnchorPoint = Vector2.new(0.5, 0.5)
logsWin.Position = UDim2.new(0.5, 0, 0.5, 0)
logsWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
logsWin.Visible = false
logsWin.ZIndex = 28
Instance.new("UICorner", logsWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", logsWin).Color = Color3.fromRGB(255, 77, 109)
FN.makeDraggable(logsWin, logsWin)
UI.logsWin = logsWin

local lwTitle = Instance.new("TextLabel", logsWin)
lwTitle.Size = UDim2.new(1, -110, 0, 32)
lwTitle.Position = UDim2.new(0, 12, 0, 4)
lwTitle.BackgroundTransparency = 1
lwTitle.Text = "📜 سجل أوامر الإدارة والمطورين"
lwTitle.TextColor3 = Color3.fromRGB(255, 209, 102)
lwTitle.Font = Enum.Font.GothamBold
lwTitle.TextSize = 12
lwTitle.TextXAlignment = Enum.TextXAlignment.Left
lwTitle.ZIndex = 29

local toggleEspBtn = Instance.new("TextButton", logsWin)
toggleEspBtn.Size = UDim2.new(0, 74, 0, 24)
toggleEspBtn.Position = UDim2.new(1, -106, 0, 8)
toggleEspBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
toggleEspBtn.Text = "رادار: شغال"
toggleEspBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
toggleEspBtn.Font = Enum.Font.GothamBold
toggleEspBtn.TextSize = 10.5
toggleEspBtn.ZIndex = 29
Instance.new("UICorner", toggleEspBtn).CornerRadius = UDim.new(0, 6)
toggleEspBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	STATE.espEnabled = not STATE.espEnabled
	toggleEspBtn.Text = STATE.espEnabled and "رادار: شغال" or "رادار: متوقف"
	toggleEspBtn.BackgroundColor3 = STATE.espEnabled and Color3.fromRGB(6, 214, 160) or Color3.fromRGB(255, 107, 107)
	for _, b in ipairs(playerGui:GetChildren()) do
		if string.sub(b.Name, 1, 11) == "2PAC_LOGESP" then b.Enabled = STATE.espEnabled end
	end
end)

local lwClose = Instance.new("TextButton", logsWin)
lwClose.Size = UDim2.new(0, 24, 0, 24)
lwClose.Position = UDim2.new(1, -28, 0, 8)
lwClose.BackgroundTransparency = 1
lwClose.Text = "✕"
lwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
lwClose.Font = Enum.Font.GothamBold
lwClose.TextSize = 14
lwClose.ZIndex = 29
lwClose.MouseButton1Click:Connect(function() FN.playClickSound() logsWin.Visible = false end)

local lwList = Instance.new("ScrollingFrame", logsWin)
lwList.Position = UDim2.new(0, 10, 0, 40)
lwList.Size = UDim2.new(1, -20, 1, -48)
lwList.BackgroundTransparency = 1
lwList.BorderSizePixel = 0
lwList.ScrollBarThickness = 3
lwList.CanvasSize = UDim2.new(0, 0, 0, 0)
lwList.ZIndex = 29
local lwLayout = Instance.new("UIListLayout", lwList)
lwLayout.Padding = UDim.new(0, 5)
lwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	lwList.CanvasSize = UDim2.new(0, 0, 0, lwLayout.AbsoluteContentSize.Y + 8)
end)

FN.addLogEntry = function(actor, cmdStr, targetStr)
	local line = string.format("[%s] %s -> %s (%s)", os.date("%H:%M:%S"), tostring(actor), tostring(cmdStr), tostring(targetStr ~= "" and targetStr or "الكل"))
	local row = Instance.new("TextLabel", lwList)
	row.Size = UDim2.new(1, -6, 0, 26)
	row.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
	row.Text = "  " .. line
	row.TextColor3 = Color3.fromRGB(240, 240, 245)
	row.Font = Enum.Font.GothamMedium
	row.TextSize = 11
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextTruncate = Enum.TextTruncate.AtEnd
	row.ZIndex = 30
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
end

local cmdsWin = Instance.new("Frame", gui)
cmdsWin.Size = UDim2.new(0, 355, 0, 310)
cmdsWin.AnchorPoint = Vector2.new(0.5, 0.5)
cmdsWin.Position = UDim2.new(0.5, 0, 0.5, 0)
cmdsWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
cmdsWin.Visible = false
cmdsWin.ZIndex = 26
Instance.new("UICorner", cmdsWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", cmdsWin).Color = Color3.fromRGB(255, 110, 180)
FN.makeDraggable(cmdsWin, cmdsWin)
UI.cmdsWin = cmdsWin

local cwTitle = Instance.new("TextLabel", cmdsWin)
cwTitle.Size = UDim2.new(1, -40, 0, 32)
cwTitle.Position = UDim2.new(0, 14, 0, 4)
cwTitle.BackgroundTransparency = 1
cwTitle.Text = "📓 دفتر الأوامر، الذكاء الاصطناعي، والألعاب"
cwTitle.TextColor3 = Color3.fromRGB(255, 209, 102)
cwTitle.Font = Enum.Font.GothamBold
cwTitle.TextSize = 13
cwTitle.TextXAlignment = Enum.TextXAlignment.Left
cwTitle.ZIndex = 27

local cwClose = Instance.new("TextButton", cmdsWin)
cwClose.Size = UDim2.new(0, 28, 0, 28)
cwClose.Position = UDim2.new(1, -32, 0, 6)
cwClose.BackgroundTransparency = 1
cwClose.Text = "✕"
cwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
cwClose.Font = Enum.Font.GothamBold
cwClose.TextSize = 15
cwClose.ZIndex = 27
cwClose.MouseButton1Click:Connect(function() FN.playClickSound() cmdsWin.Visible = false end)

local cwList = Instance.new("ScrollingFrame", cmdsWin)
cwList.Position = UDim2.new(0, 10, 0, 40)
cwList.Size = UDim2.new(1, -20, 1, -48)
cwList.BackgroundTransparency = 1
cwList.BorderSizePixel = 0
cwList.ScrollBarThickness = 4
cwList.CanvasSize = UDim2.new(0, 0, 0, 0)
cwList.ZIndex = 27
local cwLayout = Instance.new("UIListLayout", cwList)
cwLayout.Padding = UDim.new(0, 6)
cwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	cwList.CanvasSize = UDim2.new(0, 0, 0, cwLayout.AbsoluteContentSize.Y + 10)
end)

local COMMANDS_DATA = {
	{ cmd = "/ai سؤالك", put = "/ai ", desc = "🤖 [للجميع] سؤال الذكاء الاصطناعي في الشات العام", dev = false },
	{ cmd = "/partner اسم | /unpartner", put = "/partner ", desc = "💞 [للجميع] طلب شراكة / توأمة مع لاعب في السيرفر", dev = false },
	{ cmd = "/dice", put = "/dice", desc = "🎲 [للجميع] رمي نرد عشوائي من 1 إلى 6", dev = false },
	{ cmd = "/rps", put = "/rps", desc = "✂️ [للجميع] لعبة حجر ورقة مقص في الشات", dev = false },
	{ cmd = "/quiz", put = "/quiz", desc = "🧠 [للجميع] طرح سؤال ثقافي سريع بالشات", dev = false },
	{ cmd = "/pin النص | /unpin", put = "/pin ", desc = "📌 [إدارة] تثبيت رسالة مهمة أعلى الشات أو إزالتها", dev = false },
	{ cmd = "/logs", put = "/logs", desc = "📜 [مطور] فتح سجل مراقبة أوامر الإدارة", dev = true },
	{ cmd = "/tag اسم لقب | /untag اسم", put = "/tag ", desc = "🏷️ [مطور] وضع لقب مضحك للاعب في الشات أو إزالته", dev = true },
	{ cmd = "/givedev اسم | /removedev اسم", put = "/givedev ", desc = "⚡ [مطور] منح أو سحب رتبة مطور مؤقت", dev = true },
	{ cmd = "/giveadmin اسم | /removeadmin اسم", put = "/giveadmin ", desc = "👑 [مطور] منح أو سحب رتبة أدمن مؤقتة", dev = true },
	{ cmd = "/ban اسم سبب | /unban اسم", put = "/ban ", desc = "🔨 [مطور] حظر دائم للاعب أو فك الحظر", dev = true },
	{ cmd = "/kick اسم رسالة", put = "/kick ", desc = "🚪 [مطور] طرد اللاعب من السيرفر نهائياً", dev = true },
	{ cmd = "/say اسم رسالة", put = "/say ", desc = "💬 [مطور] إرسال رسالة وهمية باسم أي لاعب", dev = true },
	{ cmd = "/global نص الإعلان", put = "/global ", desc = "🌍 [مطور] إرسال إعلان ملكي في كل السيرفرات", dev = true },
	{ cmd = "/slowmode ثواني", put = "/slowmode ", desc = "⏳ [مطور] وضع كولداون للرسائل (1.5 افتراضي)", dev = true },
	{ cmd = "/jumpscare اسم", put = "/jumpscare ", desc = "👻 [مطور] إظهار فزعة وصوت مرعب للاعب", dev = true },
	{ cmd = "/jail اسم | /unjail اسم", put = "/jail ", desc = "⛓️ [مطور] سجن اللاعب داخل قفص زجاجي أو فكه", dev = true },
	{ cmd = "/nuke اسم", put = "/nuke ", desc = "☢️ [مطور] تفجير ضوئي حول اللاعب وطيرانه", dev = true },
	{ cmd = "/fling اسم | /spin اسم", put = "/fling ", desc = "🌪️ [مطور] قذف اللاعب أو تدويره بسرعة", dev = true },
	{ cmd = "/speed اسم رقم | /jumpower اسم رقم", put = "/speed ", desc = "⚡ [مطور] تغيير سرعة أو قفزة اللاعب", dev = true },
	{ cmd = "/blind اسم | /unblind اسم", put = "/blind ", desc = "🕶️ [مطور] تعمية شاشة اللاعب أو إعادتها", dev = true },
	{ cmd = "/kill اسم", put = "/kill ", desc = "💀 [إدارة] قتل شخصية اللاعب عن بُعد", dev = false },
	{ cmd = "/alert اسم رسالة", put = "/alert ", desc = "🚨 [إدارة] إظهار تحذير وسط شاشة اللاعب", dev = false },
	{ cmd = "/warn اسم سبب", put = "/warn ", desc = "⚠️ [إدارة] توجيه إنذار رسمي للاعب بالشات", dev = false },
	{ cmd = "/bring اسم | /tp اسم", put = "/bring ", desc = "🧲 [إدارة] سحب اللاعب إليك أو الانتقال إليه", dev = false },
	{ cmd = "/freeze اسم | /unfreeze اسم", put = "/freeze ", desc = "🧊 [إدارة] تجميد أو فك تجميد حركة اللاعب", dev = false },
	{ cmd = "/freezechat اسم | /unfreezechat اسم", put = "/freezechat ", desc = "❄️ [إدارة] تجميد أو فك تجميد شات اللاعب", dev = false },
	{ cmd = "/mute اسم | /unmute اسم", put = "/mute ", desc = "🔇 [إدارة] كتم أو فك الكتم عن اللاعب", dev = false },
	{ cmd = "/kickchat اسم", put = "/kickchat ", desc = "👢 [إدارة] إغلاق واجهة الشات عند اللاعب", dev = false },
	{ cmd = "/2pac نص الإعلان", put = "/2pac ", desc = "📢 [إدارة] إعلان ملكي أعلى الشاشة للسيرفر", dev = false },
	{ cmd = "/lock | /unlock | /clear", put = "/lock", desc = "🔒 [إدارة] قفل/فتح الشات أو مسح الرسائل", dev = false }
}
UI.COMMANDS_DATA = COMMANDS_DATA

for _, item in ipairs(COMMANDS_DATA) do
	local row = Instance.new("TextButton", cwList)
	row.Size = UDim2.new(1, -6, 0, 50)
	row.BackgroundColor3 = item.dev and Color3.fromRGB(34, 28, 46) or Color3.fromRGB(28, 32, 44)
	row.Text = ""
	row.ZIndex = 28
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)
	local rStroke = Instance.new("UIStroke", row)
	rStroke.Color = item.dev and Color3.fromRGB(199, 125, 255) or Color3.fromRGB(100, 210, 255)
	rStroke.Transparency = 0.55

	local cLbl = Instance.new("TextLabel", row)
	cLbl.Size = UDim2.new(1, -16, 0, 20)
	cLbl.Position = UDim2.new(0, 10, 0, 4)
	cLbl.BackgroundTransparency = 1
	cLbl.Text = item.cmd
	cLbl.TextColor3 = item.dev and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(100, 210, 255)
	cLbl.Font = Enum.Font.GothamBold
	cLbl.TextSize = 13
	cLbl.TextXAlignment = Enum.TextXAlignment.Left
	cLbl.ZIndex = 29

	local dLbl = Instance.new("TextLabel", row)
	dLbl.Size = UDim2.new(1, -16, 0, 18)
	dLbl.Position = UDim2.new(0, 10, 0, 26)
	dLbl.BackgroundTransparency = 1
	dLbl.Text = item.desc
	dLbl.TextColor3 = Color3.fromRGB(220, 225, 240)
	dLbl.Font = Enum.Font.GothamMedium
	dLbl.TextSize = 11.5
	dLbl.TextXAlignment = Enum.TextXAlignment.Left
	dLbl.ZIndex = 29

	row.MouseButton1Click:Connect(function()
		FN.playClickSound()
		FN.switchMainPage(pageChat, navChatBtn)
		if UI.input then
			UI.input.Text = item.put
			cmdsWin.Visible = false
			UI.input:CaptureFocus()
		end
	end)
end
local autoFrame = Instance.new("ScrollingFrame", pageChat)
autoFrame.Size = UDim2.new(1, -18, 0, 74)
autoFrame.Position = UDim2.new(0, 9, 1, -112)
autoFrame.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
autoFrame.BorderSizePixel = 0
autoFrame.ScrollBarThickness = 2
autoFrame.Visible = false
autoFrame.ZIndex = 23
Instance.new("UICorner", autoFrame).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", autoFrame).Color = Color3.fromRGB(100, 210, 255)
UI.autoFrame = autoFrame
local acLayout = Instance.new("UIListLayout", autoFrame)
acLayout.Padding = UDim.new(0, 2)
acLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	autoFrame.CanvasSize = UDim2.new(0, 0, 0, acLayout.AbsoluteContentSize.Y + 4)
end)

local messages = Instance.new("ScrollingFrame", pageChat)
messages.Position = UDim2.new(0, 8, 0, 2)
messages.Size = UDim2.new(1, -16, 1, -48)
messages.BackgroundTransparency = 1
messages.BorderSizePixel = 0
messages.ScrollBarThickness = 3
messages.ScrollBarImageColor3 = Color3.fromRGB(100, 210, 255)
messages.CanvasSize = UDim2.new(0, 0, 0, 0)

FN.refreshChatBounds = function()
	local topY = 2
	if miniPlayerBar.Visible and pinBar.Visible then
		miniPlayerBar.Position = UDim2.new(0, 8, 0, 1)
		pinBar.Position = UDim2.new(0, 8, 0, 23)
		topY = 44
	elseif miniPlayerBar.Visible then
		miniPlayerBar.Position = UDim2.new(0, 8, 0, 1)
		topY = 23
	elseif pinBar.Visible then
		pinBar.Position = UDim2.new(0, 8, 0, 1)
		topY = 22
	end
	local botOff = STATE.replyingToData and 62 or 45
	messages.Position = UDim2.new(0, 8, 0, topY)
	messages.Size = UDim2.new(1, -16, 1, -(topY + botOff))
end

local layout = Instance.new("UIListLayout", messages)
layout.Padding = UDim.new(0, 2)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	messages.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 6)
	messages.CanvasPosition = Vector2.new(0, messages.CanvasSize.Y.Offset)
end)

local typingLbl = Instance.new("TextLabel", pageChat)
typingLbl.Position = UDim2.new(0, 12, 1, -43)
typingLbl.Size = UDim2.new(1, -24, 0, 11)
typingLbl.BackgroundTransparency = 1
typingLbl.Text = ""
typingLbl.TextColor3 = Color3.fromRGB(140, 215, 255)
typingLbl.Font = Enum.Font.GothamMedium
typingLbl.TextSize = 9
typingLbl.TextXAlignment = Enum.TextXAlignment.Left
typingLbl.ZIndex = 8
UI.typingLbl = typingLbl

local replyBar = Instance.new("Frame", pageChat)
replyBar.Position = UDim2.new(0, 8, 1, -60)
replyBar.Size = UDim2.new(1, -16, 0, 15)
replyBar.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
replyBar.Visible = false
replyBar.ZIndex = 6
Instance.new("UICorner", replyBar).CornerRadius = UDim.new(0, 5)
UI.replyBar = replyBar

local replyLabel = Instance.new("TextLabel", replyBar)
replyLabel.Size = UDim2.new(1, -20, 1, 0)
replyLabel.Position = UDim2.new(0, 6, 0, 0)
replyLabel.BackgroundTransparency = 1
replyLabel.TextColor3 = Color3.fromRGB(255, 209, 102)
replyLabel.Font = Enum.Font.Gotham
replyLabel.TextSize = 9
replyLabel.TextXAlignment = Enum.TextXAlignment.Left
replyLabel.TextTruncate = Enum.TextTruncate.AtEnd
replyLabel.ZIndex = 7

local cancelReplyBtn = Instance.new("TextButton", replyBar)
cancelReplyBtn.Size = UDim2.new(0, 16, 1, 0)
cancelReplyBtn.Position = UDim2.new(1, -16, 0, 0)
cancelReplyBtn.BackgroundTransparency = 1
cancelReplyBtn.Text = "✕"
cancelReplyBtn.TextColor3 = Color3.fromRGB(255, 107, 107)
cancelReplyBtn.Font = Enum.Font.GothamBold
cancelReplyBtn.TextSize = 10
cancelReplyBtn.ZIndex = 7
cancelReplyBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	STATE.replyingToData = nil
	replyBar.Visible = false
	FN.refreshChatBounds()
end)

UI.reactionCounters = {}

FN.addMessageToUI = function(senderName, text, colorHex, roleType, senderUserId, avatarImgId, replyQuote, rawUsername, msgUniqueId, msgTimestamp)
	local cleanName = tostring(senderName or ""):gsub("<", ""):gsub(">", "")
	local cleanText = tostring(text or ""):gsub("<", ""):gsub(">", "")
	local isMentioned = string.find(string.lower(cleanText), "@" .. string.lower(player.Name), 1, true) ~= nil
	local isRoyal = (roleType == "KING" or roleType == "QUEEN")
	local mKey = tostring(msgUniqueId or (tostring(os.time()) .. "_" .. tostring(math.random(100, 999))))

	local holder = Instance.new("Frame", messages)
	holder.Name = "MSG_" .. mKey
	holder.Size = UDim2.new(1, -4, 0, 22)
	holder.BackgroundColor3 = isMentioned and Color3.fromRGB(55, 45, 20) or ((roleType == "DEV") and Color3.fromRGB(16, 17, 24) or (isRoyal and Color3.fromRGB(30, 22, 35) or Color3.fromRGB(22, 25, 34)))
	holder.BackgroundTransparency = (roleType == "DEV" or isRoyal or isMentioned) and 0.25 or 0.96
	holder.BorderSizePixel = 0
	Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 6)

	if roleType == "DEV" or isRoyal or isMentioned then
		local devStroke = Instance.new("UIStroke", holder)
		devStroke.Color = (roleType == "KING" and Color3.fromRGB(255, 215, 0)) or (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or (isMentioned and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(255, 255, 255))
		devStroke.Thickness = 1
	end

	local avatarImg = Instance.new("ImageButton", holder)
	avatarImg.Size = UDim2.new(0, 19, 0, 19)
	avatarImg.Position = UDim2.new(0, 3, 0, 1.5)
	avatarImg.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
	avatarImg.BorderSizePixel = 0
	avatarImg.ZIndex = 4
	Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

	if avatarImgId and tostring(avatarImgId) ~= "" then
		avatarImg.Image = "rbxthumb://type=Asset&id=" .. tostring(avatarImgId) .. "&w=150&h=150"
	elseif senderUserId and tonumber(senderUserId) then
		avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(senderUserId) .. "&w=150&h=150"
	else
		avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
	end

	avatarImg.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if senderUserId and tostring(senderUserId) ~= tostring(player.UserId) then
			FN.openUserProfileCard(senderUserId, rawUsername or cleanName, cleanName, avatarImgId)
		else
			profileWin.Visible = true
		end
	end)

	local namePrefix = (roleType == "DEV" and '<font color="#ffd166"><b>⚡ ' .. cleanName .. ':</b></font> ') or (roleType == "KING" and '<font color="#ffd700"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "QUEEN" and '<font color="#ff6eb4"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "ADMIN" and '<font color="#ffd166"><b>🛡️ ' .. cleanName .. ':</b></font> ') or ('<font color="' .. (colorHex or "#ffd166") .. '"><b>' .. cleanName .. ':</b></font> ')

	local yOffset = 2
	if replyQuote and tostring(replyQuote) ~= "" then
		local qLbl = Instance.new("TextLabel", holder)
		qLbl.Size = UDim2.new(1, -28, 0, 11)
		qLbl.Position = UDim2.new(0, 25, 0, 1)
		qLbl.BackgroundTransparency = 1
		qLbl.Text = "╭ ↩️ " .. tostring(replyQuote):gsub("<", ""):gsub(">", "")
		qLbl.TextColor3 = Color3.fromRGB(175, 185, 205)
		qLbl.Font = Enum.Font.Gotham
		qLbl.TextSize = 8.5
		qLbl.TextXAlignment = Enum.TextXAlignment.Left
		qLbl.TextTruncate = Enum.TextTruncate.AtEnd
		yOffset = 12
	end

	local label = Instance.new("TextLabel", holder)
	label.Size = UDim2.new(1, -28, 0, 18)
	label.Position = UDim2.new(0, 25, 0, yOffset)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12.5

	label.Text = namePrefix .. '<font color="#ffffff">' .. cleanText .. '</font>'
	local charsPerLine = IS_MOBILE and 34 or 42
	local lines = math.max(1, math.ceil((#cleanName + #cleanText + 3) / charsPerLine))
	local textH = lines * 16
	label.Size = UDim2.new(1, -28, 0, textH)
	local baseH = math.max(22, yOffset + textH + 2)

	local reactBar = Instance.new("Frame", holder)
	reactBar.Size = UDim2.new(1, -28, 0, 16)
	reactBar.Position = UDim2.new(0, 25, 0, baseH)
	reactBar.BackgroundTransparency = 1
	reactBar.Visible = false
	reactBar.ZIndex = 6
	local rbLayout = Instance.new("UIListLayout", reactBar)
	rbLayout.FillDirection = Enum.FillDirection.Horizontal
	rbLayout.Padding = UDim.new(0, 3)

	local barExpanded = false
	local function updateHolderHeight()
		local hasReactions = false
		if UI.reactionCounters[mKey] then
			for _, ent in pairs(UI.reactionCounters[mKey]) do
				if type(ent) == "table" and ent.count > 0 then hasReactions = true break end
			end
		end
		reactBar.Visible = (barExpanded or hasReactions)
		holder.Size = UDim2.new(1, -4, 0, reactBar.Visible and (baseH + 18) or baseH)
	end

	UI.reactionCounters[mKey] = { refresh = updateHolderHeight }
	for _, emo in ipairs({ "❤️", "😂", "🔥", "👑" }) do
		local rBtn = Instance.new("TextButton", reactBar)
		rBtn.Size = UDim2.new(0, 28, 0, 14)
		rBtn.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
		rBtn.BackgroundTransparency = 0.3
		rBtn.Text = emo .. " 0"
		rBtn.TextColor3 = Color3.fromRGB(215, 220, 235)
		rBtn.Font = Enum.Font.GothamBold
		rBtn.TextSize = 8.5
		rBtn.ZIndex = 7
		Instance.new("UICorner", rBtn).CornerRadius = UDim.new(0, 4)
		UI.reactionCounters[mKey][emo] = { count = 0, btn = rBtn }

		rBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			local entry = UI.reactionCounters[mKey] and UI.reactionCounters[mKey][emo]
			if entry then
				entry.count = entry.count + 1
				entry.btn.Text = emo .. " " .. tostring(entry.count)
				entry.btn.TextColor3 = Color3.fromRGB(255, 209, 102)
			end
			updateHolderHeight()
			if FN.sendReactionSignal then FN.sendReactionSignal(mKey, emo) end
		end)
	end

	local replyMiniBtn = Instance.new("TextButton", reactBar)
	replyMiniBtn.Size = UDim2.new(0, 26, 0, 14)
	replyMiniBtn.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
	replyMiniBtn.BackgroundTransparency = 0.3
	replyMiniBtn.Text = "↩️"
	replyMiniBtn.TextSize = 9
	replyMiniBtn.ZIndex = 7
	Instance.new("UICorner", replyMiniBtn).CornerRadius = UDim.new(0, 4)
	replyMiniBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if cleanText ~= "" then
			STATE.replyingToData = { sender = cleanName, text = cleanText }
			replyLabel.Text = "↩️ رد على " .. cleanName .. ": " .. cleanText
			replyBar.Visible = true
			FN.refreshChatBounds()
		end
	end)

	local copyMiniBtn = Instance.new("TextButton", reactBar)
	copyMiniBtn.Size = UDim2.new(0, 26, 0, 14)
	copyMiniBtn.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
	copyMiniBtn.BackgroundTransparency = 0.3
	copyMiniBtn.Text = "📋"
	copyMiniBtn.TextSize = 9
	copyMiniBtn.ZIndex = 7
	Instance.new("UICorner", copyMiniBtn).CornerRadius = UDim.new(0, 4)
	copyMiniBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if setclipboard and cleanText ~= "" then
			pcall(function() setclipboard(cleanText) end)
			FN.showNiceToast("📋 تم نسخ الرسالة!", Color3.fromRGB(100, 210, 255))
		end
	end)

	local tapBtn = Instance.new("TextButton", holder)
	tapBtn.Size = UDim2.new(1, -26, 0, baseH)
	tapBtn.Position = UDim2.new(0, 24, 0, 0)
	tapBtn.BackgroundTransparency = 1
	tapBtn.Text = ""
	tapBtn.ZIndex = 3
	tapBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.lastTouchTick = tick()
		barExpanded = not barExpanded
		updateHolderHeight()
	end)

	holder.Size = UDim2.new(1, -4, 0, baseH)
end

FN.clearAllChatMessages = function()
	for _, child in ipairs(messages:GetChildren()) do
		if child:IsA("TextButton") or child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
	end
end

local blindFrame = Instance.new("Frame", gui)
blindFrame.Size = UDim2.new(1, 0, 1, 0)
blindFrame.BackgroundColor3 = Color3.new(0, 0, 0)
blindFrame.Visible = false
blindFrame.ZIndex = 99
UI.blindFrame = blindFrame

local scareFrame = Instance.new("Frame", gui)
scareFrame.Size = UDim2.new(1, 0, 1, 0)
scareFrame.BackgroundColor3 = Color3.new(0, 0, 0)
scareFrame.Visible = false
scareFrame.ZIndex = 100
UI.scareFrame = scareFrame
local scareImg = Instance.new("ImageLabel", scareFrame)
scareImg.Size = UDim2.new(1, 0, 1, 0)
scareImg.BackgroundTransparency = 1
scareImg.Image = "rbxassetid://133296676"
scareImg.ZIndex = 101

local input = Instance.new("TextBox", pageChat)
input.Position = UDim2.new(0, 8, 1, -30)
input.Size = UDim2.new(1, -76, 0, 25)
input.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
input.TextColor3 = Color3.new(1, 1, 1)
input.PlaceholderText = "اكتب رسالتك أو /ai ..."
input.PlaceholderColor3 = Color3.fromRGB(150, 155, 170)
input.ClearTextOnFocus = false
input.Text = ""
input.Font = Enum.Font.GothamBold
input.TextSize = 11
input.ZIndex = 8
Instance.new("UICorner", input).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", input).Color = Color3.fromRGB(60, 70, 95)
UI.input = input

local send = Instance.new("TextButton", pageChat)
send.Position = UDim2.new(1, -64, 1, -30)
send.Size = UDim2.new(0, 44, 0, 25)
send.BackgroundColor3 = Color3.fromRGB(0, 180, 216)
send.TextColor3 = Color3.new(1, 1, 1)
send.Font = Enum.Font.GothamBold
send.TextSize = 11
send.Text = "إرسال"
send.ZIndex = 12
Instance.new("UICorner", send).CornerRadius = UDim.new(0, 8)
UI.send = send
UI.mutedUsers = {}

FN.fastGetJson = function(url)
	local ok, raw = pcall(function() return game:HttpGet(url, true) end)
	if ok and raw and raw ~= "" and raw ~= "null" then
		local decOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
		if decOk then return data end
	end
	return nil
end

FN.pushToFirebase = function(msgText, targetUserId, colorHex, cmdType, cmdTarget, replyQuote, isGlobal, customSenderName, customDisplay, customMsgKey)
	if not STATE.idToken then return end
	local serverChannel = isGlobal and "GLOBAL_STREAM_CHANNEL" or ((game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId)))
	local postUrl = DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken
	local payload = {
		senderId = tostring(player.UserId),
		senderName = customSenderName or player.Name,
		displayName = customDisplay or player.DisplayName,
		text = msgText or "",
		targetId = targetUserId and tostring(targetUserId) or "ALL",
		colorHex = colorHex or "#ffd166",
		avatarId = STATE.customAvatarId,
		replyQuote = replyQuote or "",
		cmdType = cmdType or "MSG",
		cmdTarget = cmdTarget or "",
		msgKey = customMsgKey or "",
		level = STATE.level,
		clanTag = STATE.clanTag,
		partnerName = STATE.partnerName,
		time = os.time()
	}
	task.spawn(function()
		local res = FN.sendRequest(postUrl, "POST", payload)
		if res and res.name then STATE.seenMsgIds[res.name] = true end
	end)
end

FN.sendReactionSignal = function(mKey, emo)
	FN.pushToFirebase(emo, nil, "#ffd166", "REACT", mKey, "", false)
end

UI.QUIZ_QUESTIONS = {
	{ q = "ما هي عاصمة العراق؟", a = "بغداد" },
	{ q = "كم عدد ألوان قوس قزح؟", a = "7" },
	{ q = "ما هو أسرع حيوان بري في العالم؟", a = "الفهد" },
	{ q = "كم عدد كواكب المجموعة الشمسية؟", a = "8" },
	{ q = "ما هي أكبر قارة في العالم؟", a = "آسيا" }
}
STATE.activeQuizAnswer = nil

local lastTypingPush = 0
UI.input:GetPropertyChangedSignal("Text"):Connect(function()
	STATE.lastTouchTick = tick()
	local txt = tostring(UI.input.Text or "")
	if #txt > 0 and (tick() - lastTypingPush) > 3 and STATE.idToken then
		lastTypingPush = tick()
		local sChan = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))
		task.spawn(function()
			FN.sendRequest(DB_URL .. "/servers/" .. sChan .. "/typing/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", {
				name = player.DisplayName,
				time = os.time()
			})
		end)
	end

	for _, c in ipairs(UI.autoFrame:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	if string.sub(txt, 1, 1) == "/" and #txt >= 1 and not string.find(txt, " ") then
		local q = string.lower(txt)
		local hits = 0
		for _, item in ipairs(UI.COMMANDS_DATA) do
			if string.find(string.lower(item.put), q, 1, true) == 1 then
				hits = hits + 1
				local btn = Instance.new("TextButton", UI.autoFrame)
				btn.Size = UDim2.new(1, -6, 0, 22)
				btn.BackgroundColor3 = Color3.fromRGB(34, 38, 52)
				btn.Text = "  " .. item.put .. "  (" .. item.desc .. ")"
				btn.TextColor3 = Color3.fromRGB(255, 209, 102)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 10.5
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.TextTruncate = Enum.TextTruncate.AtEnd
				btn.ZIndex = 24
				Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
				btn.MouseButton1Click:Connect(function()
					FN.playClickSound()
					UI.input.Text = item.put
					UI.autoFrame.Visible = false
					UI.input:CaptureFocus()
				end)
			end
		end
		UI.autoFrame.Visible = (hits > 0)
	elseif string.match(txt, "@(%S*)$") then
		local prefix, q = string.match(txt, "^(.*)@(%S*)$")
		q = string.lower(q or "")
		local hits = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if q == "" or string.find(string.lower(p.Name), q, 1, true) then
				hits = hits + 1
				local btn = Instance.new("TextButton", UI.autoFrame)
				btn.Size = UDim2.new(1, -6, 0, 22)
				btn.BackgroundColor3 = Color3.fromRGB(34, 38, 52)
				btn.Text = "  @" .. p.Name .. " (" .. p.DisplayName .. ")"
				btn.TextColor3 = Color3.fromRGB(100, 210, 255)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 11
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.ZIndex = 24
				Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
				btn.MouseButton1Click:Connect(function()
					FN.playClickSound()
					UI.input.Text = prefix .. "@" .. p.Name .. " "
					UI.autoFrame.Visible = false
					UI.input:CaptureFocus()
				end)
			end
		end
		UI.autoFrame.Visible = (hits > 0)
	else
		UI.autoFrame.Visible = false
	end
end)

FN.addPlayerXpAndCoins = function(xpAmt, coinAmt)
	STATE.xp = STATE.xp + (xpAmt or 15)
	STATE.coins = STATE.coins + (coinAmt or 5)
	local reqXp = STATE.level * 100
	if STATE.xp >= reqXp then
		STATE.xp = STATE.xp - reqXp
		STATE.level = STATE.level + 1
		STATE.coins = STATE.coins + 25
		FN.showNiceToast("🎉 ارتفع مستواك إلى Lv." .. tostring(STATE.level) .. " (+25 🪙)!", Color3.fromRGB(255, 215, 0))
	end
	if UI.roleInfoLbl then
		UI.roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name) .. " | Lv." .. tostring(STATE.level) .. " | 🪙" .. tostring(STATE.coins) .. "\n❤️ الإعجابات: " .. tostring(STATE.likesCount) .. " | 🛡️ الكلان: " .. (STATE.clanTag ~= "" and STATE.clanTag or "بدون")
	end
	FN.updateTopStatsLabel()
	FN.saveLocalSettings()
end
FN.handleSlashCommand = function(msg, myRole, isStaff, isDev)
	local lowerMsg = string.lower(msg)
	if string.sub(lowerMsg, 1, 4) == "/ai " then
		local q = string.sub(msg, 5)
		if q:gsub("%s", "") ~= "" then
			FN.addMessageToUI("🧠 سؤال لـ AI", q, "#64d2ff", myRole, player.UserId, STATE.customAvatarId)
			FN.pushToFirebase("🧠 سؤال لـ AI: " .. q, nil, "#64d2ff", "MSG", "", "", false)
			FN.ask2pacAI(q, function(aiReply)
				FN.addMessageToUI("🤖 2pac AI", aiReply, "#00e6c8", "DEV")
				FN.pushToFirebase(aiReply, nil, "#00e6c8", "MSG", "", "", false, "2pac AI", "🤖 2pac AI")
			end)
		end
		return
	elseif string.sub(lowerMsg, 1, 9) == "/partner " then
		local t = string.sub(msg, 10):gsub("%s", "")
		if t ~= "" then
			FN.showNiceToast("💞 تم إرسال طلب شراكة إلى: " .. t, Color3.fromRGB(255, 110, 180))
			FN.pushToFirebase(player.DisplayName, nil, "#ff6eb4", "PARTNER_REQ", t, "", false)
		end
		return
	elseif lowerMsg == "/unpartner" then
		STATE.partnerName = ""
		STATE.partnerUserId = ""
		FN.saveLocalSettings()
		FN.showNiceToast("💔 تم إلغاء الشراكة", Color3.fromRGB(255, 107, 107))
		return
	elseif lowerMsg == "/dice" then
		STATE.dailyGamePlayed = true
		if FN.refreshQuestsUI then FN.refreshQuestsUI() end
		local num = math.random(1, 6)
		local resTxt = "🎲 رمى " .. player.DisplayName .. " النرد وحصل على: (" .. tostring(num) .. ")!"
		FN.addMessageToUI("🎮 ألعاب 2pac", resTxt, "#06d6a0", "DEV")
		FN.pushToFirebase(resTxt, nil, "#06d6a0", "MSG", "", "", false, "2pac chat", "🎮 ألعاب 2pac")
		FN.addPlayerXpAndCoins(15, 5)
		return
	elseif lowerMsg == "/rps" then
		STATE.dailyGamePlayed = true
		if FN.refreshQuestsUI then FN.refreshQuestsUI() end
		local choices = { "حجر 🪨", "ورقة 📄", "مقص ✂️" }
		local pick = choices[math.random(1, #choices)]
		local resTxt = "✂️ اختار " .. player.DisplayName .. " في حجر ورقة مقص: (" .. pick .. ")!"
		FN.addMessageToUI("🎮 ألعاب 2pac", resTxt, "#ffd166", "DEV")
		FN.pushToFirebase(resTxt, nil, "#ffd166", "MSG", "", "", false, "2pac chat", "🎮 ألعاب 2pac")
		FN.addPlayerXpAndCoins(15, 5)
		return
	elseif lowerMsg == "/quiz" then
		local item = UI.QUIZ_QUESTIONS[math.random(1, #UI.QUIZ_QUESTIONS)]
		STATE.activeQuizAnswer = item.a
		local qTxt = "🧠 سؤال سريع: " .. item.q .. " (اكتب الإجابة بالشات!)"
		FN.addMessageToUI("🎮 مسابقة 2pac", qTxt, "#64d2ff", "DEV")
		FN.pushToFirebase(qTxt, nil, "#64d2ff", "QUIZ_Q", item.a, "", false, "2pac chat", "🎮 مسابقة 2pac")
		return
	end

	if not isStaff then FN.addMessageToUI("2pac chat", "الأوامر للإدارة فقط!", "#ff6b6b") return end

	if string.sub(lowerMsg, 1, 5) == "/pin " then
		local pTxt = string.sub(msg, 6)
		if pTxt:gsub("%s", "") ~= "" then
			STATE.pinnedText = pTxt
			UI.pinLbl.Text = "📌 مثبت: " .. pTxt
			UI.pinBar.Visible = true
			FN.refreshChatBounds()
			FN.pushToFirebase(pTxt, nil, "#ffd166", "PIN", "", "", false)
		end
	elseif lowerMsg == "/unpin" then
		STATE.pinnedText = ""
		UI.pinBar.Visible = false
		FN.refreshChatBounds()
		FN.pushToFirebase("", nil, "#ffd166", "UNPIN", "", "", false)
	elseif lowerMsg == "/logs" and isDev then
		if FN.closeAllPopups then FN.closeAllPopups(UI.logsWin) end
		UI.logsWin.Visible = true
	elseif string.sub(lowerMsg, 1, 5) == "/tag " and isDev then
		local t, tagW = string.match(string.sub(msg, 6), "^(%S+)%s+(.+)$")
		if t and tagW and not isOwner(t) then
			customChatTags[string.lower(t)] = tagW
			FN.addMessageToUI("2pac chat", "🏷️ تم وضع لقب [" .. tagW .. "] لـ: " .. t, "#ffd166")
			FN.pushToFirebase(tagW, nil, "#ffd166", "SETTAG", t, "", true)
		end
	elseif string.sub(lowerMsg, 1, 7) == "/untag " and isDev then
		local t = string.sub(msg, 8):gsub("%s", "")
		if t ~= "" then
			customChatTags[string.lower(t)] = nil
			FN.pushToFirebase("", nil, "#06d6a0", "UNTAG", t, "", true)
		end
	elseif string.sub(lowerMsg, 1, 6) == "/2pac " then
		local a = string.sub(msg, 7)
		if a:gsub("%s", "") ~= "" then
			FN.showCenterAnnouncement(formatRoleName(player.DisplayName, myRole, player.Name, STATE.level, STATE.clanTag, STATE.partnerName), myRole, a)
			FN.pushToFirebase(a, nil, "#ffffff", "ANNOUNCE", "", "", false)
		end
	elseif string.sub(lowerMsg, 1, 8) == "/global " and isDev then
		local a = string.sub(msg, 9)
		if a:gsub("%s", "") ~= "" then
			FN.showCenterAnnouncement(formatRoleName(player.DisplayName, myRole, player.Name, STATE.level, STATE.clanTag, STATE.partnerName), myRole, a)
			FN.pushToFirebase(a, nil, "#ffffff", "GLOBAL_ANNOUNCE", "", "", true)
		end
	elseif string.sub(lowerMsg, 1, 10) == "/slowmode " and isDev then
		STATE.slowModeSeconds = math.max(0, tonumber(string.sub(msg, 11):gsub("%s", "")) or 1.5)
		FN.pushToFirebase(tostring(STATE.slowModeSeconds), nil, "#ffd166", "SLOWMODE", "", "", false)
	elseif lowerMsg == "/clear" then
		FN.clearAllChatMessages()
		FN.pushToFirebase("", nil, "#ffd166", "CLEAR", "", "", false)
	elseif lowerMsg == "/lock" then
		STATE.chatLocked = true
		FN.pushToFirebase("", nil, "#ff6b6b", "LOCK", "", "", false)
	elseif lowerMsg == "/unlock" then
		STATE.chatLocked = false
		FN.pushToFirebase("", nil, "#06d6a0", "UNLOCK", "", "", false)
	elseif string.sub(lowerMsg, 1, 4) == "/tp " then
		local t = string.lower(string.sub(msg, 5):gsub("%s", ""))
		for _, p in ipairs(Players:GetPlayers()) do
			if string.find(string.lower(p.Name), t, 1, true) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
				player.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
				return
			end
		end
	elseif string.sub(lowerMsg, 1, 7) == "/bring " then FN.pushToFirebase("", nil, "#ffd166", "BRING", string.sub(msg, 8):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 6) == "/kick " and isDev then
		local t, r = string.match(string.sub(msg, 7), "^(%S+)%s*(.*)$")
		if t then FN.pushToFirebase(r ~= "" and r or "تم طردك من قبل المطور", nil, "#ff6b6b", "KICK", t, "", false) end
	elseif string.sub(lowerMsg, 1, 5) == "/ban " and isDev then
		local t, r = string.match(string.sub(msg, 6), "^(%S+)%s*(.*)$")
		if t and not isOwner(t) then
			local br = r ~= "" and r or "أنت محظور نهائياً"
			task.spawn(function() FN.sendRequest(DB_URL .. "/banned/" .. string.lower(t) .. ".json?auth=" .. STATE.idToken, "PUT", { reason = br }) end)
			FN.pushToFirebase(br, nil, "#ff4d6d", "KICK", t, "", true)
		end
	elseif string.sub(lowerMsg, 1, 7) == "/unban " and isDev then
		local t = string.sub(msg, 8):gsub("%s", "")
		if t ~= "" then task.spawn(function() FN.sendRequest(DB_URL .. "/banned/" .. string.lower(t) .. ".json?auth=" .. STATE.idToken, "DELETE") end) end
	elseif string.sub(lowerMsg, 1, 6) == "/kill " then FN.pushToFirebase("", nil, "#ff6b6b", "KILL", string.sub(msg, 7):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 7) == "/alert " then
		local t, a = string.match(string.sub(msg, 8), "^(%S+)%s+(.+)$")
		if t and a then FN.pushToFirebase(a, nil, "#ffd166", "ALERT", t, "", false) end
	elseif string.sub(lowerMsg, 1, 6) == "/warn " then
		local t, w = string.match(string.sub(msg, 7), "^(%S+)%s+(.+)$")
		if t and w then FN.pushToFirebase("⚠️ إنذار إلى @" .. t .. ": " .. w, nil, "#ffd166", "MSG", "", "", false, "2pac chat", "⚠️ إنذار الإدارة") end
	elseif string.sub(lowerMsg, 1, 8) == "/freeze " then FN.pushToFirebase("", nil, "#64d2ff", "FREEZE", string.sub(msg, 9):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 10) == "/unfreeze " then FN.pushToFirebase("", nil, "#06d6a0", "UNFREEZE", string.sub(msg, 11):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 12) == "/freezechat " then FN.pushToFirebase("", nil, "#64d2ff", "FREEZECHAT", string.sub(msg, 13):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 14) == "/unfreezechat " then FN.pushToFirebase("", nil, "#06d6a0", "UNFREEZECHAT", string.sub(msg, 15):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 9) == "/givedev " and isDev then
		local t = string.sub(msg, 10):gsub("%s", "")
		tempDevs[string.lower(t)] = true
		FN.pushToFirebase("", nil, "#ffd166", "GIVEDEV", t, "", false)
	elseif string.sub(lowerMsg, 1, 11) == "/removedev " and isDev then
		local t = string.sub(msg, 12):gsub("%s", "")
		if not isOwner(t) then tempDevs[string.lower(t)] = nil FN.pushToFirebase("", nil, "#ff6b6b", "REMOVEDEV", t, "", false) end
	elseif string.sub(lowerMsg, 1, 11) == "/giveadmin " and isDev then
		local t = string.sub(msg, 12):gsub("%s", "")
		tempAdmins[string.lower(t)] = true
		FN.pushToFirebase("", nil, "#ffd166", "GIVEADMIN", t, "", false)
	elseif string.sub(lowerMsg, 1, 13) == "/removeadmin " and isDev then
		local t = string.sub(msg, 14):gsub("%s", "")
		tempAdmins[string.lower(t)] = nil
		FN.pushToFirebase("", nil, "#ff6b6b", "REMOVEADMIN", t, "", false)
	elseif string.sub(lowerMsg, 1, 5) == "/say " and isDev then
		local fn, ft = string.match(string.sub(msg, 6), "^(%S+)%s+(.+)$")
		if fn and ft then
			FN.addMessageToUI(fn, ft, "#64d2ff", "USER", 1, "", "", fn)
			FN.pushToFirebase(ft, nil, "#64d2ff", "MSG", "", "", false, fn, fn)
		end
	elseif string.sub(lowerMsg, 1, 11) == "/jumpscare " and isDev then FN.pushToFirebase("", nil, "#ff4d6d", "JUMPSCARE", string.sub(msg, 12):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 6) == "/jail " and isDev then FN.pushToFirebase("", nil, "#64d2ff", "JAIL", string.sub(msg, 7):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 8) == "/unjail " and isDev then FN.pushToFirebase("", nil, "#06d6a0", "UNJAIL", string.sub(msg, 9):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 6) == "/nuke " and isDev then FN.pushToFirebase("", nil, "#ff9f1c", "NUKE", string.sub(msg, 7):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 7) == "/fling " and isDev then FN.pushToFirebase("", nil, "#ffd166", "FLING", string.sub(msg, 8):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 6) == "/spin " and isDev then FN.pushToFirebase("", nil, "#c77dff", "SPIN", string.sub(msg, 7):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 7) == "/speed " and isDev then
		local t, v = string.match(string.sub(msg, 8), "^(%S+)%s+(%d+)$")
		if t and v then FN.pushToFirebase(v, nil, "#06d6a0", "SPEED", t, "", false) end
	elseif string.sub(lowerMsg, 1, 10) == "/jumpower " and isDev then
		local t, v = string.match(string.sub(msg, 11), "^(%S+)%s+(%d+)$")
		if t and v then FN.pushToFirebase(v, nil, "#06d6a0", "JUMPPOWER", t, "", false) end
	elseif string.sub(lowerMsg, 1, 7) == "/blind " and isDev then FN.pushToFirebase("", nil, "#ff6b6b", "BLIND", string.sub(msg, 8):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 9) == "/unblind " and isDev then FN.pushToFirebase("", nil, "#06d6a0", "UNBLIND", string.sub(msg, 10):gsub("%s", ""), "", false)
	elseif string.sub(lowerMsg, 1, 6) == "/mute " then
		local t = string.sub(msg, 7):gsub("%s", "")
		UI.mutedUsers[string.lower(t)] = true
		FN.pushToFirebase("", nil, "#ffd166", "MUTE", t, "", false)
	elseif string.sub(lowerMsg, 1, 8) == "/unmute " then
		local t = string.sub(msg, 9):gsub("%s", "")
		UI.mutedUsers[string.lower(t)] = nil
		FN.pushToFirebase("", nil, "#06d6a0", "UNMUTE", t, "", false)
	elseif string.sub(lowerMsg, 1, 10) == "/kickchat " then FN.pushToFirebase("", nil, "#ff6b6b", "KICKCHAT", string.sub(msg, 11):gsub("%s", ""), "", false)
	end
end

local lastSendTick = 0
local function sendMessage()
	STATE.lastTouchTick = tick()
	if tick() - lastSendTick < 0.2 then return end
	local msg = tostring(UI.input.Text or "")
	if msg:gsub("%s", "") == "" then return end
	lastSendTick = tick()
	UI.autoFrame.Visible = false

	if not STATE.idToken then
		FN.showNiceToast("⏳ جاري الاتصال بالسيرفر...", Color3.fromRGB(255, 209, 102))
		return
	end
	local myRole = getRole(player.Name)
	local isStaff = isStaffRole(myRole)
	local isDev = (myRole == "DEV")
	if STATE.myChatFrozen and not isStaff then UI.input.Text = "" return end
	if #msg > 150 and not isStaff then
		FN.showNiceToast("⚠️ الرسالة طويلة جداً (150 حرف كحد أقصى)", Color3.fromRGB(255, 107, 107))
		return
	end

	if string.sub(msg, 1, 1) == "/" then
		UI.input.Text = ""
		FN.handleSlashCommand(msg, myRole, isStaff, isDev)
		return
	end

	if (STATE.chatLocked or UI.mutedUsers[string.lower(player.Name)]) and not isStaff then
		UI.input.Text = ""
		FN.addMessageToUI("2pac chat", "الدردشة مقفلة أو أنت مكتوم.", "#ff6b6b")
		return
	end
	if STATE.slowModeSeconds > 0 then
		local rem = STATE.slowModeSeconds - (tick() - STATE.lastPublicMsgTick)
		if rem > 0 then
			FN.showNiceToast("⏳ انتظر " .. string.format("%.1f", rem) .. " ثانية (مضاد سبام)", Color3.fromRGB(255, 209, 102))
			return
		end
	end
	STATE.lastPublicMsgTick = tick()

	UI.input.Text = ""
	local quoteStr = STATE.replyingToData and (STATE.replyingToData.sender .. ": " .. STATE.replyingToData.text) or ""
	STATE.replyingToData = nil
	UI.replyBar.Visible = false
	FN.refreshChatBounds()

	STATE.dailyMsgsSent = STATE.dailyMsgsSent + 1
	if FN.refreshQuestsUI then FN.refreshQuestsUI() end
	FN.addPlayerXpAndCoins(20, 5)

	local mKey = tostring(player.UserId) .. "_" .. tostring(os.time()) .. "_" .. tostring(math.random(10, 99))
	local chosenStyle = NAME_STYLES[STATE.selectedStyleIndex] or NAME_STYLES[1]
	local displayName = formatRoleName(player.DisplayName, myRole, player.Name, STATE.level, STATE.clanTag, STATE.partnerName)

	if STATE.activeChatMode == "PRIVATE_DM" and STATE.dmTargetUser then
		FN.addMessageToUI("🔒 إلى " .. STATE.dmTargetUser.displayName, msg, "#ffd166", myRole, player.UserId, STATE.customAvatarId, quoteStr, player.Name, mKey)
		FN.pushToFirebase(msg, STATE.dmTargetUser.userId, chosenStyle.hex, "MSG", "", quoteStr, true, nil, nil, mKey)
	else
		FN.addMessageToUI(displayName, msg, chosenStyle.hex, myRole, player.UserId, STATE.customAvatarId, quoteStr, player.Name, mKey)
		FN.updateOverheadBubble(player, msg, false)
		FN.pushToFirebase(msg, nil, chosenStyle.hex, "MSG", "", quoteStr, false, nil, nil, mKey)
	end

	if STATE.activeQuizAnswer and string.find(msg, STATE.activeQuizAnswer, 1, true) then
		STATE.activeQuizAnswer = nil
		FN.addPlayerXpAndCoins(80, 30)
		local winTxt = "🏆 فاز " .. player.DisplayName .. " بالإجابة الصحيحة (" .. msg .. ") وحصل على +80 XP و +30 🪙!"
		FN.addMessageToUI("🎮 مسابقة 2pac", winTxt, "#06d6a0", "DEV")
		FN.pushToFirebase(winTxt, nil, "#06d6a0", "QUIZ_WIN", "", "", false, "2pac chat", "🎮 مسابقة 2pac")
	end
end

UI.send.Activated:Connect(sendMessage)
UI.send.MouseButton1Click:Connect(sendMessage)
UI.input.FocusLost:Connect(function(enter) if enter then sendMessage() end end)
local aurasWin = Instance.new("Frame", gui)
aurasWin.Size = UDim2.new(0, 345, 0, 315)
aurasWin.AnchorPoint = Vector2.new(0.5, 0.5)
aurasWin.Position = UDim2.new(0.5, 0, 0.5, 0)
aurasWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
aurasWin.Visible = false
aurasWin.ZIndex = 26
Instance.new("UICorner", aurasWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", aurasWin).Color = Color3.fromRGB(160, 100, 255)
FN.makeDraggable(aurasWin, aurasWin)
UI.aurasWin = aurasWin

FN.syncMyExtrasToFirebase = function()
	if not STATE.idToken then return end
	local sChan = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))
	task.spawn(function()
		FN.sendRequest(DB_URL .. "/servers/" .. sChan .. "/extras/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", {
			aura = STATE.currentMyAura,
			songId = STATE.activeMySongId,
			emoteId = STATE.activeMyEmote,
			time = os.time()
		})
	end)
end

UI.AURAS_LIST = {
	{ id = "HEART", name = "💗 قلب نبض", desc = "قلوب وردية تتطاير مع ذيول ضوئية وقلب فوق الراس", col = Color3.fromRGB(255, 75, 165), col2 = Color3.fromRGB(255, 180, 220), mode = "HEART", y = 0.4, rad = 2.9, cnt = 6, tex = "rbxassetid://241594419" },
	{ id = "LOVE", name = "💖 حب ملكي", desc = "تاج قلوب وردي نيون يدور فوق راسك بذيول لامعة", col = Color3.fromRGB(255, 100, 210), col2 = Color3.fromRGB(255, 220, 245), mode = "CROWN", y = 3.1, rad = 1.6, cnt = 6, tex = "rbxassetid://241594419" },
	{ id = "CROWN", name = "👑 تاج الذهب", desc = "تاج ذهب ونجوم تدور حوالين راسك بضياء ذهبي", col = Color3.fromRGB(255, 215, 0), col2 = Color3.fromRGB(255, 245, 160), mode = "CROWN", y = 3.0, rad = 1.5, cnt = 7, tex = "rbxassetid://243098098" },
	{ id = "FIRE", name = "🔥 نار جهنم", desc = "لهب كثيف وكرات نار بذيول مشتعلة وإضاءة أرضية", col = Color3.fromRGB(255, 105, 25), col2 = Color3.fromRGB(255, 200, 60), mode = "ORBIT", y = 0.5, rad = 3.0, cnt = 6, fire = true, tex = "rbxassetid://243660364" },
	{ id = "BLUE_FIRE", name = "🔵 نار زرقاء", desc = "لهب أزرق نيون بارد يصعد بشكل لولبي حولك", col = Color3.fromRGB(35, 165, 255), col2 = Color3.fromRGB(160, 230, 255), mode = "SPIRAL", y = 0.2, rad = 2.7, cnt = 6, fire = true, tex = "rbxassetid://243660364" },
	{ id = "LIGHTNING", name = "⚡ برق ساطع", desc = "خيوط برق وكرات طاقة سريعة جداً حول الجسم", col = Color3.fromRGB(70, 220, 255), col2 = Color3.fromRGB(220, 250, 255), mode = "FAST", y = 0.7, rad = 3.0, cnt = 7, tex = "rbxassetid://243098098" },
	{ id = "GALAXY", name = "🌌 مجرة كونية", desc = "حلقات كواكب مائلة بذيول بنفسجية مثل زحل", col = Color3.fromRGB(165, 85, 255), col2 = Color3.fromRGB(100, 200, 255), mode = "TILT", y = 0.5, rad = 3.4, cnt = 8, tex = "rbxassetid://243098098" },
	{ id = "BLACK_HOLE", name = "🕳️ ثقب أسود", desc = "هالة سوداء بنفسجية تنبض وتتسع حولك", col = Color3.fromRGB(125, 35, 220), col2 = Color3.fromRGB(30, 10, 60), mode = "PULSE", y = 0.4, rad = 3.2, cnt = 7, tex = "rbxassetid://243660364" },
	{ id = "ANGEL", name = "🕊️ هالة الملاك", desc = "هالة بيضاء سماوية وحلقة نور ملائكية فوق الراس", col = Color3.fromRGB(235, 248, 255), col2 = Color3.fromRGB(255, 255, 255), mode = "CROWN", y = 3.2, rad = 1.4, cnt = 8, tex = "rbxassetid://243098098" },
	{ id = "DEMON", name = "😈 هالة الشيطان", desc = "حلقات مزدوجة حمراء دموية ونار مظلمة", col = Color3.fromRGB(225, 20, 45), col2 = Color3.fromRGB(255, 90, 40), mode = "DOUBLE", y = 0.5, rad = 2.9, cnt = 6, fire = true, tex = "rbxassetid://243660364" },
	{ id = "RAINBOW", name = "🌈 قوس قزح", desc = "ألوان طيف متغيرة باستمرار بذيول قوس قزح", col = Color3.fromRGB(255, 90, 255), col2 = Color3.fromRGB(100, 255, 255), mode = "RAINBOW", y = 0.6, rad = 3.0, cnt = 7, tex = "rbxassetid://243098098" },
	{ id = "EMERALD", name = "💚 زمرد سام", desc = "طاقة خضراء نيون تصعد حولك بذيول زمردية", col = Color3.fromRGB(10, 220, 155), col2 = Color3.fromRGB(170, 255, 220), mode = "SPIRAL", y = 0.3, rad = 2.8, cnt = 6, tex = "rbxassetid://243098098" },
	{ id = "TORNADO", name = "🌪️ إعصار الرياح", desc = "دوامة رياح بيضاء سريعة تلتف من الأسفل للأعلى", col = Color3.fromRGB(195, 215, 235), col2 = Color3.fromRGB(255, 255, 255), mode = "SPIRAL", y = 0.0, rad = 2.6, cnt = 8, tex = "rbxassetid://243660364" },
	{ id = "ICE", name = "❄️ عاصفة جليد", desc = "خيوط ثلج زرقاء فاتحة وحلقات جليدية مائلة", col = Color3.fromRGB(130, 230, 255), col2 = Color3.fromRGB(235, 252, 255), mode = "TILT", y = 0.7, rad = 3.0, cnt = 7, tex = "rbxassetid://243098098" },
	{ id = "TOXIC", name = "☢️ إشعاع نووي", desc = "حلقات مزدوجة خضراء مشعة عالية السطوع", col = Color3.fromRGB(155, 255, 40), col2 = Color3.fromRGB(220, 255, 150), mode = "DOUBLE", y = 0.5, rad = 3.1, cnt = 6, tex = "rbxassetid://243660364" },
	{ id = "BLOOD_MOON", name = "🌑 قمر الدم", desc = "أقمار حمراء داكنة تدور بهيبة وذيول قرمزية", col = Color3.fromRGB(190, 15, 30), col2 = Color3.fromRGB(255, 80, 90), mode = "TILT", y = 1.0, rad = 3.3, cnt = 6, tex = "rbxassetid://243098098" },
	{ id = "CYBER", name = "🤖 سايبربانك", desc = "ذيول رقمية سماوية ووردية فائقة السرعة", col = Color3.fromRGB(0, 255, 230), col2 = Color3.fromRGB(255, 80, 200), mode = "FAST", y = 0.5, rad = 2.9, cnt = 6, tex = "rbxassetid://243098098" },
	{ id = "SOLAR", name = "☀️ انفجار شمسي", desc = "نور ذهبي ساطع جداً وحلقات شمسية متوسعة", col = Color3.fromRGB(255, 190, 30), col2 = Color3.fromRGB(255, 245, 170), mode = "PULSE", y = 0.6, rad = 3.4, cnt = 8, fire = true, tex = "rbxassetid://243098098" }
}

local activeAuraConns = {}
FN.clearPlayerAuraVisual = function(uidStr)
	if activeAuraConns[uidStr] then
		activeAuraConns[uidStr]:Disconnect()
		activeAuraConns[uidStr] = nil
	end
	local plr = Players:GetPlayerByUserId(tonumber(uidStr))
	if plr and plr.Character then
		for _, n in ipairs({ "2PAC_AURA_FOLDER", "2PAC_AURA_HL", "2PAC_AL", "2PAC_AP", "2PAC_AFIRE" }) do
			local old = plr.Character:FindFirstChild(n) or (plr.Character:FindFirstChild("HumanoidRootPart") and plr.Character.HumanoidRootPart:FindFirstChild(n))
			if old then old:Destroy() end
		end
	end
end
FN.applyPlayerAuraVisual = function(plr, auraId)
	if not plr or not plr.Character then return end
	local uidStr = tostring(plr.UserId)
	FN.clearPlayerAuraVisual(uidStr)
	if not auraId or auraId == "NONE" or auraId == "" then return end

	local cfg = nil
	for _, item in ipairs(UI.AURAS_LIST) do
		if item.id == auraId then cfg = item break end
	end
	if not cfg then return end

	local char = plr.Character
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local head = char:FindFirstChild("Head")
	if not hrp then return end

	local folder = Instance.new("Folder", char)
	folder.Name = "2PAC_AURA_FOLDER"

	local hl = Instance.new("Highlight", char)
	hl.Name = "2PAC_AURA_HL"
	hl.FillColor = cfg.col
	hl.OutlineColor = cfg.col2
	hl.FillTransparency = 0.65
	hl.OutlineTransparency = 0

	local light = Instance.new("PointLight", hrp)
	light.Name = "2PAC_AL"
	light.Color = cfg.col
	light.Range = 22
	light.Brightness = 3.5

	local pe = Instance.new("ParticleEmitter", hrp)
	pe.Name = "2PAC_AP"
	pe.Texture = cfg.tex
	pe.Color = ColorSequence.new(cfg.col, cfg.col2)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.1, 1.8)
	pe.Rate = 24
	pe.Speed = NumberRange.new(2.5, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.LightEmission = 1

	if cfg.fire then
		local fire = Instance.new("Fire", hrp)
		fire.Name = "2PAC_AFIRE"
		fire.Size = 8
		fire.Heat = 14
		fire.Color = cfg.col
		fire.SecondaryColor = cfg.col2
	end

	if cfg.mode == "HEART" and head then
		local bb = Instance.new("BillboardGui", folder)
		bb.Adornee = head
		bb.Size = UDim2.new(0, 42, 0, 42)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
		bb.AlwaysOnTop = true
		local topHeart = Instance.new("TextLabel", bb)
		topHeart.Size = UDim2.new(1, 0, 1, 0)
		topHeart.BackgroundTransparency = 1
		topHeart.Text = "💗"
		topHeart.TextScaled = true
	end

	local orbitParts, trails = {}, {}
	for i = 1, cfg.cnt do
		local p = Instance.new("Part", folder)
		p.Size = Vector3.new(0.45, 0.45, 0.45)
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = (i % 2 == 0) and cfg.col or cfg.col2
		p.Anchored = true
		p.CanCollide = false

		local a0 = Instance.new("Attachment", p)
		a0.Position = Vector3.new(0, 0.18, 0)
		local a1 = Instance.new("Attachment", p)
		a1.Position = Vector3.new(0, -0.18, 0)

		local tr = Instance.new("Trail", p)
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Color = ColorSequence.new(cfg.col, cfg.col2)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		tr.Lifetime = 0.55
		tr.MinLength = 0.05
		tr.LightEmission = 1

		table.insert(orbitParts, p)
		table.insert(trails, tr)
	end

	local ang = 0
	activeAuraConns[uidStr] = RunService.Heartbeat:Connect(function(dt)
		if not hrp or not hrp.Parent or not folder.Parent then
			FN.clearPlayerAuraVisual(uidStr)
			return
		end
		local spd = (cfg.mode == "FAST") and 5.5 or 3.2
		ang = ang + (dt * spd)
		local count = #orbitParts

		if cfg.mode == "RAINBOW" then
			local rCol = Color3.fromHSV((tick() * 0.4) % 1, 0.9, 1)
			hl.FillColor = rCol
			light.Color = rCol
			pe.Color = ColorSequence.new(rCol)
			for idx, prt in ipairs(orbitParts) do
				prt.Color = rCol
				trails[idx].Color = ColorSequence.new(rCol)
			end
		end

		for idx, part in ipairs(orbitParts) do
			local theta = ang + ((idx - 1) * (math.pi * 2 / math.max(1, count)))
			local r = cfg.rad
			local yOff = cfg.y

			if cfg.mode == "PULSE" then
				r = cfg.rad + (math.sin(ang * 2.5) * 0.9)
				yOff = cfg.y + (math.cos(ang * 2 + idx) * 0.35)
			elseif cfg.mode == "SPIRAL" then
				yOff = -1.6 + (((ang * 0.9 + idx) % 4.2))
				r = cfg.rad * (0.65 + (yOff + 1.6) * 0.16)
			elseif cfg.mode == "TILT" then
				yOff = cfg.y + (math.sin(theta) * 1.45)
			elseif cfg.mode == "DOUBLE" then
				local dir = (idx % 2 == 0) and 1 or -1
				theta = (ang * dir) + idx
				yOff = (idx % 2 == 0) and 1.4 or -0.7
			else
				yOff = cfg.y + (math.sin(ang * 2.4 + idx) * 0.3)
			end

			part.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(theta) * r, yOff, math.sin(theta) * r))
		end
	end)
end

player.CharacterAdded:Connect(function()
	task.wait(1)
	if STATE.currentMyAura ~= "NONE" then FN.applyPlayerAuraVisual(player, STATE.currentMyAura) end
end)

do
	local awTitle = Instance.new("TextLabel", aurasWin)
	awTitle.Size = UDim2.new(1, -40, 0, 32)
	awTitle.Position = UDim2.new(0, 14, 0, 4)
	awTitle.BackgroundTransparency = 1
	awTitle.Text = "✨ الهالات المتحركة (18 هالة للجميع)"
	awTitle.TextColor3 = Color3.new(1, 1, 1)
	awTitle.Font = Enum.Font.GothamBold
	awTitle.TextSize = 13
	awTitle.TextXAlignment = Enum.TextXAlignment.Left
	awTitle.ZIndex = 27

	local awClose = Instance.new("TextButton", aurasWin)
	awClose.Size = UDim2.new(0, 26, 0, 26)
	awClose.Position = UDim2.new(1, -32, 0, 6)
	awClose.BackgroundTransparency = 1
	awClose.Text = "✕"
	awClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	awClose.Font = Enum.Font.GothamBold
	awClose.TextSize = 14
	awClose.ZIndex = 27
	awClose.MouseButton1Click:Connect(function() FN.playClickSound() aurasWin.Visible = false end)

	local awList = Instance.new("ScrollingFrame", aurasWin)
	awList.Position = UDim2.new(0, 10, 0, 40)
	awList.Size = UDim2.new(1, -20, 1, -48)
	awList.BackgroundTransparency = 1
	awList.BorderSizePixel = 0
	awList.ScrollBarThickness = 3
	awList.CanvasSize = UDim2.new(0, 0, 0, 0)
	awList.ZIndex = 27
	local awLayout = Instance.new("UIListLayout", awList)
	awLayout.Padding = UDim.new(0, 6)
	awLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		awList.CanvasSize = UDim2.new(0, 0, 0, awLayout.AbsoluteContentSize.Y + 8)
	end)

	local auraToggleBtns = {}
	local function updateAuraButtonsUI()
		for id, btn in pairs(auraToggleBtns) do
			local active = (STATE.currentMyAura == id)
			btn.Text = active and "طفي" or "شغّل"
			btn.BackgroundColor3 = active and Color3.fromRGB(255, 107, 107) or Color3.fromRGB(240, 242, 248)
			btn.TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(18, 20, 28)
		end
	end

	for _, item in ipairs(UI.AURAS_LIST) do
		local card = Instance.new("Frame", awList)
		card.Size = UDim2.new(1, -6, 0, 50)
		card.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		card.ZIndex = 28
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		Instance.new("UIStroke", card).Color = Color3.fromRGB(55, 62, 82)

		local dot = Instance.new("Frame", card)
		dot.Size = UDim2.new(0, 22, 0, 22)
		dot.Position = UDim2.new(0, 10, 0.5, -11)
		dot.BackgroundColor3 = item.col
		dot.ZIndex = 29
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

		local nLbl = Instance.new("TextLabel", card)
		nLbl.Size = UDim2.new(1, -115, 0, 20)
		nLbl.Position = UDim2.new(0, 40, 0, 5)
		nLbl.BackgroundTransparency = 1
		nLbl.Text = item.name
		nLbl.TextColor3 = Color3.new(1, 1, 1)
		nLbl.Font = Enum.Font.GothamBold
		nLbl.TextSize = 12.5
		nLbl.TextXAlignment = Enum.TextXAlignment.Left
		nLbl.ZIndex = 29

		local dLbl = Instance.new("TextLabel", card)
		dLbl.Size = UDim2.new(1, -115, 0, 16)
		dLbl.Position = UDim2.new(0, 40, 0, 26)
		dLbl.BackgroundTransparency = 1
		dLbl.Text = item.desc
		dLbl.TextColor3 = Color3.fromRGB(165, 172, 190)
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = 10
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.TextTruncate = Enum.TextTruncate.AtEnd
		dLbl.ZIndex = 29

		local tBtn = Instance.new("TextButton", card)
		tBtn.Size = UDim2.new(0, 56, 0, 26)
		tBtn.Position = UDim2.new(1, -64, 0.5, -13)
		tBtn.BackgroundColor3 = Color3.fromRGB(240, 242, 248)
		tBtn.Text = "شغّل"
		tBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
		tBtn.Font = Enum.Font.GothamBold
		tBtn.TextSize = 11
		tBtn.ZIndex = 29
		Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 7)
		auraToggleBtns[item.id] = tBtn

		tBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if STATE.currentMyAura == item.id then
				STATE.currentMyAura = "NONE"
				FN.clearPlayerAuraVisual(tostring(player.UserId))
				FN.showNiceToast("✨ تم إطفاء الهالة", Color3.fromRGB(255, 209, 102))
			else
				STATE.currentMyAura = item.id
				STATE.dailyAuraUsed = true
				if FN.refreshQuestsUI then FN.refreshQuestsUI() end
				FN.applyPlayerAuraVisual(player, item.id)
				FN.showNiceToast("✨ تم تشغيل: " .. item.name, item.col)
			end
			updateAuraButtonsUI()
			FN.syncMyExtrasToFirebase()
		end)
	end
end
local msqWin = Instance.new("Frame", gui)
msqWin.Size = UDim2.new(0, 340, 0, 300)
msqWin.AnchorPoint = Vector2.new(0.5, 0.5)
msqWin.Position = UDim2.new(0.5, 0, 0.5, 0)
msqWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
msqWin.Visible = false
msqWin.ZIndex = 26
Instance.new("UICorner", msqWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", msqWin).Color = Color3.fromRGB(0, 210, 180)
FN.makeDraggable(msqWin, msqWin)
UI.msqWin = msqWin

do
	local mySound = Instance.new("Sound", SoundService)
	mySound.Name = "2PAC_MY_MUSIC"
	mySound.Looped = true
	mySound.Volume = 1.5

	local VERIFIED_TRACKS = {
		{ name = "Indila - Love Story (Orchestral)", id = "1837879082" },
		{ name = "I'm So In Love With You", id = "1848354536" },
		{ name = "Jennifer Lopez - On The Floor", id = "1846458016" },
		{ name = "Shakira - Waka Waka", id = "1845756489" },
		{ name = "Phonk Drift - Bass Boosted", id = "9045766377" },
		{ name = "Chill Lo-Fi Beats", id = "1841647093" },
		{ name = "Epic Sad Violin / Emotional", id = "1837849285" },
		{ name = "Cyberpunk / Synthwave Night", id = "1846368080" },
		{ name = "Arabian Desert / Oud Vibes", id = "1838667168" },
		{ name = "Raining Tacos (Classic)", id = "142376088" }
	}

	local msqTitle = Instance.new("TextLabel", msqWin)
	msqTitle.Size = UDim2.new(1, -40, 0, 30)
	msqTitle.Position = UDim2.new(0, 14, 0, 4)
	msqTitle.BackgroundTransparency = 1
	msqTitle.Text = "🎵 بحث الأغاني العالمي (يسمعها الجميع)"
	msqTitle.TextColor3 = Color3.fromRGB(0, 210, 180)
	msqTitle.Font = Enum.Font.GothamBold
	msqTitle.TextSize = 12
	msqTitle.TextXAlignment = Enum.TextXAlignment.Left
	msqTitle.ZIndex = 27

	local msqClose = Instance.new("TextButton", msqWin)
	msqClose.Size = UDim2.new(0, 26, 0, 26)
	msqClose.Position = UDim2.new(1, -32, 0, 6)
	msqClose.BackgroundTransparency = 1
	msqClose.Text = "✕"
	msqClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	msqClose.Font = Enum.Font.GothamBold
	msqClose.TextSize = 14
	msqClose.ZIndex = 27
	msqClose.MouseButton1Click:Connect(function() FN.playClickSound() msqWin.Visible = false end)

	local ytSearchBox = Instance.new("TextBox", msqWin)
	ytSearchBox.Size = UDim2.new(1, -86, 0, 32)
	ytSearchBox.Position = UDim2.new(0, 12, 0, 38)
	ytSearchBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	ytSearchBox.TextColor3 = Color3.new(1, 1, 1)
	ytSearchBox.PlaceholderText = "اكتب اسم الأغنية (مثل love story) أو ID..."
	ytSearchBox.Text = ""
	ytSearchBox.Font = Enum.Font.Gotham
	ytSearchBox.TextSize = 11.5
	ytSearchBox.ZIndex = 28
	Instance.new("UICorner", ytSearchBox).CornerRadius = UDim.new(0, 8)
	Instance.new("UIPadding", ytSearchBox).PaddingLeft = UDim.new(0, 8)

	local ytSearchBtn = Instance.new("TextButton", msqWin)
	ytSearchBtn.Size = UDim2.new(0, 64, 0, 32)
	ytSearchBtn.Position = UDim2.new(1, -76, 0, 38)
	ytSearchBtn.BackgroundColor3 = Color3.fromRGB(255, 209, 102)
	ytSearchBtn.Text = "بحث 🔎"
	ytSearchBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
	ytSearchBtn.Font = Enum.Font.GothamBold
	ytSearchBtn.TextSize = 11.5
	ytSearchBtn.ZIndex = 28
	Instance.new("UICorner", ytSearchBtn).CornerRadius = UDim.new(0, 8)

	local searchResultsList = Instance.new("ScrollingFrame", msqWin)
	searchResultsList.Position = UDim2.new(0, 12, 0, 76)
	searchResultsList.Size = UDim2.new(1, -24, 1, -120)
	searchResultsList.BackgroundTransparency = 1
	searchResultsList.BorderSizePixel = 0
	searchResultsList.ScrollBarThickness = 3
	searchResultsList.CanvasSize = UDim2.new(0, 0, 0, 0)
	searchResultsList.ZIndex = 27
	local srLayout = Instance.new("UIListLayout", searchResultsList)
	srLayout.Padding = UDim.new(0, 5)
	srLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		searchResultsList.CanvasSize = UDim2.new(0, 0, 0, srLayout.AbsoluteContentSize.Y + 8)
	end)

	local stopSongBtn = Instance.new("TextButton", msqWin)
	stopSongBtn.Size = UDim2.new(1, -24, 0, 30)
	stopSongBtn.Position = UDim2.new(0, 12, 1, -38)
	stopSongBtn.BackgroundColor3 = Color3.fromRGB(255, 107, 107)
	stopSongBtn.Text = "⏹️ إيقاف الأغنية الحالية"
	stopSongBtn.TextColor3 = Color3.new(1, 1, 1)
	stopSongBtn.Font = Enum.Font.GothamBold
	stopSongBtn.TextSize = 12
	stopSongBtn.ZIndex = 28
	Instance.new("UICorner", stopSongBtn).CornerRadius = UDim.new(0, 8)

	local function stopAllMyMusic()
		mySound:Stop()
		STATE.activeMySongId = ""
		STATE.activeMySongName = ""
		UI.miniPlayerBar.Visible = false
		FN.refreshChatBounds()
		FN.syncMyExtrasToFirebase()
	end

	local function playSharedSong(songId, titleStr)
		local cleanId = tostring(songId):gsub("%D", "")
		if cleanId == "" then return end
		mySound:Stop()
		STATE.activeMySongId = cleanId
		STATE.activeMySongName = tostring(titleStr or ("Audio #" .. cleanId))
		mySound.SoundId = "rbxassetid://" .. cleanId
		mySound.TimePosition = 0
		mySound:Play()

		UI.mpSongLbl.Text = "🎵 " .. STATE.activeMySongName
		UI.mpPauseBtn.Text = "⏸️"
		UI.miniPlayerBar.Visible = true
		FN.refreshChatBounds()
		FN.syncMyExtrasToFirebase()
		if STATE.idToken and titleStr and tostring(titleStr) ~= "" then
			task.spawn(function()
				FN.sendRequest(DB_URL .. "/shared_songs/" .. cleanId .. ".json?auth=" .. STATE.idToken, "PUT", { name = tostring(titleStr), id = cleanId })
			end)
		end
		FN.showNiceToast("🎵 يشتغل الآن: " .. STATE.activeMySongName, Color3.fromRGB(0, 210, 180))
	end

	UI.mpPauseBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if mySound.IsPlaying then mySound:Pause() UI.mpPauseBtn.Text = "▶️" else mySound:Resume() UI.mpPauseBtn.Text = "⏸️" end
	end)
	UI.mpStopBtn.MouseButton1Click:Connect(function() FN.playClickSound() stopAllMyMusic() FN.showNiceToast("⏹️ تم إيقاف الأغنية", Color3.fromRGB(255, 107, 107)) end)
	stopSongBtn.MouseButton1Click:Connect(function() FN.playClickSound() stopAllMyMusic() FN.showNiceToast("⏹️ تم إيقاف الأغنية", Color3.fromRGB(255, 107, 107)) end)

	local function addSongResultRow(trackId, trackName)
		local btn = Instance.new("TextButton", searchResultsList)
		btn.Size = UDim2.new(1, -6, 0, 34)
		btn.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		btn.Text = "  🔊 " .. tostring(trackName)
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11.5
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.ZIndex = 29
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
		btn.MouseButton1Click:Connect(function() FN.playClickSound() playSharedSong(trackId, trackName) end)
	end

	local function doGlobalSongSearch()
		local q = tostring(ytSearchBox.Text or "")
		if q:gsub("%s", "") == "" then return end
		for _, c in ipairs(searchResultsList:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
		end
		local directId = q:gsub("%D", "")
		if #directId >= 6 and directId == q:gsub("%s", "") then playSharedSong(directId, "Audio #" .. directId) return end
		local ql = string.lower(q)
		local seenIds, hitsCount = {}, 0
		for _, item in ipairs(VERIFIED_TRACKS) do
			if string.find(string.lower(item.name), ql, 1, true) then
				seenIds[item.id] = true
				hitsCount = hitsCount + 1
				addSongResultRow(item.id, item.name)
			end
		end
		task.spawn(function()
			if STATE.idToken then
				local cloudSongs = FN.fastGetJson(DB_URL .. "/shared_songs.json?auth=" .. STATE.idToken)
				if type(cloudSongs) == "table" then
					for sid, sInfo in pairs(cloudSongs) do
						if type(sInfo) == "table" and sInfo.name and not seenIds[tostring(sid)] and string.find(string.lower(tostring(sInfo.name)), ql, 1, true) then
							seenIds[tostring(sid)] = true
							hitsCount = hitsCount + 1
							addSongResultRow(tostring(sid), tostring(sInfo.name))
						end
					end
				end
			end
			local encoded = HttpService:UrlEncode(q)
			local u = "https://search." .. "roproxy" .. ".com/catalog/json?CatalogContext=2&Category=9&Keyword=" .. encoded .. "&ResultsPerPage=20"
			local ok, raw = pcall(function() return game:HttpGet(u, true) end)
			if ok and raw and raw ~= "" then
				local dOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
				if dOk and type(data) == "table" then
					for _, it in ipairs(data) do
						local aid = it.AssetId and tostring(it.AssetId)
						if aid and it.Name and not seenIds[aid] then
							seenIds[aid] = true
							hitsCount = hitsCount + 1
							addSongResultRow(aid, tostring(it.Name))
						end
					end
				end
			end
			if hitsCount == 0 then
				local noLbl = Instance.new("TextLabel", searchResultsList)
				noLbl.Size = UDim2.new(1, 0, 0, 34)
				noLbl.BackgroundTransparency = 1
				noLbl.Text = "ماكو نتائج، جرّب love story أو اكتب ID الأغنية"
				noLbl.TextColor3 = Color3.fromRGB(255, 107, 107)
				noLbl.Font = Enum.Font.Gotham
				noLbl.TextSize = 11
				noLbl.ZIndex = 28
			end
		end)
	end
	ytSearchBtn.MouseButton1Click:Connect(function() FN.playClickSound() doGlobalSongSearch() end)
	ytSearchBox.FocusLost:Connect(function(enter) if enter then doGlobalSongSearch() end end)
end
local danceWin = Instance.new("Frame", gui)
danceWin.Size = UDim2.new(0, 330, 0, 315)
danceWin.AnchorPoint = Vector2.new(0.5, 0.5)
danceWin.Position = UDim2.new(0.5, 0, 0.5, 0)
danceWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
danceWin.Visible = false
danceWin.ZIndex = 26
Instance.new("UICorner", danceWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", danceWin).Color = Color3.fromRGB(255, 165, 60)
FN.makeDraggable(danceWin, danceWin)
UI.danceWin = danceWin

local soundboardWin = Instance.new("Frame", gui)
soundboardWin.Size = UDim2.new(0, 310, 0, 260)
soundboardWin.AnchorPoint = Vector2.new(0.5, 0.5)
soundboardWin.Position = UDim2.new(0.5, 0, 0.5, 0)
soundboardWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
soundboardWin.Visible = false
soundboardWin.ZIndex = 26
Instance.new("UICorner", soundboardWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", soundboardWin).Color = Color3.fromRGB(100, 210, 255)
FN.makeDraggable(soundboardWin, soundboardWin)
UI.soundboardWin = soundboardWin

do
	local currentEmoteTrack = nil
	local function runEmote(animId, labelName)
		if currentEmoteTrack then pcall(function() currentEmoteTrack:Stop() end) currentEmoteTrack = nil end
		local cleanId = tostring(animId or ""):gsub("%D", "")
		STATE.activeMyEmote = cleanId
		FN.syncMyExtrasToFirebase()
		if cleanId == "" then return end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://" .. cleanId
			local ok, tr = pcall(function() return hum:LoadAnimation(anim) end)
			if ok and tr then tr.Looped = true tr:Play() currentEmoteTrack = tr end
			if labelName then FN.showNiceToast("💃 " .. labelName, Color3.fromRGB(255, 165, 60)) end
		end
	end

	local dwTitle = Instance.new("TextLabel", danceWin)
	dwTitle.Size = UDim2.new(1, -40, 0, 30)
	dwTitle.Position = UDim2.new(0, 14, 0, 4)
	dwTitle.BackgroundTransparency = 1
	dwTitle.Text = "💃 الرقص والتفاعلات الثنائية"
	dwTitle.TextColor3 = Color3.fromRGB(255, 185, 80)
	dwTitle.Font = Enum.Font.GothamBold
	dwTitle.TextSize = 13
	dwTitle.TextXAlignment = Enum.TextXAlignment.Left
	dwTitle.ZIndex = 27

	local dwClose = Instance.new("TextButton", danceWin)
	dwClose.Size = UDim2.new(0, 26, 0, 26)
	dwClose.Position = UDim2.new(1, -32, 0, 6)
	dwClose.BackgroundTransparency = 1
	dwClose.Text = "✕"
	dwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	dwClose.Font = Enum.Font.GothamBold
	dwClose.TextSize = 14
	dwClose.ZIndex = 27
	dwClose.MouseButton1Click:Connect(function() FN.playClickSound() danceWin.Visible = false end)

	local dwList = Instance.new("ScrollingFrame", danceWin)
	dwList.Position = UDim2.new(0, 12, 0, 38)
	dwList.Size = UDim2.new(1, -24, 1, -116)
	dwList.BackgroundTransparency = 1
	dwList.BorderSizePixel = 0
	dwList.ScrollBarThickness = 3
	dwList.CanvasSize = UDim2.new(0, 0, 0, 0)
	dwList.ZIndex = 27
	local dwLayout = Instance.new("UIListLayout", dwList)
	dwLayout.Padding = UDim.new(0, 5)
	dwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		dwList.CanvasSize = UDim2.new(0, 0, 0, dwLayout.AbsoluteContentSize.Y + 8)
	end)

	for _, em in ipairs({
		{ name = "💃 رقصة الحماس (Dance 1)", id = "507771019" },
		{ name = "🕺 رقصة الديسكو (Dance 2)", id = "507776043" },
		{ name = "🔥 رقصة الاحتفال (Dance 3)", id = "507777268" },
		{ name = "👋 تحية ملكية (Wave)", id = "507770239" },
		{ name = "😂 ضحك هستيري (Laugh)", id = "507770818" },
		{ name = "🙌 تشجيع وحماس (Cheer)", id = "507770677" }
	}) do
		local b = Instance.new("TextButton", dwList)
		b.Size = UDim2.new(1, -6, 0, 30)
		b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		b.Text = "  " .. em.name
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11.5
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function() FN.playClickSound() runEmote(em.id, em.name) end)
	end

	local duoHugBtn = Instance.new("TextButton", danceWin)
	duoHugBtn.Size = UDim2.new(0.48, -12, 0, 30)
	duoHugBtn.Position = UDim2.new(0, 12, 1, -72)
	duoHugBtn.BackgroundColor3 = Color3.fromRGB(255, 100, 175)
	duoHugBtn.Text = "🤗 عناق أقرب لاعب"
	duoHugBtn.TextColor3 = Color3.new(1, 1, 1)
	duoHugBtn.Font = Enum.Font.GothamBold
	duoHugBtn.TextSize = 11
	duoHugBtn.ZIndex = 28
	Instance.new("UICorner", duoHugBtn).CornerRadius = UDim.new(0, 8)
	duoHugBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not myHrp then return end
		local nearest, dist = nil, 25
		for _, p in ipairs(Players:GetPlayers()) do
			local th = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if th and (myHrp.Position - th.Position).Magnitude < dist then
				nearest = p
				dist = (myHrp.Position - th.Position).Magnitude
			end
		end
		if nearest and nearest.Character and nearest.Character:FindFirstChild("HumanoidRootPart") then
			myHrp.CFrame = nearest.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -1.6) * CFrame.Angles(0, math.pi, 0)
			runEmote("507770239", "عانقت " .. nearest.DisplayName .. " 🤗")
			FN.updateOverheadBubble(player, "🤗 عناق دافئ!", false)
		else
			FN.showNiceToast("⚠️ اقترب من أي لاعب أولاً!", Color3.fromRGB(255, 209, 102))
		end
	end)

	local syncDanceBtn = Instance.new("TextButton", danceWin)
	syncDanceBtn.Size = UDim2.new(0.48, -12, 0, 30)
	syncDanceBtn.Position = UDim2.new(0.52, 0, 1, -72)
	syncDanceBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	syncDanceBtn.Text = "🤝 مزامنة الرقص"
	syncDanceBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
	syncDanceBtn.Font = Enum.Font.GothamBold
	syncDanceBtn.TextSize = 11
	syncDanceBtn.ZIndex = 28
	Instance.new("UICorner", syncDanceBtn).CornerRadius = UDim.new(0, 8)
	syncDanceBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if not STATE.idToken then return end
		local sChan = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))
		local extras = FN.fastGetJson(DB_URL .. "/servers/" .. sChan .. "/extras.json?auth=" .. STATE.idToken)
		if type(extras) == "table" then
			for uidStr, info in pairs(extras) do
				if uidStr ~= tostring(player.UserId) and type(info) == "table" and info.emoteId and tostring(info.emoteId) ~= "" then
					runEmote(tostring(info.emoteId), "مزامنة رقص جماعي!")
					return
				end
			end
		end
		FN.showNiceToast("⚠️ لا يوجد لاعب يرقص حالياً", Color3.fromRGB(255, 209, 102))
	end)

	local stopDanceBtn = Instance.new("TextButton", danceWin)
	stopDanceBtn.Size = UDim2.new(1, -24, 0, 28)
	stopDanceBtn.Position = UDim2.new(0, 12, 1, -36)
	stopDanceBtn.BackgroundColor3 = Color3.fromRGB(255, 107, 107)
	stopDanceBtn.Text = "⏹️ إيقاف الرقص"
	stopDanceBtn.TextColor3 = Color3.new(1, 1, 1)
	stopDanceBtn.Font = Enum.Font.GothamBold
	stopDanceBtn.TextSize = 11.5
	stopDanceBtn.ZIndex = 28
	Instance.new("UICorner", stopDanceBtn).CornerRadius = UDim.new(0, 8)
	stopDanceBtn.MouseButton1Click:Connect(function() FN.playClickSound() runEmote("", nil) FN.showNiceToast("⏹️ تم إيقاف الرقص", Color3.fromRGB(255, 107, 107)) end)

	local sbTitle = Instance.new("TextLabel", soundboardWin)
	sbTitle.Size = UDim2.new(1, -40, 0, 30)
	sbTitle.Position = UDim2.new(0, 14, 0, 4)
	sbTitle.BackgroundTransparency = 1
	sbTitle.Text = "🔊 لوحة الصوتيات والمؤثرات"
	sbTitle.TextColor3 = Color3.fromRGB(100, 210, 255)
	sbTitle.Font = Enum.Font.GothamBold
	sbTitle.TextSize = 13
	sbTitle.TextXAlignment = Enum.TextXAlignment.Left
	sbTitle.ZIndex = 27

	local sbClose = Instance.new("TextButton", soundboardWin)
	sbClose.Size = UDim2.new(0, 26, 0, 26)
	sbClose.Position = UDim2.new(1, -32, 0, 6)
	sbClose.BackgroundTransparency = 1
	sbClose.Text = "✕"
	sbClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	sbClose.Font = Enum.Font.GothamBold
	sbClose.TextSize = 14
	sbClose.ZIndex = 27
	sbClose.MouseButton1Click:Connect(function() FN.playClickSound() soundboardWin.Visible = false end)

	local sbList = Instance.new("ScrollingFrame", soundboardWin)
	sbList.Position = UDim2.new(0, 12, 0, 38)
	sbList.Size = UDim2.new(1, -24, 1, -46)
	sbList.BackgroundTransparency = 1
	sbList.BorderSizePixel = 0
	sbList.ScrollBarThickness = 3
	sbList.CanvasSize = UDim2.new(0, 0, 0, 0)
	sbList.ZIndex = 27
	local sbLayout = Instance.new("UIListLayout", sbList)
	sbLayout.Padding = UDim.new(0, 5)
	sbLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		sbList.CanvasSize = UDim2.new(0, 0, 0, sbLayout.AbsoluteContentSize.Y + 8)
	end)

	for _, sItem in ipairs({
		{ name = "👏 تصفيق حار", id = "1837849285", emo = "👏" },
		{ name = "🚨 إنذار خطير", id = "9125402735", emo = "🚨" },
		{ name = "🎉 صوت احتفال وفوز", id = "6026984224", emo = "🎉" },
		{ name = "🔔 جرس تنبيه ملكي", id = "6895079853", emo = "👑" }
	}) do
		local b = Instance.new("TextButton", sbList)
		b.Size = UDim2.new(1, -6, 0, 34)
		b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		b.Text = "  " .. sItem.name
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			FN.playNotifSound(1, "rbxassetid://" .. sItem.id)
			FN.updateOverheadBubble(player, sItem.emo .. " " .. sItem.name, false)
			FN.pushToFirebase(sItem.id, nil, "#64d2ff", "SFX", sItem.name, "", false)
		end)
	end
end
local appliedAurasCache = {}
local othersSoundsCache = {}

FN.closeAllPopups = function(exceptWin)
	if exceptWin ~= UI.msgsWindow then UI.msgsWindow.Visible = false end
	if exceptWin ~= UI.globalJoinWin then UI.globalJoinWin.Visible = false end
	if exceptWin ~= UI.profileWin then UI.profileWin.Visible = false end
	if exceptWin ~= UI.cmdsWin then UI.cmdsWin.Visible = false end
	if exceptWin ~= UI.aboutWin then UI.aboutWin.Visible = false end
	if exceptWin ~= UI.logsWin then UI.logsWin.Visible = false end
	if exceptWin ~= UI.aurasWin then UI.aurasWin.Visible = false end
	if exceptWin ~= UI.msqWin then UI.msqWin.Visible = false end
	if exceptWin ~= UI.danceWin then UI.danceWin.Visible = false end
	if exceptWin ~= UI.soundboardWin then UI.soundboardWin.Visible = false end
	if exceptWin ~= UI.aiWin then UI.aiWin.Visible = false end
	if exceptWin ~= UI.radarWin then UI.radarWin.Visible = false end
	if exceptWin ~= UI.camWin then UI.camWin.Visible = false end
end

UI.toggle.MouseButton1Click:Connect(function()
	FN.playClickSound()
	STATE.lastTouchTick = tick()
	UI.frame.Visible = not UI.frame.Visible
	if UI.frame.Visible then
		FN.clearUnread2P()
	end
end)

UI.aiDockBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	FN.closeAllPopups(UI.aiWin)
	UI.aiWin.Visible = not UI.aiWin.Visible
end)

UI.roomBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	if STATE.activeChatMode == "PRIVATE_DM" then
		STATE.dmTargetUser = nil
		FN.setRoomBadge("SERVER_PUBLIC", "🌐 عام", Color3.fromRGB(100, 210, 255))
	else
		FN.closeAllPopups(UI.msgsWindow)
		UI.msgsWindow.Visible = true
		FN.clearUnreadDM()
		UI.currentMwTab = "CHATS"
		FN.renderMessagesWindowList()
	end
end)

UI.extMsgsBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.msgsWindow)
	UI.msgsWindow.Visible = not UI.msgsWindow.Visible
	if UI.msgsWindow.Visible then
		FN.clearUnreadDM()
		FN.renderMessagesWindowList()
	end
end)

UI.extGlobalBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.globalJoinWin)
	UI.globalJoinWin.Visible = not UI.globalJoinWin.Visible
	if UI.globalJoinWin.Visible then FN.renderGlobalJoinList() end
end)

UI.extAvatarBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.profileWin)
	UI.profileWin.Visible = not UI.profileWin.Visible
end)

UI.extStyleBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	STATE.selectedStyleIndex = (STATE.selectedStyleIndex % #NAME_STYLES) + 1
	local st = NAME_STYLES[STATE.selectedStyleIndex] or NAME_STYLES[1]
	UI.extStyleStroke.Color = st.color
	FN.saveLocalSettings()
	FN.showNiceToast("🎨 لون اسمك الآن: " .. st.name, st.color)
end)

UI.extCmdsBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.cmdsWin)
	UI.cmdsWin.Visible = not UI.cmdsWin.Visible
end)

UI.extAurasBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.aurasWin)
	UI.aurasWin.Visible = not UI.aurasWin.Visible
end)

UI.extMusicBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.msqWin)
	UI.msqWin.Visible = not UI.msqWin.Visible
end)

UI.extDanceBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.danceWin)
	UI.danceWin.Visible = not UI.danceWin.Visible
end)

UI.extSoundsBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.soundboardWin)
	UI.soundboardWin.Visible = not UI.soundboardWin.Visible
end)

UI.extCamBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.camWin)
	UI.camWin.Visible = not UI.camWin.Visible
end)

UI.extRadarBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.radarWin)
	UI.radarWin.Visible = not UI.radarWin.Visible
	if UI.radarWin.Visible then FN.renderRadarList() end
end)

UI.extAboutBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	UI.quickGridFrame.Visible = false
	UI.menuCircleBtn.Text = "⚡"
	FN.closeAllPopups(UI.aboutWin)
	UI.aboutWin.Visible = not UI.aboutWin.Visible
end)

local uiHidden = false
UI.hideAllBtn.MouseButton1Click:Connect(function()
	FN.playClickSound()
	uiHidden = not uiHidden
	UI.toggle.Visible = not uiHidden
	UI.aiDockBtn.Visible = not uiHidden
	UI.menuCircleBtn.Visible = not uiHidden
	UI.quickGridFrame.Visible = false
	UI.dynamicIsland.Visible = not uiHidden
	UI.frame.Visible = not uiHidden
	UI.smartDock.Size = uiHidden and UDim2.new(0, 34, 0, IS_MOBILE and 30 or 36) or UDim2.new(0, IS_MOBILE and 126 or 148, 0, IS_MOBILE and 30 or 36)
	if uiHidden then FN.closeAllPopups(nil) end
	UI.hideAllBtn.Text = uiHidden and "🙈" or "👁️"
end)
local spinConn, jailFolder = nil, nil

task.spawn(function()
	task.wait(0.5)
	if not FN.authFirebase() then
		UI.title.Text = "● فشل الاتصال"
		return
	end

	if not isOwner(player.Name) then
		local banCheck = FN.fastGetJson(DB_URL .. "/banned/" .. string.lower(player.Name) .. ".json?auth=" .. STATE.idToken)
		if type(banCheck) == "table" and banCheck.reason then
			player:Kick(tostring(banCheck.reason))
			return
		end
	end

	FN.addMessageToUI("2pac chat", "تم الاتصال بنجاح في V2! 👑", "#64d2ff")
	FN.triggerDynamicIsland("👑 أهلاً بك في 2pac chat V2 • Lv." .. tostring(STATE.level), Color3.fromRGB(255, 209, 102), 4)
	if FN.renderClanPage then FN.renderClanPage() end
	local serverChannel = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))

	local initHistory = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken)
	if type(initHistory) == "table" then
		local histList = {}
		for id, m in pairs(initHistory) do
			STATE.seenMsgIds[id] = true
			if type(m) == "table" and (m.cmdType or "MSG") == "MSG" and m.targetId == "ALL" then
				table.insert(histList, m)
			end
		end
		table.sort(histList, function(a, b) return (a.time or 0) < (b.time or 0) end)
		local startIdx = math.max(1, #histList - 14)
		for i = startIdx, #histList do
			local hm = histList[i]
			local hRole = getRole(hm.senderName)
			local hName = formatRoleName(hm.displayName or hm.senderName, hRole, hm.senderName, hm.level, hm.clanTag, hm.partnerName)
			FN.addMessageToUI(hName, hm.text, hm.colorHex or "#ffd166", hRole, hm.senderId, hm.avatarId, hm.replyQuote, hm.senderName, hm.msgKey, hm.time)
		end
	end

	task.spawn(function()
		while UI.gui and UI.gui.Parent do
			pcall(function()
				local uPayload = {
					name = player.Name,
					displayName = player.DisplayName,
					bio = STATE.userBioText,
					avatarId = STATE.customAvatarId,
					level = STATE.level,
					likes = STATE.likesCount,
					clanTag = STATE.clanTag,
					partnerName = STATE.partnerName,
					jobId = game.JobId,
					placeId = game.PlaceId,
					lastSeen = os.time()
				}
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
				local senderPlr = Players:GetPlayerByUserId(tonumber(m.senderId))
				local sRole = getRole(m.senderName)
				local isSenderStaff = isStaffRole(sRole)
				local isSenderDev = (sRole == "DEV")
				local sName = formatRoleName(m.displayName or m.senderName, sRole, m.senderName, m.level, m.clanTag, m.partnerName)
				local cType = m.cmdType or "MSG"
				local cTarget = string.lower(tostring(m.cmdTarget or ""))
				local isMe = (cTarget ~= "" and string.find(string.lower(player.Name), cTarget, 1, true) ~= nil)
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if cType == "PROFILE_LIKE" and tostring(m.cmdTarget) == tostring(player.UserId) then
					STATE.likesCount = (STATE.likesCount or 0) + 1
					FN.saveLocalSettings()
					if UI.roleInfoLbl then
						UI.roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name) .. " | Lv." .. tostring(STATE.level) .. " | 🪙" .. tostring(STATE.coins) .. "\n❤️ الإعجابات: " .. tostring(STATE.likesCount) .. " | 🛡️ الكلان: " .. (STATE.clanTag ~= "" and STATE.clanTag or "بدون")
					end
					FN.triggerDynamicIsland("❤️ أعجب " .. tostring(m.text or "لاعب") .. " ببروفايلك!", Color3.fromRGB(255, 100, 150), 4)
				elseif cType == "REACT" then
					local targetKey = tostring(m.cmdTarget or "")
					local emo = tostring(m.text or "")
					local pack = UI.reactionCounters[targetKey]
					local entry = pack and pack[emo]
					if entry then
						entry.count = entry.count + 1
						entry.btn.Text = emo .. " " .. tostring(entry.count)
						if pack.refresh then pack.refresh() end
					end
				elseif cType == "SFX" then
					local sid = tostring(m.text or ""):gsub("%D", "")
					if sid ~= "" then FN.playNotifSound(1, "rbxassetid://" .. sid) end
					if senderPlr then FN.updateOverheadBubble(senderPlr, "🔊 " .. tostring(m.cmdTarget or ""), false) end
				elseif cType == "PARTNER_REQ" and isMe then
					STATE.partnerName = tostring(m.displayName or m.senderName)
					STATE.partnerUserId = tostring(m.senderId)
					FN.saveLocalSettings()
					FN.triggerDynamicIsland("💞 ارتبطت بشراكة مع " .. STATE.partnerName .. "!", Color3.fromRGB(255, 110, 180), 5)
					FN.addMessageToUI("💞 شراكة 2pac", "أصبحت شريكاً مع " .. STATE.partnerName .. "!", "#ff6eb4", "DEV")
					FN.pushToFirebase(player.DisplayName, nil, "#ff6eb4", "PARTNER_ACC", tostring(m.senderName), "", false)
				elseif cType == "PARTNER_ACC" and isMe then
					STATE.partnerName = tostring(m.displayName or m.senderName)
					STATE.partnerUserId = tostring(m.senderId)
					FN.saveLocalSettings()
					FN.triggerDynamicIsland("💞 وافق " .. STATE.partnerName .. " على الشراكة!", Color3.fromRGB(255, 110, 180), 5)
					FN.addMessageToUI("💞 شراكة 2pac", "تمت الشراكة بنجاح مع " .. STATE.partnerName .. "!", "#ff6eb4", "DEV")
				elseif cType == "QUIZ_Q" then
					STATE.activeQuizAnswer = tostring(m.cmdTarget or "")
					FN.addMessageToUI("🎮 مسابقة 2pac", tostring(m.text or ""), "#64d2ff", "DEV", nil, nil, nil, nil, nil, m.time)
					if not UI.frame.Visible then FN.addUnread2P() end
				elseif cType == "QUIZ_WIN" then
					STATE.activeQuizAnswer = nil
					FN.addMessageToUI("🎮 مسابقة 2pac", tostring(m.text or ""), "#06d6a0", "DEV", nil, nil, nil, nil, nil, m.time)
					if not UI.frame.Visible then FN.addUnread2P() end
				elseif isSenderStaff and cType ~= "MSG" then
					if not isOwner(m.senderName) then
						FN.addLogEntry(m.senderName, cType, m.cmdTarget)
						if senderPlr then FN.attachActionRadarESP(senderPlr, cType .. " -> " .. tostring(m.cmdTarget or "")) end
					end
					if cType == "PIN" then
						STATE.pinnedText = tostring(m.text or "")
						UI.pinLbl.Text = "📌 مثبت: " .. STATE.pinnedText
						UI.pinBar.Visible = (STATE.pinnedText ~= "")
						FN.refreshChatBounds()
					elseif cType == "UNPIN" then
						STATE.pinnedText = ""
						UI.pinBar.Visible = false
						FN.refreshChatBounds()
					elseif cType == "ANNOUNCE" or (cType == "GLOBAL_ANNOUNCE" and isSenderDev) then
						FN.showCenterAnnouncement(sName, sRole, m.text)
					elseif cType == "CLEAR" then
						FN.clearAllChatMessages()
					elseif cType == "LOCK" then
						STATE.chatLocked = true
					elseif cType == "UNLOCK" then
						STATE.chatLocked = false
					elseif cType == "SLOWMODE" and isSenderDev then
						STATE.slowModeSeconds = tonumber(m.text) or 1.5
					elseif cType == "SETTAG" and isSenderDev and cTarget ~= "" and not isOwner(cTarget) then
						customChatTags[cTarget] = tostring(m.text or "")
					elseif cType == "UNTAG" and isSenderDev and cTarget ~= "" then
						customChatTags[cTarget] = nil
					elseif cType == "MUTE" and cTarget ~= "" and not isOwner(cTarget) then
						UI.mutedUsers[cTarget] = true
					elseif cType == "UNMUTE" and cTarget ~= "" then
						UI.mutedUsers[cTarget] = nil
					elseif cType == "GIVEDEV" and isSenderDev and cTarget ~= "" then
						tempDevs[cTarget] = true
						if isMe then FN.showNiceToast("⚡ تم منحك رتبة مطور مؤقت!", Color3.fromRGB(255, 209, 102)) end
					elseif cType == "REMOVEDEV" and isSenderDev and cTarget ~= "" and not isOwner(cTarget) then
						tempDevs[cTarget] = nil
						if isMe then FN.showNiceToast("⚠️ تم سحب رتبة المطور منك.", Color3.fromRGB(255, 107, 107)) end
					elseif cType == "GIVEADMIN" and isSenderDev and cTarget ~= "" then
						tempAdmins[cTarget] = true
						if isMe then FN.showNiceToast("👑 تم منحك رتبة أدمن مؤقتة!", Color3.fromRGB(255, 209, 102)) end
					elseif cType == "REMOVEADMIN" and isSenderDev and cTarget ~= "" and not isOwner(cTarget) then
						tempAdmins[cTarget] = nil
						if isMe then FN.showNiceToast("⚠️ تم سحب رتبة الأدمن منك.", Color3.fromRGB(255, 107, 107)) end
					elseif isMe and not isOwner(player.Name) then
						if cType == "FREEZE" and hrp then
							hrp.Anchored = true
							FN.showNiceToast("🧊 تم تجميد حركتك!", Color3.fromRGB(100, 210, 255))
						elseif cType == "UNFREEZE" and hrp then
							hrp.Anchored = false
							FN.showNiceToast("🔥 تم فك تجميد حركتك!", Color3.fromRGB(6, 214, 160))
						elseif cType == "FREEZECHAT" then
							STATE.myChatFrozen = true
							UI.input.TextEditable = false
							UI.input.PlaceholderText = "❄️ شاتك مجمد..."
						elseif cType == "UNFREEZECHAT" then
							STATE.myChatFrozen = false
							UI.input.TextEditable = true
							UI.input.PlaceholderText = "اكتب رسالتك..."
						elseif cType == "KICKCHAT" then
							UI.gui:Destroy()
							return
						elseif cType == "BRING" and hrp and senderPlr and senderPlr.Character and senderPlr.Character:FindFirstChild("HumanoidRootPart") then
							hrp.CFrame = senderPlr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
						elseif cType == "KILL" and hum then
							hum.Health = 0
						elseif cType == "ALERT" then
							FN.showCenterAnnouncement("🚨 تحذير من الإدارة", sRole, tostring(m.text or ""))
						elseif isSenderDev then
							if cType == "KICK" then
								player:Kick(tostring(m.text or "تم طردك من قبل المطور"))
							elseif cType == "JUMPSCARE" then
								UI.scareFrame.Visible = true
								FN.playNotifSound(0.7, "rbxassetid://9125402735")
								task.delay(2.5, function() UI.scareFrame.Visible = false end)
							elseif cType == "JAIL" and hrp then
								if jailFolder then jailFolder:Destroy() end
								jailFolder = Instance.new("Folder", workspace)
								local cf = hrp.CFrame
								for _, w in ipairs({ {Vector3.new(8,1,8),Vector3.new(0,-3.5,0)}, {Vector3.new(8,1,8),Vector3.new(0,4.5,0)}, {Vector3.new(1,8,8),Vector3.new(3.5,0.5,0)}, {Vector3.new(1,8,8),Vector3.new(-3.5,0.5,0)}, {Vector3.new(8,8,1),Vector3.new(0,0.5,3.5)}, {Vector3.new(8,8,1),Vector3.new(0,0.5,-3.5)} }) do
									local p = Instance.new("Part", jailFolder)
									p.Size = w[1]
									p.CFrame = cf * CFrame.new(w[2])
									p.Anchored = true
									p.Transparency = 0.45
									p.Material = Enum.Material.Neon
									p.Color = Color3.fromRGB(100, 210, 255)
								end
							elseif cType == "UNJAIL" then
								if jailFolder then jailFolder:Destroy() jailFolder = nil end
							elseif cType == "NUKE" and hrp then
								local e = Instance.new("Explosion", workspace)
								e.Position = hrp.Position
								hrp.Velocity = Vector3.new(0, 500, 0)
							elseif cType == "FLING" and hrp then
								hrp.Velocity = Vector3.new(math.random(-250, 250), 450, math.random(-250, 250))
							elseif cType == "SPIN" and hrp then
								if spinConn then spinConn:Disconnect() end
								spinConn = RunService.Heartbeat:Connect(function()
									if hrp and hrp.Parent then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, 0.6, 0) end
								end)
								task.delay(8, function() if spinConn then spinConn:Disconnect() spinConn = nil end end)
							elseif cType == "SPEED" and hum then
								hum.WalkSpeed = tonumber(m.text) or 16
							elseif cType == "JUMPPOWER" and hum then
								hum.UseJumpPower = true
								hum.JumpPower = tonumber(m.text) or 50
							elseif cType == "BLIND" then
								UI.blindFrame.Visible = true
							elseif cType == "UNBLIND" then
								UI.blindFrame.Visible = false
							end
						end
					end
				elseif not UI.mutedUsers[string.lower(tostring(m.senderName or ""))] then
					local isMentioned = string.find(string.lower(tostring(m.text or "")), "@" .. string.lower(player.Name), 1, true) ~= nil
					if isGlobalStream then
						if tostring(m.targetId) == tostring(player.UserId) then
							FN.playNotifSound(1.25)
							if not UI.msgsWindow.Visible then FN.addUnreadDM() end
							if not UI.frame.Visible then FN.addUnread2P() end
							FN.triggerDynamicIsland("🔒 خاص من " .. tostring(m.displayName or m.senderName) .. ": " .. tostring(m.text or ""), Color3.fromRGB(255, 209, 102), 4)
							STATE.recentDMs[tostring(m.senderId)] = { userId = tostring(m.senderId), name = m.senderName, displayName = m.displayName or m.senderName }
							FN.addMessageToUI("🔒 خاص من " .. sName, m.text, "#ffd166", sRole, m.senderId, m.avatarId, m.replyQuote, m.senderName, m.msgKey, m.time)
						end
					elseif m.targetId == "ALL" then
						if isMentioned then FN.playNotifSound(1.25) end
						if not UI.frame.Visible then FN.addUnread2P() end
						FN.addMessageToUI(sName, m.text, m.colorHex or "#ffd166", sRole, m.senderId, m.avatarId, m.replyQuote, m.senderName, m.msgKey, m.time)
						if senderPlr then FN.updateOverheadBubble(senderPlr, m.text, false) end
					end
				end
			end
		end
	end

	while UI.gui and UI.gui.Parent do
		task.wait(2.5)
		local now = os.time()
		local usersData = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/users.json?auth=" .. STATE.idToken)
		if type(usersData) == "table" then
			local freshUsers, onlineCount = {}, 0
			for uid, uInfo in pairs(usersData) do
				if type(uInfo) == "table" and uInfo.lastSeen and (now - uInfo.lastSeen) < 30 then
					freshUsers[uid] = true
					onlineCount = onlineCount + 1
					if not STATE.announcedJoins[uid] and uid ~= tostring(player.UserId) then
						STATE.announcedJoins[uid] = true
						local jRole = getRole(uInfo.name)
						if isStaffRole(jRole) then
							FN.triggerDynamicIsland("👑 انضم " .. tostring(uInfo.displayName or uInfo.name) .. " للسيرفر!", Color3.fromRGB(255, 215, 0), 5)
						end
						FN.addMessageToUI("2pac chat", "🟢 انضم " .. (uInfo.displayName or uInfo.name) .. " إلى الشات", "#06d6a0")
					end
				end
			end
			STATE.activeUsersCache = freshUsers
			STATE.onlineCount = onlineCount
			FN.updateTopStatsLabel()
		end

		local typersData = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/typing.json?auth=" .. STATE.idToken)
		local activeTypers = {}
		if type(typersData) == "table" then
			for uid, tInfo in pairs(typersData) do
				if uid ~= tostring(player.UserId) and type(tInfo) == "table" and tInfo.time and (now - tInfo.time) <= 4 then
					table.insert(activeTypers, tostring(tInfo.name or "لاعب"))
				end
			end
		end
		UI.typingLbl.Text = (#activeTypers > 0) and (table.concat(activeTypers, "، ") .. " يكتب الآن... ✍️") or ""

		local glbUsers = FN.fastGetJson(DB_URL .. "/global_users.json?auth=" .. STATE.idToken)
		if type(glbUsers) == "table" then
			local freshGlobal = {}
			for uid, uInfo in pairs(glbUsers) do
				if type(uInfo) == "table" and uInfo.lastSeen and (now - uInfo.lastSeen) < 35 then
					freshGlobal[uid] = uInfo
					STATE.allUsersProfiles[uid] = {
						bio = uInfo.bio,
						avatarId = uInfo.avatarId,
						level = uInfo.level,
						likes = uInfo.likes,
						clanTag = uInfo.clanTag,
						partnerName = uInfo.partnerName
					}
				end
			end
			STATE.globalUsersCache = freshGlobal
		end

		local extrasData = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/extras.json?auth=" .. STATE.idToken)
		if type(extrasData) == "table" then
			for uidStr, info in pairs(extrasData) do
				if uidStr ~= tostring(player.UserId) and type(info) == "table" and info.time and (now - info.time) < 180 then
					local targetPlr = Players:GetPlayerByUserId(tonumber(uidStr))
					if targetPlr and targetPlr.Character then
						local desiredAura = tostring(info.aura or "NONE")
						if appliedAurasCache[uidStr] ~= desiredAura then
							appliedAurasCache[uidStr] = desiredAura
							FN.applyPlayerAuraVisual(targetPlr, desiredAura)
						end
						local desiredSong = tostring(info.songId or "")
						local hrp = targetPlr.Character:FindFirstChild("HumanoidRootPart")
						if desiredSong ~= "" and hrp then
							local snd = othersSoundsCache[uidStr]
							if not snd or not snd.Parent then
								snd = Instance.new("Sound", hrp)
								snd.Name = "2PAC_SHARED_SONG"
								snd.Looped = true
								snd.Volume = 1.5
								snd.RollOffMaxDistance = 85
								othersSoundsCache[uidStr] = snd
							end
							local fullId = "rbxassetid://" .. desiredSong
							if snd.SoundId ~= fullId then
								snd.SoundId = fullId
								snd:Play()
							end
						elseif othersSoundsCache[uidStr] then
							othersSoundsCache[uidStr]:Destroy()
							othersSoundsCache[uidStr] = nil
						end
					end
				end
			end
		end

		task.wait(0.4)
		processMsgs(FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken), false)
		processMsgs(FN.fastGetJson(DB_URL .. "/servers/GLOBAL_STREAM_CHANNEL/messages.json?auth=" .. STATE.idToken), true)
	end
end)
