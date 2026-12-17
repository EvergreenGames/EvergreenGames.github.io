pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- rudimentary
-- bY aETHERPIXEL
-- mADE WITH celestial 1.0
local _g,_pal=_ENV,pal
function _init()
	cartdata"aethers_rudimentary"--save data
	poke(0x5f2d,1)--devkit
	poke(0x5f5c,255)--no input repeat
	poke(0x5f36,0x40)--no text scroll
	connected_rooms,do_outlines=true
	--menu & cart setup
	got_berries,room,wind={},{dx=15,dy=15,pw=128,ph=128},split"0,0"
	for i,n in pairs(split"ggtick,_rticks,rticks,_ticks,ticks,seconds,minutes,timescale,time_acum,sfx_timer,ui_timer,camrx,camry,camtx,camty,zoom_scale,target_zs,jbuffer,dbuffer,debug,do_epileptics,do_vfx,impact_frms,screenshake,bg_idx") do
		_ENV[n]=split"0,0,0,0,0,0,0,1,0,256,0,0,0,0,0,1,1,0,0,0,true,true,0,0,1"[i]
	end
	menuitem(1,"set checkpoint",function() set_checkpoint() end)
	menu_opt(2,"do_practice")
	menu_opt(3,"do_vfx")
	menu_opt(4,"do_epileptics")
	menuitem(5,"reset progress",function()
		if do_practice and roomid then
			min_rticks[roomid]=nil
		else
			for i=0,5 do
				dset(i,0)
			end
		end
	end)
	--title screen
	music(unsplit"40,500,7")
	create_vfx()
end

--[[custom controls]
	- oNLY SUPPORTS a-z INPUTS.
	- nUMBERS ARE BUTTONS, STRINGS ARE KEYBOARD CHARS.]]
keyprs,lastprs,ctrls={},{},{
	["⬆️"]=⬆️,
	["⬇️"]=⬇️,
	["⬅️"]=⬅️,
	["➡️"]=➡️,
	["🅾️"]=🅾️,
	["❎"]=❎,
	look="s",
	kill="r",
	checkpoint="f",
	debug="d",
	frwd="e",
	bkwd="q"
}

function key(name)
	return keyprs[name]
end

function keyp(name)
	return keyprs[name] and not lastprs[name]
end

--utility functions
function appr(v,tval,amount)
	return v>tval
		and max(v-amount,tval)
		or min(v+amount,tval)
end

function sign(v)
	return v!=0 and sgn(v) or 0 
end

function tbl_copy(t)
	if type(t)!="table" then
		return t
	end
	local tbl={}
	for a,b in pairs(t) do
		tbl[a]=tbl_copy(b)
	end
	return setmetatable(tbl,getmetatable(t))
end

function unsplit(data,s)
	return unpack(split(data,s))
end

--misc functions
function create_vfx()
	wind_parts,clouds={},{}
	for i=0,15 do
		add(wind_parts,{x=rnd(room.dx<<3),y=rnd(room.dy<<3),xv=0,yv=0,clr=6+rnd"2"})
		add(clouds,{x=rnd(room.pw),y=rnd(room.ph),xv=1+rnd"2",dx=31+rnd"32"})
	end
end

function dg(i,v)
	return dget(i)!=0 and dget(i) or (v or 0)
end

function menu_opt(i,n)
	menuitem(i,sub(n,4)..": "..(_ENV[n] and "on" or "off"),function()
		_ENV[n]=not _ENV[n]
		menu_opt(i,n)
	end)
end

function psfx(num,dur)
	if (sfx_timer==0) sfx(num) sfx_timer=dur or 4
end
-->8
-- [update loop]

