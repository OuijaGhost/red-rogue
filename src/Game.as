package {
	import com.adobe.serialization.json.JSON;
	import com.robotacid.ai.Brain;
	import com.robotacid.ai.HorrorBrain;
	import com.robotacid.ai.Node;
	import com.robotacid.ai.PlayerBrain;
	import com.robotacid.level.Content;
	import com.robotacid.level.MapBitmap;
	import com.robotacid.level.Map;
	import com.robotacid.engine.*;
	import com.robotacid.geom.Pixel;
	import com.robotacid.geom.Trig;
	import com.robotacid.gfx.*;
	import com.robotacid.phys.Collider;
	import com.robotacid.phys.CollisionWorld;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.sound.SoundQueue;
	import com.robotacid.ui.Console;
	import com.robotacid.ui.Dialog;
	import com.robotacid.ui.Editor;
	import com.robotacid.ui.FileManager;
	import com.robotacid.ui.menu.DeathMenu;
	import com.robotacid.ui.menu.EditorMenuList;
	import com.robotacid.ui.menu.GameMenu;
	import com.robotacid.ui.menu.IconButton;
	import com.robotacid.ui.menu.Menu;
	import com.robotacid.ui.menu.MenuButton;
	import com.robotacid.ui.menu.MenuCarousel;
	import com.robotacid.ui.menu.MissileButton;
	import com.robotacid.ui.menu.PlayerConsumedMenu;
	import com.robotacid.ui.menu.QuestMenuList;
	import com.robotacid.ui.menu.QuestMenuOption;
	import com.robotacid.ui.menu.TitleMenu;
	import com.robotacid.ui.ProgressBar;
	import com.robotacid.ui.TextBox;
	import com.robotacid.ui.MiniMap;
	import com.robotacid.ui.Gamepad;
	import com.robotacid.ui.Key;
	import com.robotacid.ui.Transition;
	import com.robotacid.util.clips.stopClips;
	import com.robotacid.util.FPS;
	import com.robotacid.util.HiddenInt;
	import com.robotacid.util.misc.onScreen;
	import com.robotacid.util.LZW;
	import com.robotacid.util.RLE;
	import com.robotacid.util.Rng;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.system.Capabilities;
	import flash.system.fscommand;
	import flash.utils.getDefinitionByName;
	import flash.display.DisplayObject;
	import flash.display.DisplayObjectContainer;
	import flash.display.Graphics;
	import flash.display.MovieClip;
	import flash.display.Shape;
	import flash.display.Sprite;
	import flash.display.Stage;
	import flash.display.StageAlign;
	import flash.display.StageQuality;
	import flash.display.StageScaleMode;
	import flash.events.Event;
	import flash.events.KeyboardEvent;
	import flash.events.MouseEvent;
	import flash.external.ExternalInterface;
	import flash.geom.ColorTransform;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	import flash.media.Sound;
	import flash.net.SharedObject;
	import flash.text.TextField;
	import flash.ui.Keyboard;
	import flash.ui.Mouse;
	import flash.utils.ByteArray;
	import flash.utils.getTimer;
	
	/**
	 * Red Rogue
	 *
	 * A roguelike platform game
	 *
	 * This is the top level class that serves as a Controller to the rest of the code
	 *
	 * Preloader makes the only instance, which the rest of the code reaches through static "game"
	 * variables filled in by the constructor. What lives here:
	 *  - start up:   constructor, then addedToStage(), then init()
	 *  - new game:   reset() empties the stage and runs init() again on the same instance
	 *  - new level:  setLevel()
	 *  - each frame: main(), 30 times a second, switched by "state"
	 *  - the view:   fitView(), fitStage(), resizeView(), placeVertical(), layoutButtons()
	 *  - input:      mouse, touch and swipe handling, and the menu key. Other keys are in ui/Key
	 *
	 * Coordinates: the level is in pixels, or in tiles of SCALE (16) pixels when a name starts with "map".
	 * View coordinates run from 0, 0 to WIDTH, HEIGHT whatever the size of the window. This Sprite is
	 * scaled up to fill the window, so its mouseX and mouseY are already view coordinates.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	
	[SWF(width = "640", height = "480", frameRate="30", backgroundColor = "#000000")]
	
	public class Game extends Sprite {
		
		public static const VERSION_NUM:Number = 1.10;
		
		// development switches. TEST_BED_INIT starts in the editor's test level, ONLINE shows the title
		// screen and instructions first, CLEAR_SAVE throws away the saved game (not the settings) at start up
		public static const TEST_BED_INIT:Boolean = false;
		public static const ONLINE:Boolean = true;
		public static const CLEAR_SAVE:Boolean = false;
		// on-screen buttons and "tap" wording. On its own it means the app made by Main.as, which has a
		// fixed size picture. Together with "touch" the picture is fitted to the screen
		public static var MOBILE:Boolean = false;
		// the on-screen buttons of the mobile version on a touch screen in a web page (-Ptouch=1): unlike
		// the mobile app, the game still fits itself to the window there
		public static var touch:Boolean = false;
		// how much larger the on-screen buttons are drawn there, to be easy to hit with a finger
		public static const TOUCH_BUTTON_SCALE:int = 2;
		// a touch screen held upright: the picture sits at the top and the on-screen buttons move out of
		// it into a row underneath, leaving the rest of the screen free for swipes
		public static var portrait:Boolean = false;
		// the height of that row of buttons, in pixels of the game
		public static const PAD_HEIGHT:Number = 132;
		// the on-screen joystick in that row: where its middle is, how far it reaches and the size of its knob
		public static const STICK_X:Number = 70;
		public static const STICK_Y:Number = 60;
		public static const STICK_RADIUS:Number = 50;
		public static const STICK_KNOB:Number = 18;
		// touchPad holds the controls under an upright picture. It is a sibling of Game, not a child, as
		// Game's scrollRect cuts off anything drawn below the view
		public var stick:Sprite;
		public var stickKnob:Shape;
		public var stickHeld:Boolean = false;
		public var touchPad:Sprite;
		/* The room the on-screen menu button takes at the top right, which the menu's help text leaves clear */
		public static function get buttonSpace():Number{
			return (MOBILE && !portrait) ? 32 * (touch ? TOUCH_BUTTON_SCALE : 1) : 0;
		}
		
		public static var game:Game;
		public static var renderer:Renderer;
		// drawing surfaces over the level: debug is wiped every frame, debugStay never is
		public static var debug:Graphics;
		public static var debugStay:Graphics;
		// the open dialog window, or null
		public static var dialog:Dialog;
		
		// core engine objects
		public var player:Player;
		public var minion:Minion;
		public var balrog:Balrog;
		public var library:Library;
		public var map:Map;
		public var content:Content;
		// the portal the player arrives by, set while the level's portals are being created
		public var entrance:Portal;
		public var world:CollisionWorld;
		// for things that need not repeat. Level content uses Map.random, which follows the game's seed
		public var random:Rng;
		public var soundQueue:SoundQueue;
		public var sleep:Sleep;
		public var transition:Transition;
		public var editor:Editor;
		public var epilogue:Epilogue;
		
		// graphics
		public var mapTileManager:MapTileManager;
		public var lightMap:LightMap;
		public var lightning:Lightning;
		
		// ui
		public var gameMenu:GameMenu;
		public var deathMenu:DeathMenu;
		public var playerConsumedMenu:PlayerConsumedMenu;
		public var titleMenu:TitleMenu;
		public var menuButton:MenuButton;
		public var missileButton:MissileButton;
		public var searchButton:IconButton;
		public var disarmButton:IconButton;
		
		public var focusPrompt:Sprite;
		public var titleGfx:Sprite;
		public var miniMapHolder:Sprite;
		public var console:Console;
		public var confusionOverlayHolder:Sprite;
		public var menuCarousel:MenuCarousel;
		public var miniMap:MiniMap;
		public var playerActionBar:ProgressBar;
		public var playerHealthBar:ProgressBar;
		public var playerXpBar:ProgressBar;
		public var levelNumGfx:MovieClip;
		public var minionHealthBar:ProgressBar;
		public var enemyHealthBar:ProgressBar;
		public var livesPanel:LivesPanel;
		public var keyItemStatus:Sprite;
		public var fpsText:TextBox;
		public var titlePressMenuText:TextBox
		public var instructions:MovieClip;
		public var instructionsHolder:Sprite;
		
		// debug
		public var info:TextField;
		
		// lists
		// what is alive in the current level. Entities put themselves in, main() updates each list and drops
		// those with active set to false
		public var entities:Vector.<Entity>;
		public var items:Array;
		public var torches:Vector.<Torch>;
		public var effects:Vector.<Effect>;
		public var portals:Vector.<Portal>;
		public var chaosWalls:Vector.<ChaosWall>;
		public var explosions:Vector.<Explosion>;
		
		// states
		// one of the states below (GAME, MENU...). The "previous" ones are what to go back to when the focus
		// prompt or the instructions close
		public var state:int;
		public var focusPreviousState:int;
		public var instructionsPreviousState:int;
		// frameCount only moves on when the level does (not when paused), actualFrameCount moves every frame
		public var frameCount:int;
		public var actualFrameCount:int;
		public var paused:Boolean;
		public var shakeDirX:int;
		public var shakeDirY:int;
		// limits which items can turn up, starts again at 1 when a game is started or continued
		public var deepestLevelReached:int;
		// show "click to play" on the first init(). autoStart is set by a launcher to skip it
		public var forceFocus:Boolean = true;
		public static var autoStart:Boolean = false;
		
		/* True when the game runs as its own program rather than inside a web page, where the browser
		 * wants a key press before fullscreen, file windows and the clipboard */
		public static function get standAlone():Boolean{
			return autoStart || Capabilities.playerType == "StandAlone" || Capabilities.playerType == "Desktop";
		}
		public static var debugStart:Boolean = false;
		// testing: with -Pdebug=1 -Ptour=N the game walks itself down N levels, a few seconds in each
		public static var tourLevels:int = 0;
		private var tourCount:int = 0;
		// testing: with -Pdebug=1 -Pselftest=1 the game saves its settings, writes a small file through
		// the launcher and closes itself, so a launcher can be checked without anyone at the controls
		public static var selfTest:Boolean = false;
		// frames counted: up to the self test, and between the passes that renew bitmap smoothing
		private var selfTestCount:int = 0;
		private var smoothCount:int = 0;
		// frames spent on each level of the tour (5 seconds)
		public static const TOUR_DELAY:int = 150;
		// open portals by Portal.hashKey, so that opening a second one of a kind closes the first
		public var portalHash:Object;
		// a mode where time only passes while the player acts, see main()
		public var dogmaticMode:Boolean;
		// a track chosen in the menu that plays everywhere, or null to follow the level
		public var playerSelectedMusic:String;
		// extra lives from the cheat code: those in hand, and how many may still be claimed
		public var lives:HiddenInt;
		public var livesAvailable:HiddenInt;
		public var multiplayer:Boolean;
		// true until the instructions have been shown once this session
		public var firstInstructions:Boolean;
		// true while a scripted ending scene is due or playing, see the end of setLevel()
		public var endGameEvent:Boolean;
		
		// mouse tracking
		// a finger on a touch screen arrives as the mouse. The two counts hold the actualFrameCount of the
		// last press and release
		public var mousePressed:Boolean;
		public var mousePressedCount:int;
		public var mouseReleasedCount:int;
		public var mouseVx:Number;
		public var mouseVy:Number;
		// the direction last returned by getMouseSwipe(), as Collider direction flags
		public var mouseSwipeSent:int;
		public var mouseSwipeCount:int;
		public var mouseSwipeDelay:int;
		private var lastMouseX:Number;
		private var lastMouseY:Number;
		private var mouseDownX:Number;
		private var mouseDownY:Number;
		// frames since the mouse last moved, the pointer is hidden at HIDE_MOUSE_FRAMES
		private var hideMouseFrames:int;
		
		public static const MOUSE_SWIPE_DELAY_DEFAULT:int = 4;
		// turns an angle in radians into 32nds of a circle
		public static const MOUSE_SWIPE_SEGMENT:Number = 32 / (Math.PI * 2);
		
		// temp variables
		private var i:int;
		public static var point:Point = new Point();
		
		// CONSTANTS
		
		// pixels to a tile
		public static const SCALE:Number = 16;
		public static const INV_SCALE:Number = 1.0 / 16;
		
		// states
		// GAME is the only state in which the level runs. MENU, DIALOG, INSTRUCTIONS and UNFOCUSED freeze it
		// and are laid over it. TITLE and EPILOGUE stand alone.
		//  GAME <-> MENU            menuToggle(), the menu key or button
		//  any -> DIALOG            Dialog, which puts back the state it found
		//  any -> UNFOCUSED         onFocusLost(), and back in onFocus()
		//  any -> INSTRUCTIONS      initInstructions(), and back in clearInstructions()
		//  TITLE <-> GAME           TitleMenu, or quitting from the menu, by way of reset()
		//  GAME -> EPILOGUE -> GAME epilogueInit(), then Epilogue starts a new game
		public static const GAME:int = 0;
		public static const MENU:int = 1;
		public static const DIALOG:int = 2;
		public static const TITLE:int = 3;
		public static const INSTRUCTIONS:int = 4;
		public static const EPILOGUE:int = 5;
		public static const UNFOCUSED:int = 6;
		
		// the view is always HEIGHT tall, WIDTH is chosen from the shape of the window by fitView()
		// and follows the window as it changes shape - see resizeView()
public static var WIDTH:Number = 320;
		public static const MIN_WIDTH:Number = 320;
		// 576 is 2.4 times the height: enough for 21:9 screens, which are a little wider than their name
		public static const MAX_WIDTH:Number = 576;
		// HEIGHT is 240 except on a touch screen held upright, where the picture grows downwards to fill the screen
		public static var HEIGHT:Number = 240;
		public static const MIN_HEIGHT:Number = 240;
		public static const MAX_HEIGHT:Number = 600;
		/* How far down the 240 tall screens (title, menus, instructions) sit to be in the middle of a taller view */
		public static function get viewTop():int{
			return (HEIGHT - MIN_HEIGHT) >> 1;
		}
		
		// game key properties
		// indexes into Key.custom, the keys the player has chosen
		public static const UP_KEY:int = 0;
		public static const DOWN_KEY:int = 1;
		public static const LEFT_KEY:int = 2;
		public static const RIGHT_KEY:int = 3;
		public static const MENU_KEY:int = 4;
		
		public static const MAX_LEVEL:int = 20;
		
		// the top of the message console, which fills the bottom of the view. The level is shown above it
		public static var CONSOLE_Y:Number = HEIGHT - Console.HEIGHT;
		// health bars glow at or below this fraction
		public static const HEALTH_GLOW_RATIO:Number = 0.3;
		public static const DEFAULT_BAR_COL:uint = 0xFFCCCCCC;
		public static const DISABLED_BAR_COL:uint = 0xFFAA0000;
		public static const GLOW_BAR_COL:uint = 0xAA0000;
		// keeps only the red of an image, a little darker: used on white text
		public static const RED_COL:ColorTransform = new ColorTransform(1, 0, 0, 1, -85);
		public static const HIDE_MOUSE_FRAMES:int = 45;
		
		// tiles from the player at which a sound can no longer be heard, sideways counts for more
		public static const SOUND_DIST_MAX:int = 12;
		public static const INV_SOUND_DIST_MAX:Number = 1.0 / SOUND_DIST_MAX;
		public static const SOUND_HORIZ_DIST_MULTIPLIER:Number = 1.5;
		
		public static var fullscreenOn:Boolean;
		public static var allowScriptAccess:Boolean;
		
		/* Loads the stats and the save and builds everything that lasts for the whole session. What is on
		 * screen is made in init(), once there is a stage. The order matters:
		 *  1. static game references, as nearly every class below uses them
		 *  2. Character.stats and Item.stats, which UserData.initGameState() reads
		 *  3. UserData, whose settings decide the view width and the first state
		 *  4. Library, then Renderer, which draws its blits from the library
		 * Preloader calls fitView() before this, so WIDTH is already right for the window */
		public function Game():void {
			
			game = this;
			UserData.game = this;
			Entity.game = this;
			LightMap.game = this;
			Effect.game = this;
			FX.game = this;
			Map.game = this;
			Content.game = this;
			Brain.game = this;
			MapBitmap.game = this;
			Lightning.game = this;
			ItemMovieClip.game = this;
			SceneManager.game = this;
			QuestMenuList.game = this;
			QuestMenuOption.game = this;
			Dialog.game = this;
			EditorMenuList.game = this;
			Menu.game = this;
			MenuButton.game = this;
			MissileButton.game = this;
			IconButton.game = this;
			actualFrameCount = 1;
			
			// detect allowScriptAccess for tracking
			allowScriptAccess = ExternalInterface.available;
			if(allowScriptAccess){
				try{
					ExternalInterface.call("");
				} catch(e:Error){
					allowScriptAccess = false;
				}
			}
			
			random = new Rng();
			
			var byteArray:ByteArray;
			
			byteArray = new Character.statsData();
			Character.stats = com.adobe.serialization.json.JSON.decode(byteArray.readUTFBytes(byteArray.length));
			
			byteArray = new Item.statsData();
			Item.stats = com.adobe.serialization.json.JSON.decode(byteArray.readUTFBytes(byteArray.length));
			
			// init UserData
			UserData.initSettings();
			UserData.initGameState();
			UserData.pull();
			// the original 320 wide view can be chosen in the options
			if(!UserData.settings.wideView) WIDTH = MIN_WIDTH;
if(CLEAR_SAVE) UserData.gameState.dead = true;
			// check the game is alive
			// Player.death() marks the save as dead, so that closing the game does not undo a death
			if(UserData.gameState.dead) UserData.initGameState();
			
			// misc static settings
			Map.seed = UserData.settings.randomSeed;
			Menu.moveDelay = UserData.settings.menuMoveSpeed;
			dogmaticMode = UserData.settings.dogmaticMode;
			multiplayer = UserData.settings.multiplayer;
			
			endGameEvent = false;
			
			firstInstructions = ONLINE;
			// a player whose soul was consumed gets no title screen, only a view of the balrog
			state = (!ONLINE || UserData.settings.playerConsumed || TEST_BED_INIT) ? GAME : TITLE;
			
			library = new Library;
			
			renderer = new Renderer(this);
			renderer.init();
			
			// what particles fall through. Drips do land on ledges
			DebrisFX.IGNORE_PROPERTIES = (
				Collider.CHARACTER | Collider.LEDGE | Collider.LADDER | Collider.HEAD | Collider.CORPSE
			);
			DripFX.IGNORE_PROPERTIES = (
				Collider.CHARACTER | Collider.LADDER | Collider.HEAD | Collider.CORPSE
			);
			
			// enchantments never picked at random for an item
			Effect.BANNED_RANDOM_ENCHANTMENTS[Effect.PORTAL] = true;
			Effect.BANNED_RANDOM_ENCHANTMENTS[Effect.NULL] = true;
			Effect.BANNED_RANDOM_ENCHANTMENTS[Effect.CHAOS] = true;
			Effect.BANNED_RANDOM_ENCHANTMENTS[Effect.IDENTIFY] = true;
			Effect.BANNED_RANDOM_ENCHANTMENTS[Effect.HOLY] = true;
			Effect.BANNED_RANDOM_ENCHANTMENTS[Effect.FEMALE_POLYMORPH] = true;
			
			TextBox.init();
			MapTileConverter.init();
			ProgressBar.initGlowTable();
			
			sleep = new Sleep(this, renderer);
			
			transition = new Transition();
			
			lightning = new Lightning();
			
			editor = new Editor(this, renderer);
			
			FPS.start();
			
			// SOUND INIT
			SoundManager.init();
			soundQueue = new SoundQueue();
			
			lives = new HiddenInt();
			livesAvailable = new HiddenInt(UserData.settings.livesAvailable);
			
			trackEvent("load complete");
			
			if (stage) addedToStage();
			else addEventListener(Event.ADDED_TO_STAGE, addedToStage);
		}
		
		/* The second part of start up, everything that needs the stage: input, launch flags, fitting the view
		 * to the window. Then init() makes the first screen */
		private function addedToStage(e:Event = null):void{
			removeEventListener(Event.ADDED_TO_STAGE, init);
			
			// KEYS INIT
			// Key and Gamepad are static and must only be set up once
			if(!Key.initialized){
				Key.init(stage);
				Key.custom = UserData.settings.customKeys.slice();
				Key.hotKeyTotal = 10;
				Gamepad.init(stage, UserData.settings.padBindings);
				// options from whatever started the game (ruffle -Pautostart=1 -Ppad=32:a,70:b)
				try{
					var launchParams:Object = stage.loaderInfo.parameters;
					// autostart=1  started by a launcher as a program of its own: no "click to play", see standAlone
					// debug=1      adds the debug menu and the fps counter
					// touch=1      on-screen buttons and joystick, the web page asks for this on a touch screen
					// files=1      saved files are written to the player's output for the launcher to collect
					// tour=N       only with debug=1: walks down N levels by itself
					// selftest=1   only with debug=1: saves, writes selftest.txt and closes
					// pad=32:a,... key code:button name pairs, so that prompts name controller buttons
					autoStart = launchParams.autostart == "1";
					debugStart = launchParams.debug == "1";
					if(launchParams.touch == "1") MOBILE = touch = true;
					// the launcher writes screenshots, logs and so on to a folder itself
					FileManager.sendToLauncher = launchParams.files == "1";
					FileManager.sentCallback = fileSent;
					if(debugStart) tourLevels = int(launchParams.tour);
					selfTest = debugStart && launchParams.selftest == "1";
					Key.setPadNames(launchParams.pad);
				} catch(e:Error){}
				// as its own program (Adobe AIR) there is no launcher and no page to click on
				if(FileManager.air){
					autoStart = true;
					FileManager.sentCallback = fileSent;
					// as an app on a phone or tablet: the on-screen buttons, and the screen stays on
					var os:String = Capabilities.version.substr(0, 3);
					if(os == "AND" || os == "IOS"){
						MOBILE = touch = true;
						try{
							// AIR classes are only ever looked up by name. The same swf runs where they do not exist
							(getDefinitionByName("flash.desktop.NativeApplication") as Class)["nativeApplication"].systemIdleMode = "keepAwake";
						} catch(e:Error){}
					}
					// words after the program's name on a command line: "RedRogue windowed"
					try{
						(getDefinitionByName("flash.desktop.NativeApplication") as Class)["nativeApplication"].addEventListener("invoke", airInvoked);
					} catch(e:Error){}
				}
}
			
			// GRAPHICS INIT
			
			if(MOBILE && !touch){
				// Main.as set the size of the screen, nothing is fitted here
				scaleX = scaleY = 2;
			} else {
				// scrollRect cuts off what lies outside the view: the level's layers are always bigger than it
				scrollRect = new Rectangle(0, 0, WIDTH, HEIGHT);
				stage.addEventListener(Event.RESIZE, fitStage);
				addEventListener(Event.ADDED, smoothAdded);
				fitStage();
			}
			stage.quality = StageQuality.HIGH;
			applySmoothing();
			// no player menu on right click (play, rewind, quality...) - what the game offers is in its own options
			hidePlayerMenu(stage);
			
			// GAME INIT
			
			init();
		}
		
		/* FileManager wrote a file without asking where, so say where it went */
		private function fileSent(fileName:String):void{
			if(console) console.print("saved " + fileName.toLowerCase() + " to " + (FileManager.air ? FileManager.folderName : "the files folder"));
		}
		
		/* Under Adobe AIR this is told how the program was started. The game goes fullscreen, as the launchers
		 * do, unless "windowed" is on the command line. "selftest" does what -Pselftest=1 does for a launcher:
		 * saves the settings, writes a line about the screen to selftest.txt and closes, to check a build works */
		private var airStarted:Boolean = false;
		private function airInvoked(e:Event):void{
			// e is an InvokeEvent, read by name because that class only exists under AIR
			try{
				var args:Array = e["arguments"] as Array;
				if(args && args.indexOf("selftest") > -1) selfTest = true;
				// invoke comes again if the program is started twice, only the first may change to fullscreen
				if(!airStarted){
					airStarted = true;
					if(!(args && args.indexOf("windowed") > -1)){
						stage.displayState = "fullScreenInteractive";
						fullscreenOn = true;
					}
				}
			} catch(e:Error){}
		}
		
		/* Closes the game: Adobe AIR has its own way, a Flash player takes the old "quit" command */
		public static function quitProgram():void{
			try{
				var app:Class = getDefinitionByName("flash.desktop.NativeApplication") as Class;
				app["nativeApplication"].exit();
				return;
			} catch(e:Error){}
			fscommand("quit");
		}

		/* Takes away the player's own right click menu. Listening for the right click is what stops the menu
		 * opening; hiding the default items covers players that open one anyway */
		public static function hidePlayerMenu(stage:Stage):void{
			try{
				stage.showDefaultContextMenu = false;
				stage.addEventListener("rightClick", ignoreRightClick);
			} catch(e:Error){}
		}
		/* Nothing to do, being listened for is enough */
		private static function ignoreRightClick(e:Event):void{}

		/* Chooses how wide the view is from the shape of the window: 4:3 gives the original
		 * 320 pixels, wider windows show more of the level, up to 21:9.
		 *
		 * Called before Game is created, so everything starts out the right size */
		public static function fitView(stage:Stage):void{
			stage.scaleMode = StageScaleMode.NO_SCALE;
			stage.align = StageAlign.TOP_LEFT;
			WIDTH = widthFor(stage);
		}

		/* The view width that suits the shape of the window */
		public static function widthFor(stage:Stage):Number{
			var w:Number = stage.stageWidth;
			var h:Number = stage.stageHeight;
			// the window may have no size yet
			if(!(w > 0 && h > 0)) return WIDTH;
			// 0.01 keeps an exact shape such as 4:3 from rounding down a pixel, an even width can be halved
			var n:int = Math.floor(MIN_HEIGHT * w / h + 0.01);
			n -= n % 2;
			if(n < MIN_WIDTH) n = MIN_WIDTH;
			if(n > MAX_WIDTH) n = MAX_WIDTH;
			return n;
		}

		/* Changes the width of the view while the game is running - when the window changes shape,
		 * fullscreen is toggled or the "wide view" option is changed.
		 *
		 * The layers the level is drawn to are MAX_WIDTH wide from the start and only shown through
		 * a WIDTH wide window, so nothing the level's objects hold on to has to be replaced. What is
		 * left is to move or re-make the things laid out from the edges or the middle of the view */
		public function resizeView(n:Number, tall:Number = 240, force:Boolean = false):void{
			// "force" is for when the layout changes though the size does not (the screen was turned)
			if((MOBILE && !touch) || (n == WIDTH && tall == HEIGHT && !force)) return;
			WIDTH = n;
			HEIGHT = tall;
			CONSOLE_Y = HEIGHT - Console.HEIGHT;
			scrollRect = new Rectangle(0, 0, WIDTH, HEIGHT);
			// centers something in the view on a whole pixel. Each item below may not exist yet, or ever
			var mid:Function = function(d:DisplayObject):void{
				if(d) d.x = ((WIDTH - d.width) * 0.5) >> 0;
			};
			// in separate steps, so that a problem with one thing does not leave the rest out of place
			attempt("title", function():void{
				if(titleGfx) mid(titleGfx.getChildAt(0));
				mid(titlePressMenuText);
				if(focusPrompt){
					mid((focusPrompt.getChildAt(0) as Sprite).getChildAt(0));
					mid(focusPrompt.getChildAt(1));
				}
			});
			attempt("console", function():void{
				if(console) console.fitView();
				if(enemyHealthBar) enemyHealthBar.x = WIDTH - 32;
				if(fpsText) fpsText.x = WIDTH - (fpsText.width + 2);
			});
			attempt("menus", function():void{
				if(gameMenu) gameMenu.setWidth(WIDTH);
				if(deathMenu) deathMenu.setWidth(WIDTH);
				if(playerConsumedMenu) playerConsumedMenu.setWidth(WIDTH);
				if(titleMenu) titleMenu.setWidth(WIDTH);
				if(dialog) dialog.x = WIDTH * 0.5;
			});
			placeVertical();
			attempt("transition", function():void{
				if(transition) transition.fitView();
			});
			attempt("sleep", function():void{
				if(sleep) sleep.fitView();
			});
			attempt("instructions", function():void{
				if(instructions) instructions.x = ((WIDTH - MIN_WIDTH) * 0.5) >> 0;
				if(epilogue) epilogue.fitView();
			});
			attempt("player", function():void{
				if(player && player.brain is PlayerBrain) (player.brain as PlayerBrain).fitView();
			});
			attempt("camera", function():void{
				if(renderer){
					if(renderer.blockRect){
						renderer.blockRect.width = WIDTH;
						renderer.blockRect.height = HEIGHT - Console.HEIGHT;
					}
					if(renderer.camera){
						renderer.camera.viewWidth = WIDTH;
						renderer.camera.viewHeight = HEIGHT - Console.HEIGHT;
					}
					// jump to the new position, panning there would show the edge of what is drawn
					renderer.snapCamera = true;
				}
			});
			attempt("level", function():void{
				if(mapTileManager){
					mapTileManager.viewWidth = WIDTH;
					mapTileManager.tilesWidth = Math.ceil(WIDTH * INV_SCALE);
					mapTileManager.viewHeight = HEIGHT;
					mapTileManager.tilesHeight = Math.ceil(HEIGHT * INV_SCALE);
					// after tilesWidth and tilesHeight, which the light map measures itself by
					if(lightMap) lightMap.fitView();
					// makes its next main() load or drop tiles on every side, not just where the view scrolled
					mapTileManager.refit = true;
				}
			});
			attempt("drawing", function():void{
				// the level is only drawn while the game is running, draw it now if it is on show
				// behind a menu or a dialog
				if(
					(state == MENU || state == DIALOG || state == INSTRUCTIONS || state == UNFOCUSED) &&
					transition && !transition.active && player && map && mapTileManager && lightMap &&
					renderer && renderer.bitmap && renderer.bitmap.parent
				) renderer.main();
			});
		}

		private static var reportedErrors:Object = {};
		
		/* Runs a step of the layout and reports an error in it, instead of letting it stop everything else */
		private static function attempt(what:String, step:Function):void{
			try{
				step();
			} catch(e:Error){
				reportError("screen layout, " + what, e);
			}
		}
		
		/* Notes an error the game can carry on from, once for each place: in the player's own output (the
		 * launcher's window, the browser's console) and in the game's console. trace() is fetched by name because
		 * build.sh leaves out ordinary trace calls. This must never cause an error itself */
		public static function reportError(what:String, e:Error):void{
			if(reportedErrors[what]) return;
			reportedErrors[what] = true;
			try{
				(getDefinitionByName("trace") as Function)("Red Rogue error in " + what + ": " + (e.getStackTrace() || e));
			} catch(e2:Error){}
			try{
				if(game && game.console) game.console.print("error in " + what);
			} catch(e3:Error){}
		}

		/* Fits the game to the window: widens or narrows the view to the window's shape, scales it to fill
		 * the window and centers it, leaving black bars where the shapes differ */
		public function fitStage(e:Event = null):void{
			// Works in this order: which way up, how tall the view is, how wide, then the scale and position.
			// Safe to call at any time, it also runs when a view option is changed
			if((MOBILE && !touch) || !stage) return;
			// held upright, a touch screen gets the original 320 wide view with the buttons underneath
			var tall:Boolean = touch && stage.stageHeight > stage.stageWidth;
			var turned:Boolean = tall != portrait;
			portrait = tall;
			var s:Number, tallView:Number = MIN_HEIGHT;
			if(portrait){
				// the picture is as wide as the screen and as tall as fits above the row of controls
				s = Math.min(stage.stageWidth / MIN_WIDTH, stage.stageHeight / (MIN_HEIGHT + PAD_HEIGHT));
				if(UserData.settings.wholeScale && s >= 1) s = Math.floor(s);
				if(s > 0){
					tallView = Math.floor(stage.stageHeight / s) - PAD_HEIGHT;
					tallView -= tallView % 2;
					if(tallView < MIN_HEIGHT) tallView = MIN_HEIGHT;
					if(tallView > MAX_HEIGHT) tallView = MAX_HEIGHT;
				}
			}
			resizeView((!portrait && UserData.settings.wideView) ? widthFor(stage) : MIN_WIDTH, tallView, turned);
			var full:Number = HEIGHT + (portrait ? PAD_HEIGHT : 0);
			// scale by whichever of width and height runs out first
			s = Math.min(stage.stageWidth / WIDTH, stage.stageHeight / full);
			if(!(s > 0)) s = 2;
			// whole number scales keep every pixel the same size
			if(UserData.settings.wholeScale && s >= 1) s = Math.floor(s);
			scaleX = scaleY = s;
			x = Math.round((stage.stageWidth - WIDTH * s) * 0.5);
			y = Math.round((stage.stageHeight - full * s) * 0.5);
			layoutButtons();
			applySmoothing();
		}
		
		/* Sets how far down everything sits that is laid out from the top, middle or bottom of the view */
		public function placeVertical():void{
			try{
				var top:int = viewTop;
				if(titleGfx) titleGfx.y = top;
				if(titlePressMenuText) titlePressMenuText.y = top + (MIN_HEIGHT * 0.5) + 10;
				if(focusPrompt) focusPrompt.y = top;
				if(console) console.y = CONSOLE_Y;
				// the bars above the console move together
				if(playerHealthBar){
					// 22 is the gap between the console and the top of the health bar, as in init()
					var dy:Number = (CONSOLE_Y - 22) - playerHealthBar.y;
					if(dy != 0){
						var bars:Array = [playerHealthBar, minionHealthBar, playerXpBar, playerActionBar, enemyHealthBar];
						for(var i:int = 0; i < bars.length; i++) if(bars[i]) bars[i].y += dy;
					}
				}
				if(fpsText) fpsText.y = HEIGHT - (fpsText.height + 2);
				if(menuCarousel) menuCarousel.y = top;
				if(dialog) dialog.y = HEIGHT * 0.5;
				if(instructions) instructions.y = top;
			} catch(e:Error){
				reportError("screen layout, vertical", e);
			}
		}
		
		/* The on-screen joystick, drawn in the plain boxed style of the game's own buttons. It works the
		 * same swipe controls as a finger anywhere else on the screen: push it the way a swipe would go */
		private function createStick():void{
			stick = new Sprite();
			stick.x = STICK_X;
			stick.y = STICK_Y;
			stick.graphics.lineStyle(2, 0xFFFFFF);
			stick.graphics.beginFill(0x000000);
			stick.graphics.drawCircle(0, 0, STICK_RADIUS);
			// graphics are drawn around the middle of the joystick, so stick.mouseX, mouseY are from there too
			stick.graphics.endFill();
			// a mark for each way it can be pushed
			stick.graphics.lineStyle(2, 0x999999);
			var d:Number = STICK_RADIUS - 9;
			stick.graphics.moveTo(-4, -d + 4); stick.graphics.lineTo(0, -d); stick.graphics.lineTo(4, -d + 4);
			stick.graphics.moveTo(-4, d - 4); stick.graphics.lineTo(0, d); stick.graphics.lineTo(4, d - 4);
			stick.graphics.moveTo(-d + 4, -4); stick.graphics.lineTo(-d, 0); stick.graphics.lineTo(-d + 4, 4);
			stick.graphics.moveTo(d - 4, -4); stick.graphics.lineTo(d, 0); stick.graphics.lineTo(d - 4, 4);
			stickKnob = new Shape();
			stickKnob.graphics.lineStyle(2, 0xFFFFFF);
			stickKnob.graphics.beginFill(0x666666);
			stickKnob.graphics.drawCircle(0, 0, STICK_KNOB);
			stickKnob.graphics.endFill();
			stick.addChild(stickKnob);
		}
		
		/* Moves the joystick's knob under the finger holding it, or back to the middle */
		private function updateStick():void{
			if(!stick || !stickKnob) return;
			if(!mousePressed) stickHeld = false;
			if(stickHeld && stick.parent){
				// follow the finger, but keep the knob inside the ring
				var vx:Number = stick.mouseX;
				var vy:Number = stick.mouseY;
				var len:Number = Math.sqrt(vx * vx + vy * vy);
				var reach:Number = STICK_RADIUS - STICK_KNOB;
				if(len > reach){
					vx *= reach / len;
					vy *= reach / len;
				}
				stickKnob.x = vx;
				stickKnob.y = vy;
			} else {
				stickKnob.x = stickKnob.y = 0;
			}
		}
		
		/* Puts the on-screen buttons where they belong: down the right hand side of the picture, with the
		 * shoot button on the left - or, on a touch screen held upright, in a row underneath the picture */
		public function layoutButtons():void{
			if(!menuButton || !missileButton || !searchButton || !disarmButton) return;
			try{
				var j:int, b:MovieClip, list:Array;
				var w:int = menuButton.width;
				var h:int = menuButton.height;
				if(portrait && parent){
					// under the picture, at the same scale as it
					if(!touchPad) touchPad = new Sprite();
					if(touchPad.parent != parent) parent.addChild(touchPad);
					touchPad.scaleX = touchPad.scaleY = scaleX;
					touchPad.x = x;
					touchPad.y = y + HEIGHT * scaleY;
					// the joystick on the left, the buttons two by two on the right
					if(!stick) createStick();
					if(stick.parent != touchPad) touchPad.addChild(stick);
					// two columns: j % 2 is the column, j >> 1 the row, with gaps of 8 and a margin of 10
					list = [searchButton, menuButton, missileButton, disarmButton];
					var top:int = Math.round(STICK_Y - (h * 2 + 8) * 0.5);
					for(j = 0; j < list.length; j++){
						b = list[j];
						if(b.parent != touchPad) touchPad.addChild(b);
						b.x = WIDTH - 10 - (2 - (j % 2)) * w - (1 - (j % 2)) * 8;
						b.y = top + (j >> 1) * (h + 8);
					}
				} else {
					list = [menuButton, disarmButton, searchButton];
					// just above the menus, so that the menu button can be pressed while one is open
					var at:int = (menuCarousel && menuCarousel.parent == this) ? getChildIndex(menuCarousel) + 1 : numChildren;
					for(j = 0; j < list.length; j++){
						b = list[j];
						if(b.parent != this) addChildAt(b, at);
						b.x = WIDTH - w;
						b.y = j * (5 + h);
					}
					if(missileButton.parent != this) addChildAt(missileButton, at);
					missileButton.x = 4;
					missileButton.y = CONSOLE_Y - (h + 24);
					// turned back to landscape: the joystick goes too
					if(touchPad && touchPad.parent) touchPad.parent.removeChild(touchPad);
				}
			} catch(e:Error){
				reportError("screen layout, buttons", e);
			}
		}
		
		/* The "smooth scaling" option: softens the picture where it is stretched to fit the screen.
		 * Bitmaps are only smoothed above low quality, and each one has to be asked */
		public function applySmoothing():void{
			if((MOBILE && !touch) || !stage) return;
			var smooth:Boolean = Boolean(UserData.settings.smoothScale);
			// always high quality. the pixel art keeps its hard edges because each bitmap is only
			// smoothed when asked, below
			stage.quality = StageQuality.HIGH;
			smoothTree(this, smooth);
		}
		
		/* Turns smoothing on or off for every Bitmap in d and its children */
		private static function smoothTree(d:DisplayObject, smooth:Boolean):void{
			if(d is Bitmap){
				// the light map is one pixel per tile, drawn large - smoothing it would turn the game's
				// blocky lighting into a soft gradient, so it keeps its hard edges
				var want:Boolean = smooth && !(renderer && d == renderer.lightBitmap);
				if((d as Bitmap).smoothing != want) (d as Bitmap).smoothing = want;
			} else if(d is DisplayObjectContainer){
				var c:DisplayObjectContainer = d as DisplayObjectContainer;
				for(var i:int = c.numChildren - 1; i > -1; i--) smoothTree(c.getChildAt(i), smooth);
			}
		}
		
		/* Menus, text and effects are made as the game runs - smooth each as it is added */
		private function smoothAdded(e:Event):void{
			if(UserData.settings.smoothScale) smoothTree(e.target as DisplayObject, true);
		}
		
		/* The initialisation is quite long, so I'm breaking it up with some comment lines
		 *
		 * Builds the screen for "state", from addedToStage() and again from every reset(). addChild() puts
		 * each thing on top of the last, so the order is the drawing order from the back:
		 *   level (renderer.canvas), editor, sleep screen, console, minimap, key icon, health, xp and action
		 *   bars, confusion overlay, instructions and epilogue, transition fade, menus, on-screen buttons,
		 *   debug text, focus prompt
		 * A title screen has the banner in place of everything before the transition.
		 *
		 * Layers and bars are made again each time. The console, menus, minimap and focus prompt are kept */
		private function init():void {
			
			// settings seed has priority over gameState
			// Map.seed is one the player typed in, or 0
			var randomSeed:uint = Map.seed ? Map.seed : uint(UserData.gameState.randomSeed);
			
			Map.random = new Rng(randomSeed);
			
			// GAME GFX AND UI INIT
			if(state == GAME || state == MENU){
				renderer.createRenderLayers(this);
				
				addChild(editor.bitmap);
				
				addChild(sleep);
				
				// setLevel(), further down, prints to the console
				if(!console){
					console = new Console();
					console.y = CONSOLE_Y;
				}
				addChild(console);
				
				miniMapHolder = new Sprite();
				addChild(miniMapHolder);
				if(miniMap) miniMapHolder.addChild(miniMap);
				
				keyItemStatus = new KeyUI();
				keyItemStatus.x = 5 + MiniMap.WIDTH + 2;
				keyItemStatus.y = 5 + (MiniMap.HEIGHT * 0.5 - keyItemStatus.height * 0.5) >> 0;
				addChild(keyItemStatus);
				keyItemStatus.visible = false;
				
				playerHealthBar = new ProgressBar(5, CONSOLE_Y - 22, 27, 17, HEALTH_GLOW_RATIO, 0xAA0000);
				playerHealthBar.barCol = 0xFFCCCCCC;
				addChild(playerHealthBar);
				var hpBitmap:Bitmap = new library.HPB;
				hpBitmap.x = 3;
				hpBitmap.y = 5;
				playerHealthBar.addChild(hpBitmap);
				playerHealthBar.update();
				
				livesPanel = new LivesPanel();
				livesPanel.y = -(livesPanel.height + 2);
				livesPanel.visible = false;
				playerHealthBar.addChild(livesPanel);
				
				minionHealthBar = new ProgressBar(playerHealthBar.x + playerHealthBar.bitmap.width + 1, playerHealthBar.y, 27, 5, HEALTH_GLOW_RATIO, 0xAA0000);
				minionHealthBar.barCol = 0xFFCCCCCC;
				addChild(minionHealthBar);
				var mhpBitmap:Bitmap = new library.MHPB;
				mhpBitmap.x = minionHealthBar.width + 1;
				minionHealthBar.addChild(mhpBitmap);
				minionHealthBar.visible = false;
				minionHealthBar.update();
				
				playerXpBar = new ProgressBar(playerHealthBar.x + playerHealthBar.bitmap.width + 1, minionHealthBar.y + minionHealthBar.height, 27, 5);
				playerXpBar.barCol = 0xFFCCCCCC;
				addChild(playerXpBar);
				levelNumGfx = new LevelNumMC();
				levelNumGfx.stop();
				levelNumGfx.x = playerXpBar.width + 1;
				playerXpBar.addChild(levelNumGfx);
				playerXpBar.update();
				
				playerActionBar = new ProgressBar(playerHealthBar.x + playerHealthBar.bitmap.width + 1, playerXpBar.y + playerXpBar.height, 27, 5);
				playerActionBar.barCol = 0xFFCCCCCC;
				var actBitmap:Bitmap = new library.ACT;
				actBitmap.x = playerActionBar.width + 1;
				playerActionBar.addChild(actBitmap);
				addChild(playerActionBar);
				playerActionBar.update();
				
				enemyHealthBar = new ProgressBar(WIDTH - 32, playerHealthBar.y, 27, 17, HEALTH_GLOW_RATIO, 0xAA0000);
				enemyHealthBar.barCol = 0xFFCCCCCC;
				addChild(enemyHealthBar);
				enemyHealthBar.active = false;
				enemyHealthBar.alpha = 0;
				
				confusionOverlayHolder = new Sprite();
				addChild(confusionOverlayHolder);
				
				instructionsHolder = new Sprite();
				addChild(instructionsHolder);
				
			} else if(state == TITLE){
				titleGfx = getTitleGfx();
				addChild(titleGfx);
				titlePressMenuText = new TextBox(Menu.LIST_WIDTH * 2, 12, Dialog.ROLL_OUT_COL);
				titlePressMenuText.align = "center";
				titlePressMenuText.text = "press menu " + (Game.MOBILE ? "button" : "key (" + Key.label(Key.custom[MENU_KEY]) + ")") + " to begin";
				if(!UserData.settings.ascended) titlePressMenuText.bitmapData.colorTransform(titlePressMenuText.bitmapData.rect, RED_COL);
				titlePressMenuText.x = (WIDTH * 0.5 - titlePressMenuText.width * 0.5) >> 0;
				titlePressMenuText.y = (HEIGHT * 0.5) + 10;
				addChild(titlePressMenuText);
			}
			
			addChild(transition);
			
			// menu init
			
			// menus are always laid out for a 240 tall view, placeVertical() moves the carousel to the middle
			if(!menuCarousel){
				menuCarousel = new MenuCarousel();
				gameMenu = new GameMenu(WIDTH, MIN_HEIGHT - Console.HEIGHT, this);
				deathMenu = new DeathMenu(WIDTH, MIN_HEIGHT - Console.HEIGHT, this);
				playerConsumedMenu = new PlayerConsumedMenu(WIDTH, MIN_HEIGHT - Console.HEIGHT, this);
				titleMenu = new TitleMenu(gameMenu);
				menuCarousel.addMenu(gameMenu);
				menuCarousel.addMenu(deathMenu);
				menuCarousel.addMenu(playerConsumedMenu);
				menuCarousel.addMenu(titleMenu);
			} else {
				// update the rng seed
				if(Map.seed == 0) gameMenu.seedInputList.option.name = "" + Map.random.seed;
				titleMenu.continueOption.active = Boolean(UserData.gameState.player.xml);
				titleMenu.update();
				// load quests
				gameMenu.loreList.questsList.loadFromArray(UserData.gameState.quests);
			}
			addChild(menuCarousel);
			
			var j:int;
			// the buttons are destroyed by reset() and made again here
			if(MOBILE){
				menuButton = new MenuButton();
				addChild(menuButton);
				missileButton = new MissileButton();
				addChild(missileButton);
				missileButton.initHotKey(gameMenu);
				searchButton = new IconButton();
				searchButton.setId(IconButton.SEARCH);
				addChild(searchButton);
				searchButton.initHotKey(gameMenu);
				disarmButton = new IconButton();
				disarmButton.setId(IconButton.DISARM);
				addChild(disarmButton);
				disarmButton.initHotKey(gameMenu);
				var buttons:Array = [menuButton, disarmButton, searchButton, missileButton];
				if(touch){
					for(j = 0; j < buttons.length; j++) buttons[j].scaleX = buttons[j].scaleY = TOUCH_BUTTON_SCALE;
				}
				// nothing to search for or disarm on the title screen
				if(!(state == GAME || state == MENU)){
					disarmButton.visible = searchButton.visible = false;
				}
				layoutButtons();
				CanvasCamera.INTERFACE_BORDER_SIDES = 16;
				// the transition hides these while it fades and then shows them again
				transition.buttons = buttons;
				// ========================================== DEBUG
				//gameMenu.addDebugOption();
				//if(fpsText) fpsText.visible = true;
			}
			
			// -Pdebug=1 on the command line adds the debug menu and the fps counter, for testing
			if(debugStart) gameMenu.addDebugOption();
			
			if(!focusPrompt){
				createFocusPrompt();
				stage.addEventListener(Event.DEACTIVATE, onFocusLost);
				stage.addEventListener(Event.ACTIVATE, onFocus);
			}
			
			// only now does everything it moves exist
			placeVertical();
			
			// CREATE FIRST LEVEL =================================================================
			if(state == GAME || state == MENU){
				
				menuCarousel.setCurrentMenu(gameMenu);
				
				/**/	
				// debugging textfield
				info = new TextField();
				addChild(info);
				info.textColor = 0xFFFFFF;
				info.selectable = false;
				info.text = "";
				info.visible = true;
				
				// fps text box
				fpsText = new TextBox(35, 12);
				fpsText.x = WIDTH - (fpsText.width + 2);
				fpsText.y = HEIGHT - (fpsText.height + 2);
				fpsText.visible = gameMenu.debugOption.active;
				addChild(fpsText);
				
				// STATES
				
				frameCount = 1;
				deepestLevelReached = 1;
				livesAvailable = new HiddenInt(UserData.settings.livesAvailable);
				// the saved number already counts lives that were in hand, see UserData.saveSettings()
				lives.value = 0;
				
				// LISTS
				
				entities = new Vector.<Entity>();
				items = [];
				effects = new Vector.<Effect>();
				torches = new Vector.<Torch>();
				portals = new Vector.<Portal>();
				chaosWalls = new Vector.<ChaosWall>();
				explosions = new Vector.<Explosion>();
				portalHash = {};
				
				// load identified rune names from areas
				// before the content, as making items and restoring the inventory uses the rune names
				Item.runeNames = UserData.gameState.runeNames;
				UserData.loadRuneNames();
				
				Brain.initCharacterLists();
				Brain.voiceCount = Brain.VOICE_DELAY + random.range(Brain.VOICE_DELAY);
				
				// ALL CONTENT FOR THE RANDOM SEED GENERATED FROM THIS POINT FORWARD
				// Map.random must be called in the same order for a seed to give the same dungeon
				content = new Content();
				Writing.createStoryCharCodes(Map.random);
				Sleep.initDreams();
				
				// LEVEL SPECIFIC INIT
				// This stuff that follows requires the bones of a level to initialise
				
				// where the player came from decides which portal of the level is the entrance
				Player.previousLevel = UserData.gameState.player.previousLevel;
				Player.previousPortalType = UserData.gameState.player.previousPortalType;
				Player.previousMapType = UserData.gameState.player.previousMapType;
				setLevel(UserData.gameState.player.currentLevel, UserData.gameState.player.currentMapType);
				// init area visit notices
				var levelName:String = Map.getName(map.level, map.type);
				// names of the places seen so far. A name is shown during the fade on the first visit only
				if(!UserData.gameState.visitedHash){
					UserData.gameState.visitedHash = {};
					UserData.gameState.visitedHash[levelName] = true;
				}
			} else if(state == TITLE){
				menuCarousel.setCurrentMenu(titleMenu);
				titlePressMenuText.visible = !menuCarousel.active;
				if(menuButton) menuButton.alert();
			}
			
			// fire up listeners
			addListeners();
			
			if(TEST_BED_INIT) initTestBed();
			else if(ONLINE && !UserData.settings.playerConsumed){
				if(state == GAME || state == MENU){
					// open from black, by way of the instructions the first time
					if(firstInstructions){
						transition.init(initInstructions, null, "", true);
					} else {
						transition.init(Dialog.emptyCallback, null, levelName, true);
					}
				}
			}
			
			// this is a hack to force clicking on the game when the browser first pulls in the swf
			if(forceFocus){
				// a launcher that starts the game fullscreen with a controller asks to skip "click to play"
				if(!autoStart) onFocusLost();
				forceFocus = false;
			} else {
				changeMusic();
			}
			
		}
		
		/* Pedantically clear all memory and re-init the project
		 *
		 * Set "state" first: init() builds the screen for it. newGame false keeps the saved character, to
		 * continue. Things that last across a reset (menus, console, transition, sleep) are only taken off
		 * the stage, but player and map must be null for setLevel() to load from the save */
		public function reset(newGame:Boolean = true):void{
			stage.removeEventListener(MouseEvent.MOUSE_DOWN, mouseDown);
			stage.removeEventListener(KeyboardEvent.KEY_DOWN, focusKeyDown);
			stage.removeEventListener(MouseEvent.MOUSE_UP, mouseUp);
			removeEventListener(Event.ENTER_FRAME, main);
			stage.removeEventListener(KeyboardEvent.KEY_DOWN, keyPressed);
			stage.removeEventListener(Event.DEACTIVATE, onFocusLost);
			stage.removeEventListener(Event.ACTIVATE, onFocus);
			stage.removeEventListener(MouseEvent.MOUSE_MOVE, mouseMove);
			if(menuButton) menuButton.destroy();
			if(missileButton) missileButton.destroy();
			if(searchButton) searchButton.destroy();
			if(disarmButton) disarmButton.destroy();
			while(numChildren > 0){
				removeChildAt(0);
			}
			player = null;
			minion = null;
			balrog = null;
			mapTileManager = null;
			map = null;
			world = null;
			lightMap = null;
			mapTileManager = null;
			livesAvailable.value += lives.value;
			lives.value = 0;
			if(newGame){
				UserData.initGameState();
				UserData.push();
			}
			SoundManager.musicTimes = {};
			if(console){
				console.log = "";
				console.logLines = 0;
			}
			if(editor) editor.deactivate();
			init();
		}
		
		/* Enters the testing area */
		public function launchTestBed():void{
			UserData.disabled = true;
			setLevel( -1, Map.MAIN_DUNGEON);
			gameMenu.editorList.setLight(gameMenu.editorList.lightList.selection);
		}
		
		/* Enters the the testing area from game init */
		public function initTestBed():void{
			gameMenu.editorList.renderAIPathsList.selection = EditorMenuList.ON;
			gameMenu.editorList.renderAIGraphList.selection = EditorMenuList.ON;
			gameMenu.editorList.renderCollisionList.selection = EditorMenuList.ON;
			launchTestBed();
		}
		
		/* Used to change to a new level in the dungeon
		 *
		 * This method tries to wipe all layers whilst leaving the gaming architecture in place
		 *
		 * "type" is Map.MAIN_DUNGEON, ITEM_DUNGEON or AREA. For an area "level" is Map.OVERWORLD or
		 * UNDERWORLD, -1 is the test bed. Set Player.previousLevel, previousMapType and previousPortalType
		 * beforehand, they decide where the player comes in. Called by init() for the first level and by
		 * Player in the dark middle of a transition.
		 *
		 * The order: save the old level, empty the lists, make the map, draw its background, then collision,
		 * light, minimap, and last the characters. Each step uses the ones before it */
		public function setLevel(level:int, type:int):void{
			var enchantment:XML, effect:Effect;
			
			editor.deactivate();
			// saving settings in an area would delete the content there
			gameMenu.saveSettingsOption.active = type != Map.AREA;
			
			// maintain debug state if present
			if(map && map.level == -1){
				level = -1;
				Player.previousLevel = -1;
				Player.previousMapType = Map.MAIN_DUNGEON;
				Player.previousPortalType = Portal.PORTAL;
			}
			
			// no map means the first level of a session, there is nothing to save
			if(map){
				// left over content needs to be pulled back into the content manager to be found
				// if the level is visited again
				content.recycleLevel(map.level, map.type);
			
				// capture gameState
				UserData.saveSettings();
				// saved as being in the new level, so a restored game begins at its entrance
				UserData.saveGameState(level, type);
				UserData.push();
			}
			
			var mapNameStr:String = Map.getName(level, type);
			if(type == Map.MAIN_DUNGEON) mapNameStr += ":" + level;
			
			// elements to update:
			
			// game objects list needs to be emptied
			// items list needs to be emptied
			// colliders list needs to be emptied
			// new map
			// clear rendering layers
			
			if(level > deepestLevelReached && deepestLevelReached < MAX_LEVEL) deepestLevelReached = level;
			
			// dismiss entity effects - leave player and minion alone
			var i:int;
			for(i = 0; i < entities.length; i++){
				if(entities[i] is Character && entities[i] != minion && (entities[i] as Character).effects){
					(entities[i] as Character).removeEffects();
				}
			}
			
			// clear lists
			entities.length = 0;
			items.length = 0;
			torches.length = 0;
			renderer.fx.length = 0;
			portals.length = 0;
			chaosWalls.length = 0;
			explosions.length = 0;
			portalHash = {};
			
			Brain.monsterCharacters.length = 0;
			Brain.playerCharacters.length = 0;
			if(player) Brain.playerCharacters.push(player);
			if(minion) Brain.playerCharacters.push(minion);
			
			Brain.voiceCount = Brain.VOICE_DELAY + random.range(Brain.VOICE_DELAY);
			
			// this generates the level
			map = new Map(level, type);
			
			Brain.initMapGraph(map.bitmap, map.stairsDown);
			
			if(!mapTileManager){
				mapTileManager = new MapTileManager(this, renderer.canvas, SCALE, map.width, map.height, WIDTH, HEIGHT);
				mapTileManager.setLayers(map.layers);
			} else {
				mapTileManager.newMap(map.width, map.height, map.layers);
			}
			// backBitmapData is only the back wall. blockBitmapData is that with the solid tiles on top, and is
			// what gets drawn. The back wall alone is kept for where blocks are removed
			renderer.backBitmapData = mapTileManager.layerToBitmapData(MapTileManager.BACKGROUND_LAYER);
			if(type == Map.MAIN_DUNGEON && level <= Writing.story.length){
				Writing.renderWritings();
			}
			renderer.blockBitmapData = renderer.backBitmapData.clone();
			if(type != Map.AREA){
				renderer.blockBitmapData = mapTileManager.layerToBitmapData(MapTileManager.BLOCK_LAYER, renderer.blockBitmapData);
			} else {
				// areas are painted pictures, their blocks are for collisions only
				mapTileManager.setLayerUpdate(MapTileManager.BLOCK_LAYER, false);
			}
			
			// modify the mapRect to conceal secrets
			// both hold the same Rectangle, which Stone makes wider when a secret at the side is found
			mapTileManager.mapRect = map.bitmap.adjustedMapRect;
			renderer.camera.mapRect = map.bitmap.adjustedMapRect;
			
			world = new CollisionWorld(map.width, map.height, SCALE);
			world.map = createPropertyMap(mapTileManager.mapLayers[MapTileManager.BLOCK_LAYER]);
			
			Explosion.initMap(map.width, map.height);
			
			// collider debug
			//world.debug = debug;
			
			if(!lightMap) lightMap = new LightMap(world.map);
			else {
				lightMap.newMap(world.map);
				lightMap.setLight(player, player.light);
			}  
			
			// turns the map's tiles near the start into Entities. If the stairs are among them and the player
			// is coming in that way, this is what sets "entrance"
			mapTileManager.init(map.start.x, map.start.y);
			
			if(!miniMap){
				miniMap = new MiniMap(world.map, this, renderer);
				miniMapHolder.addChild(miniMap);;
				miniMap.y = miniMap.x = 5;
			} else {
				miniMap.newMap(world.map);
			}
			if(map.type != Map.AREA && map.cleared){
				miniMap.reveal();
			}
			
			// the first level of a session: make the characters, and restore them if there is a save
			if(!player){
				var playerMc:MovieClip = new RogueMC();
				var startX:Number = (map.start.x + 0.5) * SCALE;
				var startY:Number = (map.start.y + 1) * SCALE;
				player = new Player(playerMc, startX, startY);
				var minionMc:MovieClip = new SkeletonMC();
				minion = new Minion(minionMc, startX, startY, Character.SKELETON);
				
				if(!UserData.settings.playerConsumed){
					// load the state of the player, if there is one
					if(UserData.gameState.player.xml){
						var playerXML:XML = UserData.gameState.player.xml
						player.level = int(playerXML.@level);
						player.xp = Number(playerXML.@xp);
						// the character may have been reskinned, so we just force a reskin anyway to set stats
						player.changeName(int(playerXML.@name));
						if(UserData.gameState.player.health) player.health = UserData.gameState.player.health;
						// adding nothing brings the bars up to date
						player.applyHealth(0);
						player.addXP(0);
						levelNumGfx.gotoAndStop(player.level);
						player.keyItem = UserData.gameState.player.keyItem;
						for each(enchantment in playerXML.effect){
							// an Effect attaches itself to its target, there is no need to keep hold of it
							effect = new Effect(int(enchantment.@name), int(enchantment.@level), int(enchantment.@source), player, int(enchantment.@count), false, false);
						}
						gameMenu.inventoryList.loadFromObject(UserData.gameState.inventory);
						
						if(!UserData.gameState.minion || UserData.settings.minionConsumed) minion = null;
						// load the state of the minion, if there is one
						else if(UserData.gameState.minion.xml){
							var minionXML:XML = UserData.gameState.minion.xml
							minion.level = int(minionXML.@level);
							// the character may have been reskinned, so we just force a reskin anyway to set stats
							minion.changeName(int(minionXML.@name));
							if(UserData.gameState.minion.health) minion.health = UserData.gameState.minion.health;
							minion.applyHealth(0);
							for each(enchantment in minionXML.effect){
								effect = new Effect(int(enchantment.@name), int(enchantment.@level), int(enchantment.@source), minion, int(enchantment.@count), false, false);
							}
						}
						game.console.print("welcome back " + player.nameToString() + " (" + mapNameStr + ")");
					} else {
						game.console.print("welcome " + player.nameToString());
					}
					player.snapCamera();
				// the player's soul was consumed: nobody to play as, the view follows the balrog
				} else {
					player.active = false;
					minion = null;
					game.console.print("");
				}
			} else {
				// stand in the middle of the start tile with feet on its bottom edge
				player.collider.x = -player.collider.width * 0.5 + (map.start.x + 0.5) * SCALE;
				player.collider.y = -player.collider.height + (map.start.y + 1) * SCALE;
				player.mapX = (player.collider.x + player.collider.width * 0.5) * INV_SCALE;
				player.mapY = (player.collider.y + player.collider.height * 0.5) * INV_SCALE;
				player.snapCamera();
			}
			keyItemStatus.visible = player.keyItem;
			
			
			if(minion){
				minion.collider.x = -minion.collider.width * 0.5 + (map.start.x + 0.5) * SCALE;
				minion.collider.y = -minion.collider.height + (map.start.y + 1) * SCALE;
				minion.mapX = (minion.collider.x + minion.collider.width * 0.5) * INV_SCALE;
				minion.mapY = (minion.collider.y + minion.collider.height * 0.5) * INV_SCALE;
				entities.push(minion);
				if(minion.light) lightMap.setLight(minion, minion.light, 150);
				minion.prepareToEnter(entrance);
				minion.brain.clear();
				minion.addMinimapFeature();
			} else {
				minionHealthBar.visible = false;
				gameMenu.summonOption.active = false;
				gameMenu.update();
			}
			
			// Content made it along with the level. Its first main() moves it to where it should be, unless it
			// is being chased and comes in by the stairs
			if(balrog){
				balrog.collider.x = -balrog.collider.width * 0.5 + (map.start.x + 0.5) * SCALE;
				balrog.collider.y = -balrog.collider.height + (map.start.y + 1) * SCALE;
				balrog.mapX = (balrog.collider.x + balrog.collider.width * 0.5) * INV_SCALE;
				balrog.mapY = (balrog.collider.y + balrog.collider.height * 0.5) * INV_SCALE;
				balrog.addMinimapFeature();
				balrog.consumedPlayer = UserData.settings.playerConsumed;
				if(balrog.consumedPlayer){
					balrog.snapCamera();
				}
			}
			
			// outside areas are set pieces, meant to give contrast to the dungeon and give the player
			// and minion a back-story
			if(type == Map.AREA){
				
				renderer.lightBitmap.visible = false;
				miniMap.visible = false;
				SoundManager.fadeMusic("music1", -SoundManager.DEFAULT_FADE_STEP);
				
				// the overworld changes the rogue to a colour version and reverts all polymorph effects
				if(level == Map.OVERWORLD){
					var skinMc:MovieClip;
					
					// unequip face armour if worn
					if(player.armour && player.armour.name == Item.FACE) player.unequip(player.armour);
					if(minion && minion.armour && minion.armour.name == Item.FACE) minion.unequip(minion.armour);
					// change the rogue to a colour version and revert the minion if changed
					skinMc = new RogueColMC();
					if(player.name != Character.ROGUE)
						console.print(player.nameToString() + " reverts to human form");
					player.changeName(Character.ROGUE, new RogueColMC);
					if(minion){
						if(UserData.gameState.husband){
							if(minion.name != Character.HUSBAND)
								console.print(minion.nameToString() + " reverts to human form");
							minion.changeName(Character.HUSBAND, new AtColMC);
							
						} else if(minion.name != Character.SKELETON){
							minion.changeName(Character.SKELETON);
							console.print(minion.nameToString() + " reverts to undead form");
						}
					}
					
				// the underworld heals the undead
				} else if(level == Map.UNDERWORLD){
					if(player.undead) player.applyHealth(player.totalHealth);
					if(minion && minion.undead) minion.applyHealth(minion.totalHealth);
				}
				
			} else if(level == -1){
				renderer.lightBitmap.visible = false;
				
			} else if(Player.previousMapType == Map.AREA){
				renderer.lightBitmap.visible = true;
				miniMap.visible = true;
				
				// revert to black and white rogue
				if(Player.previousLevel == Map.OVERWORLD){
					player.changeName(Character.ROGUE, new RogueMC);
					// technically we wouldn't get here because of the ending triggering,
					// this code is here to keep things consistent during debugging if the ending is disabled
					if(minion){
						if(minion.name == Character.HUSBAND){
							minion.changeName(Character.HUSBAND, new AtMC);
						}
					}
				}
			}
			
			// some levels/areas require constant graphical effects
			renderer.sceneManager = SceneManager.getSceneManager(level, type);
			
			// any targeted enemy is no longer on this level
			if(enemyHealthBar.active) enemyHealthBar.deactivate();
			
			// when chasing the balrog the player will enter the level after the balrog
			// emphasising the nature of the chase
			// enterLevel() walks a character out of the portal
			if(
				balrog &&
				balrog.levelState == Balrog.ENTER_STAIRS_UP &&
				entrance.type == Portal.STAIRS &&
				Player.previousLevel < level
			){
				player.prepareToEnter(entrance);
				if(minion) minion.enterCount *= 2;
				balrog.enterLevel(entrance);
			} else {
				player.enterLevel(entrance, Player.previousLevel < level ? Collider.RIGHT : Collider.LEFT);
			}
			
			endGameEvent = false;
			
			if(!player.active) consumedPlayerInit();
			/**/else {
				// end game checks
				if(map.type == Map.AREA){
					if(map.level == Map.UNDERWORLD){
						// check for yendor (and debugging), activate death
						if(
							gameMenu.inventoryList.getItem(Item.YENDOR, Item.ARMOUR) &&
							minion &&
							!UserData.settings.husband
						){
							endGameEvent = true;
							for(i = 0; i < entities.length; i++){
								if(entities[i] is Stone && (entities[i] as Stone).name == Stone.DEATH){
									(entities[i] as Stone).setEndGameEvent();
									break;
								}
							}
						}
					} else if(map.level == Map.OVERWORLD){
						// check for yendor or husband
						if(
							gameMenu.inventoryList.getItem(Item.YENDOR, Item.ARMOUR) ||
							(minion && UserData.settings.husband)
						){
							endGameEvent = true;
						}
					}
				}
			}
			
			changeMusic();
			
			trackEvent("set level", mapNameStr);
		}
		
		/* The other half of the removals at the start of reset() */
		private function addListeners():void{
			stage.addEventListener(Event.DEACTIVATE, onFocusLost);
			stage.addEventListener(Event.ACTIVATE, onFocus);
			stage.addEventListener(MouseEvent.MOUSE_MOVE, mouseMove);
			stage.addEventListener(MouseEvent.MOUSE_DOWN, mouseDown);
			stage.addEventListener(KeyboardEvent.KEY_DOWN, focusKeyDown);
			stage.addEventListener(MouseEvent.MOUSE_UP, mouseUp);
			stage.addEventListener(KeyboardEvent.KEY_DOWN, keyPressed);
			addEventListener(Event.ENTER_FRAME, main);
		}
		
		// =================================================================================================
		// MAIN LOOP
		// =================================================================================================
		
		/* Called once per frame, 30 times a second, for as long as the program runs.
		 *
		 * In the GAME state either a transition plays or the level moves on one step: collisions first, then
		 * the player, the balrog and everything else, then sound, and drawing last of all. Other states only
		 * keep their transition going. The menus are updated in every state, as they also read the hot keys */
		private function main(e:Event):void {
			
			if(fpsText && fpsText.visible) fpsText.text = "fps:" + FPS.value;
			
			// a bitmap forgets its smoothing when it is given a new image, so go over them now and then
			if(UserData.settings.smoothScale && (++smoothCount & 31) == 0) smoothTree(this, true);
			
			// by now (3 seconds) the window has settled
			if(selfTest && ++selfTestCount == 90){
				UserData.push(true);
				FileManager.save("self test: view " + WIDTH + "x" + HEIGHT + ", stage " + stage.stageWidth + "x" + stage.stageHeight + ", display " + stage.displayState + ", standalone " + standAlone, "selftest.txt");
				quitProgram();
			}
			
			if(tourLevels > 0 && state == GAME && !transition.active && player && player.active){
				if(++tourCount >= TOUR_DELAY){
					tourCount = 0;
					tourLevels--;
					trace("tour: leaving level " + map.level);
					// the tour skips the walk through a door, so it has to do the work of Player.exitLevel()
					if(player.collider.world) world.removeCollider(player.collider);
					gameMenu.actionsOption.active = false;
					gameMenu.inventoryOption.active = false;
					gameMenu.update();
					Player.previousLevel = map.level;
					Player.previousPortalType = Portal.STAIRS;
					Player.previousMapType = Map.MAIN_DUNGEON;
					// note: the type here should be Map.MAIN_DUNGEON, which is also 0
					setLevel(map.level + 1, Portal.STAIRS);
				}
			}
			
			// copy out these debug tools when needed
			//var t:int = getTimer();
			//info.text = game.player.mapX + " " + game.player.mapY;
			//info.appendText("pixels" + (getTimer() - t) + "\n"); t = getTimer();
			
			if(state == GAME) {
				
				// dogmatic mode: hold the world still while the player stands idle with no key or swipe
				var advance:Boolean = true;
				if(dogmaticMode){
					if(
						!player.asleep &&
						player.searchRadius == -1 &&
						player.state == Character.WALKING &&
						!(
							Key.keysPressed  || (mousePressed && getMouseSwipe())
						)
					) advance = false;
				}
				
				if(transition.active) transition.main();
				else if(advance){
					var collider:Collider;
					var entity:Entity;
					// lists are walked backwards so that splicing out a dead item does not skip the next one
					var character:Character;
					var effect:Effect;
					
					debug.clear();
					debug.lineStyle(1, 0x00FF00);
					// unfortunately lightning has to be drawn on the fly - so we clear it here
					renderer.lightningShape.graphics.clear();
					
					// moves everything with a collider
					world.main();
					
					// update chaos walls
					for(i = chaosWalls.length - 1; i > -1; i--){
						entity = chaosWalls[i];
						if(entity.active)  entity.main();
						else chaosWalls.splice(i, 1);
					}
					
					// reset damping and update mapX/mapY before attacks
					for(i = 0; i < world.colliders.length; i++){
						collider = world.colliders[i];
						if((collider.properties & Collider.CHARACTER) && !(collider.properties & Collider.GATE)){
							collider.pushDamping = 0;
							character = collider.userData as Character;
							character.mapX = (collider.x + collider.width * 0.5) * INV_SCALE;
							character.mapY = (collider.y + collider.height * 0.5) * INV_SCALE;
							character.mapProperties = world.map[character.mapY][character.mapX];
						}
					}
					
					if(player.active){
						player.main();
						if(player.asleep){
							sleep.main();
							if(player.quickenQueued) player.setAsleep(false);
						}
						// the player has started to leave the level, skip the rest of this frame
						if(transition.active) return;
					}
					
					if(balrog && balrog.active){
						balrog.main();
					}
					
					// update items
					for(i = items.length - 1; i > -1; i--){
						entity = items[i];
						if(entity.active){
							// things that never do anything by themselves leave callMain false to save time
							if(entity.callMain) entity.main();
						} else {
							items.splice(i, 1);
						}
					}
					
					// update the rest of the game objects
					for(i = entities.length - 1; i > -1; i--){
						entity = entities[i];
						if(entity.active){
							if(entity.callMain) entity.main();
						} else {
							entities.splice(i, 1);
						}
					}
					
					// update explosions
					for(i = explosions.length - 1; i > -1; i--){
						entity = explosions[i];
						if(entity.active){
							entity.main();
						} else {
							explosions.splice(i, 1);
						}
					}
					
					// apply effects
					for(i = effects.length - 1; i > -1; i--){
						effect = effects[i];
						if(effect.active){
							effect.main();
						} else {
							effects.splice(i, 1);
						}
					}
					
					// update portals
					for(i = portals.length - 1; i > -1; i--){
						entity = portals[i];
						if(entity.active){
							if(entity.callMain) entity.main();
						} else {
							portals.splice(i, 1);
						}
					}
					
					soundQueue.play();
					
					if(player.active) miniMap.render();
					
					if(editor.active) editor.main();
					
					renderer.main();
					
					/*var mx:int = renderer.canvas.mouseX * INV_SCALE;
					var my:int = renderer.canvas.mouseY * INV_SCALE;
					if(mousePressedCount == frameCount){
						var explosion:Explosion = new Explosion(0, mx, my, 5, 0);
					}*/
					
					frameCount++;
					if(Brain.voiceCount) Brain.voiceCount--;
					if(HorrorBrain.horrorVoiceCount) HorrorBrain.horrorVoiceCount--;
					ProgressBar.glowCount = frameCount % ProgressBar.glowTable.length;
					
					// examine the key buffer for cheat codes
					if(Key.matchLog(Key.KONAMI_CODE)){
						addLife();
						Key.keyLogString = "";
					}
					
				}
			
				if(player.brain.confusedCount) (player.brain as PlayerBrain).renderConfusion();
				
			} else if(state == INSTRUCTIONS){
				if(transition.active) transition.main();
				
			// the fade on closing the instructions has to finish though the menu is open again
			} else if(state == MENU){
				if(transition.active && transition.forceComplete) transition.main();
				
			} else if(state == TITLE){
				if(transition.active) transition.main();
				
			} else if(state == EPILOGUE){
				if(transition.active) transition.main();
				if(epilogue) epilogue.main();
				
			}
			
			// a menu item may have changed the state or the level by the time this returns
			menuCarousel.currentMenu.main();
			
			mouseVx = mouseX - lastMouseX;
			mouseVy = mouseY - lastMouseY;
			lastMouseX = mouseX;
			lastMouseY = mouseY;
			actualFrameCount++;
			
			// hide the mouse when not in use
			if(hideMouseFrames < HIDE_MOUSE_FRAMES){
				hideMouseFrames++;
				if(hideMouseFrames >= HIDE_MOUSE_FRAMES){
					Mouse.hide();
				}
			}
			//if(Key.isDown(Key.G)){
				//var crash:Object = {};
				//trace(crash.test.thing);
			//}
			
		}
		
		/* Pause the game and make the inventory screen visible, or if paused go back to the game */
		public function pauseGame():void{
			if(state == GAME){
				state = MENU;
				menuCarousel.activate();
			} else if(state == MENU){
				state = GAME;
				menuCarousel.deactivate();
			}
		}
		
		/*
		 * Creates a map of ints that represents properties of static blocks
		 * Any block to interact with is generated on the fly using this 2D array to determine its
		 * properties. 'id's of blocks are inferred by the tile numbers
		 */
		private function createPropertyMap(map:Array):Vector.<Vector.<int>>{
			var idMap:Vector.<Vector.<int>> = new Vector.<Vector.<int>>(mapTileManager.height, true), r:int, c:int;
			for(r = 0; r < mapTileManager.height; r++){
				idMap[r] = new Vector.<int>(mapTileManager.width, true);
				for(c = 0; c < mapTileManager.width; c++){
					idMap[r][c] = MapTileConverter.getMapProperties(map[r][c]);
					
					// mark out edges so wall walkers can't go into them
					if(c == 0 || r == 0 || c == mapTileManager.width - 1 || r == mapTileManager.height - 1){
						idMap[r][c] |= Collider.MAP_EDGE;
					}
				}
			}
			return idMap;
		}
		
		/* Play a sound at a volume based on the distance to the player */
		public function createDistSound(mapX:int, mapY:int, name:String, names:Array = null, volume:Number = 1):void{
			// mapX and mapY are in tiles. "names" is a list to pick from, "name" then identifies the group
			var dist:Number = Math.abs(player.mapX - mapX) * SOUND_HORIZ_DIST_MULTIPLIER + Math.abs(player.mapY - mapY);
			if(dist < SOUND_DIST_MAX){
				if(names) soundQueue.addRandom(name, names, (SOUND_DIST_MAX - dist) * INV_SOUND_DIST_MAX * volume);
				else if(name) soundQueue.add(name, (SOUND_DIST_MAX - dist) * INV_SOUND_DIST_MAX * volume);
			}
		}
		
		/* Switches to the appropriate music for the state, or the level the player is in. Call it after any
		 * change of state, it does nothing when the right track is already playing. Tracks other than the
		 * intro start from where they were last left (SoundManager.musicTimes) */
		public function changeMusic():void{
			var start:int;
			var name:String;
			if(SoundManager.soundLoops["underworldMusic2"]) SoundManager.fadeLoopSound("underworldMusic2", -SoundManager.DEFAULT_FADE_STEP);
			if(playerSelectedMusic){
				if(SoundManager.music && !SoundManager.musicIs(playerSelectedMusic)) SoundManager.fadeMusic(playerSelectedMusic);
			} else if(state == UNFOCUSED || state == INSTRUCTIONS || state == EPILOGUE){
				if(SoundManager.currentMusic){
					SoundManager.fadeMusic(SoundManager.currentMusic, -SoundManager.DEFAULT_FADE_STEP);
				}
			} else if(state == TITLE){
				if(SoundManager.music && !SoundManager.musicIs("introMusic")) SoundManager.fadeMusic("introMusic", SoundManager.DEFAULT_FADE_STEP, 0, true);
			} else {
				if(player && player.asleep){
					name = "sleepMusic";
					if(!SoundManager.musicIs(name)){
						start = int(SoundManager.musicTimes[name]);
						SoundManager.fadeMusic(name, 1.0 / 60, start);
					}
				} else {
					if(map.type == Map.AREA){
						if(map.level == Map.OVERWORLD) name = "overworldMusic";
						else if(map.level == Map.UNDERWORLD) name = "underworldMusic1";
						if(!SoundManager.musicIs(name)){
							if(map.level == Map.OVERWORLD){
								start = int(SoundManager.musicTimes[name]);
							} else if(map.level == Map.UNDERWORLD){
								// the underworld has two tracks playing together, the first begins from half way.
								// if the second is still fading out (see above) this turns it round
								start = (SoundManager.sounds["underworldMusic1"] as Sound).length * 0.5;
								if(SoundManager.music) SoundManager.fadeLoopSound("underworldMusic2");
							}
							SoundManager.fadeMusic(name, SoundManager.DEFAULT_FADE_STEP, start);
						}
					} else {
						name = Map.ZONE_NAMES[map.zone] + "Music";
						if(!SoundManager.musicIs(name)){
							start = int(SoundManager.musicTimes[name]);
							SoundManager.fadeMusic(name, SoundManager.DEFAULT_FADE_STEP, start);
						}
					}
				}
			}
		}
		
		/* A cheat for adding lives, for entering the konami code. The panel's lives are clips named _1 to _3 */
		private function addLife():void{
			if(livesAvailable.value <= 0){
				console.print("3 is your limit cheater");
				return;
			}
			lives.value++;
			livesAvailable.value--;
			console.print("1up");
			soundQueue.add("jump");
			livesPanel.visible = true;
			livesPanel["_" + lives.value].gotoAndPlay("fadeIn");
		}
		
		/* Called only when lives are above 0 */
		public function loseLife():void{
			livesPanel["_" + lives.value].gotoAndStop("dead");
			lives.value--;
			if(lives.value == 0) livesPanel.visible = false;
			console.print("this is not how the game is meant to be played");
		}
		
		/* Called when all salient features in the dungeon level are dealt with */
		public function levelComplete():void{
			var nameStr:String;
			if(game.map.type == Map.MAIN_DUNGEON) nameStr = "level " + game.map.level;
			else nameStr = Map.getName(game.map.level, game.map.type);
			console.print(nameStr + " cleared");
			map.cleared = true;
			content.clearLevel(map.level, map.type);
			game.soundQueue.add("ping");
			miniMap.reveal();
		}
		
		/* Return a greedy match for an item on the ground (for areas) */
		public function getFloorItem(name:int, type:int):Item{
			var i:int, item:Item;
			for(i = 0; i < items.length; i++){
				item = items[i] as Item;
				if(item && item.name == name && item.type == type){
					return item;
				}
			}
			return null;
		}
		
		/* Creates the instructions splash screen and switches to INSTRUCTIONS state*/
		public function initInstructions():void{
			instructionsPreviousState = state;
			if(state == MENU){
				menuCarousel.deactivate();
			} else if(state == UNFOCUSED){
				instructionsPreviousState = focusPreviousState;
			}
			state = INSTRUCTIONS;
			
			// generate splash
			// the picture has places marked by the clips "combat", "collect" and "exit", with text beside each
			var mc:MovieClip = new InstructionsMC();
			var combatText:TextBox = new TextBox(215, 62, 0x0, 0x0);
			combatText.alignVert = "center";
			combatText.text = "walk into monsters to auto-attack";
			mc.addChild(combatText);
			combatText.x = mc.combat.x + mc.combat.width + 3;
			combatText.y = mc.combat.y;
			var collectText:TextBox = new TextBox(215, 62, 0x0, 0x0);
			collectText.alignVert = "center";
			collectText.text = (MOBILE ? "swipe" : "press") + " up to collect and to read";
			mc.addChild(collectText);
			collectText.x = mc.collect.x + mc.collect.width + 3;
			collectText.y = mc.collect.y;
			var exitText:TextBox = new TextBox(215, 62, 0x0, 0x0);
			exitText.alignVert = "center";
			exitText.text = (MOBILE ? "swipe" : "press") + " down to exit a level";
			mc.addChild(exitText);
			exitText.x = mc.exit.x + mc.exit.width + 3;
			exitText.y = mc.exit.y;
			var menuText:TextBox = new TextBox(MIN_WIDTH, 12, 0x0, 0x0);
			menuText.align = "center";
			menuText.text = "use the menu " + (MOBILE ? "button" : "key (" + Key.label(Key.custom[MENU_KEY]) + ")") + " for items and skills";
			mc.addChild(menuText);
			var pressMenuText:TextBox = new TextBox(Menu.LIST_WIDTH * 2, 12, Dialog.ROLL_OUT_COL);
			pressMenuText.align = "center";
			pressMenuText.text = "press menu " + (MOBILE ? "button" : "key") + (firstInstructions ? " to play" : " to resume");
			mc.addChild(pressMenuText);
			pressMenuText.x = (MIN_WIDTH * 0.5 - pressMenuText.width * 0.5) >> 0;
			pressMenuText.y = MIN_HEIGHT - (pressMenuText.height + 2);
			menuText.y = pressMenuText.y - (menuText.height + 5);
			mc.x = ((WIDTH - MIN_WIDTH) * 0.5) >> 0;
			// cover the wider sides of the view, which the 320 wide splash does not reach - as far as
			// the view can ever go, it may change width while this is up
			mc.graphics.beginFill(0x0);
			mc.graphics.drawRect(-MAX_WIDTH, -MAX_HEIGHT, MAX_WIDTH, MAX_HEIGHT * 2);
			mc.graphics.drawRect(MIN_WIDTH, -MAX_HEIGHT, MAX_WIDTH, MAX_HEIGHT * 2);
			// and above and below it in a taller view
			mc.graphics.drawRect(0, -MAX_HEIGHT, MIN_WIDTH, MAX_HEIGHT);
			mc.graphics.drawRect(0, MIN_HEIGHT, MIN_WIDTH, MAX_HEIGHT);
			mc.y = viewTop;
			mc.graphics.endFill();
instructions = mc;
			instructionsHolder.addChild(instructions);
			
			// alpha, as the transition is in charge of "visible" for these buttons
			if(missileButton) missileButton.alpha = 0;
			if(searchButton) searchButton.alpha = 0;
			if(disarmButton) disarmButton.alpha = 0;
			
			changeMusic();
		}
		
		/* Makes the "click to play" screen shown while the game does not have focus. Made again when the banner
		 * and wording should change: once the player has been consumed, or has finished the game */
		public function createFocusPrompt():void{
			focusPrompt = new Sprite();
			focusPrompt.addChild(getTitleGfx());
			
			var clickToPlayText:TextBox = new TextBox(MIN_WIDTH, 12, 0x0, 0x0);
			clickToPlayText.x = ((WIDTH - MIN_WIDTH) * 0.5) >> 0;
			clickToPlayText.align = "center";
clickToPlayText.text = (MOBILE ? "tap" : "click") + " to play";
			clickToPlayText.bitmapData.colorTransform(clickToPlayText.bitmapData.rect, RED_COL);
			focusPrompt.addChild(clickToPlayText);
			clickToPlayText.y = (MIN_HEIGHT * 0.5) + 10;
			focusPrompt.y = viewTop;
			
			if(UserData.settings.playerConsumed){
				clickToPlayText.text = (MOBILE ? "tap" : "click") + " to not play";
				clickToPlayText.bitmapData.colorTransform(clickToPlayText.bitmapData.rect, RED_COL);
			} else if(UserData.settings.ascended){
				clickToPlayText.text = (MOBILE ? "tap" : "click") + " to play again";
			}
		}
		
		/* The title banner on black, for the title screen and the focus prompt. The banner must stay the
		 * first child, resizeView() centers it. The black reaches as far as the view can ever grow */
		public function getTitleGfx():Sprite{
			var sprite:Sprite = new Sprite();
			sprite.graphics.beginFill(0x0);
			sprite.graphics.drawRect(0, -MAX_HEIGHT, MAX_WIDTH, MAX_HEIGHT * 2);
			var titleB:Bitmap;
			if(UserData.settings.playerConsumed){
				titleB = new library.BannerFailB();
			} else if(UserData.settings.ascended){
				titleB = new library.BannerCompleteB();
			} else {
				titleB = new library.BannerB();
			}
			sprite.addChild(titleB);
			titleB.y = MIN_HEIGHT * 0.5 - titleB.height * 0.5;
			titleB.scaleX = titleB.scaleY = 0.5;
			titleB.x = ((WIDTH - titleB.width) * 0.5) >> 0;
			return sprite;
		}
		
		/* Shows the ending that fits what the player brought home. Called in the dark middle of the
		 * transition after leaving by the portal home */
		public function epilogueInit():void{
			state = EPILOGUE;
			var type:int;
			var typeStr:String;
			if(UserData.gameState.husband){
				if(minion){
					type = Epilogue.HUSBAND;
					typeStr = "husband epilogue";
				} else {
					type = Epilogue.NO_HUSBAND ;
					typeStr = "no husband epilogue";
				}
			} else if(gameMenu.inventoryList.getItem(Item.YENDOR, Item.ARMOUR)){
				type = Epilogue.YENDOR;
				typeStr = "yendor epilogue";
			} else {
				type = Epilogue.EMPTY_HANDED;
				typeStr = "empty handed epilogue";
			}
			trackEvent(typeStr);
			epilogue = new Epilogue(type, this, renderer);
			instructionsHolder.addChild(epilogue);
			changeMusic();
		}
		
		/* Takes away the interface and the normal menu when the player's soul has been consumed. Called when it
		 * happens, and by setLevel() in every later session until the save is reset */
		public function consumedPlayerInit():void{
			playerHealthBar.visible = false;
			minionHealthBar.visible = false;
			playerXpBar.visible = false;
			enemyHealthBar.visible = false;
			miniMap.visible = false;
			keyItemStatus.visible = false;
			playerActionBar.visible = false;
			// these only exist with on-screen buttons
			if(searchButton) searchButton.visible = false;
			if(disarmButton) disarmButton.visible = false;
			playerConsumedMenu.select(0);
			menuCarousel.setCurrentMenu(playerConsumedMenu);
		}
		
		/* Fades out the instructions and goes back to what was there before. After the first time they are
		 * shown, the fade also gives the name of the level */
		private function clearInstructions():void{
			var levelName:String = "";
			if(firstInstructions){
				levelName = Map.getName(map.level, map.type);
				firstInstructions = false;
			}
			transition.init(function():void{
				if(instructions.parent) instructions.parent.removeChild(instructions);
				instructions = null;
				state = instructionsPreviousState;
				if(state == MENU){
					menuCarousel.activate();
				}
				changeMusic();
				
				if(missileButton) missileButton.alpha = 1;
				if(searchButton) searchButton.alpha = 1;
				if(disarmButton) disarmButton.alpha = 1;
			// the last argument makes main() run the transition to its end in the MENU state
			}, null, levelName, false, instructionsPreviousState == MENU);
		}
		
		/* A press of the mouse or a finger. Starts a swipe, see getMouseSwipe() */
		private function mouseDown(e:MouseEvent = null):void{
			// ignore the first click returning to the game
			//if(!MOBILE){
				//if(regainedFocus){
					//regainedFocus = false;
					//return;
				//}
			//}
			// not every player sends an activate event, so a click also clears the focus prompt
			if(state == UNFOCUSED){
				onFocus();
				return;
			}
			mouseSwipeSent = 0;
			mousePressed = true;
			lastMouseX = mouseDownX = mouseX;
			lastMouseY = mouseDownY = mouseY;
			// a touch on the joystick is a swipe that began at its middle
			stickHeld = false;
			if(portrait && stick && stick.parent && touchPad && touchPad.parent){
				var sx:Number = stick.mouseX;
				var sy:Number = stick.mouseY;
				// 10 pixels of slack around the ring
				if(sx * sx + sy * sy <= (STICK_RADIUS + 10) * (STICK_RADIUS + 10)){
					stickHeld = true;
					// so that a touch off to one side counts as a push that way at once
					mouseDownX = mouseX - sx;
					mouseDownY = mouseY - sy;
				}
			}
			updateStick();
			
			mousePressedCount = actualFrameCount;
		}
		
		private function mouseUp(e:MouseEvent = null):void{
			mousePressed = false;
			updateStick();
			mouseReleasedCount = actualFrameCount;
			// this is how you bypass security restrictions on method calls that require a MouseEvent to validate
			//if(Boolean(UIManager.mousePressedCallback)){
				//UIManager.mousePressedCallback();
				//UIManager.mousePressedCallback = null;
			//}
		}
		/* The direction the held mouse or finger is from where it was pressed, as Collider direction flags, or 0
		 * within 5 pixels. It keeps giving the direction for as long as it is held, so holding a swipe acts
		 * like holding a key. Only makes sense while mousePressed.
		 *
		 * diagonals allows two flags at once (for the player), menus use four directions only */
		public function getMouseSwipe(diagonals:Boolean = false):int{
			var vx:Number = mouseX - mouseDownX;
			var vy:Number = mouseY - mouseDownY;
			var len:Number = Math.sqrt(vx * vx + vy * vy);
			if(len > 5){
				if(diagonals){
					var r:Number = Math.atan2(vy, vx);
					// get one of 8 segments (we use 32 to get small corners)
					// n runs clockwise on screen from the left: 8 is up, 16 right, 24 down. Straight directions get 6
					// of the 32 parts each and the corners 2, so that a corner has to be meant
					var n:int = (int)((r + Math.PI) * MOUSE_SWIPE_SEGMENT);
					if(n >= 29 || n <= 2){
						mouseSwipeSent = Collider.LEFT;
					} else if(n <= 28 && n >= 27){
						mouseSwipeSent = Collider.LEFT | Collider.DOWN;
					} else if(n <= 26 && n >= 21){
						mouseSwipeSent = Collider.DOWN;
					} else if(n <= 20 && n >= 19){
						mouseSwipeSent = Collider.DOWN | Collider.RIGHT;
					} else if(n <= 18 && n >= 13){
						mouseSwipeSent = Collider.RIGHT;
					} else if(n <= 12 && n >= 11){
						mouseSwipeSent = Collider.RIGHT | Collider.UP;
					} else if(n <= 10 && n >= 5){
						mouseSwipeSent = Collider.UP;
					} else if(n <= 4 && n >= 3){
						mouseSwipeSent = Collider.UP | Collider.LEFT;
					}
					return mouseSwipeSent;
				} else {
					if(Math.abs(vy) > Math.abs(vx)){
						if(vy > 0){
							mouseSwipeSent = Collider.DOWN;
						} else {
							mouseSwipeSent = Collider.UP;
						}
					} else {
						if(vx > 0){
							mouseSwipeSent = Collider.RIGHT;
						} else {
							mouseSwipeSent = Collider.LEFT;
						}
					}
					return mouseSwipeSent;
				}
			}
			return 0;
		}
		
		/* Shows the pointer again, and moves the joystick between frames */
		private function mouseMove(e:MouseEvent):void{
			if(hideMouseFrames >= HIDE_MOUSE_FRAMES) Mouse.show();
			hideMouseFrames = 0;
			if(stickHeld) updateStick();
		}
		
		/* The menu key or button was pressed: opens or closes the menu, or moves on from a splash screen. The
		 * epilogue reads the menu key for itself */
		public function menuToggle():void{
			if(state == INSTRUCTIONS){
				clearInstructions();
			} else if(state == TITLE){
				if(!menuCarousel.active){
					menuCarousel.activate();
					titlePressMenuText.visible = false;
				}
			} else if(state == EPILOGUE){
			} else {
				pauseGame();
			}
		}
		
		/* Handles the menu key, and backspace to turn on the debug menu. Movement and hot keys are read each
		 * frame by PlayerBrain and Menu instead */
		private function keyPressed(e:KeyboardEvent):void{
			mouseSwipeSent = 0;
			if(Key.lockOut) return;
			if(Key.customDown(MENU_KEY) && !Game.dialog){
				menuToggle();
			}
			if(Key.isDown(Keyboard.BACKSPACE)){
				gameMenu.addDebugOption();
				if(fpsText) fpsText.visible = true;
			}
			/*
			if(Key.isDown(Key.T)){
				var portal:Portal = Portal.createPortal(Portal.MINION, game.player.mapX, game.player.mapY);
				portal.setCloneTemplate();
			}
			if(Key.isDown(Key.T)){
				if(balrog) balrog.death();
			}
			if(Key.isDown(Key.K)){
				//player.jump();
				player.setAsleep(true);
			}
			if(Key.isDown(Key.T)){
				renderer.gifBuffer.save();
			}
			if(Key.isDown(Key.T)){
				miniMap.reveal();
			}
			if(Key.isDown(Key.R)){
				reset();
			}
			if(Key.isDown(Key.P)){
				//minion.death("key");
				player.levelUp();
			}*/
		}
		
		/* A key or controller button clears the focus prompt, so the game can be started without a mouse */
		private function focusKeyDown(e:KeyboardEvent):void{
			if(state == UNFOCUSED) onFocus();
		}
		
		/* When the flash object loses focus we put up a splash screen to encourage players to click to play */
		private function onFocusLost(e:Event = null):void{
			if(state == UNFOCUSED) return;
			focusPreviousState = state;
			state = UNFOCUSED;
			// the release of a held key would go to another window
			Key.clearKeys();
			addChild(focusPrompt);
			changeMusic();
		}
		
		/* When focus returns we remove the splash screen -
		 * 
		 * WARNING: Activating fullscreen mode causes this method to be fired twice by the Flash Player
		 * for some unknown reason.
		 * 
		 * Any modification to this method should take this into account and protect against repeat calls
		 */
		private function onFocus(e:Event = null):void{
			if(focusPrompt.parent) focusPrompt.parent.removeChild(focusPrompt);
			if(state == UNFOCUSED) state = focusPreviousState;
			changeMusic();
		}
		
		/* Sends information to the Google Analytics tracking widget on the home page of redrogue.net
		 *
		 * Only does so in a web page that allows scripts, elsewhere it is just a trace */
		public function trackEvent(action:String, label:String = ""):void{
			var seconds:int = frameCount / 30;
			var params:Array = ["_trackEvent", "game_events_alpha", action, label, seconds];
			if(allowScriptAccess){
				ExternalInterface.call("_gaq.push", params);
			}
			trace(params);
		}
		
		/* VERSION_NUM with a dot before the last digit: 1.1 gives "1.1.0" */
		public static function versionToString():String{
			var str:String = "" + VERSION_NUM;
			if(str.length < 4) str += "0";
			return str.substr(0, str.length - 1) + "." + str.charAt(str.length - 1);
		}
	}
	
}