package com.robotacid.ui.menu {
	/**
	 * An option that allows a user to enter data
	 *
	 * This is a MenuList with one option, whose name shows what has been typed. Menu calls begin() when
	 * the list is stepped into, passes key presses on from main(), and steps back when done is set.
	 * Entry ends at Enter or the character limit. Left goes back without changing anything, for players with
	 * no keyboard, unless that key is one of the characters being asked for.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class MenuInputList extends MenuList{
		
		public var option:MenuOption; // the only option
		public var charsAllowed:RegExp; // tested against each key's name from Key.keyString()
		public var charLimit:int;
		public var newLineFinish:Boolean; // Enter finishes the entry
		public var inputCallback:Function; // called with this list as its argument, read input from it
		public var promptName:String; // shown until something is typed
		public var input:String;
		public var done:Boolean;
		
		private var restingName:String; // the option's name when nothing is being typed
		private var firstInput:Boolean; // not used
		
		public function MenuInputList(name:String, charsAllowed:RegExp, charLimit:int, inputCallback:Function, newLineFinish:Boolean = true) {
			option = new MenuOption(name);
			restingName = name;
			super(Vector.<MenuOption>([option]));
			this.charsAllowed = charsAllowed;
			this.charLimit = charLimit;
			this.inputCallback = inputCallback;
			this.newLineFinish = newLineFinish;
			promptName = "enter value";
			input = "";
			option.recordable = false;
			firstInput = false;
		}
		
		/* Clears the last entry and shows the prompt */
		public function begin():void{
			option.name = promptName;
			input = "";
			done = false;
		}
		
		/* Adds an allowed character, others are ignored. Finishes by itself at charLimit */
		public function addChar(char:String):void{
			if(accepts(char)){
				input += char;
				option.name = input;
				if(input.length >= charLimit){
					finish();
				}
			}
		}
		
		/* Rubs out the last character */
		public function removeChar():void{
			if(input.length){
				input = input.substr(0, input.length - 1);
				option.name = input;
			}
		}
		
		/* Hands over the input, which may be empty. The callback is expected to set option.name */
		public function finish():void{
			inputCallback(this);
			restingName = option.name;
			done = true;
		}
		
		/* Leaves without handing anything over */
		public function cancel():void{
			input = "";
			option.name = restingName;
		}
		
		/* Is this one of the characters being asked for? */
		public function accepts(char:String):Boolean{
			return char.search(charsAllowed) > -1;
		}
		
	}

}