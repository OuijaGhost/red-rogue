package com.robotacid.ui.menu {
	
	/**
	 * A way of making a MenuOption appear to be multiple MenuOptions in the same option
	 *
	 * InventoryMenuList uses this for every item. Runes and hearts of the same kind are counted here
	 * with one Item to stand for them all, weapons and armour never go above a total of 1.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class MenuOptionStack extends MenuOption{
		
		private var _total:int;
		
		public var singleName:String; // the name without the "3 x " in front, call updateName() after changing it
		
		public function MenuOptionStack(name:String, next:MenuList = null, active:Boolean = true) {
			super(name, next, active);
			singleName = name;
			_total = 1;
		}
		
		public function get total():int{
			return _total;
		}
		
		public function set total(n:int):void{
			_total = n;
			name = (_total > 1 ? _total + " x " : "") + singleName;
		}
		
		/* Updates the stacked name */
		public function updateName():void{
			total = _total;
		}
	}

}