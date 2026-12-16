pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--please just celeste better
--natodepotato

-- [initialization]
-- evercore v2.3.0

--please just celeste better
--mod by natodepotato
--inspired by smots,
--bunnyleste and 
--please just do better (mm2)

--shoutouts to howf for the restart code
--petra for the wind code
--warspyking for the extended level code
--and wisper for the star bg code
--further shoutouts to ahumanhuman
--and aetherpixel for helping to fix the lag

--apologies to carlsagan42 and shigeru miyamoto

function vector(x,y)
	return {x=x,y=y}
end

function rectangle(x,y,w,h)
	return {x=x,y=y,w=w,h=h}
end

wind=vector(0.5,0) --strength and initial direction (1 is player speed)

--global tables
objects,got_fruit={},{}
--global timers
freeze,delay_restart,sfx_timer,music_timer,ui_timer=0,0,0,0,-99
--global camera values
draw_x,draw_y,cam_x,cam_y,cam_spdx,cam_spdy,cam_gain=0,0,0,0,0,0,0.25

-- [entry point]

function _init()
	frames,start_game_flash=0,0
	music(40,0,7)
	lvl_id=0
	stars_init(45)
end

function begin_game()
	max_djump=0 --i know what you did
	deaths,frames,seconds,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col=0,0,0,0,0,true,0,1,0
	music(30,0,7)
	load_level(1)
	menuitem(1,"toggle timer", function() if not permenant then permenant=true else permenant=false end ui_timer=0 draw_time(4,4) end) --hide from your shame or bask in it
	menuitem(2,"restart", function() restart=true end) --i hope no one does this accidentally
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
 local cyc=flr((y/-lvl_h)-0.001)+1
 return mget((lvl_x+x)+(48*cyc),(lvl_y+y)+(lvl_h*cyc))
end

--removed to respect madeline's spike allergy
function spikes_at(x1,y1,x2,y2,xspd,yspd)
	for i=max(0,x1\8),min(lvl_w-1,x2/8) do
  for j=max(-(lvl_h*1),y1\8),min(lvl_h-1,y2/8) do
			if({[17]=y2%8>=6 and yspd>=0,
			[27]=y1%8<=2 and yspd<=0,
			[43]=x1%8<=2 and xspd<=0,
			[59]=x2%8>=6 and xspd>=0})[tile_at(i,j)] then
				return true
			end
		end
	end
end

stars = {}
stars_inited = false

function stars_init(count)
	-- only build once
	if stars_inited then return end

	stars = {}
	for i=1,count do
		add(stars, {
			x = rnd(128),                -- screen coords
			y = rnd(128),
			phase = rnd(),               -- twinkle phase
			speed = 0.01 + rnd(0.02),    -- twinkle speed
			burst = 0,                   -- burst timer
		})
	end

	stars_inited = true
end

function stars_update()
	for s in all(stars) do
		-- natural twinkle
		s.phase += s.speed

		-- occasional burst
		if s.burst <= 0 and rnd() < 0.005 then
			s.burst = 0.6     -- lasts ~0.6s
		end

		-- decay burst
		if s.burst > 0 then
			s.burst -= 0.02
		end
	end
end

function stars_draw()
	-- no camera involved, just draw on the screen
	for s in all(stars) do
		local b = sin(s.phase)

		-- base flicker color
		local col =
  b > 0.4 and 12 or    -- bright color
  b < -0.4 and 1 or 13    -- dim color

		if s.burst > 0 then
			col = 6 or 12
			if s.burst > 0.3 then
				-- little bloom at peak of burst
				pset(s.x,   s.y,   col)
				pset(s.x+1, s.y,   col)
				pset(s.x-1, s.y,   col)
				pset(s.x,   s.y+1, col)
				pset(s.x,   s.y-1, col)
			else
				pset(s.x, s.y, col)
			end
		else
			pset(s.x, s.y, col)
		end
	end
end
-->8
-- [update loop]

function _update()
	frames+=1
	if time_ticking then
		seconds+=frames\30
		minutes+=seconds\60
		seconds%=60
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

	stars_update()
	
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
  if (obj.y>plyr.y-128 and obj.y<plyr.y+128) and (obj.ox~=0 and obj.ox~=0) or plyr.spawning then
   obj.move(obj.spd.x,obj.spd.y,0);
   (obj.type.update or stat)(obj)
  end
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
		?"mod by natodepotato",28,114,6

		-- particles
		foreach(particles,draw_particle)

		return
	end

	-- draw bg color
	cls(flash_bg and frames/5 or bg_col)

	stars_draw()

