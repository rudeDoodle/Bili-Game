pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
function _init()
  -- game state (0=start, 1=playing, 2=game over)
  game_state = 0
  
  -- player position
  px = 64
  py = 64
  
  -- player sprite and animation
  psprite = 1
  anim_timer = 0
  walk_frame = 0
  
  -- player direction (0=right, 1=left)
  pdir = 0
  
  -- movement speed
  pspeed = 1.5
  
  -- is player moving?
  moving = false
  
  -- score system
  score = 0
  high_score = 0
  
  -- mask color (0=white, 1=red, 2=blue, 3=green)
  current_mask = 0  -- start at 0 (white)
  
  -- powerup system
  powerup_active = false
  powerup_timer = 0
  powerup_duration = 150  -- 5 seconds at 30fps
  
  -- powerup spawn
  powerup = nil
  powerup_spawn_timer = 0
  powerup_spawn_interval = 600  -- 20 seconds
  
  -- enemies table
  enemies = {}
  
  -- difficulty scaling
  game_time = 0
  base_enemy_speed = 0.5
  max_enemies = 3
  
  -- enemy spawn timer
  spawn_timer = 0
  spawn_interval = 180  -- spawn new enemy every 6 seconds
  
  -- initial enemies (will spawn when game starts)
end

function start_game()
  game_state = 1
  score = 0
  enemies = {}
  game_time = 0
  base_enemy_speed = 0.5
  max_enemies = 3
  spawn_interval = 180
  powerup_active = false
  powerup_timer = 0
  powerup = nil
  powerup_spawn_timer = 0
  px = 64
  py = 64
  
  -- start music (pattern 0)
  sfx(2)
  
  -- spawn initial enemies
  spawn_enemy()
  spawn_enemy()
  spawn_enemy()
end

function spawn_enemy()
  -- create a new enemy at random position
  -- calculate current difficulty multiplier based on score
  local difficulty = 1 + (score / 100)  -- increases with score
  
  local ex, ey
  local valid_spawn = false
  local attempts = 0
  
  -- try to find a spawn position far from player
  while not valid_spawn and attempts < 20 do
    ex = flr(rnd(100)) + 10
    ey = flr(rnd(80)) + 10
    
    -- check if spawn is far enough from player (at least 30 pixels away)
    local dist = sqrt((ex - px) * (ex - px) + (ey - py) * (ey - py))
    if dist > 30 then
      valid_spawn = true
    end
    
    attempts += 1
  end
  
  -- if couldn't find valid spawn after 20 tries, use last position anyway
  local e = {
    x = ex,
    y = ey,
    sprite = 3,
    anim_timer = 0,
    walk_frame = 0,
    dir = 0,
    speed = (base_enemy_speed + (score / 200)) * (0.8 + rnd(0.4)),  -- gets faster with higher score
    move_timer = 0,
    move_direction = flr(rnd(4)),
    color = flr(rnd(4))  -- 0=white, 1=red, 2=blue, 3=green
  }
  add(enemies, e)
end

function spawn_powerup()
  if powerup == nil then
    powerup = {
      x = flr(rnd(100)) + 10,
      y = flr(rnd(80)) + 10,
      frame = 0,
      anim_timer = 0
    }
  end
end

