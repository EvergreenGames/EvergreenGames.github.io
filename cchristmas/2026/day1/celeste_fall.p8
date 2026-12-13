pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- [initialization]
-- by superboi

function vector(x,y)
	return {x=x,y=y}
end

function rectangle(x,y,w,h)
	return {x=x,y=y,w=w,h=h}
end

--global tables
objects,got_fruit={},{}
--global timers
freeze,delay_restart,sfx_timer,music_timer,ui_timer=0,0,0,0,-99
--global camera values
draw_x,draw_y,cam_x,cam_y,cam_spdx,cam_spdy,cam_gain=0,0,0,0,0,0,0.25

-- [entry point]

local stupid = '114,75,8,14|120,76,8,14|98,73,5,14|104,75,7,14|19,55,6,14|23,112,20,48,2,1|14,52,5,14|19,51,6,14|77,113,66,49,2,1|20,48,27,112,2,1|61,59,7,14|69,61,8,14|76,57,8,14|81,59,8,14|61,52,5,14|68,49,6,14|74,47,7,14|81,51,6,14|63,43,5,14|71,40,6,14|76,39,7,14|87,60,7,14|56,62,6,14|80,51,9,14|61,50,8,14|78,37,5,14|61,40,4,14|65,32,4,14|67,36,6,14|72,31,6,14|66,30,4,14|75,28,6,14|70,20,6,14|75,35,8,14|62,32,3,14|64,26,3,14|81,43,6,14|81,32,4,14|77,23,5,14|71,16,5,14|74,13,4,14|75,15,4,14|70,10,3,14|33,65,6,14|10,68,5,14|16,71,3,14|20,70,4,14|27,72,5,14|33,72,3,14|99,48,4,14|100,39,2,14|101,42,3,14|104,34,5,14|105,27,4,14|112,24,5,14|118,29,4,14|106,20,3,14|110,18,4,14|115,21,4,14|111,13,2,14|113,17,3,14|22,29,3,14|27,29,2,14|29,31,0,14|28,34,2,14|19,28,2,14|21,24,2,14|23,24,3,14|24,28,2,14|-6,58,8,14|-5,50,6,14|0,71,6,14|36,71,3,14|39,71,3,14|23,50,6,14|23,59,5,14|29,57,6,14|12,60,4,14|16,62,3,14|31,50,3,14|23,47,8,14|16,47,5,14|29,60,6,14|25,39,4,14|15,38,1,14|16,42,3,14|18,37,3,14|26,42,6,14|27,50,9,14|28,59,9,14|18,58,9,14|26,39,7,14|22,35,7,14|-5,66,6,14|-3,56,3,14|-5,63,9,14|-5,67,7,14|-3,74,8,14|116,77,107,125,2,1|121,77,7,14|110,82,6,14|98,80,4,14|93,78,6,14|123,67,7,14|112,66,8,14|97,66,7,14|105,60,7,14|119,59,7,14|115,51,6,14|105,49,6,14|97,55,5,14|119,46,6,14|121,54,8,14|110,42,7,14|118,36,6,14|121,44,6,14|105,42,6,14|109,33,8,14|40,25,50,125,2,1|34,70,9,14|41,70,9,14|51,67,5,14|52,71,9,14|60,71,9,14|53,65,0,14|33,60,11,14|46,57,8,14|52,57,5,14|36,49,4,14|44,49,5,14|52,48,5,14|38,44,4,14|44,42,4,14|50,42,5,14|39,38,4,14|46,37,8,14|52,39,6,14|35,43,5,14|23,29,5,14|40,31,3,14|41,27,2,14|44,27,5,14|47,23,6,14|48,28,7,14|54,34,5,14|59,37,5,14|72,10,4,14|66,78,2,14|69,77,2,14|69,75,2,14|72,77,2,14|68,72,2,14|69,75,3,14|47,16,2,14|26,78,3,14|30,80,2,14|35,81,1,14|34,80,0,14|32,80,2,14|36,81,0,14|34,81,0,14|37,80,0,14|34,76,6,14|42,77,5,14|51,79,4,14|46,75,6,14|56,78,5,14|66,79,5,14|60,78,4,14|70,79,3,14|73,78,2,14|71,80,3,14|74,80,2,14|28,78,2,14|28,76,3,14|26,78,4,14|25,78,0,14|24,76,1,14|23,81,0,14|2,126,13,14|37,114,12,14|19,123,16,14|48,123,16,14|59,120,11,14|74,124,16,14|105,124,8,14|101,122,8,14|91,122,16,14|124,120,7,14|115,127,12,14|118,117,8,14|108,117,5,14'

function _init()
	frames,start_game_flash=0,0
	music(40,0,7)
	lvl_id=0
	bg = parse_bg(stupid)
end



function begin_game()
	max_djump=1
	deaths,frames,seconds_f,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col,tree,trunk,cake=0,0,0,0,0,true,0,3,13,2,4,1
	music(0,0,7)
	load_level(1)
end

function is_title()
	return lvl_id==0
end

-- [effects]

clouds={}
for i=0,16 do
	add(clouds,{
		x=rnd"128",
		y=rnd"128",
		spd=1+rnd"4",
	w=32+rnd"32"})
end

particles={}
for i=0,24 do
	add(particles,{
		x=rnd"128",
		y=rnd"128",
		s=flr(rnd"1.25"),
		spd=0.25+rnd"5",
		off=rnd(),
		c=6+rnd"2",
	})
end

dead_particles={}

-- [function library]

function psfx(num)
	if sfx_timer<=0 then
		sfx(num)
	end
end

function round(x)
	return flr(x+0.5)
end

function appr(val,target,amount)
	return val>target and max(val-amount,target) or min(val+amount,target)
end

function sign(v)
	return v~=0 and sgn(v) or 0
end

function two_digit_str(x)
	return x<10 and "0"..x or x
end

function tile_at(x,y)
	return mget(lvl_x+x,lvl_y+y)
end

function spikes_at(x1,y1,x2,y2,xspd,yspd)
	for i=max(0,x1\8),min(lvl_w-1,x2/8) do
		for j=max(0,y1\8),min(lvl_h-1,y2/8) do
			if({[17]=y2%8>=6 and yspd>=0,
			[27]=y1%8<=2 and yspd<=0,
			[43]=x1%8<=2 and xspd<=0,
			[59]=x2%8>=6 and xspd>=0})[tile_at(i,j)] then
				return true
			end
		end
	end
end
-->8
-- [update loop]

function _update()
	frames+=1
	if time_ticking then
		seconds_f+=1
		minutes+=seconds_f\1800
		seconds_f%=1800
	end
	frames%=30

	if music_timer>0 then
		music_timer-=1
		if music_timer<=0 then
			music(10,0,7)
		end
	end

	if sfx_timer>0 then
		sfx_timer-=1
	end

	-- cancel if freeze
	if freeze>0 then
		freeze-=1
		return
	end

	-- restart (soon)
	if delay_restart>0 then
		cam_spdx,cam_spdy=0,0
		delay_restart-=1
		if delay_restart==0 then
			load_level(lvl_id)
		end
	end

	-- update each object
	foreach(objects,function(obj)
		obj.move(obj.spd.x,obj.spd.y,0);
		(obj.type.update or stat)(obj)
	end)

	--move camera to player
	foreach(objects,function(obj)
		if obj.type==player or obj.type==player_spawn then
			move_camera(obj)
		end
	end)

	-- start game
	if is_title() then
		if start_game then
			start_game_flash-=1
			if start_game_flash<=-30 then
				begin_game()
			end
		elseif btn(🅾️) or btn(❎) then
			music"-1"
			start_game_flash,start_game=50,true
			sfx"38"
		end
	end
end
-->8
-- [draw loop]

function _draw()
	if freeze>0 then
		return
	end

	-- reset all palette values
	pal()

	-- start game flash
	if is_title() then
		if start_game then
			for i=1,15 do
				pal(i, start_game_flash<=10 and ceil(max(start_game_flash)/5) or frames%10<5 and 7 or i)
			end
		end

		cls()
	
		-- credits
		sspr(unpack(split"72,32,56,32,36,32"))
		?"🅾️/❎",55,80,5
		?"maddy thorson",40,96,5
		?"noel berry",46,102,5
		?"mod by superboi",36,108,5

		-- particles
		foreach(particles,draw_particle)
		poke(0x5f2e,1)
			pal({[0]=0,1,2,-14,4,5,6,7,8,9,10,-1,12,13,-2,15},1)
		return
	end
		
	-- draw bg color
	cls(flash_bg and frames/5 or bg_col)
	
	-- bg clouds effect
	foreach(clouds,function(c)
		c.x+=c.spd-cam_spdx
		rectfill(c.x,c.y,c.x+c.w,c.y+16-c.w*0.1875,cloud_col)
		if c.x>128 then
			c.x=-c.w
			c.y=rnd"120"
		end
	end)
	
	draw_bg(bg)

	--set cam draw position
	draw_x=round(cam_x)-64
	draw_y=round(cam_y)-64
	camera(draw_x,draw_y)

	-- draw bg terrain
	pal(3,cake)
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,4)
	pal()
	--set draw layering
	--positive layers draw after player
	--layer 0 draws before player, after terrain
	--negative layers draw before terrain
	local pre_draw,post_draw={},{}
	foreach(objects,function(obj)
		local draw_grp=obj.layer<0 and pre_draw or post_draw
		for k,v in ipairs(draw_grp) do
			if obj.layer<=v.layer then
				add(draw_grp,obj,k)
				return
			end
		end
		add(draw_grp,obj)
	end)

	-- draw bg objects
	foreach(pre_draw,draw_object)
	
	-- draw terrain
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,2)
	
	-- draw fg objects
	foreach(post_draw,draw_object)

	-- draw jumpthroughs
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,8)

	-- particles
	foreach(particles,draw_particle)

	-- dead particles
	foreach(dead_particles,function(p)
		p.x+=p.dx
		p.y+=p.dy
		p.t-=0.2
		if p.t<=0 then
			del(dead_particles,p)
		end
		rectfill(p.x-p.t,p.y-p.t,p.x+p.t,p.y+p.t,14+5*p.t%2)
	end)

	-- draw level title
	camera()
	if ui_timer>=-30 then
		if ui_timer<0 then
			draw_ui()
		end
		ui_timer-=1
	end
	poke(0x5f2e,1)