--	-- bg clouds effect
--	foreach(clouds,function(c)
--		c.x+=c.spd-cam_spdx
--		rectfill(c.x,c.y,c.x+c.w,c.y+16-c.w*0.1875,cloud_col)
--		if c.x>128 then
--			c.x=-c.w
--			c.y=rnd"120"
--		end
--	end)

	--set cam draw position
	draw_x=round(cam_x)-64
	draw_y=round(cam_y)-64
	camera(draw_x,draw_y)

	-- draw bg terrain
 for cyc=0,1 do
  map(lvl_x+(48*cyc),lvl_y,0,0-(lvl_ph*cyc),lvl_w,lvl_h,4)
 end
        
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
	for cyc=0,1 do 
	 map(lvl_x+(48*cyc),lvl_y,0,0-(lvl_ph*cyc),lvl_w,lvl_h,2)
 end
 
	-- draw fg objects
	foreach(post_draw,draw_object)

	-- draw jumpthroughs
	for cyc=0,1 do 
	 map(lvl_x+(48*cyc),lvl_y,0,0-(lvl_ph*cyc),lvl_w,lvl_h,8)
 end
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
	if not permenant then
		if ui_timer>=-30 then
			if ui_timer<0 then
				draw_ui()
			end
			ui_timer-=1
		end
	else
		draw_time(4,4)
	end
end

function draw_particle(p)
	p.x+=p.spd*wind.x-cam_spdx+wind.x
	p.y+=sin(p.off)-cam_spdy
	p.off+=min(0.05,p.spd/32)
	rectfill(p.x+draw_x,p.y%128+draw_y,p.x+p.s+10+draw_x,p.y%128+p.s+draw_y,p.c)
	if p.x>132 then
		p.x=-4
		p.y=rnd"128"
	elseif p.x<-4 then
		p.x=128
		p.y=rnd"128"
	end
end

function draw_time(x,y)
	rectfill(x,y,x+32,y+6,0)
	?two_digit_str(minutes\60)..":"..two_digit_str(minutes%60)..":"..two_digit_str(seconds),x+1,y+1,7
end

function draw_ui()
	rectfill(24,58,104,70,0)
	local title=lvl_title or lvl_id.."00 m"
	?title,64-#title*2,62,7
	draw_time(4,4)
end
-->8
-- [player class]

plyr={y=63*8,spawning=true}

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
		this.delay=150
		
		this.layer=1
	end,
	update=function(this)
		this.delay-=1
		if this.delay<=0 then
			wind.x*=-1
			this.delay=150
	 end
		if pause_player then
			return
		end
  
  this.move(wind.x,wind.y,0)
  
		-- horizontal input
		local h_input=btn(➡️) and 1 or btn(⬅️) and -1 or 0

		-- spike collision / bottom death / restart
		if spikes_at(this.left(),this.top(),this.right(),this.bottom(),this.spd.x,this.spd.y) or this.y>lvl_ph or restart then
			kill_player(this)
			restart = false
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
		if this.y<-516 and levels[lvl_id+1] then --level height shenanigans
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
 plyr.spawning=true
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

--used keys instead
--coin={
--	update=function(this)
--		this.spr=28
--		this.spr=(41.5+sin(frames/30))
--		if this.player_here() then
--			sfx"23"
--			coins+=1
--			destroy_object(this)
--		end
--	end
--}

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

--trolled!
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
		this.x+=4 --slightly different to vanilla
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
		?"1up",this.x-4,this.y-4,7+this.flash%2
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

