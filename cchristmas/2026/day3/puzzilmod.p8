pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- puzzilmod
-- bY aETHERPIXEL
-- mADE WITH celestial 1.0
local _g,_pal=_ENV,pal
function _init()
	cartdata"aethers_puzzilmod"--save data
	poke(0x5f2d,1)--devkit
	poke(0x5f5c,255)--no input repeat
	poke(0x5f36,0x40)--no text scroll
	--menu & cart setup
	got_berries,room={},{dx=15,dy=15,pw=128,ph=128}
	for i,n in pairs(split"ggtick,_rticks,rticks,_ticks,ticks,seconds,minutes,timescale,time_acum,sfx_timer,ui_timer,camrx,camry,camtx,camty,zoom_scale,target_zs,jbuffer,dbuffer,debug,do_epileptics,do_vfx,impact_frms,screenshake,bg_idx") do
		_ENV[n]=split"0,0,0,0,0,0,0,1,0,256,0,0,0,0,0,1,1,0,0,0,true,true,0,0,1"[i]
	end
	menuitem(1,"set checkpoint",set_checkpoint)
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
		tbl[a]=a=="type" and b or tbl_copy(b)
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

function set_checkpoint()
	if (plr) _ticks,_rticks,chkp=ticks,rticks,tbl_copy(obj)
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
			_g._ticks,_g._rticks,chkp,plr_entrydata=0,0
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
				do_timer,dcarry=true,0
				load_room(dg(0,1))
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
		map(unsplit"1,1,36,32,7,4,128")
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
		for _ENV in all(wind_parts) do
			xv+=sin(_g.ticks*.01)+_g.rnd"2"-1-xv>>3
			yv+=.25-yv>>3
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
		rectfill(unsplit"2,9,8,20,0")
		--icons & text
		?"\#0"..deaths.."\n"..#got_berries,unsplit"9,9,7"
		sspr(unsplit"85,0,5,5,3,9,5,5")
		sspr(unsplit"90,0,5,5,3,15,5,5")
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
			hitbox,dashes,xv,yv,dash_frms,dash_effect,coy_frms=split"1,3,5,4,7",max(max_dashes,dcarry),unsplit"0,0,0,0,0,0,0"
			create_hair(_ENV)
		end
		_g.plr,_g.jbuffer,_g.dbuffer=_ENV,key"🅾️" and 4 or jbuffer,key"❎" and 4 or dbuffer
	end,
	update=function(_ENV)
		--movement & hair
		move_obj(_ENV,xv,yv)
		update_hair(_ENV)
		if (pause_plr) return
		--spike death
		local tx,ty=x+hitbox[1],y+hitbox[2]
		local dx,dy=tx+hitbox[3],ty+hitbox[4]
		local hits={[79]=dy%8>=6 and yv>=0,[95]=ty%8<=2 and yv<=0,[111]=dx%8>=6 and xv>=0,[127]=tx%8<=2 and xv<=0}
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
			coy_frms,tsp,lsp=6,2-v_inp,abs(xv)<=.25 and (v_inp==-1 and 8 or 5) or 6+ticks\2%4
			if (not was_grounded) init_smoke(_ENV)
		else
			x+=h_inp
			if tflag(_ENV,unsplit"0,0,0") or scol(_ENV) then
				--wallslide
				tsp,lsp=0,4
			else
				--falling look dir
				tsp,lsp=yv>=.25 and 1 or yv<=-.25 and 3 or 2,6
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
					x-=3
					local wall_dir=(tflag(_ENV,0,0,0) or scol(_ENV)) and 1
					x+=6
					wall_dir=wall_dir or (tflag(_ENV,0,0,0) or scol(_ENV)) and -1
					x-=3
					if wall_dir then
						psfx"2"
						init_smoke(_ENV,wall_dir*-6)
						xv,yv,_g.jbuffer,coy_frms=wall_dir<<1,unsplit"-2,0,0"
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
		if exit!=0 and dashes!=0 and (y<u or y>d) then
			dcarry=dashes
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
		if ((exit==0 or dashes==0) and y<u+1) y,yv=u+1,0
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
	local last={x=x+(xflip and 5 or 3),y=y+3}
	for i,_ENV in ipairs(hair) do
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
			plr.dashes=max(plr.dashes,max_dashes+1)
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