pal({[0]=0,1,2,-14,4,5,6,7,8,9,10,-1,12,13,-2,15},1)
end

function draw_particle(p)
	p.x+=p.spd-cam_spdx
	p.y+=sin(p.off)-cam_spdy
	p.off+=min(0.05,p.spd/32)
	rectfill(p.x+draw_x,p.y%128+draw_y,p.x+p.s+draw_x,p.y%128+p.s+draw_y,p.c)
	if p.x>132 then
		p.x=-4
		p.y=rnd"128"
	elseif p.x<-4 then
		p.x=128
		p.y=rnd"128"
	end
end

function draw_time(x,y)
	rectfill(x,y,x+44,y+6,0)
	?two_digit_str(minutes\60)..":"..two_digit_str(minutes%60)..":"..two_digit_str(seconds_f\30)..":"..two_digit_str(round(seconds_f%30*100/30)),x+1,y+1,7
end

function draw_ui()
	rectfill(24,58,104,70,0)
	local title=lvl_title or lvl_id.."00 m"
	?title,64-#title*2,62,7
	draw_time(4,4)
end

	function parse_bg(s)
	local data,out = split(s,"|"),{}
	
	-- create table of shapes
	for i = 1,#data do
		out[i]=split(data[i])
	end
	
	return out
end

function draw_bg(bg)
	for i=1,#bg do
		local cur = bg[i]
		
		-- cache properties
		s1,s2,s3,s4,s5,s6=
		cur[1],cur[2],
		cur[3],cur[4],
		cur[5],cur[6]
		
		-- circle filled
		if not s5 then
			circfill(s1,s2,s3,tree)
			
	 -- circle outlined
		elseif not s6 then
			circ(s1,s2,s3,tree)
			
		-- rectangle filled
		elseif s6==1then
			rectfill(s1,s2,s3,s4,trunk)
			
		-- rectangle outlined
		elseif s6==2then
			rect(s1,s2,s3,s4,trunk)
			
		end
	end
	
end
-->8
-- [player class]

player={
	init=function(this)
		this.grace,this.jbuffer=0,0
		this.djump=max_djump
		this.dash_time,this.dash_effect_time=0,0
		this.dash_target_x,this.dash_target_y=0,0
		this.dash_accel_x,this.dash_accel_y=0,0
		this.hitbox=rectangle(1,3,6,5)
		this.spr_off=0
		this.collides=true
		create_hair(this)
		
		this.layer=1
	end,
	update=function(this)
		if pause_player then
			return
		end

		-- horizontal input
		local h_input=btn(➡️) and 1 or btn(⬅️) and -1 or 0

		-- spike collision / bottom death
		if spikes_at(this.left(),this.top(),this.right(),this.bottom(),this.spd.x,this.spd.y) or this.y>lvl_ph then
			kill_player(this)
		end

		-- on ground checks
		local on_ground=this.is_solid(0,1)

		-- landing smoke
		if on_ground and not this.was_on_ground then
			this.init_smoke(0,4)
		end

		-- jump and dash input
		local jump,dash=btn(🅾️) and not this.p_jump,btn(❎) and not this.p_dash
		this.p_jump,this.p_dash=btn(🅾️),btn(❎)

		-- jump buffer
		if jump then
			this.jbuffer=4
		elseif this.jbuffer>0 then
			this.jbuffer-=1
		end

		-- grace frames and dash restoration
		if on_ground then
			this.grace=6
			if this.djump<max_djump then
				psfx"54"
				this.djump=max_djump
			end
		elseif this.grace>0 then
			this.grace-=1
		end

		-- dash effect timer (for dash-triggered events, e.g., berry blocks)
		this.dash_effect_time-=1

		-- dash startup period, accel toward dash target speed
		if this.dash_time>0 then
			this.init_smoke()
			this.dash_time-=1
			this.spd=vector(appr(this.spd.x,this.dash_target_x,this.dash_accel_x),appr(this.spd.y,this.dash_target_y,this.dash_accel_y))
		else
			-- x movement
			local maxrun=1
			local accel=this.is_ice(0,1) and 0.05 or on_ground and 0.6 or 0.4
			local deccel=0.15

			-- set x speed
			this.spd.x=abs(this.spd.x)<=1 and
			appr(this.spd.x,h_input*maxrun,accel) or
			appr(this.spd.x,sign(this.spd.x)*maxrun,deccel)

			-- facing direction
			if this.spd.x~=0 then
				this.flip.x=this.spd.x<0
			end

			-- y movement
			local maxfall=2

			-- wall slide
			if h_input~=0 and this.is_solid(h_input,0) and not this.is_ice(h_input,0) then
				maxfall=0.4
				-- wall slide smoke
				if rnd"10"<2 then
					this.init_smoke(h_input*6)
				end
			end

			-- apply gravity
			if not on_ground then
				this.spd.y=appr(this.spd.y,maxfall,abs(this.spd.y)>0.15 and 0.21 or 0.105)
			end

			-- jump
			if this.jbuffer>0 then
				if this.grace>0 then
					-- normal jump
					psfx"1"
					this.jbuffer=0
					this.grace=0
					this.spd.y=-2
					this.init_smoke(0,4)
				else
					-- wall jump
					local wall_dir=(this.is_solid(-3,0) and -1 or this.is_solid(3,0) and 1 or 0)
					if wall_dir~=0 then
						psfx"2"
						this.jbuffer=0
						this.spd=vector(wall_dir*(-1-maxrun),-2)
						if not this.is_ice(wall_dir*3,0) then
							-- wall jump smoke
							this.init_smoke(wall_dir*6)
						end
					end
				end
			end

			-- dash
			local d_full=5
			local d_half=3.5355339059 -- 5 * sqrt(2)

			if this.djump>0 and dash then
				this.init_smoke()
				this.djump-=1
				this.dash_time=4
				has_dashed=true
				this.dash_effect_time=10
				-- vertical input
				local v_input=btn(⬆️) and -1 or btn(⬇️) and 1 or 0
				-- calculate dash speeds
				this.spd=vector(h_input~=0 and
					h_input*(v_input~=0 and d_half or d_full) or
					(v_input~=0 and 0 or this.flip.x and -1 or 1)
				,v_input~=0 and v_input*(h_input~=0 and d_half or d_full) or 0)
				-- effects
				psfx"3"
				freeze=2
				-- dash target speeds and accels
				this.dash_target_x=2*sign(this.spd.x)
				this.dash_target_y=(this.spd.y>=0 and 2 or 1.5)*sign(this.spd.y)
				this.dash_accel_x=this.spd.y==0 and 1.5 or 1.06066017177 -- 1.5 * sqrt()
				this.dash_accel_y=this.spd.x==0 and 1.5 or 1.06066017177
			elseif this.djump<=0 and dash then
				-- failed dash smoke
				psfx"9"
				this.init_smoke()
			end
		end

		-- animation
		this.spr_off+=0.25
		this.spr = not on_ground and (this.is_solid(h_input,0) and 5 or 3) or	-- wall slide or mid air
		btn(⬇️) and 6 or -- crouch
		btn(⬆️) and 7 or -- look up
		this.spd.x~=0 and h_input~=0 and 1+this.spr_off%4 or 1 -- walk or stand

		-- exit level off the top (except summit)
		if this.y<-4 and levels[lvl_id+1] then
			next_level()
		end

		-- was on the ground
		this.was_on_ground=on_ground
	end,

	draw=function(this)
		-- clamp in screen
		local clamped=mid(this.x,-1,lvl_pw-7)
		if this.x~=clamped then
			this.x=clamped
			this.spd.x=0
		end
		-- draw player hair and sprite
		set_hair_color(this.djump)
		draw_hair(this)
		draw_obj_sprite(this)
		pal()
	end
}

function create_hair(obj)
	obj.hair={}
	for i=1,5 do
		add(obj.hair,vector(obj.x,obj.y))
	end
end

function set_hair_color(djump)
	pal(8,djump==1 and 8 or djump==2 and 9+frames\3%2*1 or 12)
end

function draw_hair(obj)
	local last=vector(obj.x+(obj.flip.x and 6 or 2),obj.y+(btn(⬇️) and 4 or 3))
	for i,h in ipairs(obj.hair) do
		h.x+=(last.x-h.x)/1.5
		h.y+=(last.y+0.5-h.y)/1.5
		circfill(h.x,h.y,mid(4-i,1,2),8)
		last=h
	end
end

function kill_player(obj)
	sfx_timer=12
	sfx"0"
	deaths+=1
	destroy_object(obj)
	--dead_particles={}
	for dir=0,0.875,0.125 do
		add(dead_particles,{
			x=obj.x+4,
			y=obj.y+4,
			t=2,
			dx=sin(dir)*3,
			dy=cos(dir)*3
		})
	end
	delay_restart=15
end

