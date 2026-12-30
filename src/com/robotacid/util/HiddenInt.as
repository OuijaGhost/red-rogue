package com.robotacid.util {
	
	/**
	* A wrapper for ints to protect them from tools like CheatEngine
	*
	* Those find a variable by searching the memory for its value. Here the memory only holds the value
	* mixed with a random number, which changes every time the value is set. Read and write it with "value".
	* Used by Game for the number of lives.
	*
	* @author Aaron Steed, robotacid.com
	*/
	public class HiddenInt {
		
		// the real value XOR r. Applying the same XOR again gives the value back
		private var _value:int;
		private var r:int;
		
		public function HiddenInt(start_value:int = 0){
			// Math.random() and not game.random, so that this does not use up numbers of the game's own sequence
			r = (Math.random()*2000000)-1000000;
			_value = start_value ^ r;
		}
		// Getter setters for value
		public function set value(v:int):void{
			r = (Math.random()*2000000)-1000000;
			_value = v ^ r;
		}
		public function get value():int{
			return _value ^ r;
		}
	}
	
}