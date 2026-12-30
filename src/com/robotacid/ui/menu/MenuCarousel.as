package com.robotacid.ui.menu {
	import flash.display.Sprite;
	
	/**
	 * Handles changeover between menus
	 *
	 * Game makes one of these to hold all of the Menus. Only currentMenu can be on the display list, and
	 * Game calls its main() each frame whether it is or not.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class MenuCarousel extends Sprite {
		
		public var menus:Vector.<Menu>;
		public var currentMenu:Menu;
		
		public var active:Boolean; // true whilst the menu is open
		
		public function MenuCarousel() {
			menus = new Vector.<Menu>();
			active = false;
		}
		
		public function addMenu(menu:Menu):void{
			menus.push(menu);
			menu.carousel = this;
		}
		
		/* Changes menu. If one was open then the new one opens in its place, otherwise it stays closed */
		public function setCurrentMenu(menu:Menu):void{
			if(currentMenu == menu) return;
			if(currentMenu && currentMenu.parent){
				currentMenu.deactivate();
				menu.activate();
			}
			currentMenu = menu;
		}
		
		/* Opens the current menu. This does not pause, see Game.pauseGame() */
		public function activate():void{
			active = true;
			currentMenu.activate();
		}
		
		public function deactivate():void{
			active = false;
			currentMenu.deactivate();
		}
	}

}