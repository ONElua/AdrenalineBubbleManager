--[[

    Licensed by Creative Commons Attribution-ShareAlike 4.0
   http://creativecommons.org/licenses/by-sa/4.0/
   
   Designed By Gdljjrod & DevDavisNunez.
   Collaborators: BaltaR4 & Wzjk.
   
]]

bubbles = {}
bubbles.len, dels, total_empty = 0,0,0
local crono2, click = timer.new(), false -- Timer and Oldstate to click actions.

function bubbles.scan()

	--id, type, version, dev, path, title
	local list = game.list(__GAME_LIST_APP)
	table.sort(list ,function (a,b) return string.lower(a.id)<string.lower(b.id) end)

	bubbles.list = {}
	bubbles.fixed_driver = 0
	for i=1, #list do
		if (files.exists(list[i].path.."/data/boot.inf") or files.exists(list[i].path.."/data/boot.bin")) and list[i].id != "RETROLNCR" then

			local entry = {
				id = list[i].id,                           							-- GAMEID of the game.
				path = list[i].path,                           						-- Path of the game.
				boot = list[i].path.."/data/boot.bin",								-- Path to the boot.bin
				imgp = "ur0:appmeta/"..list[i].id.."/icon0.png",					-- Path to icon0 of the game.
				bg0  = "ur0:appmeta/"..list[i].id.."/livearea/contents/bg0.png",	-- Path to bg0 of the game.
				title =	list[i].title,												-- TITLEID of the game.
				delete = false,
			}

			if files.exists(list[i].path.."/data/boot.bin") then
				--checking magic
				local fp = io.open(list[i].path.."/data/boot.bin","r")
				if fp then
					local _read = fp:read(4)
					if _read then
						fp:seek("set",0x00)
						local magic = str2int(fp:read(4))
						if magic == 0x00424241 then	table.insert(bubbles.list, entry) end
					end
					fp:close()
				end

			else
				AutoMakeBootBin(list[i])
				if files.exists(list[i].path.."/data/boot.bin") then table.insert(bubbles.list, entry) end
			end
		end

	end--for

	bubbles.len = #bubbles.list

	if bubbles.len > 0 then
		table.sort(bubbles.list ,function (a,b) return string.lower(a.id)<string.lower(b.id) end)

		--Read data/boot.bin
		for i=1, bubbles.len do
			bubbles.list[i].lines = {}

			local size = files.size(bubbles.list[i].boot)
			if size > 288 then bubbles.list[i].adrnew = true else bubbles.list[i].adrnew = false end
			
			local fp = io.open(bubbles.list[i].boot,"r+")
			if fp then
				--Driver
				local driver, adrnew, fixed = normalizeBootDriver(fp, bubbles.list[i].adrnew)
				bubbles.list[i].adrnew = adrnew
				if fixed then bubbles.fixed_driver += 1 end
				table.insert(bubbles.list[i].lines, driver)

				--Execute
				fp:seek("set",0x08)
				local modebin = str2int(fp:read(4))
				if modebin < 0 or modebin > 2 then modebin = 0 end
				table.insert(bubbles.list[i].lines, modebin)

				--Customized
				fp:seek("set",0x0C)
				local custom = str2int(fp:read(4))
				if custom < 0 or custom > 1 then custom = 1 end
				table.insert(bubbles.list[i].lines, custom)

				--loadstate 0x10

				--PSbutton 00 Menu 01 LiveArea 02 Standar
				fp:seek("set",0x14)
				local psbutton = str2int(fp:read(4))
				if psbutton < 0 or psbutton > 2 then psbutton = 0 end
				table.insert(bubbles.list[i].lines, psbutton)

				--Path
				if bubbles.list[i].adrnew then
					fp:seek("set",0x40)
				else
					fp:seek("set",0x20)
				end
				bubbles.list[i].iso = fp:read()

				if files.exists(bubbles.list[i].iso) then bubbles.list[i].exist = true
				else
					bubbles.list[i].exist = false
					total_empty += 1
				end

				--Close
				fp:close()

			end--fp
		end

		if bubbles.fixed_driver > 0 then
			os.dialog("Patched boot driver mapping for "..bubbles.fixed_driver.." existing bubble(s).")
		end
	end

end

