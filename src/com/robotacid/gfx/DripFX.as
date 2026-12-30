package com.robotacid.gfx {
	import com.robotacid.phys.Cast;
	import com.robotacid.phys.Collider;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	
	/**
	 * An FX that drips down colliders and walls
	 *
	 * Runs down the rect it was made on, falls from the bottom of it, then slides along the floor it lands
	 * on until its time is up and it leaves a fading print. Made by Renderer.createDrips().
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class DripFX extends FX {
		
		// what it is running down. Usually a Collider, so the drip moves with it. null once it has dropped off
		public var rect:Rectangle;
		public var print:BlitRect;
		public var mapX:int;
		public var mapY:int;
		
		// true while on the rect or a floor, false while falling
		private var surface:Boolean;
		// position within the rect
		private var offsetX:Number;
		private var offsetY:Number;
		// y on the last frame, the speed of the fall is the distance from it
		private var py:Number;
		// frames left to live, only counts down while on a surface
		private var count:int;
		private var slideDir:int;
		private var speed:Number;
		
		private static var tempY:Number;
		private static var cast:Cast;
		
		// note: Game leaves LEDGE out of this, so drips land on ledges though debris does not
		public static var IGNORE_PROPERTIES:int;// this is set in Game to Collider.CHARACTER | Collider.LEDGE | Collider.LADDER | Collider.HEAD | Collider.CORPSE
		// you can't set a constant using math with other constants
		public static const DELAY:int = 30;
		
		public function DripFX(x:Number, y:Number, blit:BlitRect, bitmapData:BitmapData, bitmap:DisplayObject, print:BlitRect, rect:Rectangle = null) {
			super(x, y, blit, bitmapData, bitmap, null, 0, true);
			this.rect = rect;
			this.print = print;
			count = DELAY + game.random.range(DELAY);
			speed = 0.05 + game.random.value();
			py = y;
			if(rect){
				offsetX = x - rect.x;
				offsetY = y - rect.y;
				surface = true;
			} else {
				surface = false;
			}
		}
		
		/* Sets this up as if new, see FX.recycle() */
		public function recycleDrip(x:Number, y:Number, blit:BlitRect, bitmapData:BitmapData, bitmap:DisplayObject, print:BlitRect, rect:Rectangle = null):void {
			recycle(x, y, blit, bitmapData, bitmap, null, 0, true);
			this.rect = rect;
			this.print = print;
			count = DELAY + game.random.range(DELAY);
			speed = 0.05 + game.random.value();
			py = y;
			if(rect){
				offsetX = x - rect.x;
				offsetY = y - rect.y;
				surface = true;
			} else {
				surface = false;
			}
		}
	
		/* Runs down, slides or falls, then draws */
		override public function main():void{
			
			if(surface){
				// drip down rect
				if(rect){
					offsetY += speed;
					x = rect.x + offsetX;
					y = rect.y + offsetY;
					if(offsetY > rect.height - 1){
						surface = false;
						y = py = rect.y + rect.height - 1;
						rect = null;
					}
				
				// slide along map surfaces
				} else {
					x += speed * slideDir;
					mapX = x * Game.INV_SCALE;
					mapY = y * Game.INV_SCALE;
					// turn back at a wall, and drop off if there is no floor in the tile below
					if(game.world.map[mapY][mapX] & (Collider.LEFT | Collider.RIGHT)){
						x -= speed * slideDir;
						slideDir = -slideDir;
					} else {
						if(!(game.world.map[mapY + 1][mapX] & Collider.UP)){
							surface = false;
							py = y;
						}
					}
				}
				if(count) count--;
				else {
					active = false;
					printFade();
				}
			
			// if there is no surface to drip down, behave like a simplified DebrisFX
			} else {
				// inlined verlet routine
				tempY = y;
				y += (y-py)+1.0;
				py = tempY;
				
				mapX = x * Game.INV_SCALE;
				mapY = y * Game.INV_SCALE;
				// react to scenery
				// off scroller?
				if(!game.mapTileManager.contains(x, y)){
					active = false;
					return;
				}
				// block collision
				if(!(game.world.map[mapY][mapX] & IGNORE_PROPERTIES)){
					// resolve and set to a map surface
					// look down from here for a floor, over the tiles it covers in this frame
					cast = Cast.vert(x, y, 1, 1 + ((y - py) * Game.INV_SCALE), IGNORE_PROPERTIES, game.world);
					if(cast && cast.collider){
						y = cast.collider.y - 1;
						surface = true;
						slideDir = game.random.coinFlip() ? -1 : 1;
					}
				}
			}
			// render
			super.main();
		}
		
		/* Leaves the print. It joins the fx list on a later pass, as that list is being walked now */
		public function printFade():void{
			renderer.addFX(x, y, print, null, 0, true);
		}
		
	}

}