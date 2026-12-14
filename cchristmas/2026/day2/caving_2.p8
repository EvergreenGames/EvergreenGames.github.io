pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--cAVING 2
--bY sHEEBEEHS

-- [initialization]
-- evercore v2.3.1

poke(0x5f2e,1)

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

function _init()
	frames,start_game_flash=0,0
	checkpt_enabled=true
	menuitem(1,"checkpoints: on",function()
		checkpt_enabled=not checkpt_enabled
		menuitem(1,"checkpoints: "..(checkpt_enabled and "on" or "off"))
		return true
	end)
	music(40,0,7)
	lvl_id=0
end

function begin_game()
	checkpt=nil
	hidden_pt=nil
	max_djump=1
	deaths,frames,seconds_f,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col=0,0,0,0,0,true,0,0,1
	music(30,0,7)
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
			[88]=y1%8<=2 and yspd<=0,
			[152]=y1%8<=2 and yspd<=0,
			[43]=x1%8<=2 and xspd<=0,
			[103]=x1%8<=2 and xspd<=0,
			[87]=y2%8>=6 and yspd>=0,
			[153]=y2%8>=6 and yspd>=0,
			[134]=y2%8>=6 and yspd>=0,
			[135]=y2%8>=6 and yspd>=0,
			[148]=y2%8>=6 and yspd>=0,
			[149]=y2%8>=6 and yspd>=0,
			[136]=y2%8>=6 and yspd>=0,
			[104]=x2%8>=6 and xspd>=0,
			[150]=x2%8>=6 and xspd>=0,
			[151]=x2%8>=6 and xspd>=0,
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
	pal(1,129,1)
	pal(2,130,1)
	pal(3,131,1)
	pal(4,132,1)
	pal(5,133,1)
	pal(6,13,1)
	pal(7,6,1)
	pal(8,136,1)
	--pal(9,137,1)
	--pal(10,138,1)
	pal(11,139,1)
	pal(12,140,1)
	pal(13,141,1)
	pal(14,3,1)
	
	-- start game flash
	if is_title() then
		if start_game then
			for i=1,15 do
				pal(i, start_game_flash<=10 and ceil(max(start_game_flash)/5) or frames%10<5 and 7 or i)
			end
		end

		cls()

		-- credits
		sspr(unpack(split"72,32,56,32,36,24"))
		spr(102,60,57)
  ?"🅾️/❎",54,72,2
  ?"lEVEL BY sHEEBEEHS",30,85,13
  ?"mADDY tHORSON",40,93,6
  ?"nOEL bERRY",46,101,7

		-- particles
		foreach(particles,draw_particle)

		return
	end
	
	-- draw bg color
	cls(flash_bg and frames/5 or bg_col)

	-- bg clouds effect
	foreach(clouds,function(c)
		c.x+=c.spd-cam_spdx
		fillp(▒)
		rectfill(c.x,c.y,c.x+c.w,c.y+16-c.w*0.1875,cloud_col)
		fillp()
		if c.x>128 then
			c.x=-c.w
			c.y=rnd"120"
		end
	end)

	--set cam draw position
	draw_x=round(cam_x)-64
	draw_y=round(cam_y)-64
	camera(draw_x,draw_y)

	-- draw bg terrain
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,4)
	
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
		rectfill(p.x-p.t,p.y-p.t,p.x+p.t,p.y+p.t,5*p.t%2<1 and 8 or 2)
	end)

	-- draw level title
	camera()
	if ui_timer>=-30 then
		if ui_timer<0 then
			draw_ui()
		end
		ui_timer-=1
	end
	
	pal(1,129,1)
	pal(2,130,1)
	pal(3,131,1)
	pal(4,132,1)
	pal(5,133,1)
	pal(6,13,1)
	pal(7,6,1)
	pal(8,136,1)
	--pal(9,137,1)
	--pal(10,138,1)
	pal(11,139,1)
	pal(12,140,1)
	pal(13,141,1)
	pal(14,3,1)
	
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
	pal(8,djump==1 and 8 or djump==2 and 7+frames\3%2*4 or 12)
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
		local c=checkpt_enabled and checkpt and checkpt.lvl==lvl_id and checkpt or hidden_pt
		if c and c.lvl==lvl_id then
			this.x,this.y=c.x,c.y
		end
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
		this.text="#mT. rAINIER nATIONAL pARK#~ - - - - - - - - - - - - ~#| cAVE OF sUPER mEGADEATH |#~ - - - - - - - - - - - - ~#cHECKPOINTS ARE ON BY#DEFAULT. dISABLE THEM#IN THE MENU. gOOD LUCK!#"
		this.hitbox.x+=0
		this.layer=4
	end,
	draw=function(this)
		if this.player_here() then
			for i,s in ipairs(split(this.text,"#")) do
				camera()
				--rectfill(5,4,122,6,7)
				rectfill(5,7*i,122,7*i+6,7)
				print("super megadeath",50,22+8,2)
				print("super megadeath",50,22+7,8)
				?s,64-#s*2,7*i+1,13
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
				flash_bg,bg_col,cloud_col=false,2,14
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
		this.tx=this.x
		this.x+=5
	end,
	update=function(this)
		if not this.show and this.player_here() then
			sfx"55"
			sfx_timer,this.show,time_ticking=30,true,false
		end
	end,
	draw=function(this)
		spr(40,this.tx,this.y)
		spr(118+frames/5%3,this.x,this.y)
		if this.show then
			camera()
			rectfill(33,2,96,36,0)
			spr(26,55,6)
			?"x"..two_digit_str(fruit_count),64,9,7
			draw_time(43,16)
			?"dEATHS:"..two_digit_str(deaths),48,24,7
			camera(draw_x,draw_y)
		end
	end
}