function _update()
	--get controls & player input
	for name,inp in pairs(ctrls) do
		lastprs[name]=keyprs[name]
		keyprs[name]=type(inp)=="number" and btn(inp) or stat(28,ord(inp)-93)
	end
	--axis & buffers
	h_inp,v_inp,jbuffer,dbuffer=tonum(key"➡️")-tonum(key"⬅️"),tonum(key"⬇️")-tonum(key"⬆️"),keyp"🅾️" and 4 or max(jbuffer-1),keyp"❎" and 4 or max(dbuffer-1)
	if (keyp"debug") debug+=1 debug%=3
	if (keyp"checkpoint") set_checkpoint()
	if keyp"kill" and roomid then
		--remove entry data
		pause_plr=false
		if plr then
			kill_plr()
		else
			--reset checkpoint & reload room
			_g._ticks,_g._rticks,checkpoint,plr_entrydata=0,0
			load_room(roomid,true)
		end
	end
	--move rooms | practice mode
	if roomid and do_practice then
		local dir=tonum(keyp"frwd",true)-tonum(keyp"bkwd")
		if (dir!=0) load_room(((roomid+dir-1)%#room_data)+1,true)
	end
	--timescale & impact frames
	if (impact_frms>=1) impact_frms-=1 return
	time_acum+=timescale
	while time_acum>=1 do
		time_acum-=1
		--timer
		ticks+=1
		if do_timer then
			ggtick=ticks
			if ticks%30==0 then
				seconds+=1
				minutes+=seconds\60
				seconds%=60
			end
		end
		--variable counters
		ui_timer,sfx_timer=max(ui_timer-1),max(sfx_timer-1)
		zoom_scale+=target_zs-zoom_scale>>3
		--update objects
		for _ENV in all(obj) do
			(type.update or stat)(_ENV)
		end
		--camera
		local dz=zoom_scale-1<<7
		if (key"look") camtx,camty=mid(-dz,camtx,dz+room.pw-128)+h_inp*32*zoom_scale,mid(-dz,camty,dz+room.ph-128)+v_inp*32*zoom_scale
		camrx+=camtx-camrx>>3
		camry+=camty-camry>>3
		camx,camy=mid(camrx,room.pw-128),mid(camry,room.ph-128)
		--title screen
		if title_fade then
			title_fade=max(title_fade-1)
			if title_fade==1 then
				--load save data
				for i,n in pairs(split"max_dashes,ticks,seconds,minutes,deaths") do
					_ENV[n]=dg(i)
				end
				music"0"
				load_room(dg(0,1))
				do_timer=true
			end
		elseif jbuffer|dbuffer!=0 then
			title_fade=51
			music"-1"
			sfx"38"
		end
	end
end
-->8
-- [draw loop]

function _draw()
	cls""
	--title screen
	if title_fade!=0 then
		if title_fade then
			for i=1,15 do
				pal(i,title_fade<=10 and ceil(title_fade*.2) or ticks%10<5 and 7 or i)
			end
		end
		--credits
		map(unsplit"16,5,36,32,7,4")
		sfx_timer*=.75//temp variable
		?"🅾️/❎\r\*3\-0\+dp\f6\^horiginal game by\r\+in\^h\fdmADDY tHORSON & nOEL bERRY\r\+ip\^h\fcmod by\r\+in\^h\fdaETHERPIXEL",54+sfx_timer,67,13
	else
	--not title screen
		cls(split"0,2"[bg_idx] or ticks*.2)
		--camera
		screenshake=max(screenshake-1)
		local s=do_epileptics and screenshake or 0
		local cx,cy=camx+rnd(s)-s*.5,camy+rnd(s)-s*.5
		camera(cx,cy)
		--clouds update & draw
		if do_vfx then
			color(split"1,14"[bg_idx] or 2)
			for _ENV in all(clouds) do
				x+=xv*_g.timescale
				if x>=_g.room.pw then
					x,y=-dx,_g.rnd(_g.room.ph)
				end
				rectfill(x,y,x+dx,y+8)
			end
		end
		--outline
		if do_outlines then
			pal(split"0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0")
			pal=stat
			for _,d in pairs(split"-1 0,1 0,0 -1,0 1") do
				local dx,dy=unsplit(d," ")
				camera(cx+dx,cy+dy)
				draw_map"6"
				for _,_ENV in pairs(obj) do
					(type.draw or stat)(_ENV)
				end
			end
			pal=_pal
			pal""
			camera(cx,cy)
		end
		--room border draw
		local dx,dy=room.pw-1,room.ph-1
		color(split"2,14"[bg_idx or 1])
		for i=1,16,4 do
			if (room_exits[roomid][(i+3)\4]==0) line(unpack({0,0,dx,0,0,dy,dx,dy,0,0,0,dy,dx,0,dx,dy},i,i+3))
		end
		--background
		draw_map"4"
		draw_obj"0"
		--foreground
		draw_map"2"
		draw_obj"1"
		draw_obj"2"
	end
	--wind overlay
	if do_vfx then
		local wx,wy=unpack(wind)
		local windy=wx|wy!=0
		for _ENV in all(wind_parts) do
			xv+=(windy and wx<<3 or sin(_g.ticks*.01)+_g.rnd"2"-1)-xv>>3
			yv+=(windy and wy<<3 or .25)-yv>>3
			x+=xv
			y+=yv
			x%=_g.room.pw
			y%=_g.room.ph
			line(x,y,x-xv,y-yv,clr)
		end
	end
	--hitboxes
	if debug!=0 then
		for _ENV in all(obj) do
			if hitbox then
				local dx,dy=x+hitbox[1],y+hitbox[2]
				rect(dx,dy,dx+hitbox[3],dy+hitbox[4],hitbox[5])
			end
		end
	end
	--zoom
	if (zoom_scale!=1) zoom()
	--ui
	camera()
	if ui_timer!=0 then
		--timer & ui outline
		draw_timer(3,3)
		rectfill(unsplit"2,9,8,26,0")
		--icons & text
		set_hairpal(max_dashes)
		?"\#0"..split"tRUESKIP,gEMSKIP,mULTI-dASH"[min(3,max_dashes+1)].."\n\f7"..deaths.."\n"..#got_berries,unsplit"9,9,8"
		sspr(unsplit"80,0,5,5,3,9,5,5")
		pal()
		sspr(unsplit"85,0,5,5,3,15,5,5")
		sspr(unsplit"90,0,5,5,3,21,5,5")
		--title
		local title=room.title!=0 and room.title or ""
		local dx=?title,0,-64
		?"\#0"..title,65-dx*.5,61,6
	end
	--practice mode ui
	if roomid and do_practice then
		hud_x,hud_y=ui_timer!=0 and 48 or 2,2
		for m in all(hud_top) do
			prac_modules[m]:draw()
			hud_x+=prac_modules[m].width
		end
		hud_x,hud_y=2,113
		for m in all(hud_bottom) do
			prac_modules[m]:draw()
			hud_x+=prac_modules[m].width
		end
	end
	--debug
	if debug==2 then
		?"\#0mem: "..0.048828*stat"0".."%",1,1,8
		?"\#0cpu: "..100*stat"1".."%"
	end
end

--draw functions
function draw_obj(_layer)
	for _ENV in all(obj) do
		(layer==_layer and type.draw or stat)(_ENV)
	end
end

function draw_map(layer)
	map(room.x,room.y,0,0,room.dx+1,room.dy+1,layer)
end

function draw_timer(x,y)
	?"\#0\f7"..two_digit_string(minutes\60)..":"..two_digit_string(minutes%60)..":"..two_digit_string(seconds).."."..two_digit_string(ggtick%30*10/3&-1),x,y
end

function two_digit_string(val)
	return sub("0"..val,-2)
end

function zoom()
	local m=flr(64/zoom_scale+.5)
	local lo,w=64-m,m<<1
	camera()
	palt"0"
	poke(0x5f54,0x60)
	sspr(mid(lo+flr(camrx-camx),128-w),mid(lo+flr(camry-camy),128-w),w,w,0,0,128,128)
	poke(0x5f54,0)
	pal()
end
-->8
-- [player class]

player={
	init=function(_ENV)
		if checkpoint then
			--load from checkpoint
			for i,v in pairs(tbl_copy(checkpoint)) do
				_ENV[i]=v
			end
		else
			--generate vars
			hitbox,dashes,xv,yv,dash_frms,dash_effect,coy_frms=split"1,3,5,4,7",max_dashes,unsplit"0,0,0,0,0,0,0"
			create_hair(_ENV)
		end
		_g.plr,_g.jbuffer,_g.dbuffer=_ENV,key"🅾️" and 4 or jbuffer,key"❎" and 4 or dbuffer
	end,
	update=function(_ENV)
		--movement
		move_obj(_ENV,xv,yv)
		--wind movement
		if (dash_effect<=0) move_obj(_ENV,wind[1],get_grounded(_ENV) and 0 or wind[2])
		--anti-dash fields
		nodash=false
		for o in all(anti_dashes) do
			local dx,dy=x-o.x,y-o.y
			local a=atan2(dx,dy)
			if (dx*cos(a)+dy*sin(a)<=o.r) nodash=true break
		end
		update_hair(_ENV)
		if (pause_plr) return
		--spike death
		local tx,ty=x+hitbox[1],y+hitbox[2]
		local dx,dy=tx+hitbox[3],ty+hitbox[4]
		local hits={[79]=dy%8>=6 and yv>=0,[95]=ty%8<=2 and yv<=0,[111]=tx%8<=2 and xv<=0,[127]=dx%8>=6 and xv>=0}
		for ty=max(ty\8),min(room.dy,dy\8) do
			for tx=max(tx\8),min(room.dx,dx\8) do
				if (hits[tile_at(tx,ty)]) kill_plr() return
			end
		end
		--bottom death
		if (y>edge_val"dy"+6) kill_plr() return
		--hazard death
		for _ENV in all(hazards) do
			if (pcol(_ENV)) kill_plr() return
		end
		--grace/dash refresh & anims | tsp = torso, lsp = legs
		coy_frms=max(coy_frms-1)
		local grounded=get_grounded(_ENV)
		if grounded then
			coy_frms,tsp,lsp=6,1+v_inp%3,abs(xv)<=.25 and (v_inp==-1 and 8 or 5) or 6+ticks\2%4
			if (dashes<max_dashes) dashes=max_dashes psfx"54"
			if (not was_grounded) init_smoke(_ENV)
		else
			x+=h_inp
			if tflag(_ENV,unsplit"0,0,0") or scol(_ENV) then
				--wallslide
				tsp,lsp=0,4
			else
				--falling look dir
				tsp,lsp=yv>=.25 and 2 or yv<=-.25 and 3 or 1,6
			end
			x-=h_inp
		end
		--dashing
		dash_effect-=1
		if dash_frms>=1 then
			dash_frms-=1
			xv,yv=appr(xv,h_dtarget,h_dashaccel),appr(yv,v_dtarget,v_dashaccel)
			init_smoke(_ENV)
		else
		--not dashing
			--accel/decel
			xv=abs(xv)<=1 and appr(xv,key"look" and 0 or h_inp,not grounded and .4 or tflag(_ENV,unsplit"0,1,4") and .05 or .6) or appr(xv,sign(xv),.15)
			--gravity
			local maxfall,gravity=2,abs(yv)<=.15 and .105 or .21
			if not grounded then
				--wallslide
				if h_inp!=0 then
					x+=h_inp
					if tflag(_ENV,unsplit"0,0,0") and not tflag(_ENV,unsplit"0,0,4") or scol(_ENV) then
						maxfall=.4
						if (ticks%4==0) init_smoke(_ENV,h_inp*5)
					end
					x-=h_inp
				end
				--apply gravity
				yv=appr(yv,maxfall,gravity)
			end
			--jump
			if jbuffer>0 then
				if coy_frms>0 then
					--normal jump
					psfx"1"
					init_smoke(_ENV,0,4)
					yv,_g.jbuffer,coy_frms=unsplit"-2,0,0"
				else
					--wall jump
					local wall_dir=tflag(_ENV,unsplit"-3,0,0") and -1 or tflag(_ENV,unsplit"3,0,0") and 1 or 0
					x+=3
					if (scol(_ENV)) wall_dir=1
					x-=6
					if (scol(_ENV)) wall_dir=-1
					x+=3
					if wall_dir!=0 then
						psfx"2"
						init_smoke(_ENV,wall_dir*6)
						xv,yv,_g.jbuffer,coy_frms=wall_dir*-2,unsplit"-2,0,0"
					end
				end
			end
			--dash
			if not nodash and dbuffer!=0 then
				if dashes>=1 then
					--successful dash
					psfx"3"
					_g.screenshake,_g.impact_frms,_g.dbuffer,dash_frms,dash_effect,h_dashaccel,v_dashaccel=unsplit"4,2,0,4,10,1.5,1.5"
					dashes-=1
					init_smoke(_ENV)
					local m=h_inp*v_inp==0 and 5 or 3.5355339059
					xv,yv=h_inp|v_inp==0 and (xflip and -1 or 1) or h_inp*m,v_inp*m
					h_dtarget,v_dtarget=sign(xv)<<1,sign(yv)<<1
					--dash decel
					if (yv<0) v_dtarget*=.75
					if (yv!=0) h_dashaccel*=.70710678118
					if (xv!=0) v_dashaccel*=.70710678118
				else
					--failed dash
					if (ticks%4==0) psfx"9" init_smoke(_ENV)
				end
			end
		end
		--room borders & transitions | for non-connected rooms, disable the corresponding lines
		local exits,l,r,last=room_exits[roomid],-hitbox[1],edge_val"dx",room.y
		local exit=exits[x>63 and 4 or 3]
		--horizontal
		if exit!=0 and (x<l or x>r) then
			load_room(exit)
			if plr and connected_rooms then
				--keep parity
				x=x>63 and l+(x-l)%2 or edge_val"dx"-(edge_val"dx"-x)%2
				--adjust ypos
				y+=last-room.y<<3
				transition()
			else
				_g.plr=nil return
			end
		end
		--vertical
		exits=room_exits[roomid]
		local u,d,last,exit=-1-hitbox[2],edge_val"dy"-1,room.x,exits[y>63 and 2 or 1]
		if exit!=0 and (y<u or y>d) then
			load_room(exit)
			if plr and connected_rooms then
				--keep parity
				if y>63 then
					y=u+(y-u)%2
				else
					d=edge_val"dy"-1
					y,yv=d-(d-y)%2,min(yv,-2)
				end
				--adjust xpos
				x+=last-room.x<<3
				transition()
			else
				_g.plr=nil return
			end
		end
		if (exit==0 and y<u+1) y,yv=u+1,0
		--camera, flip, & smoke
		_g.camtx,_g.camty=x-59,y-59
		if key"look" and h_inp!=0 then
			xflip=h_inp==-1
		elseif xv!=0 then 
			xflip=xv<0
		end
		was_grounded=grounded
	end,
	draw=function(_ENV)
		--keep x on-screen
		local exits=room_exits[roomid]
		local cx=mid(-min(exits[3],1)-hitbox[1],x,edge_val"dx"+min(exits[4],1))
		if (cx!=x) x,xv=cx,0
		--draw hair
		set_hairpal(nodash and 0 or dashes,true)
		draw_hair(_ENV)
		--draw player
		spr(tsp,x,y,1,1,xflip)
		spr(lsp,x,y,1,1,xflip)
		pal()
	end
}

--hair functions
function create_hair(_ENV)
	hair={}
	for i=0,5 do
		add(hair,{x=x,y=y})
	end
end

function draw_hair(_ENV)
	for i,_ENV in ipairs(hair) do
		local s=mid(1,4-i,2)
		circfill(x,y,s,s==2 and 8 or 2)
	end
end

function set_hairpal(dashes,flash)
	if dashes==0 then
		pal(split"1,13,3,4,5,6,7,12,9,10,11,12,13,14,15")
	elseif dashes>=2 then
		local hairflash=do_epileptics and flash and ticks%12>=6
		pal(8,hairflash and 9 or 14)
		pal(2,hairflash and 14 or 13)
	end
end

function update_hair(_ENV)
	local last={x=x+(xflip and 5 or 3),y=y+4}
	for _,_ENV in ipairs(hair) do
		x+=(last.x-x)*.6
		y+=(last.y-y+.5)*.6
		last=_ENV
	end
end

function edge_val(axis)
	local off=tonum(axis=="dx")
	return (room[axis]+1<<3)-plr.hitbox[1+off]-plr.hitbox[3+off]
end

function get_grounded(_ENV)
	y+=1
	local grounded=tflag(_ENV,0,0,0) or bottom(_ENV)%8==0 and tflag(_ENV,0,hitbox[4],3) or scol(_ENV)
	y-=1
	return grounded
end

function kill_plr()
	del_obj(plr)
	init_obj(plr_death,plr.x,plr.y)
end

function set_checkpoint()
	checkpoint,_ticks,_rticks=tbl_copy(plr),ticks,rticks
end

function transition()
	create_hair(plr)
	camtx,camty=plr.x-59,plr.y-59
	camrx,camry,plr_entrydata=camtx,camty,tbl_copy(plr)
end
-->8
-- [objects]

--collectibles
berry={
	init=function(_ENV)
		--delete self if collected
		berry_id=roomid..x..y
		collected,hitbox,base_y,yv,t=got_berries[berry_id],split"0,0,7,7,11",y,0,0
	end,
	update=function(_ENV)
		move_on_axis(_ENV,"y",yv,1,true)
		if (y<-16) del_obj(_ENV) return
		if pcol(_ENV) then
			if not collected then
				got_berries[berry_id]=true
				add(got_berries,"")
			end
			sfx"13"
			plr.dashes=max(plr.dashes,max(max_dashes,1))
			init_obj(lifeup,plr.x-4,plr.y-4,"2",collected)
			del_obj(_ENV)
		end
		--float
		t+=.025
		if tile==35 then
			yv=flee and appr(yv,-3.5,.25) or sin(t<<1)>>1
			if (not flee and plr and plr.dash_frms!=0) flee=true sfx"14"
			sp=yv>0 and 16 or 17
		else
			local last_y=y
			y=base_y+sin(t)*2.5
			sp=last_y<y and 16 or 17
		end
	end,
	draw=function(_ENV)
		if (collected) pal(split"1,2,5,4,5,6,7,13,12,10,3,12,13,14,15")
		spr(sp or 17,x,y)
		if tile==35 then
			local sp=36.5-sin(t<<1)
			spr(sp,x-6,y,unsplit"1,1,true")
			spr(sp,x+6,y)
		end
		pal()
	end
}

bounce_orb={
	init=function(_ENV)
		hitbox,t=split"-1,-1,9,9,11",0
	end,
	update=function(_ENV)
		t-=1
		if t<=0 and pcol(_ENV) then
			psfx"2"
			init_smoke(_ENV)
			t,plr.yv=60,min(plr.yv,-2)
		end
	end,
	draw=function(_ENV)
		if (t<=0) spr(23,x,y+sin(ticks+x>>5)*1.5)
	end
}

dashgem={
	init=function(_ENV)
		hitbox,dash_val,base_y,delay,t=split"-1,-1,9,9,11",tile-20,y,0,rnd()
	end,
	update=function(_ENV)
		t+=.01
		if delay==0 then
			y=base_y+sin(t)*2.5
			if pcol(_ENV) and plr.dashes<dash_val then
				psfx"6"
				plr.dashes,delay=dash_val,60
				init_smoke(_ENV)
			end
		else
			delay-=1
		end
	end,
	draw=function(_ENV)
		spr(delay==0 and tile,x,y)
	end
}

chest_key={
	init=function(_ENV)
		hitbox=split"0,0,7,7,11"
	end,
	update=function(_ENV)
		if pcol(_ENV) then
			sfx"23"
			sfx_timer=4
			for _ENV in all(obj) do
				if (type==chest) timer=21
			end
			del_obj(_ENV)
		end
	end,
	draw=function(_ENV)
		local sp=flr(sin(ticks*.025)+19.5)
		if (sp==20) xf=not xf
		spr(sp,x,y,1,1,xf)
	end
}

orb={
	init=function(_ENV)
		hitbox,base_y=split"-1,-1,9,9,11",y-10
	end,
	update=function(_ENV)
		y+=base_y+sin(ticks*.025)*1.5-y>>2
		if pcol(_ENV) then
			sfx"51"
			music(unsplit"10,0,7")
			_g.screenshake,_g.impact_frms,_g.max_dashes,plr.dashes=4,4,tile,tile
			del_obj(_ENV)
		end
	end,
	draw=function(_ENV)
		set_hairpal(tile,true)
		spr(24,x,y)
		pal()
		local t=ticks*.01
		for i=t,t+.875,.125 do
			circfill(x+4+cos(i)*8,y+4+sin(i)*8,1,7)
		end
	end
}

token={
	init=function(_ENV)
		room.tokens+=1
		hitbox=split"-1,-1,9,9,12"
	end,
	update=function(_ENV)
		if pcol(_ENV) then
			hitbox=nil
			room.tokens-=1
			if (room.tokens==0) psfx(15,8)
		end
	end,
	draw=function(_ENV)
		if (not hitbox) pal(split"1,2,3,4,5,6,7,8,9,10,11,7,12,14,15")
		rrect(x-2,y-2,unsplit"12,12,4,12")
		spr(39.5+sin(ticks*.05),x,y)
		pal()
	end
}

--live objects
anti_dash={
	init=function(_ENV)
		t=0
		add(anti_dashes,_ENV)
	end,
	update=function(_ENV)
		t+=.025
		r=23.5+cos(t)*2
	end,
	draw=function(_ENV)
		spr(tile,x,y+sin(t)*2)
		fillp"-10199.5"
		circ(x+4,y+4,r,7)
		fillp()
	end
}

big_chest={
	init=function(_ENV)
		particles,delay={},0
		tile\=30
		if (max_dashes<tile) hitbox=split"0,15,15,0,12"
	end,
	update=function(_ENV)
		if pcol(_ENV) then
			music"-1"
			sfx"37"
			plr.xflip,_g.pause_plr,delay,hitbox=plr.x>x+4,true,59
			for i=0,7 do
				add(particles,{
					x=x+1+rnd"14",
					y=y-rnd"8",
					yv=rnd"2"-3,
					h=7+rnd"8"
				})
			end
			local _ENV=plr
			xv,yv,tsp,lsp=unsplit"0,0,3,8"
		elseif delay>0 then
			delay-=1
			if delay>0 then
				_g.screenshake,_g.bg_idx=2
			else
				_g.pause_plr,_g.bg_idx,particles=false,2
				init_obj(orb,x+4,y+4,"1",tile)
			end
		end
	end,
	draw=function(_ENV)
		--particles
		local o=_ENV
		foreach(particles,function(_ENV)
			y+=yv
			if (y<o.y-16) y=o.y+4
			line(x,y,x,y+h,7)
		end)
		--chest
		for i=0,8,8 do
			if (hitbox) spr(45,x+i,y,1,1,i==8)
			spr(61,x+i,y+8,1,1,i==8)
		end
	end
}

chest={
	init=function(_ENV)
		x-=4
		collected,timer=got_berries[roomid..","..x..y-4],0
	end,
	update=function(_ENV)
		timer=max(timer-1)
		if timer==1 then
			psfx(16,20)
			init_obj(berry,x,y-4,"2",tile==56 and 35 or 16)
			init_smoke(_ENV,0,-4)
			del_obj(_ENV)
		end
	end,
	draw=function(_ENV)
		if (collected) pal(split"1,5,3,4,5,6,7,13,12,10,11,12,13,14,15")
		local s=min(timer,1)
		spr(55+s,x+s*(rnd"3"-1),y)
		pal()
	end
}

cloud={
	init=function(_ENV)
		hitbox,solid,layer,xv=split"0,0,15,0,12",true,"0",tile==54 and .65 or -.65
	end,
	update=function(_ENV)
		x=(x+xv+15)%(room.pw+15)-15
		--determine tangibility
		solid=bottom(plr)<y
		--move player if solid
		y-=1
		if bottom(plr)==y and pcol(_ENV) then
			y+=1
			move_on_axis(plr,"x",xv,1)
			y-=1
		end
		y+=1
	end,
	draw=function(_ENV)
		spr(53,x,y-1,2,1)
	end
}

fake_wall={
	init=function(_ENV)
		solid,layer=true,"2"
	end,
	update=function(_ENV)
		hitbox=split"-1,-1,17,17"
		if pcol(_ENV) and plr.dash_effect>=1 then
			sfx"16"
			--affect player
			plr.xv,plr.yv=sign(plr.xv)*-1.5,-1.5
			plr.dash_frms=0
			--spawn berry
			psfx(16,20)
			init_obj(berry,x+4,y+4,"2",tile==44 and 16 or 35)
			init_smoke(_ENV,4,4)
			del_obj(_ENV)
		end
		hitbox=split"0,0,15,15,12"
	end,
	draw=function(_ENV)
		spr(44,x,y,1,2)
		spr(44,x+8,y,unsplit"1,2,true,true")
	end
}

fall_floor={
	init=function(_ENV)
		hitbox,solid,delay=split"0,0,7,7,12",true,0
	end,
	update=function(_ENV)
		if delay!=0 then
			delay-=1
			if delay==0 then
				if solid then
					solid,delay=false,60
				elseif pcol(_ENV) then
					delay=1
				else
					solid=true
					init_smoke(_ENV)
				end
			end
		else
			--check for player
			hitbox=split"-1,0,9,7"
			local hit=pcol(_ENV)
			hitbox=split"0,-1,7,7"
			if hit or pcol(_ENV) then
				delay=15
				--break nearby springs
				local o=_ENV
				for _ENV in all(obj) do
					if (type==spring and delay==0 and x+(hdir or 0)*8==o.x and y+(vdir or 0)*8==o.y) delay=15
				end
			end
			hitbox=split"0,0,7,7,12"
		end
	end,
	draw=function(_ENV)
		spr(solid and 48+(15-delay)%15*.2,x,y)
	end
}

flag={
	init=function(_ENV)
		hitbox=split"5,0,7,7,12"
	end,
	draw=function(_ENV)
		spr(13+ticks*.2%3,x+7,y)
		if not do_timer then
			local cx,cy=camera()
			rectfill(unsplit"40,2,88,29,0")
			spr(unsplit"16,55,5")
			?"x"..#got_berries,unsplit"64,8,7"
			draw_timer(43,15)
			?"deaths:"..deaths,48,22
			camera(cx,cy)
		elseif pcol(_ENV) then
			sfx"55"
			sfx_timer=8
			_g.do_timer=false
		end
	end
}

signpost={
	init=function(_ENV)
		hitbox,layer,i,lines=split"0,0,7,7,12","2",0,split(room.signtext,"\n")
	end,
	draw=function(_ENV)
		--update
		if pcol(_ENV) then
			i+=1-i>>2
			if (i<.9) psfx(35,1)
		else
			i*=.75
		end
		--draw
		if (lines[1]==0) return
		local dy=y+(y>32 and #lines*-6-4 or #lines*6+1)
		for line in all(lines) do
			local l=sub(line,1,i*#line+.5)
			local dx=?l,0,-64
			?"\#0"..l,mid(camx+1,x+4-dx*.5,camx+128-dx),dy,6
			dy+=6
		end
	end,
}

spinner={
	init=function(_ENV)
		hitbox,layer,sp_list=split"1,1,5,5,8","0",{}
		for i,cd in pairs(split"1,1,0,-1") do
			local sd=split"0,-1,-1,-1"[i]
			if (tile_at(x*.125+cd,y*.125+sd)==tile) add(sp_list,{x+cd*4,y+sd*4})
		end
		add(hazards,_ENV)
	end,
	draw=function(_ENV)
		if (lastf!=t()) lastf,draws=t(),0
		draws+=1
		if do_vfx and draws==(do_outlines and 5 or 1) then
			for s in all(sp_list) do
				spr(tile,unpack(s))
			end
		end
	end
}

spring={
	init=function(_ENV)
		hitbox,layer,delta,delay=split"0,0,7,7,12","0",0,0
		--get spring dir
		local h,d=tile-51,1
		for a=-1,1,2 do
			if (tfget(x*.125+a*h,y*.125+a-a*h,7)) d=a
		end
		hdir,vdir=d*h,d-d*h
	end,
	update=function(_ENV)
		delta*=.75
		if delay!=0 then
			delay-=1
			if (delay==0) delay,state=state and 0 or 60,not state
		end
		if (state) return
		--check for player
		if delta<1 and pcol(_ENV) then
			_g.screenshake,plr.dashes,delta=1,max(plr.dashes,max_dashes),4
			sfx"8"
			--bounce player
			if hdir==0 then
				move_on_axis(plr,"y",y-vdir*4-plr.y,1)
				plr.xv*=.2
				plr.yv=vdir*-3
			else
				move_on_axis(plr,"x",x-hdir*4-plr.x,1)
				plr.xv,plr.yv=hdir*-3,min(-2,plr.yv)
			end
			--break nearby fall_floors
			x+=hdir
			y+=vdir
			for o in all(obj) do
				if (o.type==fall_floor and o.delay==0 and col(_ENV,o)) delay,o.delay=15,15
			end
			x-=hdir
			y-=vdir
		end
	end,
	draw=function(_ENV)
		if (not state) spr(51+abs(hdir),x+flr(4.5-delta)*hdir,y+flr(4.5-delta)*vdir,1,1,hdir==-1,vdir==-1)	
	end
}

token_block={
	init=function(_ENV)
		solid,state,width,height,xv,yv=unsplit"true,0,1,1,0,0"
		--get size
		local tx,ty,targets=x>>3,y>>3,0
		while tile_at(tx+1,ty)==59 do
			width+=1
			tx+=1
		end
		while tile_at(tx,ty+height)==59 do
			height+=1
		end
		gx,gy,hitbox=0,0,{0,0,width*8-1,height*8-1,12}
		--find target
		for ty=0,room.dy do
			for tx=0,room.dx do
				if (tile_at(tx,ty)==39) targets+=1 gx+=tx<<3 gy+=ty<<3
			end
		end
		gx\=targets
		gy\=targets
	end,
	update=function(_ENV)
		local lx,ly=x,y
		y-=tonum(bottom(plr)<y)
		x-=h_inp
		local hit=pcol(_ENV)
		x,y=lx,ly
		move_obj(_ENV,xv,yv,1,1,true)
		if hit or pcol(_ENV) then
			solid=false
			move_obj(plr,x-lx,y-ly,1,1)
			solid=true
			--smush player
			if (tflag(plr,unsplit"0,0,0") or scol(plr)) kill_plr()
		end
		if room.tokens==state then
			state,delay=1,30
		elseif state==1 then
			delay-=1
			if (delay==0) state=2
		elseif state==2 then
			xv,yv=gx-x>>3,gy-y>>3
		end
	end,
	draw=function(_ENV)
		--target outline
		local tx,ty,dx,dy=gx,gy,width-1<<3,height-1<<3
		fillp(ticks%30<=14 and 23130.5 or -23130.5)
		rect(tx,ty,tx+dx+7,ty+dy+7,5)
		fillp""
		--shake
		tx,ty=x,y
		if state==1 then
			tx+=rnd"2"-.5
			ty+=rnd"2"-.5
		end
		--filling
		rectfill(tx,ty,tx+dx-1,ty+dy-1,1)
		for i=8,dx,8 do
			spr(59,tx+i,ty)
			spr(59,tx+i,ty+dy,1,1,false,true)
		end
		for i=8,dy,8 do
			spr(43,tx,ty+i)
			spr(43,tx+dx,ty+i,1,1,true,false)
		end
		--corners
		for ix=0,1 do
			for iy=0,1 do
				spr(58,tx+dx*ix,ty+dy*iy,1,1,ix==1,iy==1)
			end
		end
		--crystal
		if (state!=0) pal(split"1,2,3,4,5,6,7,8,9,10,11,7,12,14,15")
		spr(39.5+sin(ticks*.05),tx+dx*.5,ty+dy*.5)
		pal()
	end
}

--miscellaneous
smoke={
	init=function(_ENV)
		x+=rnd"2"-1
		y+=rnd"2"-1
		xf,yf=rnd()>=.5,rnd()>=.5
		sp=35
	end,
	update=function(_ENV)
		sp-=.125
		if (sp==32) del_obj(_ENV)
		x+=wind[1]+.3
		y+=wind[2]-.1
	end,
	draw=function(_ENV)
		spr(sp,x,y,1,1,xf,yf)
	end
}

lifeup={
	init=function(_ENV)
		t=0
	end,
	update=function(_ENV)
		y-=.25
		t+=.25
		if (t==7.5) del_obj(_ENV)
	end,
	draw=function(_ENV)
		?"IOOO",x,y,(tile and 2 or 14)+t%2
	end
}

plr_death={
	init=function(_ENV)
		--sfx & vfx
		psfx"0"
		--particles
		dashes,dparts,layer,_g.screenshake,_g.impact_frms,delay,_g.plr=plr.nodash and 0 or plr.dashes,{},"2",unsplit"8,1,8"
		_g.deaths+=1
		for i=0,.875,.125 do
			add(dparts,{x=x+4,y=y+4,xv=cos(i)<<2,yv=sin(i)<<2})
		end
	end,
	update=function(_ENV)
		if delay!=0 then
			delay-=.5
		else
			load_room(roomid,true)
		end
		--update particles
		foreach(dparts,function(_ENV)
			xv+=yv>>2
			yv-=xv>>2
			xv*=.9 yv*=.9
			x+=xv y+=yv
		end)
	end,
	draw=function(_ENV)
		set_hairpal(dashes,true)
		local delay=delay
		foreach(dparts,function(_ENV)
			circfill(x,y,delay,8)
		end)
		pal()
	end
}

plr_spawn={
	init=function(_ENV)
		--attempt load from checkpoint
		dashes,targ_y=max_dashes,y
		if checkpoint then
			_g.ticks,_g.rticks,x,targ_y,dashes,xflip=_ticks,_rticks,checkpoint.x,checkpoint.y,checkpoint.nodash and 0 or checkpoint.dashes,checkpoint.xflip
		else
			--attempt load from entrydata
			if not plr and not do_practice and plr_entrydata then
				_g.plr=tbl_copy(plr_entrydata)
			end
		end
		--self init
		if connected_rooms then
			if (plr) del_obj(_ENV) return
		else
			_g.plr=nil
		end
		sfx"4"
		_g.camtx,layer,y,yv=x-59,"2",mid(targ_y+12,camy+128,room.dy+1<<3),-4
		create_hair(_ENV)
	end,
	update=function(_ENV)
		y+=yv
		_g.camty=y-59
		if y<targ_y+12 then
			yv+=.5
			if y>=targ_y and yv>=0 then
				psfx"5"
				_g.screenshake=4
				if (checkpoint) _g.rticks=_rticks sfx"35"
				init_obj(player,x,targ_y).hair=hair
				del_obj(_ENV)
			end
		end
		update_hair(_ENV)
	end,
	draw=function(_ENV)
		set_hairpal(dashes,true)
		draw_hair(_ENV)
		spr(yv<=-1 and 3 or yv>=1 and 2 or 1,x,y,1,1,xflip)
		spr(6,x,y,1,1,xflip)
		pal()
	end
}

--spikes
for i,dir in pairs(split"up,down,left,right") do
	_ENV[dir.."spike"]={init=function(_ENV) hitbox=split(split("0,6,7,1,8◆0,0,7,2,8◆6,0,1,7,8◆0,0,2,7,8","◆")[i]) end}
end

-- object functions
function init_obj(_type,_x,_y,_layer,_tile)
	local o=setmetatable({},{__index=_ENV})
	do local _ENV=o
		type,x,y,rem_x,rem_y,layer,tile=_type,_x,_y,0,0,_layer or "1",_tile
	end
	add(obj,o)
	_type.init(o)
	add(o.solid and solids,o)
	return o
end

function del_obj(o)
	del(obj,o)
	del(solids,o)
end

function init_smoke(_ENV,xo,yo)
	init_obj(smoke,x+(xo or 0),y+(yo or 0))
end

--dO self AND other COLLIDE?
function col(_ENV,other)
	local ohb=other and other.hitbox
	if hitbox and ohb then
		local dx,dy=other.x+ohb[1]-x-hitbox[1],other.y+ohb[2]-y-hitbox[2]
		return dx<=hitbox[3] and -dx<=ohb[3] and dy<=hitbox[4] and -dy<=ohb[4] and other
	end
end

function pcol(_ENV)
	return col(_ENV,plr)
end

--tOUCHING ANY SOLIDS?
function scol(self)
	for _,_ENV in pairs(solids) do
		if (solid and col(self,_ENV) and self!=_ENV) return _ENV
	end
end

function move_obj(o,xv,yv,xstart,ystart,noclip)
	move_on_axis(o,"x",xv,xstart or 0,noclip)
	move_on_axis(o,"y",yv,ystart or 0,noclip)
end

--axis IS "x" OR "y"
function move_on_axis(_ENV,axis,amount,start,noclip)
	if amount!=0 then
		--get velocity remainder
		local rem,hit="rem_"..axis
		_ENV[rem]+=amount
		amount=_ENV[rem]+.5&-1
		_ENV[rem]-=amount
		--movement
		local step=sign(amount)
		if noclip then
			_ENV[axis]+=step*(abs(amount)+1-start)
		else
			for i=start,abs(amount) do
				_ENV[axis]+=step
				if tflag(_ENV,0,0,0) or axis=="y" and step==1 and bottom(_ENV)%8==0 and tflag(_ENV,0,hitbox[4],3) or scol(_ENV) then
					_ENV[axis]-=step
					_ENV[axis.."v"],_ENV[rem]=0,0
					return
				end
			end
		end
	end
end

--iF plr EXISTS, RETURN THE VAR
function pval(var)
	return plr and plr[var] or 0
end

--[[
	cHECK TILE COLLISIONS ON HITBOX.
	sUPPORTS ANY SIZE HITBOX.

	dx & dy - POSITIONAL OFFSETS
]]
function tflag(_ENV,xo,yo,flag)
	xo+=x+hitbox[1]
	yo+=y+hitbox[2]
	for ty=max(yo\8),min(room.dy,(yo+hitbox[4])\8) do
		for tx=max(xo\8),min(room.dx,(xo+hitbox[3])\8) do
			if (tfget(tx,ty,flag)) return true
		end
	end
end

--a ROOM-RELATIVE COMBO OF fget & mget
function tfget(tx,ty,flag)
	return fget(tile_at(tx,ty),flag)
end

function bottom(_ENV)
	return _ENV==nil and 0 or y+hitbox[2]+hitbox[4]
end
-->8
-- [metadata]

--room metadata
room,room_data,room_exits,room_tracks,mapdata,room_wind=split"room_data,room_exits,room_tracks"
	,{--room pos & size | x,y,w-1,h-1,title,signpost text
	"64,48,15,15,1 - cROSSROADS,tHIS MOD IS OPEN-WORLD!\ngO RIGHT ONCE YOU ESCAPE!",
	"48,48,15,15,wINDY pIT,tHIS ROOM HAS \f7wind.\n\f6tRY GETTING THE \f8berry!",
	"64,32,15,15,2 - sKILL cEILING,bEWARE OF THE \f7sKILL cEILING...",
	"48,32,15,15,3 - sIDEWAYS sPRING!,dO NOTE \f8THE BERRY\f6.",
	"32,32,15,31,4 - bOUNCY cHASM,iNTRODUCING... \f7bOUNCE oRBS!\n\f6tHEY'RE BOUNCY!",
	"16,47,15,16,5 - \fcsPIKY bLUE,jUST RELAX... aLLOW THE\nSPRINGS TO DO THEIR THING",
	"0,32,15,31,6 - aUTO lEVEL,awesome!",
	"16,32,15,15,7 - \f8fIRST dASH,yOU NOW HAVE ACCESS TO A \f8DASH!\n\f6nEW oBJECTIVE: \fciCICLE \f8bERRY\f6!",
	"32,16,31,15,8 - cHALLENGE tIME,hOLD \"s\" TO LOOK AROUND.\nuSE THE \f7bOUNCE oRB \f6TWICE.",
	"40,0,16,15,9 - fORTH & bACK,",
	"57,0,22,15,pRECISION pLATFORMING",
	"16,0,23,15,10 - lOCK & tOKEN",
	"0,0,15,31,11 - wINDING rOAD,nOW THEN. tRY CONQUERING\nTHE \f7sKILL cEILING\f6...",
	"16,16,15,15,fLIGHT iNSURANCE,tHIS ROOM REQUIRES A MOVEMENT\nTECH KNOWN AS \"lANDING cLIP\".",
	"64,16,15,15,12 - pERILOUS pATH",
	"80,0,15,31,13 - sPIKEJUMPS sOLD sEPARATELY,tIMING IS KEY HERE.",
	"96,0,15,31,14 - dOWNWARDS sPIRAL",
	"80,32,31,15,15 - sPIKY rEALESTATE",
	"80,48,23,15,16 - tALL eNOUGH TO rIDE?,tURN AROUND...",
	"104,48,23,15,17 - gOLLY gORGE",
	"112,16,15,31,18 - cRAZED aSCENSION",
	"112,0,15,15,19 - rELIEF",
	"0,0,15,15,sUMMIT",
	"40,0,15,15,sECRET tUNNEL,cONGRATS!\nyOU FOUND THE SECRET ROOM!\nmAYBE ASK FOR SOME HELP...",
},{--room exits | ⬆️,⬇️,⬅️,➡️ | 0 = invalid, # = room to load
	"3,0,2,19",
	"4,0,0,1",
	"15,1,4,18",
	"9,2,5,3",
	"0,0,6,4",
	"0,0,7,5",
	"13,0,0,8",
	"14,0,7,5",
	"10,4,0,0",
	"24,9,12,11",
	"0,0,10,0",
	"0,0,13,10",
	"0,7,0,12",
	"0,8,14,14",
	"0,3,0,16",
	"0,0,15,17",
	"0,18,16,0",
	"17,19,3,0",
	"18,0,1,20",
	"21,0,19,0",
	"22,20,0,0",
	"0,21,0,23",
	"0,0,22,0",
	"0,10,0,0"
},{--room tracks | [room #] = track to play
	[1]=0,
	[15]=20,
	[22]=30
},{--map data | assigned levels will be loaded from hex
	[23]="004b004b000000000000000000000000004b004b000000000000000000000000004b234b000000000000000000000000004b004b00000000000000000000000000444546000000000000000000000000006465660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000d00000000000000000000000000000040420000000000000000000000004a4950520000000000000000000000004b6e50404200000000000000000000004041414252000000000000000001006e50515151520000000000004141414141414251515200000000000051515151515151515152000000000000",
	[24]="56000000000000000000000000000000560000000000000000000000001f230056000044454545454545454670717171560000547c557c7c7c55557c454545455600006465656565656565656565657c5600005f5f5f5f5f5f5f5f5f5f0000545600004f4f4f4f4f4f4f4f4f4f00355456303044454545454545454546004954565f5f547c7c7c557c557c7c5600005456000054557c656565656565660000545600006465660000000000007f6f0054560000004b730000000000007f6f0054560000004b00000000000029745e0054560000014b00001c0000000000000054564748484a000040423e3e00004041415600000048494042523e3e3e3e505151"
},{--room wind | xspeed,yspeed
	[2]="0,.5"
}

--split metadata into lists
foreach(room,function(name)
	local table=_ENV[name]
	for i=1,#table do
		table[i]=split(table[i])
	end
end)

--object metadata
obj_tiles={}
foreach(split([[
1,plr_spawn
13,flag
16,berry
18,chest_key
21,dashgem
22,dashgem
23,bounce_orb
28,signpost
35,berry
38,token
41,anti_dash
44,fake_wall
45,big_chest
48,fall_floor
51,spring
52,spring
53,cloud
54,cloud
55,chest
56,chest
58,token_block
60,fake_wall
61,big_chest
62,spinner
79,upspike
95,downspike
111,rightspike
127,leftspike
]],"\n"),function(t)
	local tile,obj=unsplit(t)
	obj_tiles[tile]=_ENV[obj]
end)

--room functions
function load_room(id,forceload)
	--practice mode
	if do_practice then
		plr=nil
		if not forceload then
			id=dg(0,1)
			--fastest time
			if rticks and ticks>rticks then
				local t=ticks-rticks
				min_rticks[id]=min(min_rticks[id] or t,t)
			end
		end
	end
	rticks=ticks
	--refresh room data
	ui_timer,obj,solids,hazards,anti_dashes,wind=30,{},{},{},{},split(room_wind[id] or "0,0")
	for i,n in pairs(split"x,y,dx,dy,title,signtext,tokens") do
		room[n]=room_data[id][i] or 0
	end
	--attempt load from mapdata
	local data,w=mapdata[id],room.dx+1
	if data then
		for i=1,#data,2 do
			mset(room.x+i\2%w,room.y+i\2\w,"0x"..sub(data,i,i+1))
		end
	else
		reload()
	end
	--new room
	if id!=roomid then
		checkpoint=nil
		create_vfx()
		--new track, if needed
		local m=room_tracks[id]
		if (m and m!=last_track) last_track=m music(m,500,7)
	end
	roomid=id
	--save data
	for i,n in pairs(split"roomid,max_dashes,ticks,seconds,minutes,deaths") do
		dset(i-1,_ENV[n])
	end
	--load room
	for ty=0,room.dy do
		for tx=0,room.dx do
			local tile=tile_at(tx,ty)
			if tile!=0 then
				local obj_t=obj_tiles[tile]
				if (obj_t) init_obj(obj_t,tx<<3,ty<<3,"1",tile)
			end
		end
	end
	if (connected_rooms) add(obj,plr)
	local _ENV=room
	pw,ph=dx+1<<3,dy+1<<3
end

function tile_at(tx,ty)
	return mget(room.x+tx,room.y+ty)
end

function get_mapdata()
	local string,w="",room.dx+1
	for i=0,w*room.dx+15 do
		string..=sub(tostr(mget(room.x+i%w,room.y+i\w),true),5,6)
	end
	printh(string,"@clip")
end
-->8
-- [practice mode]

hud_top={'inputs','timer'}
hud_bottom={'spd'}

prac_modules,min_rticks={
	inputs={
		width=26,
		draw=function()
			?"█\-f█\-f█\-c█\n\|f█\-f█\-f█\-c█\n\|d█\-f█\-f█\-c█",hud_x,hud_y,0
			local tbl=split"❎,⬆️,🅾️,⬅️,⬇️,➡️"
			for i=0,5 do
				?tbl[i+1],hud_x+(i%3)*8+1,hud_y+i\3*6+1,key(tbl[i+1]) and 6 or 13
			end
		end
	},
	pos={
		draw=function(self)
			self.width=max(print("\#0"..(pval"x"%2==1 and "\f6" or "\fd")..pval"x".."\fdX",hud_x+1,hud_y+1,13),print("\#0"..(pval"y"%2==1 and "\f6" or "\fd")..pval"y".."\fdY"))-hud_x+1
		end
	},
	spd={
		draw=function(self)
			self.width=max(print("\#0"..sub(pval"xv",1,4).."\fdXV",hud_x+1,hud_y+1,13),print("\#0"..sub(pval"yv",1,4).."\fdYV"))-hud_x+1
		end
	},
	rem={
		draw=function(self)
			self.width=max(print("\#0"..sub(pval"rem_x",1,4).."\fdRX",hud_x+1,hud_y+1,13),print("\#0"..sub(pval"rem_y",1,4).."\fdRY"))-hud_x+1
		end
	},
	timer={
		draw=function(self)
			self.width=max(print("\#0"..ticks-rticks,hud_x+1,hud_y+1,6),print("\#0"..(min_rticks[roomid] or "-"),hud_x+1,hud_y+7,13))-hud_x+1
		end
	}
},{}
-->8
--[[additional notes]

credits
	- OOOOGLE FOR SPRITE 62
	- MALZWAREZ FOR LEVEL DESIGN AND THE "sKILL cEILING" PUN
	- PETRA FOR HEX TO MAP FUNCTIONS
	playtesters:
		- MERL
		- WISPER
		- COOLBOY7D
		- AHUMANHUMAN
		- NATODEPOTATO

hitboxes
	- {xo,yo,w-1,h-1}
	- hitbox[#], NOT hitbox.param

draw layering
	uSE STRINGS, NOT NUMBERS. 
	"0" - bETWEEN BG AND FG TILES.
	"1" - bETWEEN FG TILES & PLAYER.
	"2" - aHEAD OF PLAYER.

sprite tags
	0 - sOLIDS
	1 - fOREGROUND TILES
	2 - bACKGROUND TILES
	3 - pLATFORMS
	4 - iCE
	7 - sPRING ATTACHABLE & TITLE SCREEN DRAWABLE

madeline sprites | tsp = torso, lsp = legs
	1) iDLE
	2) lOOK uP
	3) lOOK dOWN
	4) wALLSLIDE
	5) sTAND/lOOK dOWN
	6) wALK1
	7) wALK2
	8) wALK3/lOOK uP
	9) wALK4
 
