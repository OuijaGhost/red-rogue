package com.robotacid.engine {
	import com.robotacid.ai.Brain;
	import com.robotacid.phys.Collider;
	import flash.display.DisplayObject;
	import flash.display.MovieClip;
	import flash.display.Sprite;
	
	/**
	 * This is the basic template for all monsters in the game.
	 *
	 * Differences between them are determined by the reaction of code in the
	 * Brain and Character classes to the monster's "name" variable
	 *
	 * Made by Content.XMLToEntity(), either to populate a level or to come out of a chest, portal or chaos
	 * wall. The code that makes one sets xpReward afterwards.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Monster extends Character{
		
		public var mapInitialised:Boolean;
		
		// Heart items are this game's equivalent of health potions
		// they are harvested randomly during a kill
		// more likely is it that a bare handed player will pluck a heart
		public static const PLAYER_BUTCHER_CHANCE:Number = 0.1;
		public static const MINION_BUTCHER_CHANCE:Number = 0.05;
		public static const BARE_HANDED_BUTCHER_BONUS:Number = 0.15;
		
		public function Monster(gfx:DisplayObject, x:Number, y:Number, name:int, level:int, items:Vector.<Item>, rank:int = NORMAL){
			// must be set before super(), which reads it in setStats() and createCollider()
			this.rank = rank;
			super(gfx, x, y, name, MONSTER, level, false);
			
			// we do want monsters on the Entities list, but not just yet
			addToEntities = true;
			
			missileIgnore |= Collider.MONSTER | Collider.MONSTER_MISSILE;
			
			brain = new Brain(this, Brain.MONSTER);
			
			// monsters carrying loot should equip themselves, however
			// we reach this code before the map has finished initialising
			// which crashes effects like "light", so we wait until the MapTileManager
			// activates the monster for the first time
			mapInitialised = false;
			
			if(items) loot = items;
			
			// elites carry a banner on their back
			if(rank == ELITE){
				bannerGfx = new EliteMC();
				(gfx as MovieClip).addChildAt(bannerGfx, 0);
			}
		}
		
		/* Equips the monster from its loot. Called by MapTileConverter when the monster comes into view. Note:
		 * mapInitialised is not set to true here, so this runs again each time the monster comes back into view */
		public function mapInit():void{
			if(loot){
				var item:Item;
				for(var i:int = 0; i < loot.length; i++){
					item = loot[i];
					// takes the first item that fits each slot. Indifference is skipped, it would stop the monster fighting
					if((!weapon && item.type == Item.WEAPON) || (!armour && item.type == Item.ARMOUR && item.name != Item.INDIFFERENCE)){
						equip(item);
					} else if(!throwable && item.type == Item.WEAPON && (item.range & Item.THROWN)){
						equip(item, true);
					}
					if(weapon && armour && throwable) break;
				}
			}
		}
		
		/* Missiles fired by monsters, horrors and the balrog pass through monsters */
		override public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void {
			super.createCollider(x, y, properties, ignoreProperties, state, positionByBase);
			collider.properties |= Collider.MONSTER;
			collider.ignoreProperties |= Collider.MONSTER_MISSILE | Collider.HORROR | Collider.BALROG;
			collider.stompProperties = Collider.PLAYER | Collider.MINION;
		}
		
		override public function main():void {
			// offscreen check
			// Out of view: park on the map until the view returns
			if(!game.mapTileManager.intersects(collider, SCALE * 2)){
				remove();
				return;
			}
			tileCenter = (mapX + 0.5) * SCALE;
			// tileCenter must be up to date before the brain runs, it is used for lining up with ladders
			if(state == WALKING || state == LUNGING) brain.main();
			super.main();
		}
		
		/* As Character, and updates the enemy health bar */
		override public function applyDamage(n:Number, source:String, knockback:Number = 0, critical:Boolean = false, aggressor:Character = null, defaultSound:Boolean = true):void {
			super.applyDamage(n, source, knockback, critical, aggressor, defaultSound);
			// bleed effects on multiple characters could cause the bar to flicker between victims,
			// so we focus on the last person who was attacked physically
			if(active && this == game.player.victim){
				game.enemyHealthBar.setValue(health, totalHealth);
				game.enemyHealthBar.activate();
			}
		}
		
		/* Drops all loot, then handles the elite explosion, heart plucking and level completion. aggressor is the
		 * Character that dealt the blow, null when there was none (traps, bleeding) */
		override public function death(cause:String = "crushing", decapitation:Boolean = false, aggressor:Character = null):void {
			if(!active) return;
			// this comes first: unequip() removes the effects of enchanted armour while the monster is still active
			for(var i:int = 0; i < loot.length; i++){
				if(loot[i].location == Item.EQUIPPED){
					unequip(loot[i]);
				}
				loot[i].dropToMap(mapX, mapY);
			}
			loot = new Vector.<Item>();
			super.death(cause, decapitation);
			
			// elites explode when they die
			if(rank == ELITE){
				// the umber hulk elite can survive death by spending experience levels
				// comes back at full health and 1 to 3 levels lower, for half the xp, until it runs out of levels
				if(name == UMBER_HULK && !active){
					level -= 1 + game.random.rangeInt(3);
					if(level >= 0){
						xpReward *= 0.5
						active = true;
						game.world.restoreCollider(collider);
						applyHealth(totalHealth);
						return;
					}
				}
				// deals damage equal to the elite's total health, credited to the player
				var explosion:Explosion = new Explosion(0, mapX, mapY, 3, totalHealth, game.player, null, game.player.missileIgnore);
			}
			game.enemyHealthBar.deactivate();
			
			// determine if the player manages to pluck out the monster's heart
			// (pluck: chance = base for the killer + the weapon's butcher stat, or a bonus with no weapon)
			if(aggressor && (aggressor == game.player || aggressor == game.minion)){
				var surgeryChance:Number = (
					(aggressor == game.player ? PLAYER_BUTCHER_CHANCE : MINION_BUTCHER_CHANCE) + 
					(aggressor.weapon ? aggressor.weapon.butcher : BARE_HANDED_BUTCHER_BONUS)
				);
				// gnolls get a bonus to butchering
				if(aggressor.name == GNOLL) surgeryChance += 0.1;
				if(game.random.value() < surgeryChance){
					var heartMc:Sprite = new HeartMC();
					var heart:Item = new Item(heartMc, name, Item.HEART, 0);
					if(aggressor == game.player) heart.collect(game.player, false);
					else if(aggressor == game.minion) heart.dropToMap(mapX, mapY);
					var victimName:String = Character.stats["names"][name];
					game.console.print(aggressor.nameToString() + " tore out a" + ((victimName.charAt(0).search(/[aeiou]/i) == 0) ? "n " : " ") + heart.nameToString());
				}
			}
			
			Brain.monsterCharacters.splice(Brain.monsterCharacters.indexOf(this), 1);
			// completionCount is how many monsters, traps, etc. are left to clear on this level
			if(game.map.completionCount){
				if(--game.map.completionCount == 0) game.levelComplete();
			}
		}
		
		/* Leaves the list the Brains pick targets from while off screen */
		override public function remove():void {
			Brain.monsterCharacters.splice(Brain.monsterCharacters.indexOf(this), 1);
			super.remove();
		}
		
		/* Adds each piece of loot as a child of the <character> node */
		override public function toXML():XML {
			var xml:XML = super.toXML();
			if(loot.length){
				for(var i:int = 0; i < loot.length; i++){
					xml.appendChild(loot[i].toXML());
				}
			}
			return xml;
		}
		
	}
	
}