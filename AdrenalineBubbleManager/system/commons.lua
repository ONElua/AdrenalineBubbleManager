--[[

    Licensed by Creative Commons Attribution-ShareAlike 4.0
   http://creativecommons.org/licenses/by-sa/4.0/
   
   Designed By Gdljjrod & DevDavisNunez.
   Collaborators: BaltaR4 & Wzjk.
   
]]

game.close()
color.loadpalette()

-- Set ux0 folder path
local pathABM 	= "ux0:data/ABM/"
__PATHINI		= "ux0:data/ABM/config.ini"

__PATHSETS = "ux0:ABM/"
files.mkdir(__PATHSETS)

files.mkdir(pathABM)
files.mkdir(pathABM.."lang/")
files.mkdir(pathABM.."font/")
files.mkdir(pathABM.."resources/")

-- Loading language file
__LANG = os.language()
__LANG_CUSTOM = tonumber(ini.read(__PATHINI,"lang","lang","1"))

dofile("resources/lang/english_us.txt")

if not files.exists("ux0:data/ABM/lang/english_us.txt") then files.copy("resources/lang/english_us.txt","ux0:data/ABM/lang/") end
if __LANG_CUSTOM == 1 then
	if files.exists("ux0:data/ABM/lang/"..__LANG..".txt") then dofile("ux0:data/ABM/lang/"..__LANG..".txt")	end
	if files.exists("resources/lang/"..__LANG..".txt") then dofile("resources/lang/"..__LANG..".txt") end
end

-- Loading custom font
fnt = font.load(pathABM.."font/font.ttf") or font.load(pathABM.."font/font.pgf") or font.load(pathABM.."font/font.pvf")
if fnt then	font.setdefault(fnt) end

-- Background image must be (960x554 png or jpg image. Priority to back.png)
back = image.load(pathABM.."resources/back.png") or image.load(pathABM.."resources/back.jpg") or image.load("resources/back.png")

-- Background1 image must be (960x554 png or jpg image. Priority to back1.png)
back1 = image.load(pathABM.."resources/back1.png") or image.load(pathABM.."resources/back1.jpg") or image.load("resources/back1.png")

-- Background2 image must be (960x554 png or jpg image. Priority to back2.png)
back2 = image.load(pathABM.."resources/back2.png") or image.load(pathABM.."resources/back2.jpg") or image.load("resources/back2.png")

-- Popup message background (must be 706x274 png image)
box = image.load(pathABM.."resources/box.png") or image.load("resources/box.png")

-- Load Styles (Template)
a5 = image.load("resources/style/a5.png")
pspemu = image.load("resources/style/pspemu.png")
ps1emu = image.load("resources/style/ps1emu.png")
psmobile = image.load("resources/style/psmobile.png")

-- Loading default GFX from app folder
buttonskey = image.load("resources/buttons.png",20,20)
buttonskey2 = image.load("resources/buttons2.png",30,20)

SYMBOL_CROSS	= string.char(0xe2)..string.char(0x95)..string.char(0xb3)
SYMBOL_SQUARE	= string.char(0xe2)..string.char(0x96)..string.char(0xa1)
SYMBOL_TRIANGLE	= string.char(0xe2)..string.char(0x96)..string.char(0xb3)
SYMBOL_CIRCLE	= string.char(0xe2)..string.char(0x97)..string.char(0x8b)

accept_x = 1
SYMBOL_BACK = SYMBOL_CIRCLE
SYMBOL_BACK2 = SYMBOL_CROSS
STRING_PRESS = SCAN_PRESS_CROSS
if buttons.assign()==0 then
	accept_x = 0
	SYMBOL_BACK = SYMBOL_CROSS
	SYMBOL_BACK2 = SYMBOL_CIRCLE
	STRING_PRESS = SCAN_PRESS_CIRCLE
end

