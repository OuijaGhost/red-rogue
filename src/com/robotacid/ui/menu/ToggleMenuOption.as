package com.robotacid.ui.menu {
	
	/**
	 * A MenuOption that can be flipped between a number of states
	 *
	 * Executing it does not flip it. The menu sets the state to suit the situation, usually in
	 * changeSelection(), so the name says what choosing the option will do.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class ToggleMenuOption extends MenuOption{
		
		private var _state:int; // index into names
		public var names:Array;
		
		public function ToggleMenuOption(names:Array, next:MenuList = null, active:Boolean = true) {
			this.names = names;
			super(names[0], next, active);
			_state = 0;
			
		}
		
		public function get state():int{
			return _state;
		}
		
		/* Also changes the name shown. The menu has to be rendered again to see it */
		public function set state(n:int):void{
			_state = n;
			name = names[n];
		}
		
	}

}