player_spawn={
	init=function(this)
		sfx"4"
		this.spr=3
		this.target=this.y
		this.y=min(this.y+48,lvl_ph)
		cam_x,cam_y=mid(this.x+4,64,lvl_pw-64),mid(this.y,64,lvl_ph-64)
		this.spd.y=-4
		this.state=0
		this.delay=0
		create_hair(this)
		this.djump=max_djump
		
		this.layer=1
	end,
	update=function(this)
		-- jumping up
		if this.state==0 and this.y<this.target+16 then
			this.state=1
			this.delay=3
			-- falling
		elseif this.state==1 then
			this.spd.y+=0.5
			if this.spd.y>0 then
				if this.delay>0 then
					-- stall at peak
					this.spd.y=0
					this.delay-=1
				elseif this.y>this.target then
					-- clamp at target y
					this.y=this.target
					this.spd=vector(0,0)
					this.state=2
					this.delay=5
					this.init_smoke(0,4)
					sfx"5"
				end
			end
			-- landing and spawning player object
		elseif this.state==2 then
			this.delay-=1
			this.spr=6
			if this.delay<0 then
				destroy_object(this)
				init_object(player,this.x,this.y)
			end
		end
	end,
	draw= player.draw
}
-->8
-- [objects]

spring={
	init=function(this)
		this.delta=0
		this.dir=this.spr==18 and 0 or this.is_solid(-1,0) and 1 or -1
		this.show=true
		this.layer=-1
	end,
	update=function(this)
		this.delta=this.delta*0.75
		local hit=this.player_here()
		
		if this.show and hit and this.delta<=1 then
			if this.dir==0 then
				hit.move(0,this.y-hit.y-4,1)
				hit.spd.x*=0.2
				hit.spd.y=-3
			else
				hit.move(this.x+this.dir*4-hit.x,0,1)
				hit.spd=vector(this.dir*3,-1.5)
			end
			hit.dash_time=0
			hit.dash_effect_time=0
			hit.djump=max_djump
			this.delta=8
			psfx"8"
			this.init_smoke()
			
			break_fall_floor(this.check(fall_floor,-this.dir,this.dir==0 and 1 or 0))
		end
	end,
	draw=function(this)
		if this.show then
			local delta=min(flr(this.delta),4)
			if this.dir==0 then
				sspr(16,8,8,8,this.x,this.y+delta)
			else
				spr(19,this.dir==-1 and this.x+delta or this.x,this.y,1-delta/8,1,this.dir==1)
			end
		end
end
}

fall_floor={
	init=function(this)
		this.solid_obj=true
		this.state=0
	end,
	update=function(this)
		-- idling
		if this.state==0 then
			for i=0,2 do
				if this.check(player,i-1,-(i%2)) then
					break_fall_floor(this)
				end
			end
		-- shaking
		elseif this.state==1 then
			this.delay-=1
			if this.delay<=0 then
				this.state=2
				this.delay=60--how long it hides for
				this.collideable=false
				set_springs(this,false)
			end
			-- invisible, waiting to reset
		elseif this.state==2 then
			this.delay-=1
			if this.delay<=0 and not this.player_here() then
				psfx"7"
				this.state=0
				this.collideable=true
				this.init_smoke()
				set_springs(this,true)
			end
		end
	end,
	draw=function(this)
		spr(this.state==1 and 26-this.delay/5 or this.state==0 and 23,this.x,this.y) --add an if statement if you use sprite 0 (other stuff also breaks if you do this i think)
	end,
}

function break_fall_floor(obj)
	if obj and obj.state==0 then
		psfx"15"
		obj.state=1
		obj.delay=15--how long until it falls
		obj.init_smoke()
	end
end

function set_springs(obj,state)
	obj.hitbox=rectangle(-2,-2,12,8)
	local springs=obj.check_all(spring,0,0)
	foreach(springs,function(s) s.show=state end)
	obj.hitbox=rectangle(0,0,8,8)
end

balloon={
	init=function(this)
		this.offset=rnd()
		this.start=this.y
		this.timer=0
		this.hitbox=rectangle(-1,-1,10,10)
	end,
	update=function(this)
		if this.spr==22 then
			this.offset+=0.01
			this.y=this.start+sin(this.offset)*2
			local hit=this.player_here()
			if hit and hit.djump<max_djump then
				psfx"6"
				this.init_smoke()
				hit.djump=max_djump
				this.spr=0
				this.timer=60
			end
		elseif this.timer>0 then
			this.timer-=1
		else
			psfx"7"
			this.init_smoke()
			this.spr=22
		end
	end,
	draw=function(this)
		if this.spr==22 then
			for i=7,13 do
				pset(this.x+4+sin(this.offset*2+i/10),this.y+i,6)
			end
			draw_obj_sprite(this)
		end
	end
}

smoke={
	init=function(this)
		this.spd=vector(0.3+rnd"0.2",-0.1)
		this.x+=-1+rnd"2"
		this.y+=-1+rnd"2"
		this.flip=vector(rnd()<0.5,rnd()<0.5)
		this.layer=3
	end,
	update=function(this)
		this.spr+=0.2
		if this.spr>=32 then
			destroy_object(this)
		end
	end
}

fruit={
	check_fruit=true,
	init=function(this)
		this.start=this.y
		this.off=0
	end,
	update=function(this)
		check_fruit(this)
		this.off+=0.025
		this.y=this.start+sin(this.off)*2.5
	end
}

fly_fruit={
	check_fruit=true,
	init=function(this)
		this.start=this.y
		this.step=0.5
		this.sfx_delay=8
	end,
	update=function(this)
		--fly away
		if has_dashed then
			if this.sfx_delay>0 then
				this.sfx_delay-=1
				if this.sfx_delay<=0 then
					sfx_timer=20
					sfx"14"
				end
			end
			this.spd.y=appr(this.spd.y,-3.5,0.25)
			if this.y<-16 then
				destroy_object(this)
			end
			-- wait
		else
			this.step+=0.05
			this.spd.y=sin(this.step)*0.5
		end
		-- collect
		check_fruit(this)
	end,
	draw=function(this)
		spr(26,this.x,this.y)
		for ox=-6,6,12 do
			spr((has_dashed or sin(this.step)>=0) and 45 or this.y>this.start and 47 or 46,this.x+ox,this.y-2,1,1,ox==-6)
		end
	end
}

function check_fruit(this)
	local hit=this.player_here()
	if hit then
		hit.djump=max_djump
		sfx_timer=20
		sfx"13"
		got_fruit[this.fruit_id]=true
		init_object(lifeup,this.x,this.y)
		destroy_object(this)
		if time_ticking then
			fruit_count+=1
		end
	end
end

lifeup={
	init=function(this)
		this.spd.y=-0.25
		this.duration=30
		this.flash=0
	end,
	update=function(this)
		this.duration-=1
		if this.duration<=0 then
			destroy_object(this)
		end
	end,
	draw=function(this)
		this.flash+=0.5
		?"1000",this.x-4,this.y-4,7+this.flash%2
	end
}

fake_wall={
	check_fruit=true,
	init=function(this)
		this.solid_obj=true
		this.hitbox=rectangle(0,0,16,16)
	end,
	update=function(this)
		this.hitbox=rectangle(-1,-1,18,18)
		local hit=this.player_here()
		if hit and hit.dash_effect_time>0 then
			hit.spd=vector(sign(hit.spd.x)*-1.5,-1.5)
			hit.dash_time=-1
			for ox=0,8,8 do
				for oy=0,8,8 do
					this.init_smoke(ox,oy)
				end
			end
			init_fruit(this,4,4)
		end
		this.hitbox=rectangle(0,0,16,16)
	end,
	draw=function(this)
		sspr(0,32,8,16,this.x,this.y)
		sspr(0,32,8,16,this.x+8,this.y,8,16,true,true)
	end
}

function init_fruit(this,ox,oy)
	sfx_timer=20
	sfx"16"
	init_object(fruit,this.x+ox,this.y+oy,26).fruit_id=this.fruit_id
	destroy_object(this)
end

key={
	update=function(this)
		this.spr=flr(9.5+sin(frames/30))
		if frames==18 then --if spr==10 and previous spr~=10
			this.flip.x=not this.flip.x
		end
		if this.player_here() then
			sfx"23"
			sfx_timer=10
			destroy_object(this)
			has_key=true
		end
	end
}

chest={
	check_fruit=true,
	init=function(this)
		this.x-=4
		this.start=this.x
		this.timer=20
	end,
	update=function(this)
		if has_key then
			this.timer-=1
			this.x=this.start-1+rnd"3"
			if this.timer<=0 then
				init_fruit(this,0,-4)
			end
		end
	end
}

platform={
	init=function(this)
		this.x-=4
		this.hitbox.w=16
		this.dir=this.spr==11 and -1 or 1
		this.semisolid_obj=true
		
		this.layer=2
	end,
	update=function(this)
		this.spd.x=this.dir*0.65
		--screenwrap
		if this.x<-16 then
			this.x=lvl_pw
		elseif this.x>lvl_pw then
			this.x=-16
		end
	end,
	draw=function(this)
		spr(11,this.x,this.y-1,2,1)
	end
}

message={
	init=function(this)
		this.text="it's you."
		this.hitbox.x+=4
		this.layer=4
	end,
	draw=function(this)
		if this.player_here() then
			for i,s in ipairs(split(this.text,"#")) do
				camera()
				rectfill(7,7*i,120,7*i+6,7)
				?s,64-#s*2,7*i+1,0
				camera(draw_x,draw_y)
			end
		end
	end
}