colors = { 	
			color.new(224,224,224), -- new default color, closely resembles official bubbles, dont modify this color (defect color)...
			color.black, color.red, color.green, color.blue, color.cyan, color.gray, color.magenta,
			color.yellow, color.maroon, color.grass, color.navy, color.turquoise, color.violet, color.olive,
			color.white, color.orange, color.chocolate
			--you can add more colors :D
		}

-- Debug utilities :D
debug_print={}
debug_colors={}
function init_msg(msg, col)
	table.insert(debug_print, msg)
	table.insert(debug_colors, col or color.white)
	if back2 then back2:blit(0,0) end
	local y=30
	if #debug_print<=20 then I=1 else I=#debug_print-19 end 
	for i=I, #debug_print do
		screen.print(10,y,debug_print[i],1, debug_colors[i])
		y+=25
	end
	screen.flip()
	os.delay(5)
end

-- Format always available (from files.type: iso/cso/pbp/zso/dax), independent of ZSO/DAX scan
sort_games = { SCAN_SORT_TITLE, SCAN_SORT_MTIME, SCAN_SORT_INSTALLED, SCAN_SORT_CATEGORY, SCAN_SORT_GAMEID, SCAN_SORT_DEVICE, SCAN_SORT_FORMAT }
sort_mode = { "title", "mtime", "install", "type", "gameid", "device", "format" }

__SORT = tonumber(ini.read(__PATHINI,"sort","sort","3"))
__COLOR = tonumber(ini.read(__PATHINI,"color","color","1"))
__CHECKADR = tonumber(ini.read(__PATHINI,"check_adr","check_adr","1"))
__UPDATE = tonumber(ini.read(__PATHINI,"update","update","1"))
__SET = tonumber(ini.read(__PATHINI,"resources","set","0"))
__8PNG = tonumber(ini.read(__PATHINI,"convert","8bits","1"))
__TITLE = tonumber(ini.read(__PATHINI,"title","title","0"))
__TITLEID = tonumber(ini.read(__PATHINI,"gameid","titleid","0"))
__TEMPLATE = tonumber(ini.read(__PATHINI,"template","style","0"))
__PIC0_OVERLAY = tonumber(ini.read(__PATHINI,"pic0","overlay","0"))

