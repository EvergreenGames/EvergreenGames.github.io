pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- [initialization]
-- evercore v2.3.1

poke(0x5f2e,1)
--poke(0x5f2c,3)


function vector(x,y)
	return {x=x,y=y}
end

function rectangle(x,y,w,h)
	return {x=x,y=y,w=w,h=h}
end

-- global tables
objects,collected,cam_objs,crumbles,got_fruit,plums,puzzle={},{},{},{},{},{},{}
-- global timers
freeze,delay_restart,sfx_timer,music_timer,ui_timer,ui2=0,0,0,0,-99,0
-- global camera values
draw_x,draw_y,cam_x,cam_y,cam_spdx,cam_spdy,cam_gain=0,0,0,0,0,0,0.25
spawn=nil
berry_count=0
fruits={}
islands={{65,2,2},{67,2,3},{97,2,1}}
global_off=0
delay_ending=-99
end_clip={}
all_clip={}
orient={[86]={11,8},[112]={3,0},[113]={11,1},[114]={6,8},[115]={4,15},[116]={0,7}}
secret_timer=-1

-- [entry point]

function _init()
	frames,start_game_flash=0,0
	music(40,0,7)
	lvl_id=0
end

function begin_game()
	max_djump=0
	p_ref,deaths,frames,seconds_f,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col=nil,0,0,0,0,0,true,0,8,6
	music(0,0,7)
	load_level(1)
end

function is_title()
	return lvl_id==0
end

-- [effects]

clouds={}
for i=0,10 do
	add(clouds,{
		x=rnd"128",
		y=rnd"128",
		spd=0.1+rnd"0.4",
		off=rnd(),
		w=24+rnd"24"
	})
end

particles={}
for i=0,24 do
	add(particles,{
		x=rnd"128",
		y=rnd"128",
		s=flr(rnd"1.25"),
		spd=0.25+rnd"5",
		off=rnd(),
		c=12+rnd"2",
	})
end

island_bg={}
for i=0,1 do
	for j=0,1 do
		for q=0,1 do
			add(island_bg,{
				x=i*64+rnd"48",
				y_=j*64+rnd"48",
				off=rnd(),
				amp=rnd"2",
				type=ceil(rnd"3")
			})
		end
	end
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

function spikes_at(x1,y1,x2,y2,xspd,yspd,djump)
	for i=max(0,x1\8),min(lvl_w-1,x2/8) do
		for j=max(0,y1\8),min(lvl_h-1,y2/8) do
			if({[17]=y2%8>=6 and yspd>=0,
			[27]=y1%8<=2 and yspd<=0,
			[43]=x1%8<=2 and xspd<=0,
			[59]=x2%8>=6 and xspd>=0,
			[206]=y2%8>=6 and yspd>=0 and djump==0,
			[222]=y1%8<=2 and yspd<=0 and djump==0,
			[238]=x1%8<=2 and xspd<=0 and djump==0,
			[254]=x2%8>=6 and xspd>=0 and djump==0,
			[207]=y2%8>=6 and yspd>=0 and djump>0,
			[223]=y1%8<=2 and yspd<=0 and djump>0,
			[239]=x1%8<=2 and xspd<=0 and djump>0,
			[255]=x2%8>=6 and xspd>=0 and djump>0})[tile_at(i,j)] then
				return true
			end
		end
	end
end
-->8
-- [update loop]

