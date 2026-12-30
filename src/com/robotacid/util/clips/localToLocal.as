package com.robotacid.util.clips {
	import flash.display.DisplayObject;
	import flash.geom.Point;
	
	/* Get a locale from a nested movie clip in relation to another movie clip
	 *
	 * Returns the origin of mc0 in the coordinates of mc1. note: the values in p are not used, it is set to 0,0.
	 * Imported by Character but not called */
	public function localToLocal(p:Point, mc0:DisplayObject, mc1:DisplayObject):Point{
		p.x = p.y = 0;
		p = mc0.localToGlobal(p);
		p = mc1.globalToLocal(p);
		return p;
	}

}