checkpoint={
	init=function(this)
		this.layer=-1
	end,
	update=function(this)
		if not checkpt_enabled then
			return
		end
		local is_checkpt=checkpt and checkpt.id==this.fruit_id
		if not is_checkpt and this.player_here() then
			checkpt={id=this.fruit_id,x=this.x,y=this.y,lvl=lvl_id}
			psfx"23"
		end
	end,
	draw=function(this)
		if not checkpt_enabled then
			spr(40,this.x,this.y)
			return
		end
		if checkpt and checkpt.id==this.fruit_id then
			pal(11,8)
		else
			pal(11,13)
		end
		spr(118+frames/5%3,this.x,this.y)
		pal()
	end
}

hidden_checkpoint={
	init=function(this)
		this.layer=-1
	end,
	update=function(this)
		if not (hidden_pt and hidden_pt.id==this.fruit_id) and this.player_here() then
			hidden_pt={id=this.fruit_id,x=this.x,y=this.y,lvl=lvl_id}
			checkpt=nil
		end
	end,
	draw=function(this)
		local c=checkpt_enabled and checkpt and checkpt.lvl==lvl_id and checkpt or hidden_pt
		if c and c.id==this.fruit_id then
			pal(11,12)
		else
			pal(11,13)
		end
		spr(118+frames/5%3,this.x,this.y)
		pal()
	end
}