function _update()
  if game_state == 0 then
    -- start screen
    if btnp(4) or btnp(5) then
      start_game()
    end
    return
  end
  
  if game_state == 2 then
    -- game over screen
    if btnp(4) or btnp(5) then
      sfx(-1)  -- stop music
      game_state = 0
    end
    return
  end
  
  -- playing state
  game_time += 1
  moving = false
  
  -- increase max enemies based on score
  max_enemies = 3 + flr(score / 50)  -- +1 enemy every 50 points (5 kills)
  
  -- movement controls
  if btn(0) then  -- left
    px -= pspeed
    pdir = 1
    moving = true
  end
  
  if btn(1) then  -- right
    px += pspeed
    pdir = 0
    moving = true
  end
  
  if btn(2) then  -- up
    py -= pspeed
    moving = true
  end
  
  if btn(3) then  -- down
    py += pspeed
    moving = true
  end
  
  -- mask switching (fixed to properly cycle 0->1->2->3->0)
  if btnp(4) then  -- z or c - cycle forward through masks
    current_mask = current_mask + 1
    if current_mask > 3 then
      current_mask = 0
    end
  end
  
  if btnp(5) then  -- x or v - cycle backward through masks
    current_mask = current_mask - 1
    if current_mask < 0 then
      current_mask = 3
    end
  end
  
  -- keep player on screen
  px = mid(0, px, 120)
  py = mid(0, py, 120)
  
  -- animate walking
  if moving then
    anim_timer += 1
    if anim_timer > 8 then
      anim_timer = 0
      walk_frame = (walk_frame + 1) % 2
    end
  else
    walk_frame = 0
    anim_timer = 0
  end
  
  -- set sprite based on animation and current mask
  -- masks: 0=white (sprites 50-51), 1=red (52-53), 2=blue (54-55), 3=green (56-57)
  local base_sprite = 50 + (current_mask * 2)
  psprite = base_sprite + walk_frame
  
  -- update powerup
  if powerup_active then
    powerup_timer -= 1
    if powerup_timer <= 0 then
      powerup_active = false
    end
  end
  
  -- spawn powerup
  powerup_spawn_timer += 1
  if powerup_spawn_timer > powerup_spawn_interval then
    powerup_spawn_timer = 0
    spawn_powerup()
  end
  
  -- animate powerup
  if powerup != nil then
    powerup.anim_timer += 1
    if powerup.anim_timer > 15 then
      powerup.anim_timer = 0
      powerup.frame = (powerup.frame + 1) % 4
    end
    
    -- check collision with powerup
    if abs(px - powerup.x) < 6 and abs(py - powerup.y) < 6 then
      powerup_active = true
      powerup_timer = powerup_duration
      powerup = nil
      sfx(1)
        -- powerup sound
    end
  end
  
  -- update enemies
  for e in all(enemies) do
    -- enemy ai movement
    e.move_timer += 1
    
    if e.move_timer > 30 then
      -- change direction randomly
      e.move_timer = 0
      e.move_direction = flr(rnd(4))
    end
    
    -- move enemy based on direction
    if e.move_direction == 0 then
      e.x -= e.speed
      e.dir = 1
    elseif e.move_direction == 1 then
      e.x += e.speed
      e.dir = 0
    elseif e.move_direction == 2 then
      e.y -= e.speed
    elseif e.move_direction == 3 then
      e.y += e.speed
    end
    
    -- keep enemy on screen
    e.x = mid(0, e.x, 120)
    e.y = mid(0, e.y, 120)
    
    -- animate enemy
    e.anim_timer += 1
    if e.anim_timer > 10 then
      e.anim_timer = 0
      e.walk_frame = (e.walk_frame + 1) % 2
    end
    
    -- set enemy sprite based on color
    -- enemy sprites by color: white=3-4, red=5-6, blue=7-8, green=9-10
    local e_base_sprite = 3 + (e.color * 2)
    e.sprite = e_base_sprite + e.walk_frame
    
    -- check collision with player
    if abs(px - e.x) < 6 and abs(py - e.y) < 6 then
      if powerup_active or current_mask == e.color then
        -- matching colors or powerup active! destroy enemy and gain points
        del(enemies, e)
        score += 10
        sfx(0)  -- play sound (if you add one)
      else
        -- wrong color! game over
        game_state = 2
        sfx(-1)
        sfx(3)
        if score > high_score then
          high_score = score
        end
      end
    end
  end
  
  -- spawn new enemies over time (faster with higher score)
  spawn_timer += 4
  
  -- decrease spawn interval based on score
  local current_spawn_interval = 90 - flr(score / 10)  -- -1 frame per 10 points
  if current_spawn_interval < 30 then
    current_spawn_interval = 30  -- minimum 1 second between spawns
  end
  
  if spawn_timer > current_spawn_interval and #enemies < max_enemies then
    spawn_timer = 0
    spawn_enemy()
  end
end

