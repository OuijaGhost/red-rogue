package com.robotacid.engine {
	import com.robotacid.gfx.Renderer;
	import flash.display.DisplayObject;
	import flash.display.DisplayObjectContainer;
	import flash.geom.Matrix;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	
	/**
	 * Base game object
	 *
	 * Everything that lives in a level extends this. Game keeps the live objects in lists (entities, items,
	 * portals, chaosWalls, ...) and calls main() on them once per frame. An object is taken off its list on
	 * the next pass after it sets active to false.
	 *
	 * Objects that scroll out of range are taken out of those lists and stored in the map's entities layer
	 * by remove(). MapTileConverter.convertIndicesToObjects() puts them back when the view returns to them.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Entity {
		
		// set once by Game at start up, shared by every Entity
		public static var game:Game;
		public static var renderer:Renderer;
		
		// the drawable for this object. render() copies it to the renderer's bitmap
		public var gfx:DisplayObject;
		// false marks this object for removal from its list in Game
		public var active:Boolean;
		// true: put on the game.entities list when made, or when brought back from the map
		public var addToEntities:Boolean;
		// false: Game skips the main() of this object
		public var callMain:Boolean;
		
		// what kind of thing this is. Each subclass has its own constants (Character.ORC, Item.SWORD, ...)
		public var name:int;
		// light radius in tiles, 0 for none, and the darkness colour for each tile of distance.
		// Both are maintained by LightMap.setLight(), do not write to them directly
		public var light:int;
		public var lightCols:Vector.<uint>;
		// the map tile number this was created from, when MapTileConverter made it
		public var tileId:String;
		// true: can wander off its starting tile, so the map does not keep a reference to it
		public var free:Boolean = false;
		// position in tiles, mapZ is the map layer. initX and initY are the tile it was created on
		public var mapX:int, mapY:int, mapZ:int;
		public var initX:int, initY:int;
		
		// these are debug tools for differentiating between objects and their instantiation order
		public static var entityCount:int = 0;
		public var entityNum:int;
		
		// scratch object for render()
		public static var matrix:Matrix = new Matrix();
		
		public static const SCALE:Number = Game.SCALE;
		public static const INV_SCALE:Number = Game.INV_SCALE;
		
		public function Entity(gfx:DisplayObject, free:Boolean = false, addToEntities:Boolean = true) {
			this.gfx = gfx;
			this.free = free;
			this.addToEntities = addToEntities;
			active = true;
			callMain = false;
			light = 0;
			entityNum = entityCount++;
			if(addToEntities) game.entities.push(this);
		}
		
		/* Called by Game once per frame while active and callMain are true. Overridden by most subclasses */
		public function main():void{
			
		}
		
		/* Called to make this object visible */
		public function render():void{
			// the map scrolls, so world pixels are shifted by the position of the renderer's bitmap
			matrix = gfx.transform.matrix;
			matrix.tx -= renderer.bitmap.x;
			matrix.ty -= renderer.bitmap.y;
			renderer.bitmapData.draw(gfx, matrix, gfx.transform.colorTransform);
		}
		
		/* Hook for resuming from a pause. Nothing in the game calls it */
		public function unpause():void{
			
		}
		
		/* Remove from play and convert back into a map number.
		 * Free roaming encounters will want to pin themselves in a new locale
		 */
		public function remove():void {
			// it is the object itself that is stored on the map layer, not a number
			if(active){
				active = false;
				// if there is already content on the id map, then we convert that content into an array
				if(game.mapTileManager.mapLayers[mapZ][mapY][mapX]){
					if(game.mapTileManager.mapLayers[mapZ][mapY][mapX] is Array){
						game.mapTileManager.mapLayers[mapZ][mapY][mapX].push(this);
					} else {
						game.mapTileManager.mapLayers[mapZ][mapY][mapX] = [game.mapTileManager.mapLayers[mapZ][mapY][mapX], this];
					}
				} else game.mapTileManager.mapLayers[mapZ][mapY][mapX] = this;
			}
		}
		
		/* The name shown to the player in the console and menus */
		public function nameToString():String{
			return "none";
		}
		
		/* Describes this object for saving. Content.XMLToEntity() turns the result back into an object */
		public function toXML():XML{
			return <entity />;
		}
		
	}

}