package com.robotacid.gfx {
	import com.robotacid.phys.Cast;
	import com.robotacid.phys.Collider;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	
	/**
	* An FX object that falls off screen
	*
	* A particle with gravity that dies when it hits the level, and may leave a mark there. Made by
	* Renderer.addDebris().
	*
	* @author Aaron Steed, robotacid.com
	*/
	public class DebrisFX extends FX{
		
		// tile it is in
		public var mapX:int, mapY:int;
		// dx, dy is the direction of travel, only worked out when it hits something. px, py is the position
		// on the last frame: the speed is the distance between the two
		public var dx:Number, dy:Number;
		public var px:Number;
		public var py:Number;
		// print is a blit to leave behind on what it hits, or null. smear lets it carry on after hitting a wall
		// or ceiling, leaving a print each frame, until it lands on something. map false turns off collision
		public var print:BlitRect;
		public var smear:Boolean;
		public var map:Boolean;
		
		// temp vars
		private static var tempX:Number;
		private static var tempY:Number;
		private static var cast:Cast;
		
		public static var IGNORE_PROPERTIES:int;// this is set in Game to Collider.CHARACTER | Collider.LEDGE | Collider.LADDER | Collider.HEAD | Collider.CORPSE
		// you can't set a constant using math with other constants
		
		public function DebrisFX(x:Number, y:Number, blit:BlitRect, bitmapData:BitmapData, bitmap:DisplayObject, print:BlitRect = null, smear:Boolean = false, map:Boolean = true) {
			super(x, y, blit, bitmapData, bitmap);
			this.print = print;
			this.smear = smear;
			this.map = map;
			looped = true;
			mapX = x * Game.INV_SCALE;
			mapY = y * Game.INV_SCALE;
			px = x;
			py = y;
		}
		
		/* Sets this up as if new, see FX.recycle() */
		public function recycleDebris(x:Number, y:Number, blit:BlitRect, bitmapData:BitmapData, bitmap:DisplayObject, print:BlitRect = null, smear:Boolean = false, map:Boolean = true):void {
			recycle(x, y, blit, bitmapData, bitmap);
			this.print = print;
			this.smear = smear;
			this.map = map;
			looped = true;
			mapX = x * Game.INV_SCALE;
			mapY = y * Game.INV_SCALE;
			px = x;
			py = y;
		}
		
		/* Moves, checks for a hit, then draws */
		override public function main():void{
			// inlined verlet routine
			tempX = x;
			tempY = y;
			// carry on by the distance last moved, with 0.95 for drag and 1 pixel a frame for gravity
			x += (x-px)*0.95;
			y += (y-py)+1.0;
			px = tempX;
			py = tempY;
			
			if(map){
				mapX = x * Game.INV_SCALE;
				mapY = y * Game.INV_SCALE;
				// react to scenery
				// off scroller?
				if(!game.mapTileManager.contains(x, y)){
					// outside the area of live tiles around the view. This also keeps the map lookup in range
					active = false;
					return;
				}
				// block collision
				if(game.world.map[mapY][mapX] > Collider.EMPTY && !(game.world.map[mapY][mapX] & IGNORE_PROPERTIES)){
					// resolve and kill
					// go back to the point where it touched the surface
					getVector();
					cast = Cast.ray(px, py, dx, dy, game.world, IGNORE_PROPERTIES);
					if(cast){
						x = px + cast.distance * dx;
						y = py + cast.distance * dy;
						if(print) printFade();
						if(!smear || cast.surface == Collider.UP || cast.surface == 0) kill();
						
					} else {
						kill();
					}
				}
			}
			// render
			super.main();
		}
		/* Calculate the normalised vector this particle is travelling on */
		public function getVector():void{
			var length:Number = Math.sqrt((x - px) * (x - px) + (y - py) * (y - py));
			if(length > 0){
				dx = (x - px) / length;
				dy = (y - py) / length;
			} else {
				dx = dy = 0;
			}
		}
		public function kill():void{
			if(!active) return;
			active = false;
		}
		/* Leaves the print. It joins the fx list on a later pass, as that list is being walked now */
		public function printFade():void{
			renderer.addFX(x, y, print, null, 0, true);
		}
		
		/* Gives it a push, in pixels a frame, by moving the last position the other way */
		public function addVelocity(x:Number, y:Number):void{
			px -= x;
			py -= y;
		}
		
		
	}
	
}