pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- ~waffle house~
-- maddy thorson + noel berry

-- meow :3

-- mod by ahumanhuman
-- gl to the tassers /hj

-- cool gradient generation
-- help by my brother

-- uh ignore that i duplicated
-- all the code twice *shhhh*

-- globals --
-------------

--function

function make_gradient()
	poke(0x5f55,0x80)
	cls(1)
	local c={[0]=8,8,9,10,11,12,14,14}
--	local c={[0]=8,8,9,11,14,1}
--	local c={}
--	for i=1,50 do
--		add(c,rnd"16")
--	end
	local s=128
--	local g=5.5
	local g=2*#c-1
--	local cir=rnd()<0.5
	local cir=true
	local ox=rnd(128)
	local oy=rnd(128)
	err=0
	for y=0,s-1 do
		for x=0,s-1 do
			local r
			if cir then
				r=(sqrt((x-ox)^2+(y-oy)^2)/2/(s-1))*g
			else
				r=((x+y)/2/(s-1))*g
			end
			r-=err
			local ch=flr(r)
			err=ch-r+rnd()/2
			pset(x,y,c[ch+1])
		end
--		flip()
	end
	poke(0x5f55,0x60)
--	?"\#0"..stat"1",50,1,7
	
--	cls()
--	poke(0x5f54,0x80)
--	spr(0,0,0,16,16)
--	poke(0x5f54,0xa0)
--	flip()
--	stop()
	
--	cstore(0x0,0x8000,0x2000,"test.p8")
end

function gmap()
	
	-- draw to 3rd texture
	poke(0x5f55,0xc0)
	
	-- draw gradient
	poke(0x5f54,0x80)
	spr(0,0,0,16,16)
--	cstore(0x0,0xc000,0x2000,"test.p8")

	poke(0x5f54,0xa0)
	
	local before=peek(0x5f36)
	poke(0x5f36,before|0x8)
	
	palt(7,true)
	map(room.x*16,room.y * 16,0,0,16,16)
	palt()
	poke(0x5f36,before)
	
	poke(0x5f54,0x00)
	
	-- end texture
	poke(0x5f55,0x60)
	
	poke(0x5f54,0xc0)
	palt(1,true)
	palt(0,false)
	spr(0,0,0,16,16)
	palt()
	poke(0x5f54,0x00)
end

function make_map_spritesheet()
	poke(0x5f55,0xa0)
	
	cls(1)
	pal(12,7)
	pal(5,1)
	sspr(0,16,64,16,0,16)
	pal(7,1)
	spr(72,64,32)
	pal()
	
--	rectfill(64,32,71,39,7)
	
	poke(0x5f55,0x60)
	
--	cstore(0x0,0xa000,0x2000,"test.p8")
end

room = { x=0, y=0 }
objects = {}
types = {}
freeze=0
shake=0
will_restart=false
delay_restart=0
got_fruit={}
has_dashed=false
sfx_timer=0
has_key=false
pause_player=false
flash_bg=false
music_timer=0

k_left=0
k_right=1
k_up=2
k_down=3
k_jump=4
k_dash=5

timers=false
menuitem(3,"toggle timers",function()
	timers = not timers
end)

function deepcopy(tbl, visited)
	if type(tbl) ~= "table" then return tbl end
	if visited and visited[tbl] then
		return visited[tbl]
	end

	local vis = visited or {}
	local res = {}
	vis[tbl] = res
	for k, v in pairs(tbl) do
		if k~="type" then
			res[deepcopy(k, vis)] = deepcopy(v, vis)
		else
			res[k] = v
		end
	end
	return setmetatable(res, getmetatable(tbl))
end

function do_checkpoint()
	local p
	foreach(objects, function(o)
		if o.type == player then
			p = true
		end
	end)
	if p then
		chkp = {
			objs=deepcopy(objects),
			core_mode = core_mode
		}
	end
end
menuitem(1,"checkpoint",do_checkpoint)
menuitem(2,"reset checkpoint",function()
	chkp=nil
end)

-- entry point --
-----------------

function _init()
	make_gradient()
	make_map_spritesheet()
	title_screen()
end

function title_screen()
	got_fruit = {}
	for i=0,29 do
		add(got_fruit,false) end
	frames=0
	deaths=0
	max_djump=1
	core_mode=true
	start_game=false
	start_game_flash=0
	music(40,0,7)
	
	load_room(7,3)
end

function begin_game()
	frames=0
	seconds=0
	minutes=0
	music_timer=0
	start_game=false
	music(0,0,7)
	load_room(0,0)
end

function level_index()
	return room.x%8+room.y*8
end

function is_title()
	return level_index()==31
end

-- effects --
-------------

clouds = {}
for i=0,16 do
	add(clouds,{
		x=rnd(128),
		y=rnd(128),
		spd=1+rnd(4),
		w=32+rnd(32)
	})
end

particles = {}
for i=0,24 do
	add(particles,{
		x=rnd(128),
		y=rnd(128),
		s=0+flr(rnd(5)/4),
		spd=0.25+rnd(5),
		off=rnd(1),
		c=6+flr(0.5+rnd(1))
	})
end

dead_particles = {}

-- player entity --
-------------------

player = 
{
	init=function(this) 
		this.p_jump=false
		this.p_dash=false
		this.grace=0
		this.jbuffer=0
		this.djump=max_djump
		this.dash_time=0
		this.dash_effect_time=0
		this.dash_target={x=0,y=0}
		this.dash_accel={x=0,y=0}
		this.hitbox = {x=1,y=3,w=6,h=5}
		this.spr_off=0
		this.was_on_ground=false
		create_hair(this)
	end,
	update=function(this)
		if (pause_player) return
		
		local input = btn(k_right) and 1 or (btn(k_left) and -1 or 0)
		
		-- spikes collide
		if spikes_at(this.x+this.hitbox.x,this.y+this.hitbox.y,this.hitbox.w,this.hitbox.h,this.spd.x,this.spd.y) then
		 kill_player(this) end
		 
		-- bottom death
		if this.y>128 then
			kill_player(this) end

		local on_ground=this.is_solid(0,1)
		local on_ice=this.is_ice(0,1)
		
		-- smoke particles
		if on_ground and not this.was_on_ground then
		 init_object(smoke,this.x,this.y+4)
		end

		local jump = btn(k_jump) and not this.p_jump
		this.p_jump = btn(k_jump)
		if (jump) then
			this.jbuffer=4
		elseif this.jbuffer>0 then
		 this.jbuffer-=1
		end
		
		local dash = btn(k_dash) and not this.p_dash
		this.p_dash = btn(k_dash)
		
		if on_ground then
			this.grace=6
			if not core_mode and this.djump<max_djump then
			 psfx(54)
			 this.djump=max_djump
			end
		elseif this.grace > 0 then
		 this.grace-=1
		end

		this.dash_effect_time -=1
  if this.dash_time > 0 then
   init_object(smoke,this.x,this.y)
  	this.dash_time-=1
  	this.spd.x=appr(this.spd.x,this.dash_target.x,this.dash_accel.x)
  	this.spd.y=appr(this.spd.y,this.dash_target.y,this.dash_accel.y)  
  else

			-- move
			local maxrun=1
			local accel=0.6
			local deccel=0.15
			
			if not on_ground then
				accel=0.4
			elseif on_ice then
				accel=0.05
				if input==(this.flip.x and -1 or 1) then
					accel=0.05
				end
			end
		
			if abs(this.spd.x) > maxrun then
		 	this.spd.x=appr(this.spd.x,sign(this.spd.x)*maxrun,deccel)
			else
				this.spd.x=appr(this.spd.x,input*maxrun,accel)
			end
			
			--facing
			if this.spd.x!=0 then
				this.flip.x=(this.spd.x<0)
			end

			-- gravity
			local maxfall=2
			local gravity=0.21

  	if abs(this.spd.y) <= 0.15 then
   	gravity*=0.5
			end
		
			-- wall slide
			if input!=0 and this.is_solid(input,0) and not this.is_ice(input,0) then
		 	maxfall=0.4
		 	if rnd(10)<2 then
		 		init_object(smoke,this.x+input*6,this.y)
				end
			end

			if not on_ground then
				this.spd.y=appr(this.spd.y,maxfall,gravity)
			end

			-- jump
			if this.jbuffer>0 then
		 	if this.grace>0 then
		  	-- normal jump
		  	psfx(1)
		  	this.jbuffer=0
		  	this.grace=0
					this.spd.y=-2
					init_object(smoke,this.x,this.y+4)
				else
					-- wall jump
					local wall_dir=(this.is_solid(-3,0) and -1 or this.is_solid(3,0) and 1 or 0)
					if wall_dir!=0 then
			 		psfx(2)
			 		this.jbuffer=0
			 		this.spd.y=-2
			 		this.spd.x=-wall_dir*(maxrun+1)
			 		if not this.is_ice(wall_dir*3,0) then
		 				init_object(smoke,this.x+wall_dir*6,this.y)
						end
					end
				end
			end
		
			-- dash
			local d_full=5
			local d_half=d_full*0.70710678118
		
			if this.djump>0 and dash then
		 	init_object(smoke,this.x,this.y)
		 	this.djump-=1		
		 	this.dash_time=4
		 	has_dashed=true
		 	this.dash_effect_time=10
		 	local v_input=(btn(k_up) and -1 or (btn(k_down) and 1 or 0))
		 	if input!=0 then
		  	if v_input!=0 then
		   	this.spd.x=input*d_half
		   	this.spd.y=v_input*d_half
		  	else
		   	this.spd.x=input*d_full
		   	this.spd.y=0
		  	end
		 	elseif v_input!=0 then
		 		this.spd.x=0
		 		this.spd.y=v_input*d_full
		 	else
		 		this.spd.x=(this.flip.x and -1 or 1)
		  	this.spd.y=0
		 	end
		 	
		 	psfx(3)
		 	freeze=2
		 	shake=6
		 	this.dash_target.x=2*sign(this.spd.x)
		 	this.dash_target.y=2*sign(this.spd.y)
		 	this.dash_accel.x=1.5
		 	this.dash_accel.y=1.5
		 	
		 	if this.spd.y<0 then
		 	 this.dash_target.y*=.75
		 	end
		 	
		 	if this.spd.y!=0 then
		 	 this.dash_accel.x*=0.70710678118
		 	end
		 	if this.spd.x!=0 then
		 	 this.dash_accel.y*=0.70710678118
		 	end	 	 
			elseif dash and this.djump<=0 then
			 psfx(9)
			 init_object(smoke,this.x,this.y)
			end
		
		end
		
		-- animation
		this.spr_off+=0.25
		if not on_ground then
			if this.is_solid(input,0) then
				this.spr=5
			else
				this.spr=3
			end
		elseif btn(k_down) then
			this.spr=6
		elseif btn(k_up) then
			this.spr=7
		elseif (this.spd.x==0) or (not btn(k_left) and not btn(k_right)) then
			this.spr=1
		else
			this.spr=1+this.spr_off%4
		end
		
		-- next level
		if this.y<-4 and level_index()<8 then next_room() end
		
		-- was on the ground
		this.was_on_ground=on_ground
		
	end, --<end update loop
	
	draw=function(this)
	
		-- clamp in screen
		if this.x<-1 or this.x>121 then 
			this.x=clamp(this.x,-1,121)
			this.spd.x=0
		end
		
		set_hair_color(this.djump)
		draw_hair(this,this.flip.x and -1 or 1)
		spr(this.spr,this.x,this.y,1,1,this.flip.x,this.flip.y)		
		unset_hair_color()
	end
}

psfx=function(num)
 if sfx_timer<=0 then
  sfx(num)
 end
end

create_hair=function(obj)
	obj.hair={}
	for i=0,4 do
		add(obj.hair,{x=obj.x,y=obj.y,size=max(1,min(2,3-i))})
	end
end

set_hair_color=function(djump)
	pal(8,(djump==1 and 8 or djump==2 and (7+flr((frames/3)%2)*4) or 12))
end

draw_hair=function(obj,facing)
	local last={x=obj.x+4-facing*2,y=obj.y+(btn(k_down) and 4 or 3)}
	foreach(obj.hair,function(h)
		h.x+=(last.x-h.x)/1.5
		h.y+=(last.y+0.5-h.y)/1.5
		circfill(h.x,h.y,h.size,8)
		last=h
	end)
end

unset_hair_color=function()
	pal(8,8)
end

player_spawn = {
	tile=1,
	init=function(this)
	 sfx(4)
		this.spr=3
		this.target= {x=this.x,y=this.y}
		this.y=128
		this.spd.y=-4
		this.state=0
		this.delay=0
		this.solids=false
		create_hair(this)
	end,
	update=function(this)
		-- jumping up
		if this.state==0 then
			if this.y < this.target.y+16 then
				this.state=1
				this.delay=3
			end
		-- falling
		elseif this.state==1 then
			this.spd.y+=0.5
			if this.spd.y>0 and this.delay>0 then
				this.spd.y=0
				this.delay-=1
			end
			if this.spd.y>0 and this.y > this.target.y then
				this.y=this.target.y
				this.spd = {x=0,y=0}
				this.state=2
				this.delay=5
				shake=5
				init_object(smoke,this.x,this.y+4)
				sfx(5)
			end
		-- landing
		elseif this.state==2 then
			this.delay-=1
			this.spr=6
			if this.delay<0 then
				destroy_object(this)
				init_object(player,this.x,this.y)
			end
		end
	end,
	draw=function(this)
		set_hair_color(max_djump)
		draw_hair(this,1)
		spr(this.spr,this.x,this.y,1,1,this.flip.x,this.flip.y)
		unset_hair_color()
	end
}
add(types,player_spawn)

