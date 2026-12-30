package com.robotacid.engine {
	import flash.display.DisplayObject;
	
	/**
	 * Ambient lighting entity
	 *
	 * Placed by Map.createTorches(). While awake it is in Game.torches, which is only drawn, never updated
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Torch extends Entity {
		
		public static const RADIUS:int = 3; // in tiles
		public static const BRIGHTNESS:int = 127;
		
		/* mapX and mapY are in tiles */
		public function Torch(gfx:DisplayObject, mapX:int, mapY:int) {
			super(gfx, false, false);
			gfx.x = mapX * SCALE;
			gfx.y = mapY * SCALE;
			this.mapX = mapX;
			this.mapY = mapY;
			mapZ = MapTileManager.ENTITY_LAYER;
		}
		
		/* Lights the torch. Called by MapTileConverter every time it comes into the window. LightMap drops the
		 * light on its own once active is false */
		public function mapInit():void{
			game.lightMap.setLight(this, RADIUS + game.random.rangeInt(2), BRIGHTNESS);
		}
		
		override public function remove():void {
			super.remove();
			var n:int = game.torches.indexOf(this);
			if(n > -1) game.torches.splice(n, 1);
		}
	}

}