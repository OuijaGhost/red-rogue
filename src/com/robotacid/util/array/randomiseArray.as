package com.robotacid.util.array {
	import com.robotacid.util.Rng;
	/* Does just what it says
	 *
	 * Shuffles the array in place. It draws one number per element, so with Map.random it is part of what a
	 * level seed produces */
	public function randomiseArray(a:Array, random:Rng):void{
		// Fisher-Yates: from the last element down, swap each with a random one at or before its position.
		// All of the work is done in the header of the loop
		for(var x:*, j:int, i:int = a.length; i; j = random.rangeInt(i), x = a[--i], a[i] = a[j], a[j] = x){}
	}

}