package com.robotacid.ai {
	import com.robotacid.engine.Character;
	import com.robotacid.phys.Collider;
	
	/**
	 * Mind state object for Horror characters
	 *
	 * Horrors simply track down their victim. They are unstoppable and do not need emotional states.
	 * The victim is fixed when the Horror is made. The Brain states are not used here, and neither is
	 * confusion.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class HorrorBrain extends Brain {
		
		// frames until a Horror may speak again, shared by all of them. Game counts it down
		public static var horrorVoiceCount:int;
		public static const HORROR_VOICE_DELAY:int = 70;
		
		public function HorrorBrain(char:Character, target:Character) {
			// with no allegiance Brain does not search for enemies
			super(char, NONE, null);
			searchSteps = MONSTER_SEARCH_STEPS;
			this.target = target;
			// scare the victim. One steered by the player only loses its speed for a moment (see PlayerBrain)
			target.brain.flee(char);
			wallWalker = true;
		}
		
		/* Chases the victim every frame, whatever the state. Horror.main() calls this while there is a target */
		override public function main():void {
			charPos.x = char.collider.x + char.collider.width * 0.5;
			charPos.y = char.collider.y + char.collider.height * 0.5;
			
			crossedTileCenter = (
				(prevCenter < char.tileCenter && charPos.x > char.tileCenter) ||
				(prevCenter > char.tileCenter && charPos.x < char.tileCenter)
			);
			
			// "following" is set because a Horror has no fear of stomps and is meant to overlap its victim
			chase(target, true);
			
			// keep the victim running once its own fleeing has run out
			if(target != game.player && !target.brain.target) target.brain.flee(char);
			prevCenter = charPos.x;
			
			if(horrorVoiceCount <= 0){
				game.createDistSound(char.mapX, char.mapY, "horror", char.voice);
				horrorVoiceCount = HORROR_VOICE_DELAY;
			}
		}
		
		/* Standard Brain clearing nulls the target - causing a crash */
		override public function clear():void {
			altNode = null;
			// drop from ladder
			if(char.collider.state == Collider.HOVER){
				char.collider.state = Collider.FALL;
				char.collider.divorce();
			}
		}
		
	}

}