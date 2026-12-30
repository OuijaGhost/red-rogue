package com.robotacid.engine {
	import com.robotacid.level.Content;
	import com.robotacid.gfx.Renderer;
	import com.robotacid.level.Map;
	import com.robotacid.phys.Collider;
	import flash.display.DisplayObject;
	import flash.display.MovieClip;
	import flash.geom.ColorTransform;
	import flash.geom.Rectangle;
	
	/**
	 * Background creatures that can be crushed by characters
	 *
	 * Rats, spiders, bats and the clockwork cogs of the last zone. Created by MapTileConverter from the ids
	 * RAT to COG_BAT. They walk back and forth between two limits, pausing now and then, and die when
	 * something touches them. Some cog critters shoot chaos bolts
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Critter extends ColliderEntity{
		
		private var dir:int; // UP, RIGHT, DOWN, LEFT flags, the way it wants to move
		private var state:int;
		private var count:int; // frames until the next change of state
		private var delay:int; // count is set to between 1 and 2 times this
		// limits of the walk in pixels, x for critters on a floor or ceiling, y for spiders and wall cogs
		private var patrolAreaSet:Boolean;
		private var patrolMin:Number;
		private var patrolMax:Number;
		private var speed:Number;
		private var topOfThreadY:Number; // where a spider's thread is attached, in pixels
		private var debrisType:int;
		// for plain cogs: the face of the neighbouring tile it rides on. UP is the top of the tile below,
		// RIGHT the right side of the tile to the left. 0 when it has come loose
		private var surface:int;
		private var chaosMissiles:int; // shots left, most critters have none
		private var chaosMissileCount:int;
		
		// flags for name. COG alone is a cog that rolls along walls, COG with one of the others is a clockwork
		// version of that animal
		public static const SPIDER:int = 1 << 0;
		public static const RAT:int = 1 << 1;
		public static const BAT:int = 1 << 2;
		public static const COG:int = 1 << 3;
		
		// states. DROP is for a cog that lost the wall it was on
		public static const PATROL:int = 0;
		public static const PAUSE:int = 1;
		public static const DROP:int = 2;
		
		public static const UP:int = Collider.UP;
		public static const RIGHT:int = Collider.RIGHT;
		public static const DOWN:int = Collider.DOWN;
		public static const LEFT:int = Collider.LEFT;
		
		public static const DAMPING_X:Number = Character.DAMPING_X;
		
		public static const SPIDER_DEATH_SOUNDS:Array = ["spiderDeath1", "spiderDeath2", "spiderDeath3", "spiderDeath4"];
		public static const RAT_DEATH_SOUNDS:Array = ["ratDeath1", "ratDeath2", "ratDeath3", "ratDeath4"];
		public static const BAT_DEATH_SOUNDS:Array = ["batDeath1", "batDeath2", "batDeath3", "batDeath4"];
		public static const COG_DEATH_SOUNDS:Array = ["cogDeath1", "cogDeath2", "cogDeath3", "cogDeath4"];
		static public const CHAOS_MISSILE_CHANCE:Number = 1 / 20;
		static public const CHAOS_MISSILE_DELAY:int = 90;
		
		/* x and y are in pixels, the point where the critter touches its surface. name is one or two of the flags
		 * above. Reads CollisionWorld.map to find a wall for cogs, so the level must be ready */
		public function Critter(gfx:DisplayObject, x:Number, y:Number, name:int){
			super(gfx);
			this.name = name;
			state = PATROL;
			mapX = x * Game.INV_SCALE;
			mapY = y * Game.INV_SCALE;
			
			if(name & RAT){
				delay = 12;
				speed = 3;
				dir = game.random.coinFlip() ? LEFT : RIGHT;
				if(name & COG) createCogCollider(x, y - 2);
				else{
					createCollider(x, y, Collider.HEAD | Collider.SOLID, Collider.HEAD | Collider.CORPSE | Collider.ITEM, Collider.FALL);
					debrisType = Renderer.BLOOD;
				}
				// a rat measures its patrol area each time it lands
				collider.stackCallback = hitFloor;
				
			} else if(name & SPIDER){
				delay = 15;
				speed = 1;
				dir = game.random.coinFlip() ? UP : DOWN;
				// spiders should always be placed on the ceiling
				topOfThreadY = y - SCALE * 0.5;
				if(name & COG){
					createCogCollider(x, y);
					topOfThreadY -= 2;
				} else{
					createCollider(x, y, Collider.HEAD | Collider.SOLID, Collider.HEAD | Collider.CORPSE | Collider.ITEM, Collider.HOVER);
					debrisType = Renderer.BLOOD;
				}
				// climbing needs the same slow down as walking
				collider.dampingY = collider.dampingX;
				
			} else if(name & BAT){
				delay = 30;
				speed = 1;
				// bats have no patrol limits and only turn at walls
				patrolAreaSet = true;
				dir = game.random.coinFlip() ? LEFT : RIGHT;
				if(name & COG) createCogCollider(x, y + 2);
				else{
					createCollider(x, y, Collider.HEAD | Collider.SOLID, Collider.HEAD | Collider.CORPSE, Collider.FALL, false);
					(gfx as MovieClip).gotoAndPlay("fly");
					debrisType = Renderer.BLOOD;
				}
				
			} else if(name & COG){
				delay = 60;
				speed = 1;
				// get a surface to mount on
				var surfaces:Array = [];
				if(game.world.map[mapY - 1][mapX] & DOWN) surfaces.push(DOWN);
				if(game.world.map[mapY + 1][mapX] & UP) surfaces.push(UP);
				if(game.world.map[mapY][mapX - 1] & RIGHT) surfaces.push(RIGHT);
				if(game.world.map[mapY][mapX + 1] & LEFT) surfaces.push(LEFT);
				surface = surfaces[game.random.rangeInt(surfaces.length)];
				if(surface & (UP | DOWN)){
					// move from the center of the tile to 2 pixels off the wall, half the size of the collider
					if(surface == DOWN) y -= Game.SCALE * 0.5 - 2;
					else if(surface == UP) y += Game.SCALE * 0.5 - 2;
					dir = game.random.coinFlip() ? LEFT : RIGHT;
				} else if(surface & (LEFT | RIGHT)){
					if(surface == RIGHT) x -= Game.SCALE * 0.5 - 2;
					else if(surface == LEFT) x += Game.SCALE * 0.5 - 2;
					dir = game.random.coinFlip() ? UP : DOWN;
				}
				createCogCollider(x, y);
				collider.dampingY = collider.dampingX;
			}
			count = delay;
			callMain = true;
			
			if(name & COG){
				if(game.random.value() < CHAOS_MISSILE_CHANCE){
					chaosMissiles = 2 + game.random.rangeInt(4);
					chaosMissileCount = CHAOS_MISSILE_DELAY + game.random.range(CHAOS_MISSILE_DELAY);
				}
				// the ones let loose in the ending should fly for longer, see main()
				if(game.map.type == Map.AREA) count *= 3;
			}
		}
		
		/* x and y are the hub in pixels */
		private function createCogCollider(x:Number, y:Number):void{
			// a cogs collider exists at its hub
			// so we have to create the collider manually
			collider = new Collider(
				x - 2, y - 2, 4, 4, Game.SCALE, Collider.HEAD | Collider.SOLID, Collider.HEAD | Collider.CORPSE,
				(name & (RAT | BAT)) ? Collider.FALL : Collider.HOVER
			);
			collider.userData = this;
			debrisType = Renderer.STONE;
		}
		
		/* Called by the collider when it comes to rest on something */
		private function hitFloor():void{
			mapX = (collider.x + collider.width * 0.5) * INV_SCALE;
			mapY = (collider.y + collider.height * 0.5) * INV_SCALE;
			setPatrolArea(game.world.map);
		}
		
		override public function main():void {
			
			// offscreen check
			if(!game.mapTileManager.intersects(collider)){
				remove();
				return;
			}
			
			mapX = (collider.x + collider.width * 0.5) * INV_SCALE;
			mapY = (collider.y + collider.height * 0.5) * INV_SCALE;
			
			if(state == PATROL){
				// patrol() only sets dir, the push follows below
				if(patrolAreaSet){
					patrol();
				} else (setPatrolArea(game.world.map));
				if(count-- <= 0){
					// a bat may only rest on a ceiling, count stays at zero or below until it reaches one
					if((name & BAT) && !(collider.pressure & UP)){
						dir = UP;
						// kill cog critters in areas for game ending
						if((name & COG) && game.map.type == Map.AREA){
							kill();
							return;
						}
						
					} else {
						count = delay + game.random.range(delay);
						state = PAUSE;
						if(name & BAT){
							if(!(name & COG)) (gfx as MovieClip).gotoAndStop("idle");
							collider.state = Collider.HOVER;
						}
					}
				}
				// speed is added every frame, damping in the physics keeps it in check
				if(dir) collider.awake = Collider.AWAKE_DELAY;
				if(dir & RIGHT) collider.vx += speed;
				if(dir & LEFT) collider.vx -= speed;
				if(dir & DOWN) collider.vy += speed;
				if(dir & UP) collider.vy -= speed;
				
			} else if(state == PAUSE){
				if(count-- <= 0){
					count = delay + game.random.range(delay);
					state = PATROL;
					if(name & BAT){
						if(!(name & COG)) (gfx as MovieClip).gotoAndPlay("fly");
						collider.state = Collider.FALL;
						dir = game.random.coinFlip() ? LEFT : RIGHT;
					}
				}
				
			} else if(state == DROP){
				collider.vy += speed * 2;
				if(collider.pressure & DOWN){
					patrolAreaSet = false;
					surface = UP;
					state = PATROL;
				}
			}
			// check cogs are still mounted (they may have been attached to chaos walls)
			// only the plain cog, the combinations have no surface
			if(name == COG){
				if(
					(surface == UP && !(game.world.map[mapY + 1][mapX] & UP)) ||
					(surface == RIGHT && !(game.world.map[mapY][mapX - 1] & RIGHT)) ||
					(surface == DOWN && !(game.world.map[mapY - 1][mapX] & DOWN)) ||
					(surface == LEFT && !(game.world.map[mapY][mapX + 1] & LEFT))
				){
					state = DROP;
					surface = 0;
				}
			}
			var contact:Collider = collider.getContact();
			if(contact){
				// a rat survives being touched from the side by something that stands still
				if(name & RAT){
					if(Math.abs(contact.vx) > Collider.MOVEMENT_TOLERANCE || collider.upContact || collider.downContact) kill();
				} else {
					kill();
				}
				// death sounds
				if(!active){
					if(name & COG){
						game.createDistSound(mapX, mapY, "cogDeath", COG_DEATH_SOUNDS);
					} else if(name & SPIDER){
						game.createDistSound(mapX, mapY, "spiderDeath", SPIDER_DEATH_SOUNDS);
					} else if(name & RAT){
						game.createDistSound(mapX, mapY, "ratDeath", RAT_DEATH_SOUNDS);
					} else if(name & BAT){
						game.createDistSound(mapX, mapY, "batDeath", BAT_DEATH_SOUNDS);
					}
				}
			} else if((name & COG) && chaosMissiles){
				if(chaosMissileCount) chaosMissileCount--;
				else {
					shootChaos();
					chaosMissiles--;
					if(chaosMissiles) chaosMissileCount = CHAOS_MISSILE_DELAY + game.random.range(CHAOS_MISSILE_DELAY);
				}
			}
			 
		}
		
		/* Launches a missile that bears a chaos effect. Cogs shoot away from their wall, rats up, spiders to
		 * either side, bats ahead of them or down when resting */
		public function shootChaos():void{
			game.createDistSound(mapX, mapY, "throw");
			var x:Number = collider.x + collider.width * 0.5;
			var y:Number = collider.y + collider.height * 0.5;
			
			var missileMc:DisplayObject = new ChaosMissileMC();
			missileMc.transform.colorTransform = new ColorTransform(0, 0, 0);
			
			if(dir & (RIGHT | UP)) missileMc.rotation = -90;
			missileMc.scaleX = (dir & RIGHT) ? 1 : -1;
			
			var dx:Number = 0, dy:Number = 0;
			if(name & RAT){
				dy = -1;
				
			} else if(name & BAT){
				if(state == PAUSE) dy = 1;
				else dx = (dir & RIGHT) ? 1 : -1;
				
			} else if(name & SPIDER){
				dx = game.random.coinFlip() ? 1 : -1;
				
			} else if(name & COG){
				if(surface == UP) dy = -1;
				else if(surface == RIGHT) dx = 1;
				else if(surface == DOWN) dy = 1;
				else if(surface == LEFT) dx = -1;
			}
			
			// no sender and no team, so it can hit anyone
			var missile:Missile = new Missile(missileMc, x, y, Missile.CHAOS, null, dx, dy, 5, Collider.LADDER | Collider.LEDGE | Collider.HEAD | Collider.ITEM | Collider.CORPSE, new Effect(Item.CHAOS, 1 + game.random.rangeInt(Game.MAX_LEVEL - 1), Effect.THROWN), null, null, 0, 0, true);
		}
		
		/* Removes the critter for good. The caller plays the sound */
		public function kill():void{
			active = false;
			collider.world.removeCollider(collider);
			renderer.createDebrisExplosion(collider, 2, 10, debrisType);
			
			if(name & COG){
				renderer.createDebrisExplosion(new Rectangle(collider.x - 4, collider.y - 4, 12, 12), 10, 20, debrisType);
			}
		}
		
		/* This walks a critter left and right in their patrol area
		 * The patrol area must be defined with setPatrolArea before using this method
		 */
		public function patrol():void {
			if(name & RAT){
				if(collider.x + collider.width >= patrolMax || (collider.pressure & RIGHT)) dir = LEFT;
				if(collider.x <= patrolMin || (collider.pressure & LEFT)) dir = RIGHT;
				
			} else if(name & SPIDER){
				if(collider.y + collider.height >= patrolMax || (collider.pressure & DOWN)) dir = UP;
				if(collider.y <= patrolMin || (collider.pressure & UP)) dir = DOWN;
				
			} else if(name & BAT){
				if(collider.x + collider.width >= patrolMax || (collider.pressure & RIGHT)) dir = LEFT;
				// note: a bat's patrolMin and patrolMax are never set (NaN), so only the walls turn it around
				if(collider.x <= patrolMin || (collider.pressure & LEFT)) dir = RIGHT;
				//if((gfx as MovieClip).currentFrame > (gfx as MovieClip).totalFrames * 0.2) dir |= UP;
				// flap in most frames, gravity does the rest
				if(game.random.value() > 0.2) dir |= UP;
				else dir &= ~UP;
				
			} else if(name & COG){
				if(surface & (UP | DOWN)){
					if(collider.x + collider.width >= patrolMax || (collider.pressure & RIGHT)) dir = LEFT;
					if(collider.x <= patrolMin || (collider.pressure & LEFT)) dir = RIGHT;
				} else if(surface & (LEFT | RIGHT)){
					if(collider.y + collider.height >= patrolMax || (collider.pressure & DOWN)) dir = UP;
					if(collider.y <= patrolMin || (collider.pressure & UP)) dir = DOWN;
				}
				
			}
		}
		
		/* Scan the floor about the character to establish an area to tread
		 * This saves us from having to check the floor every frame
		 *
		 * map is CollisionWorld.map. The limits are stepped outwards one tile at a time and end up at the
		 * center of the last tile that can be reached
		 */
		public function setPatrolArea(map:Vector.<Vector.<int>>):void{
			if(name & RAT){
				patrolMin = patrolMax = (mapX + 0.5) * SCALE;
				while(
					patrolMin > SCALE * 0.5 &&
					!(map[mapY][((patrolMin - SCALE) * INV_SCALE) >> 0] & Collider.WALL) &&
					(map[mapY + 1][((patrolMin - SCALE) * INV_SCALE) >> 0] & UP)
				){
					patrolMin -= SCALE;
				}
				while(
					patrolMax < (map[0].length - 0.5) * SCALE &&
					!(map[mapY][((patrolMax + SCALE) * INV_SCALE) >> 0] & Collider.WALL) &&
					(map[mapY + 1][((patrolMax + SCALE) * INV_SCALE) >> 0] & UP)
				){
					patrolMax += SCALE;
				}
				
			} else if(name & SPIDER){
				patrolMin = collider.y - SCALE * 0.5;
				// a spider only measures downwards, its own tile is the top
				patrolMax = patrolMin = (mapY + 0.5) * SCALE;
				while(
					patrolMax < (map.length - 0.5) * SCALE &&
					!(map[((patrolMax + SCALE) * INV_SCALE) >> 0][mapX] & Collider.WALL) &&
					!(map[((patrolMax + SCALE) * INV_SCALE) >> 0][mapX] & UP)
				){
					patrolMax += SCALE;
				}
				
			} else if(name & COG){
				if(surface & (UP | DOWN)){
					patrolMin = patrolMax = (mapX + 0.5) * SCALE;
					while(
						patrolMin > SCALE * 0.5 &&
						!(map[mapY][((patrolMin - SCALE) * INV_SCALE) >> 0] & Collider.WALL) &&
						(
							(surface == UP && (map[mapY + 1][((patrolMin - SCALE) * INV_SCALE) >> 0] & surface)) ||
							(surface == DOWN && (map[mapY - 1][((patrolMin - SCALE) * INV_SCALE) >> 0] & surface))
						)
					){
						patrolMin -= SCALE;
					}
					while(
						patrolMax < (map[0].length - 0.5) * SCALE &&
						!(map[mapY][((patrolMax + SCALE) * INV_SCALE) >> 0] & Collider.WALL) &&
						(
							(surface == UP && (map[mapY + 1][((patrolMax + SCALE) * INV_SCALE) >> 0] & surface)) ||
							(surface == DOWN && (map[mapY - 1][((patrolMax + SCALE) * INV_SCALE) >> 0] & surface))
						)
					){
						patrolMax += SCALE;
					}
				} else if(surface & (RIGHT | LEFT)){
					patrolMin = patrolMax = (mapY + 0.5) * SCALE;
					while(
						patrolMin > SCALE * 0.5 &&
						!(map[((patrolMin - SCALE) * INV_SCALE) >> 0][mapX] & Collider.WALL) &&
						(
							(surface == LEFT && (map[((patrolMin - SCALE) * INV_SCALE) >> 0][mapX + 1] & surface)) ||
							(surface == RIGHT && (map[((patrolMin - SCALE) * INV_SCALE) >> 0][mapX - 1] & surface))
						)
					){
						patrolMin -= SCALE;
					}
					while(
						patrolMax < (map[0].length - 0.5) * SCALE &&
						!(map[((patrolMax + SCALE) * INV_SCALE) >> 0][mapX] & Collider.WALL) &&
						(
							(surface == LEFT && (map[((patrolMax + SCALE) * INV_SCALE) >> 0][mapX + 1] & surface)) ||
							(surface == RIGHT && (map[((patrolMax + SCALE) * INV_SCALE) >> 0][mapX - 1] & surface))
						)
					){
						patrolMax += SCALE;
					}
				}
				
			}
			patrolAreaSet = true;
		}
		
		/* Places the gfx on the collider and turns it, then draws a spider's thread */
		override public function render():void{
			
			var mc:MovieClip = gfx as MovieClip;
			
			if(name & COG){
				gfx.x = (collider.x + collider.width * 0.5 + 0.5) >> 0;
				gfx.y = (collider.y + collider.width * 0.5 + 0.5) >> 0;
				// sink the cog halfway into the wall
				if(surface == DOWN) gfx.y -= 4;
				else if(surface == UP) gfx.y += 4;
				else if(surface == RIGHT) gfx.x -= 4;
				else if(surface == LEFT) gfx.x += 4;
				
			} else if(name & RAT){
				gfx.x = (collider.x + collider.width * 0.5) >> 0;
				gfx.y = (collider.y + collider.height + 0.5) >> 0;
				if ((dir & LEFT) && gfx.scaleX != 1) gfx.scaleX = 1;
				else if ((dir & RIGHT) && gfx.scaleX != -1) gfx.scaleX = -1;
				
			} else if(name & SPIDER){
				gfx.x = (collider.x + collider.width * 0.5) >> 0;
				gfx.y = (collider.y + collider.height * 0.5) >> 0;
				if(dir & DOWN){
					mc.gotoAndStop("down");
				} else {
					mc.gotoAndStop("up");
				}
				
			} else if(name & BAT){
				gfx.x = (collider.x + collider.width * 0.5) >> 0;
				gfx.y = (collider.y + 0.5) >> 0;
				
			}
			if(name & SPIDER){
				mc.graphics.clear();
				mc.graphics.beginFill((name & COG) ? 0x0 : 0xFFFFFF, 0.5);
				mc.graphics.drawRect(0, topOfThreadY - collider.y, 1, collider.y - topOfThreadY);
				mc.graphics.endFill();
			}
			super.render();
		}
	}

}