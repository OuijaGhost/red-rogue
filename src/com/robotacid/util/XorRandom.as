package com.robotacid.util {
	/**
	 * XorShift random number generator
	 *
	 * Adapted from: http://www.calypso88.com/?p=524
	 *
	 * I've inlined the algorithm repeatedly because it actually runs faster than Math.random()
	 * so we might as well keep the speed boost on all calls to this object
	 *
	 * Not used by the game: Rng took its place, for the reason given there. The methods are the same.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class XorRandom {
		
		public static const MAX_RATIO:Number = 1 / uint.MAX_VALUE;
		// the current state, must not be 0 as it would stay there. seed is what the generator was made with
		public var r:uint;
		public var seed:uint;
		
		/* A seed of 0 means pick one from the clock */
		public function XorRandom(seed:uint = 0) {
			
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
		
		/* Returns a number from 0 - 1 */
		public function value():Number{
			r ^= r << 21;
			// a shift uses only the lowest 5 bits of its right side, so on 32 bits this is a shift by 3
			r ^= r >>> 35;
			r ^= r << 4;
			return r * MAX_RATIO;
		}
		
		/* Returns a number between 0 and n, fractions included */
		public function range(n:Number):Number{
			r ^= r << 21;
			r ^= r >>> 35;
			r ^= r << 4;
			return r * MAX_RATIO * n;
		}
		
		/* Returns a whole number from 0 to n - 1 */
		public function rangeInt(n:Number):int{
			r ^= r << 21;
			r ^= r >>> 35;
			r ^= r << 4;
			return r * MAX_RATIO * n;
		}
		
		public function coinFlip():Boolean{
			r ^= r << 21;
			r ^= r >>> 35;
			r ^= r << 4;
			return r * MAX_RATIO < 0.5;
		}
	}

}