spring = {
	tile=18,
	init=function(this)
		this.hide_in=0
		this.hide_for=0
	end,
	update=function(this)
		if this.hide_for>0 then
			this.hide_for-=1
			if this.hide_for<=0 then
				this.spr=18
				this.delay=0
			end
		elseif this.spr==18 then
			local hit = this.collide(player,0,0)
			if hit ~=nil and hit.spd.y>=0 then
				this.spr=19
				hit.y=this.y-4
				hit.spd.x*=0.2
				hit.spd.y=-3
--				hit.djump=max_djump
				this.delay=10
				init_object(smoke,this.x,this.y)
				
				-- breakable below us
				local below=this.collide(fall_floor,0,1)
				if below~=nil then
					break_fall_floor(below)
				end
				
				psfx(8)
			end
		elseif this.delay>0 then
			this.delay-=1
			if this.delay<=0 then 
				this.spr=18 
			end
		end
		-- begin hiding
		if this.hide_in>0 then
			this.hide_in-=1
			if this.hide_in<=0 then
				this.hide_for=60
				this.spr=0
			end
		end
	end
}
add(types,spring)

function break_spring(obj)
	obj.hide_in=15
end

balloon = {
	tile=22,
	init=function(this) 
		this.offset=rnd(1)
		this.start=this.y
		this.timer=0
		this.hitbox={x=-1,y=-1,w=10,h=10}
	end,
	update=function(this) 
		if this.spr==22 then
			this.offset+=0.01
			this.y=this.start+sin(this.offset)*2
			local hit = this.collide(player,0,0)
			if hit~=nil and hit.djump<max_djump then
				psfx(6)
				init_object(smoke,this.x,this.y)
				hit.djump=max_djump
				this.spr=0
				this.timer=60
			end
		elseif this.timer>0 then
			this.timer-=1
		else 
		 psfx(7)
		 init_object(smoke,this.x,this.y)
			this.spr=22 
		end
	end,
	draw=function(this)
		if this.spr==22 then
			spr(13+(this.offset*8)%3,this.x,this.y+6)
			spr(this.spr,this.x,this.y)
		elseif timers then
			?this.timer,this.x+1,this.y+2,11
		end
	end
}
add(types,balloon)

fall_floor = {
	tile=23,
	init=function(this)
		this.state=0
		this.solid=true
	end,
	update=function(this)
		-- idling
		if this.state == 0 then
			if this.check(player,0,-1) or this.check(player,-1,0) or this.check(player,1,0) then
				break_fall_floor(this)
			end
		-- shaking
		elseif this.state==1 then
			this.delay-=1
			if this.delay<=0 then
				this.state=2
				this.delay=60--how long it hides for
				this.collideable=false
			end
		-- invisible, waiting to reset
		elseif this.state==2 then
			this.delay-=1
			if this.delay<=0 and not this.check(player,0,0) then
				psfx(7)
				this.state=0
				this.collideable=true
				init_object(smoke,this.x,this.y)
			end
		end
	end,
	draw=function(this)
		if this.state!=2 then
			if this.state!=1 then
				spr(23,this.x,this.y)
			else
				spr(23+(15-this.delay)/5,this.x,this.y)
			end
		elseif timers then
			?this.delay,this.x+1,this.y+1,11
		end
	end
}
add(types,fall_floor)

function break_fall_floor(obj)
 if obj.state==0 then
 	psfx(15)
		obj.state=1
		obj.delay=15--how long until it falls
		init_object(smoke,obj.x,obj.y)
		local hit=obj.collide(spring,0,-1)
		if hit~=nil then
			break_spring(hit)
		end
	end
end

smoke={
	init=function(this)
		this.spr=29
		this.spd.y=-0.1
		this.spd.x=0.3+rnd(0.2)
		this.x+=-1+rnd(2)
		this.y+=-1+rnd(2)
		this.flip.x=maybe()
		this.flip.y=maybe()
		this.solids=false
	end,
	update=function(this)
		this.spr+=0.2
		if this.spr>=32 then
			destroy_object(this)
		end
	end
}

fruit={
	tile=26,
	if_not_fruit=true,
	init=function(this) 
		this.start=this.y
		this.off=0
	end,
	update=function(this)
	 local hit=this.collide(player,0,0)
		if hit~=nil then
		 hit.djump=max_djump
			sfx_timer=20
			sfx(13)
			got_fruit[1+level_index()] = true
			init_object(lifeup,this.x,this.y)
			destroy_object(this)
		end
		this.off+=1
		this.y=this.start+sin(this.off/40)*2.5
	end
}
add(types,fruit)

fly_fruit={
	tile=28,
	if_not_fruit=true,
	init=function(this) 
		this.start=this.y
		this.fly=false
		this.step=0.5
		this.solids=false
		this.sfx_delay=8
	end,
	update=function(this)
		--fly away
		if this.fly then
		 if this.sfx_delay>0 then
		  this.sfx_delay-=1
		  if this.sfx_delay<=0 then
		   sfx_timer=20
		   sfx(14)
		  end
		 end
			this.spd.y=appr(this.spd.y,-3.5,0.25)
			if this.y<-16 then
				destroy_object(this)
			end
		-- wait
		else
			if has_dashed then
				this.fly=true
			end
			this.step+=0.05
			this.spd.y=sin(this.step)*0.5
		end
		-- collect
		local hit=this.collide(player,0,0)
		if hit~=nil then
		 hit.djump=max_djump
			sfx_timer=20
			sfx(13)
			got_fruit[1+level_index()] = true
			init_object(lifeup,this.x,this.y)
			destroy_object(this)
		end
	end,
	draw=function(this)
		local off=0
		if not this.fly then
			local dir=sin(this.step)
			if dir<0 then
				off=1+max(0,sign(this.y-this.start))
			end
		else
			off=(off+0.25)%3
		end
		spr(45+off,this.x-6,this.y-2,1,1,true,false)
		spr(this.spr,this.x,this.y)
		spr(45+off,this.x+6,this.y-2)
	end
}
add(types,fly_fruit)

lifeup = {
	init=function(this)
		this.spd.y=-0.25
		this.duration=30
		this.x-=2
		this.y-=4
		this.flash=0
		this.solids=false
	end,
	update=function(this)
		this.duration-=1
		if this.duration<= 0 then
			destroy_object(this)
		end
	end,
	draw=function(this)
		this.flash+=0.5
		print("1000",this.x-2,this.y,7+this.flash%2)
	end
}

fake_wall = {
	tile=64,
--	if_not_fruit=true,
	update=function(this)
		this.hitbox={x=-1,y=-1,w=18,h=18}
		local hit = this.collide(player,0,0)
		if hit~=nil and hit.dash_effect_time>0 then
			hit.spd.x=-sign(hit.spd.x)*1.5
			hit.spd.y=-1.5
			hit.dash_time=-1
			sfx_timer=20
			sfx(16)
			destroy_object(this)
			init_object(smoke,this.x,this.y)
			init_object(smoke,this.x+8,this.y)
			init_object(smoke,this.x,this.y+8)
			init_object(smoke,this.x+8,this.y+8)
--			init_object(fruit,this.x+4,this.y+4)
		end
		this.hitbox={x=0,y=0,w=16,h=16}
	end,
	draw=function(this)
		spr(64,this.x,this.y)
		spr(65,this.x+8,this.y)
		spr(80,this.x,this.y+8)
		spr(81,this.x+8,this.y+8)
	end
}
add(types,fake_wall)

key={
	tile=8,
	if_not_fruit=true,
	update=function(this)
		local was=flr(this.spr)
		this.spr=9+(sin(frames/30)+0.5)*1
		local is=flr(this.spr)
		if is==10 and is!=was then
			this.flip.x=not this.flip.x
		end
		if this.check(player,0,0) then
			sfx(23)
			sfx_timer=10
			destroy_object(this)
			has_key=true
		end
	end
}
add(types,key)

chest={
	tile=20,
	if_not_fruit=true,
	init=function(this)
		this.x-=4
		this.start=this.x
		this.timer=20
	end,
	update=function(this)
		if has_key then
			this.timer-=1
			this.x=this.start-1+rnd(3)
			if this.timer<=0 then
			 sfx_timer=20
			 sfx(16)
				init_object(fruit,this.x,this.y-4)
				destroy_object(this)
			end
		end
	end
}
add(types,chest)

platform={
	init=function(this)
		this.x-=4
		this.solids=false
		this.hitbox.w=16
		this.last=this.x
	end,
	update=function(this)
		this.spd.x=this.dir*0.65
		if this.x<-16 then this.x=128
		elseif this.x>128 then this.x=-16 end
		if not this.check(player,0,0) then
			local hit=this.collide(player,0,-1)
			if hit~=nil then
				hit.move_x(this.x-this.last,1)
			end
		end
		this.last=this.x
	end,
	draw=function(this)
		spr(11,this.x,this.y-1)
		spr(12,this.x+8,this.y-1)
	end
}

message={
	tile=86,
	last=0,
	draw=function(this)
		this.text="-- celeste meowntain --#cozy spot! :3# -=-=-=-=-=-=-=-=-=-=- #scientists reveal the hi"
		if this.check(player,4,0) then
			if this.index<#this.text then
			 this.index+=0.5
				if this.index>=this.last+1 then
				 this.last+=1
				 sfx(35)
				end
			end
			this.off={x=8,y=96}
			for i=1,this.index do
				if sub(this.text,i,i)~="#" then
					rectfill(this.off.x-2,this.off.y-2,this.off.x+7,this.off.y+6 ,7)
					print(sub(this.text,i,i),this.off.x,this.off.y,0)
					this.off.x+=5
				else
					this.off.x=8
					this.off.y+=7
				end
			end
		else
			this.index=0
			this.last=0
		end
	end
}
add(types,message)

big_chest={
	tile=96,
	init=function(this)
		this.state=0
		this.hitbox.w=16
	end,
	draw=function(this)
		if this.state==0 then
			local hit=this.collide(player,0,8)
			if hit~=nil and hit.is_solid(0,1) then
				music(-1,500,7)
				sfx(37)
				pause_player=true
				hit.spd.x=0
				hit.spd.y=0
				this.state=1
				init_object(smoke,this.x,this.y)
				init_object(smoke,this.x+8,this.y)
				this.timer=60
				this.particles={}
			end
			spr(96,this.x,this.y)
			spr(97,this.x+8,this.y)
		elseif this.state==1 then
			this.timer-=1
		 shake=5
		 flash_bg=true
			if this.timer<=45 and count(this.particles)<50 then
				add(this.particles,{
					x=1+rnd(14),
					y=0,
					h=32+rnd(32),
					spd=8+rnd(8)
				})
			end
			if this.timer<0 then
				this.state=2
				this.particles={}
				flash_bg=false
				new_bg=true
				init_object(orb,this.x+4,this.y+4)
				pause_player=false
			end
			foreach(this.particles,function(p)
				p.y+=p.spd
				line(this.x+p.x,this.y+8-p.y,this.x+p.x,min(this.y+8-p.y+p.h,this.y+8),7)
			end)
		end
		spr(112,this.x,this.y+8)
		spr(113,this.x+8,this.y+8)
	end
}
add(types,big_chest)

orb={
	init=function(this)
		this.spd.y=-4
		this.solids=false
		this.particles={}
	end,
	draw=function(this)
		this.spd.y=appr(this.spd.y,0,0.5)
		local hit=this.collide(player,0,0)
		if this.spd.y==0 and hit~=nil then
		 music_timer=45
			sfx(51)
			freeze=10
			shake=10
			destroy_object(this)
			core_mode=false
			hit.djump=1
		end
		
		spr(102,this.x,this.y)
		local off=frames/30
		for i=0,7 do
			circfill(this.x+4+cos(off+i/8)*8,this.y+4+sin(off+i/8)*8,1,7)
		end
	end
}

flag = {
	tile=118,
	init=function(this)
		this.x+=5
		this.score=0
		this.show=false
		for i=1,count(got_fruit) do
			if got_fruit[i] then
				this.score+=1
			end
		end
	end,
	draw=function(this)
		this.spr=118+(frames/5)%3
		spr(this.spr,this.x,this.y)
		if this.show then
			rectfill(32,2,96,31,0)
			spr(26,55,6)
			print("x"..this.score,64,9,7)
			draw_time(49,16)
			print("deaths:"..deaths,48,24,7)
		elseif this.check(player,0,0) then
			sfx(55)
	  sfx_timer=30
			this.show=true
		end
	end
}
add(types,flag)