--important!
message={
	init=function(this)
		this.text=({
		[1]="-- mount carl --#this memorial to those#who cheated#not only the game#but themselves",
		[2]="a reward for the faithful"
		})[lvl_id]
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
		this.x+=4 --again slightly different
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
			?"x"..fruit_count,64,9,7
			draw_time(49,16)
			?"deaths:"..deaths,48,24,7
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
   for j=max(-(lvl_h*4),(obj.top()+oy)\8),min(lvl_h-1,(obj.bottom()+oy)/8) do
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
		if ox|oy~=0 then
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
clamped=mid(cam_y,64-(lvl_ph*1),lvl_ph-64)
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
--	has_dashed,has_key=false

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
		for cyc=0,1 do --4 being total additional widths
   for ty=0,lvl_h-1 do
    local tile=tile_at(tx,ty-(lvl_h*cyc))
    if tiles[tile] then
     init_object(tiles[tile],tx*8,(ty*8)-(lvl_h*8*cyc),tile)
    end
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
	"0,0,3,4,the climb",
	"7,3,1,1,summit"
}

--mapdata string table
--assigned levels will load from here instead of the map
mapdata={
	[3]="00000000000000000000000000000000000000000000000000000000000000000000000000003a00000000000000000000000000000010000039000000000000000000003a00280000380000000000000000000028672800001000390000000000000000283828760028672800000000000000002a28282123283829000000000000006838282125252328393a0000000000002a28212548252523283868000058586828292425252525261028286800281028380031322525482629002a2800002a28393f2123242532332000002800000021222225263133212223283928670100312525482522222525252310382821222324252525252525482525222223"
}

