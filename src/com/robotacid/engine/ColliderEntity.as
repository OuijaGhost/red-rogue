package com.robotacid.engine {
	import com.robotacid.phys.Collider;
	import flash.display.DisplayObject;
	import flash.geom.Rectangle;
	
	/**
	 * Base Entity for all objects that use Colliders
	 *
	 * The Collider owns the position (x, y is its top left corner, in pixels) and is moved by the
	 * CollisionWorld. The graphic is placed from the collider when it is rendered. Subclasses override
	 * createCollider() to add their own collision flags.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class ColliderEntity extends Entity {
		
		public var collider:Collider;
		
		public function ColliderEntity(gfx:DisplayObject, addToEntities:Boolean = true) {
			super(gfx, true, addToEntities);
			
		}
		
		/* Initialises the collider for this Entity */
		public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void{
			// x and y are in pixels: the bottom centre of the object when positionByBase is true, otherwise the
			// registration point of the graphic. properties and ignoreProperties are flags from Collider, state is
			// Collider.FALL, STACK, HOVER, ... The collider is not in the world until restoreCollider() is called
			var bounds:Rectangle = gfx.getBounds(gfx);
			if(positionByBase){
				collider = new Collider(x - bounds.width * 0.5, y - bounds.height, bounds.width, bounds.height, Game.SCALE, properties, ignoreProperties, state);
			} else {
				collider = new Collider(x + bounds.left, y + bounds.top, bounds.width, bounds.height, Game.SCALE, properties, ignoreProperties, state);
			}
			// collision code uses this to get from a collider back to its Entity
			collider.userData = this;
			mapX = (collider.x + collider.width * 0.5) * Game.INV_SCALE;
			mapY = (collider.y + collider.height * 0.5) * Game.INV_SCALE;
		}
		
		/* Takes the collider out of the simulation before the object is stored on the map */
		override public function remove():void {
			if(collider.world) collider.world.removeCollider(collider);
			super.remove();
		}
		
	}

}