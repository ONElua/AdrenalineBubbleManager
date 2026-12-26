--[[

    Licensed by Creative Commons Attribution-ShareAlike 4.0
   http://creativecommons.org/licenses/by-sa/4.0/
   
   Designed By Gdljjrod & DevDavisNunez.
   Collaborators: BaltaR4 & Wzjk.
   
]]

__PATH_TMP = "ux0:data/ABM/tmp/"
__PATH_RESOURCES = "ux0:ABM/"
files.mkdir(__PATH_TMP)
APP_REPO = "ONElua"
PROJECT_BUBBLES = "VitaBubbles"

--BUBBLES_PORT_I = channel.new("BUBBLES_PORT_I")
--BUBBLES_PORT_O = channel.new("BUBBLES_PORT_O")
--THID_THEME = thread.new("system/thread_bubbles.lua")
local urlb = 'https://raw.githubusercontent.com/ONElua/VitaBubbles/master/'

-- Download log for online resources (JSON / ZIP)
local function res_dl_log(line)
	files.mkdir("ux0:data/ABM/")
	local f = io.open("ux0:data/ABM/resources_dl_log.txt", "a")
	if f then
		f:write(os.date("%H:%M:%S") .. " | " .. tostring(line) .. "\n")
		f:close()
	end
end


pic_alpha,sorting = 0,0
function bubbles.online(obj, simg)

	local mge = BUBBLES_NOTRESOURCES
	local path_json = "https://raw.githubusercontent.com/%s/%s/master/NEWdatabase.json"
	local onNetGetFileOld = onNetGetFile; onNetGetFile = nil

	local raw = nil
	if not listbubbles then

		listbubbles = {}
		authors = {}

		local url = string.format(path_json, APP_REPO, PROJECT_BUBBLES)
		local local_json = "ux0:data/ABM/NEWdatabase.json"

--		files.delete("ux0:data/ABM/resources_dl_log.txt")
--		res_dl_log("=== resources online ===")

		-- http.down = RAM only; disk only on fallback
		local data, size = http.down(url)
		if data and size and size > 0 then
--			res_dl_log("JSON http.down OK size=" .. tostring(size) .. " (RAM, no write)")
			raw = data
		else
--			res_dl_log("JSON http.down FAIL -> http.download (disk)")
			files.delete(local_json)
			http.download(url, local_json)
			if files.exists(local_json) then
				raw = files.read(local_json)
				--res_dl_log("JSON http.download OK size=" .. tostring(files.size(local_json) or 0))
				--res_dl_log("JSON Write/Read disk OK")
			else
				--res_dl_log("JSON FAIL")
			end
		end

		--Debug
