package com.robotacid.gfx {
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.Console;
	import com.robotacid.ui.Key;
	import flash.display.MovieClip;
	import flash.display.Sprite;
	import flash.events.Event;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	import flash.ui.Keyboard;
	import flash.ui.Mouse;
	
	/**
	 * Controls the view of the canvas
	 *
	 * Renderer makes one in createRenderLayers(). Each frame it is given a target and main() slides the
	 * canvas part of the way there. Positions kept here are positions of the canvas, so they are the
	 * negative of where the view is in the level: canvas.x = -100 shows the level from x = 100.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class CanvasCamera {
		
		public var renderer:Renderer;
		public var canvas:Sprite;
		// the exact position, canvas.x and y are this in whole pixels with any shake added
		public var canvasX:Number, canvasY:Number;
		public var lastCanvasX:Number, lastCanvasY:Number;
		// the part of the level that may be shown, in pixels. Leaves out undiscovered secret rooms at the sides
		public var mapRect:Rectangle;
		public var targetPos:Point;
		public var vx:Number, vy:Number;
		// frames left before delayedTargetPos becomes the target
		public var count:int;
		public var delayedTargetPos:Point;
		// the fraction of the distance covered in a frame
		public var interpolation:Number;
		
		// the size of the view less the console, kept up to date by Game.resizeView()
		public var viewWidth:Number;
public var viewHeight:Number;
		
		public static const DEFAULT_INTERPOLATION:Number = 0.2;
		// pixels the view may go past the edge of the level, so the interface does not cover what is there
		public static const INTERFACE_BORDER_TOP:Number = 30;
		public static const INTERFACE_BORDER_BOTTOM:Number = 20;
		public static var INTERFACE_BORDER_SIDES:Number = 0;
		
		public static const UP:int = 1;
		public static const RIGHT:int = 2;
		public static const DOWN:int = 4;
		public static const LEFT:int = 8;
		
		public function CanvasCamera(canvas:Sprite, renderer:Renderer) {
			this.canvas = canvas;
			this.renderer = renderer;
			targetPos = new Point();
			count = 0;
			vx = vy = 0;
			interpolation = DEFAULT_INTERPOLATION;
			viewWidth = Game.WIDTH;
			viewHeight = Game.HEIGHT - Console.HEIGHT;
		}
		
		/* This sets where the screen will focus on - the coords are a point on the canvas you want centered on the map */
		public function setTarget(x:Number, y:Number):void{
			
			// center on the point, then hold the view inside the level
			targetPos.x = int( -x + viewWidth * 0.5);
			if(targetPos.x > -(mapRect.x - INTERFACE_BORDER_SIDES)) targetPos.x = -(mapRect.x - INTERFACE_BORDER_SIDES);
			else if(targetPos.x < viewWidth - (mapRect.x + mapRect.width + INTERFACE_BORDER_SIDES)) targetPos.x = viewWidth - (mapRect.x + mapRect.width + INTERFACE_BORDER_SIDES);
			
			targetPos.y = int( -y + viewHeight * 0.5);
			// the top wins: a level shorter than the view hangs from the top of it
			if(targetPos.y < -((mapRect.y + mapRect.height - viewHeight) + INTERFACE_BORDER_BOTTOM)) targetPos.y = -((mapRect.y + mapRect.height - viewHeight) + INTERFACE_BORDER_BOTTOM);
			if(targetPos.y > INTERFACE_BORDER_TOP) targetPos.y = INTERFACE_BORDER_TOP;
		}
		
		/* Set a target to scroll to after a given delay */
		public function setDelayedTarget(x:Number, y:Number, delay:int):void{
			delayedTargetPos = new Point(x, y);
			count = delay;
		}
		
		/* No interpolation - jump straight to the target */
		public function skipPan():void{
			canvas.x = int(targetPos.x);
			canvas.y = int(targetPos.y);
			canvasX = lastCanvasX = canvas.x;
			canvasY = lastCanvasY = canvas.y;
			//back.y = canvas.y;
		}
		
		/* Get a target position to feed back to the Camera later */
		public function getTarget():Point{
			return new Point( -targetPos.x + viewWidth * 0.5, -targetPos.y + viewHeight * 0.5);
		}
		
		/* Called by Renderer.main(), only while the level is running */
		public function main():void {
			
			lastCanvasX = canvasX;
			lastCanvasY = canvasY;
			
			if(count > 0){
				count--;
				if(count <= 0) setTarget(delayedTargetPos.x, delayedTargetPos.y);
			}
			
			// update the canvas position
			vx = (targetPos.x - canvasX) * interpolation;
			vy = (targetPos.y - canvasY) * interpolation;
			
			canvasX += vx;
			canvasY += vy;
			//back.move(vx, vy);
			
			canvas.x = int(canvasX) - renderer.shakeOffset.x;
			canvas.y = int(canvasY) - renderer.shakeOffset.y;
			
			if(interpolation != DEFAULT_INTERPOLATION) interpolation = DEFAULT_INTERPOLATION;
		}
	}
	
}