-- src = objet game to launch
function bubbles.install(src)

	files.delete("ux0:data/ABMVPK/")
	local lastid = nil

	--src.type: ISO/CSO UG, PSN EG, HBs MG, PS1 ME, PBOOT.PBP PG 
	if __TITLEID == 1 and src.gameid:len() == 9 and (src.type != "MG" and src.type != "PG") then
		if game.exists(src.gameid) then
			os.dialog(BUBBLES_DONT_INSTALL_GAMEID.."\n\n"..BUBBLES_INSTALL_GAMEID,src.title_bubble or STRINGS_UNK)
			return
		else
			lastid = src.gameid
		end
	end
	if not lastid then
		local i=0
		while game.exists(string.format("%s%03d",string.sub("PSPEMU00",1,-3),i)) do
			i+=1
		end
		lastid = string.format("%s%03d",string.sub("PSPEMU00",1,-3),i)
	end

	local work_dir = "ux0:data/ABMVPK/"
	files.mkdir(work_dir)

	files.copy("bubbles/pspemuxxx",work_dir)

	files.rename(work_dir.."pspemuxxx", lastid)
	work_dir += lastid.."/"

	buttons.homepopup(0)

	-- Keep the image pipeline unchanged, but run its existing work at the
	-- highest clocks exposed by this ONElua build. Restore both clocks before
	-- handing the completed directory to Sony's promoter.
	local original_cpu_clock, original_bus_clock = os.cpu(), os.busclock()
	os.cpu(444)
	os.busclock(222)

	------------------------------icon0 & startup
	local timg = nil
	timg = game.geticon0(src.path)

	if back2 then back2:blit(0,0) end
	
	draw.fillrect(0,0,960,30, color.shine)
	screen.print(10,10,STRINGS_CONVERTING)
	screen.print(950,10,"ICON0.PNG",1, color.white, color.blue, __ARIGHT)
	screen.print(10,40,src.title_bubble or STRINGS_UNK,1, color.white, color.blue, __ALEFT)

	if timg then
		timg:center()
		timg:blit(480,272)
	end
	screen.flip()

	if timg then
		timg:reset()
		if src.nostretched then
			image.save(timg:copyscale(128,128),work_dir.."sce_sys/icon0.png", 1)
		else
			image.save(image.nostretched(timg, colors[src.selcc]), work_dir.."sce_sys/icon0.png", 1)
		end
			
		--startup.png
		image.save(timg, work_dir.."sce_sys/livearea/contents/startup.png", 1)

	else
		files.copy("bubbles/sce_sys_lman/icon0.png", work_dir.."sce_sys")
		files.copy("bubbles/sce_sys_lman/startup.png", work_dir.."sce_sys/livearea/contents/")
	end

	------------------------------pic0 (boot) & bg0
	if src.setpack == STRINGS_PSP_PSX_BUBBLES or src.orig then
		if src.type == "ME" then timg = PSX_IMG	 else timg = PSP_IMG	 end
	else
		timg = game.getpic1(src.path)
	end

	--boot
	if timg then
		if timg:getrealw() != 480 or timg:getrealh() != 272 then
			image.save(timg:copyscale(480,272), work_dir.."data/boot.png")
		else
			image.save(timg, work_dir.."data/boot.png")
		end
		timg:reset()
	end

	if back2 then back2:blit(0,0) end
	
	draw.fillrect(0,0,960,30, color.shine)
	screen.print(10,10,STRINGS_CONVERTING)
	screen.print(950,10,"PIC0.PNG",1, color.white, color.gray, __ARIGHT)
	screen.print(10,40,src.title_bubble or STRINGS_UNK,1, color.white, color.blue, __ALEFT)

	if timg then
		timg:scale(75)
		timg:center()
		timg:blit(480,272)
	end
	screen.flip()

	if src.setpack == STRINGS_PSP_PSX_BUBBLES or src.orig then
		if src.type == "ME" then--PS1 Game
			files.copy("bubbles/sce_sys_lman/ps1/bg0.png", work_dir.."sce_sys/livearea/contents/")
			files.copy("bubbles/sce_sys_lman/ps1/pic0.png", work_dir.."sce_sys/")
			files.copy("bubbles/sce_sys_lman/ps1/TEMPLATE.XML", work_dir.."sce_sys/livearea/contents/")
		else
			files.copy("bubbles/sce_sys_lman/psp/bg0.png", work_dir.."sce_sys/livearea/contents/")
			files.copy("bubbles/sce_sys_lman/psp/pic0.png", work_dir.."sce_sys/")
			files.copy("bubbles/sce_sys_lman/psp/TEMPLATE.XML", work_dir.."sce_sys/livearea/contents/")
		end
	else
		if timg then
			timg:reset()
			-- Overlay PIC0 on top of PIC1 when the Extra Settings option is enabled
			-- Only used if the game has a valid PIC0 image (width and height > 0)
			local pic0 = nil
			if __PIC0_OVERLAY == 1 then
				pic0 = game.getpic0(src.path)
			end
			if pic0 and pic0:getrealw() > 0 and pic0:getrealh() > 0 then
				local combined = image.new(960, 544)
				if combined then
					local bg = timg:copyscale(960, 544)
					combined:blit(0, 0, bg)
					local overlay = pic0:copyscale(960, 544)
					combined:blit(0, 0, overlay)
					image.save(combined, work_dir.."sce_sys/pic0.png", 1)
					combined = nil
					overlay = nil
					bg = nil
				else
					image.save(timg:copyscale(960, 544), work_dir.."sce_sys/pic0.png", 1)
				end
				pic0 = nil
			else
				image.save(timg:copyscale(960, 544), work_dir.."sce_sys/pic0.png", 1)
			end
			files.copy(work_dir.."sce_sys/pic0.png", work_dir.."sce_sys/livearea/contents")
			files.rename(work_dir.."/sce_sys/livearea/contents/pic0.png","bg0.png")
		else
			if src.type == "ME" then--PS1 Game
				files.copy("bubbles/sce_sys_lman/ps1/bg0.png", work_dir.."sce_sys/livearea/contents/")
				files.copy("bubbles/sce_sys_lman/ps1/pic0.png", work_dir.."sce_sys/")
			else
				files.copy("bubbles/sce_sys_lman/psp/bg0.png", work_dir.."sce_sys/livearea/contents/")
				files.copy("bubbles/sce_sys_lman/psp/pic0.png", work_dir.."sce_sys/")
			end
		end
	end

	--Style
	if src.template == "PSPEMU" then files.copy("bubbles/template/pspemu/template.xml",work_dir.."sce_sys/livearea/contents/")
	elseif src.template == "PS1EMU" then files.copy("bubbles/template/ps1emu/template.xml",work_dir.."sce_sys/livearea/contents/")
	elseif src.template == "PSMOBILE" then files.copy("bubbles/template/psmobile/template.xml",work_dir.."sce_sys/livearea/contents/")
	else files.copy("bubbles/template/a5/template.xml",work_dir.."sce_sys/livearea/contents/") end

	-- Set SFO & TITLE
	local fp_sfo = io.open(work_dir.."sce_sys/PARAM.SFO", "r+")
	if fp_sfo then

		-- Sony specifies STITLE as 52 bytes and TITLE as 128 bytes, including
		-- the terminating NUL. Keep the full title where possible and only
		-- shorten at a complete UTF-8 sequence.
		writeSfoStringField(fp_sfo, 0x108, 0x2C8, 52, src.title_bubble)
		writeSfoStringField(fp_sfo, 0x118, 0x2FC, 128, src.title_bubble)

		--TITLE_ID offset
		fp_sfo:seek("set",0x37C)
		fp_sfo:write(tostring(lastid))

		--Close
		fp_sfo:close()

	end

