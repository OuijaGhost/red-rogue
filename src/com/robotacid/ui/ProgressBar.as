package com.robotacid.ui {
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.Shape;
	import flash.display.Sprite;
	import flash.events.Event;
	import flash.geom.Rectangle;
	
	/**
	 * This is a progress bar for loading, health, experience, etc.
	 *
	 * Set the colours, then call setValue(). A bar made with a glowRatio pulses with glowCol when its
	 * value is at or below that ratio (low health). activate() and deactivate() fade it in and out.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class ProgressBar extends Sprite{
		
		public var active:Boolean; // fading in or shown when true, fading out or hidden when false
		public var bitmap:Bitmap
		public var bitmapData:BitmapData;
		public var glowShape:Shape; // only tells that this bar can glow (null if not), nothing is drawn on it
		public var glowActive:Boolean; // the value is low enough to glow now
		
		public var borderCol:uint = 0xFFFFFFFF; // ARGB, call update() after a change
		public var backCol:uint = 0xFF000000;
		public var barCol:uint = 0xFFFFFFFF;
		
		private var glowCol:uint;
		private var glowRatio:Number; // 0 to 1, 0 for a bar that never glows
		
		private var rect:Rectangle;
		private var barRect:Rectangle;
		private var backRect:Rectangle;
		private var value:Number; // 0 to 1
		
		// alpha of the glow over one pulse. glowCount is the position in it, moved on by Game each frame so
		// that all bars pulse together
		public static var glowTable:Vector.<Number>;
		public static var glowCount:int;
		
		/* Position and size in pixels, border included */
		public function ProgressBar(x:Number, y:Number, width:Number, height:Number, glowRatio:Number = 0, glowCol:uint = 0xFFFFFF) {
			this.x = x;
			this.y = y;
			rect = new Rectangle(0, 0, width, height);
			barRect = new Rectangle(1, 1, width - 2, height - 2);
			backRect = barRect.clone();
			value = 1.0;
			this.glowRatio = glowRatio;
			this.glowCol = glowCol;
			if(glowRatio){
				glowShape = new Shape();
				addChild(glowShape);
				addEventListener(Event.ENTER_FRAME, main, false, 0, true);
			}
			bitmap = new Bitmap(new BitmapData(width, height, true, 0x0));
			bitmapData = bitmap.bitmapData;
			addChild(bitmap);
			active = true;
			update();
		}
		
		/* Shows n out of total and draws the bar. Values outside of 0 to total are cut off */
		public function setValue(n:Number, total:Number):void{
			if(total != 1) value = (1.0 / total) * n;
			else value = n;
			if(value < 0) value = 0;
			if(value > 1) value = 1;
			if(glowShape) glowActive = glowRatio && value <= glowRatio;
			update();
		}
		
		/* Draws the bar. The glow is drawn on the Sprite itself, which is behind the bitmap, so the empty part
		 * of the bar is made see-through to show it */
		public function update():void{
			if(glowShape){
				graphics.clear();
				if(glowActive){
					graphics.beginFill(glowCol, glowTable[glowCount]);
					graphics.drawRect(0, 0, rect.width, rect.height);
				}
			}
			bitmapData.fillRect(rect, borderCol);
			bitmapData.fillRect(backRect, glowActive ? 0x0 : backCol);
			barRect.width = (value * backRect.width) >> 0;
			bitmapData.fillRect(barRect, barCol);
		}
		
		/* Animates the glow and the fading. A bar that can glow listens all the time, others only for a fade */
		private function main(e:Event):void{
			if(glowActive) update();
			if(active){
				if(alpha < 1){
					alpha += 0.1;
					if(alpha >= 1 && glowRatio == 0){
						removeEventListener(Event.ENTER_FRAME, main);
					}
				}
			} else if(!active){
				if(alpha > 0){
					alpha -= 0.1;
					if(alpha <= 0){
						removeEventListener(Event.ENTER_FRAME, main);
					}
				}
			}
		}
		
		/* Fades the bar in */
		public function activate():void{
			active = true;
			if(alpha < 1){
				addEventListener(Event.ENTER_FRAME, main);
			}
		}
		
		/* Fades the bar out */
		public function deactivate():void{
			active = false;
			if(alpha > 0){
				addEventListener(Event.ENTER_FRAME, main);
			}
		}
		
		/* Has to be called before a bar can glow. One pulse is a sine wave in steps of 12 degrees, about a
		 * second at 30 frames per second */
		public static function initGlowTable():void{
			var step:Number = Math.PI / 15;
			glowTable = new Vector.<Number>();
			for(var r:Number = 0; r < Math.PI * 2; r += step){
				glowTable.push(Math.sin(r));
			}
		}
		
	}
	
}