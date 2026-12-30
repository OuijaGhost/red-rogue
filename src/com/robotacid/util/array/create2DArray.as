package com.robotacid.util.array {
		
	/* Returns an array of rows, read as a[row][column], with every element set to base. If base is an object
	 * then all elements share the same one. Not used by the game */
	public function create2DArray(width:int, height:int, base:* = null) {
		var r:int, c:int, a:Array = [];
		for(r = 0; r < height; r++){
			a[r] = [];
			for(c = 0; c < width; c++){
				a[r][c] = base;
			}
		}
		return a;
	}

}