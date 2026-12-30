package com.robotacid.gfx {
	import com.robotacid.gfx.BlitRect;
	import flash.display.BitmapData;
	
	/**
	 * A hacky method for fading squares of colour
	 *
	 * Draws each step of the fade in advance as a frame, from solid to nearly clear, so that playing it as
	 * an FX makes a particle die away.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class FadingBlitRect extends BlitRect{
		
		public var frames:Array;
		
		/* totalFrames is how many frames the fade takes. col should have a full alpha of 0xFF */
		public function FadingBlitRect(dx:int = 0, dy:int = 0, width:int = 1, height:int = 1, totalFrames:int = 1, col:uint = 0xFF000000) {
			super(dx, dy, width, height, col);
			frames = [];
			this.totalFrames = totalFrames;
			var step:int = 255 / totalFrames;
			for(var i:int = 0; i < totalFrames; i++) {
				// 0x01000000 is one step of alpha
				frames[i] = new BitmapData(width, height, true, col - 0x01000000 * i * step);
			}
		}
		
		override public function render(destination:BitmapData, frame:int = 0):void {
			p.x = x + dx;
			p.y = y + dy;
			destination.copyPixels(frames[frame], rect, p, null, null, true);
		}
		
	}

}