room_title = {
	init=function(this)
		this.delay=5
 end,
	draw=function(this)
		this.delay-=1
		if this.delay<-30 then
			destroy_object(this)
		elseif this.delay<0 then
			
			rectfill(24,58,104,70,0)
			--rect(26,64-10,102,64+10,7)
			--print("---",31,64-2,13)
			if room.x==3 and room.y==1 then
				print("old site",48,62,7)
			elseif level_index()==30 then
				print("summit",52,62,7)
			else
				local level=(1+level_index())*100
				print(level.." m",52+(level<1000 and 2 or 0),62,7)
			end
			--print("---",86,64-2,13)
			
			draw_time(4,4)
		end
	end
}

-- object functions --
-----------------------

function init_object(type,x,y)
--	if type.if_not_fruit~=nil and got_fruit[1+level_index()] then
--		return
--	end
	local obj = {}
	obj.type = type
	obj.collideable=true
	obj.solids=true

	obj.spr = type.tile
	obj.flip = {x=false,y=false}

	obj.x = x
	obj.y = y
	obj.hitbox = { x=0,y=0,w=8,h=8 }

	obj.spd = {x=0,y=0}
	obj.rem = {x=0,y=0}

	obj.is_solid=function(ox,oy)
		if oy>0 and not obj.check(platform,ox,0) and obj.check(platform,ox,oy) then
			return true
		end
		return solid_at(obj.x+obj.hitbox.x+ox,obj.y+obj.hitbox.y+oy,obj.hitbox.w,obj.hitbox.h)
		 or obj.check(fall_floor,ox,oy)
		 or obj.check(fake_wall,ox,oy)
	end
	
	obj.is_ice=function(ox,oy)
		return ice_at(obj.x+obj.hitbox.x+ox,obj.y+obj.hitbox.y+oy,obj.hitbox.w,obj.hitbox.h)
	end
	
	obj.collide=function(type,ox,oy)
		local other
		for i=1,count(objects) do
			other=objects[i]
			if other ~=nil and other.type == type and other != obj and other.collideable and
				other.x+other.hitbox.x+other.hitbox.w > obj.x+obj.hitbox.x+ox and 
				other.y+other.hitbox.y+other.hitbox.h > obj.y+obj.hitbox.y+oy and
				other.x+other.hitbox.x < obj.x+obj.hitbox.x+obj.hitbox.w+ox and 
				other.y+other.hitbox.y < obj.y+obj.hitbox.y+obj.hitbox.h+oy then
				return other
			end
		end
		return nil
	end
	
	obj.check=function(type,ox,oy)
		return obj.collide(type,ox,oy) ~=nil
	end
	
	obj.move=function(ox,oy)
		local amount
		-- [x] get move amount
 	obj.rem.x += ox
		amount = flr(obj.rem.x + 0.5)
		obj.rem.x -= amount
		obj.move_x(amount,0)
		
		-- [y] get move amount
		obj.rem.y += oy
		amount = flr(obj.rem.y + 0.5)
		obj.rem.y -= amount
		obj.move_y(amount)
	end
	
	obj.move_x=function(amount,start)
		if obj.solids then
			local step = sign(amount)
			for i=start,abs(amount) do
				if not obj.is_solid(step,0) then
					obj.x += step
				else
					obj.spd.x = 0
					obj.rem.x = 0
					break
				end
			end
		else
			obj.x += amount
		end
	end
	
	obj.move_y=function(amount)
		if obj.solids then
			local step = sign(amount)
			for i=0,abs(amount) do
	 		if not obj.is_solid(0,step) then
					obj.y += step
				else
					obj.spd.y = 0
					obj.rem.y = 0
					break
				end
			end
		else
			obj.y += amount
		end
	end

	add(objects,obj)
	if obj.type.init~=nil then
		obj.type.init(obj)
	end
	return obj
end

function destroy_object(obj)
	del(objects,obj)
end

function kill_player(obj)
	sfx_timer=12
	sfx(0)
	deaths+=1
	shake=10
	destroy_object(obj)
	dead_particles={}
	for dir=0,7 do
		local angle=(dir/8)
		add(dead_particles,{
			x=obj.x+4,
			y=obj.y+4,
			t=10,
			spd={
				x=sin(angle)*3,
				y=cos(angle)*3
			}
		})
		restart_room()
	end
end

-- room functions --
--------------------

function restart_room()
	will_restart=true
	delay_restart=15
end

function next_room()
 if room.x==2 and room.y==1 then
  music(30,500,7)
 elseif room.x==3 and room.y==1 then
  music(20,500,7)
 elseif room.x==4 and room.y==2 then
  music(30,500,7)
 elseif room.x==5 and room.y==3 then
  music(30,500,7)
 end
 if room.x==6 then
 	core_mode=true
 end

	if room.x==7 then
		load_room(6,0)
	else
		load_room(room.x+1,room.y)
	end
end

function load_room(x,y)
	has_dashed=false
	has_key=false

	--remove existing objects
	foreach(objects,destroy_object)

	local diff_room = x~=room.x or y~=room.y
	if diff_room then
		chkp = nil
	end
	--current room
	room.x = x
	room.y = y

	if chkp then
		core_mode = chkp.core_mode
		foreach(chkp.objs, function(c)
			local o=init_object(c.type,c.x,c.y,c.spr)
			
			local function copy(src, dst)
				for k,v in pairs(src) do
					if type(v) == "table" then
						dst[k] = dst[k] or {}
						copy(src[k],dst[k])
					elseif type(v) ~= "function" then
						dst[k] = dst[k] or {}
						dst[k] = src[k]
					end
				end
			end
			
			assert(o!=nil, "o was nil")
			copy(c,o)
		end)
	else
	-- entities
		for tx=0,15 do
			for ty=0,15 do
				local tile = mget(room.x*16+tx,room.y*16+ty);
				if tile==11 then
					init_object(platform,tx*8,ty*8).dir=-1
				elseif tile==12 then
					init_object(platform,tx*8,ty*8).dir=1
				else
					foreach(types, 
					function(type) 
						if type.tile == tile then
							init_object(type,tx*8,ty*8) 
						end 
					end)
				end
			end
		end
		
		if not is_title() then
			init_object(room_title,0,0)
		end
	end
end

-- update function --
-----------------------

function _update()
	frames=((frames+1)%30)
	if frames==0 and not is_title() and level_index()!=6 then
		seconds=((seconds+1)%60)
		if seconds==0 then
			minutes+=1
		end
	end
	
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
	if freeze>0 then freeze-=1 return end

	-- screenshake
	if nil then
		shake-=1
		camera()
		if shake>0 then
			camera(-2+rnd(5),-2+rnd(5))
		end
	end
	
	-- restart (soon)
	if will_restart and delay_restart>0 then
		delay_restart-=1
		if delay_restart<=0 then
			will_restart=false
			load_room(room.x,room.y)
		end
	end

	-- update each object
	foreach(objects,function(obj)
		obj.move(obj.spd.x,obj.spd.y)
		if obj.type.update~=nil then
			obj.type.update(obj) 
		end
	end)
	
	-- start game
	if is_title() then
		if not start_game and (btn(k_jump) or btn(k_dash)) then
			music(-1)
			start_game_flash=50
			start_game=true
			sfx(38)
		end
		if start_game then
			start_game_flash-=1
			if start_game_flash<=-30 then
				begin_game()
			end
		end
	end
end

-- drawing functions --
-----------------------
function _draw()
	if freeze>0 then return end
	
	-- reset all palette values
	pal()
	
	-- start game flash
	if start_game then
		local c=10
		if start_game_flash>10 then
			if frames%10<5 then
				c=7
			end
		elseif start_game_flash>5 then
			c=2
		elseif start_game_flash>0 then
			c=1
		else 
			c=0
		end
		if c<10 then
			pal(6,c)
			pal(12,c)
			pal(13,c)
			pal(5,c)
			pal(1,c)
			pal(7,c)
		end
	end

	-- clear screen
	local bg_col = 0
	if flash_bg then
		bg_col = frames/5
	elseif new_bg~=nil then
		bg_col=2
	end
	rectfill(0,0,128,128,bg_col)


	-- clouds
	if not is_title() then
		foreach(clouds, function(c)
			c.x += c.spd
			rectfill(c.x,c.y,c.x+c.w,c.y+4+(1-c.w/64)*12,new_bg~=nil and 14 or 1)
			if c.x > 128 then
				c.x = -c.w
				c.y=rnd(128-8)
			end
		end)
	end

	-- draw bg terrain
	map(room.x * 16,room.y * 16,0,0,16,16,4)

	-- platforms/big chest
	foreach(objects, function(o)
		if o.type==platform or o.type==big_chest then
			draw_object(o)
		end
	end)

	-- draw terrain
	local off=is_title() and -4 or 0
	map(room.x*16,room.y * 16,off,0,16,16,2)
	
	if not is_title() then
		gmap()
	else
		?"waffle house",40,46,6
		clip(0,48,128,128)
		?"waffle house",40,46,13
		clip()
	end
	
	-- draw objects
	foreach(objects, function(o)
		if o.type~=platform and o.type~=big_chest then
			draw_object(o)
		end
	end)
	
	-- draw fg terrain
	map(room.x * 16,room.y * 16,0,0,16,16,8)
	
	-- particles
	foreach(particles, function(p)
		p.x += p.spd
		p.y += sin(p.off)
		p.off+= min(0.05,p.spd/32)
		rectfill(p.x,p.y,p.x+p.s,p.y+p.s,p.c)
		if p.x>128+4 then 
			p.x=-4
			p.y=rnd(128)
		end
	end)
	
	-- dead particles
	foreach(dead_particles, function(p)
		p.x += p.spd.x
		p.y += p.spd.y
		p.t -=1
		if p.t <= 0 then del(dead_particles,p) end
		rectfill(p.x-p.t/5,p.y-p.t/5,p.x+p.t/5,p.y+p.t/5,14+p.t%2)
	end)
	
	-- draw outside of the screen for screenshake
	rectfill(-5,-5,-1,133,0)
	rectfill(-5,-5,133,-1,0)
	rectfill(-5,128,133,133,0)
	rectfill(128,-5,133,133,0)
	
	-- credits
	if is_title() then
		print("x+c",58,80,5)
		print("maddy thorson",40,96,5)
		print("noel berry",46,102,5)
		
		?"mod by ahumanhuman",30,112,5
		?"the name doesn't mean anything",4,120,5
		
	end
	
	if level_index()==30 then
		local p
		for i=1,count(objects) do
			if objects[i].type==player then
				p = objects[i]
				break
			end
		end
		if p~=nil then
			local diff=min(24,40-abs(p.x+4-64))
			rectfill(0,0,diff,128,0)
			rectfill(128-diff,0,128,128,0)
		end
	end

end

function draw_object(obj)

	if obj.type.draw ~=nil then
		obj.type.draw(obj)
	elseif obj.spr > 0 then
		spr(obj.spr,obj.x,obj.y,1,1,obj.flip.x,obj.flip.y)
	end

end

function draw_time(x,y)

	local s=seconds
	local m=minutes%60
	local h=flr(minutes/60)
	
	rectfill(x,y,x+32,y+6,0)
	print((h<10 and "0"..h or h)..":"..(m<10 and "0"..m or m)..":"..(s<10 and "0"..s or s),x+1,y+1,7)

end

-- helper functions --
----------------------

function clamp(val,a,b)
	return max(a, min(b, val))
end

function appr(val,target,amount)
 return val > target 
 	and max(val - amount, target) 
 	or min(val + amount, target)
end

function sign(v)
	return v>0 and 1 or
								v<0 and -1 or 0
end

function maybe()
	return rnd(1)<0.5
end

function solid_at(x,y,w,h)
 return tile_flag_at(x,y,w,h,0)
end

function ice_at(x,y,w,h)
 return tile_flag_at(x,y,w,h,4)
end

function tile_flag_at(x,y,w,h,flag)
 for i=max(0,flr(x/8)),min(15,(x+w-1)/8) do
 	for j=max(0,flr(y/8)),min(15,(y+h-1)/8) do
 		if fget(tile_at(i,j),flag) then
 			return true
 		end
 	end
 end
	return false
end

function tile_at(x,y)
 return mget(room.x * 16 + x, room.y * 16 + y)
end

function spikes_at(x,y,w,h,xspd,yspd)
 for i=max(0,flr(x/8)),min(15,(x+w-1)/8) do
 	for j=max(0,flr(y/8)),min(15,(y+h-1)/8) do
 	 local tile=tile_at(i,j)
 	 if tile==17 and ((y+h-1)%8>=6 or y+h==j*8+8) and yspd>=0 then
 	  return true
 	 elseif tile==27 and y%8<=2 and yspd<=0 then
 	  return true
 		elseif tile==43 and x%8<=2 and xspd<=0 then
 		 return true
 		elseif tile==59 and ((x+w-1)%8>=6 or x+w==i*8+8) and xspd>=0 then
 		 return true
 		end
 	end
 end
	return false
end

