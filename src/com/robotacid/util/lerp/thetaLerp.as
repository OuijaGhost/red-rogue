package com.robotacid.util.lerp {
	
	/* interpolate between two angles using the value "t" as a multiplier (t is between 0 and 1)
	 * The angles are in radians, see degreeLerp for degrees */
	public function thetaLerp(a:Number, b:Number, t:Number):Number{
		// go the short way around the circle. The result is not wrapped back into one turn
		a += (Math.abs(b-a) > Math.PI) ? ((a < b) ? (Math.PI*2) : -(Math.PI*2)) : 0;
		return a + (b-a) * t;
	}

}