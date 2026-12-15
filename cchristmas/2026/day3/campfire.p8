pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--campfire
--sparky9d

-- [initialization]
-- evercore v2.3.1


poke(0x5f2e,1)


function vector(x,y)
	return {x=x,y=y}
end

function rectangle(x,y,w,h)
	return {x=x,y=y,w=w,h=h}
end

-- global tables
objects,collected,particles={},{},{}
-- global timers
freeze,delay_restart,sfx_timer,music_timer,ui_timer=0,0,0,0,-99
-- global camera values
draw_x,draw_y,cam_x,cam_y,cam_spdx,cam_spdy,cam_gain=0,0,0,0,0,0,0.25
snowblocks={}

-- [entry point]

function _init()
	frames,start_game_flash=0,0
	begin_game()
end

function begin_game()
	max_djump=0
	deaths,frames,seconds_f,minutes,music_timer,time_ticking,fruit_count,bg_col,cloud_col=0,0,0,0,0,true,0,0,2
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
		spd=0.25+rnd"0.75",
	w=32+rnd"32"})
end

p2={}
for i=0,64 do
	add(p2,{
		x=rnd"128",
		y=rnd"128",
		s=flr(rnd"2"),
		spd=0.25+rnd"0.75",
		off=rnd(),
		c=6+rnd"2",
	})
end

drifts={}
for i=0,24 do
	add(drifts,{
		x=i*(128/24)-8+rnd"8",
		y=80+rnd"32", --or --64+rnd"32"),
		s=24+rnd"40"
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
	return mget(max(lvl_x,lvl_x+x),max(lvl_y,lvl_y+y))
end

function spikes_at(x1,y1,x2,y2,xspd,yspd)
	for i=max(0,x1\8),min(lvl_w-1,x2/8) do
		for j=max(0,y1\8),min(lvl_h-1,y2/8) do
			if({[17]=y2%8>=6 and yspd>=0,
			[27]=y1%8<=2 and yspd<=0,
			[43]=x1%8<=2 and xspd<=0,
			[59]=x2%8>=5 and xspd>=0})[tile_at(i,j)] then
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
		if not obj.after then
			obj.move(obj.spd.x,obj.spd.y,0);
		end
		(obj.type.update or stat)(obj)
		if obj.after then
			obj.move(obj.spd.x,obj.spd.y,0);
		end
	end)

	foreach(particles, function(pc)
		(pc.type.update or stat)(pc)
		pc.move(pc.spd.x,pc.spd.y,0)
	end)

	-- move camera to player
	foreach(objects,function(obj)
		if obj.type==player or obj.type==player_spawn then
			move_camera(obj)
		end
	end)

end
-->8
-- [draw loop]

function _draw()
	if freeze>0 then
		return
	end

	-- draw bg color
	cls(flash_bg and frames/5 or bg_col)

	-- bg clouds effect
	foreach(clouds,function(c)
		c.x+=c.spd-cam_spdx
		rectfill(c.x,c.y-c.w*0.15,c.x+c.w,c.y+c.w*0.15,cloud_col)
		circfill(c.x,c.y,c.w*0.15,cloud_col)
		circfill(c.x+c.w,c.y,c.w*0.15,cloud_col)
		if c.x>140 then
			c.x=-c.w-20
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
	local pre_draw,post_draw,top_draw={},{},{}
	foreach(objects,function(obj)
		local draw_grp=obj.layer<0 and pre_draw or obj.layer>2 and top_draw or post_draw
		for k,v in ipairs(draw_grp) do
			if obj.layer<=v.layer then
				add(draw_grp,obj,k)
				return
			end
		end
		add(draw_grp,obj)
	end)
	
	foreach(particles, draw_object)

	-- draw bg objects
	foreach(pre_draw,draw_object)
	
	-- draw fg objects
	foreach(post_draw,draw_object)

	-- draw terrain
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,2)

	foreach(top_draw,draw_object)

	-- draw jumpthroughs
	map(lvl_x,lvl_y,0,0,lvl_w,lvl_h,8)

	-- particles
	foreach(p2,draw_particle)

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

	colors()
end

function colors()
	pal(14,4,1)
	pal(4,140,1)
	pal(2,1,1)
	pal(1,130,1)
	pal(11,133,1)
	pal(12,132,1)
end

function draw_particle(p)
	p.y+=p.spd-cam_spdy
	p.x+=sin(p.off)-cam_spdx
	p.off+=min(0.01,p.spd/64)
	circfill(p.x+draw_x,p.y%128+draw_y,p.s,p.c)
	if p.y>132 then
		p.y=-4
		p.x=rnd"128"
	elseif p.y<-4 then
		p.y=128
		p.x=rnd"128"
	end
	if p.x>132 then
		p.x=-4
	elseif p.x<-4 then
		p.x=128
	end
