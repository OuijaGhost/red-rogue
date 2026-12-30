package com.robotacid.engine {
	import com.adobe.serialization.json.JSON;
	import com.robotacid.ai.Brain;
	import com.robotacid.gfx.WritingBlit;
	import com.robotacid.phys.Collider;
	import com.robotacid.util.Rng;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	import flash.display.Sprite;
	import flash.geom.Rectangle;
	import flash.utils.ByteArray;
	
	/**
	 * Messages left by the Balrog and Minion on the walls of the dungeons.
	 *
	 * Some messages have special powers
	 *
	 * Placed by Map.createWritings(), which picks texts from story.json. The strange letters on the wall are
	 * painted into the background once per level by renderWritings(). The entity itself is invisible, it
	 * waits for the player to press up and prints the text to the console
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Writing extends Entity {
		
		public var text:String;
		// where the text is in story, story[level][index]. level starts at 0 for the first dungeon level
		public var level:int;
		public var index:int;
		public var rect:Rectangle; // 3 tiles wide, in pixels, where it can be read from
		public var firstReading:Boolean; // becomes true once it has been read
		
		private var read:Boolean; // already read during this press of up
		
		// all writings on the current level, emptied by Map.createWritings()
		public static var writings:Vector.<Writing>;
		// [level][index] like story, each a comma separated list of letter shapes, see getCode()
		public static var storyCharCodes:Array;
		
		// names
		public static const MESSAGE:int = 0;
		public static const ELBERETH:int = 1; // scares off monsters
		
		public static const CHAR_TOTAL:int = 7; // letters per writing, whatever the length of the text
		
		[Embed(source = "story.json", mimeType = "application/octet-stream")] public static var storyData:Class;
		public static var story:Array;
		
		/* mapX and mapY are in tiles, the middle of the writing. The caller has to set mapZ */
		public function Writing(mapX:int, mapY:int, text:String, level:int, index:int) {
			this.mapX = mapX;
			this.mapY = mapY;
			this.text = text;
			this.level = level;
			this.index = index;
			if(text == "elbereth") name = ELBERETH;
			rect = new Rectangle((mapX - 1) * SCALE, mapY * SCALE, SCALE * 3, SCALE);
			super(new Sprite(), false, false);
			gfx.visible = false;
			callMain = true;
			addToEntities = true;
			firstReading = false;
			writings.push(this);
		}
		
		override public function main():void {
			var i:int, character:Character;
			if(game.player.actions & Collider.UP){
				if(
					!read &&
					game.player.collider.x + game.player.collider.width > rect.x &&
					rect.x + rect.width > game.player.collider.x &&
					game.player.collider.y + game.player.collider.height > rect.y &&
					rect.y + rect.height > game.player.collider.y
				){
					game.console.print("\"" + text + "\"");
					read = true;
					if(!firstReading){
						firstReading = true;
						if(name == ELBERETH){
							// summon a horror to attack any monster in range
							if(Brain.monsterCharacters.length){
								character = Brain.monsterCharacters[game.random.rangeInt(Brain.monsterCharacters.length)];
								var effect:Effect = new Effect(Effect.FEAR, game.player.level, Effect.EATEN, character);
							}
						}
					}
				}
			} else if(read){
				read = false;
			}
			if(name == ELBERETH){
				// make any monster targeting the player, run away
				if(
					game.player.collider.x + game.player.collider.width > rect.x &&
					rect.x + rect.width > game.player.collider.x &&
					game.player.collider.y + game.player.collider.height > rect.y &&
					rect.y + rect.height > game.player.collider.y
				){
					for(i = 0; i < Brain.monsterCharacters.length; i++){
						character = Brain.monsterCharacters[i];
						if(character.brain && character.brain.target && character.brain.state == Brain.ATTACK){
							character.brain.flee(character.brain.target);
						}
					}
				}
			}
			//Game.debug.drawRect(rect.x, rect.y, rect.width, rect.height);
		}
		
		/* Pre-render the writing graphics to the background bitmap
		 *
		 * Called by Game.setLevel() before the background is copied to start off the block layer, so that they
		 * show there as well */
		public static function renderWritings():void{
			var i:int;
			var writing:Writing, chars:Array;
			var underBlit:WritingBlit, overBlit:WritingBlit;
			
			for(i = 0; i < writings.length; i++){
				writing = writings[i];
				chars = storyCharCodes[writing.level][writing.index].split(",");
				underBlit = renderer.redWritingUnderBlit;
				overBlit = renderer.redWritingOverBlit;
				underBlit.chars = overBlit.chars = chars;
				underBlit.x = overBlit.x = writing.rect.x + 1;
				underBlit.y = overBlit.y = writing.rect.y;
				underBlit.render(renderer.backBitmapData);
				overBlit.render(renderer.backBitmapData);
			}
		}
		
		/* Reads the story texts and gives each a random set of letters. Must be called before the first level is
		 * made. The same state of random gives the same letters */
		public static function createStoryCharCodes(random:Rng):void{
			
			var byteArray:ByteArray = new storyData();
			story = com.adobe.serialization.json.JSON.decode(byteArray.readUTFBytes(byteArray.length));
			
			var i:int, j:int, k:int, m:int;
			var typeArray:Array, levelArray:Array;
			
			elberethCode = getCode(random);
			storyCharCodes = [];
			
			for(i = 0; i < story.length; i++){
				storyCharCodes[i] = [];
				levelArray = story[i];
				for(j = 0; j < levelArray.length; j++){
					storyCharCodes[i][j] = getCode(random, levelArray[j]);
				}
			}
		}
		
		/* Create a random sequence of shapes - a set code for "elbereth" is predetermined
		 *
		 * Returns CHAR_TOTAL numbers separated by commas, each a set of WritingBlit flags. Call it once without
		 * a text to make elberethCode */
		public static function getCode(random:Rng, str:String = ""):String{
			if(str == "elbereth") return elberethCode;
			var i:int;
			var code:String = code = "";
			for(i = 0; i < CHAR_TOTAL; i++){
				code += CHAR_SHAPES[random.rangeInt(CHAR_SHAPES.length)] + "";
				if(i < CHAR_TOTAL - 1) code += ",";
			}
			return code;
		}
		
		public static var elberethCode:String = "";
		
		/* Always want at least two lines, otherwise the writing looks a bit shit */
		public static const CHAR_SHAPES:Array = [
			WritingBlit.TOP_LEFT | WritingBlit.TOP_RIGHT | WritingBlit.BOTTOM_LEFT | WritingBlit.BOTTOM_RIGHT,
			WritingBlit.TOP_LEFT | WritingBlit.TOP_RIGHT | WritingBlit.BOTTOM_LEFT,
			WritingBlit.TOP_LEFT | WritingBlit.BOTTOM_LEFT | WritingBlit.BOTTOM_RIGHT,
			WritingBlit.TOP_RIGHT | WritingBlit.BOTTOM_LEFT | WritingBlit.BOTTOM_RIGHT,
			WritingBlit.TOP_LEFT | WritingBlit.TOP_RIGHT | WritingBlit.BOTTOM_RIGHT,
			WritingBlit.TOP_LEFT | WritingBlit.TOP_RIGHT,
			WritingBlit.BOTTOM_LEFT | WritingBlit.BOTTOM_RIGHT,
			WritingBlit.TOP_LEFT | WritingBlit.BOTTOM_RIGHT,
			WritingBlit.BOTTOM_LEFT | WritingBlit.TOP_RIGHT,
			WritingBlit.BOTTOM_LEFT | WritingBlit.TOP_LEFT,
			WritingBlit.BOTTOM_RIGHT | WritingBlit.TOP_RIGHT
		]
		
	}

}