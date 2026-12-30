package com.robotacid.util.string {
	
	/* Convert a number to a string of at least "digits" characters by putting zeros in front
	 * Not used by the game */
	public function scoreString(score:int, digits:int):String{
		var string:String = score.toString();
		while(string.length < digits){
			string = "0" + string;
		}
		return string;
	}

}