package com.robotacid.ui.menu {
	/**
	 * Instead of a list of options an image or text is shown as the next list
	 *
	 * A callback is given to the object to render the info
	 *
	 * It has no options, Menu checks for this class and shows its infoTextBox in place of a list.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class MenuInfo extends MenuList {
		
		public var renderCallback:Function; // takes no arguments, draws into Menu.infoTextBox
		public var update:Boolean; // true calls renderCallback every frame at rest, for moving content like the map
		
		public static const TEXT_BOX_LINES:int = 15; // lines of text requested to fill infoTextBox
		
		public function MenuInfo(renderCallback:Function, update:Boolean = false) {
			super();
			this.renderCallback = renderCallback;
			this.update = update;
			//accessible = false;
		}
		
	}

}