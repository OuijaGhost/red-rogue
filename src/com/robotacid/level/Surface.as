package com.robotacid.level {
	import com.robotacid.geom.Pixel;
	import com.robotacid.phys.Collider;
	import flash.display.BitmapData;
	import flash.display.Graphics;
	
	/**
	 * Describes a position on the map that has a supporting surface below it
	 *
	 * The properties value describes the surface being stood on if a Collider is at map position x,y
	 *
	 * MapBitmap.createSurfaces() fills the static lists for each new level. From then on they are the pool
	 * of free places to put things: whoever places an entity calls removeSurface(), so the lists
	 * shrink as the level is populated. There is one set of lists, for the current level only.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Surface extends Pixel {
		
		// surfaces by position, map[y][x], null where there is none or it has been taken
		public static var map:Vector.<Vector.<Surface>>;
		// the same surfaces as a flat list, for random picks
		public static var surfaces:Vector.<Surface>;
		// When a locked gate splits the level, Map.createGates() leaves a picture of it here (1 pixel per tile),
		// with one colour for each side of the gate. Null when there is no locked gate or it has been opened.
		// Pixels that match entranceCol are on the side the player arrives on. Teleports use this to
		// avoid sending the player past the lock
		public static var fragmentationMap:BitmapData;
		public static var entranceCol:uint;
		
		// Collider property flags of the floor (and LADDER if the position itself is on a ladder)
		public var properties:int;
		// null in tunnels
		public var room:Room;
		// on the entrance side of the locked gate - a legal place for its key. Only set when there is such a gate
		public var nearEntrance:Boolean;
		
		public function Surface(x:int = 0, y:int = 0, properties:int = 0) {
			super(x, y);
			this.properties = properties;
			nearEntrance = false;
		}
		
		/* Empties the lists and sizes them for a new level (in tiles). Must be called before any surface is added */
		public static function initMap(width:int, height:int):void{
			var r:int, c:int, i:int;
			map = new Vector.<Vector.<Surface>>();
			for(r = 0; r < height; r++){
				map.push(new Vector.<Surface>());
				for(c = 0; c < width; c++){
					map[r].push(null);
				}
			}
			surfaces = new Vector.<Surface>();
			fragmentationMap = null;
			entranceCol = 0x0;
		}
		
		/* Takes a position out of the map, the flat list and its room, marking it as occupied.
		 * Safe to call where there is no surface */
		public static function removeSurface(x:int, y:int):void{
			if(map[y][x]){
				var n:int;
				var surface:Surface = map[y][x];
				map[y][x] = null;
				n = surfaces.indexOf(surface);
				if(n > -1) surfaces.splice(n, 1);
				if(surface.room){
					n = surface.room.surfaces.indexOf(surface);
					if(n > -1) surface.room.surfaces.splice(n, 1);
				}
			}
		}
		
		/* Not implemented, nothing calls it */
		public static function getClosestSurface(x:int, y:int):Surface{
			return null;
		}
		
		/* Diagnositic illustration of the AI graph for the map */
		public static function draw(gfx:Graphics, scale:Number, topLeft:Pixel, bottomRight:Pixel):void{
			var r:int, c:int, i:int, surface:Surface;
			for(r = topLeft.y; r <= bottomRight.y; r++){
				for(c = topLeft.x; c <= bottomRight.x; c++){
					if(map[r][c]){
						surface = map[r][c];
						gfx.moveTo(surface.x * scale, (surface.y + 1) * scale);
						gfx.lineTo((surface.x + 1) * scale, (surface.y + 1) * scale);
						
						if(surface.properties == (Collider.SOLID | Collider.WALL)){
							gfx.moveTo(surface.x * scale, 2 + (surface.y + 1) * scale);
							gfx.lineTo((surface.x + 1) * scale, 2 + (surface.y + 1) * scale);
						}
						
						if(surface.room){
							gfx.moveTo(surface.x * scale, 2 + (surface.y + 1) * scale);
							gfx.lineTo(surface.room.x * scale, surface.room.y * scale);
						}
					}
				}
			}
		}
		
	}

}