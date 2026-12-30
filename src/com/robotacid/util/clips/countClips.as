package com.robotacid.util.clips {
	import flash.display.DisplayObjectContainer;
	import flash.display.MovieClip;
	
	/* Adds the number of all display objects inside of mc, at any depth, to counter.n
	 * counter is an object so that the recursive calls share the total. Not used by the game */
	public function countClips(mc:DisplayObjectContainer, counter:Object):void{
		counter.n += mc.numChildren;
		for(var i:int = 0; i < mc.numChildren; i++){
			if(mc.getChildAt(i) is DisplayObjectContainer){
				countClips(mc.getChildAt(i) as DisplayObjectContainer, counter);
			}
		}
	}
}