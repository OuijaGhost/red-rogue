package com.robotacid.ui.menu {
	/**
	 * A pointer to a MenuList, or a label in a MenuList that when stepped forward
	 * through will activate a Menu's SELECT event
	 *
	 * The "event" is a call to Menu.executeSelection(), which compares the selected option with the ones
	 * it knows to decide what to do. An option holds no action of its own. The same option object may
	 * be put in several lists.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class MenuOption{
		
		public var name:String;
		public var active:Boolean; // false greys it out and blocks stepping right, except when recording a hot key
		public var target:MenuList; // the list this leads to, null when it executes something
		public var visited:Boolean; // false makes the option glow until the selection moves on to it
		public var selectionStep:int; // controls where the menu ends up after selection
		public var help:String; // shown at the top of the menu, null leaves the previous text there
		public var recordable:Boolean;// set to false to prevent a hot key recording of this option
		public var hidden:Boolean; // draws a blank line, the option keeps its place in the list
		
		// A reference to an object that this option affects (the Item, in the inventory lists)
		public var userData:*;
		
		// hot key maps need to find paths of similar context when the original path is removed
		public var context:String;
		public var hotKeyOption:Boolean; // stepping right through this starts recording a hot key
		
		// selection steps
		public static const EXIT_MENU:int = -1;
		public static const TRUNK:int = 0;
		// any value above 0 is the number of steps to move back from selection
		// a value of 1 would leave the menu where it was
		
		public function MenuOption(name:String, target:MenuList = null, active:Boolean = true) {
			this.name = name;
			this.target = target;
			this.active = active;
			recordable = true;
			visited = true;
			hotKeyOption = false;
			hidden = false;
			selectionStep = TRUNK;
		}
		
	}

}