end

function draw_time(x,y)
	rectfill(x,y,x+44,y+6,0)
	?two_digit_str(minutes\60)..":"..two_digit_str(minutes%60)..":"..two_digit_str(seconds_f\30).."."..two_digit_str(round(seconds_f%30*100/30)),x+1,y+1,7
end

function draw_ui()
	if lvl_title then
		rectfill(24,58,104,70,0)
		rect(24,58,104,70,7)
		?lvl_title,64-#lvl_title*2,62,7
	end
	draw_time(4,4)
end
-->8
-- [player class]

player={
	init=function(this)
		this.grace,this.jbuffer=0,0
		this.djump=max_djump
		--this.dash_time,this.dash_effect_time=0,0
		--this.dash_target_x,this.dash_target_y=0,0
		--this.dash_accel_x,this.dash_accel_y=0,0
		this.hitbox=rectangle(1,3,6,5)
		this.spr_off=0
		this.collides=true
		create_hair(this)
		
		this.layer=2
		this.sleeping=-1
	end,
	update=function(this)
		if pause_player then
			return
		end

		-- horizontal input
		local h_input=btn(➡️) and 1 or btn(⬅️) and -1 or 0

		-- spike collision / bottom death
		if spikes_at(this.left(),this.top(),this.right(),this.bottom(),this.spd.x,this.spd.y) or (lvl_exit!= 3 and this.y>lvl_ph) then
			kill_player(this)
		end

		-- on ground checks
		local on_ground=(this.is_solid(0, 1) and this.spd.y >= 0)

		if on_ground and abs(this.spd.x)>0 and frames%2==0 then
			local newpc=init_object(snow,this.x+(this.flip.x and 7 or 1),this.y+8,0,true)
			newpc.spd.x=this.spd.x*-1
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
		elseif this.grace>0 then
			this.grace-=1
		end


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
			--[[if h_input~=0 and this.is_solid(h_input,0) then
				maxfall=0.4
				-- wall slide smoke
				if rnd"10"<2 then
					this.init_smoke(h_input*6)
				end
			end]]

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
				end
			end
			
			if dash then
				foreach(objects, function(o)
					if this.objcollide(o,0,0) then
						--(o.type.on_interact or stat)(o,this)
						if o.type.on_interact and not o.held then
							o.type.on_interact(o,this)
							dash=false
						end
					end
				end)
			end

			if this.carrying then
				local pickup=this.carrying
				
				pickup.move(this.x+(this.flip.x and -6 or 6)-pickup.x, this.y-1-pickup.y,1)
				
				if dash then
					
					if pickup.spr==58 then
						local stars=max(1,3-abs(pickup.cooked-18)/9)
						destroy_object(pickup)
						this.carrying = nil
						for i=1,12 do
							init_object(crumbs,this.x+4,this.y+5,0,true)
						end
						for i=1,stars do
							local newpc=init_object(textp,this.x-7+i*7,this.y-3,0,true)
							newpc.text="★"
							newpc.c=10
							newpc.timer=stars*8+rnd(4)
							newpc.spd.x=(i-2)/8
						end
					else
						pickup.held=false
						pickup.collides = true
						this.carrying = nil
						
						-- don't drop in ceiling
						while pickup.is_solid(0, 0) do
							pickup.y += 1
						end
						
						pickup.spd.x = this.spd.x+(btn(⬅️) and -2 or btn(➡️) and 2 or (btn(⬆️) or btn(⬇️)) and 0 or this.flip.x and -2 or 2)
						pickup.spd.y = this.spd.y+(btn(⬇️) and 0 or btn(⬆️) and -2 or -1)
					end
						  
					dash = false
				end
			end

			

			

		--snowdrifts
		--[[if this.dash_effect_time>0 then
			for i=1,4 do
				local snow_at=this.is_flag(sign(this.spd.x),sign(this.spd.y),7)
				if snow_at then
					local replacement={
						[40]=58,
						[41]=42,
						[56]=57
					}
					mset(snow_at.x+lvl_x,snow_at.y+lvl_y,replacement[snow_at.id] or 0)
					del(snowblocks,snow_at.x..","..snow_at.y)
					this.init_smoke()
				end
			end
		end]]

		-- animation
		this.spr_off+=0.25
		this.spr = not on_ground and 3 or	-- wall slide or mid air
		btn(⬇️) and 6 or -- crouch
		btn(⬆️) and 7 or -- look up
		this.spd.x~=0 and h_input~=0 and 1+this.spr_off%4 or 1 -- walk or stand

		if this.sleeping>-1 and this.sleeping<300 then
			this.sleeping+=1
			this.spr=16
		end
		if this.sleeping>=300 then
			this.spr=17
			if frames%15==0 then
				local newpc=init_object(textp,this.x+2,this.y-4,0,true)
				newpc.timer=20+rnd(10)
			end
		end
		if this.sleeping>-1 then
				this.spd.x=0
				this.spd.y=0
		end
		-- exit level
		if (lvl_exit==2 and this.y<-4) or 
		(lvl_exit==1 and this.x<-3) or
		(lvl_exit==0 and this.x>lvl_pw-5) or
		(lvl_exit==3 and this.y>lvl_ph-5) then
			next_level()
		end

		-- was on the ground
		this.was_on_ground=on_ground
	end,

	draw=function(this)
		-- clamp in screen
		local clamped=mid(this.x,(lvl_exit==1 and -5 or -1),lvl_pw-(lvl_exit==0 and 3 or 7))
		if this.x~=clamped then
			this.x=clamped
			this.spd.x=0
		end
		--
		if this.sleeping==-1 then
			for o in all(objects) do
				if o.type.on_interact and this.objcollide(o,0,0) then
					?"❎",this.x+1,this.y-5,6
				end
			end
		end
		-- draw player hair and sprite
		draw_hair(this)
		draw_obj_sprite(this)
	end
}

