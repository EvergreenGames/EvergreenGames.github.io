pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- neverred V2.0 BY PETTHEPETRA
-- THANK YOU FOR PLAYING♥

function vector(x,y)
	return {x=x,y=y}
end

function rectangle(x,y,w,h)
	return {x=x,y=y,w=w,h=h}
end

-- global tables
objects,collected={},{}
-- global timers
freeze,corrupt,delay_restart,sfx_timer,music_timer,ui_timer=0,0,0,0,0,0

-- metroidvania
spawn_pos=vector(60,0)
spawn_spd=vector(0,4)
spawn_diving=true

abilities={
	jump=false,
	walljump=false,
	dash=false,
	dive=false,
	grapple=false,
}

pickups={
	[123]="jump",
	[124]="walljump",
	[125]="dash",
	[126]="dive",
	[127]="grapple",
}

-- [entry point]

function _init()
	poke(0x5f37,1)
	frames,start_game_flash=0,0
	begin_game()
	
	randomizer=stat(6)=="r"
	
	if randomizer then
		menuitem(1,"vanilla mode",function() run("v") end)
		randomize()
	else
		menuitem(1,"randomizer mode",function() run("r") end)
	end
end

function randomize()
	-- add starting abilities to pool
	local ability_pool={123,124,127}
	chest_pool={vector()}
	
	-- place first chest pickup
	local choice=rnd(ability_pool)
	mset(71,57,choice)
	del(ability_pool,choice)
	
	-- add other abilities to pool
	add(ability_pool,125)
	add(ability_pool,126)
	local location_pool={
		vector(2,56),
		vector(44,27),
		vector(105,7),
		vector(119,21),
	}
	
	-- place other chest pickups
	repeat
		local ability=rnd(ability_pool)
		local location=rnd(location_pool)
		
		assert(location and ability,"location / ability count desync")
		mset(location.x,location.y,ability)
		
		del(ability_pool,ability)
		del(location_pool,location)
	until #ability_pool == 0
end

function begin_game()
	max_djump=1
	deaths,frames,seconds_f,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col=0,0,0,0,0,false,0,0,1
	
	load_room(3,1)
	load_gfxdata(title_gfx)
	is_start=true
	start_display=0
	
	region=0
	bg_pattern=regions[3].pattern
	ui_timer=0
	music(30,0,7)
end

function can_fall()
	return secret and room.y>=1 or room.y>=3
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

function psfx(num,off,length)
	if sfx_timer<=0 then
		sfx(num,-1,off,length)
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
	return mget(room.x*16+x,room.y*16+y)
end

function spikes_at(x1,y1,x2,y2,xspd,yspd)
	for i=max(0,x1\8),min(127,x2/8) do
		for j=max(0,y1\8),min(127,y2/8) do
			if({[17]=y2%8>=6 and yspd>=0,
			[27]=y1%8<=2 and yspd<=0,
			[43]=x1%8<=2 and xspd<=0,
			[59]=x2%8>=6 and xspd>=0})[tile_at(i,j)] then
				return true
			end
		end
	end
end

function pal_all(col)
	for i=0,15 do
		pal(i,col)
	end
end

-- from #easingcheatsheet
function easeoutquad(t)
	return 1-t*t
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
			music(regions[region].music,4000,7)
		end
	end

	if sfx_timer>0 then
		sfx_timer-=1
	end

	-- cancel if corrupt
	if corrupt>0 then
		sfx(38)
		corrupt-=1
		if corrupt<=0 then
			sfx(-1)
			sfx(5)
		end
		return
	end

	-- cancel if freeze
	if freeze>0 then
		freeze-=1
		return
	end

	-- restart (soon)
	if delay_restart>0 then
		delay_restart-=1
		if delay_restart==0 then
			load_room(room.x,room.y)
		end
	end

	-- update each object
	foreach(objects,function(obj)
		obj.move(obj.spd.x,obj.spd.y,0);
		(obj.type.update or stat)(obj)
	end)
end
-->8
-- [draw loop]