--list of music switch triggers
--assigned levels will start the tracks set here
music_switches={
	[2]=30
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
41,coin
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
		reserve..=num2hex(mget(i%w,i\w))
	end
	printh(reserve,"@clip")
end

--convert mapdata to memory data
function num2hex(v)
	return sub(tostr(v,true),5,6)
end
__gfx__
000000000000000000000000088888800000000000000000000000000000000007aaaa90007aa9000007a0000000000000000000494444940776677049494949
00000000088888800888888088888888088888800888880000000000088888800a9009a000a09a000007a000077aa77aa77aa77044ffff446717717622222222
000000008888888888888888888ffff888888888888888800888888088f1ff1809aaaa90009aa9000007a00079977997799779974ff99ff47717717700024000
00000000888ffff8888ffff888f1ff18888ffff88ffff8808888888888fffff8000790000007a0000007a00097799779977997794f9ff9f47777777700002400
0000000088f1ff1888f1ff1808fffff088f1ff1881ff1f80888ffff888fffff80007a9000007a9000007a00097799779977997794f9ff9f47787787700000240
0000000008fffff008fffff00033330008fffff00fffff8088fffff8083333800007a9000007a9000007a000a44aa44aa44aa44a4ff99ff47778877700000024
00000000003333000033330007000070073333000033337008f1ff1000333300000a9000000aa000000a90000aa44aa44aa44aa004ffff406776677600000002
00000000007007000070007000000000000007000000700007733370007007000000000000000000000000000000000000000000004444000660066000000000
1d0dd0d1000000003bb77bb330000003000000000000000000222200044444400888888008888880003333006665666500000000000000000000000070000000
d101101d0000000003366330b309903b00000000000000000278882049a9999489a999988e9eeee803b77b306765676500000000007700000770070007000007
000000000000000000600600b364463b0766667000000000278888824a9449948a98899889e88ee83b7777b367706770000bb000007770700777000000000000
d100001d00700070094004907600006778888887000000002888884249400494898008988e8008e87b7777b70700070000bbb300077777700770000000000000
d100001d00700070094004907600006768766786000000002488844249400494898008988e8008e87b3773b707000700005b30bb077777700000700000000000
000000000677067700600600b364463b76611667004444000244442049944a9489988a988ee889e83333333300000000bb035b35077777700000077000000000
d101101d5676567603366330b309903b686666860499994000222200049999400899998008eeee800616616000000000535b3550070777000007077007000070
1d0dd0d1566656663bb77bb3300000036888888649999994000440000044440000888800008888000077770000000000053b3000000000007000000000000000
5ffffff55ffffffffffffffffffffff5f424444444f444444444424f5ffffff5555555550000000000000000550000000003b0bb000000000000000000000000
ff4f44fffff44ff444f44ff44ff44fffff22f44444444f44444f22ffff4444ff55555555000000000000000066700000bb03b335000777770000000000000000
f442244fff42222222222222222224ffff2444444f444444444442fff422244f5555555500000000000000006777700053bb5550007766700000000000000000
ff2442fff4244224422244244224424ff42444f44444444f4f44424ff424224f55555555000000000000000066600000055b3000076777000000000000000000
f422424ff42444f4444444f44444424ff4224444444444444444224ff424424f555555550000000000000000550000000003b0bb077660000777770000000000
f442244fff2244444f4444444f4422ffff22444444f444f4444422ffff2242ff55555555000000000000000066700000bb05bb35077770000777767007700000
ff44f4ffff22f4444444f444444422fff4224f444444444444f4224fff22224f55555555000000000000000067777000053b3550070000000700007707777770
5ffffff5f4244444444444444444424ff42444444444f4444444424ff442244f55555555000000000000000066600000005b3000000000000000000000077777
f422224ff424444444444444f444424f5ffffffffffffffffffffff5f442224f000dd0000ddd55500dd55550000006660003b0bb000000000000000000000000
ff22424fff224f444444f444444422ffff444f444ff44ff444f444fff42224ff00dd55000ddd515000dd515000077776bb03b3350000000000ee0ee000000000
ff2442ffff2244444f44444444f422fff4422224222222222222244fff2422ff0dd5555000d55550000d55500000076653bb55500000000000eeeee000000030
f424224ff424444f444444f44444424ff4224422244424442244224ff424424f0dd55150000d5500000d550000000055055b300000000000000e8e00000000b0
ff22224ff4244224422442244224424ff4224222224222422224424ff422424f00dd5550000d500000dd5000000006660003b0000000b00000eeeee000000b30
ff2242ffff42222222222222222224fff4422224422242222422224ff442224f000dd50000d555000dd5550000077776003bbb00000b000000ee3ee003000b00
f42442fffff44ff44f444ff44ff44fffff444ff44fff44f444f444ffff4444ff000d55000dd511500dd5115000000766003bb300030b00300000b00000b0b300
f422424f5ffffffffffffffffffffff55ffffffffffffffffffffff55ffffff500dd51500dd555500d5555500000005500033000030330300000b00000303300
5ffff55f007770000111111111111111111111100111111000000000000000000011110000000000000000000000000000000000000000000000000000000000
ff444ff40078870011dddddddddddddddddddd111d777cd100000000000000000111111000000000000000000000000000000000000000000000000000000000
f4422222777888701ddc777777777777c7ccddd1177cccc100000002200000001171171100000000000000000000000000000000000000000000000000000000
f4244224788878871dc7777ccccccccccccccdd117ccccc100444444444444001119911100000000000000000000000000007000000000000000000000000000
f42444f4788888871d777ccccccccccccccccdd117ccccc100477777777774001111111100000000000000000000000000070700000000000000000000000000
5f224444777888701d77cccccccccccccccccdd117ccccc100471711171174001177771100000000000000000000000000f00070000000000000000000000000
5f42f444007887001d7ccccccccccccccccccdd117ccccc100477777777774000677776000000000000000000000000000000004000000000000000000000000
f4224444007770001d7ccccccccccccccccccdd117ccccc100471117111174000066660000000004440400044404440444044400404404040444044400000000
f4244444077777771d7ccccccccccccccccccdd117ccccc100477777777774000000000000000004040400044004040440044000000404040400004000000000
5f24444f078888871d7ccccccccccccccccccdd117ccccc100471711117174000000000000000004440400040004440004040000000404040044004000000000
5f22f444007888871d7ccccccccccccccccccdd117ccccc100477777777774000000000000000004000444044404040444044400044404440444004000000000
f4244444007878871d7ccccccccccccccccccdd117ccccc100444444444444000000000000000000000000000000000000000000000000000000000000000000
f4244224078888871d7ccccccccccccccccccdd117ccccc100000002200000005555555507777700777777007700400077777700077777007777770077777700
f4422222788877871d7ccccccccccccccccccdd117ccccc100000002400000005555555577777770777777707704000077777770777777707777777077777770
ff44ff44788700771d7ccccccccccccccccccdd117ccccc100000004200000005555555577000770770000007700000077000000770000000077000077000000
5fff55ff077000001d7ccccccccccccccccccdd117ccccc1000000022000000055555555ff000000ffff0000ff000000ffff0000fffffff000ff0000ffff0000
00000000000000001d7dcccccccccccccccdcdd117ccccc1002882005000000000000005ff000ff0ff000000ff0000f0ff000000000000f000ff0000ff000000
00766666101111011dcdddddddddddddddddcdd117ccccc1087777805500000000000055fffffff0ffffff00fffffff0ffffff00fffffff000ff0000ffffff00
07888888111717111d7dddddddddddddddddcdd117ccccc12877778255500000000005550fffff00fffffff0fffffff0fffffff00fffff0000ff0000fffffff0
788eeeee111199111dccdddddddddddddddccdd117ccccc182777728555500000000555500000000000000000000000000000000000000000000000000000000
68eeeeee011777101ddcccccccccccccccccddd117ddddc182277228555555555555555500000000000004004440444044404440444044000000400000000000
68888888011777101dddddddddddddddddddddd11cddddc128222282555555555555555500000000000040004400440004000400440040400000040000000000
688888880117771011dddddddddddddddddddd111dccccd108877880555555555555555500000000004400004040400004000400400044000000004000000000
688888881199d9900111111111111111111111100111111000288200555555555555555500000000040000004440444004000400444040400000004000000000
766666761777cd1001111111111111111111111001111110003bb300003bb300003bb30000000000400000000000000000000000000000000000004000000000
6282826177ccccd11d7777777777777777777cd11d777cd10b7777b00b7777b00b7777b000000002000000000000000000000000000000000000004004000000
6282e2617cccccd1177cccccccccccccccccccc1177cccc137733773377337733773377300000040000000000000000000000000000000000000002020400000
628222667ddddcd117ccccccccccccccccccccc117ccccc1b333777bb333777bb333777b00000200000000000000000000000000000000000000000200040000
62888866cddddcd117ddddddddddddddddddddc117ddddc1b337733bb337733bb337733b00000200000000000000000000000000000000000000000000020000
62822288dcccccd11cddddddddddddddddddddc11cddddc13b3333b33b3333b33b3333b300000200000000000000000000000000000000000000000000002000
6282e2221ddddd111dccccccccccccccccccccd11dccccd10bb77bb00bb77bb00bb77bb000000000000000000000000000000000000000000000000000000000
628288880111111001111111111111111111111001111110003bb300003bb300003bb30000020000000000000000000000000000000000000000000000000020
00425262000000030000000000000012223200000000000000030000830000000000426226460000030000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000d10000000000000000000000000000000000000000000000000000000000000000
0042525222320003000000000000125252625100000000000003001232000000000013625400001262c10000000000000000000000c000000000000000000000
0000000000c00000000000000000000000000000c000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
004252522333007300000000000042525262d0000000000000030042620000000000c20355000042523200000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000d10000000000000000000000000000000000000000000000000000000000000000
00425262c20000830000000000004252526200000000000000738013628000000000c30355000013235232000000000000000000000000000000000000b0b000
00000000000000c10000000000b0b000000000000000000000000000b0b000d10000000000000000000000000000000000000000000000000000000000000000
00425262c200004353630000000013235262c1000000000000000000030000000000007356000000004262000000000000000000000000000000000000000000
00000000000000c20000000000000000000000000000000000000000000000d10000000000000000000000000000000000000000000000000000000000000000
00425262c30000000000000000000000425253638000000000000031030000000000000000008300004262000000000000000000000000000000000000000000
00000000000012223200830000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00425262000000000000000000000000426200000000000000000000730000000000000000009300125262000000000000000000000000000000000000000000
00000000001252525222320000000000000000000000000000000000000000d10000000000000000000000000000000000000000000000000000000000000000
0042522363000000000000000000000042620000000000000000000000000000000000000000a3125252620000000000d1000000000000000000000000000000
00000000125252525252522222222263800000000000000000008057000000000000000000000000000000000000000000000000000000000000000000000000
00426200000000000000000000000000133300000000000000000000000000000000000000122252525233000000000000000000000000000000000000000000
00000080135252525252525223233300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00426200000000000000000000000000000000000000000000000000000000000000000000425252526200000000000000000000000000000000000000000000
00000000004252525252233300c20000000000000000005780000000000000000000000000000000000000000000000000000000000000000000000000000000
00423300000000000000000000000000000000007200000000000000000000000000000043232352526200000000000000000000000000000000000000000000
00000000c14252525233000000c30000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00730000000000000000002737373737373747126200000000000000000000000000000000000042526200000000000000000000000000000000000000000000
00000000125252526200000000000000000000000000000000008057000000000000000000000000000000000000000000000000000000000000000000000000
00c3000000000000000043535353535353222223330000000000000000000000717100000000c142526200000000000000000000000000000000000000000000
00000012525252523300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000004262000000000000000000000000000000000000001252526200000000000000000000000000000000000000000000
00008013525252620000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000001362000000000000000000000000000000000000004252526200000000000000000000000000000000000000000000
00000000132352620000000000000000000000000000000027374700000000000000000000000000000000000000000000000000000000000000000000000000
32000000000000000000000000000000000073000000000083000000000000000000000000432352526200000000000000000000000000000000000000000000
00000000000042620000c10000000000000000000000000012223200000000000000000000000000000000000000000000000000000000000000000000000000
62000000000000000000000000000000008071000000000093000000000000c10000000000000042526200000000000000000000000000000000000000000000
00000000830042523200c20000000000000000000000000042526200000000000000000000000000000000000000000000000000000000000000000000000000
5232000000000000000000c1000000000080710000000000a3000000122222320000000000000042526200000000000000000000000000000000000000000000
00000000930042525232c20000000000000000000000000013233300000000000000000000000000000000000000000000000000000000000000000000000000
5252320000830000000000c2000000c1000000000000435363000000425252620000000000000042526200000000000000000000000000000000000000000000
00000000a31252525252223200830000210000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
52525222222222222222536300000012320000000000000000000000425252620000000000000042526200000000000000000000000000000000000000000000
000000001252525252525252222222226300000000000000c1000000000000000000000000000000000000000000000000000000000000000000000000000000
52522323232323235233000000000013620000000000000000000000425252620000000000000042526200000000000000000083000000000000000000000000
000000004252525223232323232323330000000000000000c2000000000000000000000000000000000000000000000000000000000000000000000000000000
52330000000000007300000000000000730000000000000000000000135252330000000000000013526200000000000000000093000000000000000000000000
00000012525252330000000000000000000000000000000043630000000000000000000000000000000000000000000000000000000000000000000000000000
620000000000000000000000008300000000000000000000000000000013330000000000000000004262000000000000000000a3000000000000000000000000
00000042525262c20000002737373747000000000000000000000000000000d10000000000000000000000000000000000000000008300670000000000000000
62c10000000000000000000043536300000000000000000000000000000000000000800080000000426200000000000000000012320000000000000000000000
00000042522333c30000000000000000000000000000000000000000000000d10000000000000000000000000000000000000000009300123283000000000000
62c20000122232515151000000000000000000000000000000000000000000000080008000800000426200000000000000001252620000000000000000000000
00000042620000000000000000000000000000000000000000020000000000d1000000000000000000000000000000000000000000a312525232000000000000
52630000425262d0d0d0000000000000000000000000000000000000000000000080000000800000426200000000000000004252620000000000000000000000
00000013620083000000000000000000000000000000000000000000000000d10000000000000000000000000000000000000000001252232352320000000000
62000000425262000000000000000000000000000000000000000000000000000000800080000000133300000000000000004252620000000000000000000000
00000000135363000000800000000000000000000000000000000000000000d10000000000000000000000000000000000000000001333000013330000000000
6200000042523300000000000000000000000000000000000000000000000000000000800000000000000000000000c100004252523200000000000000000000
00000000000000000000002737373747000000000000000000c10000000000d10000000000000000000000000000000000000000000000d20000c30000000000
5232000013330000000000000000000000000000830000000000000000000000000000000000000000c100000000001200004252526200000000000000000000
00000000000000000000001222630000000000000000000000720000000000000000000000000000000000000000000000000000c10000000000000000000000
5262000000000000000000000000000000000000930000000000000000c10000000000000000000000c200000000125200004252526200000000008300000000
0000000000000000000012523300000000000000000000000003000000000000000000000000000000000000000000000000001232000064740000123200c100
526200830000000010000000c100000000000000a30000000000000000c20000000000830000000000c200000012525200004252526200000000122222320000
000000000000000000004262c200000000000000000000001262000000000000000000000000000000000000000000001000125252320065750012525232c200
525222222222222222222222222222222222222222222222222222222222222222222222222222222222222222525252000013525262c184c112525252330000
000000000000000000125262c2000000000000000000001252330000000000000000000000000000000000000000000012225252525222222222525252522232
__label__
00000000000000077777777777000000000000000000000000000000000000000000000000000000000000000000000000000000000006666666666600000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000666666666666000000000000000000000000
00000000000000000000000007777777777700000000000000000000000000000000000000000000000000000000666666666666000000000000000000000000
00000000000000000000000000000000000000000000777777777770000000000000000000000000000000000000000000000000000000000000000000000000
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
00000000000000000000000000000000000000000000000000000000000000000000000000000000000006666666666600000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000006666666666600000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000070700000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000f00070000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000004000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000004440400044404440444044400404404040444044400000000000000000000000000000000000000000000
00000000000000000000000000000000000000000004040400044004040440044000000404040400004000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000004440400040004440004040000000404040044004000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000004000444044404040444044400044404440444004000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000007777700777777007700400077777700077777007777770077777700000000000000000000000000000000000000
00000000000000000000000000000000000077777770777777707704000077777770777777707777777077777770000000000000000000000000000000000000
00000000000000000000000000000000000077000770770000007700000077000000770000000077000077000000000000000000000000000000000000000000
000000000000000000000000000000000000ff000000ffff0000ff000000ffff0000fffffff000ff0000ffff0000000000000000000000000000000000066666
000000000000000000000000000000000000ff000ff0ff000000ff0000f0ff000000000000f000ff0000ff000000000000000000000000000000000000000000
000000000000000000000000000000000000fffffff0ffffff00fffffff0ffffff00fffffff000ff0000ffffff00000000000000000000000000000000000000
0000000000000000000000000000000000000fffff00fffffff0fffffff0fffffff00fffff0000ff0000fffffff0000000000000000000000000000000000000
00000000006666666666600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000004004440444044404440444044000000400000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000040004400440004000400440040400000040000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000004400004040400004000400400044000000004000000000000000000000000000000000000000000000
00000000000000007777777777700000000000000000040000004440477777777777444040400000004000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000400000000000000000000000000000000000004000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000002000000000000000000000000000000000000004004000000000000000000000000000000000000000000
00000000000000000000000000000000000000000040000000000000000000000000000000000000002020400000000000000000000000000000000000000000
00000000000000000000000000000000000000000200000000000000000000000000000000000000000200040000000000000000000000000000000000000000
00000000000000000000000000000000000000000200000000000000000000000000000000000000000000020000000000000000000000000000000000000000
00000000000000000000000000000000000000000200000000000000000000000000000000000000000000002000000000000000000000000000000000000000
00000000000000000000000000000000000077777777777000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000020000000000000000000000000000000000000000000000000020000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000007777777777700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000077777777777000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000066666666666000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000066666666666000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000077777777777
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000555550000500555550000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000005500055005005505055000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000005505055005005550555000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000005500055005005505055000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000555550050000555550000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000007777777777700000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000007777777777700000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000077777777777700000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000077777777777700000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000005550555055005500505000005550505005505550055005505500000000000000000000000000000000000000
00000000000000000000000000000000000000005550505050505050505000000500505050505050500050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050555050505050555000000500555066666666666050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050505050505050005000000500505050505050005050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050505055505550555000000500505055005050550055005050000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005500055055505000000055505550555055505050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505050005000000050505000505050505050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505055005000000055005500550055005550000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505050005000000050505000505050500050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050550055505550000055505550505050505550000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000666666666660000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000007777777777700000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000006660066066000000666060600000660066606660066066006660666006606660666066600660000000000000000000000000
00000000000000000000000000006660606060600000606060600000606060600600606060606000606060600600606006006060000000000000000000000000
00000000000000000000000000006060606060600000660066600000606066600600606060606600666060600600666006006060000000000000000000000000
00000000000000000000000000006060606060600000606000600000606060600600606060606000600060600600606006006060000000000000000000000000
00000000000000000000000000006060660066600000666066600000606060600600660066606660600066000600606006006600000000000000000000000000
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
0000000000000000000000000008080804020000000200000000000202000000030303030303030300000002020000000303030303030303040404020202020200001313131302020200020202020202000013131313020204020202020202020000131313130004040202020202020200001313131300000002020202020202
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
000000242525222222252525260000000000000000000000002425263c000000000000000034353233000000000000002533000000313232322532323232323232253232323232323225323232323232322532323232323232253232323232320000000000000000000000000000000000000000000000000000000000000000
000000242525252525252525330000000000000000000000212525260000000000000000000000000000000000000000332c00000000003c00370000003800000037002c000000000037002c00000000003700000000000000370000000800000000000000000000000000000000000000000000000000000000000000000000
00003824252525252525323300000000000000000000001c2425252600000000000000000000001c0000000000000000002c00000020000000000000002000000000002c002000000000003c00200000000000000020000000000000002000000000000000000000000000000000000000000000000000000000000000000000
0000212525252532323300000000000000000000000000212525252523000000003800000000002c0000000000000000003c000000000000000000000000000b0000003c00000000000000000000000b0000000000000000000000000000000b0000000000000000000000000000000000000000000000000000000000000000
00212525252533002c0000000000000000000000000000242532323232353535353535353535353535361300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00242525253300002c00000000000000000000000000343233000000000015151500000000001515150000000000000000000000000000000c000000000000000000000000000c0000000000000000000000000000000c0000000000000000000000000000000000000000000000000000000000000000000000000000000000
00242525330000003c0000000000000000000000000015134513004500000d0d0d00000000000d0d0d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
002425330000000000000000000000000000000000000d0d5500005513000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000072737373740038000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0024262c0000000000000000000000000000000000380000550000550000001c000000000000000000000000000000003800000000000000000000000000000000001372737373737374000000003435222222222235353608000000000000130000000000000000000000000000000000000000000000000000000000000000
0024263c0000000000000000000000000000000000213536650000550000002c0000000038000000001200000000000039000000000000000000000000000000000000000021222300000000000000003132323233000000000000000000000e0000000000000000000000000000000000000000000000000000000000000000
0024330000000000000000000020000000000000003000000000135534353535353522353535353535230000000000003a000000000000000000000000000000000000000024252600000000000000000000002c0000000000381300000000000000000000000000000000000000000000000000000000000000000000000000
003045084244000000000000000000000000000000301c0000000055000000000000370000000000003136000000000023130000000000000000004500000000000000000031323300000000000000007500003c0000000000343535360000000000000000000000000000000000000000000000000000000000000000000000
003765006264000000000000000000000000000000302c00450000550015151508003c0015151508002c000000000000252300000000000000000065000000000000000008171717000000000000000020000000000000000000002c000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000031353665130055000d0d0d000000000d0d0d00002c000e0000000032330c000000000000000000000000000000000000000000000000000000000000000000000000000000002c000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000055000000000000000000000000003c000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000003c0000001d0000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000001c0000000000000000000045000055000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
000000001200000000000000002c0000000000000000002065131765000000000000001300000000000000000000000022230000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
00000000170000000000000034360000000000000000000000000000000000000000007273737373737374130000000032330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000002700000000001327000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000e00000000133000002123000037000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
00000000000038000000000000000000000000000000000000000000000000000000383000002426000000000000000022230021223536000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0000212235353535230000000000000000000000000000000000000000000000000039300000312522222300000000003233003133000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
002125330015151524230000000000000000000000000000000000381300000000003a3000000024252526000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
00242600000d0d0d2426000000000000000000000000000000000034222222222235353315121531322526000000000000000000000000000000000000000000000000000000000000000000000000000000000000080000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
00242600000027002426000000000000000000000000001c00001c0024253232330000000d0d0d00003133130000000000000072737373737373740000000000007273737373737374000000000000007273737373740000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0024261c000030003133000000000000000000000000002c46472c00243300000000002700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0024262c000030000000000000000000000000000000002c56572c21260000000038003008000000000000000000000000000000001c21230000000000000000000000002123000000000000000000000000002123000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0024252300003000003800000000000017170000000000212222222526001c003422222600000000000000000000000000000000002c24330000000000000000000000003133000000000000000000000000003133000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0024252600002422353600000000000000000000000000313225252525232c000024252642440000000000000000000000000000343533000000000000000e0000000000002c0000000000000e0000000000003c00000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0024252600212526000000000000000000000000000000000024323232322223002425265254000000000000000000000000000e00000000000000000000000000000000003c000000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
0024252600313226000000000000000000000000000000000030000000003126002425265254000072737400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
002425260000003000000000000000003800000000160000003000000000003700312526525400002700000000000000000000000000000000000000000000000000000000000b0000000000000000000000000000000000000000000000001d0000000000000000000000000000000000000000000000000000000000000000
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

