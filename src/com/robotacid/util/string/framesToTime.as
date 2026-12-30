package com.robotacid.util.string {
	/**
	 * Formats a number of frames as h:mm:ss
	 *
	 * note: the minutes and seconds are totals, not what is left over from the hours and minutes. One hour
	 * gives "1:60:3600". Not used by the game.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	
	public function framesToTime(frames:int, fps:int):String{
		var seconds:int = frames / fps;
		var minutes:int = seconds / 60;
		var hours:int = minutes / 60;
		return hours + ":" + (minutes < 10 ? "0" + minutes : minutes) + ":" + (seconds < 10 ? "0" + seconds : seconds);
	}

}