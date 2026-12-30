package com.robotacid.gfx {
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	import flash.geom.Point;
	
	/**
	* Self managing BlitClip wrapper
	* Accounts for Blit being projected onto tracking the viewport and
	* self terminates after animation is complete
	*
	* Made by Renderer.addFX() and kept in Renderer.fx, which calls main() on each every frame and drops
	* those that are no longer active. As a Point its own x and y are its position, in level pixels.
	*
	* @author Aaron Steed, robotacid.com
	*/
	public class FX extends Point{
		
		public static var game:Game;
		public static var renderer:Renderer;
		
		public var blit:BlitRect;
		// the frame to draw next, below 0 while waiting out a delay
		public var frame:int;
		public var active:Boolean;
		// bitmapData is what is drawn on, bitmap is where that is in the level (see Renderer)
		public var bitmap:DisplayObject;
		public var bitmapData:BitmapData;
		// added to the position each frame, or null to stay still
		public var dir:Point;
		public var looped:Boolean;
		
		public function FX(x:Number, y:Number, blit:BlitRect, bitmapData:BitmapData, bitmap:DisplayObject, dir:Point = null, delay:int = 0, looped:Boolean = false) {
			super(x, y);
			this.blit = blit;
			this.bitmapData = bitmapData;
			this.bitmap = bitmap;
			this.dir = dir;
			this.looped = looped;
			frame = 0 - delay;
			active = true;
		}
		
		/* Sets this up as if new, to use an old object again instead of making one. Takes what the constructor
		 * takes */
		public function recycle(x:Number, y:Number, blit:BlitRect, bitmapData:BitmapData, bitmap:DisplayObject, dir:Point = null, delay:int = 0, looped:Boolean = false):void {
			this.x = x;
			this.y = y;
			this.blit = blit;
			this.bitmapData = bitmapData;
			this.bitmap = bitmap;
			this.dir = dir;
			this.looped = looped;
			frame = 0 - delay;
			active = true;
		}
		
		/* Draws the current frame and moves on. The position moves during a delay too */
		public function main():void {
			if(frame > -1){
				blit.x = ( -bitmap.x) + x;
				blit.y = ( -bitmap.y) + y;
				// just trying to ease the collosal rendering requirements going on
				if(blit.x + blit.dx + blit.width >= 0 &&
					blit.y + blit.dy + blit.height >= 0 &&
					blit.x + blit.dx <= bitmap.width &&
					blit.y + blit.dy <= bitmap.height){
					blit.render(bitmapData, frame++);
				} else {
					frame++;
				}
				if(frame == blit.totalFrames){
					if(looped) frame = 0;
					else active = false;
				}
			} else {
				frame++;
			}
			if(dir){
				x += dir.x;
				y += dir.y;
			}
		}
		
		
	}
	
}