big_chest={
	init=function(this)
		this.state=max_djump>1 and 2 or 0
		this.hitbox.w=16
	end,
	update=function(this)
		if this.state==0 then
			local hit=this.check(player,0,8)
			if hit and hit.is_solid(0,1) then
				music(-1,500,7)
				sfx"37"
				pause_player=true
				hit.spd=vector(0,0)
				this.state=1
				this.init_smoke()
				this.init_smoke(8)
				this.timer=60
				this.particles={}
			end
		elseif this.state==1 then
			this.timer-=1
			flash_bg=true
			if this.timer<=45 and #this.particles<50 then
				add(this.particles,{
					x=1+rnd"14",
					y=0,
					h=32+rnd"32",
				spd=8+rnd"8"})
			end
			if this.timer<0 then
				this.state=2
				this.particles={}
				flash_bg,bg_col,cloud_col,tree,trunk,cake=false,11,15,14,2,3
				init_object(orb,this.x+4,this.y+4,102)
				pause_player=false
			end
		end
	end,
	draw=function(this)
		if this.state==0 then
			draw_obj_sprite(this)
			spr(96,this.x+8,this.y,1,1,true)
		elseif this.state==1 then
			foreach(this.particles,function(p)
				p.y+=p.spd
				line(this.x+p.x,this.y+8-p.y,this.x+p.x,min(this.y+8-p.y+p.h,this.y+8),7)
			end)
		end
		spr(112,this.x,this.y+8)
		spr(112,this.x+8,this.y+8,1,1,true)
	end
}

orb={
	init=function(this)
		this.spd.y=-4
	end,
	update=function(this)
		this.spd.y=appr(this.spd.y,0,0.5)
		local hit=this.player_here()
		if this.spd.y==0 and hit then
			music_timer=45
			sfx"51"
			freeze=10
			destroy_object(this)
			max_djump=2
			hit.djump=2
		end
	end,
	draw=function(this)
		draw_obj_sprite(this)
		for i=0,0.875,0.125 do
			circfill(this.x+4+cos(frames/30+i)*8,this.y+4+sin(frames/30+i)*8,1,7)
		end
	end
}

flag={
	init=function(this)
		this.x+=5
	end,
	update=function(this)
		if not this.show and this.player_here() then
			sfx"55"
			sfx_timer,this.show,time_ticking=30,true,false
		end
	end,
	draw=function(this)
		spr(118+frames/5%3,this.x,this.y)
		if this.show then
			camera()
			rectfill(32,2,96,31,0)
			spr(26,55,6)
			?"x"..two_digit_str(fruit_count),64,9,7
			draw_time(43,16)
			?"deaths:"..two_digit_str(deaths),48,24,7
			camera(draw_x,draw_y)
		end
	end
}

-- [object class]

function init_object(type,x,y,tile)
	--generate and check berry id
	local id=x..","..y..","..lvl_id
	if type.check_fruit and got_fruit[id] then
		return
	end

	local obj={
		type=type,
		collideable=true,
		--collides=false,
		spr=tile,
		flip=vector(),--false,false
		x=x,
		y=y,
		hitbox=rectangle(0,0,8,8),
		spd=vector(0,0),
		rem=vector(0,0),
		layer=0,
		
		fruit_id=id,
	}

	function obj.left() return obj.x+obj.hitbox.x end
	function obj.right() return obj.left()+obj.hitbox.w-1 end
	function obj.top() return obj.y+obj.hitbox.y end
	function obj.bottom() return obj.top()+obj.hitbox.h-1 end

	function obj.is_solid(ox,oy)
		for o in all(objects) do
			if o!=obj and (o.solid_obj or o.semisolid_obj and not obj.objcollide(o,ox,0) and oy>0) and obj.objcollide(o,ox,oy) then
				return true
			end
		end
		return oy>0 and not obj.is_flag(ox,0,3) and obj.is_flag(ox,oy,3) or -- jumpthrough or
		obj.is_flag(ox,oy,0) -- solid terrain
	end

	function obj.is_ice(ox,oy)
		return obj.is_flag(ox,oy,4)
	end

	function obj.is_flag(ox,oy,flag)
		for i=max(0,(obj.left()+ox)\8),min(lvl_w-1,(obj.right()+ox)/8) do
			for j=max(0,(obj.top()+oy)\8),min(lvl_h-1,(obj.bottom()+oy)/8) do
				if fget(tile_at(i,j),flag) then
					return true
				end
			end
		end
	end

	function obj.objcollide(other,ox,oy)
		return other.collideable and
		other.right()>=obj.left()+ox and
		other.bottom()>=obj.top()+oy and
		other.left()<=obj.right()+ox and
		other.top()<=obj.bottom()+oy
	end

	--returns first object of type colliding with obj
	function obj.check(type,ox,oy)
		for other in all(objects) do
			if other and other.type==type and other~=obj and obj.objcollide(other,ox,oy) then
				return other
			end
		end
	end
	
	--returns all objects of type colliding with obj
	function obj.check_all(type,ox,oy)
		local tbl={}
		for other in all(objects) do
			if other and other.type==type and other~=obj and obj.objcollide(other,ox,oy) then
				add(tbl,other)
			end
		end
		
		if #tbl>0 then return tbl end
	end

	function obj.player_here()
		return obj.check(player,0,0)
	end

	function obj.move(ox,oy,start)
		for axis in all{"x","y"} do
			obj.rem[axis]+=axis=="x" and ox or oy
			local amt=round(obj.rem[axis])
			obj.rem[axis]-=amt
			local upmoving=axis=="y" and amt<0
			local riding=not obj.player_here() and obj.check(player,0,upmoving and amt or -1)
			local movamt
			if obj.collides then
				local step=sign(amt)
				local d=axis=="x" and step or 0
				local p=obj[axis]
				for i=start,abs(amt) do
					if not obj.is_solid(d,step-d) then
						obj[axis]+=step
					else
						obj.spd[axis],obj.rem[axis]=0,0
						break
					end
				end
				movamt=obj[axis]-p --save how many px moved to use later for solids
			else
				movamt=amt
				if (obj.solid_obj or obj.semisolid_obj) and upmoving and riding then
					movamt+=obj.top()-riding.bottom()-1
					local hamt=round(riding.spd.y+riding.rem.y)
					hamt+=sign(hamt)
					if movamt<hamt then
						riding.spd.y=max(riding.spd.y,0)
					else
						movamt=0
					end
				end
				obj[axis]+=amt
			end
			if (obj.solid_obj or obj.semisolid_obj) and obj.collideable then
				obj.collideable=false
				local hit=obj.player_here()
				if hit and obj.solid_obj then
					hit.move(axis=="x" and (amt>0 and obj.right()+1-hit.left() or amt<0 and obj.left()-hit.right()-1) or 0,
									axis=="y" and (amt>0 and obj.bottom()+1-hit.top() or amt<0 and obj.top()-hit.bottom()-1) or 0,
									1)
					if obj.player_here() then
						kill_player(hit)
					end
				elseif riding then
					riding.move(axis=="x" and movamt or 0, axis=="y" and movamt or 0,1)
				end
				obj.collideable=true
			end
		end
	end

	function obj.init_smoke(ox,oy)
		init_object(smoke,obj.x+(ox or 0),obj.y+(oy or 0),29)
	end

	add(objects,obj);

	(obj.type.init or stat)(obj)

	return obj
end

function destroy_object(obj)
	del(objects,obj)
end

function move_camera(obj)
	cam_spdx=cam_gain*(4+obj.x-cam_x)
	cam_spdy=cam_gain*(4+obj.y-cam_y)

	cam_x+=cam_spdx
	cam_y+=cam_spdy

	--clamp camera to level boundaries
	local clamped=mid(cam_x,64,lvl_pw-64)
	if cam_x~=clamped then
		cam_spdx=0
		cam_x=clamped
	end
	clamped=mid(cam_y,64,lvl_ph-64)
	if cam_y~=clamped then
		cam_spdy=0
		cam_y=clamped
	end
end

function draw_object(obj)
	(obj.type.draw or draw_obj_sprite)(obj)
end

function draw_obj_sprite(obj)
	spr(obj.spr,obj.x,obj.y,1,1,obj.flip.x,obj.flip.y)
end
-->8
-- [level loading]

function next_level()
	local next_lvl=lvl_id+1

	--check for music trigger
	if music_switches[next_lvl] then
		music(music_switches[next_lvl],500,7)
	end

	load_level(next_lvl)
end

function load_level(id)
	has_dashed,has_key= false

	--remove existing objects
	foreach(objects,destroy_object)

	--reset camera speed
	cam_spdx,cam_spdy=0,0

	local diff_level=lvl_id~=id

	--set level index
	lvl_id=id

	--set level globals
	local tbl=split(levels[lvl_id])
	for i=1,4 do
		_ENV[split"lvl_x,lvl_y,lvl_w,lvl_h"[i]]=tbl[i]*16
	end
	lvl_title=tbl[5]
	lvl_pw,lvl_ph=lvl_w*8,lvl_h*8

	--level title setup
	ui_timer=5

	--reload map
	if diff_level then
		reload()
		--check for mapdata strings
		if mapdata[lvl_id] then
			replace_mapdata(lvl_x,lvl_y,lvl_w,lvl_h,mapdata[lvl_id])
		end
	end

	-- entities
	for tx=0,lvl_w-1 do
		for ty=0,lvl_h-1 do
			local tile=tile_at(tx,ty)
			if tiles[tile] then
				init_object(tiles[tile],tx*8,ty*8,tile)
			end
		end
	end
end

--replace mapdata with hex
function replace_mapdata(x,y,w,h,data)
	for i=1,#data,2 do
		mset(x+i\2%w,y+i\2\w,"0x"..sub(data,i,i+1))
	end
end
-->8
-- [metadata]
-- spring edition
--@begin
--level table
--"x,y,w,h,title"

--@begin

levels={
  "0,0,1,1,neophyte",
  "1,0,1,1,apprentice",
  "2,0,1,1,amateur",
  "3,0,2,1,journeyman",
  "5,0,1,1,adept",
  "6,0,1,1,ace",
  "7,0,1,1,expert",
  "0,1,1,2,mentor",
  "1,1,1,1,guru",
  "2,1,1,1,master",
  "3,1,1,1,grandmaster",
  "4,1,1,1,preeminent",
  "5,1,1,2,supreme",
  "6,1,1,1,legendary",
  "6,2,2,1,exhalted",
  "7,1,1,1,ascendant",
  "3,2,1,1,ipissimus",
  "1,2,2,2,godly",
  "3,3,2,1,death"
}