function _draw()
	if freeze>0 or corrupt>0 then
		return
	end

	-- reset all palette values
	pal()

	-- draw bg color
	cls(flash_bg and frames/5 or bg_col)
	
	if region==2 then
		-- cc1 bg clouds effect
		foreach(clouds, function(c)
			c.x += c.spd
			rectfill(c.x,c.y,c.x+c.w,c.y+4+(1-c.w/64)*12,13)
			if c.x > 128 then
				c.x = -c.w
				c.y=rnd(128-8)
			end
		end)
	else
		-- cc2 bg pillars effect
		camera(room.x*32,0)
		
		-- set pattern
		fillp(bg_pattern)
		
		-- draw columns
		local x=0
		while x < 1024 do
			local tx = x * 8
			rectfill(tx-2, 0, tx + (x % 2) * 8 + 6 - (region==5 and 1 or 0), 128, 13)
			x += 1 + x % 7
		end
		fillp()
		camera(0,0)
	end
	
	-- death plane
	if can_fall() then
		if secret then
			line(0,127,127,127,0)
			local px=-1
			repeat
				line(px,126,px+2,126,0)
				px+=8
			until px>=128
		else
			rectfill(0,126,127,127,0)
			local px=-1
			repeat
				line(px,125,px+2,125,0)
				pset(px+1,124,0)
				px+=4
			until px>=128
		end
	end

	-- draw bg terrain
	map(room.x*16,room.y*16,0,0,16,16,0x20)
	
	-- set draw layering
	local pre_draw,mid_draw,post_draw={},{},{}
	foreach(objects,function(obj)
		local draw_grp=obj.layer<0 and pre_draw or obj.layer==0 and mid_draw or post_draw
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

	-- draw deco
	map(room.x*16,room.y*16,0,0,16,16,0x2)

	-- draw mg objects
	foreach(mid_draw,draw_object)
	
	-- draw terrain
	map(room.x*16,room.y*16,0,0,16,16,0x4)
	
	-- draw fg objects
	foreach(post_draw,draw_object)
	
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
	
	if ui_timer>0 then
		local rg=regions[region]
		print_outline(rg.title,2,113,7,13)
		print_outline(rg.name,2,121,7,13)
		ui_timer-=1
	end
	
	pal(13,bg_color,1)
	--pal(0,129,1)
	
	if is_start then
		local t=flr(easeoutquad(start_display))
		
		-- top bar
		camera(0,-t+1)
		rectfill(0,0,128,32,0)
		line(0,33,128,33,7)
		
		-- logo
		sspr(0,32,64,24,32,0)
		spr(72,48,24)
		spr(88,64,24)
		spr(104,72,24)
		print("V2.0",112,27,1)
		camera()
		
		-- bottom bar (me fr)
		camera(0,-96+t)
		line(0,-1,127,-1,7)
		rectfill(0,0,127,32,0)
		
		-- credits
		if randomizer then
			print("∧ randomizer mode ∧",22,3,11)
			line(19,9, 106,9,11)
			print("PAUSE TO SWITCH BACK",24,10,1)
			print("▥ ABILITIES HAVE BEEN \fcSCRAMBLED \f7▥",-5,19,7)
			print("▥ \f8YOU CAN GET STUCK\f7, BE CAREFUL \f7▥",-5,25,7)
		else
			print("A MOD BY \fePETTHEPETRA♥",21,3,7)
			line(20,9,107,9,14)
			print("WWW.PETTHEPETRA.COM",27,10,1)
			print("▥ BASED ON \fcCELESTE CLASSIC\f7, BY ▥",-3,19,7)
			print("▥ \f2MADDY THORSON \f7AND \f3NOEL BERRY\f7 ▥",-3,25,7)
		end
		
		-- logo color
		pal(5,140,1)
		camera()
	end
end

function print_outline(text,x,y,col,l_col)
  -- print text with outline
  for _x=-1,1 do
    for _y=-1,1 do
      print(text,x+_x,y+_y,l_col)
    end
  end
  print(text,x,y,col)
end

function spr_outline(s,x,y,l_col)
  -- draw sprite with outline
  pal_all(l_col)
  for _x=-1,1 do
    for _y=-1,1 do
      spr(s,x+_x,y+_y)
    end
  end
  pal()
  spr(s,x,y)
end

function draw_particle(p)
	p.x += p.spd
	p.y += sin(p.off)
	p.off+= min(0.05,p.spd/32)
	rectfill(p.x,p.y,p.x+p.s,p.y+p.s,p.c)
	if p.x>128+4 then 
		p.x=-4
		p.y=rnd(128)
	end
end

function draw_time(x,y)
	rectfill(x,y,x+44,y+6,0)
	?two_digit_str(minutes\60)..":"..two_digit_str(minutes%60)..":"..two_digit_str(seconds_f\30).."."..two_digit_str(round(seconds_f%30*100/30)),x+1,y+1,7
end
-->8
-- [player class]

player={
	init=function(this)
		this.grace,this.jbuffer,this.dbuffer=0,0,0
		this.djump=max_djump
		this.dash_time,this.dash_effect_time=0,0
		this.dash_target=0
		this.dash_accel=0
		this.hitbox=rectangle(1,3,6,5)
		this.spr=9
		this.spr_off=0
		this.collides=true
		create_hair(this)
		
		-- intro check
		if seconds_f+minutes~=0 then
			this.init_smoke()
		end
		
		-- accidental buffer check
		if btn(🅾️) then this.p_jump=true end
		if btn(❎) then this.p_dash=true end
		
		this.spd=vector(spawn_spd.x,spawn_spd.y)
		
		if spawn_diving then
			this.diving=true
			-- to avoid softlock
			spawn_diving=false
			if spawn_spd.y>2 then
				spawn_spd.y=2
			end
		end
		
		this.layer=-1
	end,
	update=function(this)
		if pause_player then
			return
		end
		
		if is_start then
			if start_display==0 then
				if abs(this.x-60)>16 then
					-- end title screen
					time_ticking=true
					start_display+=0.6
				end
			else
				start_display=appr(start_display,8,0.6)
			end
		end

		-- horizontal input
		local h_input=btn(➡️) and 1 or btn(⬅️) and -1 or 0
		
		-- vertical input
		local v_input=btn(⬆️) and -1 or btn(⬇️) and 1 or 0
				
		-- spike collision / bottom death
		if (spikes_at(this.left(),this.top(),this.right(),this.bottom(),this.spd.x,this.spd.y) and not this.diving) or this.check(icicle,0,0) or (this.y>128 and can_fall()) then
			kill_player(this,true)
		-- water check
		else
			local hit=this.check(water,0,0)
			if hit then
				-- splash effect
				if not this.in_water then
					water.splash(hit,this)
					this.in_water=true
				end
				
				-- deathplane
				if this.y>=hit.y then
					kill_player(this,false)
				end
			else
				this.in_water=false
			end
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
		
		-- dash buffer
		if dash then
			this.dbuffer=4
		elseif this.dbuffer>0 then
			this.dbuffer-=1
		end

		-- grace frames and dash restoration
		if on_ground then
			this.grace=6
			this.tumble=false
			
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
			this.spd=vector(appr(this.spd.x,this.dash_target,this.dash_accel),0)
		elseif this.diving then
			this.spd.y=appr(this.spd.y,8,0.2)
			if on_ground then
				this.diving=false
				this.dived=true
				psfx"5"
			end
		elseif this.hook then
			this.spd.x=0
			
			if this.y<=this.hook.y or (this.hook.y<-128 or this.hook.y>256) then
				-- touch hook or hook oob
				release_hook(this)
				
				if this.is_solid(0,-1) or this.spd.y>=0 then
					-- hit head
					psfx"5"
				elseif this.spd.y<-2.75 then
					-- cap jumpthrough launch
					this.spd.y=-2.75
					
					-- consistent refresh
					this.tumble=false
					if this.djump<max_djump then
						psfx"54"
						this.djump=max_djump
					end
				end
			elseif this.hook.hooked then
				this.spd.y=appr(this.spd.y,-4,1)
				if this.jbuffer>0 then
					-- jump out of hook
					psfx"63"
					this.jbuffer=0
					this.grace=0
					this.spd.y=-2
					this.spd.x=h_input*2
					this.init_smoke(0,4)
					
					release_hook(this)
				end
			end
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
				this.dived=false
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
				this.dived=false
			end

			-- jump
			if this.jbuffer>0 then
				if abilities.jump and this.grace>0 then
					-- normal jump
					psfx"1"
					this.jbuffer=0
					this.grace=0
					this.spd.y=-2
					this.init_smoke(0,4)
				elseif abilities.walljump then
					-- wall jump
					local wall_dir=(this.is_solid(-3,0) and -1 or this.is_solid(3,0) and 1 or 0)
					if wall_dir~=0 and this.y>-8 then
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

			-- action key pressed
			if this.dbuffer>0 and not this.tumble then
				if h_input~=0 then
					-- dash
					if this.djump>0 and abilities.dash then
						this.init_smoke()
						this.djump-=1
						this.dash_time=4
						this.dashed=true
						this.dash_effect_time=10
						-- calculate dash speeds
						this.spd=vector(h_input*5,0)
						-- effects
						psfx"3"
						freeze=2
						-- dash target speeds and accels
						this.dash_target=2*sign(this.spd.x)
						this.dash_accel=1.5
					elseif this.djump<=0 then
						-- failed dash smoke
						psfx"9"
						this.init_smoke()
					end
					
					this.dbuffer=0
				elseif v_input==1 and abilities.dive then
					-- dive
					freeze=2
					psfx"35"
					this.spd.x=0
					this.spd.y=4
					this.diving=true
					this.init_smoke()
					
					this.dbuffer=0
				elseif v_input==-1 and abilities.grapple then
					-- grapple
					this.hook=init_object(hook,this.x,this.y)
					psfx(58)
					this.spd.x=0
					this.spd.y=0
					
					this.dbuffer=0
				end
			end
		end
		
		--room borders and transitions
 	local x,y=get_room(this)
  if (x~=room.x or y~=room.y) and (x>=0 and x<=7) and (y>=0 and y<=3) and (not can_fall() or y<=room.y) then
   -- set spawn position
   pos_x,pos_y=raw_pos(this)
   spawn_pos=vector((pos_x+4)%128-4,(pos_y+4)%128-4)
   
   if y<room.y then
   	spawn_spd=vector(this.spd.x,-2)
   	sfx_timer=12
   	sfx(4)
   else
   	spawn_spd=vector(this.spd.x,this.spd.y)
   end
   
   if this.diving then
   	spawn_diving=true
   else
   	spawn_diving=false
   end
   
   if this.dashed then has_dashed=true end
   load_room(x,y)
  end
		
		-- animation
		this.spr_off+=0.25
		this.spr = this.tumble and 107+(this.spr_off%2)*2 or -- tumbling
		this.hook and (on_ground and 7 or this.hook.hooked and 12 or 8) or -- grapple states
		not on_ground and (this.is_solid(h_input,0) and 5 or this.spd.y<0 and 8 or 9) or	-- wall slide or mid air
		this.spd.x~=0 and h_input~=0 and 1+this.spr_off%4 or -- walk
		(btn(⬇️) or this.dived) and 6 or -- crouch
		btn(⬆️) and 7 or -- look up
		btn(❎) and 10+this.spr_off%2 or 1 -- wave or stand
		
		-- was on the ground
		this.was_on_ground=on_ground
	end,

	draw=function(this)
		-- draw player hair and sprite
		set_hair_color(this.djump)
		
		if this.hook then
			line(this.x+3,this.y,this.hook.x+3,this.hook.y,7)
		end
		
		if this.diving then
			pal_all(7)
		end
		
		draw_hair(this)
		draw_obj_sprite(this)
		if this.spr>=10 then
			pset(this.x+(this.flip.x and 8 or -1),this.y+2,8)
		end
		pal()
	end
}

function release_hook(obj)
	if obj.hook then
		destroy_object(obj.hook)
		obj.hook=nil
		obj.tumble=not obj.is_solid(0,1)
	end
end

function create_hair(obj)
	obj.hair={}
	for i=1,5 do
		add(obj.hair,vector(obj.x,obj.y))
	end
end

function set_hair_color(djump)
	pal(14,djump==1 and 14 or 12)
	pal(2,djump==1 and 2 or 1)
end

function draw_hair(obj)
	local last=vector(obj.x+(obj.flip.x and 5 or 3),obj.y+(flr(obj.spr)==6 and 4 or 3))
	for i,h in ipairs(obj.hair) do
		h.x+=(last.x-h.x)/1.5
		h.y+=(last.y+0.5-h.y)/1.5
		circfill(h.x,h.y+0.5,mid(4-i,1,2),2)
		circfill(h.x,h.y,mid(4-i,1,2),14)
		
		last=h
	end
end

function kill_player(obj,spawn_particles)
	sfx_timer=12
	sfx"0"
	deaths+=1
	destroy_object(obj)
	if spawn_particles then
		for dir=0,0.875,0.125 do
			add(dead_particles,{
				x=obj.x+4,
				y=obj.y+4,
				t=2,
				dx=sin(dir)*3,
				dy=cos(dir)*3
			})
		end
	end
	delay_restart=15
end
-->8
-- [objects]

spring={
	init=function(this)
		this.delta=0
		this.dir=this.spr==18 and 0 or this.is_solid(-1,0) and 1 or -1
		this.show=true
		this.layer=-2
		this.crushed=false
	end,
	update=function(this)
		this.delta=this.delta*0.75
		local hit=this.player_here()
		
		if this.show and hit and hit.diving then
			-- crush spring
			this.crushed=true
			this.init_smoke()
			psfx"5"
		end
		
		if this.show and hit and this.delta<=1 and not this.crushed then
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
			hit.diving=false
			release_hook(hit)
			hit.djump=max_djump
			this.delta=8
			psfx"8"
			this.init_smoke()
			
			break_fall_floor(this.check(fall_floor,-this.dir,this.dir==0 and 1 or 0))
		end
	end,
	draw=function(this)
		if this.show then
			local delta=this.crushed and 4 or min(flr(this.delta),4)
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
		if this.spr==24 then
			this.x+=4
		end
	end,
	update=function(this)
		-- idling
		if this.state==0 then
			for i=0,2 do
				if this.check(player,i-1,-(i%2)) then
					psfx"15"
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
		this.start=this.y
		this.off=0
	end,
	update=function(this)
		check_fruit(this)
		this.off+=0.025
		this.y=this.start+sin(this.off)*2.5
	end
}

gold_fruit={
	is_fruit=true,
	init=fruit.init,
	update=fruit.update
}

fly_fruit={
	is_fruit=true,
	init=function(this)
		if has_dashed then
			destroy_object(this)
			return
		end
		
		this.layer=2
		this.start=this.y
		this.step=0.5
		this.sfx_delay=8
	end,
	update=function(this)
		-- check if player has dashed
		local dashed = false
		for obj in all(objects) do
			if obj.dashed then
				dashed=true
				break
			end
		end
		
		-- fly away
		this.step+=dashed and 0.1 or 0.05
		if dashed then
			if this.sfx_delay>0 then
				this.sfx_delay-=1
				if this.sfx_delay<=0 then
					sfx_timer=20
					this.sfx_delay=8
					sfx"58"
				end
			end
			this.spd.y=appr(this.spd.y,-3.5,0.25)
			if this.y<-16 then
				destroy_object(this)
			end
			-- wait
		else
			this.spd.y=sin(this.step)*0.5
		end
		-- collect
		check_fruit(this)
	end,
	draw=function(this)
		spr(16,this.x,this.y)
		for ox=-6,7,13 do
			spr(sin(this.step)>=0 and 45 or this.y>this.start and 47 or 46,this.x+ox,this.y-(ox==7 and 1 or 0),1,1,ox==-6)
		end
	end
}

function check_fruit(this)
	local hit=this.player_here()
	if hit then
		hit.djump=max_djump
		sfx_timer=20
		sfx"13"
		collected[this.id]=true
		init_object(lifeup,this.x,this.y)
		destroy_object(this)
		fruit_count+=1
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
		?secret and "9999" or "1000",this.x-4,this.y-4,(secret and 9 or 7)+this.flash%2
	end
}

function init_fruit(this,ox,oy)
	sfx_timer=20
	sfx"16"
	init_object(fruit,this.x+ox,this.y+oy,26).id=this.id
	destroy_object(this)
end