message2={
	init=function(this)
		this.text="########"
		
		this.hitbox.x+=0
		this.layer=4
	end,
	draw=function(this)
		if this.player_here() then
			for i,s in ipairs(split(this.text,"#")) do
				camera()
				--rectfill(5,4,122,6,7)
				rectfill(5,7*i,122,7*i+6,7)
				?s,64-#s*2,7*i+1,13
				camera(draw_x,draw_y)
			end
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

--@begin
--level table
--"x,y,w,h,title"
levels={
	"0,0,7,2,fOOTHILL",
}

--mapdata string table
--assigned levels will load from here instead of the map
mapdata={
}

--list of music switch triggers
--assigned levels will start the tracks set here
music_switches={
}

--@end

--tiles stack
--assigned objects will spawn from tiles set here
tiles={}
foreach(split([[
1,player_spawn
8,key
18,spring
19,spring
20,chest
22,balloon
23,fall_floor
26,fruit
86,message
118,flag
119,checkpoint
120,hidden_checkpoint
137,message2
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
000000000000000000000000088888800000000000000000000000000000000000aaaaa0000aaa000000a0000000330000333333333330000000aaaa88880000
000000000888888008888880888888880888888008888880000000000888888000a000a0000a0a000000a0000000e300033e3333333333000000a99999980000
000000008888888888888888888ffff888888888888888880888888088f1ff1800a909a0000a0a000000a000000033000033333333333000000a555559898000
00000000888ffff8888ffff888f1ff18888ffff8888ffff88888888888fffff8009aaa900009a9000000a0000003333003333e3333e33300000a922299898000
0000000088f1ff1888f1ff1844fffff088f1ff1888f1ff18888ffff888fffff80000a0000000a0000000a000000333300e333333e3333e0000a9222998999800
0000000044fffff044fffff064dddd0044fffff044fffff088fffff844dddd800099a0000009a0000000a000003e333300004400044000000a99222985555580
0000000064dddd0064dddd000700007067dddd0064dddd7044f1ff1064dddd000009a0000000a0000000a0000003333000004400044000000a92229989222980
000000000070070000700070000000000000070000070000677ddd700070070000aaa0000009a0000000a000000333e00009999099990000a999999899222998
55555555000000000000000000000000000000000000000000077000499999944999999449990994000000006665666503300000000000000000000070000000
5555555500000000000000000004000000000000000000000071170091111119911141199114091900030030676567650e300000007700000770070007000007
550000550000000000000000000950500aaaaaa0000000000711517091111119911191194940041900ee3e006770677003300000007770700777000000000000
55000055007000700499994000090505a998888a00000000715155579111111994940419000000440223e3300700070033330000077777700770000000000000
55000055007000700050050000090505a988888a000000007555d5d7911111199114094994000000022883000700070033330000077777700000700000000000
55000055067706770005500000095050aaaaaaaa0000000007d5dd7091111119911191199140049988d88e0000000000e3333000077777700000077000000000
55555555567656760050050000040000a980088a00000000007dd700911111199114111991404119882200000000000033330000070777000007077007000070
55555555566656660005500000000000a988888a00000000000770004999999449999994440049940220000000000000333e0000000000007000000000000000
bee333335bbbbbbbbbbbbbbbbbbbbbb5766ddddd577777777777777777777775555555555555555555555555550000000003300033333333dddddddd5bbbbbb5
beee3333bbeeeeeeeeeeeeeeeeeeeebb7666dddd77666666666666666666667755555555555555500555555566700000000e300033333333ddddddddbbeeeebb
beee3333beeeeeeeeeeeeeeeeeeeeeeb7666dddd766666666666666666666667555555555555550000555555677770000003300033333333ddddddddbee3eeeb
beeee333beeeeee33eeeeee33eeeeeeb76666ddd7666666dd666666dd6666667555555555555500000055555666000000033330033333333ddddddddbee33eeb
beeee333beeee333333ee333333eeeeb76666ddd76666dddddd66dddddd66667555555555555000000005555550000000033330033333333ddddddddbe3333eb
beee3333beee3333333333333333eeeb7666dddd7666dddddddddddddddd66675555555555500000000005556670000003e3333033333333ddddddddbeee3eeb
beee3333beee3333333333333333eeeb7666dddd7666dddddddddddddddd6667555555555500000000000055677770000033330033333333ddddddddbbeeeebb
bee33333bee333333333333333333eeb766ddddd766dddddddddddddddddd6675555555550000000000000056660000000333e0033333333dddddddd5bbbbbb5
33333eebbee333333333333333333eebddddd667766dddddddddddddddddd6675555555550000000000000050000066603333330000000000990990000000000
3333eeebbeee3333333333333333eeebdddd66677666dddddddddddddddd66675055555555000000000000550007777633e33333000000000999990000300000
3333eeebbeee3333333333333333eeebdddd66677666dddddddddddddddd666755550055555000000000055500000766033333300000e0000098900000e00003
333eeeebbeeee333333ee333333eeeebddd6666776666dddddd66dddddd66667555500555555000000005555000000553333e3330000e00e099999000003000e
333eeeebbeeeeee33eeeeee33eeeeeebddd666677666666dd666666dd666666755555555555550000005555500000666e333333ee0003003099e9900000e00e3
3333eeebbeeeeeeeeeeeeeeeeeeeeeebdddd66677666666666666666666666675505555555555500005555550007777600044000030300e0000e0000300e00e0
3333eeebbbeeeeeeeeeeeeeeeeeeeebbdddd66677766666666666666666666775555555555555550055555550000076600044000030e00300000e0000e030e30
33333eeb5bbbbbbbbbbbbbbbbbbbbbb5ddddd6675777777777777777777777755555555555555555555555550000005500999900030330300000e00003030330
5bbbbbbbbbbbbbb50777777777777777777777700777777057777775dddddddd3333333300000000000000000000000000000000000000000000000000000000
bbeeeeeeeeeeeebb7111177711117771111177777111777777666677d66ddddd33333ee300000000000000000000000000000000000000000000000000000000
beeee33eee33eeeb71cc777cccc777ccccc7771771c7771776666667d66dd6dd33333ee300000000000000000000000000000000000000000000000000000000
bee3333333333eeb71c777cccc777ccccc777c1771777c17766dd667dddddddd3333333300000000000000000000000000000000000000000000000000000000
bee3333333333eeb7177711117771111177711177777111776ddd667dddddddd333e333300000000000000000000000000000000000000000000000000000000
beee33eee33eeeeb7777111177711111777111177771111776dddd67dd6ddddd333333e300000000000000000000000000011000000000000000000000000000
bbeeeeeeeeeeeebb7111111111111111111c111771111c17766ddd67dddddd6d3e33333300000000000000000000000001171100000000000000000000000000
5bbbbbbbbbbbbbb571111111111111111111111771111117766dd667dddddddd3333333300000000000000000000000017712210001100000000000000000000
5bbbbbb5bee33eeb7111111111111111111111177111111700000000555555556665666500000000000000000000000177712221017110000000000000000000
bbeeeebbbe333eeb7111111c111111111111111771cc111777777776555555556765676500000000000000000000111777122222177121000000000000000000
beeeeeebbe3333eb71111111111cc1111111111771cc11177dd78876555555556775677500000000000000000001122776122222771222110000000000000000
bee33eebbee333eb71c11111111cc11111111c1771111c1777777776557555755755575500000000000000000017122265511222761222271000000000000000
be333eebbee33eeb711111111111111111111117711111177d7ddd7655755575575557550000000000110000016771222dd55126612222776100110000000000
be3333ebbeeeeeeb71111111111111111111111771c1111777777776567756775555555500000000117110011d56612225ddd512512225662211711000000000
bee333ebbbeeeebb71111111c11111111111111771111117000760005676567655555555000000016712211d5d551212225d51225d1222552226712100000000
bee33eeb5bbbbbb57111111111111111111111177111c1170007600056665666555555550000001556122255d5d5122122251225d5d11225d225122210000000
57777777777777757111111111111111111111177111111701eeee005555555555555666000001353551222555512255522512255555512d555d122221000000
7766666666666677711111111111111111111117711c11171eeeeee0667555555557777600001353531212255555555555112222555555555351222223100000
76666dd666dd6667711111111111c111111111177111111711111ee0677775555555576600000133312232223535355555121122223535353532222231000000
766dddddddddd6677111111cc1111111111111177111cc1700133310666555555555555500000011122352222353535311235312225353535333322110000000
766dddddddddd6677111111cc1111111111c11177111cc1701331100555555555555566600000000011133223333353122353531222333333111111000000000
7666dd666dd6666771c11111111111111111111771c1111713333330667555555557777600000000000011111111131233333333121111111000000000000000
77666666666666777111111111111111111111177111111713333330677775555555576600000000000000000000011111111111110000000000000000000000
57777777777777750777777777777777777777700777777011111110666555555555555500000000000000000000000000000000000000000000000000000000
bee33eebbbbbbbbb599599550088088077777771766dd667554bbb55554b555555455bbb00000177770001777700177017701777770017701770017777000000
beee3eebeeeeeeee59999955008888801111777776ddd667554bbbbb554bb555554bbbbb00001777777017777770177017701777777017771770177777700000
bee33eebeeeeeeee559895550008a800ccc7771776dddd6754255bbb542bbbbb542bbb5500001771177017701770177017701117711017777770177117700000
bee3eeebe3eeee335999995500888880cc777c17766ddd67545555555455bbb55455555500001660111016666660166016600016600016666660166011100000
bee3eeeb33eeee3e599e99550088e88017771117766dd66754555555545555555455555500001660166016601660166666600016600016616660166166600000
beeeeeebeeeeeeee555e55550000e000777111177666666742555555425555554255555500001666666016601660116666101666660016611660166666600000
beeeeeebeeeeeeee5555e555000e0000111111177766667745555555455555554555555500001166661016601660011661001666666016601660116666100000
bee33eebbbbbbbbb5555e555000e0000777777715777777545555555455555554555555500000111110011101110001110001111111011101110011111000000
bbbbbbbbbbbbbbbbbbbbbbbb33333333333333333333333300000000000000000000000033333333000000055000000003333335508808803333300500000000
eeeeeeeeeeeeeeeeeeeeeeee33333eeeeeeeeeeeeeeeeee300000000000000000000000077777776001111551511110133e33333558888803333335500000000
eeeeeeeeeeeeeeeeeeeeeeee33333eeeeeeeeeeeeeeeeee3000000000000000000000000777777760117171511717111033333355558a8003333355500000000
3eeeeeeeeeeeeeeeeeeeeee33333333333333333333333330077777777777777777700707777777601119915119911113333e3335588888033e3335500000000
333eeeeeeeeeeeeeeeeee333333eeeeeeeeeeeeeeeee3333007777777777777777770070777777761117771151777110e333333e5588e880e3333e5500000000
333333333333333333333333333333eeeeeeeeeeeeeeeee3066666666666666666665677777777761117771151777110005445555555e5000445555500000000
3333333333333333333333333eeeeeeeeeeeeeeeee33333355555555555555555555567644476444011777155177711005544555555e55500445555500000000
33333333333333333333333333333333333333333333333355555555555555555555566699976999119969955996991155999955555e55559999555500000000
33333333333333333333333300000005500000005555555555555666000006666665666555555555000000000000000000000000000000000000000000000000
33333333333333333333333300300055550000005555555555577776000777766765676550555555000000000000000000000000000000000000000000000000
33333333333333333333333300e00553555000005500005555555766000007666775677055550055000000000000000000000000000000000000000000000000
333eeeeeeeeeeeeeeeeee3330003555e557500705570007555555055000055555755570055750075000000000000000000000000000000000000000000000000
3eeeeeeeeeeeeeeeeeeeeee3000e55e3557550705570007555550666000556665755070055755575000000000000000000000000000000000000000000000000
eeeeeeeeeeeeeeeeeeeeeeee305e55e5567756775677067755577776005777765550000056775677000000000000000000000000000000000000000000000000
eeeeeeeeeeeeeeeeeeeeeeee0e535e35567656765676567655000766055557665500000056765676000000000000000000000000000000000000000000000000
bbbbbbbbbbbbbbbbbbbbbbbb53535335566656665666566650000055555555555000000056665666000000000000000000000000000000000000000000000000
000330003333333333333000bee33333bee33333bbbbbbb533333333333333330000000000000000000000000000000000000000000000000000000000000000
000e3000eeeeeeeeeeee3000bee33333beee3333eeeeeebb33333ee3333333330000000000000000000000000000000000000000000000000000000000000000
000330003333333333333000bee33333beee3333eeeeeeeb33333ee3333333330000000000000000000000000000000000000000000000000000000000000000
003333033333333333333300beeee333beeee3333eeeeeeb33333333333333330000000000000000000000000000000000000000000000000000000000000000
003333033333333333333300beeee333beeee333333eeeeb333e3333333333330000000000000000000000000000000000000000000000000000000000000000
03e3333e3333333333333330beeeeeeebeee33333333eeeb333333e3333333330000000000000000000000000000000000000000000000000000000000000000
003333033333333333333300bbeeeeeebeee33333333eeeb3e333333333333330000000000000000000000000000000000000000000000000000000000000000
00333e033333333333333e005bbbbbbbbee3333333333eeb33333333333333330000000000000000000000000000000000000000000000000000000000000000
03333333333333333333333000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
33e33333333333333333333300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
03333333333333333333333000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3333e333333333333333333300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
e333333e333333333333333e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00044000444444444444400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00044000444444444444400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00999909999999999999990000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
00066000000000000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000000
00066000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000dd00000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000dd00000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000600000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000hh000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000hh6hh00000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000h66hiih000hh00000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000h666hiiih0h6hh0000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000hhh666hiiiiih66hih000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000hhii66dhiiiii66hiiihh0000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000h6hiiidllhhiii6dhiiii6h000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000hh00000hd66hiiittllhiddhiiii66dh00hh0000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000hh6hh00hhtlddhiiiltttlhilhiiilddiihh6hh000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000hd6hiihhtltllhihiiiltlhiilthiiilliiid6hih00000000000000000000000000000000000000000000
000000000000000000000000000000000000000000hlldhiiilltltlhiihiiilhiiltlthhiiltiilhiiih0000000000000000000000000000000000000000000
00000000000000000000000000000000000000000hjljllhiiillllhiillliilhiillllllhitlllthiiiih000000000000000000000000000000000000000000
0000000000000000000000000000000000000000hjljljhihiilllllllllllhhiiiillllllllljlhiiiiijh00000000000000000000000000000000000000000
00000000000000000000000000000000000000000hjjjhiijiiijljljlllllhihhiiiijljljljljiiiiijh000000000000000000000000000000000000000000
000000000000000000000000000000000000000000hhhiijliiiijljljljhhijljhiiiljljljljjjjiihh0000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000hhhjjiijjjjjljhiijljljhiiijjjjjjhhhhhh00000000000d000000000000000000000000000000000
000000000000000000000000000000000000000000000000hhhhhhhhhjhijjjjjjjjhihhhhhhh000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000hhhhhhhhhhhhh0000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000h6666000h666600h660h660h6666600h660h6600h6666000000000000000000000000000000000000000000
0000000000000000000000000000000000000000h6666660h6666660h660h660h6666660h666h660h66666600000000000000000000000000000000000000000
0000000000000000000000000000000000000000h66hh660h660h660h660h660hhh66hh0h6666660h66hh6600000000000000000000000000000000000000000
0000000000000000000000000000000000000000hdd0hhh0hdddddd0hdd0hdd000hdd000hdddddd0hdd0hhh00000000000000000000000000000000000000000
0000000000000000000000000000000000000000hdd0hdd0hdd0hdd0hdddddd000hdd000hddhddd0hddhddd00000000000000000000000000000000000000000
0000000000000000000000000000000000000000hdddddd0hdd0hdd0hhddddh0hddddd00hddhhdd0hdddddd00000000000000000000000000000000000000000
0000000000000000000000000000000000000000hhddddh0hdd0hdd00hhddh00hdddddd0hdd0hdd0hhddddh00000000000000000000000000000000000000000
00000000000000000000000000000000000000000hhhhh00hhh0hhh000hhh000hhhhhhh0hhh0hhh00hhhhh000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000h333300000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000h3333330000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000hhhhh330000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000hjjjh0000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000hjjhh00000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000hjjjjjj0000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000hjjjjjj0000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000hhhhhhh0000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000060000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000
0000000000000000000000000000000000000000000000000000000iiiii0000i00iiiii00000000000000000000000000000000000000000000000000000000
000000000000000000000000000006600000000000000000000000ii060ii00i00ii0i0ii0000000000000000000000000000000000000000000000000000000
000000000000000000000000000006600000000000000000000000ii0i0ii00i00iii0iii0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000ii000ii00i00ii0i0ii000000000000000000000000000000000000000000000000dd00000
000000000000000000000000000d000000000000000000000000000iiiii00i0000iiiii0000000000000000000000000000000000000000000000000dd00000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000d000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000d000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000t000000000000000000000000000000000000tt00000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000t000ttt0t0t0ttt0t0000000tt00t0t00000t000t0t0ttt0ttt0tt00ttt0ttt0t0t00tt000000000000000000000000000
0000000000d0000000000000000000t000tt00t0t0tt00t0000000tt00ttt00000ttt0t0t0tt00tt00tt00tt00tt00t0t0t00000000000000000000000000000
000000000000000000000000000000t000t000ttt0t000t0000000t0t000t0000000t0ttt0t000t000t0t0t000t000ttt000t000000000000000000000000000
000000000000000000000000000000ttt00tt00t000tt00tt00000ttt0tt000000tt00t0t00tt00tt0ttt00tt00tt0t0t0tt0000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000d00000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000ddd000000000000000000000ddd0000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000ddd00dd0dd00dd00d0d000000d00d0d00dd0dd000dd00dd0dd00000000000000000000000000000000000000
0000000000000000000000000000000000000000d0d0d0d0d0d0d0d0ddd000000d00d0d0d0d0d0d0d000d0d0d0d0000000000000000000000000000000000000
0000000000000000000000000000000000000000d0d0ddd0d0d0d0d000d000000d00ddd0d0d0dd0000d0d0d0d0d0000000000000000000000000000000000000
0000000000000000000000000000000000000000d0d0d0d0dd00dd00dd0000000d00d0d0dd00d0d0dd00dd00d0d0000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000d00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006600000000000000000066600000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006060066066606000000060606660660066006060000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006060606066006000000066006600606060606660000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006060606060006000000060606000660066000060000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000006060660006600660000066600660606060606600000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000066000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000066000000
00000000000000000000000000000000000000000000000000000000660000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000660000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000

__gff__
0000000000000000000000020202020204020000000000000000000202000000030303030303030304040402020303030303030303030303040404020202020203031313131303030300020202020202030313131313020202020200000000000303131313130002020202000000000003030202130300000000000000000000
0303030303030202020202020202020003030302020202020202000000000000020202020202020200000000000000000202020000000002000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000003a0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000b1c00003a00000000000000000000000000000000000000002a28383900002c0000000b1c3900000000000000000000000000000000000000000000000000000000000000000000000000000000000000111111111111111111000000000000000000390000000000000000000000000000000000000000
0e0f013a00002c3d0c0d3a382800000056000000000000000000000000000000003a28252739733c3e3d730c8e3800000000000000a0a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a200002c00003b2526262627424343442b00000000002c3e8a76288b3f0000000000000000000000000000000000
2626262739738c2122236757573900252627733f2c000000390000000b1c3f3e2526262e4727212222222222237239002c0000003eb0b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b2733d3c733e93352e472e3762535354110000003d738c2123212222238d00000000000000000000000000000000
2e472e37212223202d48222241105724473721233c3e73931000002c0c8e212335362e472e373132322d482d3321238d3c00252721228081818181818181818181818181818181818181818181818181818182232122234022233536372123625353442b003a2122222d3020482d2d2200000000000000000000000000000000
36363721482d3331322d2d302868252e372f312d2222222372393d8c212248302123353637212222233132335031482223252e3731482d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d3031322d23202d2321222d2d23626364575768202d483233202d48322d00000000000000000000000000000000
222223313233424344313233966036372122233132482d33212222233132323331322222232048322d2321222d23202d3035372123202d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d48231a20302048303132322d2d23212222233831323321233132332f3100000000000000000000000000000000
482d2d232123625353442123001b00212d483340233133212d482d33506729003b453132333133683133313232333132332f40323331909191919191919191919191919191919191919191919191919191919232333a313331323321222331323320482d33292527212d2d222342434300000000000000000000000000000000
2d2d3233202d23626364312d22230031323358682041403232323340305700500052441b1b11112a579528282911111111111111111186878787878787878787878787878787878787878787878787878787881111579411002122482d30962527312d3000002434202d2d323352535300000000000000000000000000000000
32332123202d2d222325273132333a783828293b7058583911111100709811701162642b0025273b21232900004022222241212223218081818181818181818181818181818181818181818181818181818182222222222300202d3232330024342f313300252e37313233212362635300000000000000000000000000000000
22222d3031482d2d33242e26272122235757113b512a95572526273b70002130587710290024341a20303900003b313233212d4830202d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d3232333931331094110024341b1b11113537212222222d3025276200000000000000000000000000000000
2d482d2d23313233252e472e3420482d2325273b2b00212324473739513b312d23212394112437214830382900003a77212d482d332083848484848484848484848484848484848484848484848484848484852d33212338775857292123003537003b21222223202d2d482d30242e2600000000000000000000000000000000
322d482d302122233536363637312d2d33243400003b2030353738771b111b3133202d2325342f31323357941121224131323233402d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d30212d302527282f002030976799393b20482d333132482d2d3335362e00000000000000000000000000000000
2731323233312d2d2223212222233133252e37111111202d22232123392f0025273148303537212325262627403233252626272123319091919191919191919191919191919191919191919191919191919192333132332434579411202d22222367963132332526273132332122233500000000000000000000000000000000
2e274243434431482d30312d482d222335374243434431482d332030575794242e27313321222d33242e2e3442434435472e37202d228081818181818181818181818181818181818181818181818181818182222223252e472627212d482d2d305794424344242e2e2721222d2d482200000000000000000000000000000000
47345253535344202d2d23202d482d2d234253535353442030212d2d22222324472e27212d2d30252e472e34525353532434212d482d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d482d3024472e2e34202d2d482d2d234253535424472e34202d482d2d2d00000000000000000000000000000000
__sfx__
0002000036370234702f3701d4702a37017470273701347023370114701e3700e4701a3600c46016350084401233005420196001960019600196003f6003f6003f6003f6003f6003f6003f6003f6003f6003f600
0002000011070130701a0702407000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000d07010070160702207000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200000642008420094200b420224402a4503c6503b6503b6503965036650326502d6502865024640216401d6401a64016630116300e6300b62007620056100361010600106000060000600006000060000600
000400000f0701e070120702207017070260701b0602c060210503105027040360402b0303a030300203e02035010000000000000000000000000000000000000000000000000000000000000000000000000000
000300000977009770097600975008740077300672005715357003470034700347003470034700347003570035700357003570035700347003470034700337003370033700337000070000700007000070000700
00030000241700e1702d1701617034170201603b160281503f1402f120281101d1101011003110001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00020000101101211014110161101a120201202613032140321403410000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00030000070700a0700e0701007016070220702f0702f0602c0602c0502f0502f0402c0402c0302f0202f0102c000000000000000000000000000000000000000000000000000000000000000000000000000000
0003000005110071303f6403f6403f6303f6203f6103f6153f6003f6003f600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600
011000200177500605017750170523655017750160500605017750060501705076052365500605017750060501775017050177500605236550177501605006050177500605256050160523655256050177523655
002000001d0401d0401d0301d020180401804018030180201b0301b02022040220461f0351f03016040160401d0401d0401d002130611803018030180021f061240502202016040130201d0401b0221804018040
00100000070700706007050110000707007060030510f0700a0700a0600a0500a0000a0700a0600505005040030700306003000030500c0700c0601105016070160600f071050500a07005050030510a0700a060
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
00030000096450e655066550a6550d6550565511655076550c655046550965511645086350d615006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
011000002953429554295741d540225702256018570185701856018500185701856000500165701657216562275142753427554275741f5701f5601f500135201b55135530305602454029570295602257022560
011000200a0700a0500f0710f0500a0600a040110701105007000070001107011050070600704000000000000a0700a0500f0700f0500a0600a0401307113050000000000013070130500f0700f0500000000000
002000002204022030220201b0112404024030270501f0202b0402202027050220202904029030290201601022040220302b0401b030240422403227040180301d0401d0301f0521f0421f0301d0211d0401d030
0108002001770017753f6253b6003c6003b6003f6253160023650236553c600000003f62500000017750170001770017753f6003f6003f625000003f62500000236502365500000000003f625000000000000000
002000200a1400a1300a1201113011120111101b1401b13018152181421813213140131401313013120131100f1400f1300f12011130111201111016142161321315013140131301312013110131101311013100
001000202e750377502e730377302e720377202e71037710227502b750227302b7301d750247501d730247301f750277501f730277301f7202772029750307502973030730297203072029710307102971030710
000600001877035770357703576035750357403573035720357103570000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
001800202945035710294403571029430377102942037710224503571022440274503c710274403c710274202e450357102e440357102e430377102e420377102e410244402b45035710294503c710294403c710
0018002005570055700557005570055700000005570075700a5700a5700a570000000a570000000a5700357005570055700557000000055700557005570000000a570075700c5700c5700f570000000a57007570
010c00103b6352e6003b625000003b61500000000003360033640336303362033610336103f6003f6150000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000c002024450307102b4503071024440307002b44037700244203a7102b4203a71024410357102b410357101d45033710244503c7101d4403771024440337001d42035700244202e7101d4102e7102441037700
011800200c5700c5600c550000001157011560115500c5000c5700c5600f5710f56013570135600a5700a5600c5700c5600c550000000f5700f5600f550000000a5700a5600a5500f50011570115600a5700a560
001800200c5700c5600c55000000115701156011550000000c5700c5600f5710f56013570135600f5700f5600c5700c5700c5600c5600c5500c5300c5000c5000c5000a5000a5000a50011500115000a5000a500
000c0020247712477024762247523a0103a010187523a0103501035010187523501018750370003700037000227712277222762227001f7711f7721f762247002277122772227620070027771277722776200700
000c0020247712477024762247523a0103a010187503a01035010350101875035010187501870018700007001f7711f7701f7621f7521870000700187511b7002277122770227622275237012370123701237002
000c0000247712477024772247722476224752247422473224722247120070000700007000070000700007002e0002e0002e0102e010350103501033011330102b0102b0102b0102b00030010300123001230012
000c00200c3320c3320c3220c3220c3120c3120c3120c3020c3320c3320c3220c3220c3120c3120c3120c30207332073320732207322073120731207312073020a3320a3320a3220a3220a3120a3120a3120a302
000c00000c3300c3300c3200c3200c3100c3100c3103a0000c3300c3300c3200c3200c3100c3100c3103f0000a3300a3201333013320073300732007310113000a3300a3200a3103c0000f3300f3200f3103a000
00040000336251a605000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005
000c00000c3300c3300c3300c3200c3200c3200c3100c3100c3100c31000000000000000000000000000000000000000000000000000000000000000000000000a3000a3000a3000a3000a3310a3300332103320
001000000c3500c3400c3300c3200f3500f3400f3300f320183501834013350133401835013350163401d36022370223702236022350223402232013300133001830018300133001330016300163001d3001d300
000c0000242752b27530275242652b26530265242552b25530255242452b24530245242352b23530235242252b22530225242152b21530215242052b20530205242052b205302053a2052e205002050020500205
001000102f65501075010753f615010753f6152f65501075010753f615010753f6152f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
0010000016270162701f2711f2701f2701f270182711827013271132701d2711d270162711627016270162701b2711b2701b2701b270000001b200000001b2000000000000000000000000000000000000000000
00080020245753057524545305451b565275651f5752b5751f5452b5451f5352b5351f5252b5251f5152b5151b575275751b545275451b535275351d575295751d545295451d535295351f5752b5751f5452b545
002000200c2650c2650c2550c2550c2450c2450c2350a2310f2650f2650f2550f2550f2450f2450f2351623113265132651325513255132451324513235132351322507240162701326113250132420f2600f250
00100000072750726507255072450f2650f2550c2750c2650c2550c2450c2350c22507275072650725507245072750726507255072450c2650c25511275112651125511245132651325516275162651625516245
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
00100000355753555535545355353552535525355153551537555375353357533555335453353533525335253a5753a5453a5353a5253a5153a51533575335553354533545335353353533525335253351533515
001000200c0600c0300c0500c0300c0500c0300c0100c0000c0600c0300c0500c0300c0500c0300c0100f0001106011030110501103011010110000a0600a0300a0500a0300a0500a0300a0500a0300a01000000
001000000506005030050500503005010050000706007030070500703007010000000f0600f0300f010000000c0600c0300c0500c0300c0500c0300c0500c0300c0500c0300c010000000c0600c0300c0100c000
0010000003625246150060503615246251b61522625036150060503615116253361522625006051d6250a61537625186152e6251d615006053761537625186152e6251d61511625036150060503615246251d615
00100020326103261032610326103161031610306102e6102a610256101b610136100f6100d6100c6100c6100c6100c6100c6100f610146101d610246102a6102e61030610316103361033610346103461034610
00400000302453020530235332252b23530205302253020530205302253020530205302153020530205302152b2452b2052b23527225292352b2052b2252b2052b2052b2252b2052b2052b2152b2052b2052b215
__music__
01 150a5644
00 0a160c44
00 0a160c44
00 0a0b0c44
00 14131244
00 0a160c44
00 0a160c44
02 0a111244
00 41424344
00 41424344
01 18191a44
00 18191a44
00 1c1b1a44
00 1d1b1a44
00 1f211a44
00 1f1a2144
00 1e1a2244
02 201a2444
00 41424344
00 41424344
01 2a272944
00 2a272944
00 2f2b2944
00 2f2b2c44
00 2f2b2944
00 2f2b2c44
00 2e2d3044
00 34312744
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

