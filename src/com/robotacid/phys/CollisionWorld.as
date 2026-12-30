package com.robotacid.phys{
	import flash.display.Graphics;
	import flash.geom.Rectangle;
	
	/**
	 * Management object for platformer collisions - this makes installing a physics engine as simple as dragging
	 * and dropping com.robotacid.phys
	 *
	 * Game makes a new one for each level and calls main() once a frame, before any of the entities. There
	 * are two kinds of obstacle: "map" (tiles that don't move) and "colliders" (everything that does).
	 * All positions and sizes are in pixels, unless they are named mapX or mapY.
	 *
	 * To put something in the world make a Collider and hand it to restoreCollider().
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class CollisionWorld{
		
		// pixels per tile
		public var scale:Number;
		public var invScale:Number;
		// the area of the map in pixels, colliders are kept inside of it
		public var bounds:Rectangle;
		public var colliders:Vector.<Collider>;
		public var forces:Vector.<Force>;
		// [row][column] of Collider property bits for each tile. Game replaces the empty one made here
		public var map:Vector.<Vector.<int>>;
		// size of the map in tiles
		public var width:int;
		public var height:int;
		
		private var i:int;
		
		// set this to have every collider drawn each frame
		public var debug:Graphics;
		
		
		/* Beyond a certain point, floating point math starts to fail because binary can't represent it.
		 * This causes errors in testing areas for Colliders - so we ignore values beyond a number of digits */
		public static const INTERVAL_TOLERANCE:Number = 0.00000001;
		
		/* Makes an empty world. width and height are in tiles, scale is pixels per tile */
		public function CollisionWorld(width:int, height:int, scale:Number){
			this.width = width;
			this.height = height;
			this.scale = scale;
			this.invScale = 1.0 / scale;
			map = new Vector.<Vector.<int>>();
			var r:int, c:int;
			for(r = 0; r < height; r++){
				map[r] = new Vector.<int>();
				for(c = 0; c < width; c++){
					map[r][c] = 0;
				}
			}
			bounds = new Rectangle(0, 0, width * scale, height * scale);
			colliders = new Vector.<Collider>();
			forces = new Vector.<Force>();
		}
		
		/* Moves everything one frame. The order matters:
		 *
		 * 1. Forces push their colliders
		 * 2. pressure and contacts are wiped, including those that the forces just made
		 * 3. Colliders that are awake move, in list order. Each records what it touched
		 * 4. Crushed colliders are destroyed
		 *
		 * pressure and contacts then stay readable until the next call, which is what the entities and Brains
		 * use, as they run after this */
		public function main():void{
			var collider:Collider, force:Force;
			for(i = forces.length - 1; i > -1; i--){
				force = forces[i];
				if(force.active) force.main();
				else forces.splice(i, 1);
			}
			for(i = 0; i < colliders.length; i++){
				collider = colliders[i];
				collider.pressure = 0;
				collider.upContact = collider.rightContact = collider.downContact = collider.leftContact = null;
			}
			for(i = 0; i < colliders.length; i++){
				collider = colliders[i];
				if(collider.awake) collider.main();
			}
			if(debug){
				for(i = 0; i < colliders.length; i++){
					collider = colliders[i];
					collider.draw(debug);
				}
			}
			
			// note: nothing sets crushed at present
			for(i = colliders.length - 1; i > -1; i--){
				collider = colliders[i];
				if(collider.crushed){
					if(Boolean(collider.crushCallback)) collider.crushCallback();
					else removeCollider(collider);
				}
			}
		}
		
		/* Creates a new Collider in the simulation
		 *
		 * properties is set to the SOLID constant value - the compiler is refusing to compile a reference to the property
		 *
		 * Disabled: it throws an Error at once. Create a Collider and use restoreCollider() instead */
		public function addCollider(x:Number, y:Number, width:Number, height:Number, properties:int = 15, ignoreProperties:int = 0, state:int = 0):Collider{
			throw new Error();
			// force the collider to be in the bounds of the map
			if(x < bounds.x) x = bounds.x;
			if(y < bounds.y) y = bounds.y;
			if(x + width > bounds.x + bounds.width) x = (bounds.x + bounds.width) - width;
			if(y + height > bounds.y + bounds.height) y = (bounds.y + bounds.height) - height;
			var collider:Collider = new Collider(x, y, width, height, this, properties, ignoreProperties, state);
			colliders.push(collider);
			
			if(collider.properties & Collider.MISSILE) throw new Error("");
			
			return collider;
		}
		
		/* Removes a position on "map" and divorces any colliders that have adopted the position as a parent
		 * mapX and mapY are in tiles. Without the divorce the colliders would go on standing on thin air */
		public function removeMapPosition(mapX:int, mapY:int):void{
			map[mapY][mapX] = 0;
			var i:int, collider:Collider;
			for(i = 0; i < colliders.length; i++){
				collider = colliders[i];
				// a collider that stands on the map has its own mapCollider as a parent, placed on the tile
				if(collider.mapCollider && collider.parent == collider.mapCollider && collider.mapCollider.x == mapX * scale && collider.mapCollider.y == mapY * scale){
					collider.divorce();
				}
			}
		}
		
		/* Removes a Collider from the simulation
		 * The collider must be in the world: check collider.world first, as indexOf() returning -1 would make
		 * splice() remove the last collider in the list */
		public function removeCollider(collider:Collider):void{
			collider.divorce();
			colliders.splice(colliders.indexOf(collider), 1);
			collider.world = null;
		}
		
		/* Brings a previously removed Collider back into the world, also the way to add a new one
		 * It must not be in the world already, there is no check for that */
		public function restoreCollider(collider:Collider):void{
			colliders.push(collider);
			collider.world = this;
		}
		
		/* Return a Collider that contains the coord x,y (in pixels), null if there is none. Ignores the map */
		public function getColliderAt(x:Number, y:Number):Collider{
			var i:int;
			var collider:Collider;
			for(i = 0; i < colliders.length; i++){
				collider = colliders[i];
				// change priority x tests to y tests for a tall game
				if(x >= collider.x && x < collider.x + collider.width && y >= collider.y && y < collider.y + collider.height){
					return collider;
				}
			}
			return null;
		}
		
		/* Return all the Colliders that touch the rectangle "area", this method ignores the map
		 *
		 * -1 is equivalent to 0xFFFFFFFF, thus "properties" by default returns all objects
		 *
		 * A collider is returned if it has any of the bits in "properties" and none in "ignoreProperties".
		 * "ignore" is one collider to leave out, usually the one asking. Sharing an edge is not touching */
		public function getCollidersIn(area:Rectangle, ignore:Collider = null, properties:int = -1, ignoreProperties:int = 0):Vector.<Collider>{
			var i:int;
			var collider:Collider;
			var result:Vector.<Collider> = new Vector.<Collider>();
			for(i = 0; i < colliders.length; i++){
				
				collider = colliders[i];
				
				// floating point error causes a lot of false positives, so that's
				// why I'm using a tolerance value to ignore those drifting values
				// at the end of the Number datatype
				if(
					collider != ignore &&
					(collider.properties & properties) &&
					!(collider.properties & ignoreProperties) &&
					collider.x + collider.width - INTERVAL_TOLERANCE > area.x &&
					area.x + area.width - INTERVAL_TOLERANCE > collider.x &&
					collider.y + collider.height - INTERVAL_TOLERANCE > area.y &&
					area.y + area.height - INTERVAL_TOLERANCE > collider.y
				){
					result.push(collider);
				}
			}
			return result;
		}
		
		/* Pushes a collider over a number of frames. x and y are the pixels moved in the first frame, the
		 * damping values multiply them after each */
		public function addForce(collider:Collider, x:Number = 0, y:Number = 0, dampingX:Number = 0.5, dampingY:Number = 0.5):Force{
			var force:Force = new Force(collider, x, y, dampingX, dampingY);
			forces.push(force);
			return force;
		}
	}
}