object changes (iN TERMS OF TILE)
	aNTI-dASH - new!
		- a CIRCULAR AREA THAT REMOVES THE PLAYER'S DASH.
	bERRY
		- bERRIES RESPAWN, BUT TURN BLUE AFTER INITIAL COLLECTION
		- 16 IS FOR NORMAL
		- 35 IS FOR FLYING
	bIG cHEST
		- 45 IS FOR SINGLE DASH
		- 61 IS FOR DOUBLE DASH
	bOUNCE oRB - new!
		- jUST A MIDAIR JUMP
	dASH cRYSTAL - new!
		- rEPLACES THE BALLOON.
		- 21 IS SINGLE DASH, WON'T RESTORE TO 2 DASHES
		- 22 IS DOUBLE DASH
	fAKE wALL
		- 44 SPAWNS A NORMAL BERRY
		- 60 SPAWNS A FLYING BERRY
	sIGNPOST - new!
		- dISPLAYS TEXT BASED ON room_data'S title FIELD.
	cHEST
		- 55 SPAWNS BERRY
		- 56 SPAWNS FLYING BERRY
	sPINNER - new!
		- tHE CRYSTAL SPIKES FROM nEWLESTE
	sPRING
		- 51 IS FOR VERTICAL
		- 52 IS FOR HORIZONTAL
	tOKEN - new!
		- 38 SPAWNS A TOKEN, COLLECT ALL TOKENS TO ACTIVATE THE tOKEN bLOCK
		- 39 IS THE tOKEN bLOCK TARGET POSITION. pLACE MULTIPLE TO GET AN AVERAGE POSITION
	tOKEN bLOCK - new!
		- 58 IS THE SOURCE BLOCK
		- 59 DETERMINES THE BLOCK SIZE
]]
__gfx__
0000000000a494a00888888008aaaba00a494a00000000000000000000000000000000000000000017761166613b3bb000000000004003bb00430000004bbb30
0000000008aaaba088a494a8888888880abaaa800000000000000000000000000000000000000000777266161628882000000000004bbbbb004bb000004bbbbb
000000008888888822aaaba28881881888888880000000000000000000000000000000000000000077787d0d0d89889000007000042bbb30042bbbbb042003bb
00000000228188122288888888f18f18218818200000000000000000000000000000000000000000628876666688988000077600040000000400bb3004000000
0000000022f18f188881881022fffff281f818200000000000000000000000000000000000000000167711ddd112821000777700040000000400000004000000
0000000088fffff008f18f10223333880ffff8800000000000000000000000000000000000000000000000000000000006700770420000004200000042000000
00000000080000000000000088000080003338700033330007333300007333000033330000333700000000000000000007000060400000004000000040000000
000000000000000000000000080000000000700000700700000000700000070000077000007000000000000000000000d000000d400000004000000040000000
03b31bb00b1313b00000000000000000000000000077000000077000000000000077770000000000000000000000000c00024444000000000000000000024444
01b3bb3003b3bbb0000000000000000000000000007b70000007e777067777600600006000d666d000d6666d066000d02444422200d66d00d6660000244b3222
0288882002888820aaaa0a0a00aaaa00000aa000077b37770667ffe70749947070770007066666660666666606600c004114141406666660666666d044798744
0898888008988880a00a9aa900aa9a00000aa00007aaaba7067dee700705507070778207066000660660000006600c0022144442066000d00066666022488442
0888898008888980a00a9aa900aa9a00000aa0007baaba7006777d700720027070088807dd0000005ddd50005d00c0004444200000dd000000dd000044442000
08898880088988809a990000009a0000000990007773377062dd67700705507070028207dd000dd0dd000000dd000050000110005000dd0005d5000000011000
028888200288882000000000000000000000000000773700666260000677776006000060ddddddd0dddddd50ddddddd000017700dddddd000dd0000000017700
00288200002882000000000000000000000000000000770000066000000000000077770005ddd5005dddddd0ddddddd00676776605dd50000dd0000006767766
00000000000000000000000000000000000000000000000000dccd00000cc000000cc0000000000000000000ddd5511129942994000000000000000000000000
0000000000000060000007000007777700000000000000000cccccc000cccc00000cc00000000000000000d0ddd55111499949940049fff70d00000000000000
0000000000000000000077700077677000000006000000000cc00cc000cccc00000cc00000000000000000c0ddd551114994494409ff989900c0000000000000
0000000007000000077007000767760000077777000000000cd00dc000cddc00000cc0000077c00000700c0015511111444444424f9fff77000c000006000000
0600000077700000777700000776600007767677067000000cccccc000cccc00000cc0000077cd0006770d00ddd55111244224429ff7f777000c000066000000
00000000070000007777007006777000067766700777600000cccc0000dccd00000cc00000cc7c0007760100ddd5511199942222f9999ff70000d000d6d00000
00000000000000000770000000000000007760000776767000dccd00000cc000000cc000000dcc00c600d000ddd5511199442442f99999990000010c00c00000
000000000000000000000000000000000000000000676777000cc000000cc000000cc00000000000d0000000ddd5511144422442f8999999000000d0000c0000
2444444224424442242012420000000002440000000677777777600000000000000000000000000c1ddddd1ddddd1ddd44422222ffffffff0000c0000000c000
4211112442101124410000142444444204d250500677777777777760000000002222222200000001dddddd5ddddd5ddd99942242f89898f10c05c5c00000d000
4111111441100114200000024d2222d40422050077767766667767770288828021111112000000d0dddddd5ddddd5ddd999942229898f8f15c51c51500000100
4111111441000002100000004222222404220500776766dddd667677289998982111111800000100dddd55155555155529994224f89888ff0c151ccc00000d00
41111114200000140000000105000050042205000d766dddddd667d0899989828111111200000100ddd555155555155549442442989999ffccc151c000000100
41111114411001142000000200555500042205000000000000000000222762222dd76dd20000010015511111111111119999499448988899055c55c500000010
4211112442110124410000140500005004d250500000000000000000289998922899989200000000ddd5511111111111999949992498f8880c5c51c000000000
24444442244424422421024200000000024400000000000000000000899989828999898200010000ddd55111111111112494249922222222001c050000000001
56777777777777777777776556777765166666777666677766667771249949994999499949994992499949990004200055555555000000005555555500000000
7777777777777777777777777777777761111ddd1111ddd1111ddd16422422242224222422242244222422240004400055555550000000000555555500000000
7777777777776777777777776777677761cc777cccd777cccc777c16244444444444444444444442444444440002400055555500000000000055555500000000
7777777777777666677767777666777661c677dccc677dccc677dc16000022200000000002220000000220000002200055555000000000000005555500000000
677667666677776d666677777d6776666117d111117d111117d11116002444000000000000444200000420000004200055550000000550000000555500600060
766677d7dd676ddd6d6777667dd66dd7617111111711111171111116244420000000000000024442000440000004400055500000005555000000055550705070
77d66ddddddddddcddd66d667cdddcd7611111111111cc11111111162220000000000000000002220002400000024000550000000555555000000055567d567d
7dd7dddccddccdcccddd6dd66ccccc766111111c1111cc111111111600000000000000000000000000022000000220005000000055555555000000051d6d1d6d
76dccccd1dd5dccdccccd6777dcccc776111111111111111111111162994299424999424499249920000000000000000000000055555555550000000d6d1d6d1
667cccc55151ddd5cc7ccd777dccccd76111111111c111111111c116499949944499944449999994000000000000000000000055555555555500000067d167d1
6ddccccdcc15dd5d5ccccd77766cccd7611111111ccc111111111116499449442499994449994999000000000000000000000555555555555550000077657765
7dcccccdccc5111ddccc7c777dccccc76111111c11c1111111111116444444422444994224994994000000000000000000005555555555555555000006050605
7dccccc5dccd1551dcc7cc6767cccc776111111111111cc111111116244224422294442244442442000000000077700000005555555555555555000007000700
77cccccd5ccc5dcc5cccccd777ccccd761c1111111111cc111111116999422222244422222444994000777000677770000000555555555555550000000000000
7dcccccc5dccdcccdcccc77777cccc76611111111c11111111111116994424222242222224424999067776667777766000000055555555555500000000000000
77dcccdddddddccccccccd676dcccc77611111111111111111111116444222222222222222222499777777777777777700000005555555555000000000000000
77cccccddcccccccccccccd77ccccccc611111111111111111111116444222222222222222242444000000000677776050000000555555550000000511550000
77ccccccccccccccccccccc77cccccc761111111111111111111111629942222222222222244499200ee0ee067777776550000000555555000000055d6700000
67c7cccccddcc7ddccccccc77cccc7c76111111cc111c11cc111111649994222222222222224999400ee8ee07777777755500000005555000000055567767000
6dcccdddddddddddddddcc676dcccdc76111111cc111111cc11111169999442222222222224499990008980077761177555500000005500000005555dd600000
6ddddddddddddddddd6dddd666ddccd6611c111111111111111c111699999922222222222244999900ee8ee07771336755555000000000000005555511550000
66ddddd6ddddddddddddddd66dddddd661111111111111111111111699949942222222222444499900ee3ee061633316555555000000000000555555d6700000
6ddd66d6666ddd66d6d666d66666dd666111111111111111111111164944944222222222244244990000b0006333bb3655555550000000000555555567767000
566666666666666666666665566666651666666666666666666666614444442222222222222224940000b0000333bb30555555550000000055555555dd600000
56777777777777777777776506c060d066666666666666666511115644424222222222222222244400000000033333301111111155555555555555550000006d
7777777777777777777777770707cc60611111165511155165611d569994442222442222224244990000500003b3333011111111505555555550055500006777
7677767777677667777777770077cc6065d115561551551161666d169999442224444222222249990000303003333330111111115555005555000055000000dd
776667766776667776777677006d0d006166dd161166d1116116d116299942242444424424422442003050b00133b31011111111555500555000000500000551
766d6776d67667777766677600006d006116d1161166d11161ddd61649442444444942442444444400515310003333001111111155555555500000050000006d
666cd66dd66dd666666d66660000600061dddd161dd1d61165d11d569999499444994494449449940351bb000002200011111111550555555500005500006777
7ddccdd6ccdcccdddcdddcc6000000006dd11dd6dd111dd16511115699994999499949944994999401b1bb1000044000111111115555555555500555000000dd
56666666666666666666666500000000666666666666666661111116249424992994299949924992013133100024420011111111555555555555555500000551
9600768686868686868686868686868686868686869600007686868686868686868585868685858585858585858585854715161616161626f600000005151515
15151525f60000000000061616161615151515151515151515471616161616161626e300e30515151515151515151515041414142474e3e3e300000000000000
96c5778787878787868686868686878787878787869600007686868686868686868787868686868686868686868686866725003700000003f600000005151515
15151525f60000000000000000d6e40515161616161616161667f5f5f5f5f5f5f5f50000e30515161616161616161515151515152500e3041414141414141414
9600e4d7c6000000778686868797e3b4000000e476960000778686868686868696a3b3768686868686868787878786866725010000e347574774840005151515
15151525f6000000000000000000000525f5f5f5f5f5f5f5f54700f4f4f400f4f4f40000e30525000000000003000515151515152500e3061616161616161515
9600a7e4d5c60343e3778797e3e300b4000000f17696000000768686868687879772b377878787878797e7c400007787475757470000e300000000c506151515
15151525f60000000000e3e300000005250000f4f400f40000b4f775859501758595c610e305250000000000b4000515151616162600e3e3e3e3e3e3e3e30515
868585858585950000000000000000b4003200042497000000768686879743000000e6d5d7c400e6d7d5c40000000000b4007797e300000000000000e4051515
15151525f600000000e300e3000000052500f70424c64700041414141414141414141414142425007585859574f7051525000000b49200000000000000000515
868686868686970000000000000000b4000000062600000000778797e3e300758585858585858585858585858585858595000000000000000000000000051515
15151525f4000000e30032e3000000059600f70525d767000515161616161616161616161616260076868797e3f705152500758595f4759574e3e30000000515
868686868797430000e3e3e30000008484848484a400000000b4e3e3e3e300768686868686868686868686868687878797000000000062000000000000051515
151504142400000000e3e3e3000000769600f7061614471416260000000000f5f5f50000000000007696e7c400000515250077869633769600e300e300000515
86868696d7c40000e3e3e3e30000000000000000b400000000b4e3e3e300007686868686868686868686878797000000b4000000000000000000000043051515
1515161616470000c200e3e30000007696000000e405152500000000000000f4f4f40000000000007696d50000000515250000769603769600000000e3000515
86868697d600710447575747f600000000000000b400000000b4e3e3e3000076868686868686868686960000b4000000b4000000000000000000000000051515
1525c437e4768595c6d4e30000000076960000f451061626000000000000474757574774848484947696c40000a7051525f6007686858696000000e300000515
868696430000000525002167f600000000000000b400000000b4e3e3e3003376868686868787878786960000b4c11000b4720000000000000000000000061515
152600f4007786868595e3000000007696e5004700f5f5f500000000000067f60000b400000000007696f7041414241525e30077868686869574e30000e30515
868696000000430504240067f600000000000000b400000000b400e3e300758686868697e3e3e3e3779700000414141424740000000000000000000000000515
25f6004700007787879700000000007696f4f467f4f4f4f400000000000047f60000b400000000e67696f7061615151525000000778787879700e3e300000515
868696e3e30000051525f447f600000000000000b400d20000b400e300007686868696e300000000e3e30000051515152572000000000000000000a400000616
26f6006700a5b5c100b4001000000076868585478585859500000000000067f6f77595000000c5d77696c6000005151525000000f50000c2b40000e3e3000515
86869700000033051525f5f500c1007300100000b4000000c1b40000000076868686960000000000000000000515151525e3e3e300000000000010b4c100b437
00000047141414141414142474840076868686868686869600000000005167f6f7769600000000e47797d5e50005151525e3e3000000e300b4a600e300000515
8696430000000414141414141414141414141414141414141424f60000f776868686960000e3e3000000d4000515151525e3e3e3e3e3e3e300a3b30424a6b400
000000051515151515151525e30000768686868686868696e5000000000067f6f776960000000000e4d5d5c6d405151504141414141414141424e30010000515
8696000000000515151515151515151515151515151515151525c6f4f4e6768686869600e30424e371e3d7c6051515150414141424e3e3e3e3e3b30504141414
141414142415151515151525e30000768686868686868696f4f4f4f4f4f467f6f77696f4f4f4f4f400e4e7d5d5051515151515151515151515042474a4000515
869671000000051515151515151515151515151547575747574757574747575747574700e306475757475757474715151515151504141424e3e3e30515151515
151515151515151515151525e3000076868686868686868685858585858547f6f7764714141414141414141414241515151515151515151515152500b4000515
8696e3000000061616161616161515151515151525868686868696e4d7d5c6000000b40000e3e3e3e3e3e3e3e30515151515151515161626e3e3e34757575747
575757471515151515151525e30000768686878787878747878787878787476262471616161615151515161616161616161616161616471616162500b4000515
8696e3e3710000b400000000430616151515151525868686868696b6e4d5e7c600a7b400000000e4d7e500c5e30515151515161626c4b40000000000e4768686
868687061616161616161626e30000768696e3e3e3e3e347f5f5f500b42167000067f60000000515152500f5f5f5f5f5f5f5f5f5f5f5670000f73500a4000515
8696e3e3e3e300b4430300000000e3051516161626878787868696b7c1e4d5758585957400000000e4c6d4e6d50515151526d5d5c400b4000000000000778686
8696d7c40000b400000000b40000007686960000000000f50000f4f4a49467f6f767f600000005151525f68494470000f4f4f4f4f400470000f73500b4000515
8686858585858595000000000000e30626d7c40000b400e47786868585858586868696e300000000e3e3e3d5e705151525d5d7c46200b40000000000c5d77786
8696c4000000b400000000b4000033768696d4e3e3e3e34700004454545447f6f747f600000005151525e3f400670000475757574761e30000f73500a4940615
86868686868787970000000071e30000e3c4000000b40000f57686868686868686868695e3e371e3758595d7d505151525d5c4000000b4000000000000d6e677
8797e50000f747f600f77585858585868696d5e300b6006700004555565647f6f735f60000000515152501f50067e500b400e4d76700000000f73500b4000035
86868686964300b400000000e3e30000e30000849447f600c5778787868686868686868685475757478797e4d5051504142400a5b500b4000000000000e6d5e7
c4d600000000b40000f77787878747878797c4e3a7b7a66700004565b40067f6f735f6000000061616041414144700a6b40000e467f4f40000f74774a4000035
86868686960000b40071e3e30000e3e3e300e3e3e347e30000f5f5f5778686868686868697f600e300000000e4474757574757574784477484a40000c5d7d5c4
000000a60000b4a5b50000b4004347e6d7c400478585854700004565b47367f6f736f6000000b400000616151547141447f600f74757470000000000b4000035
8686868696714347478585858595a3b3e300e3e3e367e3e3000000000076868686868697e300000000000000437686868696f60001006700c1b4001000758585
858585854747575747a3b3b40000c5d5c40000678686866700004666849447f6000000000000b40000b400061616161647f600f767f6000000000000a4000035
86868686960000b4778787878796c6b3e30000e3e367e3e30000848494768686868696e30000000000e3e3e3e37686868696f60000006714141424a3b3768686
4757575747f5f5f5f500b3b400d4e6e7e50000478787874700000000000036f6000000000000b40000b4000000f5f5f567f600f747f6000000000000b4000036
4787878797e371b4000000004376858595000000e367e3000000000000768686868696e30000e371e3e3e3e3e3768686869674848494474757472600b3778786
96c40000b40000000000b3b4e6d7d5c40010c167000072b4720000000000000000a3b3b3b3b375858595000000f4000067f600f747e5000000000000b40000b4
6700e4e704141414142443000076868696e3d400004743000000e3e375868686868697000000e3e3e3e3e375858686868696e5000000b4000000000000720076
9600620047000000000414141414141414141447000100b400d40000000000000000000000b37686869600000034000067f633f76751000000000000a4848484
6700c5d505151515152500000076868696e3d7c60067f4f4e3e3e3e3778787878797000000e3758585858586868686868696c60000a7b4000000000000000076
960000e667e50072c50515151515151515151525000000b400e4c600000000000000000000b376868696c6100035000047f6a4f767f6000000000000b4000000
67a6e6d505151515152500000077878797e4d5e7c64774a4e3e3e3e3000000000000000000758686868686868686868686868585858595000000000043758586
86858585470000000005151515151515151515250084944700c5e7e50000000000a40000000076868686859500350000f500b4f747f6000000000000b4000000
4795d5d7051515151525331000b472f70000e404146700b400000000001000000000000000768686868686868686868686868686868696000000d40000768686
868686866710c1000006151515151515151515250000034700e6c40000c5c60000b400000000768686868696c6350000f400b4f747f6000000000000b4000000
8797d5c4051515150414141414141414141414241547858585858585858585858585858585868686868686868686868686868686868696000000e4c6d4768686
868686864714240000000515151515151515152500003300c5d5c6000000e4c600b400000000768686868696d535000047f6b4f767f6000000000000b4000000
d5e7c400051515151515151515151515151515151567868686868686868686868686868686868686868686868686868686868686868696e6e50000e4d7768686
86868686671525000000051515151515151515041424e30000e4d5c6d400e6d7c6b400000000768686868696d735e50067f6b4f747f6000000000000b4000000
__label__
00000000000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000700000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000007000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000006000000000000000000000000000077600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000777700000000000000000000000000000000000000000000000000000000000000
00000000007700000000000000000000000000000000000000000000000006700770000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000007000060000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000d000000d000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000c00000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000d666d000d6666d066000d000d6666d00d66d00d666000000d6666d000000000000000000000000000000000000
000000000000000000000000000000000000066666660666666606600c000666666606666660666666d006666666000000000000000000000000000000000000
000000000000000000000000000000000000066000660660000006600c0006600000066000d00066666006600000000000000000066000000000000000000000
000000000000000000000000000000000000dd0000005ddd50005d00c0005ddd500000dd000000dd00005ddd5000000000000000000000000000000000000000
000000000000000000000000000000000000dd000dd0dd000000dd000050dd0000005000dd0005d50000dd000000000000000000000000000000000000000000
000000000000000000000000000000000000ddddddd0dddddd50ddddddd0dddddd50dddddd000dd00000dddddd50000000000000000000000000000000000000
00000000000000000000000000000000000005ddd5005dddddd0ddddddd05dddddd005dd50000dd000005dddddd0000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000d00000000000000000000000000d00000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000c000000000000000000000000000c0000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000700c00000000000000000000000000000c000006000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000006770d00000000000000000000000000000c000066000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000077601000000000000000000000000000000d000d6d00000000000000000000000000000000000000000
00000600000000000000000000000000000000000000c600d0000000000000000000000000000000016c00c00000000000000000000000000000000000000000
00000000000000000000000000000000000000000000d0000000000000000000000000000000000006d0000c0000000000000000000000000000000000000000
0000000000000000000000000000000000000000000c00000000000000000000000000000000000000000000c000000000000000000000000000000000000000
0000000000000000000000000000000000000000000100000000000000000000000000000000000000000000d000000000000000000000000000000000000000
000000000000000000000000000000000000000000d0000000000000000000000000000000000000000000000100000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000000d00000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000000100000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000000010000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000010000000000000000000000000000000000000000000000000001000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000ddddd0000d00ddddd00000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000dd000dd00d00dd0d0dd0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000dd0d0dd00d00ddd0ddd0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000dd000dd00d77dd0d0dd0000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000ddddd00d0000ddddd00000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000007000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000007000000700000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000007000000000000000000000000000000000000000000000000000000
00006606660666006606660660066606000000006606660666066600000666060600000000000000000000000000000000000000000000000000000000000000
00060606060060060000600606060606000000060006060666060000000606060600000000000000000000000000000000000000000000000000000000000000
00060606600060060000600606066606000000060006660606066000000660066600000000000000000000000000000000000000000000000000000000000000
00060606060060060600600606060606000000060606060606060000000606000600000000000000000000000000000000000000000000000000000000000000
00066006060666066606660606060606660000066606060606066600000666066600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000ddd000000000000000000000ddd00000000000000000000000000000dd000000dd000000000000770000ddd000000000000000000000000000000000000
00000ddd00dd0dd00dd00d0d000000d00d0d00dd0dd000dd00dd0dd000000dd000000d0d00dd0ddd0d0000000d0d0ddd0dd00dd00d0d00000000000000000000
00000d0d0d0d0d0d0d0d0ddd000000d00d0d0d0d0d0d0d000d0d0d0d000000dd00000d0d0d0d0dd00d0000000dd00dd00d0d0d0d0ddd00000000000000000000
00000d0d0ddd0d0d0d0d000d000000d00ddd0d0d0dd0000d0d0d0d0d00000d0d00000d0d0d0d0d000d0000000d0d0d000dd00dd0000d00000000000000000000
00000d0d0d0d0dd00dd00dd0000000d00d0d0dd00d0d0dd00dd00d0d00000ddd00000d0d0dd000dd00dd00000ddd00dd0d0d0d0d0dd000000000000000000000
00000000000000000000000000000000070000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000ccc00cc0cc000000ccc0c0c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000ccc0c0c0c0c00000c0c0c0c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000c0c0c0c0c0c00000cc00ccc00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000c0c0c0c0c0c00000c0c000c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000c0c0cc00ccc00000ccc0ccc00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000ddd00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000d0d0ddd0ddd0d0d0ddd0dd000dd0ddd0d0d0ddd0d000000000000000000000000000000600000000000000000000000000000000000000000000000
000000000ddd0dd000d00d0d0dd00d0d0d0d00d000d00dd00d000000000000000000000000000000600000000000000000000000000000000000000000000000
000000000d0d0d0000d00ddd0d000dd00ddd00d000d00d000d000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000d0d00dd00d00d0d00dd0d0d0d000ddd0d0d00dd00dd0000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000006600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000660000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000077000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000

