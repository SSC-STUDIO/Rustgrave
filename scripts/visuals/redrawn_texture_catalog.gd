extends RefCounted
## Original-based redraws; logical size always comes from the source.
const REPLACEMENTS := {
  "res://assets/env/parallax_sky.png": "res://assets/redrawn/env/parallax_sky.png",
  "res://assets/env/parallax_mountains.png": "res://assets/redrawn/env/parallax_mountains.png",
  "res://assets/env/parallax_graveyard.png": "res://assets/redrawn/env/parallax_graveyard.png",





  "res://assets/env/backdrop/forge_near.png": "res://assets/redrawn/env/backdrop/forge_near.png",


  "res://assets/env/backdrop/machinery_core.png": "res://assets/redrawn/env/backdrop/machinery_core.png",
  "res://assets/env/backdrop/machinery_forge.png": "res://assets/redrawn/env/backdrop/machinery_forge.png",
  "res://assets/env/backdrop/machinery_iron.png": "res://assets/redrawn/env/backdrop/machinery_iron.png",

  "res://assets/env/backdrop/truss_core.png": "res://assets/redrawn/env/backdrop/truss_core.png",
  "res://assets/env/backdrop/truss_forge.png": "res://assets/redrawn/env/backdrop/truss_forge.png",
  "res://assets/env/backdrop/truss_iron.png": "res://assets/redrawn/env/backdrop/truss_iron.png",
  "res://assets/env/backdrop/truss_slate.png": "res://assets/redrawn/env/backdrop/truss_slate.png",

  "res://assets/env/backdrop/wall_forge.png": "res://assets/redrawn/env/backdrop/wall_forge.png",
  "res://assets/env/backdrop/wall_iron.png": "res://assets/redrawn/env/backdrop/wall_iron.png",










  "res://assets/env/gh_brick_house.png": "res://assets/redrawn/env/gh_brick_house.png",
  "res://assets/env/gh_ruin_tower.png": "res://assets/redrawn/env/gh_ruin_tower.png",
  "res://assets/env/backdrop/wall_core.png": "res://assets/redrawn/env/backdrop/wall_core.png",
  "res://assets/env/backdrop/wall_slate.png": "res://assets/redrawn/env/backdrop/wall_slate.png",



  "res://assets/characters/boss_nightmare/gallop/gallop_0.png": "res://assets/redrawn/characters/boss_nightmare/gallop/gallop_0.png",
  "res://assets/characters/boss_nightmare/gallop/gallop_1.png": "res://assets/redrawn/characters/boss_nightmare/gallop/gallop_1.png",
  "res://assets/characters/boss_nightmare/gallop/gallop_2.png": "res://assets/redrawn/characters/boss_nightmare/gallop/gallop_2.png",
  "res://assets/characters/boss_nightmare/gallop/gallop_3.png": "res://assets/redrawn/characters/boss_nightmare/gallop/gallop_3.png",
  "res://assets/characters/boss_nightmare/idle/idle_0.png": "res://assets/redrawn/characters/boss_nightmare/idle/idle_0.png",
  "res://assets/characters/boss_nightmare/idle/idle_1.png": "res://assets/redrawn/characters/boss_nightmare/idle/idle_1.png",
  "res://assets/characters/boss_nightmare/idle/idle_2.png": "res://assets/redrawn/characters/boss_nightmare/idle/idle_2.png",
  "res://assets/characters/boss_nightmare/idle/idle_3.png": "res://assets/redrawn/characters/boss_nightmare/idle/idle_3.png",
  "res://assets/characters/fire_skull/fly/fly_0.png": "res://assets/redrawn/characters/fire_skull/fly/fly_0.png",
  "res://assets/characters/fire_skull/fly/fly_1.png": "res://assets/redrawn/characters/fire_skull/fly/fly_1.png",
  "res://assets/characters/fire_skull/fly/fly_2.png": "res://assets/redrawn/characters/fire_skull/fly/fly_2.png",
  "res://assets/characters/fire_skull/fly/fly_3.png": "res://assets/redrawn/characters/fire_skull/fly/fly_3.png",
  "res://assets/characters/fire_skull/fly/fly_4.png": "res://assets/redrawn/characters/fire_skull/fly/fly_4.png",
  "res://assets/characters/fire_skull/fly/fly_5.png": "res://assets/redrawn/characters/fire_skull/fly/fly_5.png",
  "res://assets/characters/fire_skull/fly/fly_6.png": "res://assets/redrawn/characters/fire_skull/fly/fly_6.png",
  "res://assets/characters/fire_skull/fly/fly_7.png": "res://assets/redrawn/characters/fire_skull/fly/fly_7.png",


































































































  "res://assets/characters/ghost/appear/appear_0.png": "res://assets/redrawn/characters/ghost/appear/appear_0.png",
  "res://assets/characters/ghost/appear/appear_1.png": "res://assets/redrawn/characters/ghost/appear/appear_1.png",
  "res://assets/characters/ghost/appear/appear_2.png": "res://assets/redrawn/characters/ghost/appear/appear_2.png",
  "res://assets/characters/ghost/appear/appear_3.png": "res://assets/redrawn/characters/ghost/appear/appear_3.png",
  "res://assets/characters/ghost/appear/appear_4.png": "res://assets/redrawn/characters/ghost/appear/appear_4.png",
  "res://assets/characters/ghost/appear/appear_5.png": "res://assets/redrawn/characters/ghost/appear/appear_5.png",
  "res://assets/characters/ghost/attack/attack_0.png": "res://assets/redrawn/characters/ghost/attack/attack_0.png",
  "res://assets/characters/ghost/attack/attack_1.png": "res://assets/redrawn/characters/ghost/attack/attack_1.png",
  "res://assets/characters/ghost/attack/attack_2.png": "res://assets/redrawn/characters/ghost/attack/attack_2.png",
  "res://assets/characters/ghost/attack/attack_3.png": "res://assets/redrawn/characters/ghost/attack/attack_3.png",
  "res://assets/characters/ghost/idle/idle_0.png": "res://assets/redrawn/characters/ghost/idle/idle_0.png",
  "res://assets/characters/ghost/idle/idle_1.png": "res://assets/redrawn/characters/ghost/idle/idle_1.png",
  "res://assets/characters/ghost/idle/idle_2.png": "res://assets/redrawn/characters/ghost/idle/idle_2.png",
  "res://assets/characters/ghost/idle/idle_3.png": "res://assets/redrawn/characters/ghost/idle/idle_3.png",
  "res://assets/characters/ghost/idle/idle_4.png": "res://assets/redrawn/characters/ghost/idle/idle_4.png",
  "res://assets/characters/ghost/idle/idle_5.png": "res://assets/redrawn/characters/ghost/idle/idle_5.png",
  "res://assets/characters/ghost/idle/idle_6.png": "res://assets/redrawn/characters/ghost/idle/idle_6.png",
  "res://assets/characters/ghost/vanish/vanish_0.png": "res://assets/redrawn/characters/ghost/vanish/vanish_0.png",
  "res://assets/characters/ghost/vanish/vanish_1.png": "res://assets/redrawn/characters/ghost/vanish/vanish_1.png",
  "res://assets/characters/ghost/vanish/vanish_2.png": "res://assets/redrawn/characters/ghost/vanish/vanish_2.png",
  "res://assets/characters/ghost/vanish/vanish_3.png": "res://assets/redrawn/characters/ghost/vanish/vanish_3.png",
  "res://assets/characters/ghost/vanish/vanish_4.png": "res://assets/redrawn/characters/ghost/vanish/vanish_4.png",
  "res://assets/characters/ghost/vanish/vanish_5.png": "res://assets/redrawn/characters/ghost/vanish/vanish_5.png",
  "res://assets/characters/ghost/vanish/vanish_6.png": "res://assets/redrawn/characters/ghost/vanish/vanish_6.png",




























  "res://assets/characters/skeleton/rise/rise_0.png": "res://assets/redrawn/characters/skeleton/rise/rise_0.png",
  "res://assets/characters/skeleton/rise/rise_1.png": "res://assets/redrawn/characters/skeleton/rise/rise_1.png",
  "res://assets/characters/skeleton/rise/rise_2.png": "res://assets/redrawn/characters/skeleton/rise/rise_2.png",
  "res://assets/characters/skeleton/rise/rise_3.png": "res://assets/redrawn/characters/skeleton/rise/rise_3.png",
  "res://assets/characters/skeleton/rise/rise_4.png": "res://assets/redrawn/characters/skeleton/rise/rise_4.png",
  "res://assets/characters/skeleton/rise/rise_5.png": "res://assets/redrawn/characters/skeleton/rise/rise_5.png",
  "res://assets/characters/skeleton/walk/walk_0.png": "res://assets/redrawn/characters/skeleton/walk/walk_0.png",
  "res://assets/characters/skeleton/walk/walk_1.png": "res://assets/redrawn/characters/skeleton/walk/walk_1.png",
  "res://assets/characters/skeleton/walk/walk_2.png": "res://assets/redrawn/characters/skeleton/walk/walk_2.png",
  "res://assets/characters/skeleton/walk/walk_3.png": "res://assets/redrawn/characters/skeleton/walk/walk_3.png",
  "res://assets/characters/skeleton/walk/walk_4.png": "res://assets/redrawn/characters/skeleton/walk/walk_4.png",
  "res://assets/characters/skeleton/walk/walk_5.png": "res://assets/redrawn/characters/skeleton/walk/walk_5.png",
  "res://assets/characters/skeleton/walk/walk_6.png": "res://assets/redrawn/characters/skeleton/walk/walk_6.png",
  "res://assets/characters/skeleton/walk/walk_7.png": "res://assets/redrawn/characters/skeleton/walk/walk_7.png",
























}