balloon={
	init=function(_ENV)
		hitbox,base_y,delay,t=split"-1,-1,9,9,11",y,0,rnd()
	end,
	update=function(_ENV)
		t+=.01
		if delay==0 then
			y=base_y+sin(t)*2.5
			if pcol(_ENV) then
				local hit=nil
				if tile==21 and plr.dashes==0 then
					plr.dashes=1
					hit=true
				elseif tile==22 then
					plr.yv,hit=-2,true
				end
				if hit then
					psfx"6"
					delay=60
					init_smoke(_ENV)
				end
			end
		else
			delay-=1
		end
	end,
	draw=function(_ENV)
		if delay==0 then
			spr(tile,x,y)
			spr(38+t*8%3,x,y+7)
		end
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
		spr(41,x,y)
		pal()
		local t=ticks*.01
		for i=t,t+.875,.125 do
			circfill(x+4+cos(i)*8,y+4+sin(i)*8,1,7)
		end
	end
}

--live objects
big_chest={
	init=function(_ENV)
		hitbox,particles,delay,_g.max_dashes=split"0,15,15,0,12",{},0,0
		tile\=30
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
		collected,timer=got_berries[roomid..x..y-4],0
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
		--move & check tangibility
		move_obj(_ENV,xv,0,1,1,true)
		solid,x,layer=bottom(plr)<y,(x+15)%(room.pw+15)-15,y
		--move player if solid
		y-=1
		if (solid and pcol(_ENV)) y+=1 move_on_axis(plr,"x",x-last,1)
		y,last,layer=layer,x,"0"
	end,
	draw=function(_ENV)
		spr(53,x,y-1,2,1)
	end
}