--mapdata string table
--assigned levels will load from here instead of the map
mapdata={
  nil,
  "41483300000000003148486141482600482610675868386768244861414826004826002a3838393a2931484848483367482600002a282810283924484826292a4833000000002a292a3824484826003a262b000000000000002a244848333a3826130000000000000000314826103829262b00000000000000000031262a29003300000000000000000000003700000000000000000000000000000000002d00000000000000000000000000000000000000000b0000000b0000000b0000000b000100000000000000000000000000004344000000000000000000003d3e3f21535344000000000000003d3f2122224853535400000000000000212248484851",
  "48484833000000000000313232323248483233000000000000001b1b1b400024262a3900000000000000003a3900003133132a39003a383900003a292a38391b003a28381029002a393a291600002a392829002a3839003a3810390000003a38000000002a28282839002a675868292a00000000002a382829003a292a3839004344110000002a3867682900003a2912535344110000002a292a28393a293b21535353440000000000002a3829001124535353540000000000000000003b214863535364000000000000000000112448236264753d000000000000003b21484848222222233e0100000000003b2448614848484848222300000000003b244861",
  "2571514848484848484832323232323232323233675858586829003b247171254148484832323232323300000000000000003a290000003a2900001124486125484832332a39002a390000000000083a2828283900003a29000013214861252548330000002a393a2900000000003a3829002a2858682900000000244851252533000000003a2838391600000000102900003a381029000000000024486171250000003a1028292a29111111113a2900003a3828380000160000003148486125003a38283900001111212222232800003a29003a290000000000003b244851252828393a29161121224848483338676838676829000000000000003b24486125003a282900002148484832332a28290028290000000000000000003b2448612510292a3900003132323300000038393a29000000000000000000003b244851252a6768290000000000000000002a282900114244110000000000003b24485125002a29000000000000000000000000003b425353442b00000000001124486125000100000000000000002c0000000000005253535400000000003b21484851254344110000003d14003e3c0000000000455253535344000000003b244861612553534411003f2122222223111142434465655353535400000000112448512525535353440021484848484823425353534475525353542b00003b214848612525",
  "00000000000000314848712551484848390000000000000031324871255148482a390000001111111111244871255148002a3900000e0e0e0e0f24486125614839002a392d0000000000244861254148282810383900000000003148612551482900002a280016000000002448712548390000002a3900000000002448612548286758586810390000001331486125513a283900003a28390000000024487125292a2829003a38290000000024486125003a386768282839000e0e0f244861253e3a28382900002a10390000244861252338292a39000000002a390024486125482222232a39013f00002a102448612551484848222222230000000024486125",
  "4148262a390000003a10290000000000714833002a676838290000001a00004248263a10283829000000000000004253482629000000000000111111114253534833130000000000112122222362635326390000111111112148484848222362263800000e0e0e0f3132484848484822332a39000000000000003132485141482a391000000000160000000031487125002a383900000000000000003b24482539002a2867683900000000003b2448712a393a386768103900000000133148483810282839002a3839000000003b244800002a386758681029000000013b2448000000002a28382839000e0e0f214851000000000000002a3839000000244861",
  "486125614833626445002a38282900005125614826424343540000282867586861254148265253636400002a38003a2925254148266264752a390000100038002525414826000000002a393a293a2900252541483300000000162a283a29003a25614826111111110000003829003a29254148260d0e0e0e00000028003a3839254148330000000000003a290028292a6148260000000000000038003a2900004148260000000000000010002838103941483300000000000000383a2900002a4826000000000000003a282900000000482611111211000000282a390001424348260d0e0e0e000000283a290042446248260000000000003a38290042535344",
  "4148336253536464636400000000000048264244626475390000000000000000482662643900002a3839000000003d3f48262b2a38281028381038103921222248262b000000002a392a34222248484848262b00000000002a3828313232486148261100000000000000002a2838314851482300000000000000000000002a2451482600000000000000000008003b2451483300000000000000000000003b2448261b000000000000003a0000003b244826000000000000003a383900003b3148263e003d12003a3a292a283900001b5148233f21222310293a392a2839000025514822484848363a292a392a383900257148323232333a28393a293a290000714833452a6768292a2838102900001148334253442a29003a28290000003b2133425353534468102838000000003b24435353535354293a2829160000003b24625353535364002a3800111111111124434462636438393a29000e0e0e0f2148535344002a292a1000000000003b24485353540000003a2900000000003b2448636364393a10290000000000003b2448434475382900000000000000003b2448535344290000000000000000003b2448535364120000000000000000003b2448536442441100000000000001143b244864425353440000000000002122224861435353536400000000003f244848612553535354003a38290000214851612525",
  "535353640000002a383900003a3132485353640000000000002a67683829002463642a390000000000002a292a38392444003a38390000001600000011002a24543a292a383900111111111127000024642900002a10000e0e0e0f21260000242a390000002a390000000024264000243a29000000002a3900001331263d3f24281067586810383839000000313522483a29002a38292a392a390000000024482900003a29003a29002a3900000031480011112a39002a3900002a3900000024014244382900002a10393a29000011314353541111110000002a2900001142435353644243441100000000001142535353544253535344000000000042535353",
  "25252525414848484848330000000000252525414832323232331b000000000025254148331b1b1b1b1b00000000000025614826390000000000000000000075254148332a390011110000000000424341483300002a3942440000003b4253634833750000002a52541100003b526442334244000000115253442b003b654253435354111111726353542b00001b62535353540d0e0e1b7562642b0000001b626353543a3839001b1b1b00000000000045626429002a103900000000000000006542441200002a3810390000111100004462534400003a29002a38392123013d53446264393a2900003a292a31482222535344002a383900002a39002a244848",
  "2541484848483233525353545253540041483232323329005253536452536400483339003a2900016253544562540000262a3828291121222352645244650000333a2829112148482665425364540000002a383934323248482362644264130000002a3900003a3148266244650000001111002a676829003132366254111111222300002a39003a292a3945650d0e0e48330000002a1029003a2862541300003300000000002a381029002a55390000000000000000002a28390000652a39000000000000000000002a3900003a290000000000000000001100106768283900000000000000001145002a39002a383900000000000000425400002a39002a38",
  "000000002a3839000000000000000000000000003a102900000000000000003a68393a38102900000000000000003a38382838290000000000000000003a38292938290000000000000000003a2829003a2900000000000000003a002a38390c2900000000000000003a38393a28390000000000000000003a292a38292a3810000000000000003a2839002a3900002a0000000000003a292a2900002a39000000000000003a38002c6000003a2900007500000000002a393c00003a290000007445000000003a3821222223000042434353743d013e212248484848237263536354212222224848615141484823456244652448484861612525255148265243",
  "254148262b003a2900003a2900000000257148332b3a2900003a2945000000004148262b002a39003a290055000000006148332b003a290010003b524400000048262b003a29003a29003b525400000048262b002a393a2900003b526445000048330d0e3a38290000003b654555400026003a38290000000000004254653d3f263a2900000000000000135253442122332900000000000000000062636424482900000000000000000011212222483200000000000000000011214848482642000000000000000000343248414833520000000000000000000000314826425300000000000000000000000031336253390000000000000000000000004244622a390000000000000000000013525343002a3900000000000000000000626353586810000000000000000000004244622a292a390000000000001111115253433900002a3900000000000e0e0f5263632a6758683800000000000000006542433a292a292a390000000000000042535329000000002a3900000000000062535300000000000010000000000000755253675858585868283900000000004562632a283839002a292a39000000006545420000002a390000002a39000000425452000000002a1039003a290000126264620000010000002a392a39003f20212222434344000000002a392a39212248484853535344000000002a39214848615151",
  "25252541484848323232332b3a293a2925254148323233002a28393a293a291125414833002a3900002a382900383b21414826130000383900002a393a293b2448483339003a292a3900002a38393b2432261b2a382800002a3900003a293b2444372b0000280000002a393a29003b245344110000280000003a3829000011245353442b3a3800003a290000003b21486353542b282a393a29000000003b24484462642b28002a1000000000003b314853441b3a28003a290000000000001b2463543a29282829000000000000003b312365293a29100011000000000042434348363a293a2900451100000142535353263a293a290000524400004253535353",
  "5354000000313248484871717171717125252525252525417171484833525353536400000000003132324848484848486171717171714148484832330052536364000000000000000000313232323232484848484848483232333839006264420000000000000000003a292a67586829313232323232336829002a676839425300000000000000003a383900003a290000000000003a382900000000002a5253110000000000000028292a393a106758585858681029000000000000000062532300000000000000100000382900000000003a29001100000000000000000052260000000000003a29003a29000000003a3829003b452b00000000000000006226000000000000283a10286758682838290000003b55110000000000000000002611111111110010293a29003a29000000000000115244111111111111000000260d0e0e0e0e002838282838290000000000003b4562540d0e0e0e0e0e0000002600000000003a2829000000000000000000003b5244652b00000000000000002600003a1038283800000000000000000000003b526444110000000000000000263a1029003a3829001111000000000000000011657253442b00000000010042262912003a3829003b2123110000000000001342434462542b000000004243532600453a290000003b2448230000000000000052535344652b00004243535353",
  "000000000000313232324848487125410000000000003a292a3931323248714800000000003a3839002a676829314832002d003a1029002a393a3829003a3742003a3829000000002a292a393a294253382900000000000000111138291362531111000000000000134244290000005222231111110000003b5254111111006248482222231111113b62540d0e0e3a424148484832353536003b65393a102962483232332a675858585868382900004233000000002a39000000002a390000520000000000002a28103839002a390052001111000000000011002a28382912520121231300000011271300002a3942532248260000000021260000003a295253",
  "252525483232323232332a390000003a252548332b0000000000002a38393a292548332b0000001111000000002a103948262b0000003b42441100000000002a48332b000000115264752b1600001111261111111111456542442b0000114243260d0e0e0e0f55726364111111725353262b001600116521222223724344625326111111112122484848337562647552260d0e0e0f31484848337273741b1b6226000000001b3132331b1b1b1b00001b2638390000001b1b1b0000000000000026002a2838103839000000000000000026003a291100002a6758683900000100262b2a392711003a292a292a38394243262b002a2423002a390000002a425353",
  "514826002a392448483232323232323232324848484871614148487171252525414833000038313233003a38290000000000313232324848483232484871252548330000002a106758682829000000000000002a28393132333a2931324871252600000000003a29003a29000000000000163a38292a283810290040002448512600000000002a39001000000000000000002a390000003a29000000002448612600000000003a293a291111111111111111002a393a38290000003b2148617126000000002c2a28293f2136424343444244113a382900000000003b31484848263e0000003c3d2a39212642535353645253442829000000000000003b31323248233d3f2122222222483362636364425353641100000000000016003b727343254822224848484832332a39003a29625364424411110000000000004243446225254848484848332a676828673867686542535421231111111111115253644225483232323233000038002a392a393a296253542448230d0e0e0e0f5264725348331b1b1b1b1b00002a393a381038293b456254313233000000003b65424462261b00000000000000002a29001100003b52446500000000000000003b525343262b0000000000000000000011452b003b525411111111111111111111525353262b0000000011000000003b42542b003b52640d0e0e0e0e0e0e0e0e0f625353262b0000003b27110000003b52542b163b550000000000000000000000006263262b0000003b24232b00001162542b003b651300000000000000000011112122262b0000003b24262b163b42446200000000000000000000111111112122484826110016003b24262b003b52534439000000000000001111212222224848614148230000003b242611003b5253542a390000000011112122484848486141252548260000003b2448231111525364002a3900003b343532323232486171252525482611111111244848222362541b00002a3900001b1b1b1b1b1b31484871252548260d0e0e0f31324848482365383900002a38390000000000001b313248712548262b0000000000313232331b002a390000002a103900000000001b1b2448514848111111111100003a29000000002867585868292a38390000000000244861260d0e0e0e0e0e003a2900000000002a392a38283900002a3839000000314871262b00003a67586829000000000000002a39002a38286768292a390000002448262b003a29003a290000000000000000112a39002a392a3839002a39000024482613002a393a29110000000000000011452b2a39002a39002a39002a39012448262b00002a3839451100000000000042542b002a39002a676838394243443148262b0000002a2852442b000000000052542b00002a39002a392a425353534424",
  "00002a106758585858586829000000000000000000000000000000000000000000003a292a29002a393a29000000000000000000000000000000000000000000003a3867585868283829000000000000000000000000000000000000000000003a382900003a38292800000000000000000000000000000000000000000000002829003a1029003a290000000000000000000000000000000000000000000000293a38292a6768290000000000000000000000000000000000000000000000003a383900002a290000000000000000000000000000000000000000000000000028292a39000000000000000000000000000000000000760000000000000000002900002a390000000000000000000000000000000042434400004647000000000000003a290000000000000000000000002c000042535363743e56570000000000003a29000000000042434343440000003c3d42636364212222222300000000003a290000000000425353535363743e3f212222222222484848484823000000102900003d013f726363636364212222224848484848486151615151482300000000003f2122222222222222224848484861416141616125252525514826000000003f21484848484848484848614161612525252525252525252525514823000000214861516141614161416125252525252525252525252525252551482600"
}