--[[
	game.setsfo(work_dir.."sce_sys/PARAM.SFO", "TITLE", tostring(bubble_title), 0)
	game.setsfo(work_dir.."sce_sys/PARAM.SFO", "STITLE", tostring(bubble_title), 0)
	game.setsfo(work_dir.."sce_sys/PARAM.SFO", "TITLE_ID", tostring(lastid), 0)
]]

	-- Path ISO/CSO/PBP to BOOT.BIN
	local fp = io.open(work_dir.."data/boot.bin", "r+")
	if fp then

		--Driver
		writeBootDriver(fp, 0)

		--Customized
		fp:seek("set",0x0C)
		fp:write(int2str(1))

		--PSbutton
		fp:seek("set",0x14)
		fp:write(int2str(0))

		local path2game = src.path
		local fill = 256 - #src.path
		for j=1,fill do
			path2game = path2game..string.char(00)
		end

		fp:seek("set",0x40)
		fp:write(path2game)

		--Close
		fp:close()

	end--fp

	-- Sony promotion remains completely unchanged and runs at the clocks that
	-- were active before bubble creation started.
	os.busclock(original_bus_clock)
	os.cpu(original_cpu_clock)

	--Install Bubble
	bubble_id = lastid
	local result = game.installdir(work_dir)
	buttons.read()

	if result == 1 then
		src.install,src.state = "b",true
		if src.inst then
			src.inst,src.nostretched = false,false
			src.selcc = __COLOR
			if toinstall >0 then toinstall-=1 end
		end

		if bubbles.list then
			local entry = {
				id = lastid,
				path = "ux0:app/"..lastid,
				boot = "ux0:app/"..lastid.."/data/boot.bin",
				imgp = "ur0:appmeta/"..lastid.."/icon0.png",
				bg0  = "ur0:appmeta/"..lastid.."/livearea/contents/bg0.png",
				title = src.title_bubble,
				delete = false,
				exist = true
			}
			table.insert(bubbles.list, entry)-- Insert entry in list of bubbles! :)

			--Path2Game
			bubbles.list[#bubbles.list].iso = src.path:lower()

			--Driver&Execute&Customized&PSbutton
			bubbles.list[#bubbles.list].lines = {}
			table.insert(bubbles.list[#bubbles.list].lines, 0)	--Default: 0 Inferno
			table.insert(bubbles.list[#bubbles.list].lines, 0)	--Default: 0 Eboot.bin
			table.insert(bubbles.list[#bubbles.list].lines, 1)	--Default: 1 Customized
			table.insert(bubbles.list[#bubbles.list].lines, 0)	--Default: 0 PSbutton Menu

			bubbles.len = #bubbles.list
			table.sort(bubbles.list ,function (a,b) return string.lower(a.id)<string.lower(b.id) end)
		end
	else
		custom_msg(STRINGS_ERROR_INST,0)
	end
	----------------------------------------------------------------------------------------------------------------------------
	files.delete("ux0:data/ABMVPK/")
	buttons.homepopup(1)
end

local pic_alpha, cronopic, show_pic, bg0img = 0, timer.new(), false, nil
 
function restart_cronopic()
	cronopic:reset()
	cronopic:start()
	show_pic, bg0img = false,nil
	pic_alpha = 0
end

function bubbles.settings()

	local options_edit 	= { "DRIVER", "EXECUTE", "CUSTOMIZED", "PSBUTTON MODE", "SUSPEND THREADS", "PLUGINS", "NONPDRM", "HIGH MEMORY", "CPU SPEED" }
	local drivers   	= { "INFERNO", "MARCH33", "NP9660" }
	local bins      	= { "EBOOT.BIN", "BOOT.BIN", "EBOOT.OLD" }
	local enables   	= { "DEFAULT", "ENABLE", "DISABLE" }
	local noyes   		= { "NO", "YES" }
	local yesno   		= { "YES", "NO" }
	local psb   		= { "MENU", "LIVEAREA", "STANDARD" }
	local cpu   		= { "DEFAULT", "20/10", "50/25", "75/37", "100/50", "111/55", "122/61", "133/66", "166/83", "200/100",
							"222/111", "266/133", "288/144", "300/150", "333/166" }

	local descp			= { STRINGS_DESC_DRIVER, STRINGS_DESC_EXECUTE, STRINGS_DESC_CUSTOMIZED, STRINGS_DESC_PSBUTTON,
							STRINGS_DESC_THREADS, STRINGS_DESC_PLUGINS, STRINGS_DESC_NONPDRM, STRINGS_DESC_HMEMORY, STRINGS_DESC_SPEED, STRINGS_DESC_EDIT_TITLE, STRINGS_DESC_EDITPATH }

	local selector, optsel, change, bmaxim = 1,1,false,9
	local scrids, xscr1, xscr_desc = newScroll(bubbles.list, bmaxim), 110, 15
	local mark,preview = false,nil

	local xb,yb = 200,150
	buttons.interval(12,6)
	while true do
		buttons.read()
			touch.read()

		if back2 then back2:blit(0,0) end
		if snow then stars.render() end

		draw.fillrect(0,0,960,30, 0x64545353) --UP
	
		screen.print(480,5, BUBBLES_TITLE, 1, color.white, color.blue, __ACENTER)

		local b_str = (tostring(batt.lifepercent()).."%" or "")
		if batt.charging() then b_str = b_str.." ⚡" end
		screen.print(950,5, BUBBLES_COUNT.." "..bubbles.len.." "..b_str.." ("..os.date("%H:%M")..")", 1, color.yellow, color.gray, __ARIGHT)

		draw.fillrect(70,45,820,455,color.new(105,105,105,230))
			draw.gradline(70,280,890,280,color.blue,color.green)
			draw.gradline(70,281,890,281,color.green,color.blue)
		draw.rect(70,45,820,455,color.blue)

		if show_pic then
			if bg0img then
				if pic_alpha < 60 then
					pic_alpha += 1.05
				end
				bg0img:blit(480,270,pic_alpha)
			end
		end

		if scrids.maxim > 0 then

			if not change then
				local y = 60
				for i=scrids.ini, scrids.lim do
					if i == scrids.sel then
						draw.fillrect(320,y-1,330,18,color.green:a(100))
						if not preview then
							preview = image.load(bubbles.list[scrids.sel].imgp)
							if preview then
								preview:resize(120,120)
								preview:setfilter(__IMG_FILTER_LINEAR, __IMG_FILTER_LINEAR)
							end
						end
					end

					if bubbles.list[i].exist then
						screen.print(480,y,bubbles.list[i].id or STRINGS_UNK,1.0,color.white,color.gray,__ACENTER)
					else
						screen.print(480,y,"  !  "..bubbles.list[i].id or STRINGS_UNK,1.0,color.yellow,color.gray,__ACENTER)
					end

					if bubbles.list[i].delete then
						draw.fillrect(750,y-1,30,18,color.new(255,255,255,100))
						screen.print(757,y,SYMBOL_CROSS,1.0,color.white,color.red)
					end

					y += 23
				end

				--Bar Scroll
				local ybar,h=55, (bmaxim*24)-2
				draw.fillrect(660, ybar-2, 8, h, color.shine)
				if scrids.maxim >= bmaxim then -- Draw Scroll Bar
					local pos_height = math.max(h/scrids.maxim, bmaxim)
					draw.fillrect(660, ybar-2 + ((h-pos_height)/(scrids.maxim-1))*(scrids.sel-1), 8, pos_height, color.new(0,255,0))
				end

			end

			if preview then
				screen.clip(xb,yb, 120/2)
					preview:center()
					preview:blit(xb,yb)
				screen.clip()
			end

			--screen.print(480, 305, bubbles.list[scrids.sel].title or STRINGS_UNK,1,color.white,color.gray, __ACENTER)

			--Options txts
			if change then y1 = 60 else y1 = 350 end

			for i=1,#options_edit + 2 do
				if change then
					if i == optsel then
						if i==#options_edit + 1 then
							draw.fillrect(73,290,813,24,color.green:a(100))--title
						elseif i==#options_edit + 2 then
							draw.fillrect(73,320,813,24,color.green:a(100))--path2iso
						else
							draw.fillrect(235,y1-2,490,22,color.green:a(100))
						end
					end
					if i != #options_edit + 1 and i != #options_edit + 2 then
						screen.print(280, y1, options_edit[i],1,color.white,color.gray, __ALEFT)
					end
				else
					--Solo imprimir 4 opciones
					if i < 5  then
						screen.print(280, y1, options_edit[i],1,color.white,color.gray, __ALEFT)
					end
				end

				y1+=23

			end

			screen.print(480, 292, bubbles.list[scrids.sel].title or STRINGS_UNK,1,color.white,color.gray, __ACENTER)

			if not change then
				if bubbles.list[scrids.sel].exist then ccolor = color.green else ccolor = color.orange end
			else
				if optsel == #options_edit + 2 then ccolor = color.yellow
				else if bubbles.list[scrids.sel].exist then ccolor = color.green else ccolor = color.orange end
				end
			end

			--Path2Game
			if screen.textwidth(bubbles.list[scrids.sel].iso or STRINGS_UNK) > 765 then
				xscr1 = screen.print(xscr1, 322, bubbles.list[scrids.sel].iso or STRINGS_UNK,1,ccolor,color.gray,__SLEFT,765)
			else
				screen.print(480, 322, bubbles.list[scrids.sel].iso or STRINGS_UNK,1,ccolor,color.gray, __ACENTER)
			end

			--Driver&Execute&Customized
			if change then
				screen.print(680, 60, drivers[ bubbles.list[scrids.sel].lines[1] + 1 ],1,color.white,color.gray, __ARIGHT)
				screen.print(680, 83, bins[ bubbles.list[scrids.sel].lines[2] + 1 ],1,color.white,color.gray, __ARIGHT)
				screen.print(680, 106, noyes[ bubbles.list[scrids.sel].lines[3] + 1 ],1,color.white,color.gray, __ARIGHT)
				screen.print(680, 129, psb[ bubbles.list[scrids.sel].lines[4] + 1 ],1,color.white,color.gray, __ARIGHT)
				if bubbles.list[scrids.sel].lines[5] then
					screen.print(680, 152, yesno[ bubbles.list[scrids.sel].lines[5] + 1 ],1,color.white,color.gray, __ARIGHT)
				end
				if bubbles.list[scrids.sel].lines[6] then
					screen.print(680, 175, enables[ bubbles.list[scrids.sel].lines[6] + 1 ],1,color.white,color.gray, __ARIGHT)
				end
				if bubbles.list[scrids.sel].lines[7] then
					screen.print(680, 198, enables[ bubbles.list[scrids.sel].lines[7] + 1 ],1,color.white,color.gray, __ARIGHT)
				end
				if bubbles.list[scrids.sel].lines[8] then
					screen.print(680, 221, enables[ bubbles.list[scrids.sel].lines[8] + 1 ],1,color.white,color.gray, __ARIGHT)
				end
				if bubbles.list[scrids.sel].lines[9] then
					screen.print(680, 244, cpu[ bubbles.list[scrids.sel].lines[9] + 1 ],1,color.white,color.gray, __ARIGHT)
				end

			else
				screen.print(680, 350, drivers[ bubbles.list[scrids.sel].lines[1] + 1 ],1,color.white,color.gray, __ARIGHT)
				screen.print(680, 373, bins[ bubbles.list[scrids.sel].lines[2] + 1 ],1,color.white,color.gray, __ARIGHT)
				screen.print(680, 396, noyes[ bubbles.list[scrids.sel].lines[3] + 1 ],1,color.white,color.gray, __ARIGHT)
				screen.print(680, 419, psb[ bubbles.list[scrids.sel].lines[4] + 1 ],1,color.white,color.gray, __ARIGHT)
			end

			if not change then

				if total_empty > 0 and dels <= 0 then
					screen.print(480,450, "SELECT: "..BUBBLES_EMPTY, 1, color.white, color.blue, __ACENTER)
				elseif dels > 0 then
					screen.print(80,450, "SELECT: "..BUBBLES_SELSMARKS, 1, color.white, color.blue, __ALEFT)
					screen.print(880,450, BUBBLES_STARTMARKS, 1, color.white, color.blue, __ARIGHT)
				end

				screen.print(80,475, SYMBOL_SQUARE..": "..BUBBLES_UNINSTALL.." ("..dels..")", 1, color.white, color.blue, __ALEFT)
				screen.print(480,475, SYMBOL_TRIANGLE..": "..BUBBLES_EDITBOOT_BIN, 1, color.white, color.blue, __ACENTER)
				screen.print(880,475, SYMBOL_BACK2..": "..BUBBLES_INJECT, 1, color.white, color.blue, __ARIGHT)

				screen.print(480,523, SYMBOL_BACK..": "..BUBBLES_GOTOBACK, 1, color.white, color.blue, __ACENTER)
			else
				if optsel == #options_edit + 1 then
					screen.print(80,475, SYMBOL_BACK2..": "..BUBBLES_EDIT_TITLE, 1, color.white, color.blue, __ALEFT)
				elseif optsel == #options_edit + 2 then
					screen.print(80,475, SYMBOL_BACK2..": "..BUBBLES_EDITPATH, 1, color.white, color.blue, __ALEFT)
				else
					screen.print(80,475, "<- -> "..BUBBLES_TOGGLE, 1, color.white, color.blue, __ALEFT)
				end
				screen.print(880,475, SYMBOL_TRIANGLE..": "..BUBBLES_DONE_EDIT, 1, color.white, color.blue, __ARIGHT)

				if screen.textwidth(descp[optsel] or STRINGS_UNK) > 955 then
					xscr_desc = screen.print(xscr_desc, 523, descp[optsel] or STRINGS_UNK,1,color.white, color.blue,__SLEFT,955)
				else
					screen.print(480, 523, descp[optsel] or STRINGS_UNK,1,color.white, color.blue, __ACENTER)
				end

			end

		else
			screen.print(480,200, BUBBLES_NOT_BUBBLES, 1, color.white, color.red, __ACENTER)
			screen.print(480,230, BUBBLES_CREAT_BB, 1, color.white, color.red, __ACENTER)
			screen.print(480,470, SYMBOL_BACK..": "..BUBBLES_GOTOBACK, 1, color.white, color.blue, __ACENTER)
		end
		draw.fillrect(0,516,960,30, 0x64545353)--Down

		screen.flip()

		--Controls
		if scrids.maxim > 0 then

			if cronopic:time() > 1050 then
				show_pic = true
			end

			if buttons.triangle then
				change = not change
				if change then buttons.homepopup(0)

					--Get all
					if not bubbles.list[scrids.sel].lines[5] then

						if not bubbles.list[scrids.sel].adrnew then
							--Suspend
							bubbles.list[scrids.sel].lines[5] = 0
							--Plugins
							bubbles.list[scrids.sel].lines[6] = 2
							--NonpDRM
							bubbles.list[scrids.sel].lines[7] = 2
							--HighMemory
							bubbles.list[scrids.sel].lines[8] = 2
							--CPU Speed
							bubbles.list[scrids.sel].lines[9] = 0

						else
							local fp = io.open(bubbles.list[scrids.sel].boot,"r")
							if fp then
								--Suspend
								fp:seek("set",0x18)
								local suspend = str2int(fp:read(4))
								if suspend < 0 or suspend > 1 then suspend = 0 end
								bubbles.list[scrids.sel].lines[5] = suspend

								--1C cpuspeed
								fp:seek("set",0x1C)
								local speed = str2int(fp:read(4))
								if speed < 0 or speed > 14 then speed = 0 end
								bubbles.list[scrids.sel].lines[9] = speed

								--Plugins
								fp:seek("set",0x20)
								local plugs = str2int(fp:read(4))
								if plugs < 0 or plugs > 2 then plugs = 0 end
								bubbles.list[scrids.sel].lines[6] = plugs

								--NonpDRM
								fp:seek("set",0x24)
								local nonpdrm = str2int(fp:read(4))
								if nonpdrm < 0 or nonpdrm > 2 then nonpdrm = 0 end
								bubbles.list[scrids.sel].lines[7] = nonpdrm

								--HighMemory
								fp:seek("set",0x28)
								local hm = str2int(fp:read(4))
								if hm < 0 or hm > 2 then hm = 0 end
								bubbles.list[scrids.sel].lines[8] = hm

							end
						end

					end

					xb,yb = 140,115
					if not bg0img then
						bg0img = image.load(bubbles.list[scrids.sel].bg0)
						if bg0img then
							bg0img:resize(820,454)
							bg0img:setfilter(__IMG_FILTER_LINEAR, __IMG_FILTER_LINEAR)
							bg0img:center()
						end
					end
				else
					xb,yb = 200,150
					buttons.interval(12,6)
					restart_cronopic()

					if bubbles.list[scrids.sel].update then
						local fp = io.open(bubbles.list[scrids.sel].boot, "r+")
						if fp then

							local offset = 0x04

							--i=1 for drivers, i=2 for Execute, i=3 for Customized
							for i=1,3 do
								local value = bubbles.list[scrids.sel].lines[i]
								if i == 1 then
									writeBootDriver(fp, value, bubbles.list[scrids.sel].adrnew)
								else
									fp:seek("set", offset * i)
									fp:write(int2str(value))
								end
							end

							--PSButton
							fp:seek("set", 0x14)
							fp:write(int2str(bubbles.list[scrids.sel].lines[4]))

							--Suspend
							if bubbles.list[scrids.sel].lines[5] then
								fp:seek("set", 0x18)
								fp:write(int2str(bubbles.list[scrids.sel].lines[5]))
							end

							--cpuspeed			//0x1C
							if bubbles.list[scrids.sel].lines[9] then
								fp:seek("set", 0x1C)
								fp:write(int2str(bubbles.list[scrids.sel].lines[9]))
							end

							--Update Old ??
							if not bubbles.list[scrids.sel].adrnew then
								local void = ""
								for z=1,0x20 do
									void = void..string.char(00)
								end
								fp:seek("set", 0x20)
								fp:write(void)
							end

							--Plugins
							if bubbles.list[scrids.sel].lines[6] then
								fp:seek("set", 0x20)
								fp:write(int2str(bubbles.list[scrids.sel].lines[6]))
							end
							--NonpDRM
							if bubbles.list[scrids.sel].lines[7] then
								fp:seek("set", 0x24)
								fp:write(int2str(bubbles.list[scrids.sel].lines[7]))
							end
							--HighMemory
							if bubbles.list[scrids.sel].lines[8] then
								fp:seek("set", 0x28)
								fp:write(int2str(bubbles.list[scrids.sel].lines[8]))
							end

							--Path
							local path2game = bubbles.list[scrids.sel].iso
							local fill = 256 - #bubbles.list[scrids.sel].iso
							for j=1,fill do
								path2game = path2game..string.char(00)
							end

							fp:seek("set",0x40)
							fp:write(path2game)

							fp:close()

							if files.exists(bubbles.list[scrids.sel].iso) then bubbles.list[scrids.sel].exist = true
							else bubbles.list[scrids.sel].exist = false	end

							bubbles.list[scrids.sel].update = false

							--Update
							total_empty = 0
							for i=1,bubbles.len do
								if not bubbles.list[i].exist then
									total_empty += 1
								end
							end
							for i=1,scan.len do
								scan.list[i].install,scan.list[i].state = "a",false
								for j=1,bubbles.len do
									if bubbles.list[j].iso and scan.list[i].path:lower() == bubbles.list[j].iso:lower() then
										scan.list[i].install,scan.list[i].state = "b",true
										break
									end
								end
							end

						end--fp
					end
					buttons.read()
					buttons.homepopup(1)
					optsel = 1
				end
			end

			if not change then

				if (buttons.up or buttons.held.l or buttons.analogly < -60) then
					if scrids:up() then
						xscr1 = 110
						preview = nil
						restart_cronopic()
					end
				end
				if (buttons.down or buttons.held.r or buttons.analogly > 60) then
					if scrids:down() then
						xscr1 = 110
						preview = nil
						restart_cronopic()
					end
				end

				if buttons.accept then
					bubbles.edit(bubbles.list[scrids.sel], preview)
					preview = nil
					restart_cronopic()
				end

				if buttons.select then
					if dels>=1 then
						local vbuff = screen.toimage()
						local tmp,c = dels,0
						if custom_msg(BUBBLES_UNINSTALL_QUESTION.." "..dels.. " ? ",1) == true then
							for i=bubbles.len,1,-1 do
								if bubbles.list[i].delete then
									if vbuff then vbuff:blit(0,0) end
										draw.fillrect(80, 274, 800, 9, color.shine:a(125))--890
										draw.fillrect(80, 274, ( (tmp-c) * 800 )/tmp, 9, color.new(0,255,0))
										draw.circle(80,278,8,color.new(0,255,0),30)
										draw.circle(876,278,8,color.new(0,255,0),30)
									screen.flip()
									buttons.homepopup(0)
									game.delete(bubbles.list[i].id)
									if not game.exists(bubbles.list[i].id) then
										preview = nil
										restart_cronopic()
										table.remove(bubbles.list, i)
										bubbles.len -= 1
										scrids:set(bubbles.list, bmaxim)
										dels-=1
										c+=1
										
									end
									buttons.read()
									buttons.homepopup(1)
								end
							end--for

							--Update
							total_empty = 0
							for i=1,bubbles.len do
								if not bubbles.list[i].exist then
									total_empty += 1
								end
							end
							for i=1,scan.len do
								scan.list[i].install,scan.list[i].state = "a",false
								for j=1,bubbles.len do
									if bubbles.list[j].iso and scan.list[i].path:lower() == bubbles.list[j].iso:lower() then
										scan.list[i].install,scan.list[i].state = "b",true
										break
									end
								end
							end
						end
					else

						local del_empty = false
						total_empty = 0

						for i=1,bubbles.len do
							if not bubbles.list[i].exist then
								total_empty += 1
							end
						end

						if total_empty >= 1 then
							if custom_msg(BUBBLES_UNINSTALL_EMPTYS.." : "..total_empty.." ? ",1) == true then
								local vbuff = screen.toimage()
								local tmp,c = total_empty,0

								for i=bubbles.len,1,-1 do
									if not bubbles.list[i].exist then
										if vbuff then vbuff:blit(0,0) end
										draw.fillrect(80, 274, 800, 9, color.shine:a(125))--890
										draw.fillrect(80, 274, ( (tmp-c) * 800 )/tmp, 9, color.new(0,255,0))
										draw.circle(80,278,8,color.new(0,255,0),30)
										draw.circle(876,278,8,color.new(0,255,0),30)
										screen.flip()
										buttons.homepopup(0)
										game.delete(bubbles.list[i].id)
										if not game.exists(bubbles.list[i].id) then
											preview = nil
											restart_cronopic()
											table.remove(bubbles.list, i)
											bubbles.len -= 1
											scrids:set(bubbles.list, bmaxim)
											total_empty-=1
											c+=1
										end
										buttons.read()
										buttons.homepopup(1)
									end
								end--for

								--Update
								for i=1,scan.len do
									scan.list[i].install,scan.list[i].state = "a",false
									for j=1,bubbles.len do
										if bubbles.list[j].iso and scan.list[i].path:lower() == bubbles.list[j].iso:lower() then
											scan.list[i].install,scan.list[i].state = "b",true
											break
										end
									end
								end
							end
						end

					end
					bubbles.len = #bubbles.list
				end

				if buttons.square then
					bubbles.list[scrids.sel].delete = not bubbles.list[scrids.sel].delete
					if bubbles.list[scrids.sel].delete then dels+=1 else dels-=1 end
				end

				if buttons.start then
					mark = not mark
					for i=1,bubbles.len do
						bubbles.list[i].delete = mark
						if mark then dels=bubbles.len else dels=0 end
					end
				end

				if isTouched(125,80,270,215) and touch.front[1].released then
					if click then
						click = false
						if crono2:time() <= 300 then -- Double click and in time to Go.
							-- Your action here.
							game.launch(bubbles.list[scrids.sel].id)
						end
					else
						-- Your action here.
						click = true
						crono2:reset()
						crono2:start()
					end
				end

				if crono2:time() > 300 then -- First click, but long time to double click...
					click = false
				end

			--edit
			else

				buttons.interval(20,12)

				if buttons.up then
					optsel-=1
					xscr_desc= 15
				end
				if buttons.down then
					optsel+=1
					xscr_desc= 15
				end

				if optsel > #options_edit + 2 then optsel = 1 end
				if optsel < 1 then optsel = #options_edit + 2 end

				if (buttons.left or buttons.right) and optsel != #options_edit + 1 then

					if buttons.left then bubbles.list[scrids.sel].lines[optsel]-=1 end
					if buttons.right then bubbles.list[scrids.sel].lines[optsel]+=1 end

					if optsel == 1 or optsel == 2 or optsel == 4 or optsel == 6 or optsel == 7 or optsel == 8 then			--Driver&Execute&psbutton&Plugins
						if bubbles.list[scrids.sel].lines[optsel] > 2 then bubbles.list[scrids.sel].lines[optsel] = 0 end
						if bubbles.list[scrids.sel].lines[optsel] < 0 then bubbles.list[scrids.sel].lines[optsel] = 2 end
					elseif optsel == 3 or optsel == 5 then																	--Customized&suspend
						if bubbles.list[scrids.sel].lines[optsel] > 1 then bubbles.list[scrids.sel].lines[optsel] = 0 end
						if bubbles.list[scrids.sel].lines[optsel] < 0 then bubbles.list[scrids.sel].lines[optsel] = 1 end
					elseif optsel == 9 then																					--CPU speed
						if bubbles.list[scrids.sel].lines[optsel] > 14 then bubbles.list[scrids.sel].lines[optsel] = 0 end
						if bubbles.list[scrids.sel].lines[optsel] < 0 then bubbles.list[scrids.sel].lines[optsel] = 14 end
					end

					bubbles.list[scrids.sel].update = true

				end

				if (buttons.accept and optsel == #options_edit + 2) and not bubbles.list[scrids.sel].exist then
					local new_path = osk.init(BUBBLES_PATH2GAME, bubbles.list[scrids.sel].iso or "", 128, __OSK_TYPE_DEFAULT, __OSK_MODE_TEXT)
					if not new_path or (string.len(new_path)<=0) then new_path = bubbles.list[scrids.sel].iso end
					bubbles.list[scrids.sel].iso = new_path

					if files.exists(bubbles.list[scrids.sel].iso) then
						bubbles.list[scrids.sel].exist = true
					else bubbles.list[scrids.sel].exist = false end

					--Update
					total_empty = 0
					for i=1,bubbles.len do
						if not bubbles.list[i].exist then
							total_empty += 1
						end
					end
					bubbles.list[scrids.sel].update = true
				end

				--Change Tittle (SFO)
				if (buttons.accept and optsel == #options_edit + 1) then

					local title = osk.init(STRINGS_TITLE_OSK, bubbles.list[scrids.sel].title or STRINGS_NAME_OSK, 52, __OSK_TYPE_DEFAULT, __OSK_MODE_TEXT)
					if title and (string.len(title)> 0) then
						-- Set SFO & TITLE
						local fp_sfo = io.open(bubbles.list[scrids.sel].path.."/sce_sys/PARAM.SFO", "r+")
						if fp_sfo then
	
							writeSfoStringField(fp_sfo, 0x108, 0x2C8, 52, title)

							--Close
							fp_sfo:close()

							local onAppInstallOld = onAppInstall
							function onAppInstall(step, size_argv, written, file, totalsize, totalwritten)
								return 10 -- Ok code
							end
							os.message(BUBBLES_EDIT_TITLE_WARNING)
							
							local res = game.installdir(bubbles.list[scrids.sel].path)
							if res == 1 then
								bubbles.list[scrids.sel].title = title
							end
							onAppInstall = onAppInstallOld
							bubbles.list[scrids.sel].update = true
						end
					end
				end

			end--not change

		end

		if buttons.cancel and not change then
			restart_cronopic()
			return false
		end

	end
end

function bubbles.edit(obj, simg)

	local tmp = files.listdirs("ux0:ABM/")

	if tmp then table.sort(tmp,function(a,b) return string.lower(a.name)<string.lower(b.name) end)
	else tmp = {} end

	local resources = { 
		{ name = "ICON0.PNG", 	 w = 128,	h = 128,	dest = "/sce_sys/icon0.png", },
		{ name = "STARTUP.PNG",  w = 280,	h = 158,	dest = "/sce_sys/livearea/contents/startup.png", },
		{ name = "PIC0.PNG", 	 w = 960,	h = 544,	dest = "/sce_sys/pic0.png", },
		{ name = "BG0.PNG", 	 w = 840,	h = 500,	dest = "/sce_sys/livearea/contents/bg0.png", },
		{ name = "BG.PNG", 	 	 w = 840,	h = 500,	dest = "/sce_sys/livearea/contents/bg.png" },
		{ name = "BOOT.PNG", 	 w = 480,	h = 272,	dest = "/data/boot.png", },
		{ name = "TEMPLATE.XML", w = 0,		h = 0,		dest = "/sce_sys/livearea/contents/", },
	}

	--FRAMEX.PNG 1 to 10
	for i=1,10 do
		table.insert(resources, { name = "FRAME"..i..".PNG", w = 0,	h = 0, dest = "/sce_sys/livearea/contents/", })
	end

	local find_png, inside, backl, manual_flag = false,false,{},false
	local bubble_color = 1
	local maximset = 10
	local scrids, newpath = newScroll(tmp, maximset),"ux0:ABM/"
	buttons.interval(12,5)
	while true do
		buttons.read()

		if back2 then back2:blit(0,0) end
		if snow then stars.render() end

		draw.fillrect(0,0,960,30, 0x64545353) --UP
		screen.print(480,5, BUBBLES_RE_EDIT, 1, color.white, color.blue, __ACENTER)
		screen.print(950,5, BUBBLES_COUNT.." "..scrids.maxim, 1, color.red, color.gray, __ARIGHT)

		if scrids.maxim > 0 then

			screen.print(15,35, newpath, 1, color.white,color.blue)
			local y = 75
			for i=scrids.ini, scrids.lim do

				if i == scrids.sel then
					if not inside then draw.fillrect(14,y-3,936,25,color.green:a(100))
					else draw.fillrect(14,y-3,682,25,color.green:a(100)) end
				end
				screen.print(20,y,tmp[i].name,1.0,color.white,color.blue,__ALEFT)

				y += 32
			end

			--Bar Scroll
			local ybar, h = 70, (maximset*32)-2
			draw.fillrect(3, ybar-2, 8, h, color.shine)
			--if scrids.maxim >= maximset then -- Draw Scroll Bar
				local pos_height = math.max(h/scrids.maxim, maximset)
				draw.fillrect(3, ybar-2 + ((h-pos_height)/(scrids.maxim-1))*(scrids.sel-1), 8, pos_height, color.new(0,255,0))
			--end

			--Blits previews
			if tmp[scrids.sel].img then
				tmp[scrids.sel].img:blit(700,84)
			end

			local x1 = screen.print(15,430, BUBBLES_EDIT_BB, 1, color.white, color.blue, __ALEFT)
			screen.print(15,455, obj.id, 1, color.white, color.blue, __ALEFT)
			local x2 = screen.print(15,490, obj.title, 1, color.white, color.blue, __ALEFT)
			
			if simg then
				local px = x1
				if x1 > x2 then px = x1 + 100 else px = x2 + 100 end
				screen.clip(px,450, 120/2)
					simg:center()
					simg:blit(px,450)
				screen.clip()
			end

			if inside and (find_png or manual_flag) then
				screen.print(480,523,BUBBLES_REINSTALL,1.0,color.green,color.gray,__ACENTER)

				--Print Streched
				screen.print(955,240,"<< L >>",0.9,color.white,color.blue,__ARIGHT)
				if tmp.nostretched then
					screen.print(955,260,SCAN_FULLBUBBLE,1,color.white,color.blue,__ARIGHT)
				else
					screen.print(955,260,SCAN_BB_NOTSTRETCHED,1,color.white,color.blue,__ARIGHT)
				end

				--Print Colors
				screen.print(955,300,"<- ->",0.9,color.white,color.blue,__ARIGHT)
				draw.fillrect(935,322,18,18, colors[bubble_color])
				draw.rect(935,322,18,18, color.white)
				screen.print(922, 322, "("..bubble_color..")", 1, color.white, color.blue, __ARIGHT)

			end

		else
			screen.print(480,230, BUBBLES_NOTRESOURCES, 1, color.white, color.red, __ACENTER)
		end

		if inside then
			screen.print(950,490, SYMBOL_BACK..": "..BUBBLES_GOTOBACK, 1, color.white, color.blue, __ARIGHT)
		else
			screen.print(480,523, SYMBOL_BACK..": "..BUBBLES_GOTOBACK, 1, color.white, color.blue, __ACENTER)
			screen.print(950,490, "SELECT: "..STRINGS_RESOURCES_ONLINE, 1, color.white, color.blue, __ARIGHT)
		end

		draw.fillrect(0,516,960,30, 0x64545353)--Down

		screen.flip()

		--Controls
		if buttons.cancel then
			if inside then
				newpath = files.nofile(newpath)
				tmp = files.listdirs(newpath)

				if tmp then table.sort(tmp,function(a,b) return string.lower(a.name)<string.lower(b.name) end)
				else tmp = {} end

				os.delay(750)

				find_png, inside, backlist, manual_flag = false,false,{},false
				maximset = 10
				scrids:set(tmp,maximset)
				if #backl>0 then
					if scrids.maxim == backl[#backl].maxim then
						scrids.ini = backl[#backl].ini
						scrids.lim = backl[#backl].lim
						scrids.sel = backl[#backl].sel
					end
					backl[#backl] = nil
				end

			else
				buttons.read() break
			end
		end

		--online
		if buttons.select and not inside then

			if back2 then back2:blit(0,0) end
				message_wait(STRINGS_RESOURCES_SEARCH)
			os.delay(500)

			bubbles.online(obj, simg, tmp)
			tmp = files.listdirs("ux0:ABM/")
			if tmp then table.sort(tmp,function(a,b) return string.lower(a.name)<string.lower(b.name) end)
			else tmp = {} end
			maximset = 10
			scrids:set(tmp,maximset)
		end

		if scrids.maxim > 0 then

			if (buttons.up or buttons.analogly < -60) then scrids:up() end
			if (buttons.down or buttons.analogly > 60) then scrids:down() end

			if buttons.accept and tmp[scrids.sel].directory then
				table.insert(backl, {maxim = scrids.maxim, ini = scrids.ini, sel = scrids.sel, lim = scrids.lim })
				inside = true
				newpath = "ux0:ABM/"..tmp[scrids.sel].name

				--MANUAL folder
				manual_flag = false
				if files.exists(newpath.."/Manual/") then manual_flag = true end

				tmp = {}
				local png = files.listfiles(newpath)
				if png and #png > 0 then
					table.sort(png,function(a,b) return string.lower(a.name)<string.lower(b.name) end)
					for i=1,#png do
						if png[i].ext:upper() == "PNG" or png[i].ext:upper() == "XML" then
							find_png = true
							for j=1,#resources do

								if (png[i].name:upper() == resources[j].name) then

									local noscaled = false
									if png[i].ext:upper() == "PNG" then

										png[i].img = image.load(png[i].path)

										if png[i].img then
											if png[i].name:upper() == "ICON0.PNG" then
												if png[i].img:getrealw() == 128 and png[i].img:getrealw() == 128 then
													noscaled = true
												end
											end
											png[i].img:resize(252,151)
											png[i].img:setfilter(__IMG_FILTER_LINEAR, __IMG_FILTER_LINEAR)
										end

									end
									table.insert(tmp, { name = png[i].name, path = png[i].path, ext = png[i].ext, img = png[i].img or nil,
														directory = png[i].directory or false })
									tmp.nostretched = true
									tmp.noscaled = noscaled

								end
							end--for resources

						end
					end--for png
				end

				if manual_flag then
					table.insert(tmp, { name = "Manual" })
				end

				maximset = #tmp
				scrids = newScroll(tmp, maximset)
			end

			--Bubbles Color
			if (buttons.right or buttons.left) and inside then

				if buttons.right then bubble_color += 1 end
				if buttons.left then bubble_color -= 1 end
			
				if bubble_color > #colors then bubble_color = 1 end
				if bubble_color < 1 then bubble_color = #colors end

			end

			--Full/Stretched
			if buttons.released.l and inside then
				tmp.nostretched = not tmp.nostretched
				for i=1,#tmp do
					if tmp[i].img and tmp[i].name:upper() == "ICON0.PNG" then
						local ws,hs = 252,151
						if tmp.noscaled then
							if not tmp.nostretched then ws,hs = 252,151 end
						else
							if not tmp.nostretched then ws,hs = 152,151 end
						end
						tmp[i].img:resize(ws,hs)
					end
				end
			end

			if buttons.start and inside and (find_png or manual_flag) then--hacer la reinstalación

				buttons.homepopup(0)

				local img = nil
				local path_tmp = "ux0:data/vpk_abm/"
				files.delete(path_tmp)
				files.mkdir(path_tmp)

				if back2 then back2:blit(0,0) end
				if snow then stars.render() end
				draw.fillrect(0,0,960,30, color.shine)
				screen.print(10,10,STRINGS_BACKUP)
				os.delay(250)
				screen.flip()

				--Backup All
				files.copy(obj.path.."/sce_sys/livearea/", path_tmp.."sce_sys/")
				files.copy(obj.path.."/sce_sys/package/", path_tmp.."sce_sys/")
				files.copy(obj.path.."/sce_sys/icon0.png", path_tmp.."sce_sys/")
				files.copy(obj.path.."/sce_sys/param.sfo", path_tmp.."sce_sys/")
				files.copy(obj.path.."/sce_sys/pic0.png", path_tmp.."sce_sys/")
				files.copy(obj.path.."/data/", path_tmp)

				for i=1,#resources do
					for j=1,#tmp do

						if tmp[j].name:upper() == resources[i].name then

							--Resources to 8bits
							if back2 then back2:blit(0,0) end
							if snow then stars.render() end

							if i < 7 then--no mayor a xml y frames

								img = image.load(tmp[j].path)
								if img then
									img:scale(75)
									img:center()
									img:blit(480,272)
								end

								draw.fillrect(0,0,960,30, color.shine)
								screen.print(10,10,STRINGS_CONVERTING)
								screen.print(950,10,resources[i].name,1, color.white, color.blue, __ARIGHT)
								screen.flip()

								if img then
									img:reset()

									local scale = false
									if tmp[j].name:upper() != "ICON0.PNG" then
										if img:getrealw() != resources[i].w or img:getrealh() != resources[i].h then
											img=img:copyscale(resources[i].w, resources[i].h)
											scale = true
										end
									end

									--i==2 STARTUP.PNG
									if i == 2 then
										--Fix Startup.png Forzar 8bits
										image.save(image.startup(img), obj.path..resources[i].dest, 1)
									else
										if __8PNG == 1 then

											if tmp[j].name:upper() == "ICON0.PNG" then
												if tmp.nostretched then
													if img:getrealw() != resources[i].w or img:getrealh() != resources[i].h then
														image.save(img:copyscale(128,128), obj.path..resources[i].dest, 1)
													else
														image.save(img, obj.path..resources[i].dest, 1)
													end
												else
													image.save(image.nostretched(img, colors[bubble_color]), obj.path..resources[i].dest, 1)
												end
											else
												if tmp[j].name:upper() == "BOOT.PNG" then
													image.save(img, obj.path..resources[i].dest)
												else
													image.save(img, obj.path..resources[i].dest, 1)
												end
											end
										else

											if scale then
												if tmp[j].name:upper() == "BOOT.PNG" then
													image.save(img, obj.path..resources[i].dest)
												else
													image.save(img, obj.path..resources[i].dest, 1)
												end
											else
												if tmp[j].name:upper() == "ICON0.PNG" then
													if tmp.nostretched then
														if img:getrealw() != resources[i].w or img:getrealh() != resources[i].h then
															image.save(img:copyscale(128,128), obj.path..resources[i].dest, 1)
														else
															image.save(img, obj.path..resources[i].dest, 1)
														end
													else
														image.save(image.nostretched(img, colors[bubble_color]), obj.path..resources[i].dest, 1)
													end
												end
											end

										end
									end
								end--if img

							else

								files.copy(tmp[j].path, obj.path..resources[i].dest)
									
								if i > 7 then
									img = image.load(tmp[j].path)
									if img then
										img:scale(75)
										img:center()
										img:blit(480,272)
									end

									draw.fillrect(0,0,960,30, color.shine)
									screen.print(10,10,STRINGS_CONVERTING)
									screen.print(950,10,resources[i].name,1, color.white, color.blue, __ARIGHT)
									screen.flip()

									if __8PNG == 1 then
										image.save(img, obj.path..resources[i].dest, 1)
									end
								end
							end
						end
					end
				end--for

				--MANUAL folder
				if files.exists(newpath.."/Manual/") then
					if back2 then back2:blit(0,0) end
					if snow then stars.render() end
					draw.fillrect(0,0,960,30, color.shine)
						screen.print(10,10,STRINGS_INSTALL_MANUAL)
					screen.flip()
					files.move(obj.path.."/sce_sys/Manual/", path_tmp.."sce_sys/")
					files.copy(newpath.."/Manual/", obj.path.."/sce_sys/")
				else
					--check Manual Bubble ?
					if files.exists(obj.path.."/sce_sys/Manual/001.png") then
						if back2 then back2:blit(0,0) end
						if snow then stars.render() end
						draw.fillrect(0,0,960,30, color.shine)
						if os.dialog(STRINGS_MANUAL_KEEP, STRINGS_INSTALL_MANUAL, __DIALOG_MODE_OK_CANCEL) == false then
							files.move(obj.path.."/sce_sys/Manual/", path_tmp.."sce_sys/")
						end
					end
				end

				--Install Bubble
				files.copy("ur0:shell/db/app.db",path_tmp)
				bubble_id,reinstall = obj.id,true
				local result = game.installdir(obj.path)
				if result != 1 then
					--Restore
					files.copy(path_tmp.."app.db", "ur0:shell/db/")
					files.move(path_tmp.."sce_sys/",obj.path)
					files.move(path_tmp.."data/",obj.path)
					custom_msg(STRINGS_ERROR_INST,0)
				end
				buttons.read()--flush
				files.delete(path_tmp)
				reinstall = false

				buttons.homepopup(1)

				buttons.read() break
			end

		end

	end--while

end
