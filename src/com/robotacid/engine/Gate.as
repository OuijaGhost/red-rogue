package com.robotacid.engine {
	import com.robotacid.ai.Brain;
	import com.robotacid.gfx.BlitRect;
	import com.robotacid.gfx.CogRectBlit;
	import com.robotacid.gfx.FadingBlitRect;
	import com.robotacid.level.Map;
	import com.robotacid.engine.Character;
	import com.robotacid.gfx.Renderer;
	import com.robotacid.level.Surface;
	import com.robotacid.phys.Collider;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.MinimapFX;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	import flash.display.MovieClip;
	import flash.display.Sprite;
	import flash.geom.Matrix;
	import flash.geom.Rectangle;
	
	/**
	 * A standing collider that can be raised or destroyed
	 *
	 * It is a Character so that it can be attacked like one, but the only things it does with that are in
	 * applyDamage(). name decides how it opens:
	 *
	 * - RAISE: each hit lifts it a quarter further, after a pause it falls shut
	 * - LOCK: opens for good when hit by a player who carries the key
	 * - PRESSURE: meant for a pressure pad. Map does not place this one yet, only the editor does
	 * - CHAOS: opens and closes on its own
	 *
	 * Placed by Map.createGates(). A gate that is shut and is not CHAOS needs no updates, callMain is off
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Gate extends Character{
		
		private var minimapFeature:MinimapFX;
		private var openY:Number; // collider.y when fully open, one tile above the closed position
		private var raiseHits:int; // hits taken by a RAISE gate since it last closed
		private var holdCount:int; // frames until it moves again
		private var fleeRect:Rectangle; // the doorway, characters in it run when the gate closes
		// the two cogs above the gate: distance from the center in pixels, animation frame
		private var cogDisplacement:int;
		private var cogFrame:int;
		
		public var gateState:int;
		
		private var i:Number;
		
		private static var dist:Number; // from openY down to the gate, 0 is open, SCALE is closed
		
		// gate states
		public static const OPEN:int = 1;
		public static const OPENING:int = 2;
		public static const CLOSED:int = 3;
		public static const CLOSING:int = 4;
		public static const RETIRING:int = 5; // a LOCK gate putting its cogs away before it falls apart
		
		// names
		public static const RAISE:int = 0;
		public static const LOCK:int = 1;
		public static const PRESSURE:int = 2;
		public static const CHAOS:int = 3;
		
		public static const HIT_SOUNDS:Array = ["stoneHit1", "stoneHit2", "stoneHit3", "stoneHit4"];
		public static const DEATH_SOUNDS:Array = ["stoneDeath1", "stoneDeath2", "stoneDeath3", "stoneDeath4"];
		public static const PRY_SOUNDS:Array = ["gatePry1", "gatePry2", "gatePry3", "gatePry4"];
		
		public static const SPEED:Number = 2; // pixels per frame
		public static const RAISE_HIT_TOTAL:int = 4;
		public static const RAISE_STEP:Number = SCALE / RAISE_HIT_TOTAL; // pixels lifted per hit
		public static const HOLD_DELAY:int = 30; // frames
		public static const STOMP_DAMAGE_RATIO:Number = 1 / 10; // of the total health of whoever it lands on
		
		/* x and y are the top left of the tile in pixels, name is one of the kinds above. The caller has to set
		 * mapX, mapY and mapZ */
		public function Gate(x:Number, y:Number, name:int) {
			
			if(name == RAISE) gfx = new RaiseGateMC();
			else if(name == LOCK) gfx = new LockGateMC();
			else if(name == PRESSURE) gfx = new PressureGateMC();
			else if(name == CHAOS) gfx = new ChaosGateMC();
			gfx.x = x;
			gfx.y = y;
			super(gfx, x, y, name, GATE, 0, false);
			
			gateState = CLOSED;
			openY = y - SCALE;
			fleeRect = new Rectangle(x, y, SCALE, SCALE);
			
			defence = 0;
			callMain = false;
			if(name == CHAOS){
				callMain = true;
				holdCount = HOLD_DELAY;
				
			}
			debrisType = Renderer.STONE;
			free = false;
			addToEntities = true;
		}
		
		/* Exactly one tile, whatever the graphic. Ignores properties, ignoreProperties and state */
		override public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void {
			collider = new Collider(x, y, Game.SCALE, Game.SCALE, Game.SCALE, Collider.CHARACTER | Collider.SOLID | Collider.GATE, Collider.CORPSE | Collider.ITEM | Collider.WALL | Collider.CHAOS | Collider.GATE | Collider.HORROR, Collider.HOVER);
			collider.userData = this;
			// can't be pushed and does not slow down
			collider.pushDamping = 0;
			collider.dampingX = collider.dampingY = 1;
			collider.stackable = false;
			mapX = x * INV_SCALE;
			mapY = y * INV_SCALE;
		}
		
		/* Runs the gate states. The velocity set here is applied by the next physics step */
		override public function main():void {
			
			dist = collider.y - openY;
			if(gateState == OPENING){
				// don't overshoot
				collider.vy = dist < SPEED ? -dist : -SPEED;
				if(name == RAISE){
					if(dist <= ((RAISE_HIT_TOTAL - raiseHits) * RAISE_STEP) + Collider.MOVEMENT_TOLERANCE){
						holdCount = HOLD_DELAY + HOLD_DELAY * 0.5;
						gateState = OPEN;
						collider.vy = 0;
					}
				} else if(dist < Collider.MOVEMENT_TOLERANCE){
					collider.vy = 0;
					game.createDistSound(mapX, mapY, "chaosWallStop");
					renderer.shake(0, -2);
					gateState = OPEN;
					if(name == CHAOS){
						holdCount = HOLD_DELAY * 2 + game.random.range(HOLD_DELAY * 2);
					} else if(name == LOCK){
						gateState = RETIRING;
					}
				}
				
			} else if(gateState == OPEN){
				if(name == RAISE || name == CHAOS){
					holdCount--;
					if(holdCount <= 0){
						gateState = CLOSING;
						raiseHits = 0;
						collider.awake = Collider.AWAKE_DELAY;
						game.createDistSound(mapX, mapY, "gateShut");
					}
				}
				
			} else if(gateState == CLOSING){
				collider.vy = SCALE-dist < speed ? SCALE-dist : SPEED;
				// get all characters with brains to get out of the way
				var character:Character;
				var colliders:Vector.<Collider> = game.world.getCollidersIn(fleeRect, collider, Collider.CHARACTER, Collider.GATE | Collider.STONE);
				for(i = 0; i < colliders.length; i++){
					character = colliders[i].userData as Character;
					if(character && character.brain) character.brain.flee(this);
				}
				// landed on something: hurt it and go up again
				if(collider.pressure & DOWN){
					game.createDistSound(mapX, mapY, "thud");
					if(collider.downContact){
						character = collider.downContact.userData as Character;
						if(character){
							character.applyDamage(character.totalHealth * STOMP_DAMAGE_RATIO, "gate", 0, false, this);
						}
					}
					if(name == RAISE) raiseHits = RAISE_HIT_TOTAL;
					gateState = OPENING;
					collider.vy = 0;
					
				} else if(dist >= SCALE - Collider.MOVEMENT_TOLERANCE){
					gateState = CLOSED;
					collider.vy = 0;
					game.createDistSound(mapX, mapY, "chaosWallStop");
					if(name == CHAOS){
						holdCount = HOLD_DELAY * 2 + game.random.range(HOLD_DELAY * 2);
					} else {
						callMain = false;
					}
				}
				
			} else if(gateState == CLOSED){
				// only CHAOS should be getting here
				holdCount--;
				if(holdCount <= 0){
					gateState = OPENING;
					collider.awake = Collider.AWAKE_DELAY;
					game.createDistSound(mapX, mapY, "gateOpen");
				}
				
			} else if(gateState == RETIRING){
				if(cogDisplacement <= 0){
					if(name == LOCK){
						// Surface.fragmentationMap is no longer necessary - delete it
						// the map of areas cut off by the lock
						Surface.fragmentationMap = null;
						death();
					}
				}
			}
			//Game.debug.drawRect(collider.x, collider.y, collider.width, collider.height);
		}
		
		/* A gate has no health, being hit only tries to open it. The first hit also marks it on the minimap */
		override public function applyDamage(n:Number, source:String, knockback:Number = 0, critical:Boolean = false, aggressor:Character = null, defaultSound:Boolean = true):void {
			var mc:MovieClip = gfx as MovieClip;
			
			if(name == RAISE){
				if(raiseHits < RAISE_HIT_TOTAL){
					raiseHits++;
					game.createDistSound(mapX, mapY, "gatePry", PRY_SOUNDS);
				}
				open();
				
			} else if(name == LOCK){
				if(gateState == CLOSED){
					renderer.createSparkRect(collider, 20, 0, -1);
					if(aggressor == game.player){
						if(game.player.keyItem){
							open();
							game.player.setKeyItem(false);
							game.console.print("unlocked gate");
							game.soundQueue.add("gateUnlock");
						} else {
							game.console.print("find a key");
						}
					}
				}
				
			} else if(name == PRESSURE){
				if(gateState == CLOSED){
					renderer.createSparkRect(collider, 20, 0, -1);
					if(aggressor == game.player) game.console.print("find a pressure pad");
				}
				
			} else if(name == CHAOS){
				if(aggressor == game.player) game.console.print("?");
			}
			game.soundQueue.addRandom("gateHit", HIT_SOUNDS);
			
			if(!minimapFeature){
				minimapFeature = game.miniMap.addFeature(mapX, mapY, renderer.gateFeatureBlit, true);
			} else return;
		}
		
		/* Just in case */
		override public function applyStun(delay:Number):void {
			return;
		}
		override public function applyWeaponEffects(item:Item):void {
			return;
		}
		
		/* Starts to raise the gate. A RAISE gate stops at the height for its number of hits */
		public function open():void{
			if(!callMain){
				callMain = true;
				if(gateState == CLOSED || gateState == CLOSING || gateState == OPEN){
					collider.vy = 0;
					if(name != RAISE) game.createDistSound(mapX, mapY, "gateOpen");
				}
			}
			collider.awake = Collider.AWAKE_DELAY;
			holdCount = 0;
			gateState = OPENING;
		}
		
		/* Called to destroy a gate */
		override public function death(cause:String = "crushing", decapitation:Boolean = false, aggressor:Character = null):void {
			if(!active) return;
			active = false;
			renderer.shake(0, 3);
			game.mapTileManager.removeTile(this, mapX, mapY, mapZ);
			if(minimapFeature) {
				minimapFeature.active = false;
				minimapFeature = null;
			}
			collider.world.removeCollider(collider);
			if(minimapFeature) {
				minimapFeature.active = false;
				minimapFeature = null;
			}
			renderer.createDebrisRect(collider, 0, 50, debrisType);
		}
		
		/* Called to make this object visible */
		override public function render():void{
			// spawn small debris when opening and closing
			if(collider.vy){
				var blit:BlitRect;
				var print:FadingBlitRect;
				if(game.random.coinFlip()){
					blit = renderer.smallDebrisBlits[Renderer.STONE];
					print = renderer.smallFadeBlits[Renderer.STONE];
				} else {
					blit = renderer.bigDebrisBlits[Renderer.STONE];
					print = renderer.bigFadeBlits[Renderer.STONE];
				}
				renderer.addDebris(collider.x + game.random.range(collider.width), 1 + mapY * SCALE, blit, 0, game.random.range(3), print, true);
			}
			gfx.x = (collider.x + 0.5) >> 0;
			gfx.y = (collider.y + 0.5) >> 0;
			matrix = gfx.transform.matrix;
			matrix.tx -= renderer.bitmap.x;
			matrix.ty -= renderer.bitmap.y;
			renderer.bitmapData.draw(gfx, matrix, gfx.transform.colorTransform);
			if(gateState == OPENING || gateState == OPEN){
				if(cogDisplacement < SCALE * 0.5){
					cogDisplacement++;
				}
				renderer.cogRectBlit.dirs[CogRectBlit.BOTTOM_RIGHT] = 1;
				renderer.cogRectBlit.dirs[CogRectBlit.BOTTOM_LEFT] = -1;
			} else if(gateState == CLOSED || gateState == CLOSING || gateState == RETIRING){
				if(cogDisplacement > 0){
					cogDisplacement--;
				}
				// the cogs turn the other way when it goes down
				renderer.cogRectBlit.dirs[CogRectBlit.BOTTOM_RIGHT] = -1;
				renderer.cogRectBlit.dirs[CogRectBlit.BOTTOM_LEFT] = 1;
			}
			if(cogDisplacement > 0){
				if(gateState == OPENING || gateState == CLOSING){
					cogFrame++;
					if(cogFrame >= renderer.cogRectBlit.totalFrames) cogFrame = 0;
				}
				
				// cogRectBlit is shared with the chaos walls, so all of its settings are given. Only the bottom
				// two of the four cogs show
				renderer.cogRectBlit.allVisible = false;
				renderer.cogRectBlit.visibles[CogRectBlit.TOP_LEFT] = false;
				renderer.cogRectBlit.visibles[CogRectBlit.TOP_RIGHT] = false;
				renderer.cogRectBlit.visibles[CogRectBlit.BOTTOM_LEFT] = true;
				renderer.cogRectBlit.visibles[CogRectBlit.BOTTOM_RIGHT] = true;
				renderer.cogRectBlit.displacement = cogDisplacement;
				renderer.cogRectBlit.x = -renderer.bitmap.x + collider.x + SCALE * 0.5;
				renderer.cogRectBlit.y = -renderer.bitmap.y + openY + SCALE * 0.5;
				renderer.cogRectBlit.render(renderer.bitmapData, cogFrame);
			}
		}
		
	}

}