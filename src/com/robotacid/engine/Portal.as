package com.robotacid.engine {
	import com.robotacid.ai.Brain;
	import com.robotacid.level.Content;
	import com.robotacid.level.Map;
	import com.robotacid.engine.Entity;
	import com.robotacid.gfx.BlitClip;
	import com.robotacid.phys.Collider;
	import com.robotacid.ui.MinimapFX;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	import flash.display.MovieClip;
	import flash.display.Shape;
	import flash.geom.Matrix;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	
	/**
	 * A gateway for Characters to enter or exit the level
	 *
	 * Covers the stairs as well as magic portals. A Portal knows where it leads (targetLevel, targetType)
	 * but does not change the level itself. The player leaves like this:
	 *
	 * - Player.main() finds a Portal it overlaps and keeps it as portalContact
	 * - pressing down opens a dialog, on yes the player walks into the portal in the EXITING state
	 * - at the end of the walk Player.main() starts a transition that calls Game.setLevel() with the
	 *   target, or Game.epilogueInit() for an ENDING portal
	 * - while the new level is built, the portal that leads back to the old level is stored in
	 *   Game.entrance (see Map.isPortalToPreviousLevel()) and the characters walk out of it
	 *
	 * Stairs are created from map ids by MapTileConverter, portals left on a level earlier are rebuilt from
	 * XML by Content, and new ones are opened during play by createPortal(). Awake portals are in
	 * Game.portals, not in Game.entities. Game.portalHash finds a magic portal by its destination
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Portal extends Entity{
		
		public var state:int;
		public var type:int;
		public var seen:Boolean; // already marked on the minimap
		public var targetLevel:int; // dungeon level, or Map.OVERWORLD / Map.UNDERWORLD for an AREA
		public var targetType:int; // Map.MAIN_DUNGEON, Map.ITEM_DUNGEON or Map.AREA
		public var playerPortal:Boolean; // the player may leave through this portal
		public var hashKey:String; // key in Game.portalHash, the same for all portals of one type and destination
		
		public var rect:Rectangle; // area in pixels that counts as standing in the portal, one tile
		
		private var count:int; // frames left of the opening or closing animation
		// copy of the block layer under the portal, put back when it closes. Only set by createPortal()
		private var backgroundBuffer:BitmapData;
		
		private var minimapFX:MinimapFX;
		// for MONSTER and MINION portals: what comes out, frames until the next, how many are left, and the
		// one currently walking out
		private var cloneTemplate:XML;
		private var cloneEntryCount:int;
		private var cloneTotal:int;
		private var clone:Character;
		
		// states
		public static const OPEN:int = 0;
		public static const OPENING:int = 1;
		public static const CLOSING:int = 2;
		
		// types
		public static const STAIRS:int = 0; // permanent, up or down one level
		public static const PORTAL:int = 1; // made by a portal rune, an altar or a sacrifice
		public static const MONSTER:int = 2; // lets out copies of a monster, then closes
		public static const ENDING:int = 3; // the way home at the end of the game
		public static const MINION:int = 4; // lets out MinionClones, then closes
		
		public static const OPEN_CLOSE_DELAY:int = 8; // frames
		public static const SCALE_STEP:Number = 1.0 / OPEN_CLOSE_DELAY;
		public static const GFX_STEP:Number = (SCALE * 0.5) / OPEN_CLOSE_DELAY; // moves the gfx while it is scaled, to keep it centered on the tile
		public static const CLONE_ENTRY_DELAY:int = 8;
		public static const UNDEAD_HEAL_RATE:Number = 0.05; // fraction of total health per frame
		
		/* Pass active = false for a portal that is put in the map to be woken up by MapTileConverter. The caller
		 * has to set mapX, mapY and mapZ */
		public function Portal(gfx:DisplayObject, rect:Rectangle, type:int, targetLevel:int, targetType:int, state:int = OPEN, active:Boolean = true){
			super(gfx, false, false);
			this.type = type;
			this.rect = rect;
			this.targetLevel = targetLevel;
			this.targetType = targetType;
			this.state = state;
			this.active = active;
			playerPortal = type != MONSTER && type != MINION;
			hashKey = "type" + type + "targetLevel" + targetLevel + "targetType" + targetType;
			callMain = true;
			seen = false;
			if(state == OPENING){
				game.soundQueue.add("portalOpen");
				gfx.scaleX = gfx.scaleY = 0;
				gfx.x += SCALE * 0.5;
				gfx.y += SCALE * 0.5;
				count = OPEN_CLOSE_DELAY;
			}
			if(active) game.portals.push(this);
		}
		
		/* Runs the opening and closing animations, sends out clones, and in a portal to the underworld heals the
		 * undead and brings back a lost minion */
		override public function main():void {
			var eraseRect:Rectangle;
			if(state == OPENING){
				if(count){
					count--;
					gfx.scaleX += SCALE_STEP;
					gfx.scaleY += SCALE_STEP;
					gfx.x -= GFX_STEP;
					gfx.y -= GFX_STEP;
					// blockBitmapData is drawn over the portals, so a hole has to be cut for the portal to show
					// erase the background
					eraseRect = new Rectangle((mapX + 0.5) * SCALE - count, (mapY + 0.5) * SCALE - count, count * 2, count * 2);
					renderer.blockBitmapData.fillRect(eraseRect, 0x0);
				} else {
					gfx.scaleX = gfx.scaleY = 1;
					gfx.x = mapX * SCALE;
					gfx.y = mapY * SCALE;
					state = OPEN;
					// erase the background
					eraseRect = new Rectangle(mapX * SCALE, mapY * SCALE, SCALE, SCALE);
				}
			} else if(state == OPEN){
				// if the portal is visible on the map - then make the portal icon on the map visible
				if(!seen && game.lightMap.darkImage.getPixel32(mapX, mapY) != 0xFF000000){
					reveal();
				}
				// shit out clones
				if(type == MONSTER || type == MINION){
					if(cloneEntryCount) cloneEntryCount--;
					// one at a time: wait until the last clone has finished walking out
					else{
						if(clone){
							if(clone.state != Character.ENTERING) clone = null;
						} else {
							if(cloneTotal){
								cloneTotal--;
								if(type == MINION){
									clone = new MinionClone(game.library.getCharacterGfx(Character.SKELETON), (mapX + 0.5) * Game.SCALE, (mapY + 1) * Game.SCALE, Character.SKELETON, Character.MINION, game.random.rangeInt(game.player.level));
								} else if(type == MONSTER){
									clone = Content.XMLToEntity(mapX, mapY, cloneTemplate);
									Brain.monsterCharacters.push(clone);
									// one more thing to deal with before the level counts as cleared
									if(game.map.completionCount){
										game.map.completionCount++;
										game.map.completionTotal++;
									}
								}
								game.entities.push(clone);
								clone.enterLevel(this);
								cloneEntryCount = CLONE_ENTRY_DELAY;
							} else {
								close();
							}
						}
					}
				// heal the undead
				} else if(targetType == Map.AREA && targetLevel == Map.UNDERWORLD){
					if(
						game.player.undead &&
						game.player.health < game.player.totalHealth &&
						game.player.collider.x + game.player.collider.width > rect.x &&
						rect.x + rect.width > game.player.collider.x &&
						game.player.collider.y + game.player.collider.height > rect.y &&
						rect.y + rect.height > game.player.collider.y
					){
						game.player.applyHealth(game.player.totalHealth * UNDEAD_HEAL_RATE);
						renderer.createSparkRect(game.player.collider, 5, 0, -1, game.player.debrisType);
					}
					var character:Character;
					for(var i:int = 0; i < game.entities.length; i++){
						character = game.entities[i] as Character;
						if(
							character &&
							character.undead &&
							character.health < character.totalHealth &&
							character.collider.x + character.collider.width > rect.x &&
							rect.x + rect.width > character.collider.x &&
							character.collider.y + character.collider.height > rect.y &&
							rect.y + rect.height > character.collider.y
						){
							character.applyHealth(character.totalHealth * UNDEAD_HEAL_RATE);
							renderer.createSparkRect(character.collider, 5, 0, -1, character.debrisType);
						}
					}
					// resurrect the minion if dead
					// minionConsumed is set when the minion is gone for good
					if(!game.minion && !UserData.settings.minionConsumed){
						UserData.initMinion();
						var mc:MovieClip = new SkeletonMC();
						game.minion = new Minion(mc, rect.x + rect.width * 0.5, rect.y + rect.height, Character.SKELETON);
						game.entities.push(game.minion);
						game.minion.enterLevel(this);
						game.minion.brain.clear();
						game.minion.addMinimapFeature();
						game.console.print("undead minion returns from underworld");
					}
					
				}
			} else if(state == CLOSING){
				if(count){
					count--;
					gfx.scaleX -= SCALE_STEP;
					gfx.scaleY -= SCALE_STEP;
					gfx.x += GFX_STEP;
					gfx.y += GFX_STEP;
					// put the wall back, then cut the shrinking hole out of it again
					// paint and erase
					if(backgroundBuffer){
						renderer.blockBitmapData.copyPixels(backgroundBuffer, backgroundBuffer.rect, new Point(mapX * SCALE, mapY * SCALE));
						// erase the background
						eraseRect = new Rectangle((mapX + 0.5) * SCALE - count, (mapY + 0.5) * SCALE - count, count * 2, count * 2);
						renderer.blockBitmapData.fillRect(eraseRect, 0x0);
					}
				} else {
					if(backgroundBuffer){
						renderer.blockBitmapData.copyPixels(backgroundBuffer, backgroundBuffer.rect, new Point(mapX * SCALE, mapY * SCALE));
					}
					active = false;
					// a newer portal to the same place may have taken over the key
					if(game.portalHash[hashKey] == this){
						delete game.portalHash[hashKey];
					}
				}
			}
		}
		
		/* Starts the closing animation, main() deactivates the portal at the end of it. It is taken out of the
		 * map straight away so that it is not saved with the level */
		public function close():void{
			game.mapTileManager.removeTile(this, mapX, mapY, mapZ);
			if(minimapFX) minimapFX.active = false;
			free = false;
			state = CLOSING;
			count = OPEN_CLOSE_DELAY;
			game.soundQueue.add("portalClose");
		}
		
		/* Creates the appropriate minimap feature for the portal */
		public function reveal():void{
			seen = true;
			var blit:BlitClip, item:MinimapFX;
			if(type == STAIRS){
				if(targetLevel < game.map.level) {
					blit = renderer.stairsUpFeatureBlit;
				} else if(targetLevel > game.map.level){
					blit = renderer.stairsDownFeatureBlit;
				} else {
					// if we are here, something is wrong with the stairs
					blit = renderer.portalFeatureBlit;
				}
				// fetch for an existing minimap feature that may have been created by a map reveal
				for(var i:int = 0; i < game.miniMap.fx.length; i++){
					item = game.miniMap.fx[i];
					if(item.blit == blit){
						minimapFX = item;
						return;
					}
				}
			} else {
				blit = renderer.portalFeatureBlit;
			}
			minimapFX = game.miniMap.addFeature(mapX, mapY, blit, this != game.entrance);
		}
		
		/* Covers the bottom edge of a portal to make it neater in outside areas */
		/* level is Map.OVERWORLD or Map.UNDERWORLD. Requires mapX and mapY to be set */
		public function maskPortalBase(level:int):void{
			var blackOut:Shape = new Shape();
			var bitmap:Bitmap;
			if(level == Map.OVERWORLD) bitmap = new game.library.OverworldB();
			else if(level == Map.UNDERWORLD) bitmap = new game.library.UnderworldB();
			blackOut.graphics.beginBitmapFill(bitmap.bitmapData, new Matrix(1, 0, 0, 1, -mapX * Game.SCALE, -mapY * Game.SCALE), false);
			blackOut.graphics.drawRect(-8, 16, 32, 8);
			blackOut.graphics.endFill();
			(gfx as MovieClip).addChild(blackOut);
		}
		
		/* Creates the type of monster that will pour out of the portal
		 *
		 * Must be called on every MONSTER and MINION portal, without it nothing comes out and it closes at once.
		 * Leave out xml for a MINION portal, it always creates skeletons. The xml given is modified */
		public function setCloneTemplate(xml:XML = null):void{
			if(xml){
				cloneTemplate = xml;
				cloneTemplate.@characterNum = -1;
				// strip the monster of items - this is not an item farm
				delete cloneTemplate.item;
			}
			// deeper zones let more out
			cloneTotal = 1 + game.map.zone;
			cloneEntryCount = CLONE_ENTRY_DELAY;
		}
		
		/* Scrolled out of the window: leave the active list and go back to the map */
		override public function remove():void {
			game.portals.splice(game.portals.indexOf(this), 1);
			super.remove();
		}
		
		/* What Content saves to rebuild the portal when the level is visited again */
		override public function toXML():XML {
			return <portal type={type} targetLevel={targetLevel} targetType={targetType} />;
		}
		
		/* Used by Map to create a way back to the main dungeon from an item portal */
		public static function getItemReturnPortalXML():XML{
			return <portal type={PORTAL} targetLevel={Player.previousLevel} targetType={Player.previousMapType} />;
		}
		
		/* Generates a portal within a level - only one portal between each area is allowed in the game
		 *
		 * mapX and mapY are the tile wanted, it may be moved to reach a floor or to clear the stairs.
		 * targetLevel and targetType are the destination, fromLevel and fromType only pick the arrow shown.
		 * MONSTER and MINION portals need no destination, but call setCloneTemplate() on the result */
		public static function createPortal(type:int, mapX:int, mapY:int, targetLevel:int = 0, targetType:int = 0, fromLevel:int = 0, fromType:int = 0):Portal{
			var i:int, portal:Portal;
			// check that the portal is on a surface - if not cast downwards and put it on one
			while(!(game.world.map[mapY + 1][mapX] & Collider.UP)) mapY++;
			// check we're not obscuring the level stairs.
			// To avoid writing out the logic twice I'm popping an extra iteration in the loop to check the
			// MapTileManager tile position
			for(i = 0; i < game.portals.length + 1; i++){
				if(i < game.portals.length) portal = game.portals[i];
				else portal = game.mapTileManager.mapLayers[Map.ENTITIES][mapY][mapX] as Portal;
				if(portal && portal.type == STAIRS && portal.mapX == mapX && portal.mapY == mapY){
					// there will be a square to the side of the stairs free - that's the level generation logic
					// check there is floor there
					if(game.world.map[mapY + 1][mapX + 1] & Collider.UP){
						mapX++;
					// fuck it - they can jump for the portal, they should have the sense not to put it in front of stairs
					} else {
						mapX--;
					}
					break;
				}
			}
			var rect:Rectangle = new Rectangle(mapX * SCALE, mapY * SCALE, SCALE, SCALE);
			var mc:MovieClip = getPortalGfx(type, mapX, mapY, targetLevel, targetType, fromLevel, fromType);
			portal = new Portal(mc, rect, type, targetLevel, targetType, OPENING);
			// note: the portal is only in Game.portals, not in the active map of the MapTileManager, unless it
			// is sent to the map below
			portal.mapX = mapX;
			portal.mapY = mapY;
			portal.mapZ = Map.ENTITIES;
			portal.backgroundBuffer = new BitmapData(SCALE, SCALE, true, 0x0);
			portal.backgroundBuffer.copyPixels(renderer.blockBitmapData, rect, new Point);
			
			// the portal may have been generated outside of the mapRenderer zone
			// remove() puts it to sleep in the map, where it will open when the player gets near
			if(!game.mapTileManager.intersects(portal.rect)){
				portal.remove();
			}
			
			// only one player portal of a kind per level, existing portals are closed
			if(type != MONSTER){
				if(game.portalHash[portal.hashKey]){
					game.portalHash[portal.hashKey].close();
				} else {
					// the portal may be on another level, clear this portal type from the content manager
					game.content.removePortal(targetLevel, targetType);
				}
				game.portalHash[portal.hashKey] = portal;
			}
			
			// the areas hold a single portal, which must lead back to the last level that opened one to them
			// retarget overworld or underworld portals
			if(targetType == Map.AREA){
				if(targetLevel == Map.OVERWORLD){
					Content.setOverworldPortal(game.map.level, game.map.type);
				} else if(targetLevel == Map.UNDERWORLD){
					Content.setUnderworldPortal(game.map.level, game.map.type);
				}
			}
			
			return portal;
		}
		
		/* Creates the portal graphic, showing a picture of the destination (dest) and an arrow (dir).
		 * from is the level that the portal stands on */
		public static function getPortalGfx(type:int, mapX:int, mapY:int, targetLevel:int, targetType:int, fromLevel:int, fromType:int):MovieClip{
			var mc:MovieClip = new PortalMC;
			mc.x = mapX * SCALE;
			mc.y = mapY * SCALE;
			if(type == MONSTER){
				mc.dest.gotoAndStop("monster");
				mc.dir.visible = false;
			} else if(type == MINION){
				mc.dest.gotoAndStop("underworld");
				mc.dir.visible = false;
			} else if(type == ENDING){
				mc.dest.gotoAndStop("home");
				mc.dir.gotoAndStop("up");
			} else {
				if(targetType == Map.AREA){
					if(targetLevel == Map.OVERWORLD){
						mc.dest.gotoAndStop("overworld");
						mc.dir.gotoAndStop("up");
					} else if(targetLevel == Map.UNDERWORLD){
						mc.dest.gotoAndStop("underworld");
						mc.dir.gotoAndStop("down");
					}
				} else if(targetType == Map.ITEM_DUNGEON){
					mc.dest.gotoAndStop("dungeon");
					mc.dir.gotoAndStop("down");
					
				} else if(targetType == Map.MAIN_DUNGEON){
					mc.dest.gotoAndStop("dungeon");
					if(fromType == Map.AREA){
						if(fromLevel == Map.OVERWORLD) mc.dir.gotoAndStop("down");
						else if(fromLevel == Map.UNDERWORLD) mc.dir.gotoAndStop("up");
						
					} else if(fromType == Map.ITEM_DUNGEON){
						mc.dir.gotoAndStop("up");
					}
				}
			}
			return mc;
		}
		
		/* Returns the report for the console when the player uses a given portal */
		public static function usageMsg(type:int, targetLevel:int, targetType:int):String{
			if(type == Portal.STAIRS){
				if(targetLevel == Map.OVERWORLD){
					return "ascended to overworld";
				} else {
					return (targetLevel > game.map.level ? "descended" : "ascended") + " to level " + targetLevel;
				}
			} else {
				if(targetType == Map.AREA){
					if(targetLevel == Map.OVERWORLD) return "travelled to overworld";
					else if(targetLevel == Map.UNDERWORLD)  return "travelled to underworld";
				} else if(targetType == Map.ITEM_DUNGEON){
					return "travelled to pocket dungeon";
				} else if(targetType == Map.MAIN_DUNGEON){
					return "returned to level " + targetLevel;
				}
			}
			return "went to fuck knows where";
		}
	}

}