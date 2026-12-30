package com.robotacid.ai {
	import com.robotacid.geom.Pixel;
	/**
	 * A search node of the MapGraph.
	 *
	 * Contains methods and properties used for A* pathfinding
	 *
	 * x and y are a map tile. The search values below belong to the last search that touched the node, they
	 * are not cleared between searches. closedId and openId say which search that was (see MapGraph).
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Node extends Pixel{
		
		// A* costs in tiles: g is the distance walked from the start, h the estimate of the distance to the
		// target, and f the total of both. Lowest f is searched first
		public var f:int;
		public var h:int;
		public var g:int;
		// the node this one was reached from
		public var parent:Node;
		
		// cost when running away (g - h), lowest is searched first
		public var w:int;
		
		// equal to the searchId of the MapGraph when this node is finished with, or waiting to be searched
		public var closedId:int;
		public var openId:int;
		
		// nodes that can be reached from here, one way. A two way route needs a connection in both nodes
		public var connections:Vector.<Node>;
		
		public function Node(x:int, y:int) {
			super(x, y);
			closedId = openId = -1;
			connections = new Vector.<Node>();
		}
		
		// A* Pathfinding calculations
		
		/* Calculate f
		 * All calculation is inlined to increase speed */
		public function setF(finish:Node):void{
			
			// Manhattan distance measuring - Math.abs inlined for speed
			
			// set g - goal value, how far we have travelled
			g = parent.g + (parent.x < x ? x - parent.x : parent.x - x) + (parent.y < y ? y - parent.y : parent.y - y);
			
			// set h - heuristic, how far the target is
			h = (finish.x < x ? x - finish.x : finish.x - x) + (finish.y < y ? y - finish.y : finish.y - y);
			
			// therefore f equals:
			f = g + h;
		}
		
		/* Called at the beginning of the search to initialise the the start square as farthest */
		public function setH(finish:Node):void{
			// Manhattan distance measuring - Math.abs inlined for speed
			h = (finish.x < x ? x - finish.x : finish.x - x) + (finish.y < y ? y - finish.y : finish.y - y);
		}
		
		/* Calculate w - the best route away from a target
		 * All calculation is inlined to increase speed */
		public function setW(start:Node):void{
			
			// Manhattan distance measuring - Math.abs inlined for speed
			
			// set g - goal value, how far we have travelled
			g = parent.g + (parent.x < x ? x - parent.x : parent.x - x) + (parent.y < y ? y - parent.y : parent.y - y);
			
			// set h - heuristic, how far the target is
			h = (start.x < x ? x - start.x : start.x - x) + (start.y < y ? y - start.y : start.y - y);
			
			// therefore w equals:
			w = g - h;
		}
		
		/* Calculate g - the distance travelled to this node */
		public function setG():void{
			
			// Manhattan distance measuring - Math.abs inlined for speed
			
			// set g - goal value, how far we have travelled
			g = parent.g + (parent.x < x ? x - parent.x : parent.x - x) + (parent.y < y ? y - parent.y : parent.y - y);
		}
	}

}