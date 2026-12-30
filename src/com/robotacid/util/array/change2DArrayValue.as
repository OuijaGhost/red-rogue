package com.robotacid.util.array {
	
	/* Replaces every old_value in a 2D array with new_value, in place. Compares with ==, so 0 matches "0".
	 * Not used by the game */
	public function change2DArrayValue(old_value:*, new_value:*, a:Array) {
		var r:int, c:int;
		for(r = 0; r < a.length; r++){
			for(c = 0; c < a[r].length; c++){
				if(a[r][c] == old_value) a[r][c] = new_value;
			}
		}
	}

}