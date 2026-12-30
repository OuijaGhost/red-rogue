package {
	import com.robotacid.engine.Item;
	import com.robotacid.engine.Player;
	import com.robotacid.engine.Portal;
	import com.robotacid.gfx.Renderer;
	import com.robotacid.level.Content;
	import com.robotacid.level.Map;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.Gamepad;
	import com.robotacid.ui.Key;
	import com.robotacid.ui.menu.Menu;
	import com.robotacid.ui.menu.MenuOption;
	import com.robotacid.ui.menu.QuestMenuOption;
	import com.robotacid.util.Rng;
	import com.robotacid.ui.FileManager;
	import flash.net.navigateToURL;
	import flash.net.URLRequest;
	import flash.ui.Keyboard;
	import flash.net.SharedObject;
	import flash.utils.ByteArray;
	/**
	 * Provides an interface for storing game data in a shared object and restoring the game from
	 * the shared object
	 *
	 * Games are saved when going down stairs and through the menu. The difference being that
	 * a menu save will only capture the current state of the menu - not the player.
	 *
	 * There are two objects, both plain data (characters, items and portals are kept as XML):
	 *  settings  - outlives a character: options, keys, unlocked lore, the items left in the outside areas
	 *  gameState - the current run, replaced by initGameState() on a new game
	 *
	 * saveSettings() and saveGameState() copy the running game into these objects, push() writes the
	 * objects to disk and pull() reads them back. Game's constructor makes the defaults and then calls
	 * pull(), so a save made before a setting existed still gets a value for it.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class UserData {
		
		public static var game:Game
		public static var renderer:Renderer;
		
		public static var settings:Object;
		public static var gameState:Object;
		
		// serialised copies, only set while a save or load is under way
		public static var settingsBytes:ByteArray;
		public static var gameStateBytes:ByteArray;
		
		private static var loadSettingsCallback:Function;
		
		// stops push() and pull(), so the test bed can not overwrite a real save
		public static var disabled:Boolean = false;
		
		private static var i:int;
		
		public function UserData() {
			
		}
		
		/* Writes settings, and gameState unless settingsOnly, to the shared object on disk. Only writes what
		 * is already in those objects, call saveSettings() or saveGameState() first to capture the game */
		public static function push(settingsOnly:Boolean = false):void{
			if(disabled) return;
			
			var sharedObject:SharedObject = SharedObject.getLocal("red_rogue", "/");
			// SharedObject.data has a nasty habit of writing direct to the file
			// even when you're not asking it to. So we offload into a ByteArray instead.
			settingsBytes = new ByteArray();
			settingsBytes.writeObject(settings);
			sharedObject.data.settingsBytes = settingsBytes;
			if(!settingsOnly){
				gameStateBytes = new ByteArray();
				gameStateBytes.writeObject(gameState);
				sharedObject.data.gameStateBytes = gameStateBytes;
			}
			settingsBytes = null;
			gameStateBytes = null;
			// wrapper to send users to manage their shared object settings if blocked
			try{
				sharedObject.flush();
				sharedObject.close();
			} catch(e:Error){
				// the save could not be written. this used to open a flash player settings page that no longer exists
			}
		}
		
		/* Reads the save over the top of the default settings and gameState, which must exist already */
		public static function pull():void{
			if(disabled) return;
			
			// the save is kept at "/" so that it does not depend on the folder the game is run from.
			// saves made before this are in a place named after that folder - they are read once
			// from there, and the next save puts them in the new place
			var sharedObject:SharedObject = SharedObject.getLocal("red_rogue", "/");
			if(!sharedObject.data.settingsBytes && !sharedObject.data.gameStateBytes){
				try{
					var oldSharedObject:SharedObject = SharedObject.getLocal("red_rogue");
					if(oldSharedObject.data.settingsBytes || oldSharedObject.data.gameStateBytes) sharedObject = oldSharedObject;
				} catch(e:Error){}
			}
			
			// comment out the following blocks to flush save state bugs
			
			// the overwrite method is used to ensure older save data does not delete new features
			if(sharedObject.data.settingsBytes){
				settingsBytes = sharedObject.data.settingsBytes;
				overwrite(settings, settingsBytes.readObject());
			}
			if(sharedObject.data.gameStateBytes){
				gameStateBytes = sharedObject.data.gameStateBytes;
				overwrite(gameState, gameStateBytes.readObject());
			}/**/
			settingsBytes = null;
			gameStateBytes = null;
			try{
				sharedObject.flush();
				sharedObject.close();
			} catch(e:Error){
				
			}
		}
		
		/* Wipes the save back to defaults: settings and unlocked lore as well as the current game */
		public static function reset():void{
			initSettings();
			initGameState();
			push();
		}
		
		/* Copies every variable in source on to target, replacing those of the same name. Variables that only
		 * target has are left alone. It is one level deep: an object in source replaces the whole object */
		public static function overwrite(target:Object, source:Object):void{
			for(var key:String in source){
				target[key] = source[key];
			}
		}
		
		/* This is populated on the fly by com.robotacid.level.Content */
		public static function initGameState():void{
			var i:int, j:int, xml:XML;
			
			// note: runeNameBuffer is not used after this
			var runeNameBuffer:Array;
			if(gameState) runeNameBuffer = gameState.runeNames.slice();
			
			gameState = {
				player:{
					// a new game starts on level 1, as though the player had walked in by the stairs from the overworld
					previousLevel:Map.OVERWORLD,
					previousPortalType:Portal.STAIRS,
					previousMapType:Map.AREA,
					currentLevel:1,
					currentMapType:Map.MAIN_DUNGEON,
					// null xml means there is no character to restore, Game.setLevel() and the title menu test for this
					xml:null,
					health:0,
					xp:0,
					keyItem:false
				},
				inventory:{
					weapons:[],
					armour:[],
					runes:[],
					hearts:[]
				},
				runeNames:[],
				storyCharCodes:[],
				quests:[<quest name={"get the amulet of yendor"} type={QuestMenuOption.MACGUFFIN} num={0} commissioner={"@"} xpReward={0} />],
				randomSeed:Rng.seedFromDate(),
				husband:false
			};
			
			initMinion();
			initBalrog();
			
			var total:int = Item.stats["rune names"].length;
			for(i = 0; i < total; i++){
				gameState.runeNames.push(Item.UNIDENTIFIED);
			}
			// the identify rune's name is already known (obviously)
			gameState.runeNames[Item.IDENTIFY] = Item.stats["rune names"][Item.IDENTIFY];
		}
		
		/* Save the state of the identification game when identified runes are left in areas */
		public static function saveRuneNamesFromFloor():void{
			var i:int, j:int, k:int, children:XMLList, xml:XML, chests:Array;
			// only runes still in a chest in an area keep their names from one game to the next
			var name:int, type:int;
			var total:int = Item.stats["rune names"].length;
			settings.savedRuneNames.length = 0.
			for(i = 0; i < total; i++){
				settings.savedRuneNames.push(Item.UNIDENTIFIED);
			}
			for(i = 0; i < settings.areaContent.length; i++){
				chests = settings.areaContent[i].chests;
				for(j = 0; j < chests.length; j++){
					children = chests[j].children();
					for each(xml in children){
						name = xml.@name;
						type = xml.@type;
						if(type == Item.RUNE && gameState.runeNames[name] != Item.UNIDENTIFIED){
							settings.savedRuneNames[name] = gameState.runeNames[name];
						}
					}
				}
			}
		}
		
		/* Load the state of the identification game from the save */
		public static function loadRuneNames():void{
			var i:int, str:String;
			var total:int = settings.savedRuneNames.length;
			for(i = 0; i < total; i++){
				str = settings.savedRuneNames[i];
				if(str != Item.UNIDENTIFIED && gameState.runeNames[i] == Item.UNIDENTIFIED){
					Item.revealName(i, game.gameMenu.inventoryList.runesList);
				}
			}
		}
		
		/* Data for a fresh minion. gameState.minion becomes false when the minion dies */
		public static function initMinion():void{
			gameState.minion = {
				xml:null,
				health:0
			};
		}
		
		/* Data for a fresh balrog. mapLevel is the dungeon level it is on, Content sets the real one.
		 * gameState.balrog becomes false when the balrog dies */
		public static function initBalrog():void{
			gameState.balrog = {
				xml:null,
				health:0,
				mapLevel:int.MAX_VALUE
			};
		}
		
		/* Captures the player, minion, inventory and quests into gameState. The arguments are the level about
		 * to be entered, not the one being left: a restored game starts at the entrance of that level */
		public static function saveGameState(currentLevel:int, currentMapType:int):void{
			gameState.player.previousLevel = Player.previousLevel;
			gameState.player.previousPortalType = Player.previousPortalType;
			gameState.player.previousMapType = Player.previousMapType;
			gameState.player.currentLevel = currentLevel;
			gameState.player.currentMapType = currentMapType;
			gameState.player.xml = game.player.toXML();
			gameState.player.health = game.player.health;
			gameState.player.xp = game.player.xp;
			gameState.player.keyItem = game.player.keyItem;
			// gameState.minion can outlast the minion, whose soul may have been consumed in an earlier game
			if(gameState.minion && game.minion){
				gameState.minion.xml = game.minion.toXML();
				gameState.minion.health = game.minion.health;
			}
			gameState.inventory = game.gameMenu.inventoryList.saveToObject();
			gameState.quests = game.gameMenu.loreList.questsList.saveToArray();
			if(game.map.type == Map.AREA) saveRuneNamesFromFloor();
		}
		
		/* Create the default settings object to initialise the game from */
		public static function initSettings():void{
			settings = {
				// in order: up, down, left, right, menu, then the ten hot keys (see Game.UP_KEY and on)
				customKeys:[Key.W, Key.S, Key.A, Key.D, Keyboard.SPACE, Key.F, Key.Z, Key.X, Key.C, Key.V, Key.M, Key.NUMBER_1, Key.NUMBER_2, Key.NUMBER_3, Key.NUMBER_4],
				sfx:true,
				music:true,
				screenshakeOff:false,
				// view options, see Game.fitStage() and Game.applySmoothing()
				wideView:true,
				wholeScale:false,
				smoothScale:false,
				autoSortInventory:true,
				// menuMoveSpeed is Menu.moveDelay, consoleScrollDir is -1 for text scrolling up and 1 for down
				menuMoveSpeed:4,
				consoleScrollDir: -1,
				// a seed the player has typed in, 0 for a random one
				randomSeed:0,
				dogmaticMode:false,
				multiplayer:false,
				livesAvailable:3,
				// menu paths for the hot keys: each branch is a step into the menu, by option number and name
				hotKeyMaps:[
					<hotKey>
					  <branch selection="0" name="actions" context="null"/>
					  <branch selection="3" name="shoot" context="missile"/>
					</hotKey>,
					<hotKey>
					  <branch selection="0" name="actions" context="null"/>
					  <branch selection="0" name="search" context="null"/>
					</hotKey>,
					<hotKey>
					  <branch selection="0" name="actions" context="null"/>
					  <branch selection="2" name="disarm trap" context="null"/>
					</hotKey>,
					<hotKey>
					  <branch selection="0" name="actions" context="null"/>
					  <branch selection="1" name="summon" context="null"/>
					</hotKey>,
					<hotKey>
					  <branch selection="0" name="actions" context="null"/>
					  <branch selection="4" name="jump" context="null"/>
					</hotKey>,
					<hotKey>
					  <branch selection="3" name="options" context="null"/>
					  <branch selection="18" name="multiplayer" context="null"/>
					  <branch selection="1" name="minion shoot" context="minion missile"/>
					</hotKey>
				],
				loreUnlocked:{
					races:[],
					weapons:[],
					armour:[]
				},
				// lasting outcomes: characters lost to the balrog's face, and whether the game has been completed
				playerConsumed:false,
				minionConsumed:false,
				ascended:false,
				areaContent:[],
				savedRuneNames:[]
			};
			
			// what lies in each outside area, indexed by Map.OVERWORLD and Map.UNDERWORLD
			settings.areaContent = [];
			for(var level:int = 0; level < Content.TOTAL_AREAS; level++){
				settings.areaContent.push({
					chests:[],
					monsters:[],
					portals:[]
				});
			}
			// one special item, waiting in a chest in the overworld
			var specialItemChest:XML = <chest />;
			settings.specialItemChest = specialItemChest;
			specialItemChest.appendChild(Content.SPECIAL_ITEMS[game.random.rangeInt(Content.SPECIAL_ITEMS.length)]);
			if(settings.areaContent[Map.UNDERWORLD].portals.length == 0){
				Content.setUnderworldPortal(Content.UNDERWORLD_PORTAL_LEVEL, Map.MAIN_DUNGEON);
			}
		}
		
		/* Captures the running game's options into the settings object. It does not write to disk, call push()
		 * for that. Uses the menus, the console and the renderer, so they must exist */
		public static function saveSettings():void{
			settings.customKeys = Key.custom.slice();
			settings.padBindings = Gamepad.saveBindings();
			settings.sfx = SoundManager.sfx;
			settings.music = SoundManager.music;
			settings.autoSortInventory = game.gameMenu.inventoryList.autoSort;
			settings.menuMoveSpeed = Menu.moveDelay;
			settings.consoleScrollDir = game.console.targetScrollDir;
			settings.randomSeed = Map.seed;
			settings.dogmaticMode = game.dogmaticMode;
			settings.multiplayer = game.multiplayer;
			settings.screenshakeOff = renderer.screenshakeOff;
			settings.livesAvailable = game.livesAvailable.value + game.lives.value;
			// fix for previous error in livesAvailable code
			if(settings.livesAvailable > 3) settings.livesAvailable = 3;
			settings.hotKeyMaps = [];
			settings.loreUnlocked = {
				races:[],
				weapons:[],
				armour:[]
			};
			
			// save the hotkeymaps
			// one entry per hot key slot, null for an empty one
			for(i = 0; i < game.gameMenu.hotKeyMaps.length; i++){
				if(game.gameMenu.hotKeyMaps[i]) settings.hotKeyMaps.push(game.gameMenu.hotKeyMaps[i].toXML());
				else settings.hotKeyMaps.push(null);
			}
			// save lore
			var options:Vector.<MenuOption>;
			var record:Array;
			options = game.gameMenu.loreList.racesList.options;
			record = settings.loreUnlocked.races;
			for(i = 0; i < options.length; i++){
				record[i] = options[i].active;
			}
			options = game.gameMenu.loreList.weaponsList.options;
			record = settings.loreUnlocked.weapons;
			for(i = 0; i < options.length; i++){
				record[i] = options[i].active;
			}
			options = game.gameMenu.loreList.armourList.options;
			record = settings.loreUnlocked.armour;
			for(i = 0; i < options.length; i++){
				record[i] = options[i].active;
			}
		}
		
		/* Saves the settings to a file */
		public static function saveSettingsFile():void{
			settingsBytes = new ByteArray();
			settingsBytes.writeObject(settings);
			FileManager.save(settingsBytes, "settings.dat");
			settingsBytes = null;
		}
		
		/* Loads settings and executes a callback when finished */
		public static function loadSettingsFile(callback:Function = null):void{
			loadSettingsCallback = callback;
			FileManager.load(loadSettingsFileComplete, null, [FileManager.DAT_FILTER]);
		}
		/* The file has been read into FileManager.data. Values already copied out of settings (keys, sound)
		 * are not refreshed, the menu asks for a restart */
		private static function loadSettingsFileComplete():void{
			settingsBytes = FileManager.data;
			overwrite(settings, settingsBytes.readObject());
			if(Boolean(loadSettingsCallback)) loadSettingsCallback();
			loadSettingsCallback = null;
		}
		
	}

}