package com.robotacid.ui {
	import flash.display.MovieClip;
	import flash.display.Sprite;
	/**
	 * A simple fade to segue between scenes with optional text inbetween
	 *
	 * Game has one, drawn over the level but under the menus. init() starts it and Game.main() calls main() every
	 * frame while "active" is true. The order is: fade to black, changeOverCallback (load the level or
	 * change the screen, unseen), text fades in, waits and fades out, black fades away.
	 *
	 * While it is active in the GAME state the level does not run.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Transition extends Sprite{
		
		public var active:Boolean;
		public var changeOverCallback:Function; // called once the screen is black
		public var completeCallback:Function; // meant for the end of the fade, no caller uses it: see main()
		public var dir:int; // 1: fading to black, -1: fading from black, 0: done
		public var forceComplete:Boolean; // keep going when the game is in the MENU state, where it would otherwise pause
		// on-screen buttons (touch builds, set by Game) that are hidden during a transition. buttonsVisible
		// remembers which of them were showing
		public var buttons:Array;
		public var buttonsVisible:Array;
		
		private var textBox:TextBox;
		private var textCount:int; // frames left to hold the text
		
		public static const FADE_STEP:Number = 1.0 / 10; // alpha per frame
		public static const TEXT_DELAY:int = 60; // frames, 2 seconds
		
		public function Transition() {
			active = false;
			dir = 0;
			textBox = new TextBox(100, 28, 0xFF000000, 0xFFAA0000);
			textBox.x = Game.WIDTH * 0.5 - textBox.width * 0.5;
			textBox.y = Game.HEIGHT * 0.5 - textBox.height * 0.5;
			textBox.alignVert = "center";
			textBox.align = "center";
			textBox.visible = false;
			buttons = [];
			addChild(textBox);
		}
		
		/* Centers the text again when the view changes width */
		public function fitView():void{
			textBox.x = Game.WIDTH * 0.5 - textBox.width * 0.5;
			textBox.y = Game.HEIGHT * 0.5 - textBox.height * 0.5;
		}

		/* Advances the transition by a frame */
		public function main():void{
			// fade in text and delay
			if(alpha == 1 && textBox.visible){
				if(textCount){
					if(textBox.alpha < 1){
						textBox.alpha += FADE_STEP;
						if(textBox.alpha >= 1) textBox.alpha = 1;
					} else {
						textCount--;
					}
				} else {
					if(textBox.alpha > 0){
						textBox.alpha -= FADE_STEP;
						if(textBox.alpha <= 0){
							textBox.alpha = 0;
							textBox.visible = false;
						}
					}
				}
			// fade in, callback, fade out, callback
			} else {
				if(dir > 0){
					alpha += FADE_STEP;
					if(alpha >= 1){
						alpha = 1;
						dir = -1;
						changeOverCallback();
					}
				} else if(dir < 0){
					alpha -= FADE_STEP;
					if(alpha <= 0){
						dir = 0;
						alpha = 0;
						active = false;
						graphics.clear();
						changeOverCallback = null;
						// note: cleared here, so the call to completeCallback below never happens
						completeCallback = null;						
						for (var i:int = 0; i < buttons.length; i++) {
							var b:MovieClip = buttons[i];
							b.visible = buttonsVisible[i];
						}
						if(Boolean(completeCallback)) completeCallback();
					}
				}
			}
		}
		
		/* Initiate a transition
		 *
		 * An empty text skips the text. skipToBlack starts at full black, changeOverCallback is then called
		 * before this returns */
		public function init(changeOverCallback:Function, completeCallback:Function = null, text:String = "", skipToBlack:Boolean = false, forceComplete:Boolean = false):void{
			this.changeOverCallback = changeOverCallback;
			this.completeCallback = completeCallback;
			this.forceComplete = forceComplete;
			active = true;
			graphics.beginFill(0);
			// as wide as the view can get, it may change width during the fade
			graphics.drawRect(0, 0, Game.MAX_WIDTH, Game.MAX_HEIGHT);
			graphics.endFill();
			if(skipToBlack){
				dir = -1;
				alpha = 1;
				changeOverCallback();
			} else {
				dir = 1;
				alpha = 0;
			}
			if(text != ""){
				textCount = TEXT_DELAY;
				textBox.text = text;
				textBox.visible = true;
				textBox.alpha = 0;
			}
			buttonsVisible = [];
			for (var i:int = 0; i < buttons.length; i++) {
				var b:MovieClip = buttons[i];
				buttonsVisible[i] = b.visible;
				b.visible = false;
			}
		}
		
	}

}