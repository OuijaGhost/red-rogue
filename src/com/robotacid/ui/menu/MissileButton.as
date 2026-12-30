package com.robotacid.ui.menu {
	import flash.display.MovieClip;
	import flash.events.Event;
	import flash.events.MouseEvent;
	/**
	 * The on-screen button that shoots or throws the player's missile weapon. Game creates it when
	 * Game.MOBILE is set, Player shows and hides it as missileOption in GameMenu becomes active or not.
	 *
	 * The frame labels are those of MenuButton.
	 * @author Aaron Steed, robotacid.com
	 */
	public class MissileButton extends MissileButtonMC{
		
		public static var game:Game;
		// Main sets these to use touch events. When they are null, mouse events are used
		public static var addListeners:Function;
		public static var removeListeners:Function;
		
		public var hotKeyMap:HotKeyMap; // the path through GameMenu to missileOption
		public var disabled:Boolean;
		
		public function MissileButton():void {
			if(Boolean(addListeners)){
				addListeners(this);
			} else {
				addEventListener(MouseEvent.MOUSE_DOWN, onMouseDown, false, 0, true);
				game.stage.addEventListener(MouseEvent.MOUSE_UP, onMouseUp, false, 0, true);
			}
			visible = false;
			disabled = false;
		}
		
		/* We generate a HotKeyMap as an instruction for the Menu to execute. Steps made from XML are followed
		 * by their selection index, so 3 must be the place of missileOption in GameMenu.actionsList */
		public function initHotKey(menu:Menu):void{
			hotKeyMap = new HotKeyMap(0, menu);
			hotKeyMap.init(<hotKey><branch selection="0" name="actions" context="null"/><branch selection="3" name="shoot" context="missile"/></hotKey>);
		}
		
		/* Fades the button and stops it from working */
		public function setDisabled(value:Boolean):void{
			disabled = value;
			alpha = value ? 0.5 : 1;
		}
		
		/* Listens to the stage, so it is called for any release, not only one over the button */
		public function onMouseUp(e:Event):void{
			// don't interrupt animations
			if(currentLabel == "over"){
				gotoAndStop("up");
			}
		}
		
		public function onMouseDown(e:Event):void{
			if(disabled) return;
			gotoAndStop("over");
			if(!Game.dialog){
				hotKeyMap.execute();
			}
		}
		
		/* Shows the button and plays the "once" animation */
		public function ping():void{
			visible = true;
			gotoAndPlay("once");
		}
		
		/* Shows the button and plays the "loop" animation, until pressed */
		public function alert():void{
			visible = true;
			gotoAndPlay("loop");
		}
		
		public function hide():void{
			visible = false;
		}
		
		public function destroy():void{
			if(Boolean(removeListeners)) removeListeners(this);
			if(stage) stage.removeEventListener(MouseEvent.MOUSE_UP, onMouseUp);
			if(parent) parent.removeChild(this);
		}
		
	}

}