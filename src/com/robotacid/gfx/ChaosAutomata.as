package com.robotacid.gfx {
	import com.robotacid.level.Map;
	import com.robotacid.phys.Collider;
	import flash.display.BitmapData;
	/**
	 * Old School RobotAcid
	 *
	 * One pixel sized creature that wanders over the background of the chaos zone, lightening or darkening
	 * the pixels it crosses. When it can not change a pixel it steps back and turns right. SceneManager
	 * runs a group of them, half of each kind.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class ChaosAutomata {
		
		// the background tile as a list of pixels, shared by all. SceneManager fills it before running them and
		// copies it back to the image after
		public static var pixels:Vector.<uint>;
		// temporary, the index of the pixel at x, y
		public static var n:int;
		
		private var x:int;
		private var y:int;
		private var dir:int;
		// after 8 turns it is put down somewhere else
		private var turns:int;
		// light ones brighten pixels, and darken those that are already at the brightest
		private var light:Boolean;
		
		public static const UP:int = Collider.UP;
		public static const RIGHT:int = Collider.RIGHT;
		public static const DOWN:int = Collider.DOWN;
		public static const LEFT:int = Collider.LEFT;
		// the background tile in pixels. Walks off one side come in at the other, as the tile repeats
		public static const WIDTH:int = Game.SCALE * Map.BACKGROUND_WIDTH;
		public static const HEIGHT:int = Game.SCALE * Map.BACKGROUND_HEIGHT;
		
		public static const DARKEST:uint = 0xFF9B9B9B;
		public static const LIGHTEST:uint = 0xFFC2C2C2;
		// the same amount of red, green and blue
		public static const STEP:uint = 0x0F0F0F;
		
		public function ChaosAutomata(light:Boolean) {
			x = Math.random() * WIDTH;
			y = Math.random() * HEIGHT;
			this.light = light;
			// one of the four direction flags
			dir = 1 << ((Math.random() * 4) >> 0);
		}
		
		/* One step. The four blocks are the same but for the direction */
		public function main():void{
			if(dir == UP){
				y--;
				if(y < 0) y = HEIGHT - 1;
				n = x + y * WIDTH;
				if(light && pixels[n] < LIGHTEST) pixels[n] += STEP;
				else if(pixels[n] > DARKEST) pixels[n] -= STEP;
				else{
					y++;
					if(y > HEIGHT - 1) y = 0;
					dir = RIGHT;
					turns++;
				}
				
			} else if(dir == RIGHT){
				x++;
				if(x > WIDTH - 1) x = 0;
				n = x + y * WIDTH;
				if(light && pixels[n] < LIGHTEST) pixels[n] += STEP;
				else if(pixels[n] > DARKEST) pixels[n] -= STEP;
				else {
					x--;
					if(x < 0) x = WIDTH - 1;
					dir = DOWN;
					turns++;
				}
				
			} else if(dir == DOWN){
				y++;
				if(y > HEIGHT - 1) y = 0;
				n = x + y * WIDTH;
				if(light && pixels[n] < LIGHTEST) pixels[n] += STEP;
				else if(pixels[n] > DARKEST) pixels[n] -= STEP;
				else {
					y--;
					if(y < 0) y = HEIGHT - 1;
					dir = LEFT;
					turns++;
				}
				
			} else if(dir == LEFT){
				x--;
				if(x < 0) x = WIDTH - 1;
				n = x + y * WIDTH;
				if(light && pixels[n] < LIGHTEST) pixels[n] += STEP;
				else if(pixels[n] > DARKEST) pixels[n] -= STEP;
				else {
					x++;
					if(x > WIDTH - 1) x = 0;
					dir = UP;
					turns++;
				}
			}
			if(turns > 7){
				x = Math.random() * WIDTH;
				y = Math.random() * HEIGHT;
				turns = 0;
			}
		}
		
	}

}