fake_wall={
	init=function(_ENV)
		solid=true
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
			if (tile==44) init_obj(berry,x+4,y+4,"2",16)
			init_smoke(_ENV,4,4)
			del_obj(_ENV)
		end
		hitbox=split"0,0,15,15,12"
	end,
	draw=function(_ENV)
		pal(9,12)
		spr(44,x,y,1,2)
		pal(split"1,2,3,4,5,6,7,8,13,10,11,12,12,14,15")
		spr(44,x+8,y,unsplit"1,2,true,true")
		pal""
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

monument={
	init=function(_ENV)
		x+=4
		hitbox,i,lines=split"-4,15,15,0,12",0,split(room.signtext,"\n")
	end,
	update=signpost.update,
	draw=signpost.draw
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
			_g.screenshake,delta=1,4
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
		if (not state) spr(51+abs(hdir),x+flr(delta)*hdir,y+flr(delta)*vdir,1,1,hdir==-1,vdir==-1)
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
		x+=.3
		y+=.1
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
		dashes,targ_y,_g.bg_idx=roomid==1 and 0 or 1,y,bg_idx or 2
		--load from entrydata
		if entrydata and not plr and not do_practice then
			_g.plr=tbl_copy(plr_entrydata)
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
				local p=init_obj(player,x,targ_y)
				p.hair,p.dashes=hair,dashes
				del_obj(_ENV)
			end
		end
		update_hair(_ENV)
	end,
	draw=function(_ENV)
		set_hairpal(dashes,true)
		draw_hair(_ENV)
		spr(yv<=-1 and 3 or yv>=1 and 1 or 2,x,y,1,1,xflip)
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
room,room_data,room_exits,room_tracks,mapdata=split"room_data,room_exits,room_tracks"
	,{--room pos & size | x,y,w-1,h-1,title
	"0,0,15,15,100M,\#7\f0tO \f1ascend \f0YOU NEED\n\#7\f0AT LEAST ONE DASH.",
	"16,0,15,15,200M",
	"32,0,15,15,300M",
	"48,0,15,15,400M",
	"64,0,15,15,500M,wALLJUMP TWICE!\niT GIVES EXTRA HEIGHT.\n\nuSE THE \fcbLUE bALLOON \f6AT\nTHE BOTTOM OF ITS ARC.",
	"80,0,15,15,600M",
	"96,0,15,15,700M",
	"112,0,15,15,800M",
	"0,16,15,15,900M",
	"16,16,15,15,1000M",
	"32,16,15,15,1100M",
	"48,16,15,15,1200M",
	"64,16,15,15,1300M",
	"80,16,15,15,1400M,eVER HEARD OF rEVERSE sUCTION?\ntHAT BE THE SOLUTION!",
	"96,16,15,15,1500M",
	"112,16,15,15,1600M",
	"0,32,15,15,1700M",
	"16,32,15,15,sUMMIT",
},{--room exits | ⬆️,⬇️,⬅️,➡️ | 0 = invalid, # = room to load
	"2,0,0,0",
	"3,0,0,0",
	"4,0,0,0",
	"5,0,0,0",
	"6,0,0,0",
	"7,0,0,0",
	"8,0,0,0",
	"9,0,0,0",
	"10,0,0,0",
	"11,0,0,0",
	"12,0,0,0",
	"13,0,0,0",
	"14,0,0,0",
	"15,0,0,0",
	"16,0,0,0",
	"17,0,0,0",
	"18,0,0,0",
	"0,0,0,0",
},{--room tracks | [room #] = track to play
	[1]=0,
},{--map data | assigned levels will be loaded from hex
	[3]="",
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
21,balloon
22,balloon
28,signpost
35,berry
44,fake_wall
45,big_chest
48,fall_floor
51,spring
52,spring
53,cloud
54,cloud
55,chest
56,chest
60,fake_wall
61,big_chest
79,upspike
95,downspike
104,monument
111,leftspike
127,rightspike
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
	ui_timer,obj,solids=30,{},{}
	for i,n in pairs(split"x,y,dx,dy,title,signtext") do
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
	if (not forceload) chkp=nil
	if id!=roomid then
		create_vfx()
		--new track, if needed
		local m=room_tracks[id]
		if (m and m!=last_track) last_track=m music(m,500,7)
	end
	roomid=id
	if chkp then
		obj,solids=tbl_copy(chkp),{}
		foreach(obj,function(o)
			if (o.type==player) plr=o
			if (o.solid!=nil) add(solids,o)
		end)
		return
	end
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
hud_bottom={'pos'}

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
__gfx__
000000000888888000a494a008aaaba00a494a80000000000000000000000000000000000000000017761166613b3bb000000000004003bb00430000004bbb30
0000000088a494a808aaaba0888888880abaaa800000000000000000000000000000000000000000777266161628882000000000004bbbbb004bb000004bbbbb
0000000022aaaba2888888888888881888888880000000000000000000000000000000000000000077787d0d0d89889000007000042bbb30042bbbbb042003bb
00000000228888882288881288f18f18218888200000000000000000000000000000000000000000628876666688988000077600040000000400bb3004000000
000000008888881822f18f1822fffff281f81f200000000000000000000000000000000000000000167711ddd112821000777700040000000400000004000000
0000000088f18f1088fffff0223333880fffff800000000000000000000000000000000000000000000000000000000006700770420000004200000042000000
00000000080000000800000088000080003333700033330007333300007333000033330000333700000000000000000007000060400000004000000040000000
000000000000000000000000080000000000700000700700000000700000070000077000007000000000000000000000d000000d400000004000000040000000
03b31bb00b1313b00000000000000000000000000028880000dccc00000000000000000000000000000000000000000c00024444000000000000000000024444
01b3bb3003b3bbb0000000000000000000000000088888200cccccd0000000000000000000d666d000d6666d066000d02444422200d66d00d6660000244b3222
0288882002888820aaaa0a0a00aaaa00000aa000087888800c7cccc00000000000000000066666660666666606600c004114141406666660666666d044798744
0898888008988880a00a9aa900aa9a00000aa000088888800cccccc00000000000000000066000660660000006600c0022144442066000d00066666022488442
0888898008888980a00a9aa900aa9a00000aa000088888800cccccc00000000000000000dd0000005ddd50005d00c0004444200000dd000000dd000044442000
08898880088988809a990000009a000000099000028888800dccccc00000000000000000dd000dd0dd000000dd000050000110005000dd0005d5000000011000
02888820028888200000000000000000000000000088820000cccd000000000000000000ddddddd0dddddd50ddddddd000017700dddddd000dd0000000017700
00288200002882000000000000000000000000000000000000000000000000000000000005ddd5005dddddd0ddddddd00676776605dd50000dd0000006767766
0000000000000000000000000000000000000000000000000000d0000000d000000d000000777700000000000000000057777667000000000000000000000000
0000000000000060000007000007777700000000000000000000d0000000d000000d000006000060000000d000000000777777770049fff70d00000000000000
00000000000000000000777000776770000000060000000000060000000060000006000070770007000000c0000000007777dd7709ff989900c0000000000000
0000000007000000077007000767760000077777000000000006000000006000000600007077820700700c0000000000777dccdd4f9fff77000c000006000000
0600000077700000777700000776600007767677067000000006000000060000000060007008880706770d000000000077dc99cc9ff7f777000c000066000000
000000000700000077770070067770000677667007776000000600000006000000006000700282070776010000000000679c77ccf9999ff70000d000d6d00000
00000000000000000770000000000000007760000776767000006000000600000000600006000060c600d00000000000777c77ccf99999990000010c00c00000
00000000000000000000000000000000000000000067677700006000000600000000600000777700d000000000000000777cddccf8999999000000d0000c0000
2444444224424442242012420000000000000000000677777777600000000000000000000000000c0660006666000660777cccccffffffff000000000000c000
421111244210112441000014000000000004200006777777777777600000000022222222000000010667176666717660677c9cccf89898f1000000000000d000
411111144110011420000002000000000009420277767766667767770288828021111112000000d0007171700717170067dc7ccc9898f8f10000000000000100
4111111441000002100000000499994000094050776766dddd6676772899989821111118000001000055995005995500779cdcccf89888ff0000000000000d00
41111114200000140000000102444420000940500d766dddddd667d089998982811111120000010000577650056775007779cc99989999ff0000000000000100
411111144110011420000002002002000009420200000000000000002dd76dd22dd76dd200000100001767100176710077779977489888990000000000000010
421111244211012441000014000550000004200000000000000000002899989228999892000000000056661001666500777777772498f8880000000000000000
24444442244424422421024200200200000000000000000000000000899989828999898200010000019919900991991057777677222222220000000000000001
57777777777777777777777557777775077777777777777777777770077777702499499949994999499949924999499955555555000000005555555500000000
77777777777777777777777777777777700006660000666000006667700066674224222422242224222422442224222455555550000000000555555500000000
7777ddddd777777ddddd77777777777770cc777cccc777ccccc7770770c777072444444444444444444444424444444455555500000000000055555500000000
777dcccccdd77ddcccccd777777dd77770c777cccc777ccccc777c07707c7c070022222000000000022222000002200055555000000000000005555500000000
77dccccccccddccccccccd7777dccd77706060000606000006060007700600072444200000000000000244420004200055550000000550000000555500600060
77cc77ccccccccccccc7cc7777cccc77700600000060000000600007760000072220000000000000000002220004400055500000005555000000055550705070
77cc77cccccccccccccdcc7777c7cc777600000060000000600c000770000c070000000000000000000000000002400055000000055555500000005556765676
77ccddcccccccccccccccc7777cdcc77700000000000000000000007700000070000000000000000000000000002200050000000555555550000000516661666
77cccccccccccccccccccc7777cccc77700000000000000000000007700000070000000000000000000000000004200000000005555555555000000066616661
777cccccccccccccccccc777777ccc777000000c000000000000000770cc0007000000000000500000ee0ee00004400000000055555555555500000067616761
777cccccccccccccccccc777777ccc7770000000000cc0000000000770cc0007000000000000303000ee8ee00002400000000555555555555550000077657765
7777cccccccccccccccc777777dcc77770c00000000cc00000000c0770000c0700001000003050b0000898000002200000005555555555555555000006050605
7777cccccccccccccccc777777ccc777700000000000000000000007700000070100b0100051531000ee8ee00004200000005555555555555555000007000700
777dccccccccccccccccd777777cc77770000000000000000000000770c00007001b11000351bb0000ee3ee00004400000000555555555555550000000000000
777cccccccccccccccccc777777cc77770000000c00000000000000770000007031b113001b1bb100000b0000002400000000055555555555500000000000000
77dccccccccccccccccccd7777dccd777000000000000000000000077000c00703133130013133100000b0000002200000000005555555555000000000000000
77cccccccccccccccccccc77777ccc77700000000000000000000007700000070000000000000000000000000677776050000000555555550000000500000066
77cccccccccccccccccccc77777cc777700000000000000000000007700c00070000000000000000000000006777777655000000055555500000005500006777
77cc7cccccccccccc77ccc77777cc777700000000000c00000000007700000070000000000000000000600007777777755500000005555000000055500000066
77ccdcccccccccccc77ccc7777dcc7777000000cc0000000000000077000cc070000000000000000006600007776117755550000000550000000555500000551
777cccccccc77ccccddcc77777cccd777000000cc0000000000c00077000cc07000288eeee882000006067007771336755555000000000000005555500000066
7777ccccc777777ccccc777777cccc7770c00000000000000000000770c000070028eeeeeeee820006cc77006163331655555500000000000055555500006777
777777777777777777777777777cc77770000000000000000000000770000007008e8eeeeee8e80006cc70706333bb3655555550000000000555555500000066
577777777777777777777775577777750777777777777777777777700777777000822222e2e2280006070c700333bb3055555555000000005555555500000551
577777777777777777777775577777750777777777777777777777700777777000eeeeeeeeeeee0006070c7003333330cccccccc555555555555555511550000
777777777777777777777777777777777000066600006660000066677000666700e22e2222e22e0006cc707003b33330c77ccccc505555555550055566700000
7777ddd77d7777dd7ddd7777777d777770cc777cccc777ccccc7770770c7770700eeeeeeeeeeee0006cc770003333330c77cc7cc555500555500005567767000
777dcccddcdd7dccdcccd77777dcdd7770c777cccc777ccccc777c07707c7c0700eee222e22eee00006067000133b310cddccdcc555500555000000566600000
777cccccccccdcccccccc77777cccc7770606000060600000606000770060007008eeeeeeeeee8000066000000333300cccccccc555555555000000511550000
7777ccc77777c7777ccc7777777cc77770060000006000000060000776000c0700888888888888000006000000022000cc7ccccc550555555500005566700000
777777777777777777777777777777777600000060000000600000077000000700887788877778000000000000044000ccdcc7cc555555555550055567767000
577777777777777777777775577777750777777777777777777777700777777007777777777777700000000000244200cccccdcc555555555555555566600000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000210000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000f4000000f4000000f40000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000073f4f403f4f4f403f4f4f4030000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
84b4a404141414141414141414141414000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b50006161616161616161616161616000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b5000000f6f5f5f50000f6f5f5f5000000000000000000d0000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b40000000000000000000000000001000000000000000004240000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b500f4f4f4f70000f4f4f4f7000000000000000000004405250000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
84b4a404141414141414141414141414000000000000004506250000000061000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b50006161616161616161616161616000000000000004656052400000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b5000000000000c300f50000000000000000000000000000052500000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b40000000000f4f40000000000000000000000000000a6000515240000b3000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00b500f4f4f4f40424f4f4f4f4f4001000000004142454545405c725000414140000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
14141414141414151514141414142494001000061616171717161626000616160000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1515c7151515151515151515c7152500006100610061006100610061006100610000000000000000000000000000000000000000000000000000000000000000
__label__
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
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007000000000000000000000000000000000000000000000000000000000000000
00000000000000000000006000000000000000000000000000000000000000077600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000777700000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000006700770000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000007000060000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000d000000d000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000c00000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000d666d000d6666d066000d000d6666d00d66d00d666000000d6666d000000000000000000000000000000000000
000000000000000000000000000000000000066666660666666606600c000666666606666660666666d006666666000000000000000000000000000000000000
000000000000000000000000000000000000066000660660000006600c0006600000066000d00066666006600000000000000000000000000007000000000000
000000000000000000000000000000000000dd0000005ddd50005d00c6005ddd500000dd000000dd00005ddd5000000000000000000000000000000000000000
000000000000000000000000000000000000dd000dd0dd000000dd000050dd0000005000dd0005d50000dd000000000000000000000000000000000000000060
000000000000000000000000000000000000ddddddd0dddddd50ddddddd0dddddd50dddddd000dd00000dddddd50000000000000000000000000000000000000
00000000000000000000000000000000000005ddd5005dddddd0ddddddd05dddddd005dd50000dd000005dddddd0000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000d00000000000000000000000000d00000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000c000000000000000000000000000c0000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000700c00000000000000000000000000000c000000000000000000000000000000000000000000000000
0000000000070000000000000000000000000000000006770d00000000000000000000000000000c000000000000000000000000000000000000000000000000
00000000000700000000000000000000000000000000077601000000000000000000000000000000d00000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000c600d0000000000000000000000000000000010c00000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000d0000000000000000000000000000000000000d000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000c00000000000000000000000000000000000000000000c000000000000000000000000000007000000000
0000000000000000000000000000000000000000000100000000000000000000000000000000000000000000d000000000000000000000000000000770000000
000000000000000000000000000000000000000000d0000000000000000000000000000000000000000000000100000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000000d00000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000000100000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000000010000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000010000000000000000000000000000000000000000000000000001000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000ddddd0000d00ddddd00006600000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000dd000dd00d00dd0d0dd0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000dd0d0dd00d00ddd0ddd0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000dd000dd00d00dd0d0dd0000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000ddddd00d0000ddddd00000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00006606660666006606660660066606000000006606660666066600000666060600000000000000000000000000000000000000070000000000000000000000
00060606060060060000600606060606000000060006060666060000000606060600000000000000000000000000000000000000000000000000000000000000
00060606600060060000600606066606000000060006660606066000000660066600000000000000000000000000000000000000000000000000000000000000
00060606060060060600600606060606000000060606060606060000000606000600000000000000000000000000000000000000000000000000000000000000
00066006060666766606660606060606660000066606060606066600000666066600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000ddd000000000000000000000ddd00000000000000000000000000000dd000000dd000000000000000000ddd000000000000000000000000000000000000
00000ddd00dd0dd00dd00d0d000000d00d0d00dd0dd000dd00dd0dd000000dd000000d0d077d0ddd0d0000000d0d0ddd0dd00dd00d0d00000000000000000000
00000d0d0d0d0d0d0d0d0ddd000000d00d0d0d0d0d0d0d000d0d0d0d000000dd00000d0d0d0d0dd00d0000000dd00dd00d0d0d0d0ddd00000000000000000000
00000d0d0ddd0d0d0d0d000d000000d00ddd0d0d0dd0000d0d0d0d0d00000d0d00000d0d0d0d0d000d0000000d0d0d000dd00dd0000d00000000000000000000
00000d0d0d0d0dd00dd00dd0000000d00d0d0dd00d0d0dd00dd00d0d00000ddd00000d0d0dd000dd00dd00000ddd00dd0d0d0d0d0dd000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000ccc00cc0cc000000ccc0c0c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000ccc0c0c0c0c00000c0c0c0c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000c0c0c0c0c0c00000cc00ccc00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000070
0000000c0c0c0c0c0c00000c0c000c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000c0c0cc00ccc00000ccc0ccc00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000ddd00700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000d0d0ddd0ddd0d0d0ddd0dd000dd0ddd0d0d0ddd0d000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000ddd0dd000d00d0d0dd00d0d0d0d00d000d00dd00d000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000d0d0d0000d00ddd0d000dd00ddd00d000d00d000d000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000d0d00dd00d00d0d00dd0d0d0d000ddd0d0d00dd00dd0000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000007700000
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
0000000000000000000000008000000000000000000000000080808002808002000000000000000000008000000080008000000000000000008002020000008083838383939393938a8a8a8a04040402838383839393939302020202040404028383838393939393020204020404040283838383939393930202040283040402
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
71717171717171714215155051517c51525d7d5d4c000000004e5d7d5d5d7e5d0000000000000000004f4f4f4f4f4f505d5d7e5d4c00000000507c4141414141525e00006f5455565051616161616161000000000000004f4f4f4f4f4f4f4f4f5d7d5d4c00000000000000000000000000430000000000001200000000000000
4c0000000c0000006300006061616151525d4c4d370000000000004e5d7d5d5d00000000000000155c707171717171517d5d4c0000000000006061515151517c527f00236f54005650627d4c00000000000000000000004041414141414141415d4c000000370000000000000000000000530000000000000000000000000000
12191a1b1a1d1e1a5b00005f5f5f5f50524c6e5d7d5e000000000000004e5d7d4f4f4f4f4f4f4f4f006d00006f4e7d504c00000000000000005b0050517c5161527f00006f540056537e4c0000000000001500000000005061616161616161614c000000494b000000000000000000006f607200000000000000000000000000
00002a0016002e2f5b00000000000050526e7e4c6d0000000000000000004e5d7171717171717142000000006f004e500000000000000000005b00505151525f527f00006f540066634c3700000000004f4f00004f4f4f53000000000000120000000000005b0000000000000000000000374700000000000000000000000000
003900000000003f5b00000000000050525d4c0000000000000000000000004e5f5f5f5f5f5f5f634f4f4f40420000500000000000000000005b00505151521551425e006f545673474849000000000071724f4f70717162304042000000000000000000005b0000000000004f0000004a446600000000000000000000000000
427f00000000005f3000000000000050524c0000000000000000000000001200000015000000005f5f5f5f60624f4f500000000000000000005b37507c515200515200006f646575660000000000000000005f5f000000000050626f744545451200000070720000000000003000000000570000000000000000000000000000
527f000000000000000000000000005052000000000035000000000000003500004f4f4f4f4f4f4f4f4f00006a006e50000000000000000000494a60615152007c52001f0000000000000000000000000040414274460037005300006f64656500000000000000000000000000000000005700474f4f4f00004f4f4f4f4f0000
527f0000370000000000000000006f50520000000000000000000000000000000040414141725f5f5f5f74754545454500000000000000000000004e7d606200515141414171717200000000000000000060617c42647576005300000000007a00000000000000000000000000000000005700547640425f5f40717171420000
52744545460000000000006b00000050520000000000004f000000000000000000506161620000000000006f545500000000000000000000000000004e5d470051517c5162000000000000005c404141005f5f60514141420053000000000000000000000000000000000015004f0000005730677061625f5f5300000063006f
51426465660000000000007b005a00505200000000000030000000000000000000535c5e0000005c5e00006f54005500000000000000000000000000004e57007c6161620000000000000000005061610000005f60517c526f50414141414200000000000000000000000000003000004f672c00006f0000005300730000006f
516171717200000000007071414141515200000000000000000000000000000000534e4c5a4f4f4f4f4f4f6f54005555000000000000000000000000000057005274467f0000000000404200005300126c0000006e6051526f505161616162004f4f4f4f4f4f4f4f4f4f4f4f4f4f00005f5b0000006f00000053005f7347006f
627d4c000000000000007a00507c51515200000000000000000000000000000000530000407171717171726f54005500000000000000000000000000000057005142577f000000000050524800530000426c006e4c6f50526f50625f5f5f5f007171717171717171717171717142000045454546006f4042005300005f57156f
7e5d5e0000000000000000006061517c5200000000000000000000000000000000634f4f530000006b00006f640000000000000000000000000000005a4466005152677f000000005c50520000630000527e5e6d006f50526f637f00004f00000000000000000000000000000063000055000056006f50526f5300005c57006f
5d4c006b000000006869000044465051625e00006a0000000000004f4f4f4f4f595f5f5f530000007b006e4042545500000000000000000000004071726700007c51427f000000000050520000000000524e6c4d006f606200000000004300000000000000000000000000000000000000005556006f50526f6300000057006f
4c00007b0000580178795900646650514c00000073000000000001404141414141414141520001004041416162540055000000000000010000005300000012435151527f1c010000005052000016000052014e7d6c444546434f4f4f4f534f4f0100000000000000000000000000000000000056016f50520000000000544545
4141414141414141414141414141517c4f4f4f4f4f4f4f4f4f004a50517c5151516161616248494a60616274756565650000000000350035003563005c70715161616171724800000050524f4f4f4f4f5248496d4e54555650414141415141410000350000000000000035000000000065656566486f60617171717172646565
120000000000000000000000005b00001500006f437f00000000000000000000005b0000000000000000000000000000517c51517c521515151550517c7c517c5151517c515152006f50517c5151515151515151515152000050517c515151510000000000000000000000000000000051616161616161616161616161616200
000000000000000000000000005b37004f00006f537f00000000000000000000005b0000000000000000000000000000616161616162000000006061616161617c515151515162006f6051516161617c515151515151520000506161616161510000000000000000000000000000150052000000000000000000000000000000
000000000000000016000000004b494a5f00006f637f00000000000000000000005b000000000000000000000000000000000000335f000000000000000000005151515151527f00006f50527f4f155051616161517c52000053154f4f0000500000120000000000000000000000000052001200004f00004f00000000370000
000000000000000000000000005b000000000000000000000000000000000000494300000000000000000000000000000023004b30430000000000000000000051517c7c51627f00006f60624f5f6f505200005c6061625e00633070720000500000000000000000000000000000000052003000003000003000004b49494b00
000000000000000000000000005b00004f000000000000000000000000000000005300000000000000000000000000000000007071617171717171714142000061616161527f0000000000006f6f4f50520012006d5f6d0000006e7d5d6c00500000000000000000004f4f0000001600524f4f4f4f4f4f4f4f4f4f5b00595b00
4f3300000000000000000000347072005f00007071727f00000000000000003000530000000000000016000000001200003a0000000000000000000050520000005b0030637f000000006f707171716152003a00004f0000006e5d5d7e4c37600016000000000000004042000000000051414141414141414141414141417200
484900000000000000000000005f5f000000000000000000000016000000000016630000000000000000000000003b0041414141717171717171420050520000005b003300004f4f0000005f5f5f00005141414141414141414141424849494a00000000004f4f0000505200000000005151515151515151517c515151627f00
0000000000000000000000000000000000000000000000000000000000000000005f0000000000000000000000004b00616161625f000000005f6300505200004849434f4f4041414141414141427f00515151515151517c5151515200000000000000006f40427f005052000000000051517c515161616161616161627f0000
000000000000000000000000000000000000000000000000000000000000000000006b00000000000000000000005b005f5f5f5f00004f4f000000005052000012005041415161616161616161627f0051515151517c5151517c515200000000000000004f60627f0060624f000000006161616162006f7f5b00005b0000006b
000000000000000000000000000000000000000000000000000000000000004f00377b00001c00004f4f4f4f00005b00004f4f00004f40424f00004f505200004f4f606161625f5f5f5f5b00000000005151616161616161616161624f4f4f4f000000005f5f5f00005f5f5f000000003c005f5f5f006f7f5b00005b0000007b
4f4f4f000000000000000000000000000000000000000000000000006f434f43417171717171717171727f6f707171716f70427f6f405151427f6f407c5200005f5f5f5f4446000000005b00000000007c5200006e7d5d5d4c0000005f5f5f5f0000000000000000000000000000000000004f4f0000006f7475757670414141
757546004300000000000000000000000000000000000000000000006f635f63625f5f5f5f5f5f5f5f5f00005f5f5f5f005b534f4f507c51524f4f505152000000004f0054564f4f4f4f40414141414151526f704141414141414142000000000000000000000000000000000000000000007071727f0000007a00006f505151
5f7e67005300000000000000000000150000000000000000000000006f7f006f5f000000000000000000000000000000005b60717161616161717161616200004141424f64665f5f5f5f6061616161615152006f606161616161515200000000000000000000000000000000000000000000000000000000000000006f606161
015f6f005300000000000000000000000000000000000000000000006f7f006f00000000000000000000000000000000004b000000000000005f5f5b005f00007c51525f305b000100005b5f0000003751520000003c005f5f5f5052002d000000000000000000000000000000000000484b00000000000000000000005b0000
000040716200000000000000300000000000000000000000000000006f7f016f0100006f437f00000000000000000000015b000000000000004f4f5b4f0000005151514141424849494a434f4f4f4041515200004f4f4f01001c5052000000004f4f4f4f4f4f4f01374f4f4f4f4f4f4f1c5b00000000004f00000000005b0001
00005300000000000000000000000000000000000000000000000000004b494a0016006f537f00000000000000000000484b0000000000000049494949490000517c51517c520000000050414141515151514141414142484a40517c4141414141414141414142484a404141414141414849000000003473000000000049494a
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