function _update()
	frames+=1
	global_off+=1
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
			restart_level()
			init_object(player_spawn,spawn.x,spawn.y)
			ui2=5
		end
	end

	if delay_ending>0 then
		delay_ending-=1
		if delay_ending==0 then
			load_level(-1)
		end
	end

	if secret_timer>0 then
		secret_timer-=1
		if secret_timer==0 then
			load_level(8)
			pause_player=false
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
			move_camera(obj, obj.check_type(cam_objs, 0, 0))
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

		foreach(island_bg,draw_islands)

		-- credits
		sspr(unpack(split"72,32,40,32,44,32"))
		spr(78+flr(frames%15/(15/4))*16,60,32)
		center_print("mADDY tHORSON",64,68,1)
		center_print("nOEL bERRY",64,74,2)
		center_print("sPARKY9D",64,80,3)

		-- particles
		foreach(particles,draw_particle)

		colors()

		return
	end

	-- draw bg color
	cls(flash_bg and frames/5 or bg_col)

	-- bg clouds effect
	foreach(clouds,function(c)
		--c.y+=c.spd--cam_spdx
		c.y+=sin(c.off)/6
		c.off+=0.005
		fillp(0x4141.8)
		for i2=1,6 do
			local i=abs(i2-3)
			ovalfill(c.x+i*c.w*0.1,c.y-i*c.w*0.06,c.x+c.w-i*c.w*0.1,c.y+c.w*0.4,cloud_col)
		end
		fillp()
		if c.y>140 then
			c.y=-20
			c.x=rnd"120"
		end
	end)

	--pal(13,5)
	--pal(12,13)
	--pal(4,12)
	foreach(island_bg,draw_islands)
	--pal()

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
	
	-- draw terrain
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,2)

	-- incandescent terrain (???)
	if p_ref and p_ref.djump>0 then
		for k,v in pairs({[5]=4,[14]=4,[13]=4,[4]=4,[10]=7,[9]=14,[8]=5,[7]=14}) do
			pal(k,v)
		end
	end
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,0x10)
	pal()
	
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
		circfill(p.x,p.y,p.t*2,p.c)
	end)

	-- draw level title
	camera()
	if ui_timer>=-40 then
		if ui_timer<0 then
			draw_ui()
		end
		ui_timer-=1
	end
	if ui2>=-40 then
		if ui2<0 then
			draw_time(4,4)
		end
		ui2-=1
	end

	-- ending
	if delay_ending>=0 then
		for i=1,16 do
			local ind=ceil(rnd(#all_clip))
			add(end_clip,all_clip[ind])
			deli(all_clip,ind)
		end
		-- time
		for i in all(end_clip) do
			clip(i[1]*4,i[2]*4,4,4)
			rectfill(0,0,127,127,7)
			--
			spr(70,48,50)
			if secret_timer==-1 then
				?"x"..berry_count.."/6",57,52,5
				spr(12,40,60)
			else
				spr(16,60,60)
			end
			draw_time(49,60,7,5)
			spr(111,39,68)
			?"deaths:"..two_digit_str(deaths),48,69,5
			for f in all(fruits) do
				spr(f,54+orient[f][1],80+orient[f][2])
			end
			clip()
		end
	end

	-- palette
	colors()

end

function restart_level()
	for o in all(crumbles) do
		o.falling=false
		o.timer=-1
		o.spd.y=0
		o.x=o.start.x
		o.y=o.start.y
	end
	for obj in all(objects) do
		if obj.type==launcher then
			obj.x=obj.start.x
			obj.y=obj.start.y
			obj.spd=vector(0,0)
			obj.timer=0
			obj.offset=0
		end
	end
	for f in all(fruitrain) do
		f.x=f.start.x
		f.y=f.start.y
		f.y_=f.y
    	f.follow=false
    	f.tx=f.x
    	f.ty=f.y
		del(fruitrain,f)
	end
end

function colors()
	pal(12, 130, 1)
	pal(13, 133, 1)
	pal(4, 128, 1)
	--pal(11, 138, 1)
	pal(14, 134, 1)
	pal(1, 141, 1)
	pal(8, 129, 1)
	pal(6, 1, 1)
	pal(3, 139, 1)
end

function center_print(text, x, y, c)
	local w = print(text, 0, -1000)
	print(text, x - w / 2, y, c)
end

function draw_particle(p)
	p.off+=min(0.05,p.spd/64)
	if p.timer then
		p.y+=p.spd
		p.x+=sin(p.off)
		p.timer-=1
		if p.timer==0 then
			del(particles,p)
		end
		rectfill(p.x,p.y,p.x+p.s,p.y+p.s,p.c)
	else
		p.x+=p.spd-cam_spdx
		p.y+=sin(p.off)-cam_spdy	
		if p.x>132 then
			p.x=-4
			p.y=rnd"128"
		elseif p.x<-4 then
			p.x=128
			p.y=rnd"128"
		end
		rectfill(p.x+draw_x,p.y%128+draw_y,p.x+p.s+draw_x,p.y%128+p.s+draw_y,p.c)
	end
end

function draw_islands(p)
	p.off+=0.005
	p.y=p.y_+sin(p.off)*p.amp*4
	spr(islands[p.type][1],p.x,p.y,islands[p.type][2],islands[p.type][3])
end

function draw_time(x,y,c1,c2)
	rectfill(x,y,x+32,y+6,c1 or 0)
	?two_digit_str(minutes\60)..":"..two_digit_str(minutes%60)..":"..two_digit_str(seconds_f\30),x+1,y+1,c2 or 7
end

function draw_ui()
	local offset=max((abs(ui_timer+20)-15)/3,0)
	rectfill(64,4-offset,124,16-offset,4)
	rect(64,4-offset,124,16-offset,14)
	local title=lvl_title or lvl_id.."00 m"
	center_print(title,94,8-offset,5)
	draw_time(4,4)
end
-->8
-- [player class]

player={
	init=function(this)
		p_ref=this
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
		this.berry_timer=0
    	this.berry_count=0
	end,
	update=function(this)
		if pause_player then
			return
		end

		-- horizontal input
		local h_input=btn(➡️) and 1 or btn(⬅️) and -1 or 0

		-- spike collision / bottom death
		if spikes_at(this.left(),this.top(),this.right(),this.bottom(),this.spd.x,this.spd.y,this.djump) or this.y>lvl_ph then
			kill_player(this)
		end

		-- on ground checks
		local on_ground=this.is_solid(0,1)
		for i=max(0,this.left()\8),min(lvl_w-1,this.right()/8) do
			for j=max(0,this.top()\8),min(lvl_h-1,this.bottom()/8) do
				if tile_at(i,j)==17 or (tile_at(i,j)==206 and this.djump==0) or (tile_at(i,j)==207 and this.djump==1) then
					on_ground=false
					break
				end
			end
		end

		if on_ground then
			this.berry_timer+=1
		  else
			this.berry_timer=0
			this.berry_count=0
		  end
	  
		  for f in all(fruitrain) do
			if this.berry_timer>5 and f then
				this.berry_timer=-5
				if f.type==fruit then
			  		this.berry_count+=1
					berry_count+=1
			  		got_fruit[f.fruit_id]=true
					add(fruits,f.spr)
			  		init_object(lifeup, f.x, f.y,this.berry_count)
				elseif f.type==key then
					init_object(lifeup, f.x, f.y,-1)
					sfx"23"
					sfx_timer=10
					has_key=true
				end
			  	del(fruitrain, f)
			  	destroy_object(f)
			  	if (fruitrain[1]) fruitrain[1].target=this
			end
		  end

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
		if (this.dash_effect_time>0) this.dash_effect_time-=1

		-- dash startup period, accel toward dash target speed
		if this.dash_time>0 then
			this.init_smoke()
			this.dash_time-=1
			this.spd=vector(appr(this.spd.x,this.dash_target_x,this.dash_accel_x),appr(this.spd.y,this.dash_target_y,this.dash_accel_y))
		else
			-- x movement
			local maxrun=1
			local accel=on_ground and 0.6 or 0.4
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
			if h_input~=0 and this.is_solid(h_input,0) then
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
						-- wall jump smoke
						this.init_smoke(wall_dir*6)
					end
				end
			end

			-- dash
			local d_full=5
			local d_half=3.5355339059 -- 5 * sqrt(2)

			if this.djump>0 and dash then
				this.init_smoke()
				this.djump-=1
				if this.is_flag(0,0,5) then
					kill_player(this)
				end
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
		draw_hair(this,this.flip.x and {1,2,3,4,5} or {2,3,4,5,6})
		draw_obj_sprite(this)
		draw_hair(this,this.flip.x and {6} or {1})
		pal()
		fillp()
	end
}

function create_hair(obj)
	obj.hair={}
	for j=1,6 do
		add(obj.hair,{})
		for i=1,2+(j%2==0 and 1 or 0) do
			local c_=({12,2,1})[i]
			add(obj.hair[j],{["x"]=obj.x + j + 1,["y"]=obj.y+2,["c"]=c_,["off"]=rnd()})
		end
	end
end

function set_hair_color(djump)
	for i=0,3 do
		local grad={[0]=2,12,2,1}
		local grad2={[0]=9,10,9,10}
		pal(grad[i],djump==1 and grad2[(i+ceil(global_off/6))%4] or grad[(i+ceil(global_off/6))%4])
	end
end

function draw_hair(obj,set)
	local last=vector(obj.x+(obj.flip.x and 6 or 2),obj.y+(btn(⬇️) and 4 or 3))
	
	for j in all(set) do
		local l_=vector(obj.x+1+j,obj.y+2)
		for i,h in ipairs(obj.hair[j]) do
			h.x+=(l_.x+(obj.flip.x and 0.5 or -0.5)-h.x)/2+sin(h.off)*((i-1)*0.1)
			h.y+=(l_.y+0.5+(abs(obj.spd.y)>0.25 and 0 or 1.5)-h.y)/2
			h.off+=0.05
			--circfill(h.x,h.y,1,h.c)
			line(l_.x,l_.y,h.x,h.y,h.c)
			circfill(h.x,h.y,--[[abs(i-4)/2]]1,h.c)
			l_=h
		end
	end
	
	--[[for i,h in ipairs(obj.hair) do
		h.x+=(last.x-h.x)/1.5
		h.y+=(last.y+0.5-h.y)/1.5
		circfill(h.x,h.y,mid(4-i,1,2),1)
		last=h
	end]]
end

function kill_player(obj)
	p_ref=nil
	sfx_timer=12
	sfx"0"
	deaths+=1
	for dir=0,0.875,0.125 do
		add(dead_particles,{
			x=obj.x+4,
			y=obj.y+4,
			t=2,
			dx=sin(dir)*3,
			dy=cos(dir)*3,
			c=obj.djump==1 and 10 or 12
		})
	end
	destroy_object(obj)
	delay_restart=15
end

player_spawn={
	init=function(this)
		if not spawn then
			spawn=vector(this.x,this.y)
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
		for i=1,#fruitrain do
			local f=init_object(fruitrain[i].type,this.x,this.y,fruitrain[i].spr)
			f.follow=true
			f.target=i==1 and this or fruitrain[i-1]
			f.r=fruitrain[i].r
			f.fruit_id=fruitrain[i].fruit_id
			fruitrain[i]=f
		  end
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
				local p=init_object(player,this.x,this.y)
				if (fruitrain[1]) fruitrain[1].target=p
			end
		end
	end,
	draw= player.draw
}
-->8
-- [objects]


plate={
	init=function(this)
		this.layer=0
	end,
	draw=function(this)
		rectfill(434,39,455,64,8)
		rect(434,39,455,64,6)
	end
}

button={
	subcat=puzzle,
	init=function(this)
		this.rune=({[50]=86,[52]=112,[54]=113,[56]=114,[58]=115,[60]=116})[this.x/8]
		this.rune_x=435+flr(rnd(12))
		this.rune_y=40+flr(rnd(16))
		this.active=false
		this.preview=false
		this.hitbox=rectangle(1,5,6,3)
		this.layer=2
		this.dl=0
	end,
	update=function(this)
		if p_ref and this.objcollide(p_ref,0,0) then
			this.preview=true
			this.layer=4
		else
			this.preview=false
			this.layer=2
		end
		if btnp(5) and this.preview then
			this.active=not this.active
			pause_player=not pause_player
			p_ref.spd=vector(0,0)
			p_ref.spr=1
			this.dl=10
		end
		if this.active then
			for i=0,3 do
				local mov_=({[0]={-1,0},{1,0},{0,-1},{0,1}})[i]
				if btnp(i) then
					this.rune_x+=mov_[1]
					this.rune_y+=mov_[2]
				end
			end
			this.rune_x=mid(this.rune_x,435,446)
			this.rune_y=mid(this.rune_y,40,55)
			-- if align
			local ct=0
			for p in all(puzzle) do
				if orient[p.rune][1]==p.rune_x-435 and orient[p.rune][2]==p.rune_y-40 then
					ct+=1
				end
			end
			if ct==6 then
				this.active=false
				this.layer=2
				secret_timer=60
			end
		end
		if this.dl>0 then this.dl-=1 end
	end,
	draw=function(this)
		draw_obj_sprite(this)
		if this.active or this.preview or secret_timer>-1 then
			pal(14,10)
			pal(5,9)
		end
		spr(this.rune,this.rune_x,this.rune_y)
		pal()
		if this.preview then
			?"❎",this.x+1,this.y-4,14
		end
		if this.active then
			for i in all({{"⬅️",-7,-4},{"➡️",9,-4},{"⬆️",1,-10},{"⬇️",1,2}}) do
				?i[1],this.x+i[2],this.y+i[3],9
			end
		end
	end
}

fall_floor={
	subcat=crumbles,
	init=function(this)
    this.collides=true
    this.solid_obj=true
    this.collideable=true
    this.falling=false
    this.timer=-1
    this.quiet=false
	this.start=vector(this.x,this.y)
  end,
  update=function(this)
    if this.timer==-1 and p_ref then
      if this.objcollide(p_ref,-1,-1) or this.objcollide(p_ref,1,-1) then
        this.timer=10
        --sfx"40"
      end
    elseif this.timer>0 then
      this.timer-=1
    elseif this.timer==0 then
      this.falling=true
    end
    if this.falling then
      if this.spd.y<3 then
        this.spd.y+=0.2
      end
      if this.is_solid(0,1) then
        if not this.quiet then
          --sfx"40"
          this.quiet=true
        end
        this.falling=false
        this.spd.y=0
      end
      if this.y>lvl_ph then
        destroy_object(this)
      end
    end
	this.spd.x*=0.94
  end,
  draw=function(this)
    if this.timer>0 then
      spr(25,this.x+rnd(3)-1,this.y+rnd(3)-1)
    else
      draw_obj_sprite(this)
    end
  end
}

function break_fall_floor(obj)
	if obj and obj.state==0 then
		psfx"15"
		obj.state=1
		obj.delay=15 -- time until it falls
		obj.init_smoke()
	end
end

balloon={
	init=function(this)
		this.offset=0
		this.start=this.y
		this.timer=0
		this.hitbox=rectangle(-1,-1,10,10)
		this.active=this.spr==21 and 0 or -1
	end,
	update=function(this)
		if this.active>-1 then
			if this.spr<24 then
				this.offset+=0.01
				this.y=this.start+sin(this.offset)*2
				this.spr=flr(22.5+sin(frames/30))
				if frames==18 then
					this.flip.x=not this.flip.x
				end
				local hit=this.player_here()
				if this.active==0 and hit and hit.djump==0 then
					psfx"6"
					this.init_smoke()
					hit.djump=1
					this.spr=24
					this.timer=60
				end
			elseif this.timer>0 then
				this.timer-=1
			else
				psfx"7"
				this.init_smoke()
				this.spr=21
			end
		else
			if p_ref and p_ref.dash_effect_time>0 and this.objcollide(p_ref,0,0) then
				this.active=15
				p_ref.djump=1
			end
		end
		if rnd()<0.2 and this.timer==0 then
			add(particles,{
				x=this.x+rnd(8),
				y=this.y+rnd(8),
				s=flr(rnd"1.25"),
				spd=-0.25-rnd"1",
				off=rnd(),
				c=this.active==-1 and 7 or 10,
				timer=6+flr(rnd"6")
			})
		end
		if (this.active>0) this.active-=1
	end,
	draw=function(this)
		if this.active==-1 then
			pal(7,5)
		end
		draw_obj_sprite(this)
		pal()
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

fruitrain={}
fruit={
  check_fruit=true,
  subcat=plums,
  init=function(this)
	this.start=vector(this.x,this.y)
    this.y_=this.y
    this.off=0
    this.follow=false
    this.tx=this.x
    this.ty=this.y
  end,
  update=function(this)
    if not this.follow then
      local hit=this.player_here()
      if hit then
        hit.berry_timer=0
        this.follow=true
        this.target=#fruitrain==0 and hit or fruitrain[#fruitrain]
        this.r=#fruitrain==0 and 12 or 8
        add(fruitrain,this)
      end
    else
      if this.target then
        this.tx+=0.2*(this.target.x-this.tx)
        this.ty+=0.2*(this.target.y-this.ty)
        local a=atan2(this.x-this.tx,this.y_-this.ty)
        local k=(this.x-this.tx)^2+(this.y_-this.ty)^2 > this.r^2 and 0.2 or 0.1
        this.x+=k*(this.tx+this.r*cos(a)-this.x)
        this.y_+=k*(this.ty+this.r*sin(a)-this.y_)
      end
    end
    this.off+=0.025
    this.y=this.y_+sin(this.off)*2.5
  end
}

--[[function check_fruit(this)
	local hit=this.player_here()
	if hit then
		hit.djump=max_djump
		sfx_timer=20
		sfx"13"
		collected[this.id]=true
		init_object(lifeup,this.x,this.y)
		destroy_object(this)
		if time_ticking then
			fruit_count+=1
		end
	end
end]]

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
		?this.spr==-1 and "★" or this.spr<=5 and this.spr.."000" or "1UP",this.x-4,this.y-4,7+this.flash%2
	end
}

fake_wall={
	is_fruit=true,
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
	init_object(fruit,this.x+ox,this.y+oy,26).id=this.id
	destroy_object(this)
end

key={
	subcat=plums,
  	init=function(this)
		this.start=vector(this.x,this.y)
    	this.y_=this.y
    	this.off=0
    	this.follow=false
    	this.tx=this.x
    	this.ty=this.y
  	end,
	update=function(this)
		this.spr=flr(9.5+sin(frames/30))
		if frames==18 then -- if spr==10 and previous spr~=10
			this.flip.x=not this.flip.x
		end
		--[[if this.player_here() then
			sfx"23"
			sfx_timer=10
			destroy_object(this)
			has_key=true
		end]]

		fruit.update(this)
	end
}

chest={
	is_fruit=true,
	init=function(this)
		this.x-=4
		this.start=this.x
		this.timer=20
		this.b_spr=this.spr
		this.spr=20
	end,
	update=function(this)
		if has_key then
			this.timer-=1
			this.x=this.start-1+rnd"3"
			if this.timer<=0 then
				init_object(fruit,this.start,this.y-4,this.b_spr)
				destroy_object(this)
			end
		end
	end
}

trigger={
	subcat=cam_objs,
	init=function(this)
		this.hitbox.w=({48, 64, 80, 48, 96})[this.spr-111]
		this.hitbox.h=({48, 64, 80, 96, 48})[this.spr-111]
		this.spr = 0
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
		this.spr=117
		this.hitbox=rectangle(-1,-1,10,10)
	end,
	update=function(this)
		if spawn.x~=this.x and spawn.y~=this.y then
			this.spr=117
			if p_ref and this.objcollide(p_ref,0,0) then
				spawn=vector(this.x,this.y)
			end
		else
			this.spr=118+frames/5%3,this.x,this.y
		end
	end
}

mem1={
	init=function(this)
		this.spr=0
		this.active=0
		this.hitbox=rectangle(-8,-16,24,24)
		this.ct=-1
		this.dl=-1
	end,
	update=function(this)
		if this.active==0 and p_ref and this.objcollide(p_ref,0,0) then
			pause_player=true
			p_ref.spd.x=0
			p_ref.spd.y=1
			p_ref.spr=1
			this.active=1
			this.ct=5
			this.dl=15
		end
		if this.active<4 then
			if this.ct>0 then
				this.ct-=1
			end
		else
			if this.ct<5 then
				this.ct+=1
			end
		end
		if this.dl>0 then
			this.dl-=1
		end
		if this.dl==0 then
			if this.active==4 then
				if lvl_id>=7 then
					delay_ending=64
					for i=0,31 do
						for j=0,31 do
							add(all_clip,{i,j})
						end
					end
					time_ticking=false
					sfx(55)
				else
					pause_player=false
				end
				destroy_object(this)
			end
			if btnp(4) then
				this.active+=1
				this.dl=5
			end
		end
	end,
	draw=function(this)
		local message_=({[5]={
			"wHAT IS IT YOU SEEK?",
			"a TIME OUTSIDE OF TIME?",
			"sOMETHING THAT NEVER WAS?",
			"sOMETHING THAT NEVER WAS?"
		},
		[7]={
			"tHE DESTINATION IS|THE SEARCH ITSELF.",
			"tHIS PLACE EXISTS|ONLY IN YOUR MIND.",
			"bE FREE, SEEKER.",
			"bE FREE, SEEKER."
		},
		[11]={
			"wHEN YOU SEE|BEHIND THE VEIL,",
			"tHE GREAT LIE|OF THE PAST,",
			"wILL YOU ACCEPT IT?",
			"wILL YOU ACCEPT IT?"
		},})[lvl_id][this.active]
		if message_ then
			for i=0,1 do
				for j=0,1 do
					rectfill(10+i+j,12-i+j+this.ct/2,118-i-j,28+i-j+this.ct/2,({{14,4},{5,13}})[this.ct>1 and 2 or 1][j+1])
				end
			end
			local total_message=split(message_,"|")
			for i=1,#total_message do
				center_print(total_message[i],65,17-4*#total_message+6*i+this.ct/2,({14,5})[this.ct>1 and 2 or 1])
			end
		end
	end
}

launcher={
	init=function(this)
		this.start=vector(this.x,this.y)
		this.collides=true
    	this.solid_obj=true
    	this.collideable=true
		this.dir=this.spr==40 and "x" or "y"
		this._other=({["x"]="y",["y"]="x"})[this.dir]
		local _other=this._other
		this.offset=0
		this.hitbox=rectangle(1,0,14,16)
		this.timer=0
		this.layer=-1
		--visual rails
		this._rail=vector(this.x,this.y)
		this.rail_len=vector(0,0)
		--start pos
		local cdir=vector(0,0)
		for i=this[_other],0,-8 do
			cdir[_other]=i-this[_other]
			if not this.is_solid(cdir.x,cdir.y) then
				this._rail[_other]-=8
				this.rail_len[_other]+=1
			else
				break
			end	
		end
		--rail len
		local lvl_dim=vector(lvl_pw,lvl_ph)
		for i=this[_other],lvl_dim[_other],8 do
			cdir[_other]=i-this[_other]
			if not this.is_solid(cdir.x,cdir.y) then
				this.rail_len[_other]+=1
			else
				break
			end
		end
	end,
	update=function(this)
		
		for axis in all({"x","y"}) do
			for i=-1,1 do
				local cdir=vector(0,0)
				cdir[axis]=i
				if this.timer==0 and axis==this.dir then
					local hit=this.check_type(crumbles,cdir.x*3,cdir.y*3)
					if hit then
						hit.spd.y=-1
						hit.spd[this.dir]=i*4
						sfx(8)
						this.timer=20
						this.init_smoke(cdir.x*6,cdir.y*6)
					end
				end
				if p_ref and this.objcollide(p_ref,cdir.x,cdir.y) then
					if this.timer==0 and axis==this.dir then
						p_ref.spd.y=-1
						p_ref.spd[this.dir]=i*3.8
						sfx(8)
						this.timer=20
						this.init_smoke(cdir.x*6,cdir.y*6)
					elseif axis~=this.dir and p_ref.dash_effect_time>0 then
						this.spd[axis]=i*-3
						p_ref.spd=vector(sign(p_ref.spd.x)*-1.5,-1.5)
      					p_ref.dash_time=-1
					end
					break
				end
			end
		end
		if this.timer>0 then
			this.timer-=1
		end
		this.spd.x*=0.875
		this.spd.y*=0.875
		-- bounce
			for i=-1,1 do
			local cdir=vector(0,0)
			cdir[this._other]=i
			if this.is_flag(cdir.x,cdir.y,0) then
				this.spd[this._other]=i*-0.6
			end
		end
	end,
	draw=function(this)
		--draw rails
		local axis=({["x"]="y",["y"]="x"})[this.dir]
		for i=1,this.rail_len[axis] do
			local cdir=vector(0,0)
			cdir[axis]=i*8
			spr(this.spr+2,this._rail.x+cdir.x,this._rail.y+cdir.y)
			cdir=vector(8,8)
			cdir[axis]=i*8
			spr(this.spr+2,this._rail.x+cdir.x,this._rail.y+cdir.y,1,1,axis=="y",axis=="x")
		end

		pal(12,this.timer==0 and 8+(frames/3)%3 or this.timer > 45 and 7 or 12)
		for i=0,3 do
			spr(this.spr,this.x+(i%2)*8,this.y+flr(i/2)*8,1,1,i%2==1,i>1)
			-- arrow bounce
			local off_=vector(this.timer/15*sign((i%2)-0.5),this.timer/15*sign(flr(i/2)-0.5))
			off_[this._other]=0
			spr(this.spr+1,this.x+(i%2)*8+off_.x,this.y+flr(i/2)*8+off_.y,1,1,i%2==1,i>1)
		end
		pal()
	end
}

-- [object class]

function init_object(type,x,y,tile)
	-- generate and check berry id
	local id=x..":"..y..":"..lvl_id
	if type.check_fruit and got_fruit[id] then 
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
		fruit_id=id,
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
		obj.is_flag(ox,oy,0) or -- solid terrain or
		(((p_ref and p_ref.djump==0) or not p_ref) and obj.is_flag(ox,oy,5)) -- incandescent blocks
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

	function obj.check_type(cat,ox,oy)
		for other in all(cat) do
			if other and other~=obj and obj.objcollide(other,ox,oy) then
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
						obj.spd[axis],obj.rem[axis]=0,0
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

	if obj.type~=trigger then
		add(objects,obj);
	end
	if obj.type.subcat then
		add(obj.type.subcat,obj)
	end

	(obj.type.init or stat)(obj)

	return obj
end

function destroy_object(obj)
	del(objects,obj)
end

function move_camera(obj, obj2)
	local target_x
	local target_y
	if obj2 then
		target_x=cam_gain*((obj2.hitbox.w/2+obj2.x)-((obj2.hitbox.w/2+obj2.x)-(4+obj.x))/2-cam_x)
		target_y=cam_gain*((obj2.hitbox.h/2+obj2.y)-((obj2.hitbox.h/2+obj2.y)-(4+obj.y))/2-cam_y)
	else
		target_x=cam_gain*(obj.hitbox.w/2+obj.x+obj.spd.x-cam_x)
		target_y=cam_gain*(obj.hitbox.h/2+obj.y+obj.spd.y-cam_y)
	end

	--cam_spdx=cam_gain*(4+obj.x-cam_x)+obj.spd.x
	--cam_spdy=cam_gain*(4+obj.y-cam_y)+obj.spd.y
	cam_spdx=appr(cam_spdx, target_x, 2)
	cam_spdy=appr(cam_spdy, target_y, 2)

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

	-- check for music trigger
	if music_switches[next_lvl] then
		music(music_switches[next_lvl],500,7)
	end

	load_level(next_lvl)
end

function load_level(id)
	has_dashed,has_key,spawn= false

	-- remove existing objects
	foreach(objects,destroy_object)
	--crumbles,cam_objs,plums={},{},{}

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
	[-1]="-1,-1,0,0",
	"0,0,4,2,vALE",
	"2,2,2,1,oLD pATH",
	"4,2,3,2,cROSSING",
	"0,2,2,2,cLIFFSIDE",
	"2,3,1,1,wINDBREAK",
	"4,0,4,2,nORTH rIDGE",
	"7,2,1,1,sHELTER",
	"0,0,2,1,mORAINE",
	"0,0,2,2,eSKER",
	"0,0,1,3,gENDARME",
	"0,0,1,1,vEIL"
}

-- mapdata string table
-- assigned levels will load from here instead of the map
mapdata={
	[8]="252525262425252525252525452532332425252525253e2525252525252612242525252624252525253e2525252612cc24252525252d2e323e252d1c25261224252525261c2525252d2e25252526133b2e254532323e2e1b1b242525253313242525252624252525252525252526283b2e32331b1b1b2e2b3b31323233ec113125254526313232252525252532332b3b2e2b1b0076602f2b3b2e2e1c2d122122252525261b1b1b31322e25261b0000151b0000000e0e0e000031252526122425252525262b0000193b2e32332b00000011000000000000000019242526122425252525332b0011003b2e2bfc7f0011112e11111100000000003b313226122425253233ec003b202b3b2edc12133b2e2e2e2e2e2e2b00607f00001b1b370b2425261212127f001b0000fc12ec00001b1b301b1b1b0000fc127f0000111b3b31322612ec0b12dc7f60dc1212127f00003b302b150000601212ec003b272b601212331213000b12121212cc1212ec00003b3011110000fc12cc13003b372b0b12122223000100fc121213000bcc127f003b372f2e2b601213000000001b00000b12255f22552223cc13000000000b1300003b2123dc12ec0000000000000000000b252545252526111111111111110000003b242612121300111111111111111111252525252526212222222222232b00003b242612ec003b212222222223212222",
	[9]="2525252525252525252525252525252525452d242525252e3233121212121213253e2525252525253e25252525252525252526242545322e12121212121213002d2e2e25252d2e2e2e1c25252d2e2e2e1c2526313233122e1212121212127f0025252525252525252e2525252525261c252533121212122e1212130b1212ec002525252525252525252525252545262425262b0b1212122ecc1300000bcc130025252525452525253e2525252525263132262b60121213000000000000000000252525252525252d2e2525252525261212372bfc12ec00000000000000110000252525252532323e2e32323e32252612ec1b601212137600000000003b272b003e3232323312133b2e2b0b1212312612127f3422222321232b0000003b372b002545252dcc13003b2e2b000b130b371212121231323324261100000000000011252525261100003b2e2b00000000fc121212121212cc3125232b0000607f3b2125252525231111001b00110000601212121212cc13003b24261160dc12133b2425252525252223dc7f3b272b000b12121212130000003b2e2e2f1212ec003b24252d323e32323312133b302b0000fc1212127f0000003b24262bfc12127f3b3132331b1b1b1b1b0b7f3b372b00000b1212cc130000001131332b0bcc12127f1b1b1b000000000060130000000011000b13000000003b2123190000000bcc12dc0060dc7f0060dc13000000283b27111111111111003b24262b00000000110b12dc121212dc1213607f0000003b37273535362123111124332b0000003b272b0b1212121212ec6012ec000000001b37cc131b24262123301b00607f283b302b60130b1212343536215523760000001b00113b31333133302b601213003b302bfc003b343536133b242545232b0000001120001bfc133b3711fcec00003b372b0bdc7f1b1b1b003b312525262b000011202b0060ec003b2123cc130015001b000012127f000000003b2e25262b003b3422232b0b1300111c26110000607f0060dc12cc13000000003b1c25261111003b31262b00153b2e2425232b000bccdc1212130011111100003b2e252522232b00fc372b00003b2e2425262b0000000bcc1311112122232b003b2e32323e3311000bec000000001b2425331111111111111122224f25262b003b2e2b1b3b30201160127f0000003b3133212248232155222225253232332b003b2e2b153b242e2e121212dc7f00003b214f252526242545252526242d1b00607f1b00111131332bfc121212127f003b31252525262425252525261c267f01fc13003b212248232b0b12121212ec00003b24252526242525252526245f5522232b003b244525262b60121212cc1300003b242d1c2624252525252624252525262b003b242525262bfc121213000000003b2425252624252525",
	[10]="32323312133b2426242525252e252525262bfcec003b2426313232253e1c4525262b0b13ce3b31331b1b1b312e252525262b00fecdee1b1b0000001b2e25252526111111de0000000000003b2e3e32322e2e2e2e2b0000001100003b2e12cc123232332b0000003b2711003b2eec150b1b2e2b000000003b31362b000b130000001b0000000000001b1900111100001100607f00001100001111112123111120dc12ec003b2f11112122233133212222121213003b2e2223242533121231252512ec0000113132331c262b0b1212313e1213003b21231b3b24332b150bcc12241300003b3133151130efee1111000b2411000000ce00002126ef3b3423111124232b003b2011113133cfee00370d0f1c331100001b21224f2e2eefee00003b2422232b003b24452526ef127f0011112425332b003b24252526efcc133b2e2e2e331b00003b313e3233efee0000280b241b0000116012cc13fecdee00001111317f003b20cc130011fecdee003b21222213000000111111202b0000001131323f11111111212223190000003b21222222222321224f252d2b0000003b31252525252624252525262b76607f001b3125453233242d1c25262122222311001b1c25133b242525252624452533202b3b3132153b313f323233313e331b1b00001b1b003b2e2e254525252d2b00000060dc7f003b312525323225262b0060dc12121200001b31261b1b31332b60121212cc137f00191b3011003800000b1212130000ec00003b372e0011110000fcec000000127f00003b2e3b21232b000b1311111112ec00003b2e001c26111111112122550b127f76001b00245f224822232425253b2148222321224f45253232333132323b3132323331323232332b0b131b1b1b3b2e2b0bec003b2e2e1b0011110000003b2e2b00fc7f3b1c262b3b34367f01603b3000110b133b312611001b212255223b303b272b00003b37272b3b242525253b2e3b37110000003b37113b31323e3260ec000b272b00607f3b203b2425252512127f00302b6012127f003b1c2545251212127f372bfc1212ec003b24252525",
	[11]="2525262425252624252525452525252525252d313e32333132252525252d1c2525252e2b0b121212123132323f25252525252e2b000b130bcc121231251c252525252e2b000000dd110b12123124252532332b0000343621232b0b133b2425252e2b000000192031332b11003b313e322e2b00000000110b12dc2711003b242e2e1100001111202b0b1237202b3b242522232b0021232b00000b34232b3b1c2532331100242e110000001b372b3b24252248232b312e2e2b607f111b001124252525262b1b2e2b000bcc2e1111214f253f323311111b607f00012e5523242525252621482311fc127f0f2e252d1c25252526242525231212127f2e2526242525"
}

-- list of music switch triggers
-- assigned levels will start the tracks set here
music_switches={
	[5]=20,
	[6]=0,
	[8]=22,
	[11]=0,
}

--@end

-- tiles stack
-- assigned objects will spawn from tiles set here
tiles={}
foreach(split([[
1,player_spawn
8,key
21,balloon
24,balloon
25,fall_floor
40,launcher
56,launcher
64,fake_wall
71,plate
86,fruit
87,button
112,fruit
113,chest
114,chest
115,fruit
116,chest
118,flag
221,mem1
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
0000000000000000000000000cccccc00000000000000000000000000000000000eeeee0000eee000000e00044444444005550003b3b3b3b3b3b3b3b3b3b3b3b
000000000cccccc00cccccc0cccccccc0cccccc00ccccc00000000000cccccc000e000e0000e0e000000e00004444444054e45003555333553333555533553b3
00000000cccccccccccccccccccffffcccccccccccccccc00cccccc0ccf4ff4c00e505e0000e0e000000e00004444444544e445000045b30003b000003054033
00000000cccffffccccffffcccf4ff4ccccffffccffffcc0ccccccccccfffffc005eee500005e5000000e000004444445d4dee50004500b00030000000005403
00000000ccf4ff4cccf4ff4c0cfffff0ccf4ff4cc4ff4fc0cccffffcccfffffc0000e0000000e0000000e0000044444454444450045000000000000000000540
000000000cfffff00cfffff0002222000cfffff00fffffc0ccfffffc0c2222c00055e0000005e0000000e00000044044054d4500450000000000000000000054
0000000000222200002222000d0000d00d222200002222d00cf4ff40002222000005e0000000e0000000e0000000004400555000500000000000000000000005
0000000000d00d0000d000d00000000000000d000000d0000dd222d000d00d0000eee0000005e0000000e0000000000400000000000000000000000000000000
a000000000000000444444444444444400000000000770000077000000000700000770000eeee550000b0000e544e544ee5ddddd000000000000000070000000
9a00a00000000000444444444444440000000000007aa700007a70000000770000700000e5555ee500b30b007e547e54e5dddddd007700000770070007000007
09a0a90a0000000044444444444440000eeeeee007a7aa7007a777000007a700000000705ee5d55e000b30000e500e50eee5de5d007770700777000000000000
009aa9a9000000004444444444404000e11dddde7a7aaa9779aaaa700007a70070000007d5544dde001122000e000e00e55dd5dd077777700770000000000000
0009aa90007000704444444444000000e1ddddde7aaaa9970799aaa7007a700070000007e44045e50111122007000700edddeee5077777700000700000000000
0000a90000e000e04444444444000000eeeeeeee079a997000799970007a700007000000ed54445d011112c000000000edde555d077777700000077000000000
000a900007e007e04444444444000000e1d00dde00799700000797000077000000000700d4ddddd5021122c0000000005d55dddd070777000007077007000070
00a900004e554e554444444440000000e1ddddde000770000000770000700000000770000d5d4d5000222c0000000000e5dddddd000000007000000000000000
4bbbbbb44bbbbbbbbbbbbbbbbbbbbbb4e5ddddddddddddddddddddee4bbbbbb405eeeeee0000000004d000004400000007777770dddddddeeeeeeeee3be3bb3e
bb333b3bbb3b3333333b333b33b33b3beeddddddddddddddddddd5eebbb33bb35555e55500000000044000004e70000077777777dd5555eeed5d555ee35d335e
b33dd333b333dd3dd3333333d33dd33eee5ddddddddddddddddddeee3b3333335444e4440000000004d400045eee700077777777ddd5eee55dddddd55dddd3d5
33dddd3ee33ddddddd33dd3dddddd3eeeeeddddddddddddddddddeeeb33ddee30444444400000000040040405500000077773377dddd555eeee5d5d5eee5d5d5
35ddd5eeeddd5ddddddddddddd5dddeeeeeddddddddddddddddd5eee3e5dddee0044444500075c0004d0040044000000777733775ee5dddee55dddd5e55dddd5
ee5ddeeee5d5eddddddddddddde5dddeeeedddddddddddddddddeedeeeedddee0044445c0075c000040040404e70000073773337d55ee5de5dd55eee5dd55eee
eee55eeeeededdddddddddddddeedd5eeedddddddddddddddddded5eeeedddde004445cc075c000004d400045eee70007333bb37ddd55d5e5dddd55e5dddd55e
4eeeeee4eeddddddddddddddddddddeeedddddddddddddddddddddeeeeddddde004445cc0ecc000004400000550000000333bb30ddddddee5555555555555555
ee5dddeee5ddddddddddddddddddddee4bbbbbbbbbbbbbbbbbbbbbb4eeeddd5e0550000000000000000000000000000703333330ee5ddddddddddddddddddddd
eeedddeeeeddd55dddddddddddddddeebb3b33333b33333b33333bbbeeedd5ee554400000000007e4444444400007eee03b33330e5dbbdddddd55ddddddddddd
eeeddddeee5ddeedddddddddd55ddddeb333ddd3b33dd333dddd33b3eedddeeee54444440000075c4d0d0d4d0000005503333330ed3b3e5d5eeddddd55ddddd5
eedddd5eeeeddeeddd555ddddeedd55e3e3ddddd3dddddd5dddddd33ee5ddeeee5444444000075cc04000400000000040333b330edd335ddd555ee5ddddd5555
e5ddd5eeeeedddddd5eee55dddd55eeeeeddddd5ddddd55e5dddd53eeeedddeeeee4444400005c00004040000000000700333300e5e35ee55ddd55ddddd5eee5
ee5ddeeeeee5dd555eeeeee5555eeeeeee5d555ee5555eeee5dd5eeeeeedd5eee54444550000c0000004000000007eee00044000ed55d55de555ddd55dddddd5
eeeddeeeeeee55eeeeeeeeeeeeeeeeeeeee5eeeeeeeeeeeeee55eeeeeee55eeee54445cc000000000040400000000055000440005eee5dddeeeeeeeeedddd55e
eeddddee4eeeeeeeeeeeeeeeeeeeeee44eeeeeeeeeeeeeeeeeeeeee44eeeeee4e5445ccc00000000040004000000000400999900e555ddddeeeeeeeeeeeeeeee
4eeee44e0000000000d0000000000d0000000000dddddddd0000000000000000bbbeeebb0000000000000000000000000000000000000000000a0000bbb3dddd
eee5eeee0000000000dd000000000dd000000000deee5ddd0000ee0000000000335ee33b00000000000000000000000000000000000000000a09a0a0333ddddd
ee5dddee000000000dddd0000000ddd000000000d5eedddd00000e5000000000d3d553330000000000000000000000000000000000000000a9009a00d3dddddd
eeeddddd0000d000ddccd0000000dcdd00000000dd55dddd0eeeeee000000000dddddd3d000000000000000000000000000000000000000008908900dddddddd
eedd5ddd000dd00dddccdd00000ddccd000d0000ddddd5ee00555e5500000000dddddddd000000000000000000000000000000000000000000898800dddddddd
4edde5dd000ddd0ddccccc00000dccccc0dd0000d5eedd550eee0e5000000000dddddddd00000000000000004dddddd4000000000000000000000000dddddddd
4e5deedd00ddcdcddcccccc000dcc4cccddc0000dd55eddd00e550500eeeeee0dddddddd001c00100100000004444440000010001000000000000000dddddddd
e5eddddd00ddcccdccc44cc000cc444ccdccd000dddddddd00050000ddd44ddddddddddd001c001c00c000110111041110001c001c00000000000000dddddddd
eeeddddd0dcdc44ccc4444c40ccc444cdc4cc0003bbb33bb000000000000000000070000001c001c0100100cc4ccc41cc10011101c00000000a00a09dd3bbbbb
4e5d5ddd0dcc44dcc44444440cc4444cc444c000333ee3b30ee00ee000000000007700000411141c41c41c444411444114c41ccc114444000a09a900ddd333bb
45dde5dd00cc44cc44444440ccc444cc44444000d355ee330e5500550000000000777000001ccc1c01c01c00010c1000cc001c001cc100000a909a00dddd3333
eedddddd000c44c444444400cc4444c444444c005eed553d0e500ee00000000000777000001c001c11101c0000111c0111001c001c01c00008908900dddddd3d
eeeddddd0000444440444400c444444444444400d55ddddd0ee000e50eeeeee007737700004c000c0dcc0c00000ccc04ccc00c000c44c00000898800dddddddd
e5eed5ee00000444400440000444444444444400ddddeee500e500e50d4444d07b33b700004000000040000000000004000000000404000000000000dddddddd
ee5e5eee000000440000400004444c4444444400dd55d55d00e50ee500444400b3333b70040400000004400000000040400000000440000000000000dddddddd
4eeee4ee000000400000000004444c44444440005ddddddd00050055ddd44ddd003333b000400000000404000000000e000000004000000000000000dddddddd
0000000400000dd00000000000440c44444440000000000000000000000000000733333b004000000000440000e000ee0000000400000000000000000eeeee00
00000044000dddddddd0000000400cc4444400000022022000000000000000000b33b33004040000000000400e300033b00004400000000000a0a000e4454450
00000444ddddcccc44cccc00000004c4444400000012221000000000300000000b3bb3b70040000000e00004b35bb333bb004040000000000a909a0054054050
000044440dccc4444444c000000004444440000000012100000000000b000003733b333b0040e00003e0000b33e3b3553b3b4400000000000990a98005555500
00004444000dcc4444440000000000444400000000201000000000000b00000bb333330000bb3000b3ee00033ee533ee53333000000000000889880000440000
0004444400000ccc4444440000000044440000000012302000b0000b03b000b0330440000bb33000335e00e53eee3eeeee333ee0000000000000000000555000
00444444000000ccc444444400000044400000000000b210003000b003b003b000044000e3b3ee00555d005e5eee5eeeee535500000000000000000000000000
44444444000000000c44400000000004000000000000b00003b00b30003b033000dddd005333ee00d5d00005ee5555eee5555d00b00000000000000000000000
e00000000000e000000e00000000e0000000000000de000000dbbb0000db000000d00bbbd53eeee00d00000d5555d55e55ddd00e3b000000000a000040000000
0e0000000000ee00000e000000000e000000eee000de000000dbbbbb00dbb00000dbbbbbdd5eee500000000dd5dddd5550dd000e5330000080a900a044000000
0ee0eee00000e55000eee000eeeeeee0000e55e00d5ee0000d500bbb0d5bbbbb0d5bbb000d555e0000000000ddddddd5d00000e5535e00000a990a9044400000
0e5ee555ee00eeee000e5000e5555e5e00e00eee0d0ee0000d0000000d00bbb00d0000000dd555000000000000dd0ddd0000000dd5d000000998898044440000
0050e500e550e50e000e5e00e50e00500e0055e00d00e0000d0000000d0000000d00000000ddd00000000000000000d000000000d50000000089880044440000
00eee5e0e500050e00eeee500e0e5000eeeeeee0d500e000d5000000d5000000d500000000dd00000000000000000000000000000d0000000000000044444000
00055ee50e0000e0000e5e5000eeee0055555500d0000000d0000000d0000000d0000000000d0000000000000000000000000000000000000000000044444400
000000e50eeeeee5000e5050000e555000000000d0000000d0000000d0000000d000000000000000000000000000000000000000000000000000000044444444
525252624252525252525252620000e2e2e2525252232323334252e3525252522121214252525252622323e32323233342545252232333135252542323334252
52622121135252526213232323235252522323334252525252525223232352526242525252232323f32323334252525200000000000006f70000000000000000
525252624252525252545252d2000621211323e333b1b1b1b113d2e2c152525221cc21425254e3526221212131b0212113235262b1b1b0cc13f333cc31b34252
52622121211323233321212121cc13526221cc214252d2c15223332121211354621323e333b1b1b1b1b1b1b113e354520000000006cd213100000006f7000000
525252d2c1525223e323525233cd2131b0212121ce00000000cf1352525252523100cf4252d2e2c1d22121ce51062131b0cc136200003700b0e2ce0051b34252
2333212121212121cc2121213100b01333ce80b013e323233321212121310042332121cc3100000000000000b1b1425200000000cf213100000000cf21f70000
525252621323332121211333125532b200b0212121f700110621214252525252000012f4525252526221213167cf31000000b30300000006cde221f700111323
52f532212121213100b0cc21f7ec00b0cc310000e2e25262b2b0212102d0f073212131000011110000000000000613e3000006cd21ce0000000000b021ce0000
52525233b0cc212121212102135262b20011b0212121cde22121214252525252000042525252525262cc31125532d0e00000b303111100b021e221ceb3e2e2e2
5252f522222232d0000000b021dc005100000000b3425262b200cf123200062121ce0011114332f700000006cd21e2520000cf212131000000dd0000b021f700
525262000000b02121212121e21333b2b3e2b2cf212131e22121211352525452e0f0f2e2e2e32323338200425262b2000000b3e2e2e2b200cfe2213100b11113
52525252525262b200000000b0dc0000ececececec135262b200b04262cd21212131001263b173ce000000cf2131e252000621213100001255f222320221ce00
52526211110051b0cc212121e221ce0000b100b021ce00e2cf2131b142525252000013525252526221cdf7135262110000000000b372b20621e2ce000000e2e2
52525252525262110000000000dc0000dcdcdcdcdcb34233b2000042f5223221ce470073b100b1cff7000621ce00b34206123221f70000425252e333212121f7
5252522263b2000000b02121e221310000000000cf21cde2213100111323232306cd2142525252332121212142f532b200000000b373b2b0ccdc21f700004252
5252e3525252f5321100000000dc000000cf21cc31b303ce000000132352f5222222223200000621ce00b02121f7b34231133321310006132333212121212121
52e35262b20000111100cf212131000000000000b02131e221f7001255f452522121211323f33321212121cc132333b206cdf70000b1000000dc21ce00004252
52d2e2c1525252f532b20000510000ec0621310000b37321f700062121132323525452621100cf21310000cf2121cd42000221ce0000b031cf21212121212131
d2e2c162b200b3e2e200b021ce000082000000000621f700b021cd4252525252212121212121212121cc310042e2b200b0cc21cdf700000000dc2121f7111323
525252525252525262b20000000006dc21ce00000000cf2121cd21212121212113232323320621ce000000b02121214206212121f706f700b0212121212121f7
52525262b200b3e2e2ec00b03100000000000000cf21310067b0214252525252b0212121212121213100001142e2b2000081cf21310000000000b02121e2e2e2
525252525252525233b2000006cd21dccc3100000000b0212121cc2121212121e2b1b1b10321213100000000b0212113212112322121ce0000cf212121212121
23232333110000efdcdcee00ececec000000ec06213100f0122255f45254525200cf2121212121ce00000012f4e2b20006cd21ce00000000000000b0cc425452
5252525252525262b2000006212121dc00000000000000b0cc3100b02121cc21e2f7000073cc31000000820006213191223242622121310000b0cc2121212121
525252f232f7001111dceeefdcdcdc000011dc2131000000425252525252525200b0212131b0cc310000004252e2b200cf212121f71000000000000000425252
5252525452525262110000b021212131000000000000000000000000b03100b021ce00000000110000000000cf21f700526213330221f700000000b021212121
5252525262ccf7e2e2dcee1100dcdc0000e2fe310000001142525252525252520000cfce000000000000004252e2111112324363d0e000000000000000c1d2c1
52525252525252f532b20000cf21ce0000008100000067000000000000000000cf21cdf70011020000000000b021ce1152621222322121f700000000cf212121
525252f33311b0e2621111e20000fc1111e2fc00000000e2135252e3525252520000b031000000001111114254f5223242f53200000000001284321111425252
52525252d2c1525262110000b02121f700000000001222320000000006f70000b0cc21ce111232000011000051b0cc1252d2c152f5842232f7000010b0214353
525262e2f53211e2f52232e21111122222e232b2000000e2fd42d2e2c152525200000000000000b3125522f4525252624252620000000012f452621222f45252
5252525252525252f532000000b021ce0000000012f452f5552222226321cdf71100b02112f462b2b3e200000000114252624252525252621255222222222222
5252624252f522e2525262e22222f45252e2621100000000dc425252525252525252526242525252525223e33300004244444444ee0eee0e00000000ee0eee0e
52525252525252525262fcfcfcfc125532d0e0f04252d2c15252233321212121e2b200cf4252621111e20000000012f4444444440d55455e000000000d55455e
5252624252525223f32333425252525452525232ec0000ecdc13e3232323f3235252526213f352522333ce0000000042444444445d4dd54500000000554dd545
525252525252525252f522321222f45262b200001352525252330000b0cc2121e2b200b013e3332222e21111111113234444444405d54dd5004000400dd54dd5
52526242232333212131b0132323235252525262feececdcdcdcc1e2525252525252543321211333dc2121cdf700001344404444ed4d554500700470edadd5a5
525252525252e352525252624252d2c162b200062142525262b200000000b021e2b20000b3c1525452e212222222f2e244000044055d4dde04e000400d9d4d9e
52526273212121cc31000000b0212113f3525262fedcdcdcdcdc42525252525252526221212121dcdc212121e2f222f4400000045d4ddd4e074007e05a9dda9e
5252525252d2e2c1525252621323232362b200cf2113e32333b20000110000b0e2b20000b3425252233313525252525240000000055505554e554e5509880988
23e3332121cc31000000000000b0212121c15233fedc0000dcdc42e25252525223233321212121dcdc212121e2c15252000000040dd11000e544e544980e980e
23e3f3232323e2f32323e3332121212173b2062121425262b20000117200001172b20000b313f333b1b1b1135252525200000004dddddd107e547e54a985a98e
52622121310000000000000000062121211333ce00000000000613e252522323e2e22121212121dcdc212121e213545240000044d55d5d5d04500450598dd985
e25262e2e2e2e252e2e2212121cc212121cd212121425462b200b3e20311111262b2000000b1b1b10000062142525254440000444dd5dd5d0e000e4009d549d5
52622121f71100001106f71100b031b02121213100000006cd2121e22333310052d2212121cccc21dc212121e221135244404444044dddd407400700ea4d5a45
52526242525252525262cc21ce11b0212121212131135262b20000b31322225262b20000000000000006212113e3232344444444004d44400400040005dd4dde
52d2212121e20000e221cce200000000cf2121f7000082b0212121e23100000052622121ce51062121cc212131b0cc4244444444004d0000000000005d4ddd4e
5252624252525252523300b021e200cf212121ce00b1133311110000b3c1d2c1d2b20006f700000000cf21ceb1e2425244444444004d00000000000005550555
5233212121e21111e23100b100000000b021213100000000cf21cc31000000005262212121f7cf213100b021f7800613444444440000000044000000ee0eee0e
525262425252525262b10006ce8300b0212121310000b1e24363b200b3e2525262b200cf21cdf78300b02121cd42525244444440000000004e74000009a5455e
62b1b0cc31b14332310000000000000011cf3100000000062131000000000000523321212121cc21f70000cf21cd212144444000000000005e4e74008999a545
23233313e323e2526211062131000000b0ccce11000000e221f70000b3425252621111b0212121f70000cf21cc42525244440000000000005500000088d54dd5
33000000510011730000000000000006e2ce0000000000cf21f70010000000006221212121ce00b03100062121212121444400000000000044000000ed4d5545
525252525252e242523221ce000000000000b0f2000000e221ce0000b342525233553211cf2121ce0000b0311113232344400000000000004e74000009ad4dde
b10000000000e291000000110006cd21e231000000110621212143223200000033212121213100000000b0212131b02144444000000000005e4e74008999ad4e
52525252525252425262213100001100000011e200000091b021f70011c152d2e25252322121213100005100e2e2e2e244444440000000005500000088550555
06f700000000e200000000e2cd212121721100001172212121212142f5558422f5552232ce00000000000621ce1000b0444444440000000000000007ee0eee0a
525252525252e2425262310000007200000072b10000001100cf21cde2525262c15252622121ce000000000642525252044444440000000000047e450d55a999
21ce000000000000000006e2212121311332000012622121cc21211352d2c15252e352f5320000dd0006212112552222000444440000000000004055554dd588
5252e352525262425262111100000311000003005100007200b02121e2525262525252622131b0f700100621425252520000444400000000000000040dd54dd5
2121f70000001111000621e221213100b30311114262cc3100b0212142545252d2e2c152f584f2e2f255223242525252000004440000000000000007ed4d554a
52d2e2c152526242525222321111423211110300000000030000cf21f252526252545262ce0000f01255223242d2c152000444440000000000047e4505dda999
212121cdf7001232062121e221ce0000b3422232426200000000b021c1525252525252525252525452525262425452520044444400000000000004555d4ddd88
5252525252526242525252522232425222226200000000030000b021e25252625252526231000000425252624252525244444444000000000000000405550555
__label__
cccccccccccccccccccccccccccccccccccccc775500000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccccccccccccccccccccc776670000000000000000000000000070000000000000000000000000000000000000000000000000000000000
ccccccccccccccccccccccccccccccccc77ccc776777711111111111111110000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccccccccccccccccccccccc77ccc776661111111111111111110000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccccccccccccccccccccccccccc7775511111111111111111110000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccccccccccccccccccc77776671111111111111111110000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccc77cccccccccc777777776777711111111111111110000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccc77cccccccccc777777756661111111111111111110000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccccccccccccc77555555551111111111111111111110000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccccccccccccccccccc777555555500000000000000000000000000000000000000000000000000000000000000000000000000000007000000000
ccccccccccccccccccccccccccccc777555555000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccccccccccc7777555550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccccccccccc7777555500000000000000000000000000000000000000000000000000000000000600000000000000000000000000000000
ccccccccccccccccccccccccccccc777555000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccccccccccccccccccc777550000000300b0b000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccccccccc6cccccccccc7750000000003b330000000000000000000000000000000000000000000007000000000000000000000000000000000000
cccccccccccccccccccccccccccccc77000000000288882000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccccccccccccccccccc77000000700898888000000000000000000000000000000111111111111111111111111111111111111111111111110000
ccccccccccccccccccccccccc77ccc77000000000888898000000000000000000000000000000111111111111111111111111111111111111111111111110000
ccccccccccccccccccccccccc77ccc77070000000889888000000000000000000000000000000111111111111111111111111111111111111111111111110000
ccccccccccccccccccc77cccccccc777000000000288882000000000000000000000000000000111111111111111111111111111111111111111111111110000
ccccccccccccccccc777777ccccc7777000000000028820000000000000000000000000000000111111111111111111111111111117111111111111111110000
cccccccccccccccc7777777777777777000000000000000000000000000000000000000000000111111111111111111111111111111111111111111111110000
cccccccccccccccc7777777777777775000000000000000000000000000000000000000000000111111111111111111111111111111111111111111111110000
cccccccccccccc775777777566656665000006000000000000000000000000000000000000000111111111111111111111111111111111111111111111110000
ccccccc66cccc7777777777767656765000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccc66cccc777777c777767706770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccc777777cccc7707000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccc777777cccc7707000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccc777777cc77700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccc7777777777700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccc775777777500000000000000000000000000000000000000000000000000111111111111111111111111111111111111111111111111111111
cccccccccccccc776665666700000000000000000000000000000000000000000000000000111111111111111111111111111111111771111111111111111111
ccccccccccccc7776766676500000000000000000000000000000000000000000000000000111111111111111111111111111111111771111111111111111111
ccccccccccccc7776770677000000000000000000000000000000000000000000000000000111111111111111111111111111111111111111111111111111111
cccccccccccc77770700070000000000000000000000000000000000000000000000000000111111111111111111111111111111111111111111111111111111
cccccccccccc77770700070000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccc770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccccccccc770000000000000000000000000000000000000000001111111111111111111111111111111111110000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000000000000000001111111111111111111111111111111111110000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000000000000000001111111111111111111111111111111111110000000000000000000000000000000000
cccccccccccc77770000000000000000000000000000000000000000001111111111111111111111111111111111110000000000000000000000000000000000
cccccccccccc77770000000000000000000000000000000000000000001111111111111111111111111111111111110000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000000000000000001111111111111111111111111111111111110000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000111111111111111111111111111111111111111111111111110000000000000000000000000000000000
cccccccccccccc770000000000000000000000000000111111111111111111111111111111111111611111111111110000000000000000000000000000000000
cccccccccccccc770000000000000000000000000000111111111111111111111111111111111111111111111111110000000000000000000000000000000000
cccccccccccccc770000000000000000000000000000111111111111111111111111111111111111111111111111110000000000000000000000000000000000
ccccccccc77ccc770000000000000000000000000000111111111111111111111111111111111111111111111110000000000000000000000000000000000000
ccccccccc77ccc770000000000000000000000000000111111111111111111111111111111111111111111111110000000000000000000000000000000000000
ccccccccccccc7770000000000000000000000000000111111111111111111111111111111111111111111111110000000000000000000000000000000000000
cccccccccccc77770000000000000000000000000000111111111111111111111111111111111111111111111110000000000000000000000000000000000000
cccccccc777777770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccccc777777750000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
cccccc77551111111111111111111111111111111111111111111111111111111100000000000000000000000000000000000000000000000000000000000000
cccccc77667111111111111111111111111111111111111111111111111111111100000000000000000000000000000000000000000000000000000000000000
c77ccc77677771111111111111111111111111111111111111111111111111111100000000000000000000000000000000000000000000000600000000000000
c77ccc77666111111111111111111111111111111111111111111111111111111100000000000000000000000000000000000000000000000000000000000000
ccccc777551111111111111111111111111111111111111111111111111111111100000000000000000000000000000000000000000000000000000000000000
cccc7777667111111111111111111111111111111111111111111111111111111100000000000000000000000000000000000000000000000000000000000000
77777777677771000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
77777775666111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555511111111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
51555555551111111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55551155555111111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55551155555511111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555555551111000000000000000070000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55155555555555111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555555555500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555555555550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555500000000000000000000000000000000000000000000000000000000001111111111111111111114999999449999994499999941110000000000000
55555555550000000000000000000000000000000000000000000000000000000001111111111111111411119111111991111119911111191111100000000000
55555555555000000000000000000000000000006000000000000000000000000001111111111111111951519111111991111119911111191111100000000000
55555555555500000000000000000000000000000000000000000000000000000001111111111111111915159111111991111119911111191111100000000000
55555555555550000000000000000000000000000000000000000000000000000001111111111111111915159111111991111119911111191111100000000000
55555555555555000000000000000000000000000000000000000000000000000001111111111111111951519111111991111119911111191111100000000000
55555555555555500000000000000000000000000000000000000000000000000001111111111111111411119111111991111119911111191111100000000000
55555555555555550000000000000000000000000000000000000000000000000001111111111111111111114999999449999994499999941111100000000000
55555555555555555555555500000000077777700000000000000000000000000000000000000111111111111111111111111111111111111111100000000000
55555555555555555555555000000000777777770011111111111111111111111111111111111111111111111111111111111111111111111111100000000000
55555555555555555555550000000000777777770011111111111111111111111111111111111111111111111111111111000000000000000000000000000000
55555555555555555555500000000000777733770011111111111111111111111111111111111111111111111111111111000000000000000000000000000000
55555555555555555555000000000000777733770011111111111111111117711111111111111111111111111111111111000000000000000000000000000000
55555555555555555550000000000000737733370011111111111111111117711111111111111111111111111111111111000000000000000000000000000000
555555555555555555000000000000007333bb370011111111111111111111111111111111111111111111111111111111000000000000000000000000000000
555555555555555550000000000000000333bb300011111111111111111111111111111111111111111111111111111111000000000000000000000000000000
55555555555555555000000000060000033333300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
5555555555555555550000000000000003b33330000000008888888000ee0ee00000000000000000000000000000000000000000000000000000000000000000
5555555555555555555000000000003003333330000000088888888800eeeee00000000000000000000000000000000000000000000000000000000000000000
555555555555555555550000000000b00333b33000000008888ffff8000e8e000000000000000000000000000000000000000000000000000000000000000000
55555555555555555555500000000b30003333000000b00888f1ff1800eeeee00000000000000000000000000000000000000000000000000000000000000000
55555555555555555555550003000b0000044000000b000088fffff000ee3ee00000000000000000000000000000000000000000000000000000000000000000
55555555555555555555555000b0b30000044000030b0030083333000000b0000000000111111111111111111111111111888811111111110000000000000000
555555555555555555555555003033000099990003033030007007000000b0000000000111111111111111111111111118888881111111110000000000000000
55555555555555555555555557777777777777777777777557777777777777750000000111111111111111111111111118788881111111110000000000000005
55555551155555555555555577777777777777777777777777777777777777770000000111111111111111111111111118888881111111110000000000000055
5555550000555555550000557777ccccc777777ccccc77777777cccccccc77770000000111111111111111111111111118888881111111110000000000000555
555550000005555555000055777cccccccc77cccccccc777777cccccccccc7770000000111111111111111111111111118888881111111110000000000005555
55550000000055555500005577cccccccccccccccccccc7777cccccccccccc770000000111111111111111111111111111888811111111110000000000055555
55500000000005555500005577cc77ccccccccccccc7cc7777cc77ccccc7cc770000000111111111111111111111111111161111111111110000000000555555
55000000000000555555555577cc77cccccccccccccccc7777cc77cccccccc770000000111111111111111111111111111161111111111110000000005555555
50000000000000055555555577cccccccccccccccccccc7777cccccccccccc770000000111111111111111111111111111161111111111110000000055555555
00000000000000005555555577cccccccccccccccccccc7777cccccccccccc775000000000000005500000000000000000006000000000050000000055555555
000000000000000005555555777cccccccccccccccccc77777cccccccccccc775500000000000055550000000000000000006000000000550000000050555555
000000000000000000555555777cccccccccccccccccc77777cc7cccc77ccc775550000000000555555000000000000000006000000005550000000055550055
0000000000000000000555557777cccccccccccccccc777777ccccccc77ccc775555000000005555555500000000000000006000000055550600000055550055
0000000000000000000055557777cccccccccccccccc7777777cccccccccc7775555511111155555555555551111111100000000000555550000000055555555
000000000000000000000555777cccccccccccccccccc7777777cccccccc77775555551111555555555555551111111100000000005555550000000055055555
000000000000000000000055777cccccccccccccccccc77777777777777777775555555115555555555555551111111100000000055555550000000055555555
00000000000000006600000577cccccccccccccccccccc7757777777777777755555555555555555555555551111111100000000555555550000000055555555
00000000000000006600000077cccccccccccccccccccccc77777775555555555555555555555555111111111111111100000000555555555000000055555555
000000000000000000000000777ccccccccccccccccccccc77777777155555555555555555555551111111111111111100000000555555555500000055555555
000000000000000000000000777ccccccccccccccccccccccccc7777005555555555555555555511111111111111111111111111555555555551110055555555
0000000000000000007000707777ccccccccccccccccccccccccc777000555555555555555555111111111111111111111111111555555555555110055555555
0000000000000000007000707777cccccccccccccccccccccccccc77000155555555555555551111111111111111111111111111555555555555510055555555
000000000000000006770677777cccccccccccccccccccccccc7cc77000115555555555555511111111111111111111111111111555555555555550055555555
000000000000000056765676777ccccccccccccccccccccccccccc77000111555555555555111111111111111111111111111111555555555555555055555555
00000000000000005666566677cccccccccccccccccccccccccccc77000111155555555551111111111111111111111111111111555555555555555555555555
000000000000000557777777cccccccccccccccccccccccccccccc77000111155555555511111111111111111111111111111115555555555555555555555555
000000000000005577777777ccccccccccccccccccccccccccccc777000000555555555000000000000000001111111111111155555555551555555555555555
00000000000005557777ccccccccccccccccccccccccccccccccc777000005555555550000000000000000001111111111111555555555551155555555555555
0000000000005555777cccccccccccc6cccccccccccccccccccc7777000055555555500000000000000000001111111111115555555555551115555555555555
000000000005555577cccccccccccccccccccccccccccccccccc7777000555555555000000000000000000000000000000055555575555550000555555555555
000000000055555577cc77ccccccccccccccccccccccccccccccc677005555555550000000000000000000000000000000555555555555550000055555555555
000000000555555577cc77ccccccccccccccccccccccccccccccc777055555555500000000000000000000000000000005555555555555550000005555555555
000000005555555577cccccccccccccccccccccccccccccccccccc77555555555000000000000000000000000000000055555555555555550000000555555555

__gff__
0000000000000000000000040008080800020404000000000000000203000000030303030303030300000002020303030303030303030303000000020203030300000000000300000300000000000003000000000003000002000000000000030400000000020202020000000000000400000000000000000000000000000004
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000004301030000000000000000000000000040010300000000000000000000000000400103000000000000000000000000004001030
__map__
2525252525263132322525252612121212313232323233313225252525262425252525252525252525262425252525252525252526242525252525252525252525252526242d2e25252525252545252526000000000000000b12121212ec3b313232252525252525252525252525252525252525252624252d2e252525252525
25252525253312cc12312525261212cc13271212121212121231252525262425452525252525252525262425252525252d1c25252624252525252525323f32322525252624252e2525253f25252525253300000000000000601212121212dc12ec3b31323f3e2525252525253f2525253f3e252525262425252e252525252525
252545253312ec15fccc244526cc13000037121212cc121212122e25252d242525252525252d1c25253324252525252525252525261c25253e323233121212122545323324252e1c252d2e1c253f25331b000000000000000b1212121212121212dc7f3b2e2e25253e252e2e2e1c2d2e2e2e1c2525261c25252e1c2525252525
2525252612cc12dc1300242526000000000b121213000b1212122e253233242525252e3e3232323e332e25252525252525252525263132331212121212121212323312122425252525252525252e331b0000000000000000000b1212121212121212ec003b2425252e2525252624252525252525252d24252525252525252525
3232322613110b1300002425262b000000000b13001100fc12122e331b1b1c2525252e12130b2425252525252525252525253e323312121212121212121212130b1212cc31253e2525252525252e1b0000000000000000000060121212121212121213003b2425252e252525262425253232322525262425253e2525253e2525
252d2e3700271111111131323311000019000000002f2b0bcc13000000602432322526ec1560242525253e25252525252526121212121212121212121212ec00cefcec000b312e3f252525253e2e7f000000000000000000000b130b1212121212127f003b242525252525252631323312ec3b2432332e2e2e2e25252d2e1c25
2525452d0037270d0e0f2f255f232b0000000000002e2b00000000006012301b1b312613080b2425252d2e1c2525252525331212121212121212121212121300cd121300000b2e2e2e2e2e2e2e2e127f607f000000000000000000000b121212130b13003b312545252525323312121212133b37121231252525252525252525
25252526001b3700001124252526111111111111112e000000001100fc123700000b30000000312525252525252525252612121212121212121212130b130000cd1300380000fc121212130bcc12121212130000000000000000000000fc121300000000003b242525252612121212cc1300001b0b1212313225252525252525
252525261160127f00214f252526214822224822352e0000003b2f000bcc13001500371100003b2425252525252525252612cc1212cc121212cc127f00000000de0000ce00000b1212ec000011fc1212127f00000076000000000000000b1300ce110000003b31323232261212cc13000000000000fc121212313f2525452525
252532332e12cc131124253e25262425252525261b1b60dc7f3b2e1111000011000021232b003b242525252525252525261357fc13000bcc13000b1357000000dc7ffecdee0000fc12127f112e1212121212dc7f2155230d000000ce00000000ff271100003b2e2e1b1b37cc1300001919000000110bcc121212cc3125252525
25331b1b2e130000214f2d2e1c2d1c252545252600190b12ec0028002f00002e000024262b00603132323f323232323e2e2123ec57475700570057002e2f00001213fecdee00000b1212122e2ecc12121212cc12244533dc7f0000cdee000000ff24232b00003b3000001b0000001100000000112700000bccec003b2425253f
267f0000190000002425252525262425252525260011000b127f00002e00002e111131332b00fc1224252e25252525252e245f2222222222222222222f2d0000ec00fecf00150011fc12122e2b6012121213000b1c261212127f00cdee000000cf1c262b00003b3011000000003b2e2b0011002126000000000b7f3b2e2e2e2e
26ec00000000003b2425253232332425253e2526112f11000bcc2e2e2e11112f48222fee00000b122425252525252525262425252525252525252525253300001300fe2e0000fe2e12cc122e60cc1212ec00111124260b12121300000000003b2145332b00003b372f2b00607f3b2e2b3b2f11242611000000000bdc12242525
26127f000000003b24252600003b24252d2e1c5f2235360000003b242e2e2e2e3f3233ee0000000b3125252525452525262425252525252525252532330000000000112e0000fe2eec000b121311fc1212dc2e554f26110b130000000000001131332b000000003b2e2b00fcec112e11112e482426201100000000fc12242525
3312ec00111111112425262b5600242525252525337f000000003b2425252525262e2eee00000000fc2425252525252526242525252d1c2525252660130000001111212e1111112e1300000b7f2ecc130b122e25255f2311110000000000112e12ec00000000003b2e2b601212212e22222e2531332223cfcfcfcf0b12242525
121212dc272f2e2e2e25262b0000313e3232252612ec000076003b3132323232332b1b000011006012242525252525252631252525252525252533130000000022224f2e2222222f000000000b2e0000000b2e2525255f22231111111111202e1213000000607f3b2e2b0b1212242525252e2e2e2e25262e2e2e2eef0b242525
121212cc37cc13003b242d00003b242d2bfc242612127f652e2e2e2e2e2e2e2e2e2b607f002fdccc12313e2e2e2525252e2e2425252525252526ec00000000002525253e2525252e11111111112e111111112e25254525255f2222222222232e13000000000bec001b3800fc1231323225252525252533121212cc1300242525
12cc1300000000003b2e2d00003b24262bfc312e1212122e323e252525252525262b0b13112e13000b121224252525252526242525252545252d13000000200025252d2e2525255f48222255232e222222482f2525252525252525252525262e7f00110000000b7f11006012122e1b1b31252545252612121213000000244525
1300000076000000002e2e2b006024262b0b122e1212122e121224252d1c2525262b003b21231111000bcc242525252525263132252525252526dc7f602123002525252e1c25452525252525262425323e252e25252525253e2525252525332e12dc2e00000000fc2edc1212122e7f00fe24252525260bcc1300cfcfcf242525
0000001121232b00602e2e2b60122e2e2b00fc2e1212121212123125252525252d2b003b3d5f4823000000242532322e323312122425252525331212121c26002525253f252525323e2525323324261b1b312e1c2525252d2e1c25252533122e12cc2e000000000b2e12121212cc1300fe313e323f33110000ff2e2e2e2e2e2e
111111214f332b00fc1212dc12122e2e2b60122e121212121212cc313e252525262b003b2425252600003b243312122ecc12121231252525261212cc122433002e2e2e2e2e3e331b1b24332b00313300001b1b31252525252525253f2612121213002e00000000602e121212ec110000fe1c2525252e2f00000b121212122425
222223313313006012cc1212cc131b1b000bec1bfccc130bcc1300003b242532332b003b3125252d2b607f301212131b000b1212122e2532331213000b3713002525252525261b0000372b0000001b000000001b3132252525253312301212ec11000000000000fc12121212122edc7ffe2425252525260000000b1212123125
25255f36127f000b13000b1300000000000012dc13000000000000003b3133127f00006012242526dc121237121300000019fc12122e3312121300000000000025254525253300000000000011000000000000001b1b24252526130b371212122e2b0000000060121212cc12122e1213fe2425253e2526cfcfcf000b12121224
3232331212130000000000000000000000000b1300180000000000003b301212cc7f60121231323312121212ec00001160dc12cc132e1212127f00000000000032252525261b0070000000602e2b00ce000000000060243232332b000b1212122e2b000000000b121213000b122eec00fe31252d2e1c2e2e2e2eef00fc121224
cc121212ec00000000000000000028000000000000000000000000003b37121311fc12121319000b121212121300002e12121300001bfc121213000000000000123132252d000000000000fc2e2b3b2e00000000cefc371b1b1b0000000b12122e2b000000006012ec000000fc1213006012242525253300000000000b121224
000b121213000000000000001100000000000000000000000000000000fc127f27130b13000000000bcc12130000002ecc13000000601212ec00000000000000ec1b6031267f00000000601213003b2e7f00003b2eec00000000000000000b12ec0000001500fccc1300006012ec0000fc121c252526127f00000000000b1231
00000b13000000380000003b2f2b000000000021482223000076000060121212300000000000000000000b7f00722f2e00000000112123121300000000000000127ffc1237ec00000011fcec00003b2eec11003b2e127f0000ce0000000000fc127f00000060130000000f34353620000b122425322e12127f0000000000214f
00000000000000000000003b2e2b00000000112445252621482f2e2e130bcc123000000000190000007660122122232e11111111214f2612dc7f0000000000000b1212ec1bfc7f003b2e121300003b2e122e2b3b2e12ec003b2e7f000000212312127f0000fc7f00607f00fc2e21230d0e0f3133cdcd121212dc7f0000002425
00000000000000000000003b2e1111111111214f25252624254526111111000b37000000000000000f2122224f252621482222224f2526214822230000010000000b1212dc1213003b2eec0000003b2e1213003b2e1213113b2e127f0011242d1212cc21552312dc12ccdc122e24267f60dc1212cdcdcd121212127f21222545
1111000000000000001111112e21222248224f2525252d2425255f22482311112e00000000000060dc24452525253e24252525252525262425252f22222222480000fc121213000000fc127f00006012ec00ce6012ec3b2edc1212127f203133121311313e3312121301fc122e3133121212cc1212cdcd121221222324252525
2223111111111111112122482324252525252d1c25262e1c25252525255f22232e000011111160121224252525261c2525252d1c25252624252525252525252500000b12ec000000000b12127f000b12ec1120121213002e12cc121212212312ec00212223000b12212222554822222312ec710b2ecd2e2e5525452624252525
255f222222232148224f452526242525252525252526242525252525252525262e000021222312121224252525262425252525252525262425252525252525250000000b130000000000fc12ec00601212212312ec00002e13000b121224261213002425260000214f252525252525262155222248224f252525252624252525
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
011800100407300000356140000039615000000407304073000000000004073000003961500000056130000000000000000000000000000000000000000000000000000000000000000000000000000000000000
01180010040733f61504073000003f615000000407304073000000000004073000003f61500000040733f61500000000000000000000000000000000000000000000000000000000000000000000000000000000
981000200c6110c6110a61109621086210763107631096310a6210c6110d6110e6110f6110f6110e6110e6110d6110d6110b6110961107621056210363105631076310b6310e6210f6210e6110a6110661106611
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
00030000096450e655066550a6550d6550565511655076550c655046550965511645086350d615006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
1120000032555000003055500000000002b555000002d555285550000029555000002b55500000265550000032555000003055500000000002b555000002d5552f555000002d555000002f5552d5552b55500000
01100020050400504005040050400707300000000000e04009042090420e0420e0420504005040070730e0400504005040000000e040150421504215022150120504205042020400204009043000000000000000
112000001d5551d5551d5551d5553255532555325552d555265550000029050290552b0502b05500000000002905029055260502605500000000002d0502d0552605026055280502805500000000002605026055
01100020050400504005040050400707300000000000e040050400504005040050400707300000000000e0400504005040050400e04009140091400914009140100401004010040100400e0400e0400c0400e040
01180020050400504005040050400707300000000000000009040090400904009040070400704007040020400504005040050400504007073000000000000000090400904009040090400c0400c0400c0400e040
0118002021135261352613526135261250000000000000001d135241352413524055240450000021055000001f1352114528035260551f0450000000000000001f0352103526135240351d135000000000000000
0118002000000000000000000000000000000000000000001d0301d030000000000024030240300000000000210302103021032210322102121015000000000028030280300000000000260301d0302103021030
01180020050400504004030000001003010030110301103010030100321003210032150301503004030000000c0300c0300b030000000e0300e0300c030000000e0300e030100301003015030150301303013030
011800202d1350000026130261252b13529135281352913500000000002413529135281351f13521135000001c0301c03000000000001f0301f03000000000001c0301c030000001f03023030230302103221025
0018002021135261352613528135261250000000000000001d135241352613524125241150000021055000001f1352914528135260551f0450000000000000001f03521035261352413529135000000000000000
011800202103221032210222101500000000000000000000290302903000000000001f0301f03000000000002403024030240322403224021240150000000000280302803000000000001f0301d0302903029030
011800202903229032290222901500000000000000000000290302903000000000001f0301f03000000000002403024030240322403224021240150000000000280302803000000000001f0301d0302903029030
0140002015032150321502215015000000000000000000001d0321d03500000000001303213035000000000018030180301803218032180211801500000000001c0301c030000000000013030110301503015030
01300020151351a1351a1351a1351a125000000000000000111351813518135180551804500000150550000013135151451c0351a0551304500000000000000013035150351a1351803511135000000000000000
01300020151351a1351a1351c1351a12500000000000000011135181351a1351812518115000001505500000131351d1451c1351a0551304500000000000000013035150351a135181351d135000000000000000
01300020110321103500000000001803218035000000000015030150301503215032150211501500000000001c0301c03500000000001a0301103015030150301503215032150221502215012150150000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
010c0000241752b17530275241652b16530265241552b15530255241452b14530245241352b13530235241252b12530225241152b11530215242052b20530205242052b205302053a2052e205002050020500205
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300001f3302b33022530295301f3202b32022520295201f3102b31022510295101f3002b300225002950000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b00002935500300293453037030360303551330524300243050030013305243002430500300003002430024305003000030000300003000030000300003000030000300003000030000300003000030000300
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__music__
00 150a1744
01 150a1644
00 180a1644
00 180b1944
00 180b1a44
00 0a151744
00 0c181b44
00 0c151c44
00 180a1944
02 180b1644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
03 0c1d5644
01 554a5644
01 0c0a5644
00 0c0a1544
00 0c0a1544
00 0c0a1844
00 0c0b1844
00 1e0b1544
00 1f0b1844
02 200c1844
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
01 554a5644
00 41424344
00 41424344
00 41424344
00 41424344
01 0c111244
02 0c131444
01 554a5644
01 554a5644
01 554a5644

