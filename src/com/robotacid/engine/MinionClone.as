package com.robotacid.engine {
	import com.robotacid.phys.Collider;
	import com.robotacid.ai.Brain;
	import flash.display.DisplayObject;
	
	/**
	 * A throwaway player ally
	 *
	 * Just made this for shits and giggles really. Didn't want to break the game, just thought it would be
	 * awesome once in a while.
	 *
	 * Created by a Portal of type Portal.MINION, which releases a few of them. Clones follow the player using
	 * the same Brain as the minion, have no equipment and are not saved.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class MinionClone extends Character {
		
		public function MinionClone(gfx:DisplayObject, x:Number, y:Number, name:int, type:int, level:int) {
			super(gfx, x, y, name, type, level, false);
			
			missileIgnore |= Collider.PLAYER | Collider.MINION | Collider.PLAYER_MISSILE;
			uniqueNameStr = "clone";
			brain = new Brain(this, Brain.PLAYER, game.player);
			// the more allies there are, the further back each new one stands from the player, so they spread out.
			// (squared distances, this must be set before adding itself to the list)
			brain.followChaseEdgeSq = Brain.FOLLOW_CHASE_EDGE * Brain.FOLLOW_CHASE_EDGE * Brain.playerCharacters.length;
			brain.followFleeEdgeSq = Brain.FOLLOW_FLEE_EDGE * Brain.FOLLOW_FLEE_EDGE * Brain.playerCharacters.length;
			Brain.playerCharacters.push(this);
		}
		
		override public function main():void {
			// offscreen check
			// Out of view: park on the map until the view returns
			if(!game.mapTileManager.intersects(collider, SCALE * 2)){
				remove();
				return;
			}
			tileCenter = (mapX + 0.5) * SCALE;
			if(state == WALKING || state == LUNGING) brain.main();
			super.main();
		}
		
		/* A clone is a MINION to the collision engine: it passes through the player and allies, and can stomp on monsters */
		override public function createCollider(x:Number, y:Number, properties:int, ignoreProperties:int, state:int = 0, positionByBase:Boolean = true):void {
			super.createCollider(x, y, properties, ignoreProperties, state, positionByBase);
			collider.properties |= Collider.MINION;
			collider.ignoreProperties |= Collider.PLAYER | Collider.MINION | Collider.PLAYER_MISSILE | Collider.HORROR;
			collider.stompProperties = Collider.MONSTER;
		}
		
		/* Stop monsters from picking this as a target while it is off screen */
		override public function remove():void {
			Brain.playerCharacters.splice(Brain.playerCharacters.indexOf(this), 1);
			super.remove();
		}
		
	}

}