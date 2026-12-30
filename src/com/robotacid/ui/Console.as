package com.robotacid.ui {
	import com.robotacid.gfx.BlitClip;
	import com.robotacid.ui.TextBox;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.events.Event;
	import flash.external.ExternalInterface;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	
	/**
	 * Used to print out events that occur in the game, it simulates the look of a TextBox.
	 *
	 * Scrolls new lines of text in by buffering them to images and then scrolling them in
	 * and shifting the image of the old messages out
	 *
	 * Made by Game.init() and shown along the bottom of the view, LINES lines of text high. It
	 * animates itself on ENTER_FRAME, so it keeps moving in menus and dialogs. Everything printed is
	 * also kept as text in "log" until the game is reset.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Console extends Bitmap{
		
		// 1: text moves down and the newest line is on top, -1: text moves up and the newest is at the bottom
		public var targetScrollDir:int;
		public var log:String; // everything printed since the last reset, each line ending in \n
		public var logLines:int; // number of lines in log
		
		// lines waiting to scroll in, as a queue: new lines go in at the front, the last one is shown next.
		// lineWidthBuffer holds the x position for the cursor after each of those lines
		private var lineBuffer:Vector.<BitmapData>;
		private var lineWidthBuffer:Vector.<Number>;
		private var border:BitmapData; // a frame with a clear middle, drawn again after every scroll
		private var textBox:TextBox; // never displayed, turns a line of text into an image
		// the blinking cursor after the newest line
		private var insertionPoint:BlitClip;
		private var insertionPointPos:Point;
		private var insertionPointRect:Rectangle;
		private var scrollPoint:Point; // where the line that is scrolling in is drawn
		private var point:Point;
		private var scrollSpeed:Number;
		private var scrollDir:int; // direction in use, follows targetScrollDir once nothing is scrolling
		private var scrolling:Boolean;
		private var insertionPointFrame:int;
		
		public static const LINES:int = 3;
		public static const HEIGHT:Number = 35
		public static const BACKGROUND_COL:uint = 0xFF111111;
		public static const BORDER_COL:uint = 0xFF999999;
		public static const SCROLL_SPEED_MAX:Number = 4; // pixels per frame
		public static const LINE_SPACING:Number = 11;
		// resting y position of the bottom line, used when text scrolls upwards
		public static const SCROLL_UP_STOP_Y:Number = HEIGHT - (LINE_SPACING + 2);
		
		public function Console() {
			super(new BitmapData(Game.WIDTH, HEIGHT, true, BACKGROUND_COL));
			lineBuffer = new Vector.<BitmapData>();
			lineWidthBuffer = new Vector.<Number>();
			point = new Point();
			border = bitmapData.clone();
			border.fillRect(bitmapData.rect, BORDER_COL);
			border.fillRect(new Rectangle(1, 1, bitmapData.width - 2, bitmapData.height - 2), 0x0);
			textBox = new TextBox(Game.WIDTH, LINE_SPACING + 1, BACKGROUND_COL, BACKGROUND_COL);
			textBox.wordWrap = false;
			insertionPoint = Game.renderer.insertionPointBlit;
			insertionPointRect = insertionPoint.rect.clone();
			log = "";
			logLines = 0;
			
			// by default, console text scrolls in upwards
			scrollDir = targetScrollDir = UserData.settings.consoleScrollDir;
			insertionPointPos = new Point();
			scrollPoint = new Point();
			if(scrollDir == 1){
				scrollPoint.y = 0;
				insertionPointPos.y = 3;
			} else if(scrollDir == -1){
				scrollPoint.y = SCROLL_UP_STOP_Y;
				insertionPointPos.y = SCROLL_UP_STOP_Y + 3;
			}
			
			addEventListener(Event.ENTER_FRAME, main, false, 0, true);
		}
		
		/* Makes the console as wide as the view, keeping the text it shows. Called by Game when the window
		 * changes shape */
		public function fitView():void{
			var w:int = Game.WIDTH;
			if(bitmapData.width == w) return;
			var old:BitmapData = bitmapData;
			var fresh:BitmapData = new BitmapData(w, HEIGHT, true, BACKGROUND_COL);
			fresh.copyPixels(old, old.rect, new Point());
			// rub out the old right hand border
			if(w > old.width) fresh.fillRect(new Rectangle(old.width - 1, 1, 1, HEIGHT - 2), BACKGROUND_COL);
			border = fresh.clone();
			border.fillRect(border.rect, BORDER_COL);
			border.fillRect(new Rectangle(1, 1, w - 2, HEIGHT - 2), 0x0);
			fresh.copyPixels(border, border.rect, new Point(), null, null, true);
			bitmapData = fresh;
			old.dispose();
			var str:String = textBox.text;
			textBox = new TextBox(w, LINE_SPACING + 1, BACKGROUND_COL, BACKGROUND_COL);
			textBox.wordWrap = false;
			if(str) textBox.text = str;
		}

		/* Runs every frame. Scrolls the oldest waiting line in, then starts on the next one, and animates
		 * the cursor when there is nothing left to scroll */
		public function main(e:Event = null):void{
			// scrollPoint is moved away from its resting position by print(), each frame here brings it
			// closer until the line is fully in view
			if(scrollDir == 1){
				if(scrollPoint.y < 0){
					scrollSpeed = SCROLL_SPEED_MAX;
					if( -scrollPoint.y < SCROLL_SPEED_MAX) scrollSpeed = -scrollPoint.y;
					bitmapData.scroll(0, scrollSpeed);
					scrollPoint.y += scrollSpeed;
					bitmapData.copyPixels(lineBuffer[lineBuffer.length - 1], textBox.bitmapData.rect, scrollPoint);
					// scrolling moved the border along with the text
					bitmapData.copyPixels(border, border.rect, point, null, null, true);
					
					if(scrollPoint.y == 0){
						lineBuffer.pop();
						lineWidthBuffer.pop();
						if(lineBuffer.length){
							scrollPoint.y = -LINE_SPACING;
							insertionPointPos.x = lineWidthBuffer[lineWidthBuffer.length - 1];
						}
						else scrolling = false;
					}
				}
			} else if(scrollDir == -1){
				if(scrollPoint.y > SCROLL_UP_STOP_Y){
					scrollSpeed = -SCROLL_SPEED_MAX;
					if(scrollPoint.y < SCROLL_UP_STOP_Y + SCROLL_SPEED_MAX) scrollSpeed = SCROLL_UP_STOP_Y - scrollPoint.y;
					bitmapData.scroll(0, scrollSpeed);
					scrollPoint.y += scrollSpeed;
					bitmapData.copyPixels(lineBuffer[lineBuffer.length - 1], textBox.bitmapData.rect, scrollPoint);
					bitmapData.copyPixels(border, border.rect, point, null, null, true);
					
					if(scrollPoint.y == SCROLL_UP_STOP_Y){
						lineBuffer.pop();
						lineWidthBuffer.pop();
						if(lineBuffer.length){
							scrollPoint.y = SCROLL_UP_STOP_Y + LINE_SPACING;
							insertionPointPos.x = lineWidthBuffer[lineWidthBuffer.length - 1];
						}
						else scrolling = false;
					}
				}
			}
			if(!scrolling){
				// animate a glowing cursor after the last entry
				insertionPoint.x = insertionPointRect.x = insertionPointPos.x;
				insertionPoint.y = insertionPointRect.y = insertionPointPos.y;
				bitmapData.fillRect(insertionPointRect, BACKGROUND_COL);
				insertionPoint.render(bitmapData, insertionPointFrame++);
				if(insertionPointFrame >= insertionPoint.totalFrames) insertionPointFrame = 0;
				
				// wait until scrolling has stopped before switching the direction of text
				if(targetScrollDir != scrollDir){
					scrollDir = targetScrollDir;
					if(scrollDir == 1){
						scrollPoint.y = 0;
						insertionPointPos.y = 3;
					} else if(scrollDir == -1){
						scrollPoint.y = SCROLL_UP_STOP_Y;
						insertionPointPos.y = SCROLL_UP_STOP_Y + 3;
					}
					print("console scroll direction changed");
				}
			}
		}
		
		/* Adds a new image of a line of text to the buffer. A string with line breaks in it is printed as
		 * several lines. On a web page that allows it, the page's printToLog() is called with the line */
		public function print(str:String):void{
			// catch multiple lines here, split and recurse
			str = str.toUpperCase();
			if(str.indexOf("\n") > -1){
				var printList:Array = str.split("\n");
				while(printList.length) print(printList.shift());
				return;
			}
			textBox.text = str;
			lineBuffer.unshift(textBox.bitmapData.clone());
			lineWidthBuffer.unshift(textBox.lineWidths[0] + textBox.tracking + 2);
			// at rest: move the scroll position out by a line so main() starts to scroll
			if(scrollDir == 1){
				if(scrollPoint.y == 0) scrollPoint.y = -LINE_SPACING * scrollDir;
			} else if(scrollDir == -1){
				if(scrollPoint.y == SCROLL_UP_STOP_Y) scrollPoint.y = SCROLL_UP_STOP_Y + LINE_SPACING;
			}
			// rub out the cursor before it is scrolled away with the text
			if(!scrolling){
				insertionPointRect.x = insertionPoint.x;
				insertionPointRect.y = insertionPoint.y;
				insertionPointFrame = 0;
				bitmapData.fillRect(insertionPointRect, BACKGROUND_COL);
			}
			insertionPointPos.x = lineWidthBuffer[lineWidthBuffer.length - 1];
			scrolling = true;
			if(Game.allowScriptAccess){
				ExternalInterface.call("printToLog", str);
			}
			log += str + "\n";
			logLines++;
		}
		
		/* Return the last "lines" number of prints to the log, in the order the console shows them: newest
		 * first when text scrolls down, newest last when it scrolls up */
		public function getLog(lines:int):String{
			if(log.length == 0) return "";
			var list:Array = [];
			// wind back from end of log
			var end:int = log.length - 1;
			var start:int;
			do{
				start = log.lastIndexOf("\n", end - 1);
				if(scrollDir == -1) list.unshift(log.substring(start + 1, end));
				else list.push(log.substring(start + 1, end));
				end = start;
			} while(start > -1 && --lines);
			return list.join("\n");
		}
		
		/* Changes the scrolling behaviour of the console. Takes effect when the current scroll is finished */
		public function toggleScrollDir():void{
			if(targetScrollDir == -1) targetScrollDir = 1;
			else targetScrollDir = -1;
		}
		
	}

}