__SORT = math.minmax(__SORT, 1, #sort_mode)
_sort,sort_type = __SORT, sort_games[__SORT]
_color = __COLOR
_lang = __LANG_CUSTOM
if __CHECKADR == 1 then _adr = STRINGS_OPTION_MSG_YES else _adr = STRINGS_OPTION_MSG_NO end
if __PIC0_OVERLAY == 1 then _pic0 = STRINGS_OPTION_MSG_YES else _pic0 = STRINGS_OPTION_MSG_NO end

-- Restore version selection (1=v7, 2=8.0.2, 3=8.1.0)
_restore_ver = 1
_restore_versions = {"v7", "8.0.2", "8.1.0"}
_restore_sources = {
	"bubbles/restore_adrenaline_v7/sce_module/",
	"bubbles/restore_adrenaline_8.0.2/sce_module/",
	"bubbles/restore_adrenaline_8.1.0/sce_module/",
}
if __UPDATE == 1 then _update = STRINGS_OPTION_MSG_YES else _update = STRINGS_OPTION_MSG_NO end
if __SET == 0 then setpack = STRINGS_OPTION_MSG_NO else setpack = STRINGS_PSP_PSX_BUBBLES end
if __8PNG == 1 then _png = STRINGS_OPTION_MSG_YES else _png = STRINGS_OPTION_MSG_NO end
if __TITLE == 1 then _title = STRINGS_DEFAULT_TITLE elseif __TITLE == 2 then _title = STRINGS_DEFAULT_NAME else _title = STRINGS_DEFAULT_OSK end
if __TITLEID == 1 then _gameid = STRINGS_DEFAULT_GAMEID else _gameid = STRINGS_DEFAULT_PSPEMUXXX end
if __LANG_CUSTOM == 1 then _lang = STRINGS_LANG_CUSTOM else _lang = STRINGS_LANG_DEFAULT end
if __TEMPLATE == 1 then _template = "PSPEMU" elseif __TEMPLATE == 2 then _template = "PS1EMU"
elseif __TEMPLATE == 3 then _template = "PSMOBILE" else _template = "A5" end

function image.startup(img)
    local w,h = img:getw(), img:geth()

	if w != 280 or h != 158 then
		w,h = 280,158
		img = img:copyscale(w,h)
	end

	local px,py = 0, 192-h --34
	local sheet = image.new(280, 192, 0x0)
	for y=0,h-1 do
		for x=0,w-1 do
			local c = img:pixel(x,y)
			if c:a() == 0 then c = 0x0 end 
			sheet:pixel(px+x, py+y, c)
		end
	end
	return sheet
end

function image.nostretched(img,cc)
    local w,h = img:getw(), img:geth()

	if w != 80 or h != 80 then
		w,h = 100,55
		img = img:copyscale(w,h)
	end

	local px,py = 64 - (w/2),64 - (h/2)
	local sheet = image.new(128, 128, cc)
	for y=0,h-1 do
		for x=0,w-1 do
			local c = img:pixel(x,y)
			if c:a() == 0 then c = cc end 
			--sheet:pixel(px+x, py+y, c)
			if h % 2 == 0 then sheet:pixel(px+x, py+y, c) else sheet:pixel(px+x, py+y+1, c) end
		end
	end
	return sheet
end

function custom_msg(printtext,mode)
	local buff = screen.toimage()
	if box then box:center() end

	for i=0,102,6 do

		if buff then buff:blit(0,0) end
		if box then
			box:scale(i)
			box:blit(960/2,544/2)
		end

		screen.flip()
	end

	xtext = 480 - (screen.textwidth(printtext)/2)
	xopt1 = 360 - (screen.textwidth(STRINGS_OPTION_MSG_YES)/2)
	xopt2 = 600 - (screen.textwidth(STRINGS_OPTION_MSG_NO)/2)

	buttons.read()
	local result = false
	while true do
		buttons.read()
		if buff then buff:blit(0,0) end
		if box then	box:blit(480,272) end

		screen.print(480,165, STRINGS_CUSTOM_TITLE_MSG, 1, color.white, color.gray, __ACENTER)
		screen.print(xtext,200, printtext,1, color.gray)

		if mode == 0 then
			screen.print(xopt1+120,363, SYMBOL_BACK2.." : "..STRINGS_OPTION_MSG_OK,1.02, color.gray)
		else
			screen.print(xopt1,363, SYMBOL_BACK2.." : "..STRINGS_OPTION_MSG_YES,1.02, color.gray)
			screen.print(xopt2,363, SYMBOL_BACK.." : "..STRINGS_OPTION_MSG_NO,1.02, color.gray)
		end

		screen.flip()

		if buttons.accept and mode != 2 then-- Accept
			result = true
			break
		end

		if buttons.cancel and mode != 0 then-- Cancel
			result = false
			break
		end
	end
	buttons.read()

	for i=102,0,-6 do

		if buff then buff:blit(0,0) end
		if box then
			box:scale(i)
			box:blit(960/2,544/2)
		end

		screen.flip()
	end

	if result then return true else return false end

end

function files.read(path,mode)
	local fp = io.open(path, mode or "r")
	if not fp then return nil end

	local data = fp:read("*a")
	fp:close()
	return data
end

-- Write a file.
function files.write(path, data, mode)
	local fp = io.open(path, mode or "w+")
	if fp == nil then return end
	fp:write(data)
	fp:flush()
	fp:close()
end

function isTouched(x,y,sx,sy)
	if math.minmax(touch.front[1].x,x,x+sx)==touch.front[1].x and math.minmax(touch.front[1].y,y,y+sy)==touch.front[1].y then
		return true
	end
	return false
end

-- Convert 4 bytes (32 bit) string to number int...
function str2int(str)
	local b1, b2, b3, b4 = string.byte(str, 1, 4)
	return (b4 << 24) + (b3 << 16) + (b2 << 8) + b1
end

-- Convert Number (32bit) to a string 4 bytes...
function int2str(data)
	return string.char((data)&0xff)..string.char(((data)>>8)&0xff)..string.char(((data)>>16)&0xff)..string.char(((data)>>24)&0xff)
end

-- Return the longest prefix that fits in max_bytes without splitting a UTF-8
-- sequence. Vita TITLE/STITLE sizes are byte limits, not character limits.
function utf8prefix(value, max_bytes)
	value = tostring(value or "")
	if #value <= max_bytes then return value end

	local pos, last = 1, 0
	while pos <= #value and pos <= max_bytes do
		local lead = string.byte(value, pos)
		local sequence = 0

		if lead < 0x80 then sequence = 1
		elseif lead >= 0xC2 and lead <= 0xDF then sequence = 2
		elseif lead >= 0xE0 and lead <= 0xEF then sequence = 3
		elseif lead >= 0xF0 and lead <= 0xF4 then sequence = 4
		else break end

		if pos + sequence - 1 > max_bytes then break end

		local valid = true
		for i=1,sequence-1 do
			local continuation = string.byte(value, pos+i)
			if not continuation or continuation < 0x80 or continuation > 0xBF then
				valid = false
				break
			end
		end
		if not valid then break end

		last = pos + sequence - 1
		pos = pos + sequence
	end

	return string.sub(value, 1, last)
end

-- Write one fixed-layout string in the bundled bubble PARAM.SFO. The SFO
-- string length includes its terminating NUL, as in Sony-generated SFOs.
function writeSfoStringField(fp, length_offset, value_offset, field_size, value)
	local text = utf8prefix(value, field_size-1)

	fp:seek("set", length_offset)
	fp:write(int2str(#text+1))

	fp:seek("set", value_offset)
	fp:write(text..string.rep(string.char(0), field_size-#text))

	return text
end

-- ABM's UI stores drivers as 0..2: INFERNO, MARCH33, NP9660.
-- The PSP-side booter.prx expects a different on-disk order for ISO/CSO:
-- 1 = INFERNO, 2 = MARCH33, 0 = NP9660. Mark fixed files so old ABM
-- bubbles that stored raw UI values can still be read correctly.
__BOOT_DRIVER_MARKER = 0x31444242 -- "BBD1"

function bootDriverToUi(driver, marker)
	if marker == __BOOT_DRIVER_MARKER then
		if driver == 1 then return 0 end
		if driver == 2 then return 1 end
		if driver == 0 or driver == 3 then return 2 end
		return 0
	end
	if driver < 0 or driver > 2 then driver = 0 end
	return driver
end

function bootDriverToFile(driver)
	if driver < 0 or driver > 2 then driver = 0 end
	if driver == 0 then return 1 end
	if driver == 1 then return 2 end
	return 0
end

function bootDriverNameToUi(driver)
	if not driver then return 0 end
	driver = tostring(driver):upper()
	if driver == "MARCH" or driver == "MARCH33" then return 1 end
	if driver == "NP9660" then return 2 end
	return 0
end

function writeBootDriverMarker(fp)
	fp:seek("set",0x2C)
	fp:write(int2str(__BOOT_DRIVER_MARKER))
end

function writeBootDriver(fp, driver, marker)
	fp:seek("set",0x04)
	fp:write(int2str(bootDriverToFile(driver)))
	if marker != false then writeBootDriverMarker(fp) end
end

function fillBytes(size)
	local data = ""
	for i=1,size do
		data = data..string.char(00)
	end
	return data
end

function normalizeBootDriver(fp, adrnew)
	fp:seek("set",0x04)
	local raw_driver = str2int(fp:read(4))
	local driver_marker = 0

	if adrnew then
		fp:seek("set",0x2C)
		driver_marker = str2int(fp:read(4))
	end

	local driver = bootDriverToUi(raw_driver, driver_marker)
	local fixed = false

	if adrnew then
		if driver_marker != __BOOT_DRIVER_MARKER or raw_driver != bootDriverToFile(driver) then
			writeBootDriver(fp, driver)
			fixed = true
		end
	else
		fp:seek("set",0x20)
		local path2game = fp:read(256) or ""
		if #path2game < 256 then path2game = path2game..fillBytes(256 - #path2game) end
		path2game = string.sub(path2game,1,256)

		fp:seek("set",0x20)
		fp:write(fillBytes(0x20))
		fp:seek("set",0x40)
		fp:write(path2game)
		writeBootDriver(fp, driver)

		adrnew = true
		fixed = true
	end

	return driver, adrnew, fixed
end

partitions = { "ux0:", "uma0:", "ur0:", "imc0:", "xmc0:", "gro0:" }
function AutoMakeBootBin(obj)

	local path2game, _find = "", false
	local bins = { "ENABLE", "EBOOT.BIN", "EBOOT.OLD", "BOOT.BIN" }	--0,0 1,2

	---Searching game in partitions
	local path_game = ini.read(obj.path.."/data/boot.inf", "PATH", "ENABLE")

	if path_game == "ENABLE" then path_game = "ms0:/nogame"
	else
		for j=1, #partitions do
			path2game = path_game:gsub("ms0:/", partitions[j].."pspemu/")
			if files.exists(path2game) then _find=true break end
		end
	end

	if not _find then path2game = path_game:gsub("ms0:/", "ux0:pspemu/") end
	
	local driver = ini.read(obj.path.."/data/boot.inf", "DRIVER", "ENABLE")
	local bin = ini.read(obj.path.."/data/boot.inf", "EXECUTE", "ENABLE")

	--Fill boot.bin
	files.copy("bubbles/pspemuxxx/data/boot.bin", obj.path.."/data/")

	local fp = io.open(obj.path.."/data/boot.bin", "r+")
	if fp then
		local number = 0
							
		--Driver
		number = bootDriverNameToUi(driver)
		writeBootDriver(fp, number)

		number = 0

		--Execute
		fp:seek("set",0x08)
		for j=1,#bins do
			if bin:upper() == bins[j] then
				if j == 1 then number = 0 else number = j - 2 end
				break
			end
		end
		fp:write(int2str(number))

		--Customized is ready in boot.bin (default)
		--fp:seek("set",0x0C)
		--fp:write(int2str(1))

		--Path2game
		fp:seek("set",0x40)
		local fill = 256 - #path2game
		for j=1,fill do
			path2game = path2game..string.char(00)
		end
		fp:write(path2game)

		--Close
		fp:close()

	end--fp

end

function AutoFixBubbles()

	local vbuff = screen.toimage()

	for i=1,bubbles.len do
		if vbuff then vbuff:blit(0,0) elseif back then back:blit(0,0) end
			files.copy("bubbles/pspemuxxx/eboot.bin", bubbles.list[i].path)
		message_wait(bubbles.list[i].id)
	end
	if vbuff then vbuff:blit(0,0) elseif back then back:blit(0,0) end
	os.delay(500)
end

function message_wait(message)
	local mge = (message or MESSAGE_WAIT)
	local titlew = string.format(mge)
	local w,h = screen.textwidth(titlew,1) + 30,70
	local x,y = 480 - (w/2), 272 - (h/2)

	draw.fillrect(x,y,w,h,color.new(105,105,105,230))
	draw.rect(x,y,w,h,color.white)
		screen.print(480,y+13, titlew,1,color.white,color.blue,__ACENTER)
	screen.flip()
end
