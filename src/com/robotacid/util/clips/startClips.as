package com.robotacid.util.clips {
	import flash.display.DisplayObjectContainer;
	import flash.display.MovieClip;
	
	/* Pause hack - sets all of the children of mc playing again from the frame that they are on, see stopClips.
	 * This includes clips that were not playing before. mc itself is not started */
	public function startClips(mc:DisplayObjectContainer):void{
		for(var i:int = 0; i < mc.numChildren; i++){
			if (mc.getChildAt(i) is MovieClip){
				(mc.getChildAt(i) as MovieClip).gotoAndPlay((mc.getChildAt(i) as MovieClip).currentFrame);
			}
			if(mc.getChildAt(i) is DisplayObjectContainer){
				startClips(mc.getChildAt(i) as DisplayObjectContainer);
			}
		}
	}
}