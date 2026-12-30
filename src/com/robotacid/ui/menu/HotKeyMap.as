package com.robotacid.ui.menu {
	import com.robotacid.ui.Key;
	/**
	 * This maps out a behaviour for a hot key
	 *
	 * A hot key runs down a specific path to activate a menu option
	 *
	 * However - as I decided to make the topology of the menu dynamic, it became apparent that the hot
	 * keys needed to seek alternative paths to similar goals when the current route became blocked
	 *
	 * Thus when a hot key encounters a blocked path, or the path no longer appears to operate how it used
	 * to, then it will seek out MenuOptions in the current list that bear the same "context"
	 *
	 * Consider setting up a key to consume health potions - you would want this key to remain in that
	 * "context" whether you have potions to spare or not
	 *
	 * A path is one step per list, from the trunk to the option that executes. Menu.stepRight() and
	 * stepLeft() record it with push() and pop() whilst Menu.hotKeyMapRecord is set, and Menu.main() calls
	 * execute() when the key is pressed. UserData saves the paths as XML, which GameMenu loads. The
	 * on-screen buttons (IconButton, MissileButton) also hold one of these to reach their action.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class HotKeyMap{
		
		public var menu:Menu;
		public var active:Boolean; // not used
		public var key:int; // hot key number from 0, the index into Menu.hotKeyMaps
		// the path: for each step, the index chosen and the option that was there
		public var selectionBranch:Vector.<int>;
		public var optionBranch:Vector.<MenuOption>;
		
		private var standIns:Vector.<Boolean>; // steps loaded from XML whose real option is yet to be found
		
		public var length:int; // steps in the path. pop() takes it to -1 when the recording is backed out of
		
		public function HotKeyMap(key:int, menu:Menu) {
			this.menu = menu;
			this.key = key;
			active = false;
		}
		
		/* Clears all lists and prepares for a new recording
		 *
		 * If XML is fed in as a parameter, this object tries to construct a map based
		 * on the contents of the XML - it is assumed that XML came from the toXML() method
		 * of this object */
		public function init(xml:XML = null):void{
			selectionBranch = new Vector.<int>();
			optionBranch = new Vector.<MenuOption>();
			standIns = new Vector.<Boolean>();
			length = 0;
			if(xml){
				for each(var branch:XML in xml.branch){
					selectionBranch.push(int(branch.@selection));
					// for each optionBranch step, a fake MenuOption is made with the right
					// name and context. And so hopefully the course correction will find the
					// right option and execute
					optionBranch.push(new MenuOption(branch.@name));
					optionBranch[optionBranch.length - 1].context = branch.@context;
					standIns.push(true);
					length++;
				}
			}
		}
		
		
		/* Records a step */
		public function push(option:MenuOption, selection:int):void{
			optionBranch.push(option);
			selectionBranch.push(selection);
			standIns.push(false);
			length++;
		}
		
		/* Forgets the last step(s), called when the player walks back whilst recording */
		public function pop(steps:int = 1):void{
			while(steps--){
				optionBranch.pop();
				selectionBranch.pop();
				standIns.pop();
				if(--length <= 0) break;
			}
		}
		
		/* Walks the menu to the option and executes it. This uses the same calls as the player does, so
		 * changeSelection() is called at each step and prepares the options, and the menu may be hidden.
		 *
		 * A step is corrected when its option has moved (found by identity) or is inactive (found by name,
		 * then by context). A step loaded from XML holds a stand-in option made by init(). The first time
		 * through it is swapped for the real one, found by name and then by context, wherever that is in the list
		 * now. If there is none the hot key does nothing, instead of whatever has taken that place in the list.
		 *
		 * A blocked step ends the walk */
		public function execute():void{
			// first we need to walk back up the menu to the trunk before we can set off
			// down the hot key route
			//trace("hot keyed");
			while(menu.branch.length > 1) menu.stepLeft();
			
			var j:int, depth:int;
			
			for(var i:int = 0; i < length; i++){
				
				// now here of course is where we verify our course of action
				// we know where we want to go, but are we headed down the right path?
				// if not then this map will modify itself first to match name and then to match context
				
				// a stand-in from a saved hot key - swap it for the real option
				if(standIns[i]){
					j = findOption(menu.currentMenuList, optionBranch[i], selectionBranch[i]);
					if(j == -1) return;
					optionBranch[i] = menu.currentMenuList.options[j];
					selectionBranch[i] = j;
					standIns[i] = false;
				}
				
				// option index correction
				if(
					selectionBranch[i] > menu.currentMenuList.options.length - 1 ||
					menu.currentMenuList.options[menu.currentMenuList.selection] != optionBranch[i]
				){
					for(j = 0; j < menu.currentMenuList.options.length; j++){
						if(menu.currentMenuList.options[j] == optionBranch[i]){
							selectionBranch[i] = j;
							menu.select(j);
							break;
						}
					}
				}
				
				// option inactive - search for similar path
				if(!optionBranch[i].active){
					
					// get the actual name of this option
					var name:String = optionBranch[i].name;
					if(optionBranch[i] is MenuOptionStack) name = (optionBranch[i] as MenuOptionStack).singleName;
					
					for(j = 0; j < menu.currentMenuList.options.length; j++){
						// search for the same name
						if(
							menu.currentMenuList.options[j].name == name ||
							(
								menu.currentMenuList.options[j] is MenuOptionStack &&
								(menu.currentMenuList.options[j] as MenuOptionStack).singleName == name
							)
						){
							optionBranch[i] = menu.currentMenuList.options[j];
							selectionBranch[i] = j;
							menu.select(j);
							break;
						}
					}
					// name search failed - search for context match
					if(j == menu.currentMenuList.options.length && optionBranch[i].context){
						for(j = 0; j < menu.currentMenuList.options.length; j++){
							// search for the same context
							if(menu.currentMenuList.options[j].context == optionBranch[i].context){
								optionBranch[i] = menu.currentMenuList.options[j];
								selectionBranch[i] = j;
								menu.select(j);
								break;
							}
						}
					}
					// all searches blank, abort request
					if(j == menu.currentMenuList.options.length) return;
				}
				
				menu.select(selectionBranch[i]);
				depth = menu.branch.length;
				menu.stepRight();
				// the way is barred (a locked list, say): the steps after this one are for a list we are not in
				if(i < length - 1 && menu.branch.length == depth) return;
			}
		}
		
		/* The index in a list of the option that a stand-in was saved from, or -1. "index" is where it used to
		 * be, that one is preferred when there are several to choose from */
		private static function findOption(list:MenuList, standIn:MenuOption, index:int):int{
			var i:int, n:int = list.options.length;
			if(index < n && isNamed(list.options[index], standIn.name)) return index;
			for(i = 0; i < n; i++) if(isNamed(list.options[i], standIn.name)) return i;
			// a null context is saved as the text "null"
			if(standIn.context && standIn.context != "null"){
				if(index < n && list.options[index].context == standIn.context) return index;
				for(i = 0; i < n; i++) if(list.options[i].context == standIn.context) return i;
			}
			return -1;
		}
		
		/* Does the option go by this name? A toggle does by any of its names, a stack whatever its total is */
		private static function isNamed(option:MenuOption, name:String):Boolean{
			if(option is ToggleMenuOption) return (option as ToggleMenuOption).names.indexOf(name) > -1;
			if(option is MenuOptionStack) return (option as MenuOptionStack).singleName == name.replace(/^\d+ x /, "");
			return option.name == name;
		}
		
		/* For saving with the settings. Toggles are saved under the name of their first state. A null context
		 * is written as the text "null", which matches no option */
		public function toXML():XML{
			var xml:XML = <hotKey />;
			for(var i:int = 0; i < length; i++){
				var branchNode:XML = <branch />;
				branchNode.@selection = selectionBranch[i];
				branchNode.@name = (optionBranch[i] is ToggleMenuOption) ? (optionBranch[i] as ToggleMenuOption).names[0] : optionBranch[i].name;
				branchNode.@context = optionBranch[i].context;
				xml.appendChild(branchNode);
			}
			return xml;
		}
		
		/* Returns a label for each option in the list: the key in brackets when it is the end of a hot key's
		 * path, otherwise "". The index and name are compared as well because maps loaded from XML hold
		 * stand-ins, not the real options */
		public static function getOptionsHotKeyed(list:MenuList, hotKeyMaps:Vector.<HotKeyMap>):Vector.<String>{
			var i:int, j:int, hotKeyMap:HotKeyMap;
			var hotKeySelectionOption:MenuOption;
			var option:MenuOption;
			var strs:Vector.<String> = new Vector.<String>();
			var str:String;
			for(i = 0; i < list.options.length; i++){
				str = "";
				option = list.options[i];
				for(j = 0; j < hotKeyMaps.length; j++){
					hotKeyMap = hotKeyMaps[j];
					// do an object, then index, then name comparison
					if(hotKeyMap){
						hotKeySelectionOption = hotKeyMap.optionBranch[hotKeyMap.optionBranch.length - 1];
						if(
							option == hotKeySelectionOption ||
							(
								hotKeyMap.selectionBranch[hotKeyMap.selectionBranch.length - 1] == i && (
									option.name == hotKeySelectionOption.name || (
										option is ToggleMenuOption &&
										(option as ToggleMenuOption).names[0] == hotKeySelectionOption.name
									)
								)
							)
						){
							str = "(" + Key.label(Key.custom[Menu.HOT_KEY_OFFSET + j]) + ")";
							break;
						}
					}
				}
				strs.push(str);
			}
			return strs;
		}
	}

}