key={
	is_fruit=true,
	update=function(this)
		this.spr=flr(53.5+sin(frames/30))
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
		this.layer=-2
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

message={
	init=function(this)
		this.color=1
		if fruit_count>12 then
			this.text="-- everblue ridge --#in honor of our guardian#\"serpent of the red mountain\"#who carved this sacred nest#and laid the hunters to rest"
		else
			this.text="-- everblue ridge --#,, /,// /'', //,' /'/,,/'#//'',,, ',,///' '', //,"
		end
		
		this.hitbox.x+=4
		this.layer=4
	end,
	draw=function(this)
		if this.player_here() then
			for i,s in ipairs(split(this.text,"#")) do
				rectfill(5,7*i-1,122,7*i+7,7)
				?s,64-#s*2,7*i+1,i==1 and this.color or 0
			end
		end
	end
}

sign_text={
	["0:0"]="as if it was never there.",
	["1:0"]="good luck!♥",
	["3:1"]="careful - you cannot return.",
	["5:1"]="breathe. you're nearly there."
}

signpost={
	init=function(this)
		this.text=sign_text[this.id]
		this.layer=4
	end,
	draw=message.draw
}

big_chest={
	init=function(this)
		this.state=abilities[pickups[this.spr]] and 2 or 0
		this.hitbox.w=16
		this.layer=-2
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
				flash_bg=false
				init_object(pickup,this.x+4,this.y+4,this.spr)
				pause_player=false
			end
		end
	end,
	draw=function(this)
		if this.state==0 then
			spr(96,this.x,this.y)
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

pickup={
	init=function(this)
		this.spd.y=-2
		this.collides=true
		this.bounces=true
		this.spd.x=room.y>1 and -0.6 or room.x==7 and -0.5 or 1
		this.pickup_delay=4
		this.layer=6
	end,
	update=function(this)
		if not this.is_solid(0,1) then
			-- gravity
			this.spd.y=appr(this.spd.y,3,0.2)
		end
		
		-- friction
		this.spd.x=appr(this.spd.x,0,0.02)
		
		this.pickup_delay-=1
		
		local hit=this.player_here()
		if hit and this.pickup_delay<=0 then
			music_timer=45
			sfx"51"
			freeze=6
			destroy_object(this)
			abilities[pickups[this.spr]]=true
		end
	end,
	draw=function(this)
		spr_outline(this.spr,this.x,this.y,0)
		for i=0,0.875,0.125 do
			circfill(this.x+4+cos(frames/30+i)*8,this.y+4+sin(frames/30+i)*8,1,7)
		end
	end
}

flag={
	init=function(this)
		this.x+=3
		this.layer=4
		this.deathless=deaths==0
	end,
	update=function(this)
		if this.deathless and deaths~=0 then
			local s=this.init_smoke(1,-1)
			s.layer=10
			
			this.deathless=false
			this.easteregg=true
		end
		
		if not this.show and this.player_here() then
			sfx"55"
			sfx_timer,this.show,time_ticking=20,true,false
		end
	end,
	draw=function(this)
		if this.deathless then
			pal(12,fruit_count>12 and 11 or 10)
		end
		
		spr(118+frames/5%3,this.x,this.y)
		pal()
		
		if this.show then
			rectfill(32,2,96,31,0)
			spr(fruit_count>12 and 16 or 26,48,5)
			?"x"..two_digit_str(fruit_count).."/12",58,8,fruit_count==0 and 6 or fruit_count==14 and 10 or 7
			draw_time(43,15)
			if this.deathless then
				?"★ no deaths ★",35,24,fruit_count>12 and 11 or 10
			elseif this.easteregg then
				?"... nevermind",39,24,12
			else
				?"deaths:"..two_digit_str(deaths),48,24,7
			end
			
			-- ability display
			local x_off = 0
			for k,v in pairs(pickups) do
				spr_outline(k,36+x_off,34)
				if not abilities[v] then
					for i=1,15 do pal(i,1) end
					spr(k,36+x_off,34)
				end
				x_off+=x_off ==36 and 13 or 12
			end
			pal()
			
			if randomizer then
				print_outline("∧ randomizer mode ∧",22,120,11,0)
			end
		end
	end
}

water={
	init=function(this)
		local tx=room.x*16+this.x\8
		local ty=room.y*16+this.y\8
		
		-- search for wall
		-- 16 is search distance cap
		for i=1,16 do
			local t=mget(tx+i,ty)
			if fget(t,2) then
				this.hitbox.w=8+((i-1)*8)
				break
			end
		end
		
		this.hitbox.h=128-this.y
		this.layer=0
		
		this.particles={}
	end,
	draw=function(this)
		pal()
		
		-- draw splash particles
		foreach(this.particles,function(p)
			p.x+=p.spdx
			p.y+=p.spdy
			p.spdy+=0.2
			if p.y>this.y and p.spdy>0 then
				del(this.particles,p)
			end
			rectfill(p.x,p.y,p.x+p.size,p.y+p.size,p.col)
		end)
		
		rectfill(this.x,this.y,this.x+this.hitbox.w-1,this.y+this.hitbox.h-1,1)
		
		-- shadows
		for i=0,15 do
			pal(i,0)
		end
		
		-- draw deco
		local w=this.x+this.hitbox.w-1
		for i=0,this.hitbox.h do
			-- get raw pos for tline operation
			local rx,ry=this.x,this.y+i
			
			-- math hell
			tline(this.x+round(sin(i/16+time()*0.5)),this.y+i,w,this.y+i,
				(room.x*16+this.x/8),room.y*16+(this.y+i)/8,0.125,0,2)
		end
		
		pal()
		line(this.x,this.y-1,this.x+this.hitbox.w-1,this.y-1,7)
		line(this.x,this.y,this.x+this.hitbox.w-1,this.y,0)
	end,
	splash=function(this,hit)
		-- spawn particles
		for i=0,15 do
			local p={
				x=hit.x+3,
				y=hit.y+7,
				spdx=rnd(1)-0.5,
				spdy=-1-rnd(hit.diving and 3 or 2),
				col=rnd(1)<0.5 and 7 or 12,
				size=rnd(1)<0.5 and 0 or 1
			}
			add(this.particles,p)
		end
		
		psfx"15"
	end
}

icicle={
	init=function(this)
		this.start_x=this.x
		this.start_y=this.y
		this.wait=10
		this.state=0
	end,
	update=function(this)
		if this.state==0 then
			-- search for player
			-- 16 is search distance cap
			for _y=1,16 do
				this.y=this.start_y+_y*8
				if this.player_here() then
					this.state=1
					--psfx(15)
					break
				elseif this.is_solid(0,0) then
					break
				end
			end
			
			this.y=this.start_y
		elseif this.state==1 then
			this.x=this.start_x+frames%2
			this.wait-=1
			if this.wait<=0 then
				this.state=2
				this.x=this.start_x
			end
		else
			this.spd.y+=0.1
			if this.y>128 or this.is_solid(0,0) then
				this.init_smoke()
				destroy_object(this)
				psfx"40"
			end
		end
	end,
}

hook={
	init=function(this)
		this.hooked=false
		this.spd.y=-10
		this.collides=true
		this.hitbox=rectangle(1,3,6,5)
		this.layer=-5
		
		-- collide with jumpthroughs
		this.hit_through=true
	end,
	update=function(this)
		if not this.hooked then
			this.spd.y=appr(this.spd.y,10,0.5)
			if this.collides and this.spd.y>0 then
				-- don't collide on retract
				this.collides=false
			end
		end
		if this.is_solid(0,-1) or (this.y<-8 and room.y~=0) then
			if this.is_ice(0,-1) then
				this.spd.y=1
				psfx"40"
			elseif not this.hooked then
				this.hooked=true
				this.spd.y=0
				psfx"14"
			end
		end 
	end,
	draw=function(this)
		if this.hooked then
			pal(8,11)
		end
		local off=this.is_flag(0,-1,3) and -5 or 0
		spr(111,this.x,this.y+off+(this.hooked and 1 or 0))
		pal()
	end,
}

penguin={
	init=function(this)
		this.collides=true
	end,
	update=function(this)
		if this.is_solid(0,1) then
			if this.player_here() then
				this.spd.y=-1
				psfx(59,0,8)
			end
		else
			this.spd.y=appr(this.spd.y,4,0.2)
		end
		
		-- look at player
		for obj in all(objects) do
			if obj.type==player and rnd()<0.2 then
				this.flip.x=obj.x<this.x
			end
		end
	end,
	draw=function(this)
		spr(this.is_solid(0,1) and 65 or 81,this.x,this.y,1,1,this.flip.x)
	end
}

hatchling={
	init=function(this)
		this.collides=true
		this.egg=not (fruit_count>12)
	end,
	update=function(this)
		if this.egg then
			return
		end
		
		if this.is_solid(0,1) then
			if this.player_here() then
				this.spd.y=-0.8
				psfx(59,16,8)
			end
		else
			this.spd.y=appr(this.spd.y,4,0.2)
		end
		
		-- look at player
		for obj in all(objects) do
			if obj.type==player and rnd()<0.1 then
				this.flip.x=obj.x<this.x
			end
		end
	end,
	draw=function(this)
		if this.egg then
			draw_obj_sprite(this)
		else
			spr(this.is_solid(0,1) and 103 or 104,this.x,this.y,1,1,this.flip.x)
		end
	end
}

door={
	init=function(this)
		-- check for all abilities
		for k,v in pairs(pickups) do
			if not abilities[v] then
				destroy_object(this)
				return
			end
		end
		
		-- check for all cherries
		if not secret and fruit_count~=12 then
			init_object(counter,this.x-6,this.y-44)
			destroy_object(this)
			return
		end
		
		this.layer=-4
	end,
	update=function(this)
		local hit=this.player_here()
		if hit then
			-- corrupt graphics buffer
			for i=0x6000,0x7fff do
				if rnd(1)<0.5 then
					poke(i, rnd(0xf))
				end
			end
			
			if secret then
				-- reset map state
				reload(0x1000,0x1000,0x2000)
				mset(7,8,0)
				mset(7,9,21)
				
				-- return to world
				secret=false
				spawn_pos=vector(56,64)
				spawn_spd=vector(0,3)
				spawn_diving=true
				load_room(0,0)
				bg_pattern=regions[5].pattern
				bg_color=regions[5].color
			else
				load_mapdata(trial_map)
				
				-- enter secret
				secret=true
				has_dashed=false
				bg_pattern=regions[1].pattern
				bg_color=regions[1].color
			end
			
			-- setup warp
			music(-1)
			region=0
			ui_timer=0
			corrupt=30
			sfx_timer=30
			
			destroy_object(this)
		end
	end,
	draw=function(this)
		spr(97,this.x,this.y-8)
		draw_obj_sprite(this)
	end,
	
}

counter={
	init=function(this)
		this.start=this.y
		this.layer=5
	end,
	draw=function(this)
		?two_digit_str(fruit_count).."/12",this.x,this.y,7
	end
}

-- [object class]

function init_object(type,x,y,tile)
	-- generate and check berry id
	local id=type==gold_fruit and "gold" or type==fly_fruit and "fly" or room.x..":"..room.y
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
		return ((oy>0 or obj.hit_through) and not obj.is_flag(ox,0,3) and obj.is_flag(ox,oy,3) and not obj.diving) or -- jumpthrough or
		obj.is_flag(ox,oy,0) -- solid terrain
	end

	function obj.is_ice(ox,oy)
		return obj.is_flag(ox,oy,4)
	end

	function obj.is_flag(ox,oy,flag)
		for i=mid(0,(obj.left()+ox)\8,127),mid(0,(obj.right()+ox)/8,127) do
			for j=mid(0,(obj.top()+oy)\8,127),mid(0,(obj.bottom()+oy)/8,127) do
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
						if obj.bounces then
							if abs(obj.spd.x)<0.2 then
								obj.spd.x=0
							else
								obj.spd.x=-obj.spd.x*0.5
							end
							
							if abs(obj.spd.y)<0.2 then
								obj.spd.y=0
							else
								obj.spd.y=-obj.spd.y*0.5
							end
							
						else
							obj.spd[axis],obj.rem[axis]=0,0
						end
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
		return init_object(smoke,obj.x+(ox or 0),obj.y+(oy or 0),29)
	end

	add(objects,obj);

	(obj.type.init or stat)(obj)

	return obj
end

function destroy_object(obj)
	del(objects,obj)
end

function draw_object(obj)
	(obj.type.draw or draw_obj_sprite)(obj)
end

function draw_obj_sprite(obj)
	spr(obj.spr,obj.x,obj.y,1,1,obj.flip.x,obj.flip.y)
end
-->8
-- [level loading]

function load_room(x,y)
	time_ticking=true
	has_key=false
	room=vector(x,y)
	
	if is_start then
		is_start=false
		reload(0x0,0x0,0x1000)
	end
	
	-- remove existing objects
	foreach(objects,destroy_object)
	
	-- check region
	for id,rg in pairs(regions) do
		if rg.bounds(x,y) then
			if region~=id then
				-- changed region
				region=id
				bg_pattern=regions[region].pattern
				bg_color=regions[region].color
				ui_timer=90
				music(-1)
				music(regions[id].music,4000,7)
			end
			
			break
		end
	end

	-- entities
	for tx=0,15 do
		for ty=0,15 do
			local tile=tile_at(tx,ty)
			if tiles[tile] then
				init_object(tiles[tile],tx*8,ty*8,tile)
			end
		end
	end
	
	local p=init_object(player,spawn_pos.x,spawn_pos.y)
end

function raw_pos(obj)
  return (room.x*128)+obj.x,(room.y*128)+obj.y
end

function get_room(obj)
  local x,y=raw_pos(obj)
  return flr((x+4)/128),flr((y+4)/128)
end
-->8
-- [metadata]

regions={
	{
		title="THE LAST CAVE",
		name="trial and tribulation",
		color=131,
		music=36,
		pattern=0b011101110111.1,
		bounds=function(x,y)
			return secret
		end
	},
	{
		title="EVERBLUE RIDGE'S",
		name="windswept wonders",
		color=130,
		music=28,
		pattern=0,
		bounds=function(x,y)
			return x>2 and y==0
		end
	},
	{
		title="SUB-SURFACE",
		name="snowy steps",
		color=1,
		music=0,
		pattern=0b0000100000000010.1,
		bounds=function(x,y)
			return (x==3 and y>0) or (y==3 and x<5) or (x==2 and y==2)
		end
	},
	{
		title="THE GREAT",
		name="frozen footing",
		color=129,
		music=16,
		pattern=0b01001110010.1,
		bounds=function(x,y)
			return x>3 and y>0 and y<3
		end
	},
	{
		title="LONG-FORGOTTEN",
		name="arctic arboretum",
		color=128,
		music=8,
		pattern=0b1011011011010110.1,
		bounds=function(x,y)
			return x<3 and y<3 and not (x==2 and y==2)
		end
	},
	{
		title="SUBTERRANEAN LAKE",
		name="penguin paradise",
		color=140,
		music=32,
		pattern=0b0010010110000000,
		bounds=function(x,y)
			return x>4 and y==3
		end
	},
}

--@end

-- tiles stack
-- assigned objects will spawn from tiles set here
tiles={}
foreach(split([[
52,key
74,water
16,gold_fruit
18,spring
19,spring
20,chest
21,signpost
22,balloon
23,fall_floor
24,fall_floor
26,fruit
28,icicle
45,fly_fruit
65,penguin
72,hatchling
86,message
113,door
118,flag
123,big_chest
124,big_chest
125,big_chest
126,big_chest
127,big_chest
]],"\n"),function(t)
 local tile,obj=unpack(split(t))
 tiles[tile]=_ENV[obj]
end)

title_gfx={
	"00000000000000000000000000000000000000000000000000000000000000000ccc77cc",
	"0cc000cc0cccccc00cc000cc0cccccc00cccccc0088888800888888008888880000cccc5",
	"0ccc00cc0ccccccc0cc000cc0ccccccc0ccccccc08888888088888880888888800000cc0",
	"0cccc0cc0cc000000cc000cc0cc000000cc000cc08800088088000000880008800000c00",
	"055555550555500005550555055550000555555502222222022220000220002200000000",
	"055055550550000000555550055000000555555002222220022000000220002200000000",
	"055005550555555000055500055555500550055002200220022222200222222200000000",
	"055000550555555500005000055555550550055502200222022222220222222000000000",
	"000000000000000000000000000000000000000000000000000000000000000005c7705c",
	"007777777777777777777742424777777777777777777777777777777777777000cc0057",
	"077777777777777777777112121177777777777777777777777777777777777700c00077",
	"001777777777777777777111111177777777777777777777777777777777771000000077",
	"0011b11113777ccc77cc7711011017777777777777757777771575777775110000000005",
	"00011b1111b115ccccccc7700100055777cc777777555177511575111575100000000000",
	"000013b111b311b3ccccc77000040055cccccc7775555157511557111555000000000000",
	"000001b1111b111b35cccc700002000cccccccc555551155511175101750000000000000",
	"00000b11111b111b115cccc70404000777ccccc5555511575111511005700000c7760000",
	"00000b0111b011b11015ccc7020200007777cccc56661155710151000550000077750000",
	"0000b30010001b311005cccc040400000cc77ccc66611005500111000050000077c50000",
	"0000b00000000b1100055ccc777770000cc505c7765100055000110000500000ccc00000",
	"0000b00000000b100a005cc77ccc0000ccc50077c55500050000100000500000cc000000",
	"00000b00000000b0a2905ccccc550000ccc5000cc55500050000000000500000cc000000",
	"0000000000000000a9905cccc550000077cc500ccc55500500000000000000005c000000",
	"000000000000000777777ccc505000000777700ccc66600000000000000000000c000000",
}

trial_map={
	"2525252530252525252530252525252526525462636364525353535353542425302532323355525354626363636364242532323232323352535452535354242525252525253025252525252662636363636364525353535432322530302525252532323362636431323355253032322530323233553132335531323232322525",
	"302525252525252525252525252525302662641b00005a62636363636364243025331c1c5a65525354591c5a591c5a3133593727275a596263645253535424252525252525253032323232331c1c5a212223756263636364595a242525252525265937271b1b1b37275a553233595a242659275a6559005a65592737005a3130",
	"25252525252525252530252525252525261b00000000001b0000005a595a312526590000005a6263640000000000004b4b002927370000000000626363642425253025323225262b27375a59000000242530222342445900000031323232252526130037111111002700551b1b000031330037001b0016001b00270016003724",
	"2525252525252525252525252525252526000000111100000000000000001c242600000000001b1b1b0000000000794f5f38393700110000110000001b5a2425253233595a31332b2711110000000024252530265254001111005a594b5a24302600000021222300370065000000004b4b000000110000001100370000000024",
	"2530252525323232323225252530252526000000424400000000000000000024260000000000000011000011110075212222231111751111451111000000312526591b00005a590037424400000000242525323362640042441111115c003132334d4d4d3125264d4d4d452b0000004f5f000000450000004500000000000024",
	"2525252533273700375a3132323232323300000052541111111111110000002426000000001111112000004244005a2425252672737373745572740000005a242600000011000000006264110000112425335927001b0062644243445f005a594b0000005a2426000000552b003a692122230000551111115511110000001131",
	"252525263727000000005a59372737003700000052544243434344754d4d4d242600000000212222234d4d52544d4d2425253300005c005a655900000000002426000011751111111142434400002125265900370000001b5a626364496a797a4f6a28000031334d4d4d652b3b21232425330d0f550d0e0f5572744d4d4d4243",
	"2525252600370000000000007937797a79280000525462636363644d4d4d4d31331111111131302526003b525411002425265900005e00005c000000000000242600004243434343446263644d4d24252600000011111111005a49494949494949212311001b1b00000045003b313324265900006500003b5559000000005253",
	"252525337900000000007a692122222222230d0f52541b1b1b1b1b000000004243440d0f42442425262b3b626475002425260000000000005e00110000000024260000626363636364452b000000243026000000450d0f45000020492122222223313320111111111111551111212225260000001b00003b5500000000005253",
	"25252649496a79007a69494924252525253300005254000011110000000000626364000062642425332b001c5a1b0024302611111111111111117511117274313300003b451b5a595a552b000000242526110000550000654d4d21222525253030222222232122230d0f650d0f242525260000110000003b5500000011116263",
	"3025264949494949494949492425302526590000525400004244000000111142441c00001c00313359000000000000242525230d0e0e0f727373737373737421232b003b6500110000552b00797a2425302300005500004b0000242530323225252525302631252600001b003b312530260011750000003b6500000042434343",
	"25252523494949494949492125252525267915696264000052541100004244525400000000001b1b0000000000001124252526000000000075000000005c5a31332b00004500450000652b1321222525253300005511115e0000242526595a3132323225252331332b001100003b313233004244000000001b00000052535353",
	"25252525222222222222222525252525302222222375110062647511115254525400000000111111111100000000213025252611000011005e000000005c004b4b000000551255000000001324302525265900115521231111112425330000375a595a312525232b000045000000212223006264110000001100000052535353",
	"252525252525252530252525252525252525252530222300754243434452545254110000112122222223797a00002425252525231212451111110000115c004f5f280000551755110000171724252525260000206531332122222526590000797a3a005a24252600180055180000242526004243440000004511000052535353",
	"2525252525252525252525252525252525252525253026005a5253535452545254201111202425302525222300002425252525252223552122231111755f694949496a69654d55201111111124252530260d0f2122222225253025262a0000212223000024302611111155111111242526005253541111115575111152535353",
	"25253025252525252525252525252525252530252525260000525353545254525421222222252525252530260d0f24252525252530265524252522222222222222222222230055212222222225253025260000243025252525252525230d0f2425260d0f24252522222355212222302526005253542122235521222352535353",
	"3232253025253232323232323232322525252525252533000052535354626452543132323232323232323233000031252525323232335524253025252525252525253232330055313232323232323225260000313225302525252525330000242526000031302532323365313232252526006263642430265531323352535353",
	"434431322526591b375a591c1c275a2430252532323359000062636364595a626459271b1b5a592745591b1b00001b24303359001b755531323232323225302525264559000055595a7559005a424431330000275a3125252530323359000031323300001b313359271c1c1c275a312526001b005a313233552b275a62636363",
	"6364591b313300000000000000270031323233591b1b0000005a45751b00004b4b00371111000027550000000000002426590000001b6559005c005c1b3125252526650000696500001b00000062644b4b000037007a2425252649496a000021231b000000451b002700000037001b2426000000001b275a552b270000005a21",
	"441b000020590011110000000037005a595a4500111100000000552b0000004f5f7a00424400003755000000000000242600610000000000005c005c001b243025331b000f727400000000000075595c5c0079156949312530252349200d0f2426000000005500003700000000000031332a000011002700552b370011000024",
	"540016004b000042440000000000797a79005500212300000079651300000f2122231152541111116511111111111131337a710000000015005c005c7a6931252659000000001b000000111100002a4f5f7942434420492425323349597a00242611111111651111111111110000112122236a7945002700652b003b45000024",
	"540000005c00005254110000000f4542440e654d242611000f21232b000013243026755254750d0f72740d0f72737373737373740d0f7273745b0e5b72737424260000000000000000004244000021222375525354424431334942434344172426200d0f7273740d0f7273741111202425252223550027001b00003b554d4d24",
	"540000005e001162647511111111655254000000242523111131331300003b2425331b62641b0000451b00001b1b5a212359001b00001b5a595c005c00005a242611110000000000000062641111242525235253545254424344626363644d242659000000000000005a450d0e0e0f3132323233550037000000003b55000024",
	"64110000000021222222222222232062641111112430252222235900000013242659001b0000000055000000000000242600000000000000005c105c0000002425222311111111111111212222222525252652535462646263641c1c1b1b0024260000000011000000005500000000374b4b375a550000000000003b65110024",
	"4344000000003132323232302526212222222222252525323233000000003b31330000000000180055000000000000242600790000000000005c005c00000024253233727373737373743132322525253026626364751b1b1c1b00000000002426111111112011111111557900003a7a4f5f0000551111111111111142440024",
	"5354000000005a42434344313233242525323232322526205a59000000000021231111111111111165111111111111313369496a7a000029005b0e5b0000003133591b1c1c1c1c1c1c1c1b5a4531322525261c1b1c1b00000000000016000024252222222222230d0f2065496a28212222230d0f557273737373737452544d24",
	"636400000000006263636459271b3132335927375a24261b000000000000002426750d0f72737373737373740d0f727373744949496a3839005e005c0000005a59000000000000000000000055595a24253300000000000016000000000000313232323232323300002122222222252530330000551c1b1c1c1c1b1c62640024",
	"441b00000000001b1c1c1b0037005a594b003700003133130000000000000024262b0000000000001c1b000000003b2122222222222222230000005e00793a7928000000000011000000001365000024265900001600000000001111111100212223205927271b0000313232322530252659000065000000000000001c1b0024",
	"540000000000000000000000000000695f2a0000002059000000000000111124262b0000000000000000000000003b2425302532323232330000000000212222230d00110013202b0011000000000031330000000000111111114542434400242526590027370000001b5a5927312525260000001b0000000000000000000024",
	"54000000000000000000000000000f2122230000004b00000000000000212230262b0000001111000000000000003b243025334b374b5a59000000000031252526003b202b005c003b202b000000004b4b001111111142444244655253541124302600003700000000000000271b242526000000000011000000110000001124",
	"6411111100000000000000000000002430261100005e00000000000000243025262b18003b2123111111110000003b242526595c2d5c000000000000001b31302611004b00005c00004b007a00007a4f5f6942434344626452542062636421252526000000007273737400003700243026110000000045000000450000002125",
	"2222222300000000000000000000002425252300000000000000000000242525262b00003b2425222222232b00003b242526005c005c00000000000000005a242523005c00005c00005c004b000f21222223525353542123525421222222253025264a0000005858585800000000242525230000000055000000550000002430",
}

function load_gfxdata(tbl)
	for id=1,#tbl do
		local str=tbl[id]
		for i=1,#str do
			sset(i-1,32+id-1,tonum(sub(str,i,i),0x1))
		end
	end
end

function load_mapdata(tbl)
	for _y=1,#tbl,1 do
		local data=tbl[_y]
		for _x=1,#data,2 do
			mset(_x\2,_y-1,"0x"..sub(data,_x,_x+1))
		end
		
		-- clear bottom boundary
		for _x=0,127,1 do
			mset(_x,32,0)
			mset(_x,33,0)
		end
	end
end
__gfx__
0000000000800000008000000e8eeee0008000000000080000000000008800000080000000800000080000000800000000880000494949494949494949494949
000000000e88eee00e88eee0ee88eeee0e88eee00eee88000080000088eeeee00e88eee00e88eee0088eeee0088eeee088eeeee0222222222222222222222222
0000000088eeeeee88eeeeee88eeeeee88eeeeeeeeeeee800e88eee0e8e1ff1e88eeeeee88eeeeee8eeeeeee8eeeeeeee8e1ff1e000420000000000000024000
00000000e8eeeeeee8eeeeeee8e1ff1ee8eeeeeeeeeeee8088eeeeeeeefffffee8eeeeeee8eeeeee8eeeeeee8eeeeeeeeefffffe004200000000000000002400
00000000eee1ff1eeee1ff1e2efffff2eee1ff1ee1ff1ee0e8eeeeeeeefffffeeee1ff1eeeeffffeee1ff1eeee1ff1eeeefffffe042000000000000000000240
000000002efffff22efffff2028888202efffff22fffffe0eeeffffe2e8888e22efffff22ef1ff122effffe227ffff722e8888e2420000000000000000000024
0000000002888820028888200700007007888820028888702ef1ff12028888200288882002888820078888700288882002888820200000000000000000000002
00000000007007000070007000000000000007000000700007788870000770000700700000070070007007000070070000770000000000000000000000000000
033b0000000000000000000000000000000000000077777000888800499999944999999449990994033b00007ccccc7007ccc700000000000000000070000000
3bb3b0000000000000000000000400000000000007747777088788809111111991114119911409193bb3b00007cc71707117cc70007700000770070007000007
b0bb44000000000000000000000950500aaaaaa00422474408788880911111199111911949400419b0bb44000717170071117170007770700777000000000000
00040990007000700499994000090505a998888a0444222408888880911111199494041900000044000402200071170007111700077777700770000000000000
00aa9699007000700050050000090505a988888a0004444408888880911111199114094994000000008826220071170007111700077777700000700000000000
0a7aa999067706770005500000095050aaaaaaaa0074440002888820911111199111911991400499087882220071700000711700077777700000077000000000
0aaaa990567656760050050000040000a980088a0777470000222200911111199114111991404119088882200007000000717000070777000007077007000070
00aa0000566656660005500000000000a988888a7777777700000000499999944999999444004994008800000000000000070000000000007000000000000000
7777777777777777777777777777777777cccccccccccccccccccc7700b000000000000000000000000000005500000000077000000000000000000000000000
77777777777777777777777777777777777cccccccccccccccccc777003700000000000000000000000000006670000000777700000777770000000000000000
777c77777777ccccc777777ccccc7777777cccccccccccccccccc7770003700000080000000000000aa000a06777700000777700007766700000000000000000
77cccc77777cccccccc77cccccccc7777777cccccccccccccccc77770003b000000e80000082800000a0baa06660000007737770076777000000000000000000
77cccc7777cccccccccccccccccccc777777cccccccccccccccc77770000b00000088000082e800000ab0aa05500000007737770077660000777770000000000
777cc77777cc77ccccccccccccc7cc77777cccccccccccccccccc777000730000b00b00088e800000003b0b06670000007733770077770000777767007700000
7777777777cc77cccccccccccccccc77777cccccccccccccccccc777000b30000bb03b0b888200000b03b0b0677770000773b770070000000700007707777770
7777777777cccccccccccccccccccc7777cccccccccccccccccccc7700730000b77377738820000007bb77b0666000000733bb77000000000000000000077777
cccccccc77cccccccccccccccccccc7700000000000000000000000000b3000000000000b0000000000000000000066677333377000000000000000000000070
cccccccc77cccccccccccccccccccc77aaa900000aaa0000000aa00000b700000000000700000000000000080007777673b3333700ee0ee000000000000000b0
cccc77cc77cc7cccccccccccc77ccc77a09a00000a9a0000000aa000000b700000800073000000000000008e000007667333333700eeeee00070000007000737
cccc77cc77ccccccccccccccc77ccc77a00aaaaa0a0aaaa0000aa0000000b000008800bb00000000800000e8000000553333b333000e8e00700300000b000b77
c7cccccc777cccccccc77cccccccc777a09a099a0a9a99a0000aa0000000b00000080033700000008e000780000006660333333000eeeee0777b007003700777
cccccccc7777ccccc777777ccccc7777aaa9090a0aaa90a0000aa0000007b000000b00033700b0008e000b00000777760004400000ee3ee07777030000b07777
cccc7ccc777777777777777777777777000000000000000000000000000b00000000b0077b0b30000b00730000000766007777000000b00077777b0000777777
cccccccc7777777777777777777777770000000000000000000000000000000000073b77777b37000b0b3b7000000055077777700000b0007777777007777777
73777777000000007777777777777777777777777777777700000000000000000000000077777777888808080777777042222222422222224222222200022000
03077777001111007111177711117771111177777111777700000000000000000000000077777777800000000077770002222224222222242222222000022000
0b0077770117171071cc777cccc777ccccc7771771c777170000000000000000000000007777777780c0c0c00002400000024000000000000002400000024000
0b7070770111991071c777cccc777ccccc777c1771777c170000077777700000000ff00077777777801c1c1c0004400000044000000000000004400000044007
00b000071117771171777111177711111777111777771117000775555557700000ff7f0077777777000101010004400000044000000000000004400000044777
00b700071117771177771111777111117771111777711117007555555555570000ffff007777777780c0c0c00004400000044000000000000004400000047777
000b7030011777107111111111111111111c111771111c17005566666566550000ffff0077777777001c1c1c0004400000044000000000000004400000777777
0000bb0011995990711111111111111111111117711111170755555555555570000ff00077777777800101010004200000042000000000000004200007777777
77777777101111017111111111111111111111177111111705555555555555505555555577777777707777774949494900022000422222220002200000022000
777707b0111717117111111c111111111111111771cc111705665500005566505555555577770770000777772222222200022000222222240002200000022000
777000b01111991171111111111cc1111111111771cc111705555000000555505555555577700070000777770002400000024000000240000002400070024000
770000300117771071c11111111cc11111111c1771111c1705665000000566505555555577000070000077070004400000044000000440000004400077044000
77000730011777107111111111111111111111177111111705555000000555500000000077000000000070070004400000044000000440000004400077744000
70707b000117771071111111111111111111111771c1111700555700007555000000000070000000000000070004400000044000000440000004400077777700
000bb0001195591071111111c1111111111111177111111700557777777755000000000000000000000000000004400000044000000440000004400077777770
00000000009009007111111111111111111111177111c11707777777777777700000000000000000000000000004200000042000000420000004000077777777
000000000000000071111111111111111111111771111117007777000000000000000000000000000000000000800000002ee8000007700000eee20007070700
00aaaaaa00000000711111111111111111111117711c111707000070000000000000000000000000000000000e88eee002ee88e0028888200eeef12070070070
0a99999900000000711111111111c1111111111771111117707700070000000000055500000000077000000088eeeeee08feee8821ff1fe20eeeff8060070060
a99aaaaa000000007111111cc1111111111111177111cc177077bb0700055500005757500000007777000000e8eeeeee781fee80effffeee0eeeff8706070600
a9aaaaaa007777007111111cc1111111111c11177111cc17700bbb0700575750005559900000077777770000eeeffffe78ffeee0eeeeee8e08eef18700686000
a99999990711117071c11111111111111111111771c11117700bbb07005559900057775000007777777770002ef1ff1208ffeee0eeeeee8888eeef8000070000
a99999997111111771111111111111111111111771111117070000700057775005577750007777777777770002888820021feee00eee88e00e88ee2000070000
a99999997111111777777777777777777777777777777777007777000557979000090900077777777777777000077000002eee0000000800008ee20000070000
aaaaaaaa7111111777777777777777777777777777777777004ccc00004c000000400ccc00000000000000000008808008888066000000000070807006700000
a49494a17111111771117771111177711111777771117777004ccccc004cc000004ccccc00000000000000000008808008800077000128000070807060000500
a494a4a17111111771c777ccccc777ccccc7771771c7771704200ccc042ccccc042ccc000000000000000000008888200808007700012880077787776000a5a9
a49444aa7111111771777ccccc777ccccc777c1771777c17040000000400ccc004000000000000000000000008282200080080771288888807778777066aaba5
a49999aa71111117777711111777111117771117777711170400000004000000040000000000000000000000080888000000087712888888008888806000a4a9
a49444997111111777711111777111117771111777711c1742000000420000004200000000077700007700000208280000008077000128800028882060000404
a494a444711111177111111111111111111111177111111740000000400000004000000000777770077777000008020000080077000128000002820006700404
a4949999711111177777777777777777777777777777777740000000400000004000000007777777777777700002000000200066000000000000200000000040
03522323525252232323232352525252520362000000425252232323232352525223232323232352525203525252525252526200000042525252525252035252
52036200002545253545263636462535354526364625354526460097a7425252525223330097254500000056d4d4d44252522323233325354513232333000042
5233050413233395737272a54252035252233300000042523395720073a5135262b472a59572a513525252525252525203523300000042525223232323232323
2323330000254525354595b4c1a526363646b100a526364695009602024252035262244400572545004300b1000000425262950000a52636469500a595000042
62950000a505720000727300135252526295b40000001333950073000000b41333c572000073000413232323235252525262b10000001323339500000000a512
3294950000264625354500c50000a595a595000000b400b4000012222252525203622545a6c125450000000000000013233300000000a5950000000000009742
6200a1000000730000720000041323233396f5000000b473000000000000e57273c572000000000054029500a5135252526200000000b4a595000097a7000042
6295000000c1a525354500c5000000000000000000c500c50000425252525252526225455700254500000000000000b4a5950011000000110000000041960242
62000000110000110073000031122222223294e397a7c500000011000000007300c573000011000055b1000000a54252526200000000e5000000001232000042
6200a10000000026364600c5002434343444d0e0d4d5d4d5d4f042035252525252332646c196254500000000000000f4a7009657000000540000001222222252
62a6829654d4d4540000110000420352035222329494f50000005400000097a2a3f4e3000054000055000011000042525262a60097a700000000001333000042
62a600a700c4d457b1b400c5002636363646111100c500c500001323235203526295c1b100572646000000000000572434343444000000551111114252525252
5222223256d4d455d4d454d4d442520352525252222232d4d5d455d4d5d41222222232111155d4d456d4d454d4d4420352522222223200000000001232d4d442
5222223200c500b400c5005700a524343434344400b500c50000b1b4b11323233300009700b1a595000000000000a52535353545d4d4d4552737471323235252
5203233395000056d4d455d4d413525252525223232333d4d4d456d4d4d442525252522232550000000000550000425252525203526200002100004262000042
5252523300c500c500c500c5000025353535354500c500c5000000c500a59500b4000094a6a7000096a6a721000000253535354500000055950000a595a51352
52620572000000b40000560000a54252525233949573b4000000b10000004203522323233356d4d4d4d4d455d4d4135252522323526200007100004262000042
03523395005700c5005700c5000025353535354500c500b5000000c500009796f5d396942434442434343444000000253535354500000056000011000000a542
52620073001100e50000b100000042525262a5050000c50000000000000042526254950004950000000000560000b142523395b1426211111111114262000042
5262950000b100c500c100c5000025353535354500c500c5000000b5000012222232244425354526363636460000002636363646000000b10000570000000042
52620000b357000000000000000013232333000000f3f50000000000000013233355000000000000000000b100000042629500001333d0e0e0e0f01333d4d442
52620000000000c500000057001126363636364600b500c5000000e50000425252622646253545b1000000b1000000244457b157000000000000540000d39642
5262000000b40000000000000000b4a59502d4d5d4123211000000000000b473a55600111111000092000000000000133300a10002b40000000000a595009742
52629700000000c5000000b1001222223200000000e500c500001111111142525252325426364600000000000000002545b100b4000000110000550000122252
5262970000c50092000000000000e50000b400c500426202111111110000c50000b400122232a68393a70000000000b4b4000000b4c500000000000000001252
526294a600000057000000000042035262004300000000b5000024343444425252526256b10000000000210000540025450043c5110000540000550011425252
035232e396f58393a700000000a2a7a7f3f582c596133312222222320000f4e396f5f3132333122222320000009700f4f50000a7f4f500717171717171004252
52522232d00000e5000011111142525262000000000097c5004125353545425252526295000000000011571111561126460000c5571111560000550012525252
525252222222222232000097f3122222222222222222225252520362d4f002949494949494125203526200000012222222321222223211111111111111114252
52520362a6d30000000024344442525262111111111112222232253535454252525262000097004196243434343434343434343434441232111155d442525252
525252035252520362d0f01222525203525203525252525252525262000012222222222232420352526200000042525252624252525222222222222222225203
525252522232d0e0e0f025354542520362243434344442525262253535454252525262000012222232253535353535353535353535454252223255d442525252
52525252525252526200004203525203525223232323232352035233000013232352520362132323233300000013235252624252232323232323525252525252
52525203526200000000253545132323332535353545132323332636364613525252620000425252622535353535353535353535354542525262560042035252
525252520352525233d4d4425252525252629500000000b1135262b100000212321323233395b4b1a595000000b1a5132333133395c1c1c1a594420352030352
525252522333d0d4d4d42535455795b4a526363636469596a6a7b4b1273747425252330000420352622636363636363636363636364642035262950013235252
525252525252526295000042035252525262000000000000a54262000000b11333b1b1a59500c51111110000000000b4b400a5020000000000a5132323232352
03525262950000000000263646b100f4a600c1b100a796949494f500b497a5132333950096425252522232579500000000a595b100a513235262000000a54252
52035223232352620000004252520352526211000011000000426200000000a5950000000000f4273747a600970000c5c50000b1000000000000b400c100b413
23232333d4d4d4f0243444244400001232a6a79796949412223294a6f494a696a6000096125252035252629500009796a6000011000000b34262a74100001352
525233b100a51333d4d4d442522323232333d0d4d454d4d4f01333000000970000a70000009694122222223202a600f4f5000000000000000000c5000000c500
0000a595000000002535452545001142522222222222225252522222222222222222222252525252525262000000243444a70054a70000b342522232a600b142
523395000000b1b4000000133395b40000b400000056a70000a59500000012222232000000122203525252621222222232023100000000000096f5000000f4a6
970000000000e0f02636462545d4f042520352522323232323232323525252525203522323235252525262d0e0f026364657115694a600b34252233302000042
62950000000000c5000000b10000c597a7c500000012320000000000000042525262d0e0f01323235252036242525252629500a7000000000024440000001222
32a6000000000000b1a5572545000042525223339500a595000000a51352525252233395b1a51323235262b200b31222222222222232b2b342620295b1000042
6200000000000057000000000000f49494f5a7000042620000004100000042525233000000b1b4a5425223331352520362111157111111111126460000004252
5232d0f002d4d4d4d4d4f02545110042523395b10000000000000000a51323233395b1000000b1b1a54262b200b34203525252525262b2b31333b10000000042
6200c700000000b100000000000012222222321111426211111232111111425262b100000000c500133395b4b142525252222222222222222222320000004252
52620000b40000000000002545d0d44262950000000000000000000000b100a59500000000000000001333b200b34252525252520362b200a595000000001142
62a60000970000000000000000004252525262d0f01333d0f01333d0e0f04203620000110000b500a59500c50042035252525223232323235203620021004252
5262d0e0b50000b7000096264600004262000000008484140067000000000000000000000000000000a5950000b34252035252232333b2000000000097215742
62949494940000000000000000001352525233000000b1000002950000001323330000570000c500000000b50013232323233395a55495a51352620071004252
5233a6d3f4a6a700009712223200114262000000142434344457001400009796a6a70000000000000000000000b31352525233c1000000000000000012222252
5222222232000000002100000000b142526295000000000000b100002100b400b40011540000b500000000c500b100b4b400b10000560000a542621111114252
62122222222222222232425233d4f042620000244425353545243444000012222232000014840000000000000000a54252629500000000000000000042525252
5252525233d4d4f0243444570000004203620043000000000097a79654a7c500c59754561100e500000000b5000097f4f5a7000000b10000001333d0e0f01323
331323232323232323331333b400004262a4002646253535452636460000425252330084244400000000000096a6004252620043007171717100000013525252
52520362a400000026364685000000420362005400005700001222325502f500f494561232000000000000c50000122222320000000097a70000b4000000b400
b4b1b1c1b1c1c1c1b1c1c1b1c5979642620000000026363646858585000042036200005425450057000000243444004252620000000000000000000000425252
525252620000000000858500000000425262a4560000850000425262551222222222324262000000000000b50000425203620000003112320000e5000096f5a7
f4a60097000000a7a7000097f494125262a6000000858585850000000096425262a400562646008500000026364600425262a400000000000000000000425252
52525262000000000000000000000042526200000000000000425262554252520352624262000000000000e50000425252620000000042620000000031122222
22222222222222222222222222225252523200000000000000000000001252526200000085850000000000858585004252620000000000000000000000420352
__label__
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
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
000000000000000000000000000000000cc000cc0cccccc00cc000cc0cccccc00cccccc008888880088888800888888000000000000000000000000000000000
000000000000000000000000000000000ccc00cc0ccccccc0cc000cc0ccccccc0ccccccc08888888088888880888888800000000000000000000000000000000
000000000000000000000000000000000cccc0cc0cc000000cc000cc0cc000000cc000cc08800088088000000880008800000000000000000000000000000000
000000000000000000000000000000000sssssss0ssss0000sss0sss0ssss0000sssssss02222222022220000220002200000000000000000000000000000000
000000000000000000000000000000000ss0ssss0ss0000000sssss00ss000000ssssss002222220022000000220002200000000000000000000000000000000
000000000000000000000000000000000ss00sss0ssssss0000sss000ssssss00ss00ss002200220022222200222222200000000000000000000000000000000
000000000000000000000000000000000ss000ss0sssssss0000s0000sssssss0ss00sss02200222022222220222222000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000007777777777777777777742424777777777777777777777777777777777777000000000000000000000000000000000
00000000000000000000000000000000077777777777777777777112121177777777777777777777777777777777777700000000000000000000000000000000
00000000000000000000000000000000001777777777777777777111111177777777777777777777777777777777771000000000000000000000000000000000
000000000000000000000000000000000011b11113777ccc77cc77110110177777777777777s7777771s7s77777s110000000000000000000000000000000000
0000000000000000000000000000000000011b1111b11sccccccc77001000ss777cc777777sss177s11s7s111s7s100000000000000000000000000000000000
00000000000000000000000000000000000013b111b311b3ccccc770000400sscccccc777ssss1s7s11ss7111sss000000000000000000000000000000000000
00000000000000000000000000000000000001b1111b111b3scccc700002000ccccccccsssss11sss1117s1017s0000000000000000000000000000000000000
0000000000000000000000000000000000000b11111b111b11scccc70404000777cccccsssss11s7s111s1100s70000000000000000000000000000000000000
0000000000000000000000000000000000000b0111b011b1101sccc7020200007777ccccs66611ss7101s1000ss0000000000000000000000000000000000000
000000000000000000000000000000000000b30010001b31100scccc040400000cc77ccc6661100ss001110000s0000000000000000000000000000000000000
000000000000000000000000000000000000b00000000b11000ssccc777770000ccs0sc776s1000ss000110000s0000000000000000000000000000000000000
000000000000000000000000000000000000b00000000b100a00scc77ccc0000cccs0077csss000s0000100000s0000000000000000000000000000000000000
0000000000000000000000000000000000000b00000000b0a290scccccss0000cccs000ccsss000s0000000000s0000000000000000000000000000000000000
000000000000000000000000000000000000000000000000a990sccccss0000077ccs00cccsss00s000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000777777cccs0s000000777700ccc666000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000ccc77cc000000000sc770scc7760000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000ccccs0000000000cc00s7777s0000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000cc00000000000c0007777cs0000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000c000000000000000077ccc00000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000scc000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000cc000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000sc000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000c000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000eee00000eee0000000000000ee00eee0eee0eee00ee0eee00ee0eee00e000ee000000ee0e0e0eee0000000000000000000000
00000000000000000000000e0e000e00000e0e0000000000000e0e00e00e0e0e000e0000e00e0e0e0e0e000e0000000e000e0e00e00000000000000000000000
00000000000000000000000e0e0eee00000e0e00000eee00000e0e00e00ee00ee00e0000e00e0e0ee000000eee00000e000e0e00e00000000000000000000000
00000000000000000000000eee0e0000000e0e0000000000000e0e00e00e0e0e000e0000e00e0e0e0e0000000e00000e000e0e00e00000000000000000000000
000000000000000000000000e00eee00e00eee0000000000000eee0eee0e0e0eee00ee00e00ee00e0e00000ee0000000ee00ee00e00000000000000000000000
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
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
01110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101110111011101

__gff__
000000000000000000000000000a0a0a0002000000200000000000020000000005050505050505022020200202000000050505050000000220202002022002020200131313130202000300020202020202001313131302020202020a020202020000131313130000000202000000000000001313131300000002020000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
25252525302525252525302525252525252525252530252525252662636424252525302525323232323232323025252525330000000000005a24252532330000000000000000000000005a31322525252525323232323232252530252530302525252526590000005c005a313232323233590000003125253233626363645253
30252525252525252525252525252530252525252532323232252659005a2430252525252659272700370027312525302659000000000000003132335900000000000000000000000000001b5a242525252659001b1b004b242532323232323232323233000000005c00004b5a594b5a59000000005a313359000000005a6263
2525252525252525253025252525252525302525335927275a2426001a0024252530253233002737000000275a24253233001a0000000000005a594b0000000000000000000000000000000000312530302600001111005c313359000000004b004b004b000000005c00005c00794f6a797a00000000452b0000000000003b21
2525252525252525252525252525252525252526500027270031330000002425253233501b0037001100003700313349496a7a00000000000000005c00000000000000000000000000000000005a3132323300004244005c5a5900000011005c005c005c000000005c00005c0020212222230d000000652b0000111100003b24
253025252532323232322525253025252532323300002737005a45000000242526594b000000007920110000114949494949496a000000000000005c0000000000000000000000000011000000004b00004b000052544d5d4d4d4d5d4d454d4d4d5d4d5d4d4d4d4d5d4d4d4e005a24252526000000001b00003b21232b003b24
2525252533273700375a313232323232332740590000270000005500003b313233005c0000000021235b4d4d5b49492122222320000000000000005c0000000000000000000000000045000000005c00005c00006264135e0000005c00650000005c005c000000005c00005c000024252526110000000000003b24262b343b24
252525263727000000005a593727370037370000000037000000650000004949496a5c0000001131335c00005c21222525302659000000000000007500000000000000000000004c4d554d4d4d4d4e00007500001b1b00000000005c001b0000005b0e5b000000005c00005c000024253025231111111100003b24262b003b24
2525252600370000000000007937797a2a797a00000000000000202b0000212222235b4d4d4d5b21235c11115c24252525253300000000000000001b0000000000000000696a005c0065000000007500001b0000000000000000005c00000000005e005c000000005c7f005c00002425252525222222232b003b24262b003b24
252525337900006100007a69212222222222230000000000000045000000242530265e0000004f24265d0e0e5d31323232335900000000000000000000002c00002c00002123005c001b000000001b0000000000000000000000005e000000000000005e000000004f6a794f6a7a2425252525303232332b003b31332b003b24
25252649496a79717a69494924252525252533000000000000005500003b31252526000000132125265c00005c5a594b4b270000000000000000000000003c7a7a3c000024267a5c0000000000000000000000000000000000000000000000000000000000000000212222230d0f31252532323359004b000000004b00003b31
30252649494949494949494924253025302659000011110000006500000040242526000000132430265c00295c00005c5c37000000000000000000002c00494949496a692430235c007a002c000000000000000000000046470000000000000000000000000000112425302600004b31334b5a5900005c000000005c00000021
25252523494949494949492125252525252611000021230000004b00000000313233000000132425265f38394f6a7a4f5f7a000000000000000000793c694949494949212525265f69496a3c7a002c000000000000007956577a0000000000000000000000000020313232336a7a5c5a594c4d4d4d4d4d4d4d5d4d4d4d4d4d24
25252525222222222222222525252525252523111131330000005c000000004b5a590000003f2425252222222349494949497a00000000000000004949494949494920242525252349494949496a3c797a00000000002122222300000000002c00000000000000212222222223495f7a695f140000000011005e001100000024
252525252525252530252525252525252525252222222300003f5f79007a2a4f6a2800000021252525253025252222222349496a7a000000000000204949212222222230252525252223494949494949496a002c0079242525266a000000003c797a000011000024252525252522222222222311000000450000004511111124
25252525252525252525252525252525252525253025264d0f2122222349212222235b0e5b2425252525252525252530252349494979000079007a21222225302525252525252525253022222349494949496a3c694924252525236a696a694949490d0f206a6924302525252525252525252523111111651111115549494931
252530252525252525252525252525252525252525252600002425302649242525265c005c242525302525252525252530252222230d4d4d0e4d0f242525252525252525252525252525252525222222234949494921252525302649494949212223000049494924252525252525252525253025222222222223496549494949
252532323232323232302525323225252530253232323300002425323349242525265c005c31252525252525302525252525252526000000000000242530252525253232323232323232253025252525264949494931323232252649494949243026000049494931252525252530252525252525252525252526494949494949
25265937274059005a313233595a313232323350274b270000313327375a313025265f7a5c5a24253232323232322525252530323300000000000024252525252533591b0000001b4b5a313232322530264243434344751c5a24252222222225252679005a49595a312530252525252525252525252525323225222349494949
2533000037000016001b272700005a4949205900375c27000f20593700002724302523205d4d2426495937275a4931323232335937000000000000313232252526590000000000005c00004b001b31323352535353541c0000313232322525252525237a00597a00492425252525252525253025252533595a31252522222222
2650000011110000000027370000005a5937793f6a5c3700001b000000002724253233595c00313349000037795a595a5927370000000000000000727374242526000000000000005c00005c00001b424462636363640000001c5a595a24252525252522222320005a313232322530252532322525265900005a242532322525
260000002123001100002700792a3f3e3a694949495f00000000287a0000372426504b005c00204959000069493e7a3a7a370029000000000000001b5a75313233007a00000000007500005c000000525445591c001b000000000000693132323232253025335900002059001b31323233591b312526000000002426591b3125
264d5b0024264d0e4e003700202122222222222222230000000021230000002426005b0e5b00404900003f4949212222236a38390000000000000000001b5a594b692011111100001c00007500000052545900000000000000000000424343434344242526590000001c0000001b005a5900005a2426007e0000242600001b24
26005c00242600005c1111005a2425302525323232334d4d4d5d24264d5d4d2426005e005c0000590000212222253025252321236a00000000000000000000794f494921222300000000001c00000052540000000000000000000000626363636364242526001a00000000000000797a3d790000242600000000242600000024
260e5d4d24264d4d4d0e0e4d4d313232323359275a590000004c31334d4d4d24260000005b0e0000000031323232252530263133496a7900007a0000000069727373743132334d4d4d4d4d4d4d4d0f626400000000000000000000004b1c42434421252526000000000000110000212222230d0f24260d0e0e0f313300000024
26005c0031330000160000000040594b4b37002700000000005e402000000024260000005c00000000004b27375a3125252522222223212222230d4d4d0f212222222222222300000000007a0000795a5900000000114244000000005c00525354243025267500000000004500002425252600003133000000004b1b00000024
26004c0e20590000000000000000005c5c000037000000160000004b00000031330000005e00000000005c3700002724252530252533313232330000007a24252525253032334d4d4d4d4d750d0f4243434400000045525400000000750062636424253233424344000000554d4d3125252600001b1b000000005c0079000024
26005e001b0000000000000000797a4f5f2a7a00000000000000005e0000005a590000000000000000005e00000037242525323233594b1b004b000069492425252525331b0000000000001b00005253535400000065626400000000007900005a3133595a6263644d4d4d6500005a24253300001111000012005c6920000024
2600000000000011111100000049494949212300000000000000000000003a7a28007a0000000000000000007d0000242533595a59005c00005c0069494924253025265900000000000000000000525353541111114243440000000000207a696a5a5900001b1b1c0000001b000000313359007a21234d4d454d4d21230d0f24
3300120000000042447500003f492122233133000000000000693e00000f212222222300000000000000002a000079242649000000005c00695f694921222525252526000000004243440000000052535354424344525354797a00000021222222230d0e00000000000000000000005a5900694924267a00556a692426000024
231175111111116264450000212225252522230000002a0000212300000024252530261111111100000000212222222526496a0000005c694949494924253025252526000011115253540000000052535354525354525354424400000024252525266a790000000000000011000000797a7921222526206a6521222526000024
252222222222222223651111243025253025260d0e0f20111131331111112425252525222222231111111124252525253022230000004f4921222222252525252525260000424452535411111111525353545253545253545254000000242525252522230000797a000000450000002122222525252642434424252526000024
2525252530252525252222222525252525252600000021222222222222223025252525252530252222222225252525252525260000002122253025252525252525252600005254525354424343445253535452535452535452540d0e4d242525253025260d0f4244000000554d4d4d2425252525252652535424252526000024
__sfx__
000200002f6502b6402963026620226301f6452f1501d0652a17017075271701307523170110751e1700e0751a1600c065161500804512130050253f6003f6003f6003f6003f6003f6003f6003f6003f6003f600
0402000011051130501a0502405000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
050300000d05110050160502205000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
020200000642008420094200b420224402a4703c6703b6703b6703967036670326702d6702866024660216501d6501a64016640116300e6300b62007620056100361010600106000060000600006000060000600
000400000f1701e170121702217017170261701b1602c160211503115027140361402b1303a130301203e12035110001000010000100001000010000100001000010000100001000010000100001000010000100
000300002e67309670096600965008640076300662005615356003460034600346003460034600346003560035600356003560035600346003460034600336003360033600336000060000600006000060000600
00030000245700e5702d5701657034570205603b560285503f5402f520285101d5101051003510005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500
00020000102101221014210162101a220202202623032240322403420000200002000020000200002000020000200002000020000200002000020000200002000020000200002000020000200002000020000200
00030000071610a1610e1611016116161221612f1602f1502c1402c1402f1302f1302c1202c1202f1102f1152c100001000010000100001000010000100001000010000100001000010000100001000010000100
0303000005110071303f6403f6403f6303f6203f6103f6153f6003f6003f600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600
02100020017750060501775017053b655017750160500605017750060501705076053b655006050177500605017750170501775006053b655017750160500605017750060525605016053b655256050177523655
052000001d5401d5401d5301d520185401854018530185201b5301b52022540225461f5351f53016540165401d5401d5401d502135611853018530185021f561245502252016540135201d5401b5221854018540
11100000077700776007750117000777007760037510f7700a7700a7600a7500a7000a7700a7600575005740037700376003700037500c7700c7601175016770167600f771057500a77005750037510a7700a760
0e0400000c4511c0611047123071194712c0712147137071284723b0722c4723e062314523f042314323f032314223f022314223f022314123f012314123f012314123f012314123f01500400007000040000400
00040000306532405330653306103061018615376003760000654000003065424800248002480000000000003c6040c6012460113005260041a0010e0010200425001190010d00424001180010c004180010c001
02030000096450e655066550a6550d6550565511655076550c655046550965511645086350d615006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
051000001f47518475274752740027400244001d400264002a4001c40019400004000040000400004000040000400004000040000400004000040000400004000040000400004000040000400004000040000400
051000002953429554295741d540225702256018570185701856018500185701856000500165701657216562275142753427554275741f5701f5601f500135201b55135530305602454029570295602257022560
001000200a0500a0300f0510f0300a0400a020110501103007000070001105011030070400702000000000000a0700a0500f0700f0500a0600a0401307113050000000000013070130500f0700f0500000000000
042000002254022530225201b5112454024530275501f5202b5402252027550225202954029530295201651022540225302b5401b530245422453227540185301d5401d5301f5521f5421f5301d5211d5401d530
0308002001770017753f6253b6003c6003b6003f6253160023650236553c600000003f62500000017750170001770017753f6003f6003f625000003f62500000236502365500000000003f625000000000000000
052000200a5400a5300a5201153011520115101b5401b53018552185421853213540135401353013520135100f5400f5300f52011530115201151016542165321355013540135301352013510135101351013500
051000202e550375502e530375302e520375202e51037510225502b550225302b5301d550245501d530245301f550275501f530275301f5202752029550305502953030530295203052029510305102951030510
010600001857035572355723556235552355423553235522355153550000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500
18180020297502e710297402e710297302b710297202b7102e750297102e74027750247102774024710277202e750297102e740297102e7302b7102e7202b7102e710247302b7402973029730247102974024710
5118002005570055700557005570055700000005570075700a5700a5700a570000000a570000000a5700357005570055700557000000055700557005570000000a570075700c5700c5700f570000000a57007570
030c00103b6352e6003b625000003b61500000000003360033640336303362033610336103f6003f6150000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1d0c002024752307132b7523071024742307002b74237700247223a7102b7223a71024712357102b712357101d75233710247523c7101d7423771024742337001d72235700247222e7101d7122e7102471237700
691800200c5700c5600c550005001157011560115500c5000c5700c5600f5710f56013570135600a5700a5600c5700c5600c550005000f5700f5600f550005000a5700a5600a5500f50011570115600a5700a560
691800200c5700c5600c55000500115701156011550005000c5700c5600f5710f56013570135600f5700f5600c5700c5700c5600c5600c5500c5300c5000c5000c5000a5000a5000a50011500115000a5000a500
1d0c002024770247702e760247502e7102e710247502e7102971029710247502971024750377003770037700227722277222765227001f7721f7721f765247002277222772227650070027772277722776500700
1d0c002024770247702e760247502e7102e710247502e71029710297102475029710247502470024700247002b7722b7722b7622b755247002470024750277002e7722e7722e7622e7522b7102b7102b7102b700
1d0c0000247702477024772247722476224752247422473224722247120070000700007000070000700007002e7002e7002e7102e710357103571033711337102b7102b7102b7102b70030710307123071230712
010c00200c7320c7320c7220c7220c7120c7120c7120c7020c7320c7320c7220c7220c7120c7120c7120c70207732077320772207722077120771207712077020a7320a7320a7220a7220a7120a7120a7120a702
000c00000c7300c7300c7200c7200c7100c7100c7103a7000c7300c7300c7200c7200c7100c7100c7103f7000a7300a7201373013720077300772007710117000a7300a7200a7103c7000f7300f7200f7103a700
120200000642008420094200b420224402a4703c6713e370396713f370366713b3702f67135360246612d3501d65123340166411f3300e63114320076210d3100361109310107000060000600006000060000600
000c00000c7300c7300c7300c7200c7200c7200c7100c7100c7100c71000700007000070000700007000070000700007000070000700007000070000700007000a7000a7000a7000a7000a7310a7300372103720
041000000c4400c4300c4200c4100f4400f4300f4200f410184401843013440134301844013440164301d45022450224502245022440224302242022410224051840018400134001340016400164001d4001d400
010c0000244752b47530475244652b46530465244552b45530455244452b44530445244352b43530435244252b42530425244152b41530415244052b40530405244052b405304053a4052e405004050040500405
031000102f65501075010753f615010753f6152f65501075010753f615010753f6152f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
010300000511007130146403f5403f5303f5203f5103f5153f6003f6003f600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600
05080020247753077524745307451b765277651f7752b7751f7452b7451f7352b7351f7252b7251f7152b7151b775277751b745277451b735277351d775297751d745297451d735297351f7752b7751f7452b745
002000200c5650c5650c5550c5550c5450c5450c5350a5310f5650f5650f5550f5550f5450f5450f5351653113565135651355513555135451354513535135351352507540165701356113550135420f5600f550
00100000075750756507555075450f5650f5550c5750c5650c5550c5450c5350c52507575075650755507545075750756507555075450c5650c55511575115651155511545135651355516575165651655516545
040800201f7752b7751f7452b74518755247551b775277751b745277451877524775187452474518735247351b775277751b745277451d735297351d725297251f7752b7751f7452b7451f7352b7351b75527755
00100020115751156511555115451356513555185751856518555185451d5651d5550f5651854513575165550f5750f5650f5550f5451156511555165751656516555165451b5651b555225751f5451856513535
03100010010752f655010753f6152f6553f615010753f615010753f6152f655010752f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
031000100107501075010753f6152f6553f6153f61501075010753f615010753f6152f6553f6152f6553f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
052000002974029740297302b731297242b721297142b71133744307412e7442e73030744307302b7412b7302e7442e7402e730307312e724307212e724307212b7442e7412b7342e7212b7442b7402973129722
000800202471524715247252472524735247352474524745247552475524765247652477500705247750070524765007052476500705247550070524755007052474500705247350070524725007052471500705
000800201f7151f7151f7251f7251f7351f7351f7451f7451f7551f7551f7651f7651f775007051f775007051f765007051f765007051f755007051f755007051f745007051f735007051f725007051f71500705
040500000373005731077410c741137511b7612447030471275702e5712447030471275702e5712446030461275602e5612445030451275502e5512444030441275402e5412443030431275202e5212441030411
002000200c5750c5650c5550c5450c5350a5650a5550a5450f5750f5650f5550f5450f5350c5650c5550c5450c5750c5650c5550c5450c5350a5650a5550a5450f5750f5650f5550f5450f535115651155511545
002000001357513565135551354513535115651155511545165751656516555165451653513565135551354513575135651355513545135350f5650f5550f5450c55011531165650f54516572165520c5700c555
4d0300001f4302b43022430294301f4202b42022420294201f4102b41022410294101f4002b400224002940000400004000040000400004000040000400004000040000400004000040000400004000040000400
040b00002955500500295453057030560305551350524500245050050013505245002450500500005002450024505005000050000500005000050000500005000050000500005000050000500005000050000500
4c1000003c5753c5453c5353c5253c5153c5153c5153c5153a5753a5553a5453a5353a5253a5253a5153a51537575375553754537545375353753537525375253751537515335753355533545335353352533515
4c1000003557535555355453553535525355253057530565375553753533575335553354533535335253352529575295452953529525295152951524575245552454524545245352453524525245252451524515
000700000c05318653246440061200612000000000000000301032b1002e10035100241042b1042e1043510500603186030c601006050060324600186012460524300246033230131301303012b3010000000000
040300002f45032450314502e4502f45030450004000040001400264002f40032400314002e4002f400304003b4303e4303d4303a4303b4303c43000400004000040000400004000040000400004000040000400
0310000003625246150060503615246251b61522625036150060503615116253361522625006051d6250a61537625186152e6251d615006053761537625186152e6251d61511625036150060503615246251d615
481000201a6101a6101a6101a61019610196101861016610126100f6100d610076100361001610006100061000610006100061003610086100c61011610126101661018610196101b6101b6101c6101c6101c610
49500000180351b0051b0251b0052403524005240051b0001803413020160101d02022035270002700027000180351b0051b0251b005240351600022000220001803413020160102202029035100001000010000
000c00001f033210313c021276003c00100604070040c0013e0043d0013c0013a0013b0013a0013900138001370013600135001340013300132001300011f00100604006010c60118601246010c6010060100605
__music__
01 554a1644
00 0a160c44
00 0a155644
00 0a0b0c44
00 14131244
00 0a160c44
00 0a160c44
02 4a111244
01 18595a44
00 18191a44
00 1c1b1a44
00 1d1b5a44
00 1f211a44
00 1f1a2144
00 1e1a2244
02 205a2444
01 41422944
00 41422944
00 6a672c44
00 6a672c44
00 6f2b2944
00 6f2b2c44
00 2f2b2944
00 2f2b2c44
00 2e2d3044
00 6e2d3044
00 34312744
02 35326744
01 3d7e4344
00 3d7e4344
00 3d4a4344
02 3d3e4344
01 387a7c44
00 397b7c44
01 387a3c44
02 397b3c44
01 12424344
00 120a4344
00 120a1544
00 0a160c44
00 14160c44
00 120a0b44
00 122a1344
00 2f2a6f44
00 2f2a2b44
00 2f2a2d44
00 2f2b2944
00 2f2b2c44
00 2f2b2944
00 2f2b2c44
00 2e2d3044
00 3d2d3044
00 3d713044
00 3d727044
00 3d6a7044
00 3d6a7044
00 3d187044
00 18191a44
00 1c1b1a44
00 1d1b1a44
00 1f211a44
00 1f1a2144
00 1e1a2244
02 20522444

