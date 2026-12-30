package com.robotacid.ui.menu {
	import flash.display.MovieClip;
	import flash.events.Event;
	import flash.events.MouseEvent;
	/**
	 * The on-screen button that opens and closes the menu, for touch and mouse. Game creates it when
	 * Game.MOBILE is set and Game.layoutButtons() positions it.
	 *
	 * The frame labels used are "up", "over" (pressed), "once" and "loop" (attention animations).
	 * @author Aaron Steed, robotacid.com
	 */
	public class MenuButton extends MenuButtonMC{
		
		public static var game:Game;
		// Main sets these to use touch events. When they are null, mouse events are used
		public static var addListeners:Function;
		public static var removeListeners:Function;
		
		public function MenuButton() {
			if(Boolean(addListeners)){
				addListeners(this);
			} else {
				addEventListener(MouseEvent.MOUSE_DOWN, onMouseDown, false, 0, true);
				game.stage.addEventListener(MouseEvent.MOUSE_UP, onMouseUp, false, 0, true);
			}
		}
		
		/* Listens to the stage, so it is called for any release, not only one over the button */
		public function onMouseUp(e:Event):void{
			// don't interrupt animations
			if(currentLabel == "over"){
				gotoAndStop("up");
			}
		}
		
		public function onMouseDown(e:Event):void{
			gotoAndStop("over");
			if(!Game.dialog){
				// or the menu would read this press as the start of a swipe
				Game.game.mousePressed = false;
				game.menuToggle();
			}
		}
		
		/* Plays the "once" animation */
		public function ping():void{
			gotoAndPlay("once");
		}
		
		/* Plays the "loop" animation, until the button is pressed */
		public function alert():void{
			gotoAndPlay("loop");
		}
		
		/* Called by Game.reset(), which makes new buttons */
		public function destroy():void{
			if(Boolean(removeListeners)) removeListeners(this);
			if(stage) stage.removeEventListener(MouseEvent.MOUSE_UP, onMouseUp);
			if(parent) parent.removeChild(this);
		}
		
	}

}