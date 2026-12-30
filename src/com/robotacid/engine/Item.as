package com.robotacid.engine {
	import com.robotacid.ai.Brain;
	import com.robotacid.geom.Pixel;
	import com.robotacid.level.Map;
	import com.robotacid.engine.Entity;
	import com.robotacid.gfx.ItemMovieClip;
	import com.robotacid.level.Surface;
	import com.robotacid.phys.Cast;
	import com.robotacid.phys.Collider;
	import com.robotacid.ui.menu.InventoryMenuList;
	import com.robotacid.ui.menu.MenuList;
	import com.robotacid.ui.menu.MenuOptionStack;
	import com.robotacid.ui.menu.QuestMenuOption;
	import com.robotacid.util.HiddenInt;
	import flash.display.DisplayObject;
	import flash.display.MovieClip;
	import flash.filters.GlowFilter;
	import flash.geom.ColorTransform;
	import flash.geom.Rectangle;
	
	/**
	* The usable item object -
	*
	* These are equippable, and usable in numerous ways.
	* This objects serves to bring all items in the game under one roof.
	*
	* type and name together say what it is: name is an index into the lists in itemStats.json for that type.
	* Two special cases: the name of a HEART is the Character name (race) it came from, and FACE armour (the
	* Face subclass) keeps the race it turns the wearer into in level.
	*
	* An item is only an active Entity with a collider while it lies on the map (location == DROPPED). Carried
	* items are held in the inventory menu (player and minion) or in Character.loot (everyone else). Make items
	* with Content.XMLToEntity(), it picks the right class and applies the enchantments.
	*
	* @author Aaron Steed, robotacid.com
	*/
	public class Item extends ColliderEntity{
		
		public var type:int; // WEAPON, ARMOUR, RUNE, ...
		public var level:int; // 1 to MAX_LEVEL, adds to the stats
		public var nameStr:String;
		
		// states
		public var location:int; // see the location constants
		public var stacked:Boolean; // stands for several identical items in the inventory menu
		public var holyState:int; // cursed or blessed, see the holy state constants
		public var twinkleCount:int; // frames until the next twinkle
		public var range:int; // bit flags: MELEE, MISSILE, THROWN. A weapon can have several
		public var position:int; // armour only: HAT follows the head, FULL_BODY does not
		public var user:Character; // who has this equipped, or null
		public var uniqueNameStr:String; // a name of its own, shown instead of the type. null for none
		// Character type flags (PLAYER, MINION) of whoever threw this, so that it goes back in their hand when
		// it is picked up again. 0 for off
		public var autoEquip:int;
		
		// stats
		// (these are added to the stats of the Character using the item, for their meaning see Character)
		public var damage:Number;
		public var attack:Number;
		public var defence:Number;
		public var stun:Number;
		public var knockback:Number;
		public var endurance:Number;
		public var leech:Number;
		public var thorns:Number;
		public var butcher:Number; // added to the chance of plucking a heart from a kill
		
		// the enchantments, null when there are none
		public var effects:Vector.<Effect>;
		public var missileGfxClass:Class; // what a MISSILE weapon shoots
		private var bounds:Rectangle; // of the graphic with a 1 pixel border, used to place it when dropped
		
		/* Holds the status of what rune names have been learned: the name to show for each rune, UNIDENTIFIED
		 * until revealName() is called for it */
		public static var runeNames:Array;
		
		/* Not read anywhere. The recursive loop when equipping armour that changes stats is blocked in Face */
		private static var recursionBlock:Boolean = false;
		
		// types
		public static const WEAPON:int = 0;
		public static const ARMOUR:int = 1;
		public static const RUNE:int = 2;
		public static const HEART:int = 3;
		public static const QUEST_GEM:int = 4;
		public static const KEY:int = 5;
		
		// location
		// made, but nowhere in the game yet
		public static const UNASSIGNED:int = 0;
		public static const DROPPED:int = 1; // lying on the map
		public static const INVENTORY:int = 2;
		public static const EQUIPPED:int = 3;
		public static const FLIGHT:int = 4; // thrown, carried by a Missile
		
		// ranges
		// (bit flags, "weapon ranges" in itemStats.json holds the sum of them for each weapon)
		public static const MELEE:int = 1 << 0;
		public static const MISSILE:int = 1 << 1;
		public static const THROWN:int = 1 << 2;
		
		// positions
		public static const HAT:int = 0;
		public static const FULL_BODY:int = 1;
		
		// item names - keeping these constants because I can refactor them easier than
		// references to itemStats.json which I may want to change
		
		// weapons
		// The number is the position in the lists in itemStats.json, and is what goes in save files:
		// never renumber these, only add to the end
		public static const KNIFE:int = 0;
		public static const GAUNTLET:int = 1;
		public static const DAGGER:int = 2;
		public static const MACE:int = 3;
		public static const SHORT_BOW:int = 4;
		public static const WHIP:int = 5;
		public static const SWORD:int = 6;
		public static const ARBALEST:int = 7;
		public static const SPEAR:int = 8;
		public static const CHAKRAM:int = 9;
		public static const STAFF:int = 10;
		public static const BOMB:int = 11;
		public static const ARQUEBUS:int = 12;
		public static const HAMMER:int = 13;
		public static const LONG_BOW:int = 14;
		public static const GUN_BLADE:int = 15;
		public static const SCYTHE:int = 16;
		public static const CHAOS_WAND:int = 17;
		public static const LIGHTNING:int = 18;
		public static const LEECH_WEAPON:int = 19;
		public static const GUN_LEECH:int = 20;
		public static const COG:int = 21;
		public static const HARPOON:int = 22;
		public static const SARKEESIAN:int = 23;
		
		// armour
		public static const FLIES:int = 0;
		public static const TIARA:int = 1;
		public static const FEDORA:int = 2;
		public static const TOP_HAT:int = 3;
		public static const FIRE_FLIES:int = 4;
		public static const HALO:int = 5;
		public static const BEES:int = 6;
		public static const VIKING_HELM:int = 7;
		public static const SKULL:int = 8;
		public static const CROWN:int = 9;
		public static const BLOOD:int = 10;
		public static const GOGGLES:int = 11;
		public static const WIZARD_HAT:int = 12;
		public static const HELMET:int = 13;
		public static const INVISIBILITY:int = 14;
		public static const KNIVES:int = 15;
		public static const INDIFFERENCE:int = 16;
		public static const CHAOS_HELM:int = 17;
		public static const FACE:int = 18;
		public static const YENDOR:int = 19;
		public static const FEZ:int = 20;
		
		// runes
		public static const LIGHT:int = 0;
		public static const HEAL:int = 1;
		public static const BLEED:int = 2;
		public static const IDENTIFY:int = 3;
		public static const UNDEAD:int = 4;
		public static const TELEPORT:int = 5;
		public static const THORNS:int = 6;
		public static const NULL:int = 7;
		public static const PORTAL:int = 8;
		public static const SLOW:int = 9;
		public static const HASTE:int = 10;
		public static const HOLY:int = 11;
		public static const PROTECTION:int = 12;
		public static const STUN:int = 13;
		public static const POLYMORPH:int = 14;
		public static const CONFUSION:int = 15;
		public static const FEAR:int = 16;
		public static const LEECH_RUNE:int = 17;
		public static const XP:int = 18;
		public static const CHAOS:int = 19;
		// there is no rune for this effect
		public static const FEMALE_POLYMORPH:int = 20;
		
		// holy states
		public static const NO_CURSE:int = 0;
		public static const CURSE_HIDDEN:int = 1; // cursed, but the player does not know yet
		public static const CURSE_REVEALED:int = 2;
		public static const BLESSED:int = 3;
		
		public static const MAX_LEVEL:int = 20;
		public static const DROP_GLOW_FILTER:GlowFilter = new GlowFilter(0xFFFFFF, 0.5, 2, 2, 1000);
		public static const INDIFFERENCE_ALPHA:Number = 0.5;
		/* We don't want the RNG to create leech and yendor items */
		public static const ITEM_MAX:int = 19; // not read anywhere
		public static const HEALTH_PER_HEART:Number = 0.333; // share of the health of the heart's race
		public static const TWINKLE_DELAY:int = 20;
		public static const UNIDENTIFIED:String = "?";
		
		// Balance data. Game decodes the JSON into stats at start up. Every key is a list with one entry per item
		// name, "x levels" is what each item level adds to "x"
		[Embed(source = "itemStats.json", mimeType = "application/octet-stream")] public static var statsData:Class;
		public static var stats:Object;
		
		/* Starts inactive and without a collider, see dropToMap() and collect() */
		public function Item(mc:DisplayObject, name:int, type:int, level:int) {
			super(mc, false);
			this.type = type;
			this.name = name;
			this.level = level;
			active = false;
			setStats();
			holyState = NO_CURSE;
			location = UNASSIGNED;
			stacked = false;
			callMain = true;
			autoEquip = 0;
			user = null;
			uniqueNameStr = null;
			twinkleCount = TWINKLE_DELAY + game.random.range(TWINKLE_DELAY);
		}
		
		/* Sets all stats from itemStats.json using type, name, level and effects. Call it after changing any of
		 * those. The result for a stat is: base + per level * level */
		public function setStats():void{
			var i:int, effect:Effect;
			if(type == WEAPON){
				nameStr = stats["weapon names"][name];
				damage = stats["weapon damages"][name] + stats["weapon damage levels"][name] * level;
				attack = stats["weapon attacks"][name] + stats["weapon attack levels"][name] * level;
				stun = stats["weapon stuns"][name];
				knockback = stats["weapon knockbacks"][name] * Character.KNOCKBACK_DIST;
				butcher = stats["weapon butchers"][name];
				range = stats["weapon ranges"][name];
				
				// missile ammo
				if(name == SHORT_BOW) missileGfxClass = ShortBowArrowMC;
				else if(name == ARBALEST) missileGfxClass = ArbalestBoltMC;
				else if(name == ARQUEBUS) missileGfxClass = ArquebusBulletMC;
				else if(name == LONG_BOW) missileGfxClass = LongBowArrowMC;
				else if(name == GUN_BLADE) missileGfxClass = GunBladeBulletMC;
				else if(name == CHAOS_WAND) missileGfxClass = ThrownRuneMC;
				else if(name == GUN_LEECH) missileGfxClass = ThrownRuneMC;
				
				// special effects
				if(name == LEECH_WEAPON || name == GUN_LEECH){
					leech = Effect.LEECH_PER_LEVEL * level;
				} else {
					leech = 0;
				}
				// some enchantments only raise a stat of the item, the rest act on Characters (see Effect.applicable)
				if(effects){
					for(i = 0; i < effects.length; i++){
						effect = effects[i];
						if(effect.name == Effect.LEECH) leech += Effect.LEECH_PER_LEVEL * effect.level;
						else if(effect.name == Effect.STUN) stun += Effect.STUN_PER_LEVEL * effect.level;
					}
				}
				
			} else if(type == ARMOUR){
				nameStr = stats["armour names"][name];
				defence = stats["armour defences"][name] + stats["armour defence levels"][name] * level;
				endurance = stats["armour endurances"][name];
				position = stats["armour positions"][name];
				
				// special effects
				if(name == BEES){
					thorns = Effect.THORNS_PER_LEVEL * level;
				} else if(name == KNIVES){
					// knives reflect twice the damage that bees do
					thorns = Effect.THORNS_PER_LEVEL * level * 2;
				} else {
					thorns = 0;
				}
				if(effects){
					for(i = 0; i < effects.length; i++){
						effect = effects[i];
						if(effect.name == Effect.THORNS) thorns += Effect.THORNS_PER_LEVEL * effect.level;
					}
				}
				
			} else if(type == RUNE){
				nameStr = stats["rune names"][name];
				range = THROWN;
				
			} else if(type == QUEST_GEM){
				nameStr = "quest gem";
				
			} else if(type == KEY){
				nameStr = "quest gem";
			}
		}
		
		/* Initialises the collider for this Entity */
		override public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void{
			
			// Items drawn by code can have no size of their own
			bounds = gfx.getBounds(gfx);
			if(bounds.width == 0){
				bounds.x = 0;
				bounds.y = 0;
				bounds.width = 8;
				bounds.height = 8;
			} else {
				bounds.x -= 1;
				bounds.y -= 1;
				bounds.width += 2;
				bounds.height += 2;
			}
			
			collider = new Collider(x - bounds.width * 0.5, y - bounds.height, bounds.width, bounds.height, Game.SCALE, properties, ignoreProperties, state);
			
			collider.userData = this;
			mapX = (collider.x + collider.width * 0.5) * Game.INV_SCALE;
			mapY = (collider.y + collider.height * 0.5) * Game.INV_SCALE;
		}
		
		/* Runs from game.items while on the map: tracks the tile, hides it in the dark, handles pick up */
		override public function main():void {
			if(collider.state == Collider.STACK){
				// out of view: park on the map until the view returns
				if(!game.mapTileManager.contains(collider.x + collider.width * 0.5, collider.y + collider.height * 0.5)) remove();
			} else {
				mapX = (collider.x + collider.width * 0.5) * Game.INV_SCALE;
				mapY = (collider.y + collider.height * 0.5) * Game.INV_SCALE;
			}
			// concealing the item in the dark will help avoid showing a clipped effect on the edge
			// of the light map
			if(game.map.type == Map.AREA) gfx.visible = true;
			else gfx.visible = game.lightMap.darkImage.getPixel32(mapX, mapY) != 0xFF000000 || game.player.infravision > 1;
			
			// check for collection by player
			if(
				// the player picks up by pressing up while overlapping the item
				(game.player.actions & Collider.UP) &&
				!game.player.indifferent &&
				collider.x + collider.width > game.player.collider.x &&
				game.player.collider.x + game.player.collider.width > collider.x &&
				collider.y + collider.height > game.player.collider.y &&
				game.player.collider.y + game.player.collider.height > collider.y &&
				active
			){
				if(type == KEY && game.player.keyItem){
					// fires a warning once if a key is already carried
					game.player.setKeyItem(true);
				} else {
					collect(game.player);
					game.soundQueue.add("pickUp");
				}
			}
		}
		
		/* Moves the item from the map or the air to a Character: into the inventory for the player and the minion,
		 * otherwise into their loot. Quest gems and keys are used up here instead of being stored.
		 * print: announce it in the console. caught: it was caught in flight */
		public function collect(character:Character, print:Boolean = true, caught:Boolean = false):void{
			if(location == DROPPED){
				collider.world.removeCollider(collider);
				active = false;
			}
			location = INVENTORY;
			if(character == game.player || character == game.minion){
				if(print) game.console.print(character.nameToString() + (caught ? " caught " : " picked up ") + nameToString());
				if(type == QUEST_GEM){
					game.gameMenu.loreList.questsList.questCheck(QuestMenuOption.COLLECT);
					return;
				}
				if(type == KEY){
					game.player.setKeyItem(true);
					return;
				}
				game.gameMenu.inventoryList.addItem(this, autoEquip > 0);
				if(print && type == ARMOUR && name == YENDOR){
					game.gameMenu.loreList.questsList.questCheck(QuestMenuOption.MACGUFFIN);
				}
				// put a thrown weapon back in the hand of its thrower, unless that hand is taken or they are shooting
				if(type == WEAPON && (range & THROWN) && autoEquip){
					if((autoEquip & Character.MINION) && game.minion && !game.minion.throwable && !(game.minion.weapon && (game.minion.weapon.range & MISSILE))) game.minion.equip(this, true);
					else if((autoEquip & Character.PLAYER) && !game.player.throwable && !(game.player.weapon && (game.player.weapon.range & MISSILE))) game.player.equip(this, true);
				}
			} else {
				if(print && caught) game.console.print(character.nameToString() + " caught " + nameToString());
				character.loot.push(this);
			}
			// undo setDroppedRender()
			gfx.filters = [];
			gfx.visible = true;
			gfx.scaleX = 1;
		}
		
		/* Puts this item on the map */
		public function dropToMap(mx:int, my:int, active:Boolean = true):void{
			// mx and my are in tiles. active false is for items made with the level, these are placed on the map's
			// entities layer by the caller and are activated by MapTileConverter when they come into view
			location = DROPPED;
			mapX = mx;
			mapY = my;
			mapZ = MapTileManager.ENTITY_LAYER;
			setDroppedRender();
			createCollider((mx + 0.5) * Game.SCALE, (my + 1) * Game.SCALE, Collider.ITEM | Collider.SOLID, 0, Collider.FALL);
			this.active = active;
			if(active){
				game.items.push(this);
				game.world.restoreCollider(collider);
				// resolve being dropped inside a wall by teleporting out
				if(game.world.map[mapY][mapX] & Collider.WALL){
					renderer.createSparkRect(collider, 20, 0, -1);
					var dest:Pixel = Effect.getTeleportTarget(mapX, mapY, game.world.map, game.mapTileManager.mapRect, Boolean(Surface.fragmentationMap));
					collider.x = (dest.x + 0.5) * Game.SCALE;
					collider.y = (dest.y + 1) * Game.SCALE;
					renderer.createSparkRect(collider, 20, 0, -1);
					game.console.print("the " + nameToString() + " became displaced");
				}
			}
		}
		
		/* Destroy a dropped item */
		public function destroyOnMap(sparks:Boolean = false):void{
			if(location == DROPPED){
				collider.world.removeCollider(collider);
				active = false;
			}
			location = UNASSIGNED;
			gfx.filters = [];
			gfx.visible = true;
			gfx.scaleX = 1;
			renderer.createSparkRect(collider, collider.width + collider.height);
		}
		
		/* Increases current level of item and sets attributes accordingly */
		public function levelUp(n:int = 1):void{
			// always goes up by one, n is only used in the test for the maximum
			if(!(type == WEAPON || type == ARMOUR)) return;
			if(level + n <= Game.MAX_LEVEL){
				level += 1;
			}
			setStats();
		}
		
		/* Adjusts the graphics for the Item for being dropped to the map and adds a GlowFilter to make it more
		 * visible against the grey background */
		public function setDroppedRender():void{
			gfx.transform.colorTransform = new ColorTransform();
			if(gfx is ItemMovieClip) (gfx as ItemMovieClip).setDropRender();
			gfx.scaleX = 1;
			gfx.filters = [DROP_GLOW_FILTER];
		}
		
		/* Can this item be enchanted? */
		public function enchantable(runeName:int):Boolean{
			// Only refuses what would have no use: a level or an effect at its maximum, or a portal to
			// an item dungeon from outside of the main dungeon
			if(level == Game.MAX_LEVEL && (
				runeName == XP ||
				(
					runeName == LEECH_RUNE &&
					(
						(type == WEAPON && name == LEECH_WEAPON) ||
						(type == ARMOUR && name == BLOOD)
					)
				)
			)) return false;
			else if(runeName == PORTAL && game.map.type != Map.MAIN_DUNGEON) return false;
			if(!effects) return true;
			for(var i:int = 0; i < effects.length; i++){
				if(effects[i].name == runeName && effects[i].level >= Game.MAX_LEVEL) return false;
			}
			return true;
		}
		
		/* Turns this item into a cursed item - it cannot be unequipped by the player other than through Effects */
		public function applyCurse():void{
			if(holyState == CURSE_REVEALED || holyState == BLESSED) return;
			// no cursed indifference - that would be silly
			if(type == ARMOUR && name == INDIFFERENCE) return;
			
			holyState = CURSE_HIDDEN;
			
			// the wearer notices at once
			if(location == EQUIPPED){
				revealCurse();
			}
		}
		
		/* Reveals that this item is cursed in the menu */
		public function revealCurse(identify:Boolean = false):void{
			// identify is true when a rune reveals it, user can be null then
			if(identify || (user && (user == game.player || user == game.minion))){
				var str:String = uniqueNameStr ? uniqueNameStr : nameStr;
				game.console.print("the " + str + " is cursed!");
				if(!identify && user.undead) game.console.print("but the dead are unaffected...");
			}
			autoEquip = 0;
			holyState = CURSE_REVEALED;
		}
		
		/* Adds special abilities to a Character when equipped */
		public function addBuff(character:Character):void{
			// Called by Character.equip(). Effects are handled there, this is for what the item does by itself.
			// Everything done here must be undone in removeBuff()
			var i:int, brain:Brain;
			if(thorns) character.thorns += thorns;
			if(type == ARMOUR){
				if(name == GOGGLES){
					character.setInfravision(character.infravision + 1);
				} else if(name == INDIFFERENCE){
					// indifference cancels collision with monsters and makes monsters ignore the user
					character.gfx.alpha = INDIFFERENCE_ALPHA;
					// most things already ignore corpses, so posing as one lets the user pass through them
					character.collider.properties |= Collider.CORPSE;
					character.indifferent = true;
					if(character.type == Character.PLAYER || character.type == Character.MINION){
						character.collider.ignoreProperties |= Collider.MONSTER | Collider.HEAD | Collider.GATE;
						for(i = 0; i < Brain.monsterCharacters.length; i++){
							// make everyone hunting the user lose interest
							brain = Brain.monsterCharacters[i].brain;
							if(brain && brain.target == user) brain.clear();
						}
						if(character.type == Character.PLAYER && character.weapon){
							game.gameMenu.missileOption.active = false;
						}
					} else if(character.type == Character.MONSTER){
						character.collider.ignoreProperties |= Collider.PLAYER | Collider.HEAD | Collider.GATE;
						for(i = 0; i < Brain.playerCharacters.length; i++){
							brain = Brain.playerCharacters[i].brain;
							if(brain && brain.target == user) brain.clear();
						}
					}
				}
			}
		}
		
		/* Removes previously added abilities from a Character */
		public function removeBuff(character:Character):void{
			if(thorns){
				character.thorns -= thorns;
			}
			if(type == ARMOUR){
				if(name == GOGGLES){
					character.setInfravision(character.infravision - 1);
				} else if(name == INDIFFERENCE){
					// indifference cancels collision with monsters and makes monsters ignore the user
					character.indifferent = false;
					// character alpha should return to normal (there's few lines in the Character object that see to this)
					// (see the end of Character.render())
					character.collider.properties &= ~Collider.CORPSE;
					if(character.type == Character.PLAYER || character.type == Character.MINION){
						character.collider.ignoreProperties &= ~(Collider.MONSTER | Collider.HEAD | Collider.GATE);
						if(character.type == Character.PLAYER && character.weapon){
							game.gameMenu.missileOption.active = Boolean(character.weapon.range & (MISSILE | THROWN));
						}
						// teleport the player out of locked areas if they have no key
						if(
							character.type == Character.PLAYER &&
							!game.player.keyItem &&
							Surface.fragmentationMap &&
							Surface.fragmentationMap.getPixel32(character.mapX, character.mapY) != Surface.entranceCol
						){
							Effect.teleportCharacter(character);
						}
						
					} else if(character.type == Character.MONSTER){
						character.collider.ignoreProperties &= ~(Collider.PLAYER | Collider.HEAD | Collider.GATE);
					}
				}
			}
		}
		
		/* Creates a unique name for the Item */
		public function createUniqueNameStr():void{
			if(type == WEAPON){
				uniqueNameStr = stats["unique weapon names"][name][game.random.rangeInt(stats["unique weapon names"][name].length)];
			} else if(type == ARMOUR){
				// the level of a face is a race
				if(name == FACE){
					var str:String = Character.stats["unique names"][level][game.random.rangeInt(Character.stats["unique names"][level].length)];
					uniqueNameStr = str + (str.charAt(str.length - 1) == "s" ? "'" : "'s") + " face";
				} else {
					uniqueNameStr = stats["unique armour names"][name][game.random.rangeInt(stats["unique armour names"][name].length)];
				}
			}
		}
		
		public function toString():String {
			return nameToString();
		}
		
		/* The name for menus and the console, with prefixes:
		 * w: worn by the player, m: worn by the minion, wt: / mt: held ready to throw,
		 * - cursed, * blessed, + enchanted */
		override public function nameToString():String {
			var str:String = "";
			if(user && user == game.player){
				str += "w";
				if(game.player.throwable == this) str += "t";
				str += ": ";
			} else if(user && user == game.minion){
				str += "m";
				if(game.minion.throwable == this) str += "t";
				str += ": ";
			}
			//if(stack > 0) str += stack + "x ";
			//if(level > 0) str += "+" + level + " ";
			
			if(holyState == CURSE_REVEALED) str += "- ";
			else if(holyState == BLESSED) str += "* ";
			else if(effects) str += "+ ";
			
			if(uniqueNameStr) return str + uniqueNameStr;
			else if(type == RUNE) return str + "rune of " + runeNames[name];
			else if(type == ARMOUR) return str + stats["armour names"][name];
			else if(type == WEAPON) return str + stats["weapon names"][name];
			else if(type == HEART) return Character.stats["names"][name] + " heart";
			else if(type == QUEST_GEM) return "quest gem";
			else if(type == KEY) return "key";
			//if(effect) str += effect.toString();
			return str
		}
		
		/* Create a description of the item for the epitaph file */
		public function getEpitaph():String{
			var str:String = nameToString();
			if(effects){
				str += "("
				var effect:Effect;
				for(var i:int = 0; i < effects.length; i++){
					effect = effects[i];
					str += effect.level + " " + effect.nameToString();
					if(i < effects.length - 1) str += ", ";
				}
				str += ")"
			}
			return str;
		}
		
		/* The player learns what rune n does. Renames the option for that rune in runesList. The chaos rune is
		 * never revealed */
		public static function revealName(n:int, runesList:MenuList):void{
			if(runeNames[n] != UNIDENTIFIED || n == CHAOS) return;
			runeNames[n] = stats["rune names"][n];
			var optionStack:MenuOptionStack;
			var item:Item;
			for(var i:int = 0; i < runesList.options.length; i++){
				optionStack = runesList.options[i] as MenuOptionStack;
				item = optionStack.userData as Item;
				if(item.name == n){
					optionStack.singleName = item.nameToString();
					optionStack.updateName();
					optionStack.help = item.getHelpText();
					break;
				}
			}
		}
		/* Off screen: store it on the map and stop updating it */
		override public function remove():void {
			super.remove();
			game.items.splice(game.items.indexOf(this), 1);
		}
		
		/* Is 'item' essentially identical to this Item, suggesting we can stack the two */
		public function stackable(item:Item):Boolean{
			return item != this && item.type == type && item.name == name && item.level == level && !(type == ARMOUR || type == WEAPON);
		}
		
		/* Makes a plain copy, without effects, curse or unique name. Used to split a stack of runes or hearts */
		public function copy():Item{
			return new Item(new (Object(gfx).constructor as Class), name, type, level);
		}
		
		/* The text for the help box of the menu */
		public function getHelpText():String{
			var str:String = "";
			if(type == RUNE){
				str += "this rune ";
				if(runeNames[name] == UNIDENTIFIED){
					str += "is unknown\nuse it to discover its power";
				} else {
					str += stats["rune descriptions"][name];
				}
				str += "\nrunes can be cast on items, monsters and yourself"
			} else if(type == WEAPON || type == ARMOUR){
				if(type == WEAPON){
					str += "this weapon is";
				} else if(type == ARMOUR){
					str += "this armour is";
				}
				str += (uniqueNameStr ? " " + uniqueNameStr : "") + " a \nlevel " + level + " ";
				if(holyState == CURSE_REVEALED) str += "cursed ";
				else if(holyState == BLESSED) str += "blessed ";
				else if(effects) str += "enchanted ";
				if(type == WEAPON){
					str += stats["weapon names"][name];
				} else if(type == ARMOUR){
					str += stats["armour names"][name];
				}
			} else if(type == HEART){
				str += "this " + Character.stats["names"][name] + " heart\nrestores some health when eaten";
			}
			return str;
		}
		
		/* The item as an <item> node with an <effect> child for each enchantment, read by Content.XMLToEntity().
		 * user (a name) and equippedToThrowable tell InventoryMenuList.loadFromObject() who to equip with it */
		override public function toXML():XML{
			var equippedToThrowable:Boolean = user && user.throwable && user.throwable == this;
			var xml:XML = <item name={name} type={type} level={level} location={location} holyState={holyState} user={user ? user.nameToString() : ""} uniqueNameStr={uniqueNameStr} mapX={mapX} mapY={mapY} equippedToThrowable={equippedToThrowable} />;
			if(effects && effects.length){
				for(var i:int = 0; i < effects.length; i++){
					xml.appendChild(effects[i].toXML());
				}
			}
			return xml;
		}
		
		/* Draws the item on the map. Equipped items are drawn as part of their Character */
		override public function render():void {
			gfx.x = collider.x - bounds.left;
			gfx.y = collider.y - bounds.top;
			
			// create a twinkle twinkle effect when the item is on the map to collect
			if(twinkleCount-- <= 0){
				renderer.addFX(collider.x + game.random.range(collider.width), collider.y + game.random.range(collider.height), renderer.twinkleBlit);
				twinkleCount = TWINKLE_DELAY + game.random.range(TWINKLE_DELAY);
			}
			super.render();
		}
	}
	
}