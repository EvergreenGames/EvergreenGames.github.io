pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- redshift
-- by lord snek

-- no ai was used in the creation of this mod
-- specific credits:
-- thanks to petra et al for evercore (the mod base)
-- some background tiles also taken from evercore
-- and the skeleton of a few levels was roughly based off the evercore default levels
-- credit to portal/caroline for some ideas
-- i'm not sure what but there's no way they didn't influence this
-- and thank you, for playing!

-- [initialization]
-- evercore v2.3.1

dialogueenabled=false
--controls whether the researchers chat in the final cutscene. disabled by default because it's rather slow and boring

function vector(x,y)
	return {x=x,y=y}
end

function rectangle(x,y,w,h)
	return {x=x,y=y,w=w,h=h}
end

-- global tables
objects,collected={},{}
-- global timers + extras
freeze,delay_restart,sfx_timer,music_timer,ui_timer,has_berry,real_shift,dialogue=0,0,0,0,-99,false,false,0
-- global camera values
draw_x,draw_y,cam_x,cam_y,cam_spdx,cam_spdy,cam_gain=0,0,0,0,0,0,0.25

-- [entry point]

function _init()
	frames,start_game_flash=0,0
	music(0,0,7)
	lvl_id=0
end

function begin_game()
	max_djump=0
	deaths,frames,seconds_f,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col=0,0,0,0,0,true,0,0,1
	music(1,0,7)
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
 if dialogue>0 then
  dialogue+=1
 end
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

	-- move camera to player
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
		?"lord snek",48,90,5
		?"original game by:",34,102,5
		?"maddy thorson",40,108,5
		?"noel berry",46,114,5

		-- particles
		foreach(particles,draw_particle)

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

	-- set cam draw position
	draw_x=round(cam_x)-64
	draw_y=round(cam_y)-64
	camera(draw_x,draw_y)

	-- draw bg terrain
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,4)
	
	-- set draw layering
	-- positive layers draw after player
	-- layer 0 draws before player, after terrain
	-- negative layers draw before terrain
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
	
	if (frames\5)%2==0 then
	 pal(12,13)
	 pal(14,6)
	elseif (frames\5)%2==1 then
	 pal(12,6)
	 pal(14,13)
	else
	 pal(12,6)
	 pal(14,6)
	end
	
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
	
	if dialogueenabled then
	if dialogue>50 then
		if dialogue<125 then
		 local title="woah, what happened?!"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<185 then
		 local title="it shifted"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,4
		elseif dialogue<245 then
		 local title="yeah, but where?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<305 then
		 local title="wherever that crystal"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),78,0)
		 ?title,64-#title*2,62,4
		 local title="set the target"
		 ?title,64-#title*2,70,4
		elseif dialogue<365 then
		 local title="back to its home planet?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,4
		elseif dialogue<420 then
		elseif dialogue<480 then
		 local title="do you think we could publish?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<520 then
		 local title="publish??"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,4
		elseif dialogue<580 then
		 local title="yeah, we've got some good data"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<680 then
		 local title="there are >20 chambers"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),86,0)
		 ?title,64-#title*2,62,3
		 local title="one of them is bound"
   ?title,64-#title*2,70,3
   local title="to be p<0.05"
		 ?title,64-#title*2,78,3
		elseif dialogue<720 then
		 local title="sir?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,4
		elseif dialogue<760 then
		 local title="yes?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<840 then
		 local title="you are an idiot"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,4
		elseif dialogue<940 then
		elseif dialogue<1000 then
		 local title="do you think it'll tell them?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
	 elseif dialogue<1080 then
	  local title=" about what we did to it?"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<1140 then
		 local title="i imagine that's how they knew"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),78,0)
		 ?title,64-#title*2,62,4
   local title=" to send the crystal"
   ?title,64-#title*2,70,4
		elseif dialogue<1240 then
	 elseif dialogue<1300 then
	  local title="are we screwed?"
	  rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		elseif dialogue<1380 then
		 local title="undoubtedly, sir"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,4
		elseif dialogue<1500 then
		 local title="fascinating"
		 rectfill(min(24,60-#title*2),58,max(104,68+#title*2),70,0)
		 ?title,64-#title*2,62,3
		else
		 if dialogue==1500 then
		  sfx"55"
		 end
		 camera()
			rectfill(32,2,96,31,0)
			spr(26,49,6)
			?"x"..two_digit_str(fruit_count).."/11",58,9,7
			draw_time(43,16)
			?"deaths:"..two_digit_str(deaths),48,24,7
			camera(draw_x,draw_y)
		end
	end
	else
	  if dialogue==45 then
	   sfx"55"
	  end
	  if dialogue>44 then
	   camera()
			 rectfill(32,2,96,39,0)
			 ?"escaped!",52,6,11
			 spr(26,49,14)
			 ?"x"..two_digit_str(fruit_count).."/11",58,17,7
			 draw_time(43,24)
			 ?"deaths:"..two_digit_str(deaths),48,32,7
			 camera(draw_x,draw_y)
			end
		end
	
	if ui_timer>=-30 then
		if ui_timer<0 then
			draw_ui()
		end
		ui_timer-=1
	end
	--pal(12,140,1)
	pal(11,139,1)
	cpu=stat(1)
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
	?two_digit_str(minutes\60)..":"..two_digit_str(minutes%60)..":"..two_digit_str(seconds_f\30).."."..two_digit_str(round(seconds_f%30*100/30)),x+1,y+1,7
end

function draw_ui()
	rectfill(24,58,104,70,0)
	local title=lvl_title or "chamber " .. lvl_id
	?title,64-#title*2,62,7
	draw_time(4,4)
end
-->8
-- [player class]

player={
	init=function(this)
		this.grace,this.jbuffer=0,0
		this.djump=max_djump
		this.canshift=true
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
		local jump,dash,shift=btn(🅾️) and not this.p_jump,btn(❎) and not this.p_dash,btn(4,1) and not this.p_shift
		this.p_jump,this.p_dash,this.p_shift=btn(🅾️),btn(❎),btn(4,1)

		-- jump buffer
		if jump then
			this.jbuffer=4
		elseif this.jbuffer>0 then
			this.jbuffer-=1
		end

		-- grace frames and dash restoration
		if on_ground then
			this.grace=6
			if (this.djump<max_djump or not this.canshift) and (not this.is_flag(0,1,5)) then
				if this.djump<max_djump and sfx_timer<1 then
				 psfx"54"
				end
				this.djump=max_djump
				if not this.shift then
				 this.canshift=true
				 psfx"54"
				end
			end
		elseif this.grace>0 then
			this.grace-=1
		end

		-- dash effect timer (for dash-triggered events, e.g., berry blocks)
		this.dash_effect_time-=1

			--todo: sfx ahhhhhhhhh
			if shift then
			 if real_shift then
			  time_ticking=false
			  dialogue=1
			  music(30,500,7)
			  destroy_object(this)
			  psfx"29"
			 elseif this.canshift then
					this.shift=init_object(shifter,this.x,this.y,28)
			 	this.canshift=false
			 	psfx"30"
				elseif this.shift then
					this.x=this.shift.x
					this.y=this.shift.y
					this.rem.x=0
					this.rem.y=0
					psfx"29"
					if this.spd.y<-2 and this.dash_effect_time<5 then
					 this.spd.y=-3
					end
					destroy_object(this.shift)
					this.shift = nil
				end
			end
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
		set_hair_color(this.djump, this.canshift)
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

function set_hair_color(djump, canshift)
	pal(8,djump==1 and 8 or djump==2 and 7+frames\3%2*4 or 12)
 pal(11,(canshift and not real_shift) and 11 or 13)
end

function draw_hair(obj)
	local last=vector(obj.x+(obj.flip.x and 6 or 2),obj.y+(btn(⬇️) and 4 or 3))
	for i,h in ipairs(obj.hair) do
		h.x+=(last.x-h.x)/1.5
		h.y+=(last.y+0.5-h.y)/1.5
		circfill(h.x,h.y,mid(4-i,1,2),8)
		last=h
	end
	spr(65,obj.x,obj.y-2,1,1,obj.flip.x,obj.flip.y)
end

function kill_player(obj)
	sfx_timer=12
	sfx"0"
	deaths+=1
	destroy_object(obj)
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
	 this.canshift=true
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
		this.canshift=true
		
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
				hit.spd.y=-3.2 
			else
				hit.move(this.x+this.dir*4-hit.x,0,1)
				hit.spd=vector(this.dir*3,-1.5)
			end
			hit.dash_time=0
			hit.dash_effect_time=0
			hit.djump=max_djump
			if not hit.shift then
			 hit.canshift=true
			end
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
				this.delay=60 -- how long it hides for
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
		if this.state~=2 then
			spr(this.state==1 and 26-this.delay/5 or 23,this.x,this.y)
		end
	end,
}

function break_fall_floor(obj)
	if obj and obj.state==0 then
		psfx"15"
		obj.state=1
		obj.delay=15 -- time until it falls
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

shifter={
 init=function(this)
  this.is_fruit=false
 end,
 update=function(this)
  if real_shift then
   destroy_object(this)
  end
 end,
 draw=function(this) --todo: make it look smoother to be alien, not stiffer!
  if frames%15==3 then
   this.spr=13
  elseif frames%15==7 then
   this.spr=14
  elseif frames%15==12 then
   this.spr=15
  elseif frames<3 then
   this.spr=28
  end
  draw_obj_sprite(this)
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
	is_fruit=true,
	init=function(this)
	 if lvl_id==2 then
	  this.x+=4
	 elseif lvl_id==3 then
	  this.x+=4
	 elseif lvl_id==6 then
	  this.x-=4
	 elseif lvl_id==10 then
	  this.x+=4
	 elseif lvl_id==16 then
	  this.x-=4
	 end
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
	is_fruit=true,
	init=function(this)
		this.start=this.y
		this.step=0.5
		this.sfx_delay=8
	end,
	update=function(this)
		-- fly away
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
		if not hit.shift then
		 hit.canshift=true
		end
		sfx_timer=20
		sfx"13"
		collected[this.id]=true
		init_object(lifeup,this.x,this.y)
		destroy_object(this)
		if time_ticking then
			fruit_count+=1
			has_berry=true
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
	is_fruit=true,
	init=function(this)
	 this.flash=0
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
			init_object(lifeup,this.x,this.y)
		 destroy_object(this)
		end
		this.hitbox=rectangle(0,0,16,16)
	end,
	draw=function(this)
	 this.flash+=0.5
		sspr(0,32,8,16,this.x,this.y)
		sspr(0,32,8,16,this.x+8,this.y,8,16,true,true)
	end
}

function init_fruit(this,ox,oy)
	sfx_timer=20
	sfx"16"
	init_object(fruit,this.x+ox,this.y+oy,26).id=this.id
	destroy_object(this)
end

key={
 init=function(this)
  if has_berry then
   destroy_object(this)
  end
 end,
	update=function(this)
		this.spr=flr(9.5+sin(frames/30))
		if frames==18 then -- if spr==10 and previous spr~=10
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
	is_fruit=true,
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
		-- screenwrap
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
		if lvl_id<2 then
			this.text="-- research log, day 1 --#we have one of their young#time to see what it can do!#are the legends true?#can it really shift?"
		elseif lvl_id==2 then 
		 this.text="seems the irb doesn't care#about the safety of alien#participants. we can put#dangerous stuff anywhere!"
		elseif lvl_id==3 then
		 this.text="-- research log, day 3 --#subject seems unmotivated#by earth food. i suppose#i'll leave it some berries#in case it changes its mind"
		elseif lvl_id==4 then
		 this.text="this little thing #is fascinating! it's like#as long as the chamber exit#is reachable it'll go for it#regardless of the danger.#i wonder if there's a limit.#can i make it do anything?#let's find out!"
		elseif lvl_id==5 then
		 this.text="-- research log, day 5 --#different materials seem to#affect subject differently.#i'm unsure why this matters."
		elseif lvl_id==8 then
		 this.text="it's a good thing it doesn't#know how to read english or#i'd have to stop leaving my#notes where it can see them"
		elseif lvl_id==12 then
		 this.text="how does it do that? i'm not#even intentionally making#chambers for it to beat#it just shifts and boom!#highly fascinating"
		elseif lvl_id==13 then
		 this.text="-- research log --#we found an alien crystal#near the impact crater.#purpose unknown.#do the aliens use this?#a fascinating experiment!"
		elseif lvl_id==14 then
		 this.text="this one isn't for science#i'm just bored and it's fun"
		else
		 this.text="we found another crystal#on the road outside the lab#purpose unknown#can the subject interact#with this crystal as well?"
		end
		this.hitbox.x+=4
		this.layer=4
	end,
	draw=function(this)
	 if fruit_count>0 and lvl_id==3 then
	  this.text="-- research log, day 3 --#subject seems interested in#'collecting' strawberries.#a fascinating finding!"
		end
		if this.player_here() then
			if lvl_id==4 or lvl_id==12 then
			 for i,s in ipairs(split(this.text,"#")) do
				 camera()
				 rectfill(7,7*i+54,120,7*i+6+54,7)
				 ?s,64-#s*2,7*i+55,0
				 camera(draw_x,draw_y)
			 end
			else
			 for i,s in ipairs(split(this.text,"#")) do
				 camera()
				 rectfill(7,7*i,120,7*i+6,7)
				 ?s,64-#s*2,7*i+1,0
				 if lvl_id<2 then
				  ?"shift",80, 36, 8
				 end
				 camera(draw_x,draw_y)
			 end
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
		this.spd.y=-1.5
		if max_djump>0 then
		 destroy_object(this)
		end
	end,
	update=function(this)
		this.spd.y=appr(this.spd.y,0,0.5)
		local hit=this.player_here()
		if this.spd.y==0 and hit then
			--music_timer=45
			--sfx"51"
			freeze=10
			destroy_object(this)
			max_djump=1
			hit.djump=1
		end
	end,
	draw=function(this)
		draw_obj_sprite(this)
		for i=0,0.875,0.125 do
			circfill(this.x+4+cos(frames/30+i)*8,this.y+4+sin(frames/30+i)*8,1,7)
		end
	end
}

orb2={
	init=function(this)
		this.spd.y=-1.5
	end,
	update=function(this)
		this.spd.y=appr(this.spd.y,0,0.5)
		local hit=this.player_here()
		if this.spd.y==0 and hit then
			--music_timer=45
			--sfx"51"
			freeze=10
			destroy_object(this)
			real_shift=true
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
			?"x"..two_digit_str(fruit_count).."/11",64,9,7
			draw_time(43,16)
			?"deaths:"..two_digit_str(deaths),48,24,7
			camera(draw_x,draw_y)
		end
	end
}

-- [object class]

function init_object(type,x,y,tile)
	-- generate and check berry id
	local id=x..":"..y..":"..lvl_id
	if type.is_fruit and collected[id] then
		return
	end

	local obj={
		type=type,
		collideable=true,
		-- collides=false,
		spr=tile,
		flip=vector(),
		x=x,
		y=y,
		hitbox=rectangle(0,0,8,8),
		spd=vector(0,0),
		rem=vector(0,0),
		layer=0,
		id=id,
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

	-- returns first object of type colliding with obj
	function obj.check(type,ox,oy)
		for other in all(objects) do
			if other and other.type==type and other~=obj and obj.objcollide(other,ox,oy) then
				return other
			end
		end
	end
	
	-- returns all objects of type colliding with obj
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
						obj.spd[axis],obj.rem[axis]=axis=="x" and 0.4 or 0,0
						break
					end
				end
				movamt=obj[axis]-p -- save how many px moved to use later for solids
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

	-- clamp camera to level boundaries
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
	has_berry=false

	-- check for music trigger
	if music_switches[next_lvl] then
		music(music_switches[next_lvl],500,7)
	end

	load_level(next_lvl)
end

function load_level(id)
	has_dashed,has_key= false

	-- remove existing objects
	foreach(objects,destroy_object)

	-- reset camera speed
	cam_spdx,cam_spdy=0,0

	local diff_level=lvl_id~=id

	-- set level index
	lvl_id=id

	-- set level globals
	local tbl=split(levels[lvl_id])
	for i=1,4 do
		_ENV[split"lvl_x,lvl_y,lvl_w,lvl_h"[i]]=tbl[i]*16
	end
	lvl_title=tbl[5]
	lvl_pw,lvl_ph=lvl_w*8,lvl_h*8

	-- level title setup
	ui_timer=5

	-- reload map
	if diff_level then
		reload()
		-- check for mapdata strings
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

-- replace mapdata with hex
function replace_mapdata(x,y,w,h,data)
	for i=1,#data,2 do
		mset(x+i\2%w,y+i\2\w,"0x"..sub(data,i,i+1))
	end
end
-->8
-- [metadata]

--@begin
-- level table
-- "x,y,w,h,title"
levels={
	"0,0,1,1",
	"1,0,1,1",
	"0,1,1,1",
	"2,0,1,1",
	"7,1,1,1",
	"6,1,1,1",
	"5,0,1,1",
	"4,0,1,1, old site",
	"3,0,1,1",
	"3,1,1,1",
	"2,1,1,1",
	"4,1,1,1",
	"5,1,1,1",--gem
	"6,0,1,1",
	"7,0,1,1",
	"1,1,1,1", 
	"0,2,1,1",
	"2,2,1,1", 
	"1,2,1,1",
	"3,2,1,1",
	"4,2,1,1",
}

-- mapdata string table
-- assigned levels will load from here instead of the map
mapdata={
	[100]="00000000000000000000000000000000000000000000000000000000000000000000000000003a00000000000000000000000000000010000039000000000000000000003a00280000380000000000000000000028672800001000390000000000000000283828760028672800000000000000002a28282123283829000000000000006838282125252328393a0000000000002a28212548252523283868000058586828292425252525261028286800281028380031322525482629002a2800002a28393f2123242532332000002800000021222225263133212223283928670100312525482522222525252310382821222324252525252525482525222223"
}

-- list of music switch triggers
-- assigned levels will start the tracks set here
music_switches={
	--[2]=20,
	--[3]=30
}

--@end

-- tiles stack
-- assigned objects will spawn from tiles set here
tiles={}
foreach(split([[
1,player_spawn
8,key
11,platform
12,platform
18,spring
19,spring
20,chest
21,orb2
22,balloon
23,fall_floor
26,fruit
28,shifter
45,fly_fruit
64,fake_wall
86,message
96,big_chest
102,orb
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

-- copy mapdata string to clipboard
function get_mapdata(x,y,w,h)
	local reserve=""
	for i=0,w*h-1 do
		reserve..=num2hex(mget(x+i%w,y+i\w))
	end
	printh(reserve,"@clip")
end

-- convert mapdata to memory data
function num2hex(v)
	return sub(tostr(v,true),5,6)
end
__gfx__
000000000000000000000000088888800000000000000000000000000000000000aaaaa0000aaa000000a0000007707770077700003333000022220000222200
000000000888888008888880888888880888888008888800000000000888888000a000a0000a0a000000a0000777777677777770033332200222222002222230
000000008888888888888888888333388888888888888880088888808882323800a909a0000a0a000000a0007766666667767777333322222222222222222333
0000000088833338888333388832323888833338833338808888888888333338009aaa900009a9000000a0007677766676666677333222222222222222222333
00000000883232388832323808333300883232388323238088833338883333380000a0000000a0000000a0000000000000000000332222222222223222223333
00000000083333000833330000dddd0008333300003333808833333808dddd800099a0000009a0000000a0000000000000000000322222222222233322233333
0000000000dddd0000dddd000700007007dddd0000dddd700832323000dddd000009a0000000a0000000a0000000000000000000022222200222333002333330
000000000070070000700070000000000000070000007000077ddd700070070000aaa0000009a0000000a0000000000000000000002222000022230000333300
555555550000000000000000000000000000000000777700008888004999999449999994499909940300b0b06665666500333300000000000000000070000000
55555555000000000000000000000000000000000700007008888880911111199111411991140919003b33006765676503333220007700000770070007000007
550000550000000000000000000000000aaaaaa07077000708788880911111199111911949400419028888206770677033333322007770700777000000000000
55000055007000700499994000000000a998888a7077330708888880911111199494041900000044089888800700070033333322077777700770000000000000
55000055007000700050050000000000a988888a7003330708888880911111199114094994000000088889800700070033333222077777700000700000000000
55000055067706770005500000000000aaaaaaaa7003330708888880911111199111911991400499088988800000000032332222077777700000077000000000
55555555567656760050050000000000a980088a0700007000888800911111199114111991404119028888200000000002222220070777000007077007000070
55555555566656660005500004999940a988888a0077770000000000499999944999999444004994002882000000000000222200000000007000000000000000
5aaaaaa55aaaa55aa55aa55aa55aaaa0a5d5e565c565e565c565edaa5aaaaaa05555555555555555555555555500000007777770000000000000000000000000
aa6556aaaaaa55aa55aa55aa55aaaaaa55d65e565c565e565c565da5aaa5aaaa5555555555555550055555556670000077777777000777770000000000000000
a6d66d6aaaddddddddddddddddddddaa5ad565e565c565e565c56d55aaddddaa5555555555555500005555556777700077777777007766700000000000000000
a56dd65aaadc565e565c565e565c5daaaadc565e565c565e565c5d5aaadc5daa5555555555555000000555556660000077773377076777000000000000000000
a56dd65aa5d5c565e565c565e565cdaaa5d5c565e565c565e565cdaaa5d5cdaa5555555555550000000055555500000077773377077660000777770000000000
a6d66d6a55d65c565e565c565e565da555d65c565e565c565e565da555d65da55555555555500000000005556670000073773337077770000777767007700000
aa6556aa5ad565c565e565c565e56d555ad565c565e565c565e56d555ad56d55555555555500000000000055677770007333bb37070000000700007707777770
5aaaaaa5aade565c565e565c565e5d5aaade565c565e565c565e5d5aaade5d5a555555555000000000000005666000000333bb30000000000000000000077777
a5d5edaaa5d5e565c565e565c565edaa5aaaa55aa55aa55aa55aaaa0a5d5edaa5555555550000000000000050000066603333330000000000000000000000000
55d65da555d65e565c565e565c565da5aaaa55aa55aa55aa55aaaaaa55d65da55055555555000000000000550007777603b33330000000000088088000000000
5ad56d555ad565e565c565e565c56d55aaddddddddddddddddddddaa5ad56d555555005555500000000005550000076603333330000000000088888000000030
aadc5d5aaadc565e565c565e565c5d5aaadc565e565c565e565c5daaaadc5d5a555500555555000000005555000000550333b3300000000000082800000000b0
a5d5cdaaaad5c565e565c565e565cdaaaad5c565e565c565e565cdaaaad5cdaa55555555555550000005555500000666003333000000b0000088888000000b30
55d65da5aaddddddddddddddddddddaaaaddddddddddddddddddddaaaaddddaa5505555555555500005555550007777600044000000b00000088388003000b00
5ad56d55aaaaaa55aa55aa555aa55aaaaaaaaa55aa55aa55aa55aaaaaaaa5aaa5555555555555550055555550000076600044000030b00300000b00000b0b300
aade5d5a0aaaa55aa55aa55aaa55aaa50aaaa55aa55aa55aa55aaaa50aaaaaa55555555555555555555555550000005500999900030330300000b00000303300
5aaaa55a00b000b05aaaa55aa55aa55a7777777007777770ffffffffffffffffc565e565000000000000000000000000000b000b000000000000000000000000
aa5a55aa0b0b0b0baaaa55aa55aa55aa0000777770007777f44994444d77244f5c56565600000000000000000000000000b0b0b0b00000000000000000000000
a5dddddd0b000b00aaddddddddddddddccc7770770c77707f88999444767744f65c5666500000000000000000000000000b000b0000000000000000000000000
aadc565e00b000b0aad6565d5656565dcc777c0770777c07888499444666744f565c565e00000000000000000000000000b060b0000000000000000000000000
a5d5c5650b000b00a5d56565d56565650777000777770007884444744677644fe565c56500000000000000000000000000b606b0000000000000000000000000
55d65c560bbbbbb055d656565d5656567770000777700007f44447b74767744f56665c5600000000000000000000000000d00060000000000000000000000000
5ad565c500bbbb005ad5656565d56565000c000770000c07f44476676444444f656565c50000000000000000000000000d00000c000000000000000000000000
aade565c000bb000aadd5656565d56560000000770000007f44776767444444f565e565c000000000000000000000000d000000c000000000000000000000000
aad65e56a66aa66a700000006565d5650000000770000007f44467674444444f0000000000000000000000000000000c0000000c000600000000000000000000
5ad565e566aa66aa7000000c56565d560000000770cc0007f44447744444444f000000000000000000000000000000d000000000c060d0000000000000000000
55dc565edddddddd70000000656565d50000000770cc0007ffffffffffffffff00000000000000000000000000000c00000000000d000d000000000000000000
a5d5c565565c565e70c000005656565d00000c0770000c07000000555500000000000000000000000000000000000c0000000000000000000000000000000000
aad65c56e565c56570000000d5656565000000077000000700000555555000005555555522222200222220022222200022222003300330333003333300333330
a5dddddd5e565c56700000005d5656560000000770c0000700005505505500005555555522222220222222022222220222223303300330333303333330333333
aa5a55aa65e565c57000000065d56565000000077000000700055005500550005555555522000220220000022000220220000003300330033003300000003300
5aaaa55a565e565c70000000565d5656000000077000c00700550005500055005555555522222200222200022000220222333303333330033003333000003300
00000000a66aaaa07000000000000000000000077000000700777700500000000000000522000220220000022000220000000303300330033003300000003300
00aaaaaa66aaaaaa700000000000000000000007700c000707000070550000000000005522000220222220022222220233333303300330333003300000003300
0a999999ddddddaa700000000000c000000000077000000770770007555000000000055522000220222222022222200033333003300330333303300000003300
a99aaaaa565c5daa7000000cc0000000000000077000cc0770778807555500000000555500000000000000000000000000000000000000000000000000000000
a9aaaaaae565cdaa7000000cc0000000000c00077000cc077008880755555555555555550000000000000c000000000000000000000000000000c00000000000
a99999995e565da570c00000000000000000000770c00007700888075555555555555555000000000000c00000000000000000000000000000000c0000000000
a999999965e56d55700000000000000000000007700000070700007055555555555555550000000000cc00000000000000000000000000000000000000000000
a9999999565e5d5a07777777777777777777777007777770007777005555555555555555000000000c0000000000000000000000000000000000000000000000
aaaaaaaa5aaaa66a07777777777777777777777007777770004bbb00004b000000400bbb00000000c00000000000000000000000000000000000000000000000
a49494a1aaaa66aa70007770000077700000777770007777004bbbbb004bb000004bbbbb00000001000000000000000000000000000000000000000000000000
a494a4a1aadddddd70c777ccccc777ccccc7770770c7770704200bbb042bbbbb042bbb00000000c0000000000000000000000000000000000000000010000000
a49444aaaadc565e70777ccccc777ccccc777c0770777c07040000000400bbb004000000000001000000000000000000000000000000000000000001000c0000
a49999aaa5d5c5657777000007770000077700077777000704000000040000000400000000000100000000000000000000000000000000000000000000010000
a494449955d65c5677700000777000007770000777700c0742000000420000004200000000000100000000000000000000000000000000000000000000001000
a494a4445ad565c57000000000000000000000077000000740000000400000004000000000000000000000000000000000000000000000000000000000000000
a4949999aade565c0777777777777777777777700777777040000000400000004000000000010000000000000000000000000000000000000000000000000010
525252523300930000a3828292a3425262a38292132323232323425262425252920000b342525262135252525233425200b31352525252525262132323235252
52525262135252525252523342525252000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
5252233392a3839200828282829242526282920000a28282828242526242525200a300b34252525232425252621252520000b31323525252525232b200b34252
52525252324252525252624323528452000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
526202b1a383829200a282828211425233920000000000a20101425262135252a38292b342525252624252526213232300000092b3425252522362b2a1b34223
52525252624252525252522232425252000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
5262b1a3828282828282828292125252920000000000000092a2428452321323828392b3425252523342525252222222930000a3b3132352627273b200b37322
52525252621352525252525262135252000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
5233008601928282a28592a293425252000000001111110000a3425284522222828292b34223233343232323525252528382838200b1b142334232b200b31252
52522323236342525252522333821323000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
62b200a29200a2a200000000a2425252000000b312223200a382132352232323828292b37392a28292a2828213525252018201820000b373125262b200b31352
52628282838213232323338282828382000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
62b2000011111100000000000013232311111111425262a38282838273020212828282820193a3920000008283425252828283000000b312525233b20000a342
233382828282838292a2828383828382000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
33b2000043226311111716000000000053222232425262820182828212223213a283828292000000000000a2a2135252838282000000b342526200000000a213
828282838282920000000000a2828282000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000007312226313330000000000a313233342526282828282921352845300828292001100000000000000724252a28592000000b34252620000000000a2
8283828282920000000000000000a283000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000042620200000000c293a382019200132333920000a2000013520200a28292007200100000000000423242009200000000b31323330000000093a3
82838200000000000000000000000082000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000004262000000d3e3c38283829200000000000000000000000013120000a20000135353536300000042624211110000000000000000000000008282
828292000000000000000000000000a2000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000c200000042620000001715151515920000001111000000000000000012520000000000000000000000000042621322320000000000000000000000a38283
82920000006474000000510000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00f3c3d310e34262000000132323235200001000123200000000111111114252111100000000000000000000934284225262000000000000000000a382828282
00000000006575001222222232000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00122232123242621100009200a28242222232114262000011111222222252522232000011110000001100a20113238452620000100000a38282828282828382
00000000122222222222222222222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
004252621333425232b2000000a1004252526212846211111222525252525252526293a312329300a37276858282831352332222327686828282838282828282
00001000135252525252525252525252000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
004252523212525262b200000000004252526242525222225252525252525252526292a242629200a203828382828282621252526292a2828282828283828282
22222222324252525252525252525252000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__label__
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000070000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000660000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000667000000000000000000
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
00000000000000000000000000000000000006000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
00000000000660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000b000b000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000b0b0b0b00000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000b000b0000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000b060b0000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000b606b0000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000d00060000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000d00000c000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000d000000c000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000c0007700c000600000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000d000077000c060d0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000c00000000000d000d000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000c0000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000022222200222220022222200022222003300330333003333300333330000000000000000000000000000000000000
00000000000000000000000000000000000022222220222222022222720222223303300330333303333330333333000000000000000000000000000000000000
00000000000000000000000000000000000022000220220000022000220220000003300330033003300000003300000000000000000000000000000000000000
00000000000000000000000000000000000022222200222200022000220222333303333330033003333000003300000000000000000000000000000000000000
00000000000000000000000000000000000022000220220000022000220000000303300330033003300000003300000000000000000000000000000000000000
00000000000000000000000000000000000022000220222220022222220233333303300330333003300000003300000000000000000000000000000000000000
00000000000000000000000000000000000022000220222222022222200033333003300330333303300000003300000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000600000000000000000000c000000000000000000000000000000c00000000070000006000000000000000060000000000000
000000000000000000000000000000000000000000000000c00000000000000000000000000000000c0000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000cc00000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000c0000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000c00000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000c0000000000000000000000000000000000000000010000000000000000000000000000000000000000000
000000000000000000000000000000000000000001000000000000000000000000000000000000000001000c0000000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000010000000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000001000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000010000000000000000000000000000000000000000000000000010000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000770000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000770000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000600000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000555550000500555550000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000005500055005005505055000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000005505055005005550555000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000005500055005005505055000000000000000000000000000000000000000000000060000000
00000000000000000000000000000000000000000000000000000000555550050000555550000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000700000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000050000550555055000000055055005550505000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000050005050505050500000500050505000505000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000050005050550050500000555050505500550000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000050005050505050500000005050505000505000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000055505500505055500000550050505550505000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000550555055500550555055005550500000000550555055505550000057505050000000000000000000000000000000
00000000000000000000000000000000005050505005005000050050505050500000005000505055505000000050505050050000000000000000000000000000
00000000000000000000000000000000005050550005005000050050505550500000005000555050505500000055005550000000000000000000000000000000
00000000000000000000000000000000005050505005005050050050505050500000005050505050505000000050500050050000000000000000000000000000
00000000000000000000000000000000005500505055505550555050505050555000005550505050505550000055505550000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000005550555055005500505000005550505005505550055005505500000000000000000000000000000000000000
00000000000000000000000000000000000000005550505050505050505000000500505050505050500050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050557050505050555000000500555050505500555050505050000000000000000000000000000000000000
60000000000000000000000000000000000000005050505050505050005000000500505050505050005050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050505055505550555000000500505055005050550055005050000000000000000000000000000000000000
00000000000660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000660000000000000000000000000000000005500055055505000000055505550555055505050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505050005000000050505000505050505050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505055005000000055005500550055005550000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505050005000000050505000505050500050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050550055505550000055505550505050505550000000000000000000000000000000000000000000
00000000000000000000000000000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000066000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000066000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000070000000000000000000

__gff__
0000000000000000000000000000000004020000000000000000000200000000030303030303030304040402020000000303030303030303040404020202020200000303131302020300020202020202002313031313020204020202020202020023131313130004040202020202020200231313131300000002020202020202
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
252638582800000000003900312525252526312525252600000000000024252532323232323232322526003a67583a243232323232323225262900002a24252525252525323232323338290000000024002a2924262b002a313232323232323225252525252525252525262b003b2425252525252525252628282828293b2425
25332a2829003a0039003800002425252532363125252600000000001124252500000000000000002426002a2828282429290000002a2a24262900002a31252525252533212236382829000000000024002a2924262b00002a28292a2828400025253232322525252525262b003b24252525252525252526292a2829003b2425
33290028393a1058103a2839392425252621222331323300000039002125252500464700010000002426676828386724000011110000002426290000002a313225252620243328280000000000003a24002a2924262b00000000003a2828500025332828282425252525262b003b31253248323232252526393a102900112425
286768283828282828282838282425253324252522222311003a2800242525320056570021230000242628292a282824003a21232b0001242629000000000000252526273728282900000000003a2924002a292426111100000000212222222226282838293132323232332b00002a31233738282931323329002a003b343225
38292a28290029292a2a2a28102425253432323225252523682828392425332122222235323300002426000000282831002a31252222223233290000000000002525333028382800000000003a1039243e2c2c244822232b000000242525252526290000001b1b1b1b1b1b000000000026282900001b1b1b00000000001b1b31
29000028000000000000002a6724252500003a28242525262828282831332125252533000000000024260000002a2a293a2a283132323328290000000000000025332037282829000000003a29002a24233c3c313232332b003b343225252525263900000000000000000000000000002629000000000000000000003a28001b
22222223000000000000003a29242525001a002a3132323328382900003b2448252600000000000024260000000000002a675828282838280000003939000000263436283828390000002a282900002425222223201b1b0000001b1b242525252628000000111111000000464700001426110000000000000000002a10283900
253232330000000000002a2839244825000000002a28282828280000003b3132323300000000000024261100000000003a285829002a282900002a1028003a0033283828290000000046472839000024252525261b0000000000000024252525262839003b3435362b3a3956573a212225233900001111111100003a28282828
33000000000000000000003435322548000000002a3828102829000000001b1b1b1b000000111111242523000000000028292a29003a283900000029282829002838292a390000000056572a283900312525252611000000000000002425252533382900000000003b34353535353232323328676821222223111100002a2828
0000000039003a004647003a676824250000000000002a282900000000464700000000003a212236244826000000002c29000000000000000000000028280000282829002a3900002122222222222222252525262711110000000000313232322828000000110000002a392a10390021002a29002a3125253321231100002a28
0000003a2828383956573a2838282425000000000011110000000000005657001111000028313334323233000000003c3d143e0000000000000058682829121228290000002a212225252525252525253232323324222339000000002a2828282829000000271100002a38282908002411000000003b2433273125231100002a
0000002838282821222223002a2824250000003a2821230000000011212222222223003a283828290000000000002122223621230000000000002a293a2821220000000000002425252525252525252522222222252526103900000000292838280000000024232b002a28290000003123390000003b30212523313236000000
00013a2123282a31322533000000242500012a282824260000000021252525252526682838283839000000000000242533212526000000000039003a382824250000000100212525482525252525252525252525253233292a39010000002a282a0000000024262b0000000000003a2126280000001130242525222223390000
2222222526290021233720212222252522222328382426000000002425252525252629002a282839111100000011242522252533111111113a282828282824252222222222482525252525252525252525252525262122222222222300003a28000000000024262b000000112122222526103901002030312525252526280011
25482525252223242522224825254825252533282824261111111124252525252526675868292a3921230000002125252532332734222223283829002a282425252525252525252525252525252525252525252533242525252525263a392828000001000024262b00003a212525252525222222222331232425252526283921
2525252548252624252525252525252525263a29282425222222222525252525252628282900002a2426000000242525262122252324252628290008002a24252525252548252525252525252525252525252526212525252525252523283828397151515125262b002a38242525252525252525252523302425252526282824
2525330000003b313232323324252624252525252525262425323310282828292600000024262b000000002a38290000002a242525252600000000002a28292a32323225252525263125260000000000002a2828293b24252525252620242525252525263125323300002a283125252525262b00000000242525252525253324
25262829000000003a283821252526243232252525253331333828292a2828672639000024262b003a39393a2839003a1a00313232323311002a393a2828292a1b1b1b31323232323624260000000011003928283a3b3132323232323624252532323232363729000000002a3924482525262b00000000313232323232332024
323310390000002a2828282425252624282931323233202728292a000011111126281a0024262b003a2828281028283800001b1b1b1b1b202b0028293a28292a4647001b1b1b1b1b1b31263939002a210028101028001b1b1b1b1b1b1b24252528292a2a29290000000000002a24252525262b000000391b1b1b1b1b1b1b1b24
2222231029000000002829242525262428001b1b1b1b342667000000112122222638390024262b003a29002a2829002a000000000000001b000028382829002a565700013d000000003b3028283a2824002a67682900000000000000393132322900000000000000000000000031323225261100002a10390000000000000024
2525262800000000002a002425252624291a000000002a3729000000214832322628390031262b3a3800000028291111003e000000000000003a28283900002a51515151612b3a39003b37283828282411111111000000000000002a101b1b1b001a00111100000000000000002a283832332739003a29000000001100000024
2525262800001111000000242525263129001111111100290000000024262c002628282927372b2a2839013a290021222222231111113b21222222232867682848484848262b2a0039001b2a29002a242222222300000000000000002800000000001121230000001111000000002828222226282838290000003b2700000024
252526290000212367586824252525223d3f2135362700000000000024263c3a262828392422233435353536000024322525252222233b24323232332900002a48254848262b002a2900000000002a3125252533000000000046470028396600676821482600000021230000003a2122323233382828290000003b3067586824
252526110000242629002a24253232253535332900245161000000002425363826292a1024252522263a29000000372032323232323236371b1b1b1b000000003232484826111111000000002a393a2825252600000000000056573a282122232222323233000000242600000028312500002a284647000000003b3029002a24
252525231111242600000024261a0031281028290024252600000000312610283300002a3132252526290000000027201b1b1b1b1b1b1b1b0000003a0000000035363132323535362b00002a28292a28252526000000003b21222222233132333233282829000000242600002a102824000000295657000000003b3011000024
2525323334353233000000243300002128292a0000242526000000002a30282800000000000031323300000000002422002c00000000000000000028290000212222222222232b000000003a28000071253233000000003b242525252522222228281028000000003133000000292a24515151515151612b00003b2423000024
323329000000000000003a371b0000242a000000002432330000000000301028000000000000000000001111111124323d3c3f01002122232b003a28003b21252525252525262b0000002a3829001424333828290000003b242525252525252528382829000000000000000000000024252525252532332b00003b3133000024
10290046470000000000001b000000240001000000371b1b00003a39112423280000000000000000000021353535332922222222232425262b002a28003b24252525252525262b08003a102971516131282828390000003b24252525252525252828103900000000111111111111112425252525332800000000001b1b000031
10010056570000003e0000000000002411273900001b000000002a28212525230000000000000000000037290000000025252525262425262b003a28393b24252548254825262b0011002a3924252522282838290001003b31323232252525252829002a390000012122222236212331252525332a2900010000003a39000000
22222222222311112123000000003a24363038390000003a3a3a2810242525251111000000110000110000000000000025252525262425262b000028003b24252525252525262b2a272b2838242525253828293a282122222222222331252525222222222223342225252533212525222525262b000021222223003a39000000
25252525252523214826000000102824222629290000002a28387151482525252223000000270000270000000012121225252525332425332b003a28393b24254825252525262b2a302b28282425252528282828283132252525252523242525252525252525362425252634252525252525262b000031252526002a293b7151
25254825252526242526000068282824482600000000003a282824252525252525266758683000003000000000212222252525262125262122222222222225252525252525262b2a302b29292425252528283828283828242525252526242525252525252526212525252523242525252525262b00002a242526002a293b2425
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
0110002013633000001262300000176330000016623000001762000600176200060017620000000000000000136330000012623000001763300000166230000017620006000c6330c62306620000000000000000
1720000014060000001305000000140601305011050000001506014050130500f0500e0600c050090500000014050130501105000000130520000014052000001805218052180421804218032000001803300000
17100000130501405017050000001a050000001705000000130500000013050000001305000000000000000013050140501705000000140500000011050000001106013050110500c0500a0500a0500000000000
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
00030000096450e655066550a6550d6550565511655076550c655046550965511645086350d615006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
17100000130501405017050000001a0500000013050110500e05000000110500000013050000000000000000130501405017050000001a0500000013050110501305000000140500000013050130400000000000
1710002017050000001305000000170500000013050000001705018050190501805017050000001305000000170500000013050000001705000000130500000017050180501a0501805017050000001405000000
1710000011050000000e05000000000000000000000000000000000000140500000011050000000e050110500e05000000140500000011050000000e05000000140500000011050000000e050110500e05000000
0110002017623006030000300003176230000300003000031763300000000000000017623176231762314623176230000000000000001f6230000000000000001462300003146230000313633000000000000000
011000201765300000000000000017623000031762300003176230000014613000000000000000000000000017653000000000000000176230000317623000031762300000146130000000000000000000000000
17100020140501305014050130501405013050140501305000000000000e050000001105000000000000000014050130501405013050140501305014050130500000000000170500000014050000001305000000
000600001877035770357703576035750357403573035720357103570000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
17100020170300000013030140301303000000170300000017050000001305014050130500000017050000001a06000000170601806017060000001d0600000020070180001d0701f0701d070000002305000000
1710002020052200520000220052200520000223052230521f0521f05200000000001a0531f05320053000002005220052000001f0521f0520000020052200522305223052230522305200000000000000000000
011000201765000000000001765000000000001765316653146530000000000000000000000000000000000017650000000000017650000000000017653000001765300003146530000013653000000000000000
1710002020052200520000220052200520000223052230521f063180001d063180001a0630000000000000001a052000021805200002170520000214052000021305213052130521305200000000000000000000
171000201705000000140500000017050000001a0500000017050000000000000000140500000000000000001705000000140500000017050000001a050000001705000000170500000017050000001705000000
450600001d0501f050210500a5000a50011500115000a5000a5000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
45060000210501f0501d0500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
03 0b0a5644
01 0c144c44
00 11144c44
00 12144c44
00 12145244
00 13154c44
00 18144c44
00 191a5244
00 191a4344
00 1b1a4344
02 1c0a5a44
00 18595a44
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

