package com.robotacid.util {
	/**
	 * Adobe broke >>> operator on iOS so I'm using GSkinner's PM version.
	 * Having a >>> operator shifting by 35 always struck me as odd anyway.
	 *
	 * A Park-Miller generator: the same seed always gives the same sequence. There are two in use.
	 * Map.random makes the levels, Map sets its r to the seed of the level first. game.random is for all that
	 * happens during play. Adding, removing or reordering calls on Map.random changes what the existing
	 * seeds produce.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Rng {
		
		public static const MAX_RATIO:Number = 1 / uint.MAX_VALUE;
		// the current state, set it to restart the sequence from there. It must not be 0: value() multiplies it,
		// so it would stay at 0 forever
		public var r:uint;
		// what the generator was made with, not updated when r is set directly
		public var seed:uint;
		
		/* A seed of 0 means pick one from the clock */
		public function Rng(seed:uint = 0) {
						
			//seed = 1195675104;
			
			if(seed){
				r = seed;
			} else {
				r = seedFromDate();
			}
			this.seed = r;
		}
		
		/* Get a seed using a Date object */
		public static function seedFromDate():uint{
			var r:uint = (new Date().time % uint.MAX_VALUE) as uint;
			// once in a blue moon we can roll a zero from sourcing the seed from the Date
			if(r == 0) r = Math.random() * MAX_RATIO;
			return r;
		}
		
		/* Returns a number from 0 - 1, and moves the sequence on by one
		 * The small number added keeps it above 0, it stays below 1 */
		public function value():Number{
			return (r = (r * 16807) % 2147483647)/0x7FFFFFFF+0.000000000233;
		}
		
		/* Returns a number between 0 and n, fractions included */
		public function range(n:Number):Number{
			return value() * n;
		}
		
		/* Returns a whole number from 0 to n - 1 */
		public function rangeInt(n:Number):int{
			return value() * n;
		}
		
		public function coinFlip():Boolean{
			return value() < 0.5;
		}
		
		/* Advance the sequence by n steps */
		public function step(n:int = 1):void{
			while(n--){
				value();
			}
		}
	}

}