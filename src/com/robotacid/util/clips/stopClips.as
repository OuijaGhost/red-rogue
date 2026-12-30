package com.robotacid.util.clips {
	import flash.display.DisplayObjectContainer;
	import flash.display.MovieClip;
	
	/* Pause hack - freezes all of the children of mc, at any depth. mc itself is not stopped */
	public function stopClips(mc:DisplayObjectContainer):void{
		for(var i:int = 0; i < mc.numChildren; i++){
			if (mc.getChildAt(i) is MovieClip){
				(mc.getChildAt(i) as MovieClip).stop();
			}
			if(mc.getChildAt(i) is DisplayObjectContainer){
				stopClips(mc.getChildAt(i) as DisplayObjectContainer);
			}
		}
	}

}