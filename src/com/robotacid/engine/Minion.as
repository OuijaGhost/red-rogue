package com.robotacid.engine {
	import com.robotacid.ai.Brain;
	import com.robotacid.ai.PlayerBrain;
	import com.robotacid.engine.Character;
	import com.robotacid.engine.Item;
	import com.robotacid.geom.Pixel;
	import com.robotacid.level.Map;
	import com.robotacid.phys.Collider;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.menu.GameMenu;
	import com.robotacid.ui.menu.InventoryMenuList;
	import com.robotacid.ui.MinimapFX;
	import flash.display.BitmapData;
	import flash.display.DisplayObject;
	
	/**
	 * This is an undead character that follows the player around and attacks monsters on sight.
	 *
	 * Due to how annoying an obstruction the minion could be, at a point in development I set
	 * the minion to pass through the player. The minion then changed from barely useful and hazardous
	 * (crushing) to a welcome ally.
	 *
	 * options to customise your minion through spells and and equipment are in the InventoryMenuList and GameMenu
	 *
	 * There is one at most, in game.minion (null when dead). It moves between levels with the player, shares
	 * the player's inventory and is saved by UserData. A second player can control it, see setMultiplayer().
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Minion extends Character{
		
		public var inventory:InventoryMenuList;
		
		public var enterCount:int; // frames to wait before walking in from the portal
		public var queueSummons:Boolean; // set by the summon menu option, teleports to the player when next able to
		
		public var canMenuAction:Boolean; // multiplayer only: can the shoot / throw option be used right now
		
		private var minimapFX:MinimapFX;
		
		public static const ENTER_DELAY:int = 30;
		public static const DEFAULT_UNIQUE_NAME_STR:String = "the minion";
		public static const REVEALED_UNIQUE_NAME_STR:String = "@";
		
		public function Minion(gfx:DisplayObject, x:Number, y:Number, name:int) {
			
			super(gfx, x, y, name, MINION, game.player.level, false);
			
			inventory = game.gameMenu.inventoryList;
			
			missileIgnore |= Collider.PLAYER | Collider.MINION | Collider.PLAYER_MISSILE;
			// the minion's real name is only shown once the player has learned it
			uniqueNameStr = Boolean(UserData.settings.loreUnlocked.races[SKELETON]) ? REVEALED_UNIQUE_NAME_STR : DEFAULT_UNIQUE_NAME_STR;
			
			//brain = game.multiplayer ? new PlayerBrain(this, game.player) : new Brain(this, Brain.PLAYER, game.player);
			setMultiplayer();
			Brain.playerCharacters.push(this);
			
			game.minionHealthBar.visible = true;
			game.minionHealthBar.setValue(health, totalHealth);
			game.gameMenu.summonOption.active = true;
			queueSummons = false;
			game.gameMenu.update();
		}
		
		/* Adds the minion's marker to the minimap. main() needs it, so call this on every new level */
		public function addMinimapFeature():void{
			minimapFX = game.miniMap.addFeature(mapX, mapY, renderer.minionFeatureBlit);
		}
		
		/* Passes through the player and other allies, can stomp on monsters */
		override public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void {
			super.createCollider(x, y, properties, ignoreProperties, state, positionByBase);
			collider.properties |= Collider.MINION;
			collider.ignoreProperties |= Collider.PLAYER | Collider.MINION | Collider.PLAYER_MISSILE | Collider.HORROR;
			collider.stompProperties = Collider.MONSTER;
		}
		
		/* Runs from the game.entities list */
		override public function main():void {
			// hold back so that the player gets clear of the stairs first
			if(enterCount){
				enterCount--;
				if(enterCount == 0){
					enterLevel(portal, Player.previousLevel < game.map.level ? Collider.RIGHT : Collider.LEFT);
				} else {
					return;
				}
			}
			// summons check
			if(state == WALKING && game.player.active && (queueSummons || !game.mapTileManager.intersects(collider, Game.SCALE * 2))){
				teleportToPlayer();
			}
			tileCenter = (mapX + 0.5) * SCALE;
			if((state == WALKING || state == LUNGING) && !asleep) brain.main();
			super.main();
			minimapFX.x = mapX;
			minimapFX.y = mapY;
			
			if(game.multiplayer){
				// check for menu action locking
				if(state == WALKING && attackCount >= 1){
					if(!canMenuAction) unlockMenuActions();
				} else {
					if(canMenuAction) lockMenuActions();
				}
			}
		}
		
		/* The minion waits for the player to finish using the stairs */
		public function prepareToEnter(portal:Portal):void{
			enterCount = ENTER_DELAY;
			this.portal = portal;
		}
		
		/* Select an item as a weapon or armour */
		override public function equip(item:Item, throwing:Boolean = false):Item {
			super.equip(item, throwing);
			if(item.holyState == Item.CURSE_HIDDEN) item.revealCurse();
			if(game.multiplayer){
				// set the active state and name of the minion missile option in the menu
				if(item.type == Item.WEAPON){
					game.gameMenu.minionMissileOption.active = (
						!indifferent && canMenuAction &&
						(
							(weapon && weapon.range & Item.MISSILE) ||
							(throwable && !(throwable.holyState == Item.CURSE_REVEALED && !undead))
						)
					);
					if(game.gameMenu.minionMissileOption.active){
						game.gameMenu.minionMissileOption.state = throwable ? GameMenu.THROW : GameMenu.SHOOT;
					}
				} else if(item.type == Item.ARMOUR){
					// update the menu if jumping is unlocked
					game.gameMenu.minionJumpOption.active = canJump;
				}
			}
			inventory.updateItem(item);
			return item;
		}
		
		/* Unselect item as equipped */
		override public function unequip(item:Item):Item{
			super.unequip(item);
			if(game.multiplayer && item.type == Item.ARMOUR){
				game.gameMenu.minionJumpOption.active = canJump;
			}
			inventory.updateItem(item);
			return item;
		}
		
		/* As Character, and updates the minion's health bar */
		override public function applyDamage(n:Number, source:String, knockback:Number = 0, critical:Boolean = false, aggressor:Character = null, defaultSound:Boolean = true):void {
			super.applyDamage(n, source, knockback, critical, aggressor, defaultSound);
			game.minionHealthBar.setValue(health, totalHealth);
		}
		
		override public function applyHealth(n:Number):void {
			super.applyHealth(n);
			game.minionHealthBar.setValue(health, totalHealth);
		}
		
		/* The minion waking up, usually from being hurt, wakes the player too */
		override public function setAsleep(value:Boolean):void {
			super.setAsleep(value);
			if(!value && game.player.asleep){
				game.console.print("your minion is in danger");
				game.player.setAsleep(false);
			}
		}
		
		override public function finishQuicken():void {
			// the minion's transformation event ends at the end of a quickening
			super.finishQuicken();
		}
		
		/* This pulls the minion to the vicinity of the player */
		public function teleportToPlayer():void{
			queueSummons = false;
			Effect.teleportCharacter(this, new Pixel(game.player.mapX, game.player.mapY));
		}
		
		/* Drops nothing: equipment stays in the shared inventory. An undead effect may bring the minion back, in
		 * which case active is still true after super.death() and the equipment is put back on */
		override public function death(cause:String = "crushing", decapitation:Boolean = false, aggressor:Character = null):void {
			if(!active) return;
			// unequip first, so that the inventory does not list items as worn by a dead minion
			var temp_weapon:Item;
			var temp_throwable:Item;
			var temp_armour:Item;
			if(weapon) temp_weapon = unequip(weapon);
			if(throwable) temp_throwable = unequip(throwable);
			if(armour) temp_armour = unequip(armour);
			super.death(cause, decapitation);
			if(!active){
				Brain.playerCharacters.splice(Brain.playerCharacters.indexOf(this), 1);
				game.minion = null;
				game.minionHealthBar.visible = false;
				game.gameMenu.summonOption.active = false;
				game.gameMenu.update();
				minimapFX.active = false;
				var mapNameStr:String = Map.getName(game.map.level, game.map.type);
				if(game.map.type == Map.MAIN_DUNGEON) mapNameStr += ":" + game.map.level;
				// save minion death by making tests for the minion data object return false
				// (UserData.initMinion() makes a new data object when a minion is resurrected)
				UserData.gameState.minion = false;
				game.trackEvent("minion death", mapNameStr);
			} else {
				if(temp_weapon) equip(temp_weapon);
				if(temp_throwable) equip(temp_throwable);
				if(temp_armour) equip(temp_armour);
			}
		}
		
		/* Prepares for the current state of multiplayer */
		public function setMultiplayer():void{
			// called on creation and when the multiplayer option is changed: swaps between a brain that reads the
			// second player's keys and one that follows and fights by itself
			if(game.multiplayer){
				brain = new PlayerBrain(this, game.player);
				canMenuAction = attackCount >= 1;
				if(canMenuAction) unlockMenuActions();
				game.gameMenu.minionJumpOption.active = canJump;
			} else {
				brain = new Brain(this, Brain.PLAYER, game.player);
				game.gameMenu.minionMissileOption.active = false;
				game.gameMenu.minionJumpOption.active = false;
			}
		}
		
		/* Prevents the player from gaming the state machine with state changing menu actions */
		public function lockMenuActions():void{
			canMenuAction = false;
			game.gameMenu.minionMissileOption.active = false;
			game.gameMenu.update();
		}
		
		/* Releases the lockout on locked menu actions */
		public function unlockMenuActions():void{
			canMenuAction = true;
			game.gameMenu.minionMissileOption.active = (
				!indifferent &&
				(
					(weapon && weapon.range & Item.MISSILE) ||
					(throwable && !(throwable.holyState == Item.CURSE_REVEALED && !undead))
				)
			);
			game.gameMenu.update();
		}
		
	}

}