---- ~celeste~
---- matt thorson + noel berry
--
---- globals --
---------------
--
--room = { x=0, y=0 }
--objects = {}
--types = {}
--freeze=0
--shake=0
--will_restart=false
--delay_restart=0
--got_fruit={}
--has_dashed=false
--sfx_timer=0
--has_key=false
--pause_player=false
--flash_bg=false
--music_timer=0
--
--k_left=0
--k_right=1
--k_up=2
--k_down=3
--k_jump=4
--k_dash=5
--
---- entry point --
-------------------
--
--function _init()
--	title_screen()
--end
--
--function title_screen()
--	got_fruit = {}
--	for i=0,29 do
--		add(got_fruit,false) end
--	frames=0
--	deaths=0
--	max_djump=1
--	start_game=false
--	start_game_flash=0
--	music(40,0,7)
--	
--	load_room(7,3)
--end
--
--function begin_game()
--	frames=0
--	seconds=0
--	minutes=0
--	music_timer=0
--	start_game=false
--	music(0,0,7)
--	load_room(0,0)
--end
--
--function level_index()
--	return room.x%8+room.y*8
--end
--
--function is_title()
--	return level_index()==31
--end
--
---- effects --
---------------
--
--clouds = {}
--for i=0,16 do
--	add(clouds,{
--		x=rnd(128),
--		y=rnd(128),
--		spd=1+rnd(4),
--		w=32+rnd(32)
--	})
--end
--
--particles = {}
--for i=0,24 do
--	add(particles,{
--		x=rnd(128),
--		y=rnd(128),
--		s=0+flr(rnd(5)/4),
--		spd=0.25+rnd(5),
--		off=rnd(1),
--		c=6+flr(0.5+rnd(1))
--	})
--end
--
--dead_particles = {}
--
---- player entity --
---------------------
--
--player = 
--{
--	init=function(this) 
--		this.p_jump=false
--		this.p_dash=false
--		this.grace=0
--		this.jbuffer=0
--		this.djump=max_djump
--		this.dash_time=0
--		this.dash_effect_time=0
--		this.dash_target={x=0,y=0}
--		this.dash_accel={x=0,y=0}
--		this.hitbox = {x=1,y=3,w=6,h=5}
--		this.spr_off=0
--		this.was_on_ground=false
--		create_hair(this)
--	end,
--	update=function(this)
--		if (pause_player) return
--		
--		local input = btn(k_right) and 1 or (btn(k_left) and -1 or 0)
--		
--		-- spikes collide
--		if spikes_at(this.x+this.hitbox.x,this.y+this.hitbox.y,this.hitbox.w,this.hitbox.h,this.spd.x,this.spd.y) then
--		 kill_player(this) end
--		 
--		-- bottom death
--		if this.y>128 then
--			kill_player(this) end
--
--		local on_ground=this.is_solid(0,1)
--		local on_ice=this.is_ice(0,1)
--		
--		-- smoke particles
--		if on_ground and not this.was_on_ground then
--		 init_object(smoke,this.x,this.y+4)
--		end
--
--		local jump = btn(k_jump) and not this.p_jump
--		this.p_jump = btn(k_jump)
--		if (jump) then
--			this.jbuffer=4
--		elseif this.jbuffer>0 then
--		 this.jbuffer-=1
--		end
--		
--		local dash = btn(k_dash) and not this.p_dash
--		this.p_dash = btn(k_dash)
--		
--		if on_ground then
--			this.grace=6
--			if this.djump<max_djump then
--			 psfx(54)
--			 this.djump=max_djump
--			end
--		elseif this.grace > 0 then
--		 this.grace-=1
--		end
--
--		this.dash_effect_time -=1
--  if this.dash_time > 0 then
--   init_object(smoke,this.x,this.y)
--  	this.dash_time-=1
--  	this.spd.x=appr(this.spd.x,this.dash_target.x,this.dash_accel.x)
--  	this.spd.y=appr(this.spd.y,this.dash_target.y,this.dash_accel.y)  
--  else
--
--			-- move
--			local maxrun=1
--			local accel=0.6
--			local deccel=0.15
--			
--			if not on_ground then
--				accel=0.4
--			elseif on_ice then
--				accel=0.05
--				if input==(this.flip.x and -1 or 1) then
--					accel=0.05
--				end
--			end
--		
--			if abs(this.spd.x) > maxrun then
--		 	this.spd.x=appr(this.spd.x,sign(this.spd.x)*maxrun,deccel)
--			else
--				this.spd.x=appr(this.spd.x,input*maxrun,accel)
--			end
--			
--			--facing
--			if this.spd.x!=0 then
--				this.flip.x=(this.spd.x<0)
--			end
--
--			-- gravity
--			local maxfall=2
--			local gravity=0.21
--
--  	if abs(this.spd.y) <= 0.15 then
--   	gravity*=0.5
--			end
--		
--			-- wall slide
--			if input!=0 and this.is_solid(input,0) and not this.is_ice(input,0) then
--		 	maxfall=0.4
--		 	if rnd(10)<2 then
--		 		init_object(smoke,this.x+input*6,this.y)
--				end
--			end
--
--			if not on_ground then
--				this.spd.y=appr(this.spd.y,maxfall,gravity)
--			end
--
--			-- jump
--			if this.jbuffer>0 then
--		 	if this.grace>0 then
--		  	-- normal jump
--		  	psfx(1)
--		  	this.jbuffer=0
--		  	this.grace=0
--					this.spd.y=-2
--					init_object(smoke,this.x,this.y+4)
--				else
--					-- wall jump
--					local wall_dir=(this.is_solid(-3,0) and -1 or this.is_solid(3,0) and 1 or 0)
--					if wall_dir!=0 then
--			 		psfx(2)
--			 		this.jbuffer=0
--			 		this.spd.y=-2
--			 		this.spd.x=-wall_dir*(maxrun+1)
--			 		if not this.is_ice(wall_dir*3,0) then
--		 				init_object(smoke,this.x+wall_dir*6,this.y)
--						end
--					end
--				end
--			end
--		
--			-- dash
--			local d_full=5
--			local d_half=d_full*0.70710678118
--		
--			if this.djump>0 and dash then
--		 	init_object(smoke,this.x,this.y)
--		 	this.djump-=1		
--		 	this.dash_time=4
--		 	has_dashed=true
--		 	this.dash_effect_time=10
--		 	local v_input=(btn(k_up) and -1 or (btn(k_down) and 1 or 0))
--		 	if input!=0 then
--		  	if v_input!=0 then
--		   	this.spd.x=input*d_half
--		   	this.spd.y=v_input*d_half
--		  	else
--		   	this.spd.x=input*d_full
--		   	this.spd.y=0
--		  	end
--		 	elseif v_input!=0 then
--		 		this.spd.x=0
--		 		this.spd.y=v_input*d_full
--		 	else
--		 		this.spd.x=(this.flip.x and -1 or 1)
--		  	this.spd.y=0
--		 	end
--		 	
--		 	psfx(3)
--		 	freeze=2
--		 	shake=6
--		 	this.dash_target.x=2*sign(this.spd.x)
--		 	this.dash_target.y=2*sign(this.spd.y)
--		 	this.dash_accel.x=1.5
--		 	this.dash_accel.y=1.5
--		 	
--		 	if this.spd.y<0 then
--		 	 this.dash_target.y*=.75
--		 	end
--		 	
--		 	if this.spd.y!=0 then
--		 	 this.dash_accel.x*=0.70710678118
--		 	end
--		 	if this.spd.x!=0 then
--		 	 this.dash_accel.y*=0.70710678118
--		 	end	 	 
--			elseif dash and this.djump<=0 then
--			 psfx(9)
--			 init_object(smoke,this.x,this.y)
--			end
--		
--		end
--		
--		-- animation
--		this.spr_off+=0.25
--		if not on_ground then
--			if this.is_solid(input,0) then
--				this.spr=5
--			else
--				this.spr=3
--			end
--		elseif btn(k_down) then
--			this.spr=6
--		elseif btn(k_up) then
--			this.spr=7
--		elseif (this.spd.x==0) or (not btn(k_left) and not btn(k_right)) then
--			this.spr=1
--		else
--			this.spr=1+this.spr_off%4
--		end
--		
--		-- next level
--		if this.y<-4 and level_index()<30 then next_room() end
--		
--		-- was on the ground
--		this.was_on_ground=on_ground
--		
--	end, --<end update loop
--	
--	draw=function(this)
--	
--		-- clamp in screen
--		if this.x<-1 or this.x>121 then 
--			this.x=clamp(this.x,-1,121)
--			this.spd.x=0
--		end
--		
--		set_hair_color(this.djump)
--		draw_hair(this,this.flip.x and -1 or 1)
--		spr(this.spr,this.x,this.y,1,1,this.flip.x,this.flip.y)		
--		unset_hair_color()
--	end
--}
--
--psfx=function(num)
-- if sfx_timer<=0 then
--  sfx(num)
-- end
--end
--
--create_hair=function(obj)
--	obj.hair={}
--	for i=0,4 do
--		add(obj.hair,{x=obj.x,y=obj.y,size=max(1,min(2,3-i))})
--	end
--end
--
--set_hair_color=function(djump)
--	pal(8,(djump==1 and 8 or djump==2 and (7+flr((frames/3)%2)*4) or 12))
--end
--
--draw_hair=function(obj,facing)
--	local last={x=obj.x+4-facing*2,y=obj.y+(btn(k_down) and 4 or 3)}
--	foreach(obj.hair,function(h)
--		h.x+=(last.x-h.x)/1.5
--		h.y+=(last.y+0.5-h.y)/1.5
--		circfill(h.x,h.y,h.size,8)
--		last=h
--	end)
--end
--
--unset_hair_color=function()
--	pal(8,8)
--end
--
--player_spawn = {
--	tile=1,
--	init=function(this)
--	 sfx(4)
--		this.spr=3
--		this.target= {x=this.x,y=this.y}
--		this.y=128
--		this.spd.y=-4
--		this.state=0
--		this.delay=0
--		this.solids=false
--		create_hair(this)
--	end,
--	update=function(this)
--		-- jumping up
--		if this.state==0 then
--			if this.y < this.target.y+16 then
--				this.state=1
--				this.delay=3
--			end
--		-- falling
--		elseif this.state==1 then
--			this.spd.y+=0.5
--			if this.spd.y>0 and this.delay>0 then
--				this.spd.y=0
--				this.delay-=1
--			end
--			if this.spd.y>0 and this.y > this.target.y then
--				this.y=this.target.y
--				this.spd = {x=0,y=0}
--				this.state=2
--				this.delay=5
--				shake=5
--				init_object(smoke,this.x,this.y+4)
--				sfx(5)
--			end
--		-- landing
--		elseif this.state==2 then
--			this.delay-=1
--			this.spr=6
--			if this.delay<0 then
--				destroy_object(this)
--				init_object(player,this.x,this.y)
--			end
--		end
--	end,
--	draw=function(this)
--		set_hair_color(max_djump)
--		draw_hair(this,1)
--		spr(this.spr,this.x,this.y,1,1,this.flip.x,this.flip.y)
--		unset_hair_color()
--	end
--}
--add(types,player_spawn)
--
--spring = {
--	tile=18,
--	init=function(this)
--		this.hide_in=0
--		this.hide_for=0
--	end,
--	update=function(this)
--		if this.hide_for>0 then
--			this.hide_for-=1
--			if this.hide_for<=0 then
--				this.spr=18
--				this.delay=0
--			end
--		elseif this.spr==18 then
--			local hit = this.collide(player,0,0)
--			if hit ~=nil and hit.spd.y>=0 then
--				this.spr=19
--				hit.y=this.y-4
--				hit.spd.x*=0.2
--				hit.spd.y=-3
--				hit.djump=max_djump
--				this.delay=10
--				init_object(smoke,this.x,this.y)
--				
--				-- breakable below us
--				local below=this.collide(fall_floor,0,1)
--				if below~=nil then
--					break_fall_floor(below)
--				end
--				
--				psfx(8)
--			end
--		elseif this.delay>0 then
--			this.delay-=1
--			if this.delay<=0 then 
--				this.spr=18 
--			end
--		end
--		-- begin hiding
--		if this.hide_in>0 then
--			this.hide_in-=1
--			if this.hide_in<=0 then
--				this.hide_for=60
--				this.spr=0
--			end
--		end
--	end
--}
--add(types,spring)
--
--function break_spring(obj)
--	obj.hide_in=15
--end
--
--balloon = {
--	tile=22,
--	init=function(this) 
--		this.offset=rnd(1)
--		this.start=this.y
--		this.timer=0
--		this.hitbox={x=-1,y=-1,w=10,h=10}
--	end,
--	update=function(this) 
--		if this.spr==22 then
--			this.offset+=0.01
--			this.y=this.start+sin(this.offset)*2
--			local hit = this.collide(player,0,0)
--			if hit~=nil and hit.djump<max_djump then
--				psfx(6)
--				init_object(smoke,this.x,this.y)
--				hit.djump=max_djump
--				this.spr=0
--				this.timer=60
--			end
--		elseif this.timer>0 then
--			this.timer-=1
--		else 
--		 psfx(7)
--		 init_object(smoke,this.x,this.y)
--			this.spr=22 
--		end
--	end,
--	draw=function(this)
--		if this.spr==22 then
--			spr(13+(this.offset*8)%3,this.x,this.y+6)
--			spr(this.spr,this.x,this.y)
--		end
--	end
--}
--add(types,balloon)
--
--fall_floor = {
--	tile=23,
--	init=function(this)
--		this.state=0
--		this.solid=true
--	end,
--	update=function(this)
--		-- idling
--		if this.state == 0 then
--			if this.check(player,0,-1) or this.check(player,-1,0) or this.check(player,1,0) then
--				break_fall_floor(this)
--			end
--		-- shaking
--		elseif this.state==1 then
--			this.delay-=1
--			if this.delay<=0 then
--				this.state=2
--				this.delay=60--how long it hides for
--				this.collideable=false
--			end
--		-- invisible, waiting to reset
--		elseif this.state==2 then
--			this.delay-=1
--			if this.delay<=0 and not this.check(player,0,0) then
--				psfx(7)
--				this.state=0
--				this.collideable=true
--				init_object(smoke,this.x,this.y)
--			end
--		end
--	end,
--	draw=function(this)
--		if this.state!=2 then
--			if this.state!=1 then
--				spr(23,this.x,this.y)
--			else
--				spr(23+(15-this.delay)/5,this.x,this.y)
--			end
--		end
--	end
--}
--add(types,fall_floor)
--
--function break_fall_floor(obj)
-- if obj.state==0 then
-- 	psfx(15)
--		obj.state=1
--		obj.delay=15--how long until it falls
--		init_object(smoke,obj.x,obj.y)
--		local hit=obj.collide(spring,0,-1)
--		if hit~=nil then
--			break_spring(hit)
--		end
--	end
--end
--
--smoke={
--	init=function(this)
--		this.spr=29
--		this.spd.y=-0.1
--		this.spd.x=0.3+rnd(0.2)
--		this.x+=-1+rnd(2)
--		this.y+=-1+rnd(2)
--		this.flip.x=maybe()
--		this.flip.y=maybe()
--		this.solids=false
--	end,
--	update=function(this)
--		this.spr+=0.2
--		if this.spr>=32 then
--			destroy_object(this)
--		end
--	end
--}
--
--fruit={
--	tile=26,
--	if_not_fruit=true,
--	init=function(this) 
--		this.start=this.y
--		this.off=0
--	end,
--	update=function(this)
--	 local hit=this.collide(player,0,0)
--		if hit~=nil then
--		 hit.djump=max_djump
--			sfx_timer=20
--			sfx(13)
--			got_fruit[1+level_index()] = true
--			init_object(lifeup,this.x,this.y)
--			destroy_object(this)
--		end
--		this.off+=1
--		this.y=this.start+sin(this.off/40)*2.5
--	end
--}
--add(types,fruit)
--
--fly_fruit={
--	tile=28,
--	if_not_fruit=true,
--	init=function(this) 
--		this.start=this.y
--		this.fly=false
--		this.step=0.5
--		this.solids=false
--		this.sfx_delay=8
--	end,
--	update=function(this)
--		--fly away
--		if this.fly then
--		 if this.sfx_delay>0 then
--		  this.sfx_delay-=1
--		  if this.sfx_delay<=0 then
--		   sfx_timer=20
--		   sfx(14)
--		  end
--		 end
--			this.spd.y=appr(this.spd.y,-3.5,0.25)
--			if this.y<-16 then
--				destroy_object(this)
--			end
--		-- wait
--		else
--			if has_dashed then
--				this.fly=true
--			end
--			this.step+=0.05
--			this.spd.y=sin(this.step)*0.5
--		end
--		-- collect
--		local hit=this.collide(player,0,0)
--		if hit~=nil then
--		 hit.djump=max_djump
--			sfx_timer=20
--			sfx(13)
--			got_fruit[1+level_index()] = true
--			init_object(lifeup,this.x,this.y)
--			destroy_object(this)
--		end
--	end,
--	draw=function(this)
--		local off=0
--		if not this.fly then
--			local dir=sin(this.step)
--			if dir<0 then
--				off=1+max(0,sign(this.y-this.start))
--			end
--		else
--			off=(off+0.25)%3
--		end
--		spr(45+off,this.x-6,this.y-2,1,1,true,false)
--		spr(this.spr,this.x,this.y)
--		spr(45+off,this.x+6,this.y-2)
--	end
--}
--add(types,fly_fruit)
--
--lifeup = {
--	init=function(this)
--		this.spd.y=-0.25
--		this.duration=30
--		this.x-=2
--		this.y-=4
--		this.flash=0
--		this.solids=false
--	end,
--	update=function(this)
--		this.duration-=1
--		if this.duration<= 0 then
--			destroy_object(this)
--		end
--	end,
--	draw=function(this)
--		this.flash+=0.5
--
--		print("1000",this.x-2,this.y,7+this.flash%2)
--	end
--}
--
--fake_wall = {
--	tile=64,
--	if_not_fruit=true,
--	update=function(this)
--		this.hitbox={x=-1,y=-1,w=18,h=18}
--		local hit = this.collide(player,0,0)
--		if hit~=nil and hit.dash_effect_time>0 then
--			hit.spd.x=-sign(hit.spd.x)*1.5
--			hit.spd.y=-1.5
--			hit.dash_time=-1
--			sfx_timer=20
--			sfx(16)
--			destroy_object(this)
--			init_object(smoke,this.x,this.y)
--			init_object(smoke,this.x+8,this.y)
--			init_object(smoke,this.x,this.y+8)
--			init_object(smoke,this.x+8,this.y+8)
--			init_object(fruit,this.x+4,this.y+4)
--		end
--		this.hitbox={x=0,y=0,w=16,h=16}
--	end,
--	draw=function(this)
--		spr(64,this.x,this.y)
--		spr(65,this.x+8,this.y)
--		spr(80,this.x,this.y+8)
--		spr(81,this.x+8,this.y+8)
--	end
--}
--add(types,fake_wall)
--
--key={
--	tile=8,
--	if_not_fruit=true,
--	update=function(this)
--		local was=flr(this.spr)
--		this.spr=9+(sin(frames/30)+0.5)*1
--		local is=flr(this.spr)
--		if is==10 and is!=was then
--			this.flip.x=not this.flip.x
--		end
--		if this.check(player,0,0) then
--			sfx(23)
--			sfx_timer=10
--			destroy_object(this)
--			has_key=true
--		end
--	end
--}
--add(types,key)
--
--chest={
--	tile=20,
--	if_not_fruit=true,
--	init=function(this)
--		this.x-=4
--		this.start=this.x
--		this.timer=20
--	end,
--	update=function(this)
--		if has_key then
--			this.timer-=1
--			this.x=this.start-1+rnd(3)
--			if this.timer<=0 then
--			 sfx_timer=20
--			 sfx(16)
--				init_object(fruit,this.x,this.y-4)
--				destroy_object(this)
--			end
--		end
--	end
--}
--add(types,chest)
--
--platform={
--	init=function(this)
--		this.x-=4
--		this.solids=false
--		this.hitbox.w=16
--		this.last=this.x
--	end,
--	update=function(this)
--		this.spd.x=this.dir*0.65
--		if this.x<-16 then this.x=128
--		elseif this.x>128 then this.x=-16 end
--		if not this.check(player,0,0) then
--			local hit=this.collide(player,0,-1)
--			if hit~=nil then
--				hit.move_x(this.x-this.last,1)
--			end
--		end
--		this.last=this.x
--	end,
--	draw=function(this)
--		spr(11,this.x,this.y-1)
--		spr(12,this.x+8,this.y-1)
--	end
--}
--
--message={
--	tile=86,
--	last=0,
--	draw=function(this)
--		this.text="-- celeste mountain --#this memorial to those# perished on the climb"
--		if this.check(player,4,0) then
--			if this.index<#this.text then
--			 this.index+=0.5
--				if this.index>=this.last+1 then
--				 this.last+=1
--				 sfx(35)
--				end
--			end
--			this.off={x=8,y=96}
--			for i=1,this.index do
--				if sub(this.text,i,i)~="#" then
--					rectfill(this.off.x-2,this.off.y-2,this.off.x+7,this.off.y+6 ,7)
--					print(sub(this.text,i,i),this.off.x,this.off.y,0)
--					this.off.x+=5
--				else
--					this.off.x=8
--					this.off.y+=7
--				end
--			end
--		else
--			this.index=0
--			this.last=0
--		end
--	end
--}
--add(types,message)
--
--big_chest={
--	tile=96,
--	init=function(this)
--		this.state=0
--		this.hitbox.w=16
--	end,
--	draw=function(this)
--		if this.state==0 then
--			local hit=this.collide(player,0,8)
--			if hit~=nil and hit.is_solid(0,1) then
--				music(-1,500,7)
--				sfx(37)
--				pause_player=true
--				hit.spd.x=0
--				hit.spd.y=0
--				this.state=1
--				init_object(smoke,this.x,this.y)
--				init_object(smoke,this.x+8,this.y)
--				this.timer=60
--				this.particles={}
--			end
--			spr(96,this.x,this.y)
--			spr(97,this.x+8,this.y)
--		elseif this.state==1 then
--			this.timer-=1
--		 shake=5
--		 flash_bg=true
--			if this.timer<=45 and count(this.particles)<50 then
--				add(this.particles,{
--					x=1+rnd(14),
--					y=0,
--					h=32+rnd(32),
--					spd=8+rnd(8)
--				})
--			end
--			if this.timer<0 then
--				this.state=2
--				this.particles={}
--				flash_bg=false
--				new_bg=true
--				init_object(orb,this.x+4,this.y+4)
--				pause_player=false
--			end
--			foreach(this.particles,function(p)
--				p.y+=p.spd
--				line(this.x+p.x,this.y+8-p.y,this.x+p.x,min(this.y+8-p.y+p.h,this.y+8),7)
--			end)
--		end
--		spr(112,this.x,this.y+8)
--		spr(113,this.x+8,this.y+8)
--	end
--}
--add(types,big_chest)
--
--orb={
--	init=function(this)
--		this.spd.y=-4
--		this.solids=false
--		this.particles={}
--	end,
--	draw=function(this)
--		this.spd.y=appr(this.spd.y,0,0.5)
--		local hit=this.collide(player,0,0)
--		if this.spd.y==0 and hit~=nil then
--		 music_timer=45
--			sfx(51)
--			freeze=10
--			shake=10
--			destroy_object(this)
--			max_djump=2
--			hit.djump=2
--		end
--		
--		spr(102,this.x,this.y)
--		local off=frames/30
--		for i=0,7 do
--			circfill(this.x+4+cos(off+i/8)*8,this.y+4+sin(off+i/8)*8,1,7)
--		end
--	end
--}
--
--flag = {
--	tile=118,
--	init=function(this)
--		this.x+=5
--		this.score=0
--		this.show=false
--		for i=1,count(got_fruit) do
--			if got_fruit[i] then
--				this.score+=1
--			end
--		end
--	end,
--	draw=function(this)
--		this.spr=118+(frames/5)%3
--		spr(this.spr,this.x,this.y)
--		if this.show then
--			rectfill(32,2,96,31,0)
--			spr(26,55,6)
--			print("x"..this.score,64,9,7)
--			draw_time(49,16)
--			print("deaths:"..deaths,48,24,7)
--		elseif this.check(player,0,0) then
--			sfx(55)
--	  sfx_timer=30
--			this.show=true
--		end
--	end
--}
--add(types,flag)
--
--room_title = {
--	init=function(this)
--		this.delay=5
-- end,
--	draw=function(this)
--		this.delay-=1
--		if this.delay<-30 then
--			destroy_object(this)
--		elseif this.delay<0 then
--			
--			rectfill(24,58,104,70,0)
--			--rect(26,64-10,102,64+10,7)
--			--print("---",31,64-2,13)
--			if room.x==3 and room.y==1 then
--				print("old site",48,62,7)
--			elseif level_index()==30 then
--				print("summit",52,62,7)
--			else
--				local level=(1+level_index())*100
--				print(level.." m",52+(level<1000 and 2 or 0),62,7)
--			end
--			--print("---",86,64-2,13)
--			
--			draw_time(4,4)
--		end
--	end
--}
--
---- object functions --
-------------------------
--
--function init_object(type,x,y)
--	if type.if_not_fruit~=nil and got_fruit[1+level_index()] then
--		return
--	end
--	local obj = {}
--	obj.type = type
--	obj.collideable=true
--	obj.solids=true
--
--	obj.spr = type.tile
--	obj.flip = {x=false,y=false}
--
--	obj.x = x
--	obj.y = y
--	obj.hitbox = { x=0,y=0,w=8,h=8 }
--
--	obj.spd = {x=0,y=0}
--	obj.rem = {x=0,y=0}
--
--	obj.is_solid=function(ox,oy)
--		if oy>0 and not obj.check(platform,ox,0) and obj.check(platform,ox,oy) then
--			return true
--		end
--		return solid_at(obj.x+obj.hitbox.x+ox,obj.y+obj.hitbox.y+oy,obj.hitbox.w,obj.hitbox.h)
--		 or obj.check(fall_floor,ox,oy)
--		 or obj.check(fake_wall,ox,oy)
--	end
--	
--	obj.is_ice=function(ox,oy)
--		return ice_at(obj.x+obj.hitbox.x+ox,obj.y+obj.hitbox.y+oy,obj.hitbox.w,obj.hitbox.h)
--	end
--	
--	obj.collide=function(type,ox,oy)
--		local other
--		for i=1,count(objects) do
--			other=objects[i]
--			if other ~=nil and other.type == type and other != obj and other.collideable and
--				other.x+other.hitbox.x+other.hitbox.w > obj.x+obj.hitbox.x+ox and 
--				other.y+other.hitbox.y+other.hitbox.h > obj.y+obj.hitbox.y+oy and
--				other.x+other.hitbox.x < obj.x+obj.hitbox.x+obj.hitbox.w+ox and 
--				other.y+other.hitbox.y < obj.y+obj.hitbox.y+obj.hitbox.h+oy then
--				return other
--			end
--		end
--		return nil
--	end
--	
--	obj.check=function(type,ox,oy)
--		return obj.collide(type,ox,oy) ~=nil
--	end
--	
--	obj.move=function(ox,oy)
--		local amount
--		-- [x] get move amount
-- 	obj.rem.x += ox
--		amount = flr(obj.rem.x + 0.5)
--		obj.rem.x -= amount
--		obj.move_x(amount,0)
--		
--		-- [y] get move amount
--		obj.rem.y += oy
--		amount = flr(obj.rem.y + 0.5)
--		obj.rem.y -= amount
--		obj.move_y(amount)
--	end
--	
--	obj.move_x=function(amount,start)
--		if obj.solids then
--			local step = sign(amount)
--			for i=start,abs(amount) do
--				if not obj.is_solid(step,0) then
--					obj.x += step
--				else
--					obj.spd.x = 0
--					obj.rem.x = 0
--					break
--				end
--			end
--		else
--			obj.x += amount
--		end
--	end
--	
--	obj.move_y=function(amount)
--		if obj.solids then
--			local step = sign(amount)
--			for i=0,abs(amount) do
--	 		if not obj.is_solid(0,step) then
--					obj.y += step
--				else
--					obj.spd.y = 0
--					obj.rem.y = 0
--					break
--				end
--			end
--		else
--			obj.y += amount
--		end
--	end
--
--	add(objects,obj)
--	if obj.type.init~=nil then
--		obj.type.init(obj)
--	end
--	return obj
--end
--
--function destroy_object(obj)
--	del(objects,obj)
--end
--
--function kill_player(obj)
--	sfx_timer=12
--	sfx(0)
--	deaths+=1
--	shake=10
--	destroy_object(obj)
--	dead_particles={}
--	for dir=0,7 do
--		local angle=(dir/8)
--		add(dead_particles,{
--			x=obj.x+4,
--			y=obj.y+4,
--			t=10,
--			spd={
--				x=sin(angle)*3,
--				y=cos(angle)*3
--			}
--		})
--		restart_room()
--	end
--end
--
---- room functions --
----------------------
--
--function restart_room()
--	will_restart=true
--	delay_restart=15
--end
--
--function next_room()
-- if room.x==2 and room.y==1 then
--  music(30,500,7)
-- elseif room.x==3 and room.y==1 then
--  music(20,500,7)
-- elseif room.x==4 and room.y==2 then
--  music(30,500,7)
-- elseif room.x==5 and room.y==3 then
--  music(30,500,7)
-- end
--
--	if room.x==7 then
--		load_room(0,room.y+1)
--	else
--		load_room(room.x+1,room.y)
--	end
--end
--
--function load_room(x,y)
--	has_dashed=false
--	has_key=false
--
--	--remove existing objects
--	foreach(objects,destroy_object)
--
--	--current room
--	room.x = x
--	room.y = y
--
--	-- entities
--	for tx=0,15 do
--		for ty=0,15 do
--			local tile = mget(room.x*16+tx,room.y*16+ty);
--			if tile==11 then
--				init_object(platform,tx*8,ty*8).dir=-1
--			elseif tile==12 then
--				init_object(platform,tx*8,ty*8).dir=1
--			else
--				foreach(types, 
--				function(type) 
--					if type.tile == tile then
--						init_object(type,tx*8,ty*8) 
--					end 
--				end)
--			end
--		end
--	end
--	
--	if not is_title() then
--		init_object(room_title,0,0)
--	end
--end
--
---- update function --
-------------------------
--
--function _update()
--	frames=((frames+1)%30)
--	if frames==0 and level_index()<30 then
--		seconds=((seconds+1)%60)
--		if seconds==0 then
--			minutes+=1
--		end
--	end
--	
--	if music_timer>0 then
--	 music_timer-=1
--	 if music_timer<=0 then
--	  music(10,0,7)
--	 end
--	end
--	
--	if sfx_timer>0 then
--	 sfx_timer-=1
--	end
--	
--	-- cancel if freeze
--	if freeze>0 then freeze-=1 return end
--
--	-- screenshake
--	if false then
--		shake-=1
--		camera()
--		if shake>0 then
--			camera(-2+rnd(5),-2+rnd(5))
--		end
--	end
--	
--	-- restart (soon)
--	if will_restart and delay_restart>0 then
--		delay_restart-=1
--		if delay_restart<=0 then
--			will_restart=false
--			load_room(room.x,room.y)
--		end
--	end
--
--	-- update each object
--	foreach(objects,function(obj)
--		obj.move(obj.spd.x,obj.spd.y)
--		if obj.type.update~=nil then
--			obj.type.update(obj) 
--		end
--	end)
--	
--	-- start game
--	if is_title() then
--		if not start_game and (btn(k_jump) or btn(k_dash)) then
--			music(-1)
--			start_game_flash=50
--			start_game=true
--			sfx(38)
--		end
--		if start_game then
--			start_game_flash-=1
--			if start_game_flash<=-30 then
--				begin_game()
--			end
--		end
--	end
--end
--
---- drawing functions --
-------------------------
--function _draw()
--	if freeze>0 then return end
--	
--	-- reset all palette values
--	pal()
--	
--	-- start game flash
--	if start_game then
--		local c=10
--		if start_game_flash>10 then
--			if frames%10<5 then
--				c=7
--			end
--		elseif start_game_flash>5 then
--			c=2
--		elseif start_game_flash>0 then
--			c=1
--		else 
--			c=0
--		end
--		if c<10 then
--			pal(6,c)
--			pal(12,c)
--			pal(13,c)
--			pal(5,c)
--			pal(1,c)
--			pal(7,c)
--		end
--	end
--
--	-- clear screen
--	local bg_col = 0
--	if flash_bg then
--		bg_col = frames/5
--	elseif new_bg~=nil then
--		bg_col=2
--	end
--	rectfill(0,0,128,128,bg_col)
--
--	-- clouds
--	if not is_title() then
--		foreach(clouds, function(c)
--			c.x += c.spd
--			rectfill(c.x,c.y,c.x+c.w,c.y+4+(1-c.w/64)*12,new_bg~=nil and 14 or 1)
--			if c.x > 128 then
--				c.x = -c.w
--				c.y=rnd(128-8)
--			end
--		end)
--	end
--
--	-- draw bg terrain
--	map(room.x * 16,room.y * 16,0,0,16,16,4)
--
--	-- platforms/big chest
--	foreach(objects, function(o)
--		if o.type==platform or o.type==big_chest then
--			draw_object(o)
--		end
--	end)
--
--	-- draw terrain
--	local off=is_title() and -4 or 0
--	map(room.x*16,room.y * 16,off,0,16,16,2)
--	
--	-- draw objects
--	foreach(objects, function(o)
--		if o.type~=platform and o.type~=big_chest then
--			draw_object(o)
--		end
--	end)
--	
--	-- draw fg terrain
--	map(room.x * 16,room.y * 16,0,0,16,16,8)
--	
--	-- particles
--	foreach(particles, function(p)
--		p.x += p.spd
--		p.y += sin(p.off)
--		p.off+= min(0.05,p.spd/32)
--		rectfill(p.x,p.y,p.x+p.s,p.y+p.s,p.c)
--		if p.x>128+4 then 
--			p.x=-4
--			p.y=rnd(128)
--		end
--	end)
--	
--	-- dead particles
--	foreach(dead_particles, function(p)
--		p.x += p.spd.x
--		p.y += p.spd.y
--		p.t -=1
--		if p.t <= 0 then del(dead_particles,p) end
--		rectfill(p.x-p.t/5,p.y-p.t/5,p.x+p.t/5,p.y+p.t/5,14+p.t%2)
--	end)
--	
--	-- draw outside of the screen for screenshake
--	rectfill(-5,-5,-1,133,0)
--	rectfill(-5,-5,133,-1,0)
--	rectfill(-5,128,133,133,0)
--	rectfill(128,-5,133,133,0)
--	
--	-- credits
--	if is_title() then
--		print("x+c",58,80,5)
--		print("matt thorson",42,96,5)
--		print("noel berry",46,102,5)
--	end
--	
--	if level_index()==30 then
--		local p
--		for i=1,count(objects) do
--			if objects[i].type==player then
--				p = objects[i]
--				break
--			end
--		end
--		if p~=nil then
--			local diff=min(24,40-abs(p.x+4-64))
--			rectfill(0,0,diff,128,0)
--			rectfill(128-diff,0,128,128,0)
--		end
--	end
--
--end
--
--function draw_object(obj)
--
--	if obj.type.draw ~=nil then
--		obj.type.draw(obj)
--	elseif obj.spr > 0 then
--		spr(obj.spr,obj.x,obj.y,1,1,obj.flip.x,obj.flip.y)
--	end
--
--end
--
--function draw_time(x,y)
--
--	local s=seconds
--	local m=minutes%60
--	local h=flr(minutes/60)
--	
--	rectfill(x,y,x+32,y+6,0)
--	print((h<10 and "0"..h or h)..":"..(m<10 and "0"..m or m)..":"..(s<10 and "0"..s or s),x+1,y+1,7)
--
--end
--
---- helper functions --
------------------------
--
--function clamp(val,a,b)
--	return max(a, min(b, val))
--end
--
--function appr(val,target,amount)
-- return val > target 
-- 	and max(val - amount, target) 
-- 	or min(val + amount, target)
--end
--
--function sign(v)
--	return v>0 and 1 or
--								v<0 and -1 or 0
--end
--
--function maybe()
--	return rnd(1)<0.5
--end
--
--function solid_at(x,y,w,h)
-- return tile_flag_at(x,y,w,h,0)
--end
--
--function ice_at(x,y,w,h)
-- return tile_flag_at(x,y,w,h,4)
--end
--
--function tile_flag_at(x,y,w,h,flag)
-- for i=max(0,flr(x/8)),min(15,(x+w-1)/8) do
-- 	for j=max(0,flr(y/8)),min(15,(y+h-1)/8) do
-- 		if fget(tile_at(i,j),flag) then
-- 			return true
-- 		end
-- 	end
-- end
--	return false
--end
--
--function tile_at(x,y)
-- return mget(room.x * 16 + x, room.y * 16 + y)
--end
--
--function spikes_at(x,y,w,h,xspd,yspd)
-- for i=max(0,flr(x/8)),min(15,(x+w-1)/8) do
-- 	for j=max(0,flr(y/8)),min(15,(y+h-1)/8) do
-- 	 local tile=tile_at(i,j)
-- 	 if tile==17 and ((y+h-1)%8>=6 or y+h==j*8+8) and yspd>=0 then
-- 	  return true
-- 	 elseif tile==27 and y%8<=2 and yspd<=0 then
-- 	  return true
-- 		elseif tile==43 and x%8<=2 and xspd<=0 then
-- 		 return true
-- 		elseif tile==59 and ((x+w-1)%8>=6 or x+w==i*8+8) and xspd>=0 then
-- 		 return true
-- 		end
-- 	end
-- end
--	return false
--end
__gfx__
000000000000000000000000088888800000000000000000000000000000000000aaaaa0000aaa000000a0000007707770077700000060000000600000060000
000000000888888008888880888888880888888008888800000000000888888000a000a0000a0a000000a0000777777677777770000060000000600000060000
000000008888888888888888888ffff888888888888888800888888088f1ff1800a909a0000a0a000000a0007766666667767777000600000000600000060000
00000000888ffff8888ffff888f1ff18888ffff88ffff8808888888888fffff8009aaa900009a9000000a0007677766676666677000600000000600000060000
0000000088f1ff1888f1ff1808fffff088f1ff1881ff1f80888ffff888fffff80000a0000000a0000000a0000000000000000000000600000006000000006000
0000000008fffff008fffff00033330008fffff00fffff8088fffff8083333800099a0000009a0000000a0000000000000000000000600000006000000006000
00000000003333000033330007000070073333000033337008f1ff10003333000009a0000000a0000000a0000000000000000000000060000006000000006000
000000000070070000700070000000000000070000007000077333700070070000aaa0000009a0000000a0000000000000000000000060000006000000006000
555555550000000000000000000000000000000000000000008888004999999449999994499909940300b0b0666566650300b0b0000000000000000070000000
55555555000000000000000000000000000000000000000008888880911111199111411991140919003b330067656765003b3300007700000770070007000007
550000550000000000000000000000000aaaaaa00000000008788880911111199111911949400419028888206770677002888820007770700777000000000000
55000055007000700499994000000000a998888a1111111108888880911111199494041900000044089888800700070078988887077777700770000000000000
55000055007000700050050000000000a988888a1000000108888880911111199114094994000000088889800700070078888987077777700000700000000000
55000055067706770005500000000000aaaaaaaa1111111108888880911111199111911991400499088988800000000008898880077777700000077000000000
55555555567656760050050000000000a980088a1444444100888800911111199114111991404119028888200000000002888820070777000007077007000070
55555555566656660005500004999940a988888a1444444100000000499999944999999444004994002882000000000000288200000000007000000000000000
5777777557777777777777777777777577cccccccccccccccccccc77577777755555555555555555555555555500000007777770000000000000000000000000
77777777777777777777777777777777777cccccccccccccccccc777777777775555555555555550055555556670000077777777000777770000000000000000
777c77777777ccccc777777ccccc7777777cccccccccccccccccc777777777775555555555555500005555556777700077777777007766700000000000000000
77cccc77777cccccccc77cccccccc7777777cccccccccccccccc7777777cc7775555555555555000000555556660000077773377076777000000000000000000
77cccc7777cccccccccccccccccccc777777cccccccccccccccc777777cccc775555555555550000000055555500000077773377077660000777770000000000
777cc77777cc77ccccccccccccc7cc77777cccccccccccccccccc77777cccc775555555555500000000005556670000073773337077770000777767007700000
7777777777cc77cccccccccccccccc77777cccccccccccccccccc77777c7cc77555555555500000000000055677770007333bb37000000000000007700777770
5777777577cccccccccccccccccccc7777cccccccccccccccccccc7777cccc77555555555000000000000005666000000333bb30000000000000000000077777
77cccc7777cccccccccccccccccccc77577777777777777777777775777ccc775555555550000000000000050000066603333330000000000000000000000000
777ccc7777cccccccccccccccccccc77777777777777777777777777777cc7775055555555000000000000550007777603b333300000000000ee0ee000000000
777ccc7777cc7cccccccccccc77ccc777777ccc7777777777ccc7777777cc77755550055555000000000055500000766033333300000000000eeeee000000030
77ccc77777ccccccccccccccc77ccc77777ccccc7c7777ccccccc77777ccc777555500555555000000005555000000550333b33000000000000e8e00000000b0
77ccc777777cccccccc77cccccccc777777ccccccc7777c7ccccc77777cccc7755555555555550000005555500000666003333000000b00000eeeee000000b30
777cc7777777ccccc777777ccccc77777777ccc7777777777ccc777777cccc775505555555555500005555550007777600044000000b000000ee3ee003000b00
777cc777777777777777777777777777777777777777777777777777777cc7775555555555555550055555550000076600044000030b00300000b00000b0b300
77cccc77577777777777777777777775577777777777777777777775577777755555555555555555555555550000005500999900030330300000b00000303300
5777755777577775077777777777777777777770077777700000000000000000cccccccc00000000000000000000000000000000000000000000000000000000
7777777777777777700007770000777000007777700077770000000000000000c77ccccc00000000000000000000000000000000000000000000000000000000
7777cc7777cc777770cc777cccc777ccccc7770770c777070000000000000000c77cc7cc00000000000000000000000000000000000000000000000000000000
777cccccccccc77770c777cccc777ccccc777c0770777c070000000000000000cccccccc00000000000000000000000000006000000000000000000000000000
77cccccccccccc77707770000777000007770007777700070002eeeeeeee2000cccccccc00000000000000000000000000060600000000000000000000000000
57cc77ccccc7cc7577770000777000007770000777700007002eeeeeeeeee200cc7ccccc00000000000000000000000000d00060000000000000000000000000
577c77ccccccc7757000000000000000000c000770000c0700eeeeeeeeeeee00ccccc7cc0000000000000000000000000d00000c000000000000000000000000
777cccccccccc7777000000000000000000000077000000700e22222e2e22e00cccccccc000000000000000000000000d000000c000000000000000000000000
777cccccccccc7777000000000000000000000077000000700eeeeeeeeeeee000000000000000000000000000000000c0000000c000600000000000000000000
577cccccccccc7777000000c000000000000000770cc000700e22e2222e22e00000000000000000000000000000000d000000000c060d0000000000000000000
57cc7cccc77ccc7570000000000cc0000000000770cc000700eeeeeeeeeeee0000000000000000000000000000000c00000000000d000d000000000000000000
77ccccccc77ccc7770c00000000cc00000000c0770000c0700eee222e22eee0000000000000000000000000000000c0000000000000000d00000000000000000
777cccccccccc7777000000000000000000000077000000700eeeeeeeeeeee005555555500000000000000000000c00000000000000000000000000000000000
7777cc7777cc777770000000000000000000000770c0000700eeeeeeeeeeee005555555500000000000000000000000000000000000000000000000000000000
777777777777777770000000c0000000000000077000000700ee77eee7777e005555555500000000000000000000000000000000000000000000000000000000
57777577775577757000000000000000000000077000c00707777777777777705555555500000000000000000000000000000000000000000000000000000000
00000000000000007000000000000000000000077000000700777700500000000000000500000000000000000000000000000000000000000000000000000000
00aaaaaaaaaaaa00700000000000000000000007700c000707000070550000000000005500000000000000000000000000000000000000000000000000000000
0a999999999999a0700000000000c000000000077000000770770007555000000000055500000000000000000000000000000000000000000000000000000000
a99aaaaaaaaaa99a7000000cc0000000000000077000cc0770778807555500000000555500000000000000000000000000000000000000000000000000000000
a9aaaaaaaaaaaa9a7000000cc0000000000c00077000cc077008880755555555555555550000000000000c000000000000000000000000000000c00000000000
a99999999999999a70c00000000000000000000770c00007700888075555555555555555000000000000c00000000000000000000000000000000c0000000000
a99999999999999a700000000000000000000007700000070700007055555555555555550000000000cc0000000000000000000000000000000000c000000000
a99999999999999a07777777777777777777777007777770007777005555555555555555000000000c000000000000000000000000000000000000c000000000
aaaaaaaaaaaaaaaa07777777777777777777777007777770004bbb00004b000000400bbb00000000c0000000000000000000000000000000000000c000000000
a49494a11a49494a70007770000077700000777770007777004bbbbb004bb000004bbbbb0000000100000000000000000000000000000000000000c00c000000
a494a4a11a4a494a70c777ccccc777ccccc7770770c7770704200bbb042bbbbb042bbb00000000c0000000000000000000000000000000000000001010c00000
a49444aaaa44494a70777ccccc777ccccc777c0770777c07040000000400bbb004000000000001000000000000000000000000000000000000000001000c0000
a49999aaaa99994a7777000007770000077700077777000704000000040000000400000000000100000000000000000000000000000000000000000000010000
a49444999944494a77700000777000007770000777700c0742000000420000004200000000000100000000000000000000000000000000000000000000001000
a494a444444a494a7000000000000000000000077000000740000000400000004000000000000000000000000000000000000000000000000000000000000000
a49499999999494a0777777777777777777777700777777040000000400000004000000000010000000000000000000000000000000000000000000000000010
00000000000002020202020202020200422323232323626173000004001323620000000000125353535353535353535323232323330000001323232323232323
00000000000000000000000000000000525252845252525252525262828242525284525252628282828242528452525262828282821323232352845252525252
020202020202020071001111000002b30300000000001332b3b1b1b1b1b20003000000000003b200a39200000000000082828292000000008282920000000000
00000000000000000000000000000000525252525284525223232333828242525252845223338382a282132352528452628283828282a2a28213232323235252
0000020000b30261020002020200020073768585858693425353535332000003930000000003b2a392000000000000008283920000a376868382000000000000
000000000000000000000000000000005252232323232333122222328282425252522333828282920000a282132352526282828282920000a282828283824284
00000000b3710200020002a1021102b3a24332b1728392030000000003000003b14353535333b292000000000000a39292000000001222328282000000000000
00000000000000000000000000000000526212223202123213232333828242528462b200000000000000c10000b3425262828282000000000082828282824252
000000b371b371b1020002b1b1b1b10000a20361423211730000000003000003b3b21111111192000000000000a392000000c1a3a31352620282930000000000
00000000000000000000000000000000233342526201133302828282828342525262b200000000000000000000b3425262a2828276006100a282828382824252
b3020202020202020202020202020202a3433386133392b3768693007361b303004353222232930000000000a392000093858682828242628292000000000000
00000000000000000000000000000000828213233382829200a200a2828242525233b2c00000001111000000c0b3138462118201000000008682828282824252
6111111111111100b2b3b20000000000020000b1006112535353639300b1b10300b1b1136162b293000000a39200000082838282828313338200000071710000
000000000000000000000000000000008282b1b1b182820000000000a2125284628293000000b34363b200000000824252328282a37600a38282829200a21323
020202020202020000b3b2000000000000114353535333000000117200000003000000111362b2a29300a3920000006182828282018212329200000000000000
00000000000000000000000000000000838293000000a29200000000001323236201010000000082829300000000a24252338282828300828282930000007100
1171b3b20000000000b3b20000000000007292000000710000a343235353226200007200b103b200a2a3920000000000829211a2828242620000000000000000
0000000000000000000000000000000082828292000000000061a37686828200338382b00000000183820000b000001333828282828286828282820000007100
61021100000000a200b3b2000000000000031112535363b2a392b1b1b1b142625353235353621121a311111100000000a2005200828342620000007171000000
0000000000000000000000000000000082920000000000000000a28282829200a2829300000000a2829200000000000082828283828282828282920000000000
02020202020200a2000000000000000000730003930000a39200000000b31362a1b293a293135363b14353320000000000005200a28242620000000000000000
0000000000000000000000000000000082000000938293000000000082820000008292000000a2828200000000000000a2828282820182828282768500000000
0000000071b30000000000000000000000b20003b172a3920000000000a3920353535332a293a293a2b20003b0000000006152a3828213330000000000007171
000000000000000000000000000000008210a38282018285000000a38292000000a282c0000000a383c00000000000c00000a2828282828292828292000000a3
00000000020200000000000000000000125353620003920000000000a3920003000000135332b1125332930300000000e31052838292a2000000000000000000
000000000000000000000000000000002222328282828282930085828382d30000a392000000008282000000000000000000a28282a29200008501002100a282
0000000002b20000000000000000000003920073a3039300000000a39200000361000000b37300039303a2030000000022222232920000000000000071710000
0000000000000000000000000000000052525222222232828282820182821222b00100000000b08201000000b0000000c20000828300000000a2829371000082
0010000002110000000011000000000003001000b173a2930000a3920000000300100072b1940003a20311030000000052525262000000007171000000000000
0000000000000000000000000000000052845252525262a28282122222225252a38210d3000000868293000000000000c3108682820071717100a3820000a382
000000b0020202b0000002b0000000b0135353536361435353535353535353332222226200000003a30361038212222252528462717100000000000000000000
00000000000000000000000000000000525252528452620000a24252525284528212223200000082828200000000000022222232827600000000828293008283
132323232323232323232323232333b1422323232323626173000004001323620000000000125353535353535353535352525233000000000000000000000025
52845252525252848452525262838242528452522333828292425223232352520000000000000000000000000000000000000000000000000000000000000000
0000b3000000000000000000000000b30300000000001332b3b1b1b1b1b20003000000000003b200a39200000000000084526200000000000000000000000025
2323232323232323232323526201821352522333b1b1018241133383828242840000000000000000000000000000000000000000000000000000000000000000
c043535353535353535353535353536373768585858693425353535332000003930000000003b2a3920000000000000052526200000000000000000000000025
a1829200a2828382820182426200a2835262b1b10000831232b2000080014252000000000000a300000000000000000000000000000000000000000000000000
00000000000000000000000000000000a24332b1728392030000000003000003b14353535333b292000000000000a39223233376000000000000000000002400
000100110092a2829211a2133300a3825262b2000000a21333b20000868242520000000000000100009300000000000000000000000000000000000000000000
0021000000000061000000000000000000a20361423211730000000003000003b3b21111111192000000000000a39200223282820000c26474c2000000243535
00a2b302b2a36182b302b200110000825262b200000000b1b10000a283a2425200000000a30082000083000000000000000000000094a4b4c4d4e4f400000000
43535353535353535353535353536300a3433386133392b3768693007361b303004353222232930000000000a3920000526283827600c36575c3243434353636
000000b100a2828200b100b302b211a25262b200000000000000000092b3428400000000827682000001009300000000000000000095a5b5c5d5e5f500000000
000000b30000000000000000000000b2020000b1006112535353639300b1b10300b1b1136162b293000000a39200000052338282829312222232253535460000
000000000000110176851100b1b3026184621111111100000061000000b3135200000000828382670082768200000000000000000096a6b6c6d6e6f600000000
00435332b2c00000c00000c00000c00000114353535333000000117200000003000000111362b2a29300a3920000006162a28282018242525262263646000000
0000000000b30282828372b26100b100525232122232b200000000000000b14200000000a28282123282839200000000000000000097a7b7c7d7e7f700000000
00b1b303b20000000000000000000000007292000000710000a343235353226200007200b103b200a2a392000000000062009200a28242845252320000000000
001100000000b1a2828273b200000000232333132333b200001111000000b342000000868382125252328293a300000000000000000000000000000000000000
0011b303b2111111111111111111111100031112535363b2a392b1b1b1b142625353235353621121a311111100000000620000000012525252526200c1000000
b302b211000000110092b100000000a3b1b1b1b1b1b10011111232110000b342000000a282125284525232828386000000000000000000000000000000000000
0043532353535353535353535353536300730003930000a39200000000b31362a1b293a293135363b14353320000000033000000001323525252330000000000
00b1b302b200b372b200000000000082b21000000000b31222522363b200b3138585868292425252525262018282860000000000000000000000000000000000
b10000000000000000000000000000b100b20003b172a3920000000000a3920353535332a293a293a2b20003b000000000000000243444425262829300000000
100000b10000b303b200000000858682b27100000000b3425233b1b1000000b182018283001323525284629200a2820000000000000000000000000000000000
00210000000000610000000000002100125353620003920000000000a3920003000000135332b112533293030000000000000000253545428462828200000000
329300000000b373b200000000a20182111111110000b31333b100a30061000000a28293f3123242522333020000820000000000000000000000000000000000
4353535353535353535353535353630003920073a3039300000000a39200000361000000b37300039303a2030000000000f31000253545425262820176a39300
62820000000000b100000093a382838222222232b20000b1b1000083000000860000122222526213331222328293827600000000000000000000000000000000
000010b30000001100000000000000b203001000b173a2930000a3920000000300100072b1940003a20311030000000000122232253545425233828282839200
62839321000000000000a3828282820152845262b261000093000082a300a3821000135252845222225252523201838200000000000000000000000000000000
c0122232c000c000c000c000c000c000135353536361435353535353535353332222226200000003a30361038212222200425262253545426282828282828293
628201729300000000a282828382828252528462b20000a38300a382018283821222324252525252525284525222223200000000000000000000000000000000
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
00000000000000000000070000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000070000000000000000000000000000000000000000000000000000000006000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000007000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000070000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000600000000000000000000000000000000000
00000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000060600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000d00060000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000d00000c000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000d000000c000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000c0000000c000600000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000d000000000c060d0000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000c00000000000d000d000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000c0000000000000000d00000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000c00000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000006060666066606660600066600000606006606060066066600000000000000000000000000000000000006000
00000000000000000000000000000000000000006060606060006000600060000000606060606060600060000000000000000000000000000000000000000000
0000000000000000000000000000000000000000d0d0ddd0dd00dd00d000dd000000ddd0d0d0d0d0ddd0dd000000000000000000000000000000007000000000
0000000000000000000000000000000000000000ddd0d0d0d000d000d000d0000000d0d0d0d0d0d000d0d0000000000000060000000000000000000000000000
0000000000000000000000000000000000000000ddd0d0d0d000d000ddd0ddd00000d0d0dd000dd0dd00ddd00000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000c000000000000000000000000000000c00000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000c00000000000000000000000000000000c0000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000cc0000000000000000000000000000000000c000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000c000000000000000000000000000000000000c000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000c0000000000000000000000000000000000000c000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000100000000000000000000000000000000000000c00c000000000000000000000000000000000000000000
000000000000000000000000000000000000000000c0000000000000000000000000000000000000001010c00000000000000000000000000000000000000000
000000000000006600000000000000000000000001000000000000000000000000000000000000000001000c0000000000000000000000000000000000000000
00000000000000660000000000000000000000000100000000000000000000000000000000000000000000010000000000000000000000000000000000000000
00000000000000000000000000000000000000000100000000000000000000000000000000000000000000001000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000010000000000000000000000000000000000000000000000000010000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000007000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000005050000005500000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000005050050050000000000000000000000000000000000000000000000000000000000000
00000000000006000000000000000000000000000000000000000000000500555050000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000005050050050000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000065050000005500000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000700000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000060000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000077000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000077000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000700000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000006000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000005550555055005500505000005550505005505550055005505500000000000000000000000000000000000000
00000000000000000000000000000000000000005550505050505050505000000500505050505050500050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050555050505050555000000500555050505500555050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050505050505050005000000500505050505050005050505050000000000000000000000000000000000000
00000000000000000000000000000000000000005050505055505550555000000500505055005050550055005050000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005500055055505700000055505550555055505050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505050005000000050505000505050505050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505055005000000055005500550055005550000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050505050005000000050505000505050500050000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000005050550055505550000055505550505050505550000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000007000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000055500550550000005550505000005550505050505550555055005050505055505550550000000000000000000000000000
00000000000000000000000000000055505050505000005050505000005050505050505550505050505050505055505050505000000000000000000000000000
00000000000000000000000000000050505050505000005500555000005550555050505050555050505550505050505550505000000000000000000000000000
00000000000000000000000000000050505050505000005050005000005050505050505050505050505050505050505050505000000000000000000000000000
00000000000000000000000000000050505500555000005550555000005050505005505050505050505050055050505050505000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00005550505055500000550055505550555000005500055055500550550005005550000055505550555055000000555055005050555050505550550005500000
00000500505050000000505050505550500000005050505050005000505050000500000055505000505050500000505050505050050050500500505050000000
00000500555055000000505055505050550000005050505055005550505000000500000050505500555050500000555050505550050055500500505050000000
00000500505050000000505050505050500000005050505050000050505000000500000050505000505050500000505050500050050050500500505050500000
00000500505055500000505050505050555000005550550055505500505000000500000050505550505050500000505050505550050050505550505055500000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
66000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
66000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000