function create_hair(obj)
	obj.hair={}
	for i=1,5 do
		add(obj.hair,vector(obj.x,obj.y))
	end
end

function draw_hair(obj)
	local last=vector(obj.x+(obj.flip.x and 6 or 2),obj.y+(btn(⬇️) and 4 or 3))
	for i,h in ipairs(obj.hair) do
		h.x+=(last.x-h.x)/1.5
		h.y+=(last.y+0.5-h.y)/1.5
		circfill(h.x,h.y,mid(4-i,1,2),12)
		last=h
	end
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
				local p=init_object(player,this.x,this.y)
			end
		end
	end,
	draw= player.draw
}
-->8
-- [objects]

cook_colors={[14]=12,[12]=11}
item={
	init=function(this)
		this.layer=2
		this.hitbox=rectangle(2,2,4,4)
		this.cooked=0
		this.spots={}
		for i=1,6 do
			for j=4,6 do
				if not (j==4 and i==2) and not (j==6 and i==2) and not (j==4 and i==6) and not (j==6 and i==6) then
					add(this.spots,{i,j,0})
				end
			end
		end
		this.temp_cook=0
	end,
	update=function(this)
		local roasting=false
		local spit=this.check(campfire,0,0)
		if this.spr==58 then
			if not this.held and this.roasting and spit then
				roasting=true
				this.x=spit.x+3
				this.y=spit.y-5
				this.cooked+=spit.heat*0.02
				this.temp_cook+=spit.heat*0.02
				if this.temp_cook>1 then
					this.temp_cook-=1
					local spot2=this.spots[ceil(rnd(#this.spots))]
					if spot2[3]!=11 then
						spot2[3]=(spot2[3]==0 and 14 or cook_colors[spot2[3]])
					end
				end
			end
		end
		if not this.held and not roasting then

			local on_ground=this.is_solid(0,1)
	
			if not on_ground then
				this.spd.y = appr(this.spd.y, 2, abs(this.spd.y) > 0.124 and 0.25 or 0.1)
			else
				local hit=this.check(player,0,-1)
				if hit and not this.objcollide(hit,0,0) and hit.spd.y>=0 then
					this.spd.x-=max(-0.1,min((hit.x-this.x-1)*0.1,0.1))
					hit.spd.x+=max(-0.5,min((hit.x-this.x-1)*0.1,0.5))
				end
			end
			this.spd.x*=on_ground and 0.875 or 0.95
	
		end
	
		local clamped=mid(this.x,-7,lvl_pw-1)
		if this.x~=clamped then
			this.x=clamped
			this.spd.x=0
		end
	
	end,
	draw=function(this)
		draw_obj_sprite(this)
		for s in all(this.spots) do
			if s[3]!=0 then
				pset(this.x+s[1],this.y+s[2],s[3])
			end
		end
	end,
	on_interact=function(this,p)
		if not this.held then
			p.carrying=this
			p.carrying.held = true
			p.carrying.collides = false
						
						
			-- boost
			if not p.is_solid(0, 1) then
				p.spd.y*=0.4
							
				if not this.objcollide(p.carrying, 0, -3) then
					p.grace = 6
				end
			end
						
			p.carrying.x = p.x+(p.flip.x and -8 or 8)
			p.carrying.y = p.y+1
		end
	end,

	["log"]=56,
	["snowball"]=57,
	["fish"]=58,
}

speaker={
	init=function(this)
		this.track=0
		this.hitbox.w=16
		this.hitbox.h=16
	end,
	on_interact=function(this)
		this.track=(this.track+1)%3
		music(({[0]=-1,0,16})[this.track],1000,7)
	end,
	draw=function(this)
		spr(this.spr,this.x,this.y,2,2)
	end
}

campfire={
	init=function(this)
		this.heat=2
		this.fire=0
		this.hitbox.w=16
	end,
	update=function(this)
		if this.heat>0 then
			this.heat-=0.002
		end
		this.fire+=this.heat
		for i=0,flr(this.fire) do
			this.fire-=1
			local newpc=init_object(fire,this.x+8+cos(frames/10)*2,this.y+4,0,true)
			newpc.timer=this.heat*3*rnd(2.5)
			newpc.size=rnd(this.heat*1.5)
			if rnd()<0.25 then
				init_object(smoke2,this.x+5+rnd(6),this.y+2,0,true).timer=12+rnd(this.heat*8)
			end
		end
	end,
	draw=function(this)
		spr(max(min(this.spr+ceil(this.heat)*2,138),134),this.x,this.y,2,1)
	end,
	on_interact=function(this,p)
		if p.carrying then
			if p.carrying.spr==56 and this.heat<4 then
				this.heat+=1
				destroy_object(p.carrying)
				p.carrying=nil
				for i=1,12 do
					local newpc=init_object(smoke2,this.x+5+rnd(6),this.y+7,0,true)
					newpc.size=4+rnd(1.25)
					newpc.timer=8+rnd(6)
				end
				return
			end
			if p.carrying.spr==57 and this.heat>0 then
				this.heat-=1
				destroy_object(p.carrying)
				p.carrying=nil
				for i=1,12 do
					local newpc=init_object(snow,this.x+5+rnd(6),this.y+7,0,true)
					newpc.r=1+rnd(1.25)
					newpc.timer=8+rnd(6)
				end
				return
			end
			if p.carrying.spr==58 then
				this.inventory=p.carrying
				p.carrying.roasting=true
				p.carrying.held=false
				p.carrying=nil
				return
			end
		else
			if this.inventory then
				p.carrying=this.inventory
				p.carrying.held = true
				p.carrying.collides = false
							
				p.carrying.x = p.x+(p.flip.x and -8 or 8)
				p.carrying.y = p.y+1

				this.inventory=nil
			end
		end
	end
}

firewood={
	init=function(this)
		this.layer=1
		this.inventory={"log"}
		this.hitbox.w=16
	end,
	draw=function(this)
		spr(this.spr,this.x,this.y,2,1)
	end,
	on_interact=function(this,p)
		if not p.carrying then
			local newitem=init_object(item,p.x,p.y,item[this.inventory[1]])
			p.carrying=newitem
		end
	end
}

snowfort={
	init=function(this)
		this.layer=1
		this.inventory={"snowball"}
		this.hitbox.w=16
		this.hitbox.h=16
	end,
	draw=function(this)
		spr(this.spr,this.x,this.y,2,2)
	end,
	on_interact=function(this,p)
		if not p.carrying then
			local newitem=init_object(item,p.x,p.y,item[this.inventory[1]])
			p.carrying=newitem
		end
	end
}

cooler={
	init=function(this)
		this.layer=1
		this.inventory={"fish"}
		this.hitbox.w=16
		this.hitbox.h=16
	end,
	draw=function(this)
		spr(this.spr,this.x,this.y,2,2)
	end,
	on_interact=function(this,p)
		if not p.carrying then
			local newitem=init_object(item,p.x,p.y,item[this.inventory[1]])
			p.carrying=newitem
		end
	end
}

chair1={
	init=function(this)
		this.layer=1
	end,
	draw=function(this)
		spr(this.spr,this.x,this.y,1,2)
	end
}

chair2={
	init=function(this)
		this.y-=8
		this.hitbox.h=16
		this.layer=-1
	end,
	draw=function(this)
		spr(this.spr-16,this.x,this.y,1,2)
	end,
	on_interact=function(this,p)
		if p.sleeping==-1 then
			p.spd.x=0
			p.spd.y=0
			p.x=this.x+2
			p.y=this.y+4
			p.flip.x=false
			p.sleeping=0
			p.layer=0
		else
			p.sleeping=-1
			p.layer=2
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

--particles

fire={
	init=function(this)
		this.spd=vector(-0.15+rnd"0.3",-0.2-rnd"0.3")
		this.x+=-1+rnd"2"
		this.y+=-1+rnd"2"
		this.weight=rnd(0.01)
		--this.size=rnd(2)
	end,
	update=function(this)
		this.timer-=1
		if this.timer<=0 then
			destroy_particle(this)
		end
		this.size-=0.1
	end,
	draw=function(this)
		for i=ceil(this.size),0,-1 do
			ovalfill(this.x-i,this.y+this.size,this.x+i,this.y+this.size-i,(10-this.size)+i)
		end
	end
}

smoke2={
	init=function(this)
		this.spd=vector(-0.2+rnd"0.4",-0.6-rnd"0.4")
		this.x+=-1+rnd"2"
		this.y+=-1+rnd"2"
		this.weight=rnd(0.01)
		this.size=rnd(3)
		this.timer=10+rnd(10)
	end,
	update=function(this)
		this.timer-=1
		if this.timer<=0 then
			destroy_particle(this)
		end
		this.size-=0.05
	end,
	draw=function(this)
		fillp(0b0101101001011010.1)
		circfill(this.x,this.y,this.size,5)
		fillp()
	end
}

snow={
	init=function(this)
		this.spd=vector(-0.5+rnd"1",-0.5-rnd"0.3")
		this.x+=-1+rnd"2"
		this.y+=-1+rnd"2"
		this.weight=rnd(0.05)
		this.timer=5+rnd(5)
		this.r=rnd(1.25)
	end,
	update=function(this)
		this.timer-=1
		if this.timer<=0 then
			destroy_particle(this)
		end
		this.spd.y+=this.weight
	end,
	draw=function(this)
		circfill(this.x,this.y,this.r,7)
	end
}

crumbs={
	init=function(this)
		this.spd=vector(-0.2+rnd"0.4",-0.2+rnd"0.4")
		this.x+=-1+rnd"2"
		this.y+=-1+rnd"2"
		this.weight=rnd(0.05)
		this.timer=5+rnd(5)
	end,
	update=function(this)
		this.timer-=1
		if this.timer<=0 then
			destroy_particle(this)
		end
		this.spd.y+=this.weight
	end,
	draw=function(this)
		circfill(this.x,this.y,0.75,14)
	end
}

textp={
	init=function(this)
		this.spd=vector(-0.2+rnd"0.4",-0.2-rnd"0.4")
		this.x+=-1+rnd"2"
		this.y+=-1+rnd"2"
		this.c=7
		this.timer=5+rnd(5)
		this.text="Z"
	end,
	update=function(this)
		this.timer-=1
		if this.timer<3 then
			this.c=5
		end
		if this.timer<=0 then
			destroy_particle(this)
		end
	end,
	draw=function(this)
		?this.text,this.x,this.y,this.c
	end
}

-- [object class]

function init_object(type,x,y,tile,pc)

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

	function obj.is_flag(ox,oy,flag)
		--printh(max(lvl_x,lvl_x+max(0,(obj.left()+ox)\8))..","..max(lvl_y,lvl_y+max(0,(obj.top()+oy)\8)))
		for i=max(0,(obj.left()+ox)\8),min(lvl_w-1,(obj.right()+ox)/8) do
			for j=max(0,(obj.top()+oy)\8),min(lvl_h-1,(obj.bottom()+oy)/8) do
				if fget(tile_at(i,j),flag) then
					--printh(fget(tile_at(i,j)))
					return {x=i,y=j,id=tile_at(i,j)}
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

	if pc then
		add(particles,obj)
	else
		add(objects,obj)
	end

	(obj.type.init or stat)(obj)

	return obj
end

function destroy_object(obj)
	del(objects,obj)
end
function destroy_particle(pc)
	del(particles,pc)
end

function spr_r(n,x,y,a)
	local sx,sy,ca,sa=n%16*8,n\16*8,cos(a),sin(a)
	local dx,dy,x0,y0=ca,sa,4+3.5*(sa-ca),4-3.5*(sa+ca)
	for _x=0,7 do
	  local srcx,srcy=x0,y0
	  for _y=0,7 do
		if (srcx|srcy)&-8==0 then
		  local c=sget(sx+srcx,sy+srcy)
		  if c~=0 then pset(x+_x,y+_y,c) end
		end
		srcx,srcy=srcx-dy,srcy+dx
	  end
	  x0,y0=x0+dx,y0+dy
	end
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

function load_level(id)
	reload()
	
	has_dashed,has_key= false

	-- remove existing objects
	foreach(objects, destroy_object)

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
	lvl_exit=tbl[5]
	lvl_title=tbl[6]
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
-- "x,y,w,h,dir,title"
-- 0,1,2,3 r,l,u,d
levels={		
	"0,0,2,1"
}

-- mapdata string table
-- assigned levels will load from here instead of the map
mapdata={

}

-- list of music switch triggers
-- assigned levels will start the tracks set here
music_switches={
	
}

--@end

-- tiles stack
-- assigned objects will spawn from tiles set here
tiles={}
foreach(split([[
1,player_spawn
8,chair1
25,chair2
26,firewood
43,snowfort
45,cooler
128,speaker
134,campfire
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
0000000000000000000000000cccccc0000000000000000000000000000000000000000000000000000000000000000077777777777777777777777777777777
000000000cccccc00cccccc0cccccccc0cccccc00ccccc00000000000cccccc000000000000000000000000000000000b777777cb777777cbcbcbcbc7777bcbc
00000000cccccccccccccccccdcffcccccccccccccccccc00cccccc0ccf1ff1c00000000000000000000000000000000007777000007770000000000077b7770
00000000cdcffccccdcffccccdf1ff15cdcffccccccffcd0cccccccccdfffff500000000000000000000000000000000077b700000000000000000000000b770
00000000cdf1ff15cdf1ff150ccffff0cdf1ff1551ff1fd0cdcfcccccdcfff6c0000000000000000000000000000000077b00000000000000000000000000b77
000000000ccffff00ccffff000d6dd000ccffff00ffffcc0cdffffcc0cc6ddc0bb0000000000000000000000000000007b0000000000000000000000000000b7
0000000000d6dd0000d6dd000700007007d6dd0000dd6d700cc1ff1500dd6d00b0000000011000000000000000000000b000000000000000000000000000000b
0000000000700700007000700000000000000700000070000776dd7000700700b000000001100000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000222222220000000000000000b00000000110000000000cccb000000000000000000000000000000070000000
0cccccc00cccccc00000000000000000000000004444442200000000000000000bbb0000000011100000bbbbb110000000000000007700000770070007000007
cccccccccccccccc0000000000000000000000004777774200000000000000000b00bbb000110000000c11111100000000000000007770700777000000000000
cdcffccccdcffccc0000000000000000000000004777777400000000000000000b000b000011101100cbbbbbbb11000000000000077777700770000000000000
cdf1ff15cdfffff50000000000000000000000004477777400000000000000000bbbbbb000000001000111111110000000000000077777700000700000000000
0ccffff00ccffff0000000000000000000000000247777440000000000000000050000500010000100cccccccbbb000000000000077777700000077000000000
00d7dd7000d7dd7000000000000000000000000024477442000000000000000005000050001000010cbbbbbbbb11110000000000070777000007077007000070
0000000000000000000000000000000000000000224444220000000000000000050000500010000100b111111111100000000000000000007000000000000000
b777777bb7777777777777777777777b777422222222222222224477b777777b556665b5776665b5556667770000000000000000000000000000000000000000
7777777777777777777777777777777777774222222222222224477777777777bb5555bb777555bbbb5557770000000000000000000000000000000000000000
7777777777777777777777777777777777774422222222222244777777777777bbbbbbbb7774bbbbbbbb77770000000000000000000000000000000000000000
7777747777777744477777744777777777777422222222222244777777777777bbbb566574445665b44477440000000000000000000000000000000000000000
77744477777444444477744244777777777774222222222224477777777744774444b55b4444445b444444440000000000000000000007700000000000000000
7744227777747742244444222477747777774422222222222447777777744277224444bb22444444422444420000000000000000000077777700000000000000
77722777774474222244442244444477777442222222222244477777774472772222244422224424224442220000077007700000007777777777700000000000
b777777b774422222222244244244477774422222222222222444777774242772222222222222222222222220000776077770000077667766667700000000000
77742277774422242222222222224477b7777777777777777777777b7774477700000000000000000000000000075657676600000766ddddddd2670000000000
77774477777742744422222222744477777777777777777777777777777447770000000000077000000000000077757776670000064464444444260000000000
77774777777774442444222227744777777777777777777774777777777477770000000000777700000000000077676755776000066666666666662000000000
7777477777777444244444424744777777777444777777444447777777447777000000000777777000000000007656667776700006dd6ddd626dd62000000000
777447777777744222477744444477777744444477774442444474777744477700eeee00077777600f0fff000777775777777700064464444644462000000000
77747777777777422447777444447777777442224444477422444477774224770eeeccc0007766000f7ff2f00777677777767770064464444444462000000000
774477777777777444777777447777777777422722277777722227777772277700cccc00000660000e0eef007767776777677760064464444444462000000000
77442277b7777777777777777777777bb7777777777777777777777bb777777b0000000000000000000000000655665566656650062262222222252000000000
0000000000000000bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb00000000777777777774422222247777000000000000000000000777777700000000000000000000
0000000000000000bbbbbbbbbbbbbbb00bbbbbbbbbbb0bbb00000007777777777777422222447777000000000000777000077777777777000000000000000000
0000000000000000bbbbbbbbbbbbb00000bbbbbbbb0000bb00000077777777777777442224477777000000077777777777777777777777000000000000000000
0000000000000000bbbbbbbbbbbb00000000bbbbbb0000bb00000077777777777777442224477777000077777777777777777777777777700000000000000000
0000000000077770bbbbbbbbbbb00000000000bbb0000bbb00000777447777447777442224477777007777777777777777777711117777770000000000000000
0000000007777777bbbbbbbbbbb00000000000bbb0000bbb000007774444444277744422244477770077777711117777777711888811b2770000000000000000
0000000077777777bbbbbbbbbb000000000000bbbb0bbbbb000000072444422277744222224477770007771188881777771bbbbbbbb88b277000000000000000
0000000077777777bbbbbbbbb00000000000000bbbbbbbbb00000000222222227774222222244777000111888888811771b22222222b88b27700000000000000
0000000000000000bbbbbbbbb00000000000000bbbbbbbbb000000002222222277744422222247770006288bbbbbb881182222262222b8b27770000000000000
0000000000000000bbbb00bbbb0b00000000000bbbbbbbbb70000000222222227777442222244777000628b222222b881822222262222b8b7770000000000000
0000000000000000b0bbb00bbbbbb000000000bbbbbbbb0077000000222222227777422222244477000628222262228818226222222222b87777000000000000
0000000000000000b00bb00bbbbbb00000000bbb00bbb00077000000244444424477422222244477007618222226228818222622222222b8b777000000000000
0000000000000000bb0bbb0bbbbbbb00000bbbbb00000000770000004444444424444222222444440072882622226288182222622222222b8777770000000000
0000000000000000bbbb0bbbbbbbbb000bbbbbbb000000007000000047777444224442222222244200728822622222881822222222262222b117777700000000
0000000000000000bbb00bbbbbbbbbb0bbbbbbbb000000007000000077777777222222222222222200628877222777818822222222226222b887777770000000
0000000000000000bbbbbbbbbbbbbbbbbbbbbbbb000000000000000077777777222222222222222200618777777777818872222222222277b887777777700000
0000000000000000bbbbbbbbbbbbbbbbb0000000000000bb07777777777777702222222222222222006881117777118187777777777777777b81777777777000
0000000000000000bbbbbbbbbbbbbbbbbb00000000000bbb00777777777777002222222222222222008888881111888181117777711111111188117777777770
0000000000000000bbbb000b0bbbbbbbbbbb00000000bbbb00077700007770002222222222222222008888888888888188881111188888888188881777777777
0000000000000000bbb000000000bbbbbbbbb00000077bbb00000000000000002222222222222222008888888888888188118888888888888188888177111777
0000000000000000bb000000000000bbbb77bbb0007777bb00000000000000004422222222222242088888888888888818bb1888888888888188888811888177
0000000000000000bb0000000000000bb7777bbbbb77777b00000000000000004442222222222244088888888888888818888888888888888188888888888810
0000000000000000b000000000000000777777bbb777777700000000000000004444222222222444088888888888888818888888888888888188888888bbbbb0
0000000000000000b0000000000000007777777bb777777700000000000000007444422222222447bbbbb88bbbbb888818888888888888888188bbbbb8852627
b77777777777777bbbbbbbbbbbbbbbbb0000000000000000000000000000000000000000bbbbbbbb565688b07700b8881888888888888888818b07700b852627
bb77777bb77777bbbbbbbbbbbbbbbbbb0000000000000000000000000000000000000000bbbbbbbb56588b0777770b88771111111111111118b0772270bbbbbb
bb7777bbbb77bbbbbbbbbbbbbbbbbbbb0000000000000000000000000000000000000000bbbbbbbb11188077222270777777788888888888880777227708bbbb
bbb77bbbbbbbbbbbbbbbbbbbbbb77bbb0000000000000000000000000000000000000000bbbbbbbb01bbb072252220bbb777555bbbbb555bbb07725227088100
bbbbbbbbbbbbbbbbbbbbbbbbb77777bb0000000000777000000000000000000000000000bbbbbbbb001110225652201111111111111111111102256522711000
bbbbbbbbbbbbbbbbbbbb77bb7777777b0000777777777700000000000000000000000000bb77bbbb000000222522200000000000000000000002225222000000
bbbbbbbbbbbbbbbbbb777777777777770077777777777700000000000000000000000000777777bb777777022222000777000000007777777000222220000777
bbbbbbbbbbbbbbbbb77777777777777707777777777777700000000000000000000000007777777b777777772220777777700000777777777777722200077777
00000000000000000000000000000000000000000000000006666666666666000666666666666600066666666666660000000000000000000000000000000000
00000000000000000000000000000000000000000000000000500000000050000050000000005000005000000000500000000000000000000000000000000000
00000077700000000000000000000000000000000000000000500000000050000050000000005000005000000000500000000000000000000000000000000000
00000777777000000000000000000000000000000000000000600000000060000060000000006000006000000000600000000000000000000000000000000000
00007777667700000000000000000000000000000000000000600000000060000060000000006000006cc00000cccc0000000000000000000000000000000000
00007666bbb60000000000000000000000000000000000000060000000006000006c000cccccc000006bbb0cccbbbb0000000000000000000000000000000000
00006bbb11160000000000000000000000000000000000000060ccccbbbbb00000bbcccbbbbbcc000060cccbbbbb600000000000000000000000000000000000
00076116611600000000000000000000000000000000000000ccbbbb11116b0000ccbbb11111bb0000ccbbbb1111100000000000000000000000000000000000
0005d152261600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0005d152251d70000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0005d1b5511b60000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000bd11bb11b60000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000bd111661160000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b5d15226160000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b5d152251d0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00bb5d1b5511d0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
0000000000000000000000000808080800000000000300000000000000000000030303030303030303030300000000000303030303030303000000000000000000020404040402030303040404040404040404040404020303030404040404040404040404040202030204040404040404040404020200000000040404040404
0000000000000000000000000404040400000000000000000000000004040404000000000000000000000000040404040000000000000000000000000404040404040000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000074417574750000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000007421472321237500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000002158252624592356000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000463132323331573300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000006667463435366700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000004a4b4c4d4e0000006666670000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000005a5b5c5d5e5f0000000000000000000000000000002b000074000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000002d006a6b6c6d6e6f00000000000000000000000000000000747521000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000007475007a7b7c7d7e7f75800000000000000000000000000021472258000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
4175744134353621474722472327750000000008000000000000007431685958000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
222321222223215815695757333447367501001900008600001a742123316825000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
2526316825492469682621233447362123214723202928282a34362459234825000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1559234825262449484924262147225849242526215825155923215825492425000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
00030000096450e655066550a6550d6550565511655076550c655046550965511645086350d615006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
031000200761407610076200762007620076210662006610066100661006615000000000000000056000560005614056100461004620046300463004630056300663005630056200562005620066100561005610
011000200015000150000000000000150001500000000000021500215002150021550415102150021500215000150001500015000150000000000000150001500215002150021500215504151021500215004151
011000201105300000000000000011053356541105300000296550000000000000001105300000110530000029655000003565411053110530000000000000001105300000000001105335655000000000000000
011000201c2551a2551a2551a255182551a2551a2551a255182551a255000000000017250182551a255000000000000000000000000000000000000000000000212551d255182551a25500000000001c2551d255
011000201525500000152551525515255000001125500000132550000013255132551325500000102550000011255000001125511255112550000010255000000000000000102550000011255152551325500000
01100020100531005310053000003565510053000000000010053100531005300000356550000010053000000000000000000000000010053000001005300000356551d6241d6201d62500000000001005300000
000600001877035770357703576035750357403573035720357103570000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
011000200921409210092100921009210092100921009215052140521005210052100521005210052100521500214002100021000210002100021000210002150221402210022100221002210022100221002215
001000200215002150000000000002150021500000000000041500215002150021550415102150021500215001150001500015000150021500215002150021500015000150001500015500151001500015004151
011000200015100151001510015100151001510015100151000000000000000000000000000000000000000002151021510215102151021510215102151021510000000000000000000000000000000000000000
012000202825500000000000000028255000000000026255292550000000000000002625500000000000000028255000002825500000000000000000000262552d25500000000002825526255000000000026255
911400203965437654396253765439654376543965437625000000000000000000000000000000000000000039654376543962537654396543765439654376250000000000000000000000000000000000000000
011400200e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e7550e755
911400201077337655000001075310773376551077300000107730000000000000001077300000000000000010773376550000010753107733765510773000001077300000000003765500000107730000000000
011400200e7550e7550e7550e7550e7550e7550e7550e75510755107551075510755107551075510755107550e7550e7550e7550e7550e7550e7550e7550e7551175511755117551175511755117551175511755
011400201175511755000000000011755117550000000000107551075500000000001075510755000000000015755157551575515755000000000013755137551175511755000000000011755117551c7551c755
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6928002028555000000000000000285552655528555000002655526555265552655526555265552d5552d55500000000000000000000265550000026555000002955529555295552955528555285552855528555
011400200e7500e7500e7500e7500e7500e7500e7500e7500c7500c750000000000000000000000c7500c7500e7500e7500e7500e7500e7500e7500e7500e7500c7500c750000000000000000000000000000000
011400200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000c0000242752b27530275242652b26530265242552b25530255242452b24530245242352b23530235242252b22530225242152b21530215242052b20530205242052b205302053a2052e205002050020500205
011000200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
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
00 11124344
01 11121344
00 14121344
00 15121344
00 18121644
02 1b1a5644
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 1c424344
01 1c1d4344
00 1e1f4344
00 1e232044
00 1e232244
00 1c232044
00 20232244
02 1c232044
00 41424344
00 41424344
00 41424344
00 41424344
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

