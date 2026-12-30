package com.robotacid.ai {
	import com.robotacid.engine.Character;
	import com.robotacid.ui.Key;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.geom.Matrix;
	import flash.ui.Keyboard;
	
	/**
	 * Manages controlling the player character
	 *
	 * Turns the keyboard and mouse swipes into the same dir, looking and actions fields that Brain sets for
	 * an NPC. Also used for the minion in multiplayer mode, on the arrow keys (see Minion.setMultiplayer).
	 *
	 * Confusion does not change the controls of the player: the picture is flipped instead.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class PlayerBrain extends Brain {
		
		// a flipped copy of the whole game, drawn over the top of it whilst the player is confused
		public var confusionOverlay:Bitmap;
		
		// flipped left to right, upside down, and both
		public static var CONFUSION_SCALE_TRANSFORMS:Vector.<Matrix>;
		
		public function PlayerBrain(char:Character, leader:Character = null) {
			super(char, PLAYER, leader);
			// as wide as the view can get - only a Game.WIDTH wide window of the game is ever shown
			confusionOverlay = new Bitmap(new BitmapData(Game.MAX_WIDTH, Game.MAX_HEIGHT, true, 0x0));
			fitView();
			fitView();
		}

		/* The mirror images flip around the width of the view, which can change as the game runs
		 * Called by Game when the view changes size */
		public function fitView():void{
			CONFUSION_SCALE_TRANSFORMS = Vector.<Matrix>([
				new Matrix(-1, 0, 0, 1, Game.WIDTH, 0),
				new Matrix(1, 0, 0, -1, 0, Game.HEIGHT),
				new Matrix(-1, 0, 0, -1, Game.WIDTH, Game.HEIGHT)
			]);
			if(confusionOverlay.parent){
				var m:Matrix = confusionOverlay.transform.matrix;
				// an overlay on show needs its offset corrected, but only when it is one of the left to right flips
				if(m.a < 0){
					m.tx = Game.WIDTH;
					confusionOverlay.transform.matrix = m;
				}
			}
		}

		/* Reads the controls into char.actions, char.looking and char.dir */
		override public function main():void {
			
			// check confusion state
			if(confusedCount){
				// a confused minion is taken off the player's hands and acts like an NPC
				if(char == game.minion){
					super.main();
					return;
				}
				confusedCount--;
				if(confusedCount == 0) clear();
			}
			
			// capture swipe input
			var swipe:int = 0;
			if(game.mousePressed) swipe = game.getMouseSwipe(true);
			// capture input state
			// Opposite directions cancel out. The arrow keys work next to the player's own keys, unless in
			// multiplayer mode, where they belong to the minion.
			// Letting go of up or down clears it from looking, left and right stay so that there is always a facing
			if(char == game.player){
				if(
					((!game.multiplayer && Key.isDown(Keyboard.UP)) || Key.customDown(Game.UP_KEY) || (swipe & UP)) &&
					!((!game.multiplayer && Key.isDown(Keyboard.DOWN)) || Key.customDown(Game.DOWN_KEY) || (swipe & DOWN))
				){
					char.actions |= UP;
					char.looking |= UP;
					char.looking &= ~DOWN;
				} else {
					char.actions &= ~UP;
					char.looking &= ~UP;
				}
				if(
					((!game.multiplayer && Key.isDown(Keyboard.LEFT)) || Key.customDown(Game.LEFT_KEY) || (swipe & LEFT)) &&
					!((!game.multiplayer && Key.isDown(Keyboard.RIGHT)) || Key.customDown(Game.RIGHT_KEY) || (swipe & RIGHT))
				){
					char.actions |= LEFT;
					char.looking |= LEFT;
					char.looking &= ~RIGHT;
				} else {
					char.actions &= ~LEFT;
				}
				if(
					((!game.multiplayer && Key.isDown(Keyboard.RIGHT)) || Key.customDown(Game.RIGHT_KEY) || (swipe & RIGHT)) &&
					!((!game.multiplayer && Key.isDown(Keyboard.LEFT)) || Key.customDown(Game.LEFT_KEY) || (swipe & LEFT))
				){
					char.actions |= RIGHT;
					char.looking |= RIGHT;
					char.looking &= ~LEFT;
				} else {
					char.actions &= ~RIGHT;
				}
				if (
					((!game.multiplayer && Key.isDown(Keyboard.DOWN)) || Key.customDown(Game.DOWN_KEY) || (swipe & DOWN)) &&
					!((!game.multiplayer && Key.isDown(Keyboard.UP)) || Key.customDown(Game.UP_KEY) || (swipe & UP))
				){
					char.actions |= DOWN;
					char.looking |= DOWN;
					char.looking &= ~UP;
				} else {
					char.looking &= ~DOWN;
					char.actions &= ~DOWN;
				}
			} else if(char == game.minion){
				if(Key.isDown(Keyboard.UP) && !Key.isDown(Keyboard.DOWN)){
					char.actions |= UP;
					char.looking |= UP;
					char.looking &= ~DOWN;
				} else {
					char.actions &= ~UP;
					char.looking &= ~UP;
				}
				if(Key.isDown(Keyboard.LEFT) && !Key.isDown(Keyboard.RIGHT)){
					char.actions |= LEFT;
					char.looking |= LEFT;
					char.looking &= ~RIGHT;
				} else {
					char.actions &= ~LEFT;
				}
				if(Key.isDown(Keyboard.RIGHT) && !Key.isDown(Keyboard.LEFT)){
					char.actions |= RIGHT;
					char.looking |= RIGHT;
					char.looking &= ~LEFT;
				} else {
					char.actions &= ~RIGHT;
				}
				if(Key.isDown(Keyboard.DOWN) && !Key.isDown(Keyboard.UP)){
					char.actions |= DOWN;
					char.looking |= DOWN;
					char.looking &= ~UP;
				} else {
					char.looking &= ~DOWN;
					char.actions &= ~DOWN;
				}
			}
			
			char.dir = char.actions & (UP | RIGHT | LEFT | DOWN);
		}
		
		/* For the player this only ends confusion, there is no target or patrol to abandon */
		override public function clear():void {
			if(char == game.player){
				if(confusionOverlay.parent) confusionOverlay.parent.removeChild(confusionOverlay);
				confusedCount = 0;
			} else {
				super.clear();
			}
		}
		
		/* Adds confusion time and, for the player, puts up a randomly picked flip of the screen */
		override public function confuse(delay:int):void {
			super.confuse(delay);
			if(char == game.player && !confusionOverlay.parent){
				confusionOverlay.transform.matrix = CONFUSION_SCALE_TRANSFORMS[game.random.rangeInt(CONFUSION_SCALE_TRANSFORMS.length)];
				game.confusionOverlayHolder.addChild(confusionOverlay);
			}
		}
		
		/* Copies this frame of the game into the overlay. Called by Game after everything else has rendered.
		 * The overlay is hidden so that it does not draw itself, the menu and dialogs so that they stay readable */
		public function renderConfusion():void{
			confusionOverlay.visible = false;
			game.gameMenu.visible = false;
			if(Game.dialog) Game.dialog.visible = false;
			confusionOverlay.bitmapData.draw(game);
			if(Game.dialog) Game.dialog.visible = true;
			game.gameMenu.visible = true;
			confusionOverlay.visible = true;
		}
		
	}

}