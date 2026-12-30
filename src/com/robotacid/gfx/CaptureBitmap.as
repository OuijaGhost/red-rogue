package com.robotacid.gfx {
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	import flash.geom.Matrix;
	
	/**
	 * Wrapper for a Bitmap created to capture a DisplayObject
	 *
	 * Used by Menu to take a picture of a list of options, to animate while the real one changes.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class CaptureBitmap extends Bitmap {
		
		public function CaptureBitmap(bitmapData:BitmapData = null) {
			super(bitmapData ? bitmapData : new BitmapData(1, 1, true, 0x0));
		}
		
		/* Draws the target into this Bitmap and moves this to where the target is. The image is made the size
		 * of the target unless a width and height are given.
		 *
		 * Note: when the size has not changed the old image is drawn over, not cleared first */
		public function capture(target:DisplayObject, matrix:Matrix = null, width:int = 0, height:int = 0):void{
			if(width == 0 || height == 0){
				if(bitmapData.width != target.width || bitmapData.height != target.height){
					bitmapData = new BitmapData(target.width, target.height, bitmapData.transparent, 0x0);
				}
			} else {
				bitmapData = new BitmapData(width, height, bitmapData.transparent, 0x0);
			}
			bitmapData.draw(target, matrix);
			x = target.x;
			y = target.y;
		}
		
	}

}