--@end

--list of music switch triggers
--assigned levels will start the tracks set here
music_switches={
	[12]=30,
	[19]=30
}

--@end

--tiles stack
--assigned objects will spawn from tiles set here
tiles={}
foreach(split([[
1,player_spawn
8,key
11,platform
12,platform
18,spring
19,spring
20,chest
22,balloon
23,fall_floor
26,fruit
45,fly_fruit
64,fake_wall
86,message
96,big_chest
118,flag
]],"\n"),function(t)
 local tile,obj=unpack(split(t))
 tiles[tile]=_ENV[obj]
end)

--[[

short on tokens?
everything below this comment
is just for grabbing data
rather than loading it
and can be safely removed!

--]]

--copy mapdata string to clipboard
function get_mapdata(x,y,w,h)
	local reserve=""
	for i=0,w*h-1 do
		reserve..=num2hex(mget(x+i%w,y+i\w))
	end
	printh(reserve,"@clip")
end

--convert mapdata to memory data
function num2hex(v)
	return sub(tostr(v,true),5,6)
end
__gfx__
000000000000000000000000088888800000000000000000000000000000000000aaaaa0000aaa000000a0000007707770077700494949494949494949494949
000000000888888008888880888888880888888008888800000000000888888000a000a0000a0a000000a0000777777677777770222222222222222222222222
000000008888888888888888888ffff888888888888888800888888088f1ff1800a909a0000a0a000000a0007766666667767777000420000000000000024000
00000000888ffff8888ffff888f1ff18888ffff88ffff8808888888888fffff8009aaa900009a9000000a0007677766676666677004200000000000000002400
0000000088f1ff1888f1ff1808fffff088f1ff1881ff1f80888ffff888fffff80000a0000000a0000000a0000000000000000000042000000000000000000240
0000000008fffff008fffff00033330008fffff00fffff8088fffff8083333800099a0000009a0000000a0000000000000000000420000000000000000000024
00000000003333000033330007000070073333000033337008f1ff10003333000009a0000000a0000000a0000000000000000000200000000000000000000002
000000000070070000700070000000000000070000007000077333700070070000aaa0000009a0000000a0000000000000000000000000000000000000000000
33333333000000000000000000000000000000000000000000888800499999944999999449990994060070706665666500000000000000000000000070000000
333333330000000000000000000d0000000000000000000008888880911111199111411991140919006766006765676500000000007700000770070007000007
330000330000000000000000000630300aaaaaa0000000000878888091111119911191194940041901dddd106770677000000000007770700777000000000000
33000033007000700d6666d000060303a998888a00000000088888809111111994940419000000440d6dddd00700070000000000077777700770000000000000
33000033007000700030030000060303a988888a00000000088888809111111991140949940000000dddd6d00700070000000000077777700000700000000000
33000033067706770003300000063030aaaaaaaa00000000088888809111111991119119914004990dd6ddd00000000000000000077777700000077000000000
333333335676567600300300000d0000a980088a000000000088880091111119911411199140411901dddd100000000000000000070777000007077007000070
33333333566656660003300000000000a988888a0000000000000000499999944999999444004994001dd1000000000000000000000000007000000000000000
54994445549944999949994994499445499444422222222224444449599994953333333333333333333333335500000004444440000000000000000000000000
44499494449994499499449944994494994444242222222242244499499499993333333333333330033333336670000044444444000777770000000000000000
99444499944444444444444444444499444444222222222224444494944444993333333333333300003333336777700044444444007766700000000000000000
94422449994444444444444444444449944444422222222242444449994424943333333333333000000333336660000044449944076777000000000000000000
94422444994444424224224424444444994444242222222242444499994224993333333333330000000033335500000044449944077660000777770000000000
44444449494444242424424242244449444442422222222224244444994244493333333333300000000003336670000049449994077770000777767007700000
4994449944444242424224222224449999444424222222224244449949442444333333333300000000000033677770004999aa94070000000700007707777770
5499449594444422242424242222449449944422222222222244444949424499333333333000000000000003666000000999aa90000000000000000000077777
99422499994442242424242222244444549949449949949994999495944224493333333330000000000000030000066609999990000000000000000000000000
94444444494442422242424222244494499449949499444944449499994424943033333333000000000000330007777609a99990000000000990990000000000
94224494444442222442244422444499944444444444444444444449994244993333003333300000000003330000076609999990000000000999990000000090
4442449999444444444444444444444999444224224444222224449444424499333300333333000000003333000000550999a99000000000009a9000000000a0
944424499944444444444444444444444444242222224222222244499942249933333333333330000003333300000666009999000000a0000999990000000a90
99442444944444444444444444444499944444442444444444444449944444493303333333333300003333330007777600044000000a00000993990009000a00
49444449444999444499499444994994994994499494499444994494999949943333333333333330033333330000076600044000090a00900002000000a0a900
49422499549944499994499949944945549949944949949949949995599999453333333333333333333333330000005500999900090990900002000000909900
599995592222422216676d66d66d6766d666d6611667d66100000000000000002244422200000000000000000000000000000000000000000000000000000000
99944999222242426d66d67d6676d66dd76d66d66d6666d600000000000000002422422200000000000000000000000000000000000000000000000000000000
9444444422242424667ddd5dd5d56d5d55dd6766667d676600000000000000004224242400000000000000000000000000000000000000000000000000000000
9944422442222242d66d55d65d56d5d5dd5ddd67d66ddd6700006666666600002244224200000000000000000000000000009000000000000000000000000000
94442242242244226ddd566d56d5d56d65d55dd66ddd5dd60006ddd5dddd60002424242200000000000000000000000000090900000000000000000000000000
594244242422224266d5d5666d5656d65d565d6d66d55d6d006ddddd55ddd6004422444200000000000000000000000000400090000000000000000000000000
5942242422242242675d5d566d6d65656566d576675dd57600dddddddddddd002244222200000000000000000000000004000009000000000000000000000000
9444422442222222dd5d656d56565665d66d6dd6dd5d6dd600d66666d6d66d002224422200000000000000000000000040000009000000000000000000000000
94424442224222226dd5d6556d6d6dd656655d6d6dd55d6d00dddddddddddd000000000000000000000000000000000900000009000900000000000000000000
5944242224242442665d6d666dd6d66d6dd6d566665dd56600d66d6666d66d000000000000000000000000000000004000000000909040000000000000000000
594422442242422276d55656d66d66d6565d5d7676d55d7600ddddddddddd5000000000000000000000000000000090000000000040004000000000000000000
94424424442242226d6dd5656666666d6d65656d6d6d656d00ddd666d66d5d000000000000000000000000000000090000000000000000000000000000000000
9942242222422242d65656d6d6d66d66565dd6d6d656d6d60055ddddddd5dd003333333309999900999999009900900099999900099999009999990099999900
994444442222222267d5d5656666d66d65655d6767d55d6700dd5ddddddd5d003333333399999990999999909909000099999990999999909999999099999990
9494999422224422665d6dd6d6d6666d66d6d566665dd56600dd33ddd3333d003333333399000990990000009900000099000000990000000099000099000000
5999959922242224d6d556656d66d6d6556d5dd6d6d55dd603333333333333303333333344000000444400004400000044440000444444400044000044440000
00000000222222246dd6d66d56656565d656d5dddd5d6dd600777700300000000000000344000440440000004400004044000000000000400044000044000000
00aaaaaa24224222675d66565656d6d665d5d576675dd57607000070330000000000003344444440444444004444444044444400444444400044000044444400
0a99999924222242d6d565d56d6565d6665d5d6666d55d6d70770007333000000000033304444400444444404444444044444440044444000044000044444440
a99aaaaa224422426dd55d56d65d5d65d665ddd66ddd5dd670779907333300000000333300000000000000000000000000000000000000000000000000000000
a9aaaaaa2422222476ddd5dd5d5d65d56d55d66dd66ddd6770099907333333333333333300000000000009000000000000000000000000000000900000000000
a9999999424242226676dd55d5d65d5dd5ddd766667d676670099907333333333333333300000000000090000000000000000000000000000000000000000000
a9999999242422226d66d67dd66d6766d76d66d66d6666d607000070333333333333333300000000009900000000000000000000002220222020002000000000
a999999922242222166d666d6676d66d66d676611667d66100777700333333333333333300000000090000000000000000000000002000202020002000000000
aaaaaaaa4222422216676d66d66d676666d676611667d66100499900004900000040099900000000900000000000000000000000002200222020002000000000
a49494a1224422226d66d67d6676d66dd76d66d66d6666d600499999004990000049999900000004000000000000000000000000002000202020002000000000
a494a4a122222222667ddd5dd5d56d5dd5ddd766667d676604200999042999990429990000000090000000000000000000000000002000202022202220900000
a49444aa24222422d66d55d65d56d5d56d55d66dd66ddd6704000000040099900400000000000400000000000000000000000000000000000000000000090000
a49999aa2224224476ddd5dd5d5d65d5dd5ddd67d66ddd6704000000040000000400000000000400000000000000000000000000000000000000000000040000
a4944499222424226676dd55d5d65d5d55dd6766667d676642000000420000004200000000000400000000000000000000000000000000000000000000004000
a494a444244242426d66d67dd66d6766d76d66d66d6666d640000000400000004000000000000000000000000000000000000000000000000000000000000000
a494999922222422166d666d6676d66dd666d6611667d66140000000400000004000000000040000000000000000000000000000000000000000000000000040
__label__
vvvvvvvvvvvvvvvvvvvvvvv6vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv6vvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuu6uuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuvvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuvvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuvvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuvvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuvvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuvvvvvvvvvvvvvvvuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuvvvvvvvvvv6
fffffvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuvvvvvvvvvvvvvuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuvvvvvvvvv
fffffvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuvvvvvvvvvvvvuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuvvvvvvvvv
fffffvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuu7uuuuuvvvvvvvvvvvuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuvvvvvvvv
fffffvvvvvvvvvvvvvvvvvuuuvvvvvvvvvvvvvvvvuuuuuuuuuuuuuvvvv77vvvvuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuvvvvvvvv
fffffvvvvvvvvvvvvvvvuuuuuuvvvvvvvvvvvvvvvuuuuuuuuuuuuuvvvv77vvvvuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuvvvvvvvv
fffffvvvvvvvvvvvvvvuuuuuuuuvvvvvvvvvvvvvvuuuuuuuuuuuuuvvvvvvvvvuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvv7vvvvvuuuuuuuuuuuuuuufffffffff
fffffvvvvvvvvvvvvvvuuuuuuuuvvvvvvvvvvvvvuuuuuuuuuuuuuuuvvvvvvvuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuufffffffff
vvvvvvvvvvvvvvvvvvvuuuuuuuuvvvvvvvvvvvvuuuuuuuuuuuuuuuuvvvvvvuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuffffffff
ffffffffffffffffffuuuuuuuuuuffffffvvvvvuuuuuuuuuuuuuuuuuvvvvvuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuffffff
fffffffffffffffffuuuuuuuuuuuufffffvvvvvuuuuuuuuuuuuuuuuuvvvvvuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuffffff
fffffffffffffffffuuuuuuuuuuuuuffffvvvvvuuuuuuuuuuuuuuuuuvvvvvvuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuufffff
fffffffffffffffffuuuuuuuuuuuuuffffvvvvuuuuuuuuuuuuuuuuuuuvvvvuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuufffff
fffffffffffffffffuuuuuuuuuuuuuffffvvvuuuuuuuuuuuuuuuuuuuuuvvuuuuuuuuu77uuuuuuuuuuuuuuvvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuvvvvv
ffffffffffffffffuuuuuuuuuuuuuuffffvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu77uuuuuuuuuuuuuuuvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuvvvvvv
ffffffffffffffffuuuuuuuuuuuuuuffffvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuvvvvv
fffffffffffffffuuuuuuuuuuuuuuuufffvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu6uuuuuuvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuu7vvv
vvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuvvv
vvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuvvv
vvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuvvv
vvvvvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuufffffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuvvv
ffffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuufffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuvvv
ffffffffffffffvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuvvv
ffffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuufffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuvv
fffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuv
fffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
fffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
ffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
fffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
fffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuv
uuvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuf
uuvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuufffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuf
uuuuuvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu222fuuuuufuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2222ffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu222222fffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu22222222fffffffffffffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2222222vvvvvvvvvvvvffuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2222222vvvvvvvvvvvvfuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuvuuuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu222222vvvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuvvvvvvvvvuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu22222vvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuvvvvvvvvvvvvvv222uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2222vvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuvvvvvvvvvvvvvv222uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu222vvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuvvvvvvvvvvvvvvv22uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu22vvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuvvvvvvvvvvvvvvv22uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu22vvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuvvvvvvvvvvvvvvvv22uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2vvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuvvvvvvvvvvvvvvvvv222uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2vvvvvvv7vuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuvvvvvvvvvvvvvvvvvv222uuuuuuuuuuuuuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu2vvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
vvvvvvvvvvvvvvvvvvvv22222uuuvuuuuuuuuvvvuuuuu222uuuuuuuuuuuuuuuuuuuuuuuuuuuu22vvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv2222222222uuuvuuuuuvvvvuuuuuuuuuu22222vvvvvvvvvvvvuuuuuuuuuuuuvvuuuuuuuuuuuuuuuuuuuuuuvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvuuuuu222222222vvvvvvvvvvvvvuuuuuvuuuvvvvuuuuuuuuuuuuuvuuuuuuvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuuuu2vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuuuu22vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvvuuuuuuu222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2uuuuu2222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvv7vvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvvvvvvvvv22222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv27222222ffffffffffff22222222222fffffffffffffff222222222222ffffffvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222ffffffvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222ffffffvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222ffffffvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222ffffffvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222ffffffvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222fffffvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222ffffffffffff22222222222fffffffffffffff222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
v7vvvvvvvvvvvvvvvvvv22222222vvvvvvuuuuuuu2222222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvvvuuuuuuuuuuu22222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vvuuuuuuuuuuuuuuu222222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222vuuuuuuuuuuuuuuuuu22222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvvvvvvvvvv7vvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvvvvv22222222uuuuuuuuuuuuu6uuuuu2222vvvvvvvvvvvvvvv222222222222vvvvvvvvvvuuuuuuuvvvvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvvvvuuuuuuu2222uuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvvvvv222222222222vvvvvvvuuuuuuuuuuuuuvvvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvvvuuuuuuuuuuuuu2uuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvvvvvvvvv22222uuuuuuuvvvvvuuuuuuuuuuuuuuuuuvvvvvvv2222222222vvvvvvvvvvv
vvvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvv22uuuuuuuuuuuuuvuuuuuuuuuuuuuuuuuuuvvvvvv222222222uuuuuvvvvvvv
vvvvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvvv2222222uuuuuuuuuvvvvv
vvvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvv222222uuuuuuuuuuuvvvv
vvvvvvvuuuuuuuuuuuuuuuuuuuuuuuuuuu7uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuvvuuuuu2uuuuuuuuuuuuuvvv
uuuuuuvuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu66uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuv
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu6uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu66uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu7uuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu

__gff__
0000000000000000000000000008080804020000000000000000000200000000030303030303030304040402020000000303030303030303040404020202020200030303030302020300020202020202000303030303020204020202020202020003030303030004040202020202020200030303030300000002020202020202
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
000000002a283828282828283829000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000003a282900002a38290000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000003a38280000003a29000000004200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00003a28283839003a2900000000425300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
393a283828282838290000000042625300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3810675858682829000000000052446200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
292a29003a382900000000000062534300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00003a3829000000000000000075626300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3a38290000000000002c00120021222200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
2900000000001600003c3e212248484800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000011112122484851515100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000001121224848515125252500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000011112148485151252525252500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
003d010021224851512525252525717100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3f21222248485125252525717171484800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
2248484851512525252541484848484800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
000200000000036370234702f3701d4702a37017470273701347023370114701e3700e4701a3600c46016350084401233005420196001960019600196003f6003f6003f6003f6003f6003f6003f6003f6003f600
0002000011070130701a0702407000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000d07010070160702207000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200000642008420094200b420224402a4503c6503b6503b6503965036650326502d6502865024640216401d6401a64016630116300e6300b62007620056100361010600106000060000600006000060000600
000400000f0701e070120702207017070260701b0602c060210503105027040360402b0303a030300203e02035010000000000000000000000000000000000000000000000000000000000000000000000000000
000300000977009770097600975008740077300672005715357003470034700347003470034700347003570035700357003570035700347003470034700337003370033700337000070000700007000070000700
00030000241700e1702d1701617034170201603b160281503f1402f120281101d1101011003110001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00020000101101211014110161101a120201202613032140321403410000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00030000070700a0700e0701007016070220702f0702f0602c0602c0502f0502f0402c0402c0302f0202f0102c000000000000000000000000000000000000000000000000000000000000000000000000000000
0003000005110071303f6403f6403f6303f6203f6103f6153f6003f6003f600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600
011e00200377502605037750370525655037750360502605037750260503705096052565502605037750260503775037050377502605256550377503605026050377502605276050360525655276050377525655
911e0000321551f135271452e155271452b1551f13526145291551d135241452e15518145291552715526155141451b13527135221452414524145241551b145241551b1252213524145261551d1252213524145
911e0000321551f135291452e15527135291451f15526145291551d1352b1452e15524145291552714526135261351b125271351b1351b125241351b1251b135221551b135241451b155261351b1452215516125
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
00030000096450e655066550a6550d6550565511655076550c655046550965511645086350d615006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
013c00103a7323a7303a7303a7223a7203a7203a7123a715000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200a0700a0500f0710f0500a0600a040110701105007000070001107011050070600704000000000000a0700a0500f0700f0500a0600a0401307113050000000000013070130500f0700f0500000000000
011e00000c02013030160401b0500c03013040160501b0600c03013040160501b0600c03013040110500f040030200e0301104016050030300e0401105016060030300e0401105016060030300e0401405013040
0108002001770017753f6253b6003c6003b6003f6253160023650236553c600000003f62500000017750170001770017753f6003f6003f625000003f62500000236502365500000000003f625000000000000000
011e00200802013030160401b0500803013040160501b0600803013040160501b060080301304016050140400a0200f030110401a0500a0300f040110501a0600a0300f040110501a0600a0300f040110501a040
013c00103a7323a7303a7303a7223a7203a7203a7123a7153070030000337453374538745377453574533745387003770035700337003370035700377003370032700327003f7003f7003f70037700377003a700
000600001877035770357703576035750357403573035720357103570000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
011e002000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000003f7243f7253f7243f7253f7243f725377243772537724377253a7243a730
013c0010387453774535745337453374535745377453374532732327353f7353f7353f73537735377353a73400000000000000000000000000000000000000000000000000000000000000000000000000000000
010f00103b6352e6003b625000003b61500000000003360033640336303362033610336103f6003f6150000000000000000000000000000000000000000000000000000000000000000000000000000000000000
010c00202645032710294503271026440307002944037700264203a710294203a71026410357103a410357101d45039710244503c7101d4403971024440337002142035700254202d7101c4102d7102541037700
011800200e5700e5600e550000001157011560115500c5000e5700e560165701656011570115601657016560115701156011550000000c5700c5600c550000000d5700d5600d5500f50015570155600d5700d560
001800200e5700e5600e55000000165701656016550000000c5700c560115701156010570105600d5700d5600e5700e5700e5600e56016550165300c5000c500115701157011560115600d5500d5300a5000a500
000c00202677126770267622675239010390101d7523901035010350101a752350101a75037000370003a000217712177221762210001d7711d7721d762247002177121772217620100028771287722876200700
000c00202677126770267622675239010390101d7503901035010350101a750350101a7501870018700020001d7711d7701d7621d75218700007001d751210001c7711c7701c7621c75231012310123101237002
000c0000267712677026772267722676226752267422673226722267120070000700007000070000700007002e0002e0002e0102e010350103501033011330102b0102b0102b0102b00030010300123001230012
000c00200e3320e3320e3220e3220e3120e3120e3120c302163321633216322163221631216312163120c3021133211332113221132211312113121131207302153321533215322153221531215312153120a302
000c00000e3300e3300e3200e3200e3100e3100e3103a000163301633016320163201631016310163103f00005330053200c3300c320053300532005310113000933009320093103c0000d3300d3200d3103a000
00040000336251a605000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005
011000002235222350223502235222340223402234222342223322233022330223322232022320223122231200000000000000000000000000000000000000000000000000000000000000000000000000000000
011000000e350073400f330163200f35013340073300f3201d3501134018350223400c3501d3501b3401a36022370223702236022350223402232013300133001830018300133001330016300163001d3001d300
000c0000242752b27530275242652b26530265242552b25530255242452b24530245242352b23530235242252b22530225242152b21530215242052b20530205242052b205302053a2052e205002050020500205
011000103165503075030753f615030753f6153165503075030753f615030753f615316553f615030753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
93100020321501f130271402e150271402b1501f13026140291501d130241402e15018140291502715026150181401b13027130221402414024145241501b140241501b1202213024140261501d1202213024140
93100020321501f130291402e15027130291401f15026140291501d1302b1402e15024140291502714026135261301b120271301b1351b120241301b1201b130221501b130241401b150261301b1402215016120
011000201b7601b7601a7601b7601b76022760227601a7601a76011760167601876022760227601a7601a76018760187601676018760187601f76014760167601a7601a760167601a7601a7601a7601b7601b760
011000001b7601b7601a7601b7601b7601b7602676026760227602276022760187601a7601a760167601676018760187601676018760187601f7601476016760187600f76014760167601a76011760147601a760
011000202435424340243332735427340273332b3542b34029354293502934029340293302933029320293252435424340243332735427340273332b3542b3402935429340293302932326354263402735027350
011000202735127352273532735427355273562735727350273512735227353273542735527356263572735029351293522935329354293552935629357293502235122352223532235422355223562235722350
00100010010752f655010753f6152f6553f615010753f615010753f6152f655010752f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
001000100107501075010753f6152f6553f6153f61501075010753f615010753f6152f6553f6152f6553f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
01100000141201f1302214027150141201f1302214027150141201f1302214027150141201f1302214020150161201b1301d14026150161201b1301d14026150161201b1301d14026150161201b1301d14026150
01100020181201f1302214027150181201f1302214027150181201f1302214027150181201f1301d1401b1500f1201a1301d140221500f1201a1301d140221500f1201a1301d140221500f1201a130201401f150
000800201f5151f5151f5251f5251f5351f5351f5451f545245552455524565245652457500005245750000521565000052156500005215550000521555000052654500005265350000526525000052651500005
000500000373005731077410c741137511b7612437030371275702e5712437030371275702e5712436030361275602e5612435030351275502e5512434030341275402e5412433030331275202e5212431030311
01200010387453774535745337453374535745377453374532732327353f7353f7353f73537735377353a73400000000000000000000000000000000000000000000000000000000000000000000000000000000
012000103a7323a7303a7303a7223a7203a7203a7123a7153070030000337453374538745377453574533745387003770035700337003370035700377003370032700327003f7003f7003f70037700377003a700
000300001f3302b33022530295301f3202b32022520295201f3102b31022510295101f3002b300225002950000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b00002935500300293453037030360303551330524300243050030013305243002430500300003002430024305003000030000300003000030000300003000030000300003000030000300003000030000300
011000003c5753c5453c5353c5253c5153c51535555355453a5753a5553a5453a5353952539525395153951535575355553554535545355353553535525355253551535515305753055530545305353052530515
001000003057530555305453053530525305253551535515395553953539575395553054530535305253052539575395453953539525395153951535575355553554535545355353553535525355253551535515
001000200c0600c0300c0500c0300c0500c0300c0100c000110601103011050110301105011030110100f00016060160301605016030160101100015060150301505015030150501503015050150301501000000
001000000c0600c0300c0500c0300c010050000506005030050500503005010000000a0600a0300a0100000009060090300905009030090500903009050090300905009030090100000005060050300501000000
0010000003625246150060503615246251b61522625036150060503615116253361522625006051d6250a61537625186152e6251d615006053761537625186152e6251d61511625036150060503615246251d615
00100020326103261032610326103161031610306102e6102a610256101b610136100f6100d6100c6100c6100c6100c6100c6100f610146101d610246102a6102e61030610316103361033610346103461034610
004000003024530205292352e2252d235302053022530205302052922530205302052e21530205302052d2152b2452b2052423529225282352b2052b2252b2052b205242252b2052b205292152b2052b20528215
__music__
00 13585644
00 15185644
01 15160a44
00 0a191544
00 0a151144
00 0a150c44
00 0a130c44
00 0a150b44
02 0a130c44
00 41424344
01 2a272844
00 2b272944
00 2f2c2844
00 2f2d2944
00 2f2c2844
00 2f2d2944
00 2e352a24
00 2e342b44
00 312a2744
02 302a2744
01 2a272844
00 2b272944
00 2f2c2844
00 2f2d2944
00 2f2c2844
00 2f2d2944
00 2e312a44
02 2e302b44
02 35322744
00 41424344
01 3d7e4344
00 3d7e4344
00 3d4a4344
02 3d3e4344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
01 383a3c44
02 393b3c44

