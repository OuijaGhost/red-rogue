package com.robotacid.util.lerp {
	
	/* interpolate between two angles in degrees using the value "t" as a multiplier (t is between 0 and 1) */
	public function degreeLerp(a:Number, b:Number, t:Number):Number{
		// go the short way around the circle. The result can be outside of 0 to 360
		a += (Math.abs(b-a) > 180) ? ((a < b) ? (360) : -(360)) : 0;
		return a + (b-a) * t;
	}

}