__gff__
0000000000000000000000000000000004020000000000000000000200000000030303030303030304040402020000000303030303030303040404020202020200001313131302020302020202020002000013131313020204020202020202020000131313130004040202020202020200001313131300000002020202020202
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
243232323232261637000040003132260000000000213535353535353535353500000000000020202020202020202000202020202020202020202020202020111b1b1b1b1b1b1b1b1b1b1b1b1b1b1b0020202020202020202020200000000000000000000000000000000000000000203132323232323232323232323232331b
30000000000031233b1b1b1b1b2b00300000000000302b003a290000000000002020202020202000170011110000203b1b1b1b1b1b000000000000002000001b000000003a38290000000000000000000000000000000000003b2000000000000000000000000000000000000000000000003b0000000000000000000000003b
376758585868392435353535230000303900000000302b3a290000000000000000002000003b20162000202020002000000000000000000000000000201120200000003a2829000000000000000000110000000000000000003b2000000000000000000000003a0000000000000000000c343535353535353535353535353536
2a34231b2738293000000000300000301b34353535332b290000000000003a29000000003b1720002000201a2011203b111111111100000000000000001b000000003a38290000000000000000003b200000000000000000003b2011000000000000000000001000003900000000000000000000000000000000000000000000
002a30162423113700000000300000303b2b11111111290000000000003a29000000003b173b171b2000201b1b1b1b001b1b1b20200000000000000020202020003a1029000000000000000000003b2000002a103900000000003b2011000000000000003a002800003800000000000000120000000000160000000000000000
3a3433683133293b6768390037163b300034352222233900000000003a2900003b2020202020202020202020202020201100001b1b20003b20000000000000003a29290000000000000000000000002000000000000000000000001b201100110000000028672800001000390000000034353535353535353535353535353600
2000001b0016213535353639001b1b30001b1b3116262b390000003a2900000016111111111111002b3b2b0000000000203b00110000202020200000000000002a3900000000000000000000000000200000000000000000000000003b200020000000002838287600286728000000000000003b00000000000000000000002b
001134353535330000001127000000300000001131262b2a39003a29000000162020202020202000003b2b0000000000111b3b202b0020601620000000000000002a11111111000000000000000000200000000000000000000000003b203b20000000002a2828212328382900000000003435232b0c00000c00000c00000c00
0027290000001700003a343235352226000027001b302b002a3a29000000000011173b2b00000000003b2b000000000016202b56203b20000020000000000000003a202020200000000000000000200000003b2000000000000000003b2000200000006838282125252328393a000000001b3b302b0000000000000000000000
003011213535362b3a291b1b1b1b242635353235352611123a11111100000000162011000000002a003b2b000000000020202020200020203b200000000000003a28290000000000000000000000000000003b2000000000000000003b2000000000002a28212548252523283868000000113b302b1111111111111111111111
003700303900003a29000000003b31261a2b392a393135361b34352300000000202020202020002a00000000000000002000001b1b3b20111116000000000000102900000000000000000000000000000000112020202000000000003b202b005858682829242525252526102828680000343532353535353535353535353536
002b00301b273a2900000000003a2930353535232a392a392a2b00300b00000000000000173b00000000000000000000200011202b17202020200000000000002a3900000000000000000000000000001111202001003b3b000016003b200000281028380031322525482629002a28001b00000000000000000000000000001b
2135352600302900000000003a2900300000003135231b21352339300000000000000000202000000000000000000000203b2039111120000000000000000000002a39000000000000000000000000001b1b0c20202020111111111111200000002a28393f212324253233200000280000120000000000160000000000001200
302900373a3039000000003a29000030160000003b37003039302a300000000000000000202b0000000000000000000020003b2020200000000000000000000001112900000000000000000000000000111111200000002020202020200000000000212222252631332122232839286734353535353535353535353535353600
300001001b372a3900003a2900000030000100271b4900302a301130000000000001000020110000000011000000000020013b20000000000000000000000000171711111111111111000000000000001b1b1b00000000000000000000000012010031252548252222252525231038280000013b00000011000000000000002b
3135353536163435353535353535353322222226000000303a301630282122220000000b2020200b0000200b0000000b20202020000000000000000000000000003b202020202020202b00000000000020202020202020202020202020202020212223242525252525254825252222230c2122230c000c000c000c000c000c00
0000000000000000000000000000000025252628282828242532323232254825253232323232323225262828282448252525253300000000000000000000005225253232323233313232323233282900262829286700000000002828313232322525253233282800312525482525254825254826283828313232323232322548
000000000000000000000000000000002548262838282831333828290031322526280000163a28283133282838242525482526000000000000000000000000522526000016000000002a10282838390026281a3820393d000000002a3828282825252628282829003b2425323232323232323233282828282828102828203125
0000000000003a000000000000000000252526282828282028292a0000002a313328111111282828000028002a312525252526000000000000000000000000522526000000001111000000292a28290026283a2820102011111121222328281025252628382800003b24262b002a2a38282828282829002a2800282838282831
00000000000010000039000000000000252526282900282067000000000000003810212223283829003a1029002a242532323367000000000000000000004200252639000000212300000000002122222522222321222321222324482628282832323328282800003b31332b00000028102829000000000029002a2828282900
000000003a00280000380000000000002525262700002a2029000000000000002834252533292a0000002a00111124252223282800002c46472c00000042535325262800003a242600001600002425252525482631323331323324252620283822222328292867000028290000000000283800111100001200000028292a1600
000000002867280000100039000000004825263700000029000000000000003a293b2426283900000000003b212225252526382867003c56573c4243435363633233283900282426111111111124252525482526201b1b1b1b1b24252628282825252600002a28143a2900000000000028293b21230000170000112867000000
0000000028382876002867280000000032323320000000000000000000272828003b2426290000000000003b312548252533282828392122222352535364000029002a28382831323535353522254825252525252300000000003132332810284825261111113435361111111100000000003b3133111111111127282900003b
000000002a282821232838290000000035353536111100000000000011302838003b3133000000000000002a28313225262a282810282425252662636400000000160028282829000000000031322525252525252667580000002000002a28282525323535352222222222353639000000003b34353535353536303800000017
0000006838282125252328393a0000002828283436200000000000002030282800002a29000011110000000028282831260029002a282448252523000000000039003a282900000000000000002831322525482526382900000017000058682832331028293b2448252526282828000000003b201b1b1b1b1b1b302800000017
0000002a282125482525232838680000283810292a000000000000002a3710281111111111112136000000002a28380b2600000000212525252526001c0000002828281000000000001100002a382829252525252628000000001700002a212228282908003b242525482628282912000000001b00000000000030290000003b
58586828292425252525261028286800282828000000000000000000002a2828223535353535330000000000002828393300000000313225252533000000000028382829000000003b202b00682828003232323233290000000000000000312528280000003b3132322526382800170000000000000000110000370000000000
281028380031322525482629002a280028292a0000000000000000000000282a332838282829000000000000001028280000000042434424252628390000000028002a0000110000001b002a2010292c1b1b1b1b0000000000000000000010312829160000001b1b1b313328106700000000001100003a2700001b0000000000
002a28393f21232425323320000028002a0000000000000000000000002a2800282829002a000000000000000028282800000000525354244826282800000000290000003b202b39000000002900003c000000000000000000000000000028282800000000000000001b1b2a2829000001000027390038300000000000000000
0000212222252631332122232839286700010000000000000000000000002900290000000000000000002a6768282900003f01005253542425262810673a3900013f0000002a3829001100000000002101000000000000003a67000000002a382867586800000100000000682800000021230037282928300000000000000000
01003125254825222225252523103828002739000017170000001717000000000001000000001717000000282838393a0021222352535424253328282838290022232b00000828393b27000000001424230000001200000028290000000000282828102867001717171717282839000031333927101228370000000000000000
212223242525252525254825252222233a303800000000000000000000000000001717000000000000003a28282828280024252652535424262828282828283925262b00003a28103b30000000212225260000002700003a28000000000000282838282828390000005868283828000022233830281728270000000000000000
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