__gff__
00000000000000000000000080000000000000000000000000808080028080020000000000000000000080000000800080000000000000000080000000000480838383839393938a8a8a8a0204040402838383839393938383830202040404028383838393939383838302020404040283838304838383838383020293040402
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
000000005051520000000000505151515152000000000000763e3e3e3e3e3e3e3e3e3e3e3e3e3e5456000000003e7461623e3e3e3e60515151523e3e3e3e3e3e3e5051515151515151515151515151515161623e3e60616161616161515151515152000000000000000000000000505152000000000000000000000000000000
00001000505152000000000050515151515200000000002374000000000000000000000000003e6466003a3b3b00765f5f0000000000505151523e3e0000003e3e505161616161616161616161616151524c4b3300000000006e7e5d505151515152000000000000000000000000505152000000000000000000000000000000
7f747575745152000000000050515151516200000000001f764f000000000000000000000000264042004f4f3b007600004f4f4f0000505151523e00000000003e50524c00002600004b00000000005052474830575874006e40424c5051515151526f290040414141423e3e0000505152000000000000000000000000000000
000000007f74620000000000505151515200000000000040414200004f4f4f000000000000000050520040424f5c74007f57585900005051515200003e3e3e000060623040414141424b000000001050520000006769005c7d5052005051515151526f000050515151523e3e0000505152000000000000000000000000000000
003e00007f766f006b00000050516161625e0000000000505152007f57585900000000000000005052006061740076007f676869005c50515152003e0000003e0000002750515151524b00003e00005052000000676900294e5052005051515151523e4f5c60615151523e000000505152000000000000000000000000000000
423e00005c766f007b00000050527d4c0000000c000000505152003e67686900004f00000000005052005f5f760076007f747879000050515152003e0000003e0000000050616161624b0000003e3e505200100077787400005052005051515151747574304e7d5051523e00003e505152000000000000000000000000000000
520000000074414141426f0050524c00191a1b1a1d1e1a505152003e6768690000744f4f4f4f4f50520000007400746f7f764c001c5a505151527f575858585900000000632700003e4b0000000000505200000000000000005052005051515151524c7f00004e5051520000003e505152000000000000000000000000000000
520000000050515151526f0060625e00002a0000002e2f505152007f676869000074414141414142525b3e0076004b007f766f007071616151527f777878787900000000000000003e4b0000000000505140414141423e3e3e505200505151515152007f00004950515200003e3e505152000000000000000000000000000000
520000000050515151526f005f5f00003900000000003f6061626f00777874007f606161616161617475740076004b007f746f004b00730060627f3a3b3b3b3b00000000000000003e4b000000000050515151515152000000505200505151515152007f0000005051520000003e505152000000000000000000000000000000
52007f744860515151526f004f000000000000000000003a3b00000027007600005f00000073005f5f5f5f0076004b007f6f00004b000000000100000000003b00000000000000003e4800000000005051515151514041414142520050515151515247344041414142524748003e505152000000000000000000000000000000
52003e760000505151526f007400000000000000000000003b0000000000760000000000015a5b0000000000764748007f746f004b000000404233404141414200000000000000000000000000000050515161616161616161616200606161515152000050515151515200003e3e505152000000000000000000000000000000
52003e766f5c507461626f00764a010000000000000000003b0000000000764f4f4f4f404141414141414141740000003e766f004b00005c50404142515151523e3e3e3e3e3e00000017003e3e3e3e5051525a5b7600000000004b004b00006061620000505151515152003e3e3e505152000000000000000000000000000000
52003e763e0050765f5f000076414141414141414141414142000000007f7441414141425151515151515151760026003e766f7a4b00010050515151515140414141414141423e3e3e3e3e4041414142515275757400000000004b004b000000000000005051515151527f6f0000505152000000000000000000000000000000
52007f740000507600004f4f74515151515151515151515152000000007f5051515151515151515151516161743e3e3e577458585947480050515151515151515151515151404141414141414251515151527300000000000000484848000000000100335051515151527f6f0000505152007a00000100000000000000000000
52000076003e50760000404174515151515151515151515152000000007f50515151515151515151515227004b57585868766868695e0000505151515151515151515151515151515151515151515151515200004f0000000000000000000040414141414141425151527f6f0000505140414247484849404141414141414141
526f00760000507600005051515151515151515151515151523e3e3e3e3e5051515151515151515151525a5b4b676868687668686900000050515151515151515151515151515151515151515151515151525e00746f00000000000000000050516161515161616161623e3e3e00505151515200000000505151515151515151
523e0074597f607400005051515151515161616161616161623e3e3e3e3e505151515151747575757575757574757575757475757400005c74757575747475745151515151515151515151515151515151524f4f763e3e3e3e3e3e3e3e3e3e505210005052000029004b00000000505151515200000000505151515151515151
523e00676900007600005051515151515200003e00270000003a3b000000505151515151526f000000000000005f5f5f5f5f5f5f76000000535d4c26000010505151515151515151515151515759515151525f5f740000003e3e3e3e3e000050523e005052004f4f4f746f00000050515151523a3b3b3b505151515151515151
523e006769000076000050515151515152002600293e000000003b000000505151515151526f00000048494041743e3e3e74470076000000535f3e3e3e00005051515151515151616161616177795151515233004b003e003e000000003e0050520000505200404248766f005a5b50515151522700003b606161616161615151
526f0067694749740000505151515151520000004f3e000000003b000000505151616161626f000000000050517658585874007f7600484953004f4f4f4f4f50515151515161624b4b0000000000575858585858585859000000000000003e5052003e60624d606200743070717142515151526f00000000005f5f0000005051
520000676900005f000050515151515140414141414141420040424748005051525f5f5f5f00000000003e50517668686869003e740000006300404141414142515151516200004b4b00003e00007768686868686868685858596f0000007f505200004b4e7d4c4b00003300004e50515151526f000000000040426f265c5051
52007f67690000000030505151515151515161616161746200505200007f505152000000150000003e3e0050517468686869007f7400003a3b00606161616151515151626f000048483e3e3e3e005f67686868686868687868696f0000007f5040414141414141424f4f4f40420050515151526f000000000050523e3e3e5051
52003e67693e0000003e505151515151516200000073745f005052293e3e50515200004f4f003e3e00003e606176686868696f274b0000003b000000000034505151526f0000003e3e3e3e3e0000006768686868686869296769000029007f50515151516161616171714142527f505151515200000000404141414141414141
52003e77793e3e3e3e3e606161515151520000001f005f004974747f6f275051525e0040423e00003e3e00000076686868693e004b5a5b404141423e3e3e00505151626f0000003e0000003e00005768686868686878793e77795e0000007f50515161623e00000000345051527f50515151525e00005c606161616151516161
5200000000000000000000000050515152470040420000000050527f6f0050515200005052003e3e000000000074757475757574744141616161523e3e3e005051525f000000003e003e003e003e676868687878793e3e3e3e3e000000007f5051523e3e0000000000006051527f50515151523e3e0000004b00003e50521000
5141414141414141414141420050515152000050524f4f4f4f50527f6f00505152003e50523e0000000000000050525f5f5f5f5f606174004b007400000000505152000000003e3e003e003e0000777878790000000000000000000000007f5051523e00003e3e3e33003450527f50515161623e3e3e3e3e4800000050526f00
7574747575757475747475740074757574000074747575757574743e3e29747574003e74740000000000004849505200000000000000000074005f00003e3350515200004f3e3e3e003e103e00004b00004b0000003e3e3e3e3e000000007f5051523e003e404141426f0060627f5051523e3e2700003e3e3e3e000050520029
687878787878787878787879006768686900000000007778787876000000776869003e7779000000000000005c60626c0000000000000000740000003e3e40425152003e74160000003e006a3e004b00004b01001c40423e40425e0000007f5051523e003e505151526f0000007f5051523e0000000000003e3e3e0050526f00
697d4c0000000000000000000067686869000000000000003e3e7400000000676900005f5f00000000001700004e7d4c000000001c0100004b0000003e3e5051515200000000003e3e3e40414141414141414141415152295052000029007f5051523e003e50515140414141414142515200000000000000003e3e0050520000
694c003d0000003e3e3e3e00006768686900001c0001000000334b00000023676933004f4f0000000000000000006d000000000040414142474800004041414251525b0000010000000050515151515151515151515151415152000000007f5051523e003e5051515151515151515151525e3e3e3e3e3e0000003e0050526f00
69001c0000003e3e3e3e3e3e00676868685874757459470074304a0000000067694700575900000000000000000000004f4f4f4f505151526f0000005051515151404142474848480000505151515151515151515151515151524f4f4f4f404251523e003e505151515151515151515152003e3e3e743e000000000050520029
6900575858585858585858585868686868686868686900007458585858585868693e3e67693e3e3e3e3e3e3e3e3e3e3e74414141425151526f00000050515151515151526f00000000005051515151515151515151515151515141414141425151523e003e50515151515151515151515200000000003e3e0000000060623e00
__sfx__
000200002830036370234702f3701d4702a37017470273701347023370114701e3700e4701a3600c46016350084401233005420196001960019600196003f6003f6003f6003f6003f6003f6003f6003f6003f600
0102000011070130701a0702407000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
010300000d07010070160702207000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200000642008420094200b420224402a4503c6503b6503b6503965036650326502d6502865024640216401d6401a64016630116300e6300b62007620056100361010600106000060000600006000060000600
000400000f0701e070120702207017070260701b0602c060210503105027040360402b0303a030300203e02035010000000000000000000000000000000000000000000000000000000000000000000000000000
000300001465012660106400d6500a63004640213001f6051d300206001d300347003470034700347003570035700357003570035700347003470034700337003370033700337000070000700007000070000700
00030000241700e1702d1701617034170201603b160281503f1402f120281101d1101011003110001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00020000101101211014110161101a120201202613032140321403410000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00030000077700a7700e7701077016770227702f7702f7602c7602c7502f7502f7402c7402c7302f7202f7102c700007000070000700007000070000700007000070000700007000070000700007000070000700
0003000005110071303f6403f6403f6303f6203f6103f6153f6003f6003f600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600
011000200177500605017750170523655017750160500605017750060501705076052365500605017750060501775017050177500605236550177501605006050177500605256050160523655256050177523655
252000001d0401d0401d0301d020180401804018030180201b0301b02022040220461f0351f03016040160401d0401d0401d002130611803018030180021f061240502202016040130201d0401b0221804018040
00100000070700706007050110000707007060030510f0700a0700a0600a0500a0000a0700a0600505005040030700306003000030500c0700c0601105016070160600f071050500a07005050030510a0700a060
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
391400002b5502b5552755027550275550560511605076050c605046050960511605086050d605006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
011000002953429554295741d540225702256018570185701856018500185701856000500165701657216562275142753427554275741f5701f5601f500135201b55135530305602454029570295602257022560
011000200a0700a0500f0710f0500a0600a040110701105007000070001107011050070600704000000000000a0700a0500f0700f0500a0600a0401307113050000000000013070130500f0700f0500000000000
092000002204022030220201b0112404024030270501f0202b0402202027050220202904029030290201601022040220302b0401b030240422403227040180301d0401d0301f0521f0421f0301d0211d0401d030
0108002001770017753f6253b6003c6003b6003f6253160023650236553c600000003f62500000017750170001770017753f6003f6003f625000003f62500000236502365500000000003f625000000000000000
002000200a1400a1300a1201113011120111101b1401b13018152181421813213140131401313013120131100f1400f1300f12011130111201111016142161321315013140131301312013110131101311013100
001000202e750377502e730377302e720377202e71037710227502b750227302b7301d750247501d730247301f750277501f730277301f7202772029750307502973030730297203072029710307102971030710
000600001877035770357703576035750357403573035720357103570000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
011800202943435710294303571029424377102942037710224443571022440274443c710274403c710274202e454357102e440357102e434377102e420377102e414244402b45035710294543c710294403c710
0018002005570055500554005530055200551005570075700a5700a5700a570005000a570000000a57003570075700557005570000000557005570055700000007570055700a5700c5700f570000000a57007570
010c0010336352e6003362500000336150000000000336002b6402b6302b6202b6102b6103f600376150000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000c002024440307102b4403071024430307002b43037700244203a7102b4203a71024410357102b410357001d44033710244403c7101d4303771024430337001d42035700244202e7101d4102e7102441037700
011800200c5700c5600c550000001157011560115500c5000c5700c5600f5710f56013570135600a5700a5600c5700c5600c550000000f5700f5600f550000000a5700a5600a5500f50011570115600a5700a560
011800200c5700c5600c55000000115701156011550000000c5700c5600f5710f56013570135600f5700f5600c5700c5700c5600c5600c5500c5300c5000c5000c5000a5000a5000a50011500115000a5000a500
000c0020247712477024762247523a0103a010187523a0103501035010187523501018750370003700037000227712277222762227001f7711f7721f762247002277122772227620070027771277722776200700
000c0020247712477024762247523a0103a010187503a01035010350101875035010187501870018700007001f7711f7701f7621f7521870000700187511b7002277122770227622275237012370123701237002
010c0000247712477024772247722476224752247422473224722247120070000700007000070000700007002e0002e0002e0102e010350103501033011330102b0102b0102b0102b00030010300123001230012
000c00200c3320c3320c3220c3220c3120c3120c3120c3020c3320c3320c3220c3220c3120c3120c3120c30207332073320732207322073120731207312073020a3320a3320a3220a3220a3120a3120a3120a302
000c00000c3300c3300c3200c3200c3100c3100c3103a0000c3300c3300c3200c3200c3100c3100c3103f0000a3300a3201333013320073300732007310113000a3300a3200a3103c0000f3300f3200f3103a000
00040000210551f0652c00523005250051b0051b00500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005
000c00000c3300c3300c3300c3200c3200c3200c3100c3100c3100c31000000000000000000000000000000000000000000000000000000000000000000000000a3000a3000a3000a3000a3310a3300332103320
001000000c3500c3400c3300c3200f3500f3400f3300f320183501834013350133401835013350163401d36022370223702236022350223402232013300133001830018300133001330016300163001d3001d300
000c0000242752b27530275242652b26530265242552b25530255242452b24530245242352b23530235242252b22530225242152b21530215242052b20530205242052b205302053a2052e205002050020500205
001000102f65501075010753f615010753f6152f65501075010753f615010753f6152f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
0010000016270162701f2711f2701f2701f270182711827013271132701d2711d270162711627016270162701b2711b2701b2701b270000001b200000001b2000000000000000000000000000000000000000000
00080020245753057524545305451b565275651f5752b5751f5452b5451f5352b5351f5252b5251f5152b5151b575275751b545275451b535275351d575295751d545295451d535295351f5752b5751f5452b545
002000200c2650c2650c2550c2550c2450c2450c2350a2310f2650f2650f2550f2550f2450f2450f2351623113265132651325513255132451324513235132351322507240162701326113250132420f2600f250
01100000072750726507255072450f2650f2550c2750c2650c2550c2450c2350c22507275072650725507245072750726507255072450c2650c25511275112651125511245132651325516275162651625516245
000800201f5702b5701f5402b54018550245501b570275701b540275401857024570185402454018530245301b570275701b540275401d530295301d520295201f5702b5701f5402b5401f5302b5301b55027550
00100020112751126511255112451326513255182751826518255182451d2651d2550f2651824513275162550f2750f2650f2550f2451126511255162751626516255162451b2651b255222751f2451826513235
00100010010752f655010753f6152f6553f615010753f615010753f6152f655010752f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
001000100107501075010753f6152f6553f6153f61501075010753f615010753f6152f6553f6152f6553f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
002000002904029040290302b031290242b021290142b01133044300412e0442e03030044300302b0412b0302e0442e0402e030300312e024300212e024300212b0442e0412b0342e0212b0442b0402903129022
000800202451524515245252452524535245352454524545245552455524565245652457500505245750050524565005052456500505245550050524555005052454500505245350050524525005052451500505
000800201f5151f5151f5251f5251f5351f5351f5451f5451f5551f5551f5651f5651f575000051f575000051f565000051f565000051f555000051f555000051f545000051f535000051f525000051f51500005
000500000373005731077410c741137511b7612437030371275702e5712437030371275702e5712436030361275602e5612435030351275502e5512434030341275402e5412433030331275202e5212431030311
002000200c2750c2650c2550c2450c2350a2650a2550a2450f2750f2650f2550f2450f2350c2650c2550c2450c2750c2650c2550c2450c2350a2650a2550a2450f2750f2650f2550f2450f235112651125511245
002000001327513265132551324513235112651125511245162751626516255162451623513265132551324513275132651325513245132350f2650f2550f2450c25011231162650f24516272162520c2700c255
000300001f3302b33022530295301f3202b32022520295201f3102b31022510295101f3002b300225002950000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b00002935500300293453037030360303551330524300243050030013305243002430500300003002430024305003000030000300003000030000300003000030000300003000030000300003000030000300
001000003c5753c5453c5353c5253c5153c51537555375453a5753a5553a5453a5353a5253a5253a5153a51535575355553554535545355353553535525355253551535515335753355533545335353352533515
0110000035575355551a545185351a5251c525185151a5151c5551a5351857533555335453353533525335253a5753a5453a5353a5253a5153a51533575335553354533545335353353533525335253351533515
001000200c0600c0300c0500c0300c0500c0300c0100c0000c0600c0300c0500c0300c0500c0300c0100f0001106011030110501103011010110000a0600a0300a0500a0300a0500a0300a0500a0300a01000000
001000000506005030050500503005010050000706007030070500703007010000000f0600f0300f010000000c0600c0300c0500c0300c0500c0300c0500c0300c0500c0300c010000000c0600c0300c0100c000
0010000003625246150060503615246251b61522625036150060503615116253361522625006051d6250a61537625186152e6251d615006053761537625186152e6251d61511625036150060503615246251d615
00100020326103261032610326103161031610306102e6102a610256101b610136100f6100d6100c6100c6100c6100c6100c6100f610146101d610246102a6102e61030610316103361033610346103461034610
00400000302453020530235332252b23530205302253020530205302253020530205302153020530205302152b2452b2052b23527225292352b2052b2252b2052b2052b2252b2052b2052b2152b2052b2052b215
001800002c500245001f5001c50019500284002840028400284002940029400066000460000600006000000000000000000000000000000000000000000000000000024400000000000000000000000000000000
__music__
01 0a0c5644
00 140c5444
00 0a4c1644
00 14521644
00 0a190c44
00 14190c44
00 0a551644
00 0a0c1644
02 0a115644
00 4a515744
01 1a1c2451
00 1a1d2444
00 1a1c1b64
00 1a1d1b64
00 1a1c1f24
00 1a1c1f24
00 1a221e24
02 1a202444
00 41424344
00 41424344
01 0a2a2944
00 142a2944
00 2f2b2944
00 272b2c44
00 2e302d44
00 27343144
02 14323544
00 41424344
00 41424344
00 41424344
01 3d0a4344
00 3d147e44
00 3d0a3e44
02 3d0a3e34
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
01 383a3c0a
02 393b3c0a
00 41494344