function _draw()
  cls(0)  -- black background
  
  if game_state == 0 then
    -- start screen
    cls(0)
    print("    welcome to bili 🐱", 8, 40, 7)
    print("kill enemies", 30, 55, 6)
    print("match their color!", 20, 62, 6)
    print("", 0, 70, 7)
    print("rainbow powerup =", 16, 78, 7)
    print("catch all colors!", 20, 85, 10)
    print("", 0, 95, 7)
    print("high score: "..high_score, 28, 100, 11)
    print("press z to start", 24, 115, 7)
    return
  end
  
  if game_state == 2 then
    -- game over screen
    cls(0)
    rectfill(15, 35, 112, 95, 0)
    rect(15, 35, 112, 95, 3)
    print("game over!", 38, 42, 8)
    print("wrong color!", 32, 52, 7)
    print("final score: "..score, 28, 62, 10)
    if score > high_score then
      print("new high score!", 24, 72, 11)
    else
      print("high score: "..high_score, 28, 72, 11)
    end
    print("enemies: "..#enemies, 34, 82, 7)
    print("press z to menu", 26, 88, 6)
    return
  end
  
  -- playing state
  -- draw ground
  rectfill(0, 100, 127, 127, 0)
  
  -- draw powerup
  if powerup != nil then
    -- rainbow powerup (cycling colors)
    local colors = {7, 8, 12, 11}
    circfill(powerup.x+4, powerup.y+4, 5, colors[powerup.frame+1])
    circfill(powerup.x+4, powerup.y+4, 3, 0)
   
  end
  
  -- draw enemies
  for e in all(enemies) do
    spr(e.sprite, e.x, e.y, 1, 1, e.dir == 1)
  end
  
  -- draw player (flipped if facing left)
  spr(psprite, px, py, 1, 1, pdir == 1)
  
  -- draw powerup indicator
  if powerup_active then
    local rainbow_colors = {8, 9, 10, 11, 12}
    local flash_color = rainbow_colors[(flr(game_time/3) % 5) + 1]
    
    -- rainbow outline around player
    circfill(px+4, py+4, 8, flash_color)
    circfill(px+4, py+4, 7, 0)
    
    -- timer bar
    local bar_width = (powerup_timer / powerup_duration) * 40
    rectfill(44, 122, 84, 126, 0)
    rectfill(44, 122, 44 + bar_width, 126, flash_color)
    print("rainbow!", 48, 118, 7)
  end
  
  -- draw hud
  print("score: "..score, 2, 2, 7)
  
  -- show current mask
  if not powerup_active then
    local mask_names = {"white", "red", "blue", "green"}
    local mask_colors = {7, 8, 12, 11}
    print("mask: "..mask_names[current_mask+1], 2, 8, mask_colors[current_mask+1])
  end
  
  print("z/c: mask", 78, 2, 6)
  print("time: "..flr(game_time/30), 78, 8, 6)
end

__gfx__
00000000077777700777777007777770077777700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000070000700700007007777770077777700800008008000080000000000010010000333300003333000000000008000080080000800000000000100100
00700700077007700770077007777770077777700080080000800800001111100011111100383333003833330000000000800800008008000011111000111111
00077000000770000007700000077000000770000088880000888800001616100116161000333300003333000000000000888800008888000016161001161610
00077000002222000022220000898900008989000008800040088004001111100011111033333333000330000000000000088000400880040011111000111110
00700700002222000022220000898900008989000404404004044040001111100111111100033000000330000000000004044040040440400011111001111111
00000000007007000700007000700700070000704044440400444400000000000001001003330330033303300000000040444404004444000000000000010010
00000000007007007000000700700700700000070044440000444400000000000000000033000033330000330000000000444400004444000000000000000000
00000000000000000000000000000000000000000000000008888880033333300000000000000000000000000000000000000000000000000000000000000000
00333300003333000000000000000000000000000000000008666680038888300000000000000000000000000000000000000000000000000000000000000000
00383333003833330000000000000000000000000000000008866880033883300000000000000000000000000000000000000000000000000000000000000000
00333300003333000000000000000000000000000000000000088000000330000000000000000000000000000000000000000000000000000000000000000000
33333333000330000000000000000000000000000000000000222200002222000000000000000000000000000000000000000000000000000000000000000000
00033000000330000000000000000000000000000000000000222200002222000000000000000000000000000000000000000000000000000000000000000000
03330330033303300000000000000000000000000000000000700700007007000000000000000000000000000000000000000000000000000000000000000000
33000033330000330000000000000000000000000000000000700700007007000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000777777007777770088888800888888001111110011111100333333003333330000000000000000000000000000000000000000000000000
00000000000000000700007007000070086666800866668001999910019999100388883003888830000000000000000000000000000000000000000000000000
00000000000000000770077007700770088668800886688001199110011991100338833003388330000000000000000000000000000000000000000000000000
00000000000000000007700000077000000880000008800000011000000110000003300000033000000000000000000000000000000000000000000000000000
00000000000000000022220000222200002222000022220000222200002222000022220000222200000000000000000000000000000000000000000000000000
00000000000000000022220000222200002222000022220000222200002222000022220000222200000000000000000000000000000000000000000000000000
00000000000000000070070007000070007007000070070000700700007007000070070000700700000000000000000000000000000000000000000000000000
00000000000000000070070070000007007007000700007000700700070000700070070007000070000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00066000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00666000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00666000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00066000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00066000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
00010000000000000000000000000000000000000000000000000000002d05027050250500000000000000002e050360500000000000000000000000000000000000000000000000000000000000000000000000
000d00000000000000000001b0501a1501b05019150170501a1501505012150190501d1501a050161501d05019150000000000000000000000000000000000000000000000000000000000000000000000000000
7f10012000000254501f250212502a4502425027450284502c4503505034050300502e0502d0500f0500a05000000110500000019050000001d05019050180501d0501f0501d45018450164501b4501e45021450
0710000000000000000000000000265500000022550000001a55017550155500f6500a65009650000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__music__
00 01020344