--		if files.exists("ux0:data/ABM/NEWdatabase.json") then raw = files.read("ux0:data/ABM/NEWdatabase.json") end

		--Parsing JSON
		if raw then
			local not_err,supertb = true,{}
			not_err, supertb = pcall(json.decode, raw)
			if not_err then
				if supertb then
					local list = supertb["content"]
					authors = supertb["authors"]
					if #list > 1 then table.sort(list ,function (a,b) return string.lower(a.title)<string.lower(b.title) end) end
					if #authors > 1 then table.sort(authors, function (a,b) return string.lower(a)<string.lower(b) end) end

					for i=1,#authors do
						listbubbles[i] = {}
					end

					for i=1,#list do
						for j=1,#authors do
							if (string.lower(list[i].author) == string.lower(authors[j])) then
								table.insert(listbubbles[j],list[i])
								listbubbles.total = #list
							end
						end
					end

				end
			else
				mge = STRINGS_RESOURCES_ERROR_DECODE
			end
		else
			mge = STRINGS_RESOURCES_ERROR_BASE
		end

	end--not listbubbles
	onNetGetFile = onNetGetFileOld

	local maxim,xscr1,xscr2,xscr3,xscr_title,sel = 10,25,760,30,15,1
	--Scrolls
	if #authors > 0 then
		for i=1,#authors do
			listbubbles[i].scroll = newScroll(listbubbles[i],maxim)
		end
	else
		listbubbles[sel] = {}
		listbubbles[sel].scroll = newScroll(listbubbles[sel],maxim)
	end

	local onNetGetFileOld = onNetGetFile; onNetGetFile = nil
	--Get previews
	if #listbubbles[sel] > 0 then
		for i=1,#listbubbles[sel] do
			power.tick(__POWER_TICK_ALL)

			if back2 then back2:blit(0,0) end
			message_wait(STRINGS_RESOURCES_ONLINE.."\n\n         "..i.."/"..#listbubbles[sel])

			if listbubbles[sel][i].icon0 then
				if not files.exists(__PATH_TMP..listbubbles[sel][i].icon0) then
					http.download(urlb..listbubbles[sel][i].icon0, __PATH_TMP..listbubbles[sel][i].icon0)
				--	BUBBLES_PORT_O:push({ icon0 = listbubbles[sel][i].icon0, itls = tostring(__ITLS) })
				end
				listbubbles[sel][i].preview = image.load(__PATH_TMP..listbubbles[sel][i].icon0)
				if listbubbles[sel][i].preview then
					--listbubbles[sel][i].preview:resize(200,128)
					listbubbles[sel][i].preview:setfilter(__IMG_FILTER_LINEAR, __IMG_FILTER_LINEAR)
				end
			end

		end
	end
	onNetGetFile = onNetGetFileOld
	os.delay(25)

	buttons.interval(12,5)
	while true do
		buttons.read()
		power.tick(__POWER_TICK_ALL)
		if back2 then back2:blit(0,0) end
		if snow then stars.render() end

		-- Modern header
		draw.fillrect(0,0,960,35, color.shine)
		screen.print(480,8,STRINGS_RESOURCES_ONLINE,1,color.white, color.blue,__ACENTER)

		if listbubbles[sel].scroll.maxim > 0 then

			screen.print(950,8,listbubbles[sel].scroll.maxim.."/"..listbubbles.total, 1, color.yellow, color.gray, __ARIGHT)
			screen.print(10,8, sel.."/"..#authors, 1, color.yellow, color.gray, __ALEFT)

			-- Author bar
			draw.fillrect(0,35,960,28, color.new(80,80,80,200))
			if screen.textwidth("<- "..STRINGS_RESOURCES_AUTHOR.." : "..listbubbles[sel][listbubbles[sel].scroll.sel].author.." ->") > 715 then
				xscr1 = screen.print(xscr1, 40,STRINGS_RESOURCES_AUTHOR.." : "..listbubbles[sel][listbubbles[sel].scroll.sel].author,1,color.yellow,color.gray,__SLEFT,700)
			else
				screen.print(25, 40,"<- "..STRINGS_RESOURCES_AUTHOR.." : "..listbubbles[sel][listbubbles[sel].scroll.sel].author.." ->",1,color.yellow,color.gray,__ALEFT)
			end

			local y = 80
			for i=listbubbles[sel].scroll.ini,listbubbles[sel].scroll.lim do

				if i == listbubbles[sel].scroll.sel then draw.fillrect(10,y-6,710,28,color.shine:a(80)) end

				screen.clip(0,32,710,390)
					if files.exists(__PATH_RESOURCES..listbubbles[sel][i].id) then colora = color.green else colora = color.white end

					if i == listbubbles[sel].scroll.sel then

						if screen.textwidth(listbubbles[sel][i].title) > 600 then
							xscr3 = screen.print(xscr3, y, listbubbles[sel][i].title, 1, colora, color.gray, __SLEFT, 680)
						else
							screen.print(20,y, listbubbles[sel][i].title, 1, colora, color.gray)
						end
					else
						screen.print(20,y, listbubbles[sel][i].title, 1, colora, color.gray)
					end

					if listbubbles[sel][i].update then screen.print(17,y,'*',1,color.green,color.shine:a(135)) end
				screen.clip()

				y+=30

			end--for

			-- Right panel
			draw.fillrect(730,70, 220,320, color.new(60,60,60,200))
			draw.rect(730,70, 220,320, color.white)
			
			-- Preview
			draw.fillrect(760,85, 160,160, color.new(40,40,40,255))
			draw.rect(760,85, 160,160, color.shine)
			if listbubbles[sel][listbubbles[sel].scroll.sel].preview then
				local prev = listbubbles[sel][listbubbles[sel].scroll.sel].preview
				local pw, ph = prev:getw(), prev:geth()
				local px = 760 + (160 - pw) / 2
				local py = 85 + (160 - ph) / 2
				prev:blit(px, py)
			else
				if pic_alpha < 255 then
					pic_alpha += 02
					if not angle then angle = 0 end
					angle += 20
					if angle > 360 then angle = 0 end
					draw.framearc(840, 165, 25, color.shine:a(125), 0, 360, 20, 30)
					draw.framearc(840, 165, 25, color.gray:a(200), angle, 90, 20, 30)
				else
					pic_alpha = 0
				end
			end

			screen.print(840, 255, listbubbles[sel].scroll.sel.."/"..listbubbles[sel].scroll.maxim,1,color.white,color.gray,__ACENTER)

			-- Info
			screen.print(840, 285, STRINGS_RESOURCES_ID,1,color.green,color.gray,__ACENTER)
			local id_text = listbubbles[sel][listbubbles[sel].scroll.sel].id or STRINGS_UNKNOWN
			local id_width = screen.textwidth(id_text)
			if id_width > 150 then
				screen.clip(760, 305, 160, 24)
				xscr2 = screen.print(xscr2, 310, id_text,1,color.white,color.gray,__SLEFT,150)
				screen.clip()
			else
				screen.print(840, 310, id_text,1,color.white,color.gray,__ACENTER)
			end

			screen.print(840, 340, STRINGS_RESOURCES_MANUAL,1,color.green,color.gray,__ACENTER)
			if listbubbles[sel][listbubbles[sel].scroll.sel].manual then
				screen.print(840, 362, STRINGS_OPTION_MSG_YES,1,color.white,color.gray,__ACENTER)
			else
				screen.print(840, 362, STRINGS_OPTION_MSG_NO,1,color.white,color.gray,__ACENTER)
			end

			--Bar Scroll
			local ybar, h = 74, (maxim*30)-2
			draw.fillrect(3, ybar-2, 8, h, color.shine)
			local pos_height = math.max(h/listbubbles[sel].scroll.maxim, maxim)
			draw.fillrect(3, ybar-2 + ((h-pos_height)/(listbubbles[sel].scroll.maxim-1))*(listbubbles[sel].scroll.sel-1), 8, pos_height, color.new(0,255,0))

		else
			screen.print(480,230, mge, 1, color.white, color.red, __ACENTER)
		end

		-- Bubble info panel (extends to bottom)
		draw.fillrect(0,430,960,114, color.new(50,50,50,180))

		screen.print(15,442, BUBBLES_EDIT_BB, 1, color.white, color.blue, __ALEFT)
		screen.print(15,465, obj.id, 1, color.white, color.blue, __ALEFT)

		local title_text = obj.title or ""
		local title_width = screen.textwidth(title_text)
		if title_width > 650 then
			screen.clip(15, 485, 700, 25)
			xscr_title = screen.print(xscr_title, 490, title_text, 1, color.white, color.blue, __SLEFT, 690)
			screen.clip()
		else
			screen.print(15, 490, title_text, 1, color.white, color.blue, __ALEFT)
			xscr_title = 15
		end

		if simg then
			local px = 840
			screen.clip(px,488, 55)
				simg:center()
				simg:blit(px,488)
			screen.clip()
		end
		screen.print(480,520, SYMBOL_BACK..": "..BUBBLES_GOTOBACK, 1, color.white, color.blue, __ACENTER)

		screen.flip()

		--if buttons.select then error("FTP") end

		--Ctrls
		if listbubbles[sel].scroll.maxim > 0 then

			if buttons.released.left or buttons.released.right then

				--local vbuff = screen.buffertoimage()
				for i=1,#listbubbles[sel] do
					listbubbles[sel][i].preview = nil
				end
				collectgarbage("collect")
				os.delay(500)

				if buttons.released.left then sel -=1 else sel +=1 end
				if sel > #authors then sel = 1 end
				if sel < 1 then sel = #authors end

				if vbuff then vbuff:blit(0,0) elseif back2 then back2:blit(0,0) end
				message_wait()
				os.delay(50)

				pic_alpha,xscr1 = 0,25
				local onNetGetFileOld = onNetGetFile; onNetGetFile = nil
				if #listbubbles[sel] > 0 then
					for i=1,#listbubbles[sel] do
						power.tick(__POWER_TICK_ALL)

						if vbuff then vbuff:blit(0,0) elseif back2 then back2:blit(0,0) end
						message_wait(STRINGS_RESOURCES_ONLINE.."\n\n         "..i.."/"..#listbubbles[sel])

						if listbubbles[sel][i].icon0 then
							if not files.exists(__PATH_TMP..listbubbles[sel][i].icon0) then
								http.download(urlb..listbubbles[sel][i].icon0, __PATH_TMP..listbubbles[sel][i].icon0)
								--BUBBLES_PORT_O:push({ icon0 = listbubbles[sel][i].icon0, itls = tostring(__ITLS) })
							end
							listbubbles[sel][i].preview = image.load(__PATH_TMP..listbubbles[sel][i].icon0)
							if listbubbles[sel][i].preview then
								--if listbubbles[sel][i].preview:getrealw() != 128 and listbubbles[sel][i].preview:getrealw() != 128 then
								--	os.dialog(listbubbles[sel][i].icon0)idolmaster
								--end
								--listbubbles[sel][i].preview:resize(200,128)
								listbubbles[sel][i].preview:setfilter(__IMG_FILTER_LINEAR, __IMG_FILTER_LINEAR)
							end
						end

					end
				end
				onNetGetFile = onNetGetFileOld
			end

			if buttons.up or buttons.analogly < -60 then
				if listbubbles[sel].scroll:up() then xscr2,xscr3 = 760,30
					pic_alpha = 0
					
				end
			end
			if buttons.down or buttons.analogly > 60 then
				if listbubbles[sel].scroll:down() then xscr2,xscr3 = 760,30
					pic_alpha = 0
					
				end
			end

			if buttons.square then
				listbubbles[sel][listbubbles[sel].scroll.sel].update = not listbubbles[sel][listbubbles[sel].scroll.sel].update
			end

			if buttons.triangle then
				for i=1,#listbubbles do
					listbubbles[i].update = false
				end
			end

			if buttons.accept then

				listbubbles[sel][listbubbles[sel].scroll.sel].update = true

				local cont_resources = 0
				for i=1,#listbubbles[sel] do
					if listbubbles[sel][i].update then cont_resources += 1 end
				end
				TResources = cont_resources

				NResources = 0
				for i=1,#listbubbles[sel] do
					if listbubbles[sel][i].update then

						local url_bubbles = string.format("https://raw.githubusercontent.com/%s/%s/master/%s.zip", APP_REPO, PROJECT_BUBBLES, listbubbles[sel][i].id)
						local path = string.format(__PATH_TMP.."%s.zip", listbubbles[sel][i].id)

						bubble_id = listbubbles[sel][i].id
						NResources += 1
						iconpreview = image.load(__PATH_TMP..listbubbles[sel][i].icon0)
						--if iconpreview then iconpreview:resize(200,128) end

						--res_dl_log("ZIP id=" .. tostring(listbubbles[sel][i].id))
						--res_dl_log("ZIP url=" .. url_bubbles)
						--res_dl_log("ZIP dest=" .. path)

						-- Large packs: always http.download to disk (not RAM)
						local ok_zip = false
						files.delete(path)
						http.download(url_bubbles, path)
						if files.exists(path) then
							ok_zip = true
							--res_dl_log("ZIP http.download OK size=" .. tostring(files.size(path) or 0))
						else
							--res_dl_log("ZIP FAIL (file missing)")
						end

						if ok_zip then
							if files.extract(path, __PATH_RESOURCES) == 1 then
								mge = listbubbles[sel][i].id..'\n\n'..STRINGS_RESOURCES_INSTALLED
								--res_dl_log("EXTRACT OK")
							else
								mge = listbubbles[sel][i].id..'\n\n'..STRINGS_RESOURCES_ERROR_UNPACK
								--res_dl_log("EXTRACT FAIL")
							end
						else
							mge = listbubbles[sel][i].id..'\n\n'..STRINGS_RESOURCES_ERROR_DOWNLOAD
						end
						--Clean
						files.delete(path)
						bubble_id,iconpreview = "",nil
						listbubbles[sel][i].update = nil

						if back2 then back2:blit(0,0) end
							message_wait(mge)
						os.delay(500)
						
					end
				end	--for list
				NResources, TResources = 0,0
				os.delay(500)
			end

		end

		if buttons.released.cancel then
			buttons.read()
			collectgarbage("collect")
			os.delay(500)
			break
		end
	
	end--while
end
