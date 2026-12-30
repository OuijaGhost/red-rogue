package com.robotacid.level {
	/**
	 * This is a graph vertex
	 *
	 * Its edges are the connections vector which we keep the same size as
	 * the connectionsActive vector for the graph pruning stage of map building
	 *
	 * Only MapBitmap.createRoutes() makes these, and it throws them away once ladders are placed.
	 * The monsters navigate with a separate class of the same name, com.robotacid.ai.Node
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Node{
		
		// position in tiles
		public var x:int, y:int;
		// already reached by the spanning tree
		public var visited:Boolean;
		public var connections:Vector.<Node>;
		// connectionsActive[i] is true when connections[i] is part of the route that will be built
		public var connectionsActive:Vector.<Boolean>;
		// has a connection leading straight down, so it needs a ledge or ladder beneath it
		public var drop:Boolean;
		
		public function Node(x:int, y:int) {
			this.x = x;
			this.y = y;
			visited = false;
			connections = new Vector.<Node>();
			connectionsActive = new Vector.<Boolean>();
			drop = false;
		}
		
	}

}