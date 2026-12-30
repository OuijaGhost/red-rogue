package com.robotacid.ui {
	/**
	 * Rocks text back and forth in a limited space
	 *
	 * Holds the offset for one line of a TextBox, which makes one for each line that is too wide and
	 * calls main() from updateMarquee(). The text moves left until its end shows, waits, goes back at
	 * twice the speed, waits and starts again.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class TextBoxMarquee {
		
		public var offset:int; // pixels to add to the line's x, 0 to minOffset
		private var minOffset:int; // negative: minus the part of the line that does not fit
		private var count:int; // frames left to wait
		private var dir:int;
		
		public static const SPEED:int = 1; // pixels per frame
		public static const ROCK_DELAY:int = 30; // frames to wait at each end
		
		public function TextBoxMarquee(minOffset:int) {
			this.minOffset = minOffset;
			this.offset = 0;
			count = ROCK_DELAY;
			dir = -1;
		}
		
		public function main():void{
			if(count){
				count--;
			} else {
				if(dir < 0){
					offset -= SPEED;
					if(offset <= minOffset){
						offset = minOffset;
						count = ROCK_DELAY;
						dir = 1;
					}
				} else if(dir > 0){
					offset += SPEED * 2;
					if(offset >= 0){
						offset = 0;
						count = ROCK_DELAY;
						dir = -1;
					}
				}
			}
		}
		
	}

}