package com.robotacid.engine {
	import com.robotacid.ai.Brain;
	import com.robotacid.ai.PlayerBrain;
	import com.robotacid.level.Map;
	import com.robotacid.gfx.ItemMovieClip;
	import com.robotacid.gfx.Renderer;
	import com.robotacid.level.Surface;
	import com.robotacid.phys.Collider;
	import com.robotacid.phys.FilterCollider;
	import com.robotacid.phys.Force;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.menu.QuestMenuOption;
	import com.robotacid.util.clips.localToLocal;
	import com.robotacid.util.HiddenInt;
	import com.robotacid.util.HiddenNumber;
	import flash.display.DisplayObject;
	import flash.display.DisplayObjectContainer;
	import flash.display.MovieClip;
	import flash.display.Sprite;
	import flash.filters.GlowFilter;
	import flash.geom.ColorTransform;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	
	/**
	 * This is the base class for all creatures in the game - including the player.
	 *
	 * By levelling the playing field we get creatures that behave like the player -
	 * and as a bonus the player can transform into them with magic
	 *
	 * Subclasses: Player, Minion, MinionClone, Monster, Balrog, Horror, and also Stone and Gate, which are
	 * Characters so that they can be attacked.
	 *
	 * How a frame works: Game copies the tile position from the collider, then the subclass main() runs the
	 * Brain, which sets dir, looking and actions. Then main() below calls move(), the state machine, which
	 * turns dir into speed on the collider and into attacks. CollisionWorld moves the collider on the next
	 * frame and render() poses the graphic.
	 *
	 * What a creature can do depends on name (its race), rank (NORMAL, CHAMPION, ELITE) and level. Stats come
	 * from characterStats.json through setStats(). Races can change during play, see changeName().
	 *
	 * Combat: meleeAttack() here for contact fights, Missile.hitCharacter() for anything shot or thrown. Both
	 * use hit() for the dice roll.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Character extends ColliderEntity{
		
		// what this carries. The player and the minion keep their items in the inventory menu instead
		public var loot:Vector.<Item>;
		// active effects, null when there are none, and those put aside while off screen
		public var effects:Vector.<Effect>;
		public var effectsBuffer:Vector.<Effect>;
		public var portal:Portal; // set while walking through a portal or stairs, otherwise null
		// the two hands: weapon in the main hand, throwable in the other. Both can be the same type of item
		public var weapon:Item;
		public var throwable:Item;
		public var armour:Item;
		public var brain:Brain;
		public var racialEffect:Effect; // an effect the race has all the time, or null
		public var questVictim:Boolean; // a quest asks the player to kill this
		
		// states
		public var level:int;
		public var type:int // whose side this is on, see the type flags
		public var state:int; // WALKING, LUNGING, STUNNED, ...
		public var nameStr:String; // name of the race
		public var uniqueNameStr:String; // a name of its own that replaces nameStr, or null
		// All three hold UP, RIGHT, DOWN, LEFT flags and are set by the Brain.
		// dir: moving this way. looking: facing this way. actions: what the Brain or the keys are asking for
		public var dir:int;
		public var looking:int;
		public var actions:int;
		public var moving:Boolean;
		// Attack recharge from 0 to 1. A new attack needs 1, attackSpeed is added every frame
		public var attackCount:Number;
		// Stun left from 1 to 0, where 1 is 90 frames (see STUN_DECAY)
		public var stunCount:Number;
		public var mapProperties:int; // Collider flags of the map tile we are in, set by Game every frame
		// Walk cycle: moveFrame flips between 0 and 1 each time moveCount has counted MOVE_DELAY frames
		public var moveFrame:int;
		public var moveCount:int;
		public var quickeningCount:int; // frames of quickening left
		public var tileCenter:Number; // x of the centre of the current tile in pixels, for ladders
		public var victim:Character; // the last character attacked
		public var stepNoise:Boolean; // makes footstep sounds
		public var stepSound:int;
		public var inTheDark:Boolean; // no light on this, it is not drawn and is less alert
		public var debrisType:int; // what it bleeds: Renderer.BLOOD, BONE or STONE
		public var missileIgnore:int; // Collider flags that missiles from this character pass through
		public var infravisionRenderState:int; // the index in INFRAVISION_COLS in use
		// id for quests. -1 for monsters that are generated during play, these are not saved with the level
		public var characterNum:int;
		public var missileFilter:int; // not used
		public var quickenQueued:Boolean; // quicken as soon as the state allows it
		public var canJump:Boolean; // only true with the amulet of yendor on
		public var voice:Array; // names of the sounds it can make
		public var asleep:Boolean;
		public var resurrect:Boolean; // set by an UNDEAD effect during death(), see there
		public var lungeState:int; // which hand is attacking: LUNGE_FORWARD weapon, LUNGE_BACK throwable
		public var twinkleCount:int; // frames until the next sparkle (elite vampire)
		public var bannerGfx:MovieClip; // the banner carried by elites, or null
		public var stomping:Boolean; // jumped on someone, shows a shockwave on landing
		// Set this to game.frameCount to have render() sort the layers of the equipment this frame
		public var equipmentGfxLayerUpdateCount:int;
		
		// stats
		// (base values without equipment, the stats of an item are added at the moment they are used)
		// Pixels per frame added to the collider. The modifiers multiply their speed, 1 is normal, SLOW and
		// HASTE change them. They are clamped to MIN_SPEED_MODIFIER and MAX_SPEED_MODIFIER when used
		public var speed:Number;
		public var speedModifier:Number;
		public var attackSpeed:Number; // recharge of attackCount per frame
		public var attackSpeedModifier:Number;
		public var health:Number;
		public var totalHealth:Number;
		public var damage:Number;
		public var xpReward:Number; // xp the player gets for the kill
		// attack against defence decides if a hit lands, see hit()
		public var attack:Number;
		public var defence:Number;
		public var stun:Number; // chance to stun and the length of it, 0 to 1
		public var knockback:Number; // pixels
		public var endurance:Number; // resists stun and knockback, 1 is immune
		public var infravision:int; // 0 to 2, see setInfravision()
		public var leech:Number; // share of the damage dealt that is regained as health
		public var thorns:Number; // share of the damage taken that is returned to the attacker
		public var indifferent:Boolean; // wearing indifference: cannot fight and is ignored
		public var losBorder:Number; // how far away this notices enemies, in pixels
		public var specialAttack:Boolean; // racialAttack() applies
		public var undead:Boolean; // immune to bleeding and the drawbacks of curses, UNDEAD effects heal it
		public var protectionModifier:Number; // multiplies damage taken, below 1 when protected
		public var bravery:Number; // chance (0 to 1) to stay in a fight instead of backing off
		public var smiteDamage:Number; // dealt on hitting a wall while SMITED
		public var rank:int;
		public var sex:int;
		
		// result of the last melee roll, see the hit flags
		private var hitResult:int;
		
		// type flags - do not refactor from bitwise, the AI checks for (PLAYER | MINION)
		public static const PLAYER:int = 1;
		public static const MONSTER:int = 1 << 1;
		public static const MINION:int = 1 << 2;
		public static const STONE:int = 1 << 3;
		public static const HORROR:int = 1 << 4;
		public static const GATE:int = 1 << 5;
		
		// character names
		// (index into every list in characterStats.json, and what goes in save files: never renumber these)
		public static const ROGUE:int = 0;
		public static const KOBOLD:int = 1;
		public static const GOBLIN:int = 2;
		public static const ORC:int = 3;
		public static const TROLL:int = 4;
		public static const GNOLL:int = 5;
		public static const DROW:int = 6;
		public static const CACTUAR:int = 7;
		public static const NYMPH:int = 8;
		public static const VAMPIRE:int = 9;
		public static const WEREWOLF:int = 10;
		public static const MIMIC:int = 11;
		public static const NAGA:int = 12;
		public static const GORGON:int = 13;
		public static const UMBER_HULK:int = 14;
		public static const GOLEM:int = 15;
		public static const BANSHEE:int = 16;
		public static const WRAITH:int = 17;
		public static const MIND_FLAYER:int = 18;
		public static const RAKSHASA:int = 19;
		public static const BALROG:int = 20;
		public static const SKELETON:int = 21;
		public static const HUSBAND:int = 22;
		
		// sexes
		public static const ASEXUAL:int = 0;
		public static const MALE:int = 1;
		public static const FEMALE:int = 2;
		
		// states
		// the normal state: standing, walking, climbing and falling
		public static const WALKING:int = 1;
		// just attacked or shot, until the attack is half recharged
		public static const LUNGING:int = 2;
		// lightning show after gaining a level, cannot be hurt
		public static const QUICKENING:int = 3;
		// walking out of or in to the level through a portal. The collider is out of the world, only gfx moves
		public static const EXITING:int = 4;
		public static const ENTERING:int = 5;
		public static const STUNNED:int = 6;
		// flying backwards until something solid is hit. (8 is Horror.SPAWNING)
		public static const SMITED:int = 7;
		
		// ranks
		// (a champion has 2.5 times the health and a name, an elite 4 times and extra abilities)
		public static const NORMAL:int = 0;
		public static const CHAMPION:int = 1;
		public static const ELITE:int = 2;
		
		// directions - from com.robotacid.phys.Collider
		public static const UP:int = 1;
		public static const RIGHT:int = 2;
		public static const DOWN:int = 4;
		public static const LEFT:int = 8;
		
		// hit flags
		// (from hit(). A critical is CRITICAL | STUN without HIT, so test for a non zero value to see if it landed)
		public static const MISS:int = 0;
		public static const HIT:int = 1 << 0;
		public static const CRITICAL:int = 1 << 1;
		public static const STUN:int = 1 << 2;
		
		// lunge states
		public static const LUNGE_FORWARD:int = 0;
		public static const LUNGE_BACK:int = 1;
		
		// based on debris type order
		public static const HIT_SOUNDS:Array = [
			["bloodHit1", "bloodHit2", "bloodHit3", "bloodHit4"],
			["boneHit1", "boneHit2", "boneHit3", "boneHit4"],
			["stoneHit1", "stoneHit2", "stoneHit3", "stoneHit4"]
		];
		public static const QUICKENING_SOUNDS:Array = ["quickening1", "quickening2", "quickening3"];
		
		// indexed by FLOOR_STEP_SOUND and LADDER_STEP_SOUND
		public static const STEP_SOUNDS:Array = [
			["floorStep1", "floorStep2"],
			["ladderStep1", "ladderStep2"]
		];
		
		public static const SMITE_SOUNDS:Array = ["star1", "star2", "star3", "star4"];
		public static const STUN_SOUNDS:Array = ["stun1", "stun2", "stun3"];
		public static const SLASH_SOUNDS:Array = ["slash1", "slash2"];
		
		public static const FLOOR_STEP_SOUND:int = 0;
		public static const LADDER_STEP_SOUND:int = 1;
		
		// physics constants
		// (Collider has its own copies of the first three, and those are the ones used for Characters)
		public static const GRAVITY:Number = 0.8;
		public static const DAMPING_Y:Number = 0.99;
		public static const DAMPING_X:Number = 0.45;
		public static const THROW_SPEED:Number = 16;
		
		// pixels, the part of the tile that counts as ladder
		public static const LADDER_WIDTH:Number = 10;
		public static const LADDER_RIGHT:Number = 12;
		public static const LADDER_LEFT:Number = 3;
		
		// stairs are climbed in steps of STAIRS_SPEED pixels, PORTAL_DISTANCE is the pixels walked out of sight
		public static const PORTAL_STEPS:int = 8;
		public static const STAIRS_SPEED:Number = 2;
		public static const PORTAL_DISTANCE:Number = STAIRS_SPEED * PORTAL_STEPS;
		
		public static const MOVE_DELAY:int = 3; // frames per walk cycle pose
		// an attack roll (0 to 1) at or above this always hits, at or below CRITICAL_MISS always misses
		public static const CRITICAL_HIT:Number = 0.94;
		public static const CRITICAL_MISS:Number = 0.05;
		public static const QUICKENING_DELAY:int = 90; // frames
		public static const STUN_DECAY:Number = 1.0 / 90; // The denominator is maximum duration of stun in frames
		public static const SPECIAL_ATTACK_PER_LEVEL:Number = 1.0 / 40; // chance of a racial attack per hit
		public static const MAX_SPEED_MODIFIER:Number = 2;
		public static const MIN_SPEED_MODIFIER:Number = 0.5;
		public static const MIN_PROTECTION_MODIFIER:Number = 0.5; // protection never does better than halve damage
		public static const SMITED_SPEED:Number = 8; // pixels per frame, added every frame
		public static const SMITE_DAMAGE_RATIO:Number = 1.5; // the wall hit deals this times the damage held back
		public static const SMITE_PER_LEVEL:Number = 0.05; // chance to smite
		public static const QUICKENING_PER_LEVEL:Number = 0.5; // most damage of one lightning strike
		public static const JUMP_VELOCITY:Number = -7;
		public static const KNOCKBACK_DAMPING:Number = 0.6;
		public static const KNOCKBACK_DIST:Number = 16; // pixels for a knockback stat of 1
		
		public static const DEFAULT_COL:ColorTransform = new ColorTransform();
		// indexed by infravisionRenderState: normal, solid red, slightly red (stronger infravision)
		public static const INFRAVISION_COLS:Vector.<ColorTransform> = Vector.<ColorTransform>([DEFAULT_COL, new ColorTransform(1, 0, 0, 1, 255), new ColorTransform(1, 0.7, 0.7, 1, 50)]);
		public static const QUEST_VICTIM_FILTER:GlowFilter = new GlowFilter(0xAA0000, 0.5, 2, 2, 1000);
		
		// drawn in place of the sleeping player
		public static var tent:MovieClip = new TentMC;
		
		public static var p:Point = new Point(); // scratch, holds the position of a hand
		
		/* Characters require a unique id to identify them in circumstances such as quests */
		public static var characterNumCount:int = 0;
		
		// Balance data. Game decodes the JSON into stats at start up. Every key is a list with one entry per
		// name (race). "x levels" is what each character level adds to "x"
		[Embed(source = "characterStats.json", mimeType = "application/octet-stream")] public static var statsData:Class;
		public static var stats:Object;
		
		/* x and y are in pixels, the bottom centre of the character. name is a race, type one of the type flags.
		 *
		 * rank must be set by the subclass before it calls super(), because createCollider() and setStats() read
		 * it. Both are called from here, so overrides of them run before the subclass constructor body */
		public function Character(gfx:DisplayObject, x:Number, y:Number, name:int, type:int, level:int, addToEntities:Boolean = true) {
			super(gfx, addToEntities);
			
			this.name = name;
			this.level = level;
			this.type = type;
			
			createCollider(x, y, Collider.CHARACTER | Collider.SOLID, Collider.CORPSE | Collider.ITEM);
			
			state = WALKING;
			stepNoise = false;
			attackCount = 1;
			moving = false;
			moveCount = 0;
			moveFrame = 0;
			mapProperties = 0;
			stunCount = 0;
			callMain = true;
			inTheDark = false;
			quickenQueued = false;
			missileIgnore = Collider.LADDER | Collider.LEDGE | Collider.CORPSE | Collider.ITEM | Collider.HEAD | Collider.HORROR;
			uniqueNameStr = null;
			canJump = false;
			asleep = false;
			resurrect = false;
			
			setStats();
			
			loot = new Vector.<Item>();
		}
		
		/* Initialise a character's abilities and statistics */
		public function setStats():void{
			// Also called whenever the level or race changes. It works everything out again from the base values, so
			// anything that changes a stat for longer than one call must be added back in here.
			//
			// Side effects: health is filled up to the new total, xpReward goes to 0, equipment is taken off and put
			// back on. Callers that want to keep the health have to restore it, as changeName() does
			var i:int, effect:Effect;
			// the character's equipment needs to be removed whilst stats are applied
			// (unequip() takes off the bonuses and effects of the item, equip() at the end adds them again)
			var weaponTemp:Item, armourTemp:Item, throwableTemp:Item;
			if(weapon) weaponTemp = unequip(weapon);
			if(armour) armourTemp = unequip(armour);
			if(throwable) throwableTemp = unequip(throwable);
			
			nameStr = stats["names"][name];
			// every stat that grows: base for the race + growth for the race * level
			health = stats["healths"][name] + stats["health levels"][name] * level;
			if(rank != NORMAL){
				if(rank == CHAMPION){
					health *= 2.5;
					createUniqueNameStr();
				} else if(rank == ELITE){
					health *= 4;
					uniqueNameStr = stats["elite names"][name];
				}
			}
			totalHealth = health;
			attack = stats["attacks"][name] + stats["attack levels"][name] * level;
			defence = stats["defences"][name] + stats["defence levels"][name] * level;
			attackSpeed = stats["attack speeds"][name] + stats["attack speed levels"][name] * level;
			damage = stats["damages"][name] + stats["damage levels"][name] * level;
			speed = stats["speeds"][name] + stats["speed levels"][name] * level;
			stun = stats["stuns"][name];
			knockback = stats["knockbacks"][name] * KNOCKBACK_DIST;
			endurance = stats["endurances"][name];
			// (JSON holds 0 or 1)
			undead = stats["undeads"][name] == 1;
			if(rank == ELITE && name == GNOLL) undead = true;
			bravery = stats["braveries"][name];
			voice = stats["voices"][name];
			debrisType = Renderer.BLOOD;
			losBorder = Brain.DEFAULT_LOS_BORDER;
			speedModifier = 1;
			attackSpeedModifier = 1;
			protectionModifier = 1;
			sex = stats["sex"][name];
			
			
			// this is calculated by the Content class or the object generating the monster
			xpReward = 0;
			
			// racial modifications
			if(name == SKELETON){
				debrisType = Renderer.BONE;
			} else if(name == GOLEM && rank != ELITE){
				debrisType = Renderer.STONE;
			}
			if(name == DROW){
				setInfravision(1);
			} else {
				setInfravision(0);
			}
			if(name == VAMPIRE){
				leech = Effect.LEECH_PER_LEVEL * level;
			} else {
				leech = 0;
			}
			if(name == CACTUAR){
				thorns = Effect.THORNS_PER_LEVEL * level;
			} else {
				thorns = 0;
			}
			if(name == KOBOLD && level){
				// kobolds have chaotic stat bonuses
				if(rank != ELITE){
					health += stats["health levels"][name] * level * game.random.value();
					totalHealth = health;
					attack += stats["attack levels"][name] * level * game.random.value();
					defence += stats["defence levels"][name] * level * game.random.value();
					attackSpeed += stats["attack speed levels"][name] * level * game.random.value();
					damage += stats["damage levels"][name] * level * game.random.value();
					speed += stats["speed levels"][name] * level * game.random.value();
				// the elite character pun pun has max stats
				} else {
					health += stats["health levels"][name] * level;
					totalHealth = health;
					attack += stats["attack levels"][name] * level;
					defence += stats["defence levels"][name] * level;
					attackSpeed += stats["attack speed levels"][name] * level;
					damage += stats["damage levels"][name] * level;
					speed += stats["speed levels"][name] * level;
				}
			}
			
			// reapply effects
			// The armour is off, so these are only the effects that were eaten, thrown or caused by a weapon.
			// The sums are the same as those in Effect.apply()
			if(effects){
				for(i = 0; i < effects.length; i++){
					effect = effects[i];
					if(effect.name == Effect.THORNS){
						thorns += Effect.THORNS_PER_LEVEL * effect.level;
						
					} else if(effect.name == Effect.SLOW){
						speedModifier -= Effect.SLOW_PER_LEVEL * effect.level;
						attackSpeedModifier -= Effect.SLOW_PER_LEVEL * effect.level;
						
					} else if(effect.name == Effect.HASTE){
						speedModifier += Effect.HASTE_PER_LEVEL * effect.level;
						attackSpeedModifier += Effect.HASTE_PER_LEVEL * effect.level;
						
					} else if(effect.name == Effect.PROTECTION){
						endurance += Effect.PROTECTION_PER_LEVEL * effect.level;
						protectionModifier -= Effect.PROTECTION_PER_LEVEL * effect.level;
						
					// UNDEAD runs as an active effect only when undead
					} else if(effect.name == Effect.UNDEAD){
						if(undead){
							// note: this looks for the Character in a list of Effects, so it is never found: the effect is always
							// added here and never removed below
							if(game.effects.indexOf(this) == -1) game.effects.push(effect);
						} else {
							var effectIndex:int = game.effects.indexOf(this);
							if(effectIndex > -1) game.effects.splice(effectIndex, 1);
						}
					}
				}
			}
			
			// Racial effects have source ARMOUR so that they never wear off, and are run by main(), not by game.effects
			if(name == TROLL){
				racialEffect = new Effect(Effect.HEAL, rank == ELITE ? Game.MAX_LEVEL : level, Effect.ARMOUR, this, 0, true, false);
			} else if(name == WEREWOLF){
				racialEffect = new Effect(Effect.STUN, level, Effect.ARMOUR, this, 0, true, false);
			} else if(rank == ELITE){
				if(name == DROW || name == GOLEM){
					racialEffect = new Effect(Effect.HEAL, level, Effect.ARMOUR, this, 0, true, false);
				} else if(name == MIMIC){
					racialEffect = new Effect(Effect.TELEPORT, level, Effect.ARMOUR, this, 0, true, false);
				} else if(name == BALROG){
					racialEffect = new Effect(Effect.HEAL, UserData.settings.ascended ? 2 : 1, Effect.ARMOUR, this, 0, true, false);
				}
			} else {
				racialEffect = null;
			}
			
			specialAttack =
				name == NYMPH ||
				name == WEREWOLF ||
				name == MIMIC ||
				name == NAGA ||
				name == GORGON ||
				name == UMBER_HULK ||
				name == BANSHEE ||
				name == MIND_FLAYER ||
				name == RAKSHASA ||
				(rank == ELITE && (
					name == CACTUAR ||
					name == WRAITH
				));
			
			indifferent = false;
			
			// re-equip
			if(weaponTemp) equip(weaponTemp);
			if(armourTemp) equip(armourTemp);
			if(throwableTemp) equip(throwableTemp, true);
		}
		
		/* x and y are in pixels, the bottom centre of the character. positionByBase is ignored */
		override public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void {
			// characters are thinner than their graphics, so we have to read their widths from the stats
			var bounds:Rectangle = gfx.getBounds(gfx);
			var w:Number = stats["widths"][name];
			// wraiths can wall walk
			if(name == WRAITH || (rank == ELITE && name == Character.BANSHEE)){
				collider = new FilterCollider(x - w * 0.5, y - bounds.height, w, bounds.height, Game.SCALE, properties, ignoreProperties, state);
				// treat walls as platforms: solid from above and below only, except for the edge of the map
				(collider as FilterCollider).setFilter(Collider.WALL, Collider.WALL | Collider.UP | Collider.DOWN, Collider.MAP_EDGE);
			} else {
				collider = new Collider(x - w * 0.5, y - bounds.height, w, bounds.height, Game.SCALE, properties, ignoreProperties, state);
			}
			collider.userData = this;
			mapX = (collider.x + collider.width * 0.5) * Game.INV_SCALE;
			mapY = (collider.y + collider.height * 0.5) * Game.INV_SCALE;
			
			// being jumped on, and landing on something
			if(!(type & STONE)){
				collider.stompCallback = stompCallback;
				collider.stackCallback = hitFloor;
			}
		}
		
		/* Called by the collider when it lands. Shows a shockwave when it was a stomp */
		protected function hitFloor():void{
			if(stomping){
				renderer.addFX(collider.x + collider.width * 0.5, 1 + (collider.y + collider.height + 0.5) >> 0, renderer.stunShockBlit);
				stomping = false;
				game.createDistSound(mapX, mapY, "stunHit", SMITE_SOUNDS, 10);
			}
		}
		
		/* One frame: move and act, run the racial effect, then work out if we can be seen in the dark */
		override public function main():void{
			
			move();
			// move() can end in our own death (thorns, being smitten)
			if(!active) return;
			
			// any passive effects a race enjoys are updated with the racialEffect object
			if(racialEffect){
				racialEffect.main();
			}
			
			// lighting check - if the monster is in total darkness, we need not tend to their animation
			// and making them invisible will help the lighting engine conceal their presence.
			// however - if they are moving, they may "pop" in and out of darkness, so we check around them
			// for light
			if(light || game.map.type == Map.AREA) inTheDark = false;
			else{
				if(dir == 0){
					// darkImage has one pixel for each tile, solid black means no light at all
					if(game.lightMap.darkImage.getPixel32(mapX, mapY) != 0xFF000000) inTheDark = false;
					else inTheDark = true;
				} else if(dir & (RIGHT | LEFT)){
					if(game.lightMap.darkImage.getPixel32(mapX, mapY) != 0xFF000000 || game.lightMap.darkImage.getPixel32(mapX + 1, mapY) != 0xFF000000 || game.lightMap.darkImage.getPixel32(mapX - 1, mapY) != 0xFF000000) inTheDark = false;
					else inTheDark = true;
				} else if(dir & (UP | DOWN)){
					if(game.lightMap.darkImage.getPixel32(mapX, mapY) != 0xFF000000 || game.lightMap.darkImage.getPixel32(mapX, mapY + 1) != 0xFF000000 || game.lightMap.darkImage.getPixel32(mapX, mapY - 1) != 0xFF000000) inTheDark = false;
					else inTheDark = true;
				}
			}
			
			// set visibility - account for player infravision and changes to their infravision
			// this is handled here instead of at the rendering stage to save us the cost of the method call
			// to get into the rendering method
			gfx.visible = !inTheDark || (game.player.infravision);
			var targetInfravisionRenderState:int = !inTheDark ? 0 : game.player.infravision;
			if(infravisionRenderState != targetInfravisionRenderState){
				gfx.transform.colorTransform = INFRAVISION_COLS[targetInfravisionRenderState];
				infravisionRenderState = targetInfravisionRenderState;
			}
		}
		
		// This chunk is the core state machine for all Characters
		// Handles the current state, one branch for each. EXITING is handled by Player and Balrog. The speed that is
		// set here on the collider is used in the next world update
		protected function move():void{
			
			var mc:MovieClip = gfx as MovieClip;
			var target:Character = null;
			
			var moveSpeedTemp:Number = speedModifier;
			if(moveSpeedTemp < MIN_SPEED_MODIFIER) moveSpeedTemp = MIN_SPEED_MODIFIER;
			if(moveSpeedTemp > MAX_SPEED_MODIFIER) moveSpeedTemp = MAX_SPEED_MODIFIER;
			
			// is the character queued to quicken?
			// (the queue is there because quickening on the stairs would break the state machine)
			if(quickenQueued && !asleep && (state == WALKING || state == LUNGING || state == STUNNED)){
				quicken();
			}
			
			// react to direction state
			// STACK: standing on something, FALL: in the air, HOVER: on a ladder
			if(state == WALKING){
				if(collider.state == Collider.STACK || collider.state == Collider.FALL) moving = Boolean(dir & (LEFT | RIGHT));
				else if(collider.state == Collider.HOVER) moving = Boolean(dir & (UP | DOWN));
				
				// moving left or right
				if(dir & RIGHT) collider.vx += speed * moveSpeedTemp;
				else if(dir & LEFT) collider.vx -= speed * moveSpeedTemp;
				// climbing
				if(dir & UP){
					// up on a ledge does not grab the ladder below it, only a ladder in our own tile does
					if(canClimb() && !(collider.parent && (collider.parent.properties & Collider.LEDGE) && !(mapProperties & Collider.LADDER))){
						collider.divorce();
						collider.state = Collider.HOVER;
					}
				}
				// dropping through ledges and climbing down
				if(dir & DOWN){
					if(collider.parent && (collider.parent.properties & Collider.LEDGE)){
						collider.ignoreProperties |= Collider.LEDGE;
						collider.divorce();
						if(canClimb()){
							collider.state = Collider.HOVER;
						}
					}
				} else if(collider.ignoreProperties & Collider.LEDGE){
					// let go of down: ledges are solid again
					collider.ignoreProperties &= ~Collider.LEDGE;
				}
				
				// COMBAT =====================================================================================
				
				// Walking into an enemy is an attack: whoever we touch on the side we are moving to
				if(collider.state == Collider.STACK || collider.state == Collider.FALL && !indifferent){
					if(collider.leftContact || collider.rightContact){
						if((dir & LEFT) && collider.leftContact && (collider.leftContact.properties & Collider.CHARACTER) && enemy(collider.leftContact.userData)){
							target = collider.leftContact.userData as Character;
						} else if((dir & RIGHT) && collider.rightContact && (collider.rightContact.properties & Collider.CHARACTER) && enemy(collider.rightContact.userData)){
							target = collider.rightContact.userData as Character;
						}
						if(target){
							moving = false;
							if(attackCount >= 1){
								meleeAttack(target);
							}
						}
					}
					
				// character is using a ladder
				} else if(collider.state == Collider.HOVER){
					if(canClimb()){
						// a character always tries to center itself on a ladder
						if((dir & UP)){
							collider.vy = -speed * moveSpeedTemp;
							centerOnTile();
						} else if(dir & DOWN){
							collider.vy = speed * moveSpeedTemp;
							centerOnTile();
						} else if(dir & (RIGHT | LEFT)){
							collider.state = Collider.FALL;
						} else {
							collider.vy = 0;
						}
						if(collider.parent){
							// standing on something: stop climbing
							dir &= ~(UP | DOWN);
						}
					} else {
						collider.state = Collider.FALL;
						dir &= ~(UP | DOWN);
						collider.vy = 0;
					}
				}
			} else if(state == STUNNED){
				stunCount -= STUN_DECAY;
				if(stunCount <= 0){
					state = WALKING;
				}
			} else if(state == SMITED){
				// smite() makes the victim face the attacker, so it flies backwards
				if(looking & RIGHT) collider.vx -= SMITED_SPEED;
				else if(looking & LEFT) collider.vx += SMITED_SPEED;
				
				// hitting a surface deals damage to the smitee and knocks them out of the SMITED state
				if(
					(collider.pressure & (UP | DOWN)) ||
					((looking & RIGHT) && (collider.pressure & LEFT)) ||
					((looking & LEFT) && (collider.pressure & RIGHT))
				){
					// smiteDamage is what smite() held back
					applyDamage(smiteDamage, "smite", 0, true);
					state = WALKING;
					collider.state = Collider.FALL;
					collider.divorce();
					renderer.createDebrisSpurt(collider.x + collider.width * 0.5, collider.y + collider.height * 0.5, (looking & RIGHT) ? 2 : -2, 8, debrisType);
				}
				
			} else if(state == LUNGING){
				if(attackCount > 0.5){
					// check for whirlwind attack
					// With a weapon in each hand, holding a direction carries on attacking with alternate hands,
					// for as long as there is an enemy against the side that the next hand faces
					if(throwable && (dir & (LEFT | RIGHT))){
						var enemiesBehind:Vector.<Collider>;
						if(
							(lungeState == LUNGE_FORWARD && (dir & RIGHT)) ||
							(lungeState == LUNGE_BACK && (dir & LEFT))
						){
							enemiesBehind = game.world.getCollidersIn(new Rectangle(collider.x - moveSpeedTemp, collider.y, moveSpeedTemp, collider.height), collider, Collider.CHARACTER, missileIgnore | Collider.GATE | Collider.STONE);
						} else if(
							(lungeState == LUNGE_FORWARD && (dir & LEFT)) ||
							(lungeState == LUNGE_BACK && (dir & RIGHT))
						){
							enemiesBehind = game.world.getCollidersIn(new Rectangle(collider.x + collider.width, collider.y, moveSpeedTemp, collider.height), collider, Collider.CHARACTER, missileIgnore | Collider.GATE | Collider.STONE);
						}
						// (one of the two conditions above is always true here)
						if(enemiesBehind.length){
							target = enemiesBehind[0].userData as Character;
							if(!enemy(target)) target = null;
						}
					}
					if(target){
						lungeState = lungeState == LUNGE_FORWARD ? LUNGE_BACK : LUNGE_FORWARD;
						equipmentGfxLayerUpdateCount = game.frameCount;
						meleeAttack(target);
					} else {
						state = WALKING;
						if(lungeState != LUNGE_FORWARD){
							lungeState = LUNGE_FORWARD;
							equipmentGfxLayerUpdateCount = game.frameCount;
						}
					}
				}
			} else if(state == QUICKENING){
				// float up while the graphic turns white, and throw a bolt from each hand every frame
				collider.vy = -1.5;
				var colTrans:ColorTransform = gfx.transform.colorTransform;
				colTrans.redOffset += 4;
				colTrans.greenOffset += 4;
				colTrans.blueOffset += 4;
				gfx.transform.colorTransform = colTrans;
				var node:Character;
				var tx:Number, ty:Number;
				// lightning from the right hand
				if(mc.weapon && mc.throwable) {
					// position of the hand that is on the right, the graphic may be mirrored
					p.x = mc.x + (mc.scaleX == 1 ? mc.weapon.x : -mc.throwable.x);
					p.y = mc.y + mc.weapon.y;
					node = null;
					if(type == MINION || type == PLAYER){
						if(Brain.monsterCharacters.length){
							node = Brain.monsterCharacters[game.random.rangeInt(Brain.monsterCharacters.length)];
						}
					} else if(type == MONSTER){
						if(Brain.playerCharacters.length){
							node = Brain.playerCharacters[game.random.rangeInt(Brain.playerCharacters.length)];
						}
					}
					// No valid enemy on this side: send the bolt to a random height at the edge of the map
					if(!node || !node.active || node.state == QUICKENING || node.state == ENTERING || node.state == EXITING || node.indifferent || node.collider.x + node.collider.width * 0.5 < collider.x + collider.width * 0.5){
						node = null;
						tx = game.mapTileManager.width * SCALE;
						ty = game.random.range(game.mapTileManager.height) * SCALE;
					} else {
						tx = node.collider.x + node.collider.width * 0.5;
						ty = node.collider.y + node.collider.height * 0.5;
					}
					// strike() returns true when the bolt was not stopped by a wall on the way
					if(game.lightning.strike(renderer.lightningShape.graphics, game.world.map, p.x, p.y, tx, ty) && node && enemy(node.collider.userData)){
						node.applyDamage(
							game.random.value() * QUICKENING_PER_LEVEL * level * (node.name == BALROG ? 0.5 : 1),
							"quickening"
						);
						if(node.brain) node.brain.flee(this);
						renderer.createDebrisSpurt(tx, ty, 5, 5, node.debrisType);
					}
					// lightning from the left hand
					p.x = mc.x + (mc.scaleX == 1 ? mc.throwable.x : -mc.weapon.x);
					p.y = mc.y + mc.throwable.y;
					node = null;
					if(type == MINION || type == PLAYER){
						if(Brain.monsterCharacters.length){
							node = Brain.monsterCharacters[game.random.rangeInt(Brain.monsterCharacters.length)];
						}
					} else if(type == MONSTER){
						if(Brain.playerCharacters.length){
							node = Brain.playerCharacters[game.random.rangeInt(Brain.playerCharacters.length)];
						}
					}
					if(!node || !node.active || node.state == QUICKENING || node.state == ENTERING || node.state == EXITING || node.indifferent || node.collider.x + node.collider.width * 0.5 > collider.x + collider.width * 0.5){
						node = null;
						tx = 0;
						ty = game.random.range(game.mapTileManager.height) * SCALE;
					} else {
						tx = node.collider.x + node.collider.width * 0.5;
						ty = node.collider.y + node.collider.height * 0.5;
					}
					if(game.lightning.strike(renderer.lightningShape.graphics, game.world.map, p.x, p.y, tx, ty) && node && enemy(node.collider.userData)){
						node.applyDamage(
							game.random.value() * QUICKENING_PER_LEVEL * level * (node.name == BALROG ? 0.5 : 1),
							"quickening"
						);
						if(node.brain) node.brain.flee(this);
						renderer.createDebrisSpurt(tx, ty, -5, 5, node.debrisType);
					}
				}
				if(quickeningCount-- <= 0){
					finishQuicken();
				}
			} else if(state == ENTERING){
				// walk in from the portal. The collider joins the world when we get to the middle of the tile
				moving = true;
				if(portal.type == Portal.STAIRS){
					// these are stairs up, so we came from above and walk down in to view
					if(portal.targetLevel < game.map.level){
						// (skip one frame in MOVE_DELAY so that the movement looks like steps)
						if(moveCount){
							if(dir == RIGHT) gfx.x += STAIRS_SPEED;
							else if(dir == LEFT) gfx.x -= STAIRS_SPEED;
							gfx.y += STAIRS_SPEED;
						}
						if(gfx.y >= (portal.mapY + 1) * Game.SCALE) portal = null;
					} else if(portal.targetLevel > game.map.level){
						if(moveCount){
							if(dir == RIGHT) gfx.x += STAIRS_SPEED;
							else if(dir == LEFT) gfx.x -= STAIRS_SPEED;
							gfx.y -= STAIRS_SPEED;
						}
						if(gfx.y <= (portal.mapY + 1) * Game.SCALE) portal = null;
					}
				} else {
					// movement through a portal
					if(dir == RIGHT){
						gfx.x += speed * collider.dampingX;
						if(gfx.x > (portal.mapX + 0.5) * Game.SCALE) portal = null;
					} else if(dir == LEFT){
						gfx.x -= speed * collider.dampingX;
						if(gfx.x < (portal.mapX + 0.5) * Game.SCALE) portal = null;
					}
				}
				if(!portal){
					game.world.restoreCollider(collider);
					collider.state = Collider.FALL;
					state = WALKING;
				}
			}
			//trace(game.blockMap[((rect.y + rect.height - 1) * INV_SCALE) >> 0][mapX] & Block.LADDER);
			//trace(mapX);
			
			// recharge the attack
			if(attackCount < 1){
				var attackSpeedTemp:Number = attackSpeedModifier;
				if(attackSpeedTemp < MIN_SPEED_MODIFIER) attackSpeedTemp = MIN_SPEED_MODIFIER;
				if(attackSpeedTemp > MAX_SPEED_MODIFIER) attackSpeedTemp = MAX_SPEED_MODIFIER;
				attackCount += attackSpeed * attackSpeedTemp;
			}
			// a collider at rest is put to sleep by the engine, keep it awake while we want to move
			if(dir) collider.awake = Collider.AWAKE_DELAY;
		}
		
		/* Handles all the logic for a single melee attack
		 *
		 * Order: roll to hit, enchantments and racial attack, stun, damage (protection, backstab, critical, smite),
		 * leech, apply the damage, thorns. The caller makes sure that target is an enemy and attackCount is 1 */
		protected function meleeAttack(target:Character):void{
			attackCount = 0;
			hitResult = hit(target, Item.MELEE);
			var dir:int = this.looking;
			if(hitResult){
				var mc:MovieClip = gfx as MovieClip;
				// the hand in use, null when it is empty
				var item:Item = lungeState == LUNGE_FORWARD ? weapon : throwable;
				// weapon position
				p.x = gfx.x + (mc.weapon ? mc.weapon.x : 0);
				p.y = gfx.y + (mc.weapon ? mc.weapon.y : 0);
				// nudge
				// (Game sets pushDamping to 0 every frame so that characters cannot push each other)
				if(!(target.type & (STONE | GATE))) target.collider.pushDamping = 1;
				// effects
				if(item && item.effects && target.active && !(target.type & (STONE | GATE))){
					target.applyWeaponEffects(item);
				}
				if(specialAttack && target.active && (!(target.type & STONE) || name == NYMPH) && !(target.type & GATE)) racialAttack(target, hitResult);
				// a bow in hand is of no use here, only MELEE items add to the attack
				var meleeWeapon:Boolean = Boolean(item && (item.range & Item.MELEE));
				// knockback
				var enduranceDamping:Number = 1.0 - (target.endurance + (target.armour ? target.armour.endurance : 0));
				if(enduranceDamping < 0) enduranceDamping = 0;
				var hitKnockback:Number = (knockback + (meleeWeapon ? item.knockback : 0)) * enduranceDamping;
				if(dir & LEFT) hitKnockback = -hitKnockback;
				// stun
				if(hitResult & STUN){
					var hitStun:Number = (stun + (meleeWeapon ? item.stun : 0)) * enduranceDamping;
					if(hitStun) target.applyStun(hitStun);
				}
				// damage
				var hitDamage:Number = damage + (meleeWeapon ? item.damage : 0);
				if(target.protectionModifier < 1){
					hitDamage *= target.protectionModifier < MIN_PROTECTION_MODIFIER ? MIN_PROTECTION_MODIFIER : target.protectionModifier;
				}
				// rogue's backstab multiplier
				// (facing the same way as the target means we are behind it)
				if((name == ROGUE || name == HUSBAND) && (looking & (LEFT | RIGHT)) == (target.looking & (LEFT | RIGHT))){
					hitDamage *= 2;
					renderer.createDebrisRect(target.collider, (looking & (LEFT | RIGHT)) == RIGHT ? 8 : -8, 30, target.debrisType);
				}
				// crit multiplier
				if(hitResult & CRITICAL){
					hitDamage *= 2;
				}
				// falling attack or blessed weapon? roll for smite
				// chance: 5% per level of the blessed weapon, 5% per character level when falling, both add up.
				// A critical always smites
				if(
					(
						(item && item.holyState == Item.BLESSED) && (
							(hitResult & CRITICAL) ||
							game.random.value() < SMITE_PER_LEVEL * (
								item.level + (collider.state == Collider.FALL ? level : 0)
							)
						)
					) || (
						collider.state == Collider.FALL && (
							(hitResult & CRITICAL) ||
							game.random.value() < SMITE_PER_LEVEL * level
						)
					)
				){
					target.smite(dir, hitDamage * 0.5);
					// half of hitDamage is transferred to the smite state
					// (smite() deals that half times SMITE_DAMAGE_RATIO later, when the victim hits a wall)
					hitDamage *= 0.5;
				}
				// leech
				// blood armour and lifeless things have nothing to drain
				if((leech || (item && item.leech)) && !(target.armour && target.armour.name == Item.BLOOD) && !(target.type & (STONE | GATE))){
					var leechValue:Number = leech + (item ? item.leech : 0);
					if(leechValue > 1) leechValue = 1;
					leechValue *= hitDamage;
					if(leechValue > target.health) leechValue = target.health;
					applyHealth(leechValue);
				}
				// damage applied
				target.applyDamage(hitDamage, nameToString(), hitKnockback, Boolean(hitResult & CRITICAL), this);
				// thorns
				if(target.thorns){
					renderer.createDebrisRect(collider, 0, 10, debrisType);
					// this can kill us
					applyDamage(hitDamage * (target.thorns <= 1 ? target.thorns : 1), target.nameToString(), 0, false);
				}
				// blood
				// spray away from the weapon, it starts at the weapon or at the near edge of the target
				if((dir & RIGHT) || ((dir & LEFT) && lungeState == LUNGE_BACK)){
					renderer.createDebrisSpurt(p.x < target.collider.x ? p.x : target.collider.x - 1, p.y, -2, 8, target.debrisType);
				} else if((dir & LEFT) || ((dir & RIGHT) && lungeState == LUNGE_BACK)){
					renderer.createDebrisSpurt(p.x >= target.collider.x + target.collider.width ? p.x : target.collider.x + target.collider.width, p.y, 2, 8, target.debrisType);
				}
				
			} else {
				game.soundQueue.add("miss");
			}
			// the attack becomes a lunge, unless a quickening has taken over
			if(state != QUICKENING){
				state = LUNGING;
				
				// bravery check - quick monsters may favour running away
				// only those that are at least as fast as the target try to run
				if(brain && !(brain is PlayerBrain)){
					if(
						target.brain &&
						bravery < 1 &&
						speed * speedModifier >= target.speed * target.speedModifier &&
						game.random.value() >= bravery
					){
						brain.flee(target);
					}
				}
			} else {
				if(lungeState != LUNGE_FORWARD){
					lungeState = LUNGE_FORWARD;
					equipmentGfxLayerUpdateCount = game.frameCount;
				}
			}
			victim = target;
		}
		
		/* Swaps places with a character next to us, with a slash effect. Not called anywhere */
		public function slashSwap(target:Collider):void{
			var min:Number = Math.min(collider.x, target.x);
			var max:Number = Math.max(collider.x + collider.width, target.x + target.width);
			collider.divorce();
			target.divorce();
			if(collider.x < target.x) {
				target.x = min;
				collider.x = max - collider.width;
			} else {
				collider.x = min;
				target.x = max - target.width;
			}
			game.createDistSound(mapX, mapY, "slash", SLASH_SOUNDS);
			renderer.addFX((max - min) * 0.5 + min, collider.y + collider.height * 0.5, renderer.slashBlit);
		}
		
		/* Called by the collision engine on the character that has been jumped on: stuns it for 45 frames and
		 * pushes it out to the side */
		protected function stompCallback(stomper:Collider):void{
			if(state == QUICKENING || state == SMITED || !active) return;
			applyStun(0.5);
			var center:Number = collider.x + collider.width * 0.5;
			var stomperCenter:Number = stomper.x + stomper.width * 0.5;
			if(center < stomperCenter){
				collider.vx -= stomper.width + stomper.userData.knockback;
			} else {
				collider.vx += stomper.width + stomper.userData.knockback;
			}
			if(stomper.state == Collider.FALL){
				var char:Character = stomper.userData as Character;
				// (shows the shockwave in hitFloor())
				if(char) char.stomping = true;
			}
		}
		
		/* Kill the Character, printing a cause to the console and generating a Head object on decapitation */
		public function death(cause:String = "crushing", decapitation:Boolean = false, aggressor:Character = null):void{
			// aggressor is not used here, Monster.death() uses it. An UNDEAD effect can undo the death: it sets active
			// back to true during removeEffects(). Overrides must check active after calling this
			active = false;
			renderer.createDebrisExplosion(collider, 3, 20, debrisType);
			renderer.createDebrisRect(collider, 0, 20, debrisType);
			
			// the goblin elite is always decapitated
			if(rank == ELITE && name == GOBLIN) decapitation = true;
			
			var method:String = decapitation ? "decapitated" : stats["death strings"][name];
			//decapitation = true;
			if(decapitation){
				// a head and a headless corpse. They add themselves to the game
				var head:Head = new Head(this, totalHealth * 0.5);
				var corpse:Corpse = new Corpse(this);
			}
			game.console.print(nameToString() + " " + method + " by " + cause);
			if(questVictim) game.gameMenu.loreList.questsList.questCheck(QuestMenuOption.KILL, this);
			renderer.shake(0, 3);
			game.createDistSound(mapX, mapY, "kill");
			if(type == MONSTER){
				var xp:Number = xpReward;
				// the player gets the xp whoever made the kill
				if(rank == CHAMPION) xp *= 2;
				else if(rank == ELITE) xp *= 3;
				game.player.addXP(xp);
			}
			if(effects) removeEffects();
			// character may have been resurrected -
			// skin change must occur here outside of changes to effects list
			if(resurrect){
				changeName(SKELETON);
				resurrect = false;
			}
			if(!active && collider.world) collider.world.removeCollider(collider);
		}
		
		/* Drop down through a ledge - typically called by com.robotacid.ai.Brain */
		public function ledgeDrop():void{
			collider.ignoreProperties |= Collider.LEDGE;
			collider.divorce();
			collider.state = Collider.FALL;
			dir &= ~(UP | DOWN);
		}
		
		/* Enter the level via a portal */
		public function enterLevel(portal:Portal, dir:int = RIGHT):void{
			// Only positions the graphic, out of sight on the far side of the portal. move() walks it in from there.
			// dir is the direction to walk in. The collider must already be at the portal and out of the world
			this.portal = portal;
			if(dir == RIGHT){
				gfx.x = (portal.mapX + 0.5) * Game.SCALE - PORTAL_DISTANCE;
			} else if(dir == LEFT){
				gfx.x = (portal.mapX + 0.5) * Game.SCALE + PORTAL_DISTANCE;
			}
			if(portal.type == Portal.STAIRS){
				if(portal.targetLevel > game.map.level){
					gfx.y = (portal.mapY + 1) * Game.SCALE + PORTAL_DISTANCE;
				} else if(portal.targetLevel < game.map.level){
					gfx.y = (portal.mapY + 1) * Game.SCALE - PORTAL_DISTANCE;
				}
			} else {
				gfx.y = (portal.mapY + 1) * Game.SCALE;
			}
			this.dir = looking = dir;
			state = ENTERING;
			
			// reinitialise equipment animations
			if(armour && armour.gfx is ItemMovieClip) (armour.gfx as ItemMovieClip).setEquipRender();
			if(weapon && weapon.gfx is ItemMovieClip) (weapon.gfx as ItemMovieClip).setEquipRender();
		}
		
		/* Advances the character to the next level */
		public function levelUp():void{
			// (setStats() fills the health, the applyHealth() call is there for the health bars)
			if(level >= Game.MAX_LEVEL) return;
			level++;
			setStats();
			applyHealth(totalHealth);
			// quickening whilst using a portal crashes the character, it must be queued till the character is free
			quickenQueued = true;
		}
		
		/* This method kicks off a character's quickening state. Whilst a character quickens, they
		 * send out lightning bolts from their hands and float up to the ceiling */
		public function quicken():void{
			quickenQueued = false;
			state = QUICKENING;
			// one fixed direction for the pose
			dir = RIGHT;
			collider.divorce();
			quickeningCount = QUICKENING_DELAY;
			stunCount = 0;
			attackCount = 1;
			if(lungeState != LUNGE_FORWARD) lungeState = LUNGE_FORWARD;
			equipmentGfxLayerUpdateCount = game.frameCount;
			// since the minion and player quicken together, we try to avoid phased sound effects
			if(!(this == game.minion && game.player.state == QUICKENING)){
				game.soundQueue.addRandom("quickening", QUICKENING_SOUNDS);
			}
		}
		
		/* Called at the end of the quickening or if the quickening is interrupted by a spell like stun */
		public function finishQuicken():void{
			state = WALKING;
			// undo the whitening
			gfx.transform.colorTransform = new ColorTransform();
			if(this is Player) {
				if(level < Game.MAX_LEVEL) game.console.print("welcome to level " + level + " " + nameToString());
				else game.console.print(nameToString() + " has reached maximum level");
			}
		}
		
		/* Used to auto-center when climbing */
		public function centerOnTile():void{
			// move at walking speed, the last step is exactly what is left
			var colliderCenter:Number = collider.x + collider.width * 0.5;
			if(colliderCenter > tileCenter) collider.vx = colliderCenter - speed > tileCenter ? -speed : tileCenter - colliderCenter;
			else if(colliderCenter < tileCenter) collider.vx = colliderCenter + speed < tileCenter ? speed : tileCenter - colliderCenter;
		}
		
		/* Enters the SMITED state - caused by being hit by a blessed weapon */
		public function smite(dir:int, damage:Number):void{
			// blessed armour resists smiting - also cancelling damage
			// Falling attacks, blessed missiles and holy runes also end up here. dir is the direction to fly in,
			// damage is dealt on hitting something. A gate or stone cannot fly and takes it at once
			if(armour && armour.holyState == Item.BLESSED){
				game.createDistSound(mapX, mapY, "smite", SMITE_SOUNDS, 10);
				renderer.createSparks(
					collider.x + ((dir & RIGHT) ? 0 : collider.width),
					collider.y + collider.height * 0.5,
					(dir & RIGHT) ? -2 : 2,
					0, 10
				);
				return;
			}
			if(type & (STONE | GATE)){
				applyDamage(damage * SMITE_DAMAGE_RATIO, "smite", 0, true);
			} else {
				state = SMITED;
				collider.state = Collider.HOVER;
				collider.divorce();
				this.dir = dir;
				smiteDamage = damage * SMITE_DAMAGE_RATIO;
				stunCount = 0;
			}
			if(dir & RIGHT){
				looking = LEFT;
				renderer.addFX(collider.x, collider.y + collider.height * 0.5, renderer.smiteRightBlit, new Point(1, 0));
			} else if(dir & LEFT){
				looking = RIGHT;
				renderer.addFX(collider.x + collider.width, collider.y + collider.height * 0.5, renderer.smiteLeftBlit, new Point(-1, 0));
			}
			game.createDistSound(mapX, mapY, "smite", SMITE_SOUNDS, 20);
		}
		
		/* The logic to validate climbing is pretty convoluted so it resides in another method,
		 * this goes against all my normal programming style, but I can still inline this
		 * shit if I'm in a pinch */
		public function canClimb():Boolean{
			// a ladder in our tile, or in the tile right under our feet, and near enough to the middle of it
			return (
				(mapProperties & Collider.LADDER) ||
				(game.world.map[((collider.y + collider.height + Collider.INTERVAL_TOLERANCE) * INV_SCALE) >> 0][mapX] & Collider.LADDER)
			) &&
			collider.x + collider.width >= LADDER_LEFT + mapX * SCALE &&
			collider.x <= LADDER_RIGHT + mapX * SCALE;
		}
		
		/* This reactivates any buffered effects  */
		public function restoreEffects(): void{
			if(effectsBuffer){
				var effect:Effect;
				for(var i:int = 0; i < effectsBuffer.length; i++){
					effect = effectsBuffer[i];
					// (timers start again from the full time)
					effect.apply(this);
				}
				effectsBuffer = null;
			}
		}
		
		/* This buffers effects while the characters sleeps out of range of the renderer */
		public function bufferEffects(): void{
			while(effects && effects.length){
				// dismiss() removes it from the list, and sets effects to null when it was the last one
				effects[0].dismiss(true);
			}
		}
		
		/* This deactivates all effects - used in the event of death */
		public function removeEffects(): void{
			while(effects && effects.length){
				effects[0].dismiss();
			}
		}
		
		/* Select an item as a weapon or armour */
		public function equip(item:Item, throwing:Boolean = false):Item{
			// throwing true puts it in the throwable hand. Whatever was in the hand must be unequipped first by the
			// caller. Overrides also update the menu
			item.location = Item.EQUIPPED;
			item.user = this;
			if(item.type == Item.WEAPON){
				if(throwing) throwable = item;
				else weapon = item;
			}
			if(item.type == Item.ARMOUR){
				armour = item;
				canJump = item.name == Item.YENDOR;
				// enchanted armour works on the wearer for as long as it is worn, enchanted weapons work on the victims
				if(item.effects){
					var effect:Effect;
					for(var i:int = 0; i < item.effects.length; i++){
						effect = item.effects[i];
						if(effect.applicable) effect.apply(this);
					}
				}
				armour.gfx.x = armour.gfx.y = 0;
			}
			
			// addBuff() can change our race when the item is a face
			item.addBuff(this);
			equipmentGfxLayerUpdateCount = game.frameCount;
			if(item.gfx is ItemMovieClip) (item.gfx as ItemMovieClip).setEquipRender();
			return item;
		}
		
		/* Unselect item as equipped */
		public function unequip(item:Item):Item{
			// returns the item, or null when it was not equipped. It keeps its place in the inventory or loot
			if(item != armour && item != weapon && item != throwable) return null;
			item.location = Item.INVENTORY;
			item.user = null;
			var i:int;
			// equipment is drawn as a child of the character
			for(i = 0; i < (gfx as MovieClip).numChildren; i++){
				if((gfx as MovieClip).getChildAt(i) == item.gfx){
					(gfx as MovieClip).removeChildAt(i);
					break;
				}
			}
			if(item == armour){
				if(item.effects){
					var effect:Effect;
					for(i = 0; i < item.effects.length; i++){
						effect = item.effects[i];
						// the effect may already have been dismissed as a result
						// of resurrection
						if(effect.applicable && effect.target) effect.dismiss();
					}
				}
				canJump = false;
				armour = null;
			}
			if(item == weapon) weapon = null;
			if(item == throwable) throwable = null;
			
			// this comes last: removing a face changes the race, which equips and unequips everything else again
			item.removeBuff(this);
			
			return item;
		}
		
		/* Juggles the graphics layers so that the items are on the right layers at the right time */
		protected function setEquipmentGfxLayers():void{
			var mc:MovieClip = gfx as MovieClip;
			// front to back: the hand in use, armour, body, the other hand. The amulet of yendor goes at the back
			if(lungeState == LUNGE_FORWARD){
				if(armour){
					if(armour.name == Item.YENDOR) mc.addChildAt(armour.gfx, 0);
					else mc.addChild(armour.gfx);
				}
				if(weapon) mc.addChild(weapon.gfx);
				if(throwable) mc.addChildAt(throwable.gfx, 0);
				
			} else if(lungeState == LUNGE_BACK){
				if(armour){
					if(armour.name == Item.YENDOR) mc.addChildAt(armour.gfx, 0);
					else mc.addChild(armour.gfx);
				}
				if(throwable) mc.addChild(throwable.gfx);
				if(weapon) mc.addChildAt(weapon.gfx, 0);
			}
			if(bannerGfx){
				if(state == WALKING && collider.state == Collider.HOVER){
					mc.addChild(bannerGfx);
					bannerGfx.gotoAndStop("climb");
				} else {
					mc.addChildAt(bannerGfx, 0);
					bannerGfx.gotoAndStop("idle");
				}
			}
		}
		
		/* Drops an item from the Character's loot */
		public function dropItem(item:Item):void{
			// (takes it off the list, Item.dropToMap() is what puts it on the map)
			var n:int = loot.indexOf(item);
			if(n > -1) loot.splice(n, 1);
		}
		
		/* Determine if we have hit another character */
		public function hit(character:Character, range:int, item:Item = null):int{
			// Returns hit flags, MISS (0) if not. range is the kind of attack (Item.MELEE, MISSILE, THROWN), an item only
			// helps if it is made for that. item defaults to the hand in use
			if(indifferent) return MISS;
			var attackRoll:Number = game.random.value();
			if(!item) item = lungeState == LUNGE_FORWARD ? weapon : throwable;
			if(attackRoll >= CRITICAL_HIT)
				return CRITICAL | STUN;
			else if(attackRoll <= CRITICAL_MISS)
				return MISS;
			else if(
				// Beat their defence with our attack plus a roll of 0 to 1. A lead in attack of 0.1 is
				// 10% more chance to hit
				attack + attackRoll + (item && (item.range & range) ? item.attack : 0) > character.defence + (character.armour ? character.armour.defence : 0
			)){
				// stun roll
				// the stun stat is both the chance, here, and the duration, in applyStun()
				var enduranceDamping:Number = 1.0 - (character.endurance + (character.armour ? character.armour.endurance : 0));
				if(enduranceDamping < 0) enduranceDamping = 0;
				var stunCheck:Number = (stun + (item && (item.range & range) ? item.stun : 0)) * enduranceDamping;
				if(stunCheck && game.random.value() <= stunCheck) return HIT | STUN;
				return HIT;
			}
				
			return MISS;
		}
		
		/* Effect stun state on this character. delay is 0 to 1, where 1 is 90 frames */
		public function applyStun(delay:Number):void{
			// inanimate objects can't be stunned (except Death, it's funny)
			if((type == STONE && name != Stone.DEATH) || type == GATE) return;
			// exit the quickening state if already in it
			if(state == QUICKENING) finishQuicken();
			if(stunCount <= 0) game.createDistSound(mapX, mapY, "stun", STUN_SOUNDS);
			stunCount = delay;
			state = STUNNED;
			if(lungeState != LUNGE_FORWARD) lungeState = LUNGE_FORWARD;
			equipmentGfxLayerUpdateCount = game.frameCount;
			if(collider.state == Collider.HOVER){
				collider.state = Collider.FALL;
			}
		}
		
		/* Loose a missile, could be a throwable, weapon projectile or a rune */
		public function shoot(type:int, effect:Effect = null, rune:Item = null):void{
			// type is Missile.ITEM or Missile.RUNE. effect and rune are only for a rune: the spell and the item thrown.
			// Does nothing when not recharged, or while inside a wall (wraiths)
			if(attackCount < 1 || (mapProperties & Collider.WALL)) return;
			state = LUNGING;
			attackCount = 0;
			var missileMc:DisplayObject;
			var item:Item;
			var reflections:int = 0;
			var alchemical:Boolean = false;
			
			// check for chaos wand and create chaos spell
			if(type == Missile.ITEM && weapon && weapon.name == Item.CHAOS_WAND){
				type = Missile.RUNE;
				// (there is no rune item in this case, rune stays null)
				effect = new Effect(Item.CHAOS, weapon.level, Effect.THROWN);
			}
			
			// create missile
			if(type == Missile.RUNE){
				missileMc = new ThrownRuneMC();
				item = rune;
				// these runes may change a wall that they hit into something else, see Missile.alchemy()
				alchemical = (
					effect.name == Item.HEAL ||
					effect.name == Item.XP ||
					effect.name == Item.CHAOS
				);
			} else if(type == Missile.ITEM){
				if(throwable){
					// the thrown item itself leaves the hand and the inventory, it lands on the map later
					item = unequip(throwable);
					if(this == game.player || this == game.minion) item = game.gameMenu.inventoryList.removeItem(item);
					else dropItem(item);
					item.location = Item.FLIGHT;
					missileMc = item.gfx;
					item.gfx.visible = true;
					// goes back to this hand when it is picked up
					item.autoEquip = this.type;
					if(item.gfx is ItemMovieClip) (item.gfx as ItemMovieClip).setThrowRender();
					if(item.name == Item.CHAKRAM || item.name == Item.SARKEESIAN){
						reflections = Missile.CHAKRAM_REFLECTIONS;
					}
				// we can only get here if the main weapon is a missile weapon
				} else {
					missileMc = new weapon.missileGfxClass();
					item = weapon;
				}
			}
			if(type == Missile.ITEM) {
				if(item.name == Item.GUN_BLADE){
					game.soundQueue.addRandom("gunBlade", ["gunBlade1", "gunBlade2", "gunBlade3"]);
				} else if(item.name == Item.ARQUEBUS){
					game.soundQueue.addRandom("arquebus", ["arquebus1", "arquebus2", "arquebus3"]);
				} else if(item.name == Item.ARBALEST){
					game.soundQueue.add("arbalest");
				} else if(item.name == Item.GUN_LEECH){
					game.soundQueue.addRandom("leech gun", Stone.HEAL_STONE_HIT_SOUNDS);
				} else {
					game.soundQueue.add("bowShoot");
				}
			} else if (type == Missile.RUNE){
				game.soundQueue.add("throw");
				if(rune) reflections = Missile.RUNE_REFLECTIONS;
			}
			missileMc.scaleX = (looking & RIGHT) ? 1 : -1;
			var missile:Missile = new Missile(missileMc, collider.x + collider.width * 0.5, collider.y + collider.height * 0.5, type, this, (looking & RIGHT) ? 1 : -1, 0, 5, missileIgnore, effect, item, null, reflections, brain.firingTeam, alchemical);
			if(asleep) setAsleep(false);
		}
		
		/* Called by Missile to effect a throwing being caught by a character */
		public function catchThrowable(item:Item):void{
			// take it in hand when there is one free
			item.collect(this, true, true);
			if(!throwable && !(weapon && weapon.range & Item.MISSILE)) equip(item, true);
		}
		
		/* The most ironic method ever to appear in what is advertised as a platform game */
		public function jump():void{
			// (the caller checks canJump)
			if(state != WALKING || collider.state == Collider.FALL) return;
			collider.divorce();
			collider.state = Collider.FALL;
			collider.vy = JUMP_VELOCITY;
			game.soundQueue.add("jump");
			if(asleep) setAsleep(false);
		}
		
		/* Adds damage to the Character */
		public function applyDamage(n:Number, source:String, knockback:Number = 0, critical:Boolean = false, aggressor:Character = null, defaultSound:Boolean = true):void{
			// killing a character on a set of stairs could crash the game
			// n: health lost. source: named as the cause of death. knockback: pixels, negative is left. critical: shakes
			// the screen, and takes the head off when it kills. aggressor: who did it, or null.
			// Protection is not applied here, the attack code does that first
			if(state == ENTERING || state == EXITING || state == QUICKENING) return;
			// wake up any sleeping character
			if(asleep) setAsleep(false);
			
			health-= n;
			if(defaultSound) game.soundQueue.addRandom("hit" + debrisType, HIT_SOUNDS[debrisType]);
			if(critical) renderer.shake(0, 5);
			if(health <= 0){
				death(source, critical, aggressor);
			} else if(knockback){
				// a push that fades out over the next frames
				game.world.addForce(collider, knockback, 0, KNOCKBACK_DAMPING, 0);
			}
		}
		
		/* Heals, up to totalHealth. Overrides update the health bar, applyHealth(0) is used just for that */
		public function applyHealth(n:Number):void{
			health += n;
			if(health > totalHealth) health = totalHealth;
		}
		
		/* Puts the enchantments of a weapon that has hit us into effect, as copies */
		public function applyWeaponEffects(item:Item):void{
			if(item.effects){
				var effect:Effect;
				for(var i:int = 0; i < item.effects.length; i++){
					effect = item.effects[i];
					if(effect.applicable) effect.copy().apply(this);
				}
			}
		}
		
		/* Can we attack this target? False as well when it is dead, in a doorway or quickening. Horrors, stones and
		 * gates have no enemies */
		public function enemy(target:Character):Boolean{
			if(!target.active || target.state == QUICKENING || target.state == ENTERING || target.state == EXITING) return false;
			if(type & (PLAYER | MINION)) return Boolean(target.type & (MONSTER | STONE | GATE));
			else if(type & MONSTER) return Boolean(target.type & (PLAYER | MINION));
			return false;
		}
		
		/* Activate the infravision stat on a Character - affects Minion, Monster and Player differently
		 * Player's see the lightMap differently and see monsters in the dark in red, monsters get superior
		 * vision in their Brain calculations */
		public function setInfravision(value:int):void{
			if(value == infravision) return;
			var i:int, character:Character;
			infravision = value;
			if(this is Player){
				if(infravision){
					// fade out the darkness overlay
					if(infravision == 1){
						renderer.lightBitmap.alpha = 0.86;
					} else if(infravision == 2){
						renderer.lightBitmap.alpha = 0.44;
					}
				} else {
					renderer.lightBitmap.alpha = 1;
				}
			} else {
				losBorder = Brain.DEFAULT_LOS_BORDER + infravision * Brain.INFRAVISION_LOS_BORDER_BONUS;
			}
		}
		
		/* Changes the character's sleep state (overridden by Player) */
		public function setAsleep(value:Boolean):void{
			asleep = value;
			if(value){
				collider.vx = 0;
				actions = dir = 0;
			}
		}
		
		/* Some races have a special attack as their racial ability, this method is executed during a successful melee strike */
		public function racialAttack(target:Character, hitResult:int):void{
			
			// racial attacks require a roll to see if they are executed (level based with racial modifiers)
			// Works for the player too when polymorphed. Making an effect with a target applies it at once, so the
			// variable effect below is never read
			// chance per hit: 2.5% per level, for a nymph twice that, for a mind flayer two thirds. A critical always
			// works
			if(!(hitResult & CRITICAL)){
				var roll:Number = game.random.value();
				if(name == NYMPH){
					roll *= 0.5;
					if(rank == ELITE) roll = 0;
					
				} else if(name == MIND_FLAYER){
					roll *= 1.5;
				}
				if(roll > level * SPECIAL_ATTACK_PER_LEVEL) return;
			}
			
			var effect:Effect;
			
			// steal attack
			if(name == NYMPH){
				var item:Item;
				if(target.weapon){
					item = target.weapon;
				} else if(target.throwable){
					item = target.throwable;
				} else if(target.armour){
					item = target.armour;
				}
				if(item){
					var user:Character = item.user;
					item = target.unequip(item);
					if(user == game.player || user == game.minion){
						item = game.gameMenu.inventoryList.removeItem(item);
					}
					// (monsters keep stolen goods in loot and drop them when killed)
					target.dropItem(item);
					item.collect(this, false);
					if(brain) brain.flee(target);
					game.console.print(nameToString() + " stole " + item.nameToString());
					game.createDistSound(mapX, mapY, "pickUp");
				}
				
			// polymorph target into a werewolf
			} else if(name == WEREWOLF){
				// we target face wearing characters through their armour
				if(rank != ELITE){
					if(target.name != WEREWOLF){
						game.console.print(target.nameToString() + " falls to the werewolf curse");
						// under a face, only what the wearer turns back into is changed
						if(target.armour && target.armour.name == Item.FACE) (target.armour as Face).previousName = WEREWOLF;
						else target.changeName(WEREWOLF);
					} else {
						game.console.print(target.nameToString() + " is still a werewolf");
					}
				} else {
					game.console.print(target.nameToString() + " falls to the " + uniqueNameStr + " curse");
					var newName:int = target.name;
					while(newName == target.name) newName = game.random.rangeInt(stats["names"].length);
					if(target.armour && target.armour.name == Item.FACE) (target.armour as Face).previousName = newName;
					else target.changeName(newName);
				}
				game.createDistSound(target.mapX, target.mapY, "Polymorph");
				renderer.createSparkRect(target.collider, 20, 0, -1);
			
			// polymorph into target
			} else if(name == MIMIC){
				if(armour && armour.name == Item.FACE) (armour as Face).previousName = target.name;
				// (it stops being a mimic by this)
				else changeName(target.name);
				game.console.print("mimic stole " + target.nameToString() + " form");
				renderer.createSparkRect(collider, 20, 0, -1);
				game.createDistSound(mapX, mapY, "Polymorph");
				
			// bleed attack
			} else if(name == NAGA){
				effect = new Effect(Effect.BLEED, level, Effect.THROWN, target);
				if(rank == ELITE) effect = new Effect(Effect.FEAR, level, Effect.THROWN, target);
				
			// stun attack
			} else if(name == GORGON){
				effect = new Effect(Effect.STUN, level, Effect.THROWN, target);
				if(rank == ELITE) effect = new Effect(Effect.SLOW, level, Effect.THROWN, target);
				
			// confuse attack
			} else if(name == UMBER_HULK || (rank == ELITE && name == CACTUAR)){
				effect = new Effect(Effect.CONFUSION, level, Effect.THROWN, target);
				
			// fear attack
			} else if(name == BANSHEE){
				effect = new Effect(Effect.FEAR, level, Effect.THROWN, target);
				
			// teleport attack
			} else if(rank == ELITE && name == WRAITH){
				effect = new Effect(Effect.TELEPORT, level, Effect.THROWN, target);
				
			// level drain attack
			} else if(name == MIND_FLAYER){
				// note: setStats() also fills the health of the target
				if(target.level > 1){
					target.level--;
					target.setStats();
					game.console.print(nameToString() + " drains a level from " + target.nameToString());
					if(this == game.player) game.player.addXP(target.level + 1);
					if(target == game.player){
						// update the player's experience bar
						game.player.addXP(0);
					}
				}
				if(rank == ELITE){
					effect = new Effect(Effect.FEAR, level, Effect.THROWN, target);
					effect = new Effect(Effect.CONFUSION, level, Effect.THROWN, target);
				}
				
			// chaos attack
			} else if(name == RAKSHASA){
				effect = new Effect(Effect.CHAOS, level, Effect.THROWN, target);
				if(rank == ELITE){
					if(looking & RIGHT) effect = new Effect(Effect.BLEED, level, Effect.THROWN, target);
					else if(looking & LEFT) effect = new Effect(Effect.HEAL, level, Effect.THROWN, target);
				}
				
			}
		}
		
		/* Change the race of the character - involves resetting physics for the character as well as stats */
		public function changeName(name:int, gfx:MovieClip = null):void{
			// name is the new race. gfx is for a special graphic of it, by default the library makes one. Health keeps its
			// ratio to the total, xpReward becomes 0 (see setStats())
			if(this.name == name && !gfx) return;
			var previousName:int = this.name;
			
			// change gfx
			this.name = name;
			if(!gfx){
				this.gfx = gfx = game.library.getCharacterGfx(name);
			} else{
				this.gfx = gfx;
			}
			
			// change physics
			// a new collider for the new size, standing in the same spot
			var restore:Boolean = false;
			if(collider.world){
				collider.world.removeCollider(collider);
				restore = true;
			}
			createCollider(collider.x + collider.width * 0.5, collider.y + collider.height, collider.properties, collider.ignoreProperties, Collider.FALL);
			if(restore){
				game.world.restoreCollider(collider);
				// the new body may be stuck in a wall, wall walkers can stay there
				if(!(name == WRAITH || (rank == ELITE && name == Character.BANSHEE))) collider.resolveMapInsertion();
				// if a character ceases to be a wraith whilst wall-walking, teleport them out
				// also teleport the player out of locked areas
				if(
					(
						previousName == WRAITH ||
						(rank == ELITE && previousName == Character.BANSHEE)
					) && (
						(game.world.map[mapY][mapX] & Collider.WALL) ||
						(
							Surface.fragmentationMap &&
							Surface.fragmentationMap.getPixel32(mapX, mapY) != Surface.entranceCol
						)
					)
				){
					Effect.teleportCharacter(this);
				}
			}
			
			// set the correct ai graph for the character's brain
			// (same test as in createCollider())
			brain.wallWalker = (name == WRAITH || (rank == ELITE && name == Character.BANSHEE));
			
			// change stats - items will be equipped to the new graphic in the setStats method
			var originalHealthRatio:Number = health / totalHealth;
			setStats();
			health = 0;
			applyHealth(originalHealthRatio * totalHealth);
			
			// if this character is a quest victim, they need to update their name in the quest
			// and move the marker to the new graphic
			if(questVictim){
				questTarget();
				game.gameMenu.loreList.questsList.updateName(this);
			}
		}
		
		/* Makes this character the victim of a quest and marks it with a red glow */
		public function questTarget():void{
			questVictim = true;
			gfx.filters = [QUEST_VICTIM_FILTER];
		}
		
		/* The unique name if it has one, otherwise the race */
		override public function nameToString():String {
			return uniqueNameStr ? uniqueNameStr : nameStr;
		}
		
		/* Creates a unique name for the Character */
		public function createUniqueNameStr():void{
			uniqueNameStr = stats["unique names"][name][game.random.rangeInt(stats["unique names"][name].length)];
		}
		
		/* The <character> node for saving, with an <effect> child per effect. Subclasses add to it (Monster and Balrog:
		 * loot, Player: xp).
		 *
		 * Read by Content.XMLToEntity() for monsters, which does not read the effects, and by Game.setLevel() for the
		 * player and minion, which does. Health is saved elsewhere, or not at all for monsters. */
		override public function toXML():XML {
			var xml:XML = <character characterNum={characterNum} name={name} type={type} level={level} rank={rank} questVictim={questVictim} />;
 			if(effects && effects.length){
				for(var i:int = 0; i < effects.length; i++){
					// armour effects are saved with the armour, and start again when it is equipped
					if(effects[i].source != Effect.ARMOUR){
						xml.appendChild(effects[i].toXML());
					}
				}
			}
			return xml;
		}
		
		/* Off screen: put the effects aside, then store the character on the map */
		override public function remove():void {
			if(effects){
				bufferEffects();
			}
			super.remove();
		}
		
		/* Poses the graphic for the current state, places the equipment on it and draws it with its overlays.
		 *
		 * The clips of the races share the same frame labels and have child clips called weapon, throwable and
		 * armour that mark where equipment goes. Those only exist in some poses, hence the null checks */
		override public function render():void{
			
			var mc:MovieClip = gfx as MovieClip
			
			// feet at the bottom centre of the collider, rounded to whole pixels. In a portal, move() places gfx
			if(!portal){
				gfx.x = ((collider.x + collider.width * 0.5) + 0.5) >> 0;
				gfx.y = ((collider.y + collider.height) + 0.5) >> 0;
			}
			if((looking & LEFT) && mc.scaleX != -1) mc.scaleX = -1;
			else if((looking & RIGHT) && mc.scaleX != 1) mc.scaleX = 1;
			
			// a sleeper is not drawn, the player is replaced by a tent
			if(asleep){
				if(this == game.player){
					tent.x = gfx.x - tent.width * 0.5;
					tent.y = gfx.y - SCALE;
					matrix = tent.transform.matrix;
					matrix.tx -= renderer.bitmap.x;
					matrix.ty -= renderer.bitmap.y;
					renderer.bitmapData.draw(tent, matrix, gfx.transform.colorTransform);
				}
				return;
			}
			
			// pace movement
			if(state == WALKING || state == EXITING || state == ENTERING){
				if(!moving) moveCount = 0;
				else {
					// (pressure: pushing against something on that side, so not really walking)
					if(stepNoise && moving && moveCount == 0 && moveFrame == 0 && !(collider.pressure & looking)){
						stepSound &= 1;
						game.soundQueue.add(STEP_SOUNDS[collider.state == Collider.STACK ? 0 : 1][stepSound]);
					}
					moveCount = (moveCount + 1) % MOVE_DELAY;
					// flip between climb frames as we move
					if(moveCount == 0) moveFrame ^= 1;
				}
			}
			// pick the pose, only changing the frame when it differs
			if(state == WALKING){
				if(collider.state == Collider.STACK){
					if(moving && !(collider.pressure & looking)){
						if(moveFrame){
							if(mc.currentLabel != "move1") mc.gotoAndStop("move1");
						} else {
							if(mc.currentLabel != "move0") mc.gotoAndStop("move0");
						}
					} else {
						if(mc.currentLabel != "idle"){
							mc.gotoAndStop("idle");
						}
					}
				} else if(collider.state == Collider.FALL){
					if(mc.currentLabel != "move1"){
						mc.gotoAndStop("move1");
					}
				} else if(collider.state == Collider.HOVER){
					if(moveFrame){
						if(mc.currentLabel != "climb1") mc.gotoAndStop("climb1");
					} else {
						if(mc.currentLabel != "climb0") mc.gotoAndStop("climb0");
					}
				}
			} else if(state == LUNGING){
				if(mc.currentLabel != "lunge") mc.gotoAndStop("lunge");
				if(lungeState == LUNGE_BACK){
					// an attack with the other hand turns the body round, looking stays the same
					if((looking & RIGHT) && mc.scaleX != -1) mc.scaleX = -1;
					else if((looking & LEFT) && mc.scaleX != 1) mc.scaleX = 1;
				}
				
			} else if(state == QUICKENING){
				if(mc.currentLabel != "quicken") mc.gotoAndStop("quicken");
				
			} else if(state == EXITING || state == ENTERING){
				if(moveFrame){
					if(mc.currentLabel != "move1") mc.gotoAndStop("move1");
				} else {
					if(mc.currentLabel != "move0") mc.gotoAndStop("move0");
				}
			} else if(state == STUNNED){
				if(mc.currentLabel != "stun") mc.gotoAndStop("stun");
				
			} else if(state == SMITED){
				if(mc.currentLabel != "smited") mc.gotoAndStop("smited");
			}
			// fade in (putting on indifference lowers the alpha)
			if(gfx.alpha < 1){
				gfx.alpha += 0.1;
			}
			if(gfx.visible && equipmentGfxLayerUpdateCount == game.frameCount) setEquipmentGfxLayers();
			if(weapon){
				if(!mc.weapon){
					// where the hell did the weapon go?
					// some odd behaviour hiding weapons at times - this should patch it
					setEquipmentGfxLayers();
				}
				if(mc.weapon){
					// hands are busy on a ladder
					if(collider.state == Collider.HOVER) weapon.gfx.visible = false;
					else {
						weapon.gfx.visible = true;
						if(state == LUNGING && lungeState == LUNGE_BACK){
							weapon.gfx.x = mc.throwable.x;
							weapon.gfx.y = mc.throwable.y;
						} else {
							weapon.gfx.x = mc.weapon.x;
							weapon.gfx.y = mc.weapon.y;
						}
					}
				}
				if(weapon.gfx is ItemMovieClip){
					(weapon.gfx as ItemMovieClip).render(this, mc);
				}
			}
			if(throwable){
				if(mc.throwable){
					if(collider.state == Collider.HOVER) throwable.gfx.visible = false;
					else {
						throwable.gfx.visible = true;
						if(state == LUNGING && lungeState == LUNGE_BACK && mc.weapon){
							throwable.gfx.x = mc.weapon.x;
							throwable.gfx.y = mc.weapon.y;
						} else {
							throwable.gfx.x = mc.throwable.x;
							throwable.gfx.y = mc.throwable.y;
						}
					}
				}
				if(throwable.gfx is ItemMovieClip){
					(throwable.gfx as ItemMovieClip).render(this, mc);
				}
			}
			if(armour){
				if(mc.armour){
					// hats follow the head, body armour stays at the origin
					if(armour.position == Item.HAT){
						armour.gfx.x = mc.armour.x;
						armour.gfx.y = mc.armour.y;
					}
				}
				if(armour.gfx is ItemMovieClip){
					(armour.gfx as ItemMovieClip).render(this, mc);
				}
			}
			if(bannerGfx){
				if(bannerGfx){
					if(state == WALKING && collider.state == Collider.HOVER){
						if(bannerGfx.currentLabel != "climb"){
							mc.addChild(bannerGfx);
							bannerGfx.gotoAndStop("climb");
						}
					} else {
						if(bannerGfx.currentLabel != "idle"){
							mc.addChildAt(bannerGfx, 0);
							bannerGfx.gotoAndStop("idle");
						}
					}
				}
			}
			// armour may render the gfx non-visible
			if(gfx.visible){
				// clip to the doorway, so that we appear from or vanish in to it
				if(portal){
					var clipRect:Rectangle = new Rectangle( -renderer.bitmap.x + portal.rect.x, -renderer.bitmap.y + portal.rect.y, portal.rect.width, portal.rect.height);
					matrix = gfx.transform.matrix;
					matrix.tx -= renderer.bitmap.x;
					matrix.ty -= renderer.bitmap.y;
					renderer.bitmapData.draw(gfx, matrix, gfx.transform.colorTransform, null, clipRect);
				} else {
					super.render();
					// render stars above a character's head when they are stunned or confused
					if(state == STUNNED || (brain && brain.confusedCount > 0)){
						renderer.stunBlit.x = -renderer.bitmap.x + gfx.x;
						renderer.stunBlit.y = -renderer.bitmap.y + gfx.y - (collider.height + 2);
						renderer.stunBlit.render(renderer.bitmapData, game.frameCount % renderer.stunBlit.totalFrames);
					}
					// render protection
					if(protectionModifier < 1){
						renderer.protectionBlit.x = -renderer.bitmap.x + gfx.x;
						renderer.protectionBlit.y = -renderer.bitmap.y + gfx.y;
						renderer.protectionBlit.render(renderer.bitmapData, game.frameCount % renderer.protectionBlit.totalFrames);
					}
					// render thorns
					if(thorns > 0){
						renderer.thornsBlit.x = -renderer.bitmap.x + gfx.x;
						renderer.thornsBlit.y = -renderer.bitmap.y + gfx.y;
						renderer.thornsBlit.render(renderer.bitmapData, (game.frameCount + renderer.thornsBlit.totalFrames * 0.5) % renderer.thornsBlit.totalFrames);
					}
				}
				
				// the elite vampire sparkles
				if(rank == ELITE && name == VAMPIRE){
					if(twinkleCount-- <= 0){
						renderer.addFX(collider.x + game.random.range(collider.width), collider.y + game.random.range(collider.height), renderer.twinkleBlit);
						twinkleCount = Item.TWINKLE_DELAY + game.random.range(Item.TWINKLE_DELAY);
					}
				}
			}
		}
		
	}
	
}