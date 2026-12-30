package com.robotacid.ui {
	import flash.events.Event;
	import flash.events.IOErrorEvent;
	import flash.events.MouseEvent;
	import flash.net.FileFilter;
	import flash.net.FileReference;
	import flash.ui.Mouse;
	import flash.utils.ByteArray;
	import flash.utils.getDefinitionByName;
	/**
	 * Provides a wrapper for FileReference functionality
	 *
	 * Where save() puts a file depends on what runs the game:
	 *
	 * Adobe AIR (Windows, Android...): written straight to a "Red Rogue" folder, see writeNative().
	 * Ruffle started by a launcher (launch/redrogue.sh or .cmd): written as lines of text to the
	 *   player's output, which the launcher turns back into files, see send().
	 * Flash Player, or a browser: FileReference opens a file window. Flash Player only allows that
	 *   inside a key or mouse event, which is why the menus ask through a Dialog first.
	 *
	 * load() always opens a file window. One FileReference is shared, so do one thing at a time.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class FileManager{
		
		private static var fileReference:FileReference = new FileReference();
		
		public static var mouseHide:Boolean = false; // set to true to hide the mouse again after a file window
		// the name and contents of the last file loaded, null until then
		public static var name:String;
		public static var data:ByteArray;
		
		private static var _selectionCallback:Function;
		private static var _completionCallback:Function;
		private static var _errorCallback:Function;
		
		// file types to pass to load()
		public static const XML_FILTER:FileFilter = new FileFilter("XML", "*.xml");
		public static const PNG_FILTER:FileFilter = new FileFilter("Images", "*.png;");
		public static const JSON_FILTER:FileFilter = new FileFilter("JSON", "*.json;");
		public static const DAT_FILTER:FileFilter = new FileFilter("DAT", "*.dat;");
		
		/* Set by a launcher (-Pfiles=1) that collects files from the player's output and writes them to a
		 * folder next to the game, so nothing has to be picked in a file window */
		public static var sendToLauncher:Boolean = false;
		/* Called with the name of a file that was sent to the launcher or written under AIR */
		public static var sentCallback:Function;
		
		// what the launchers look for in the player's output, change it here and in launch/redrogue.* together
		public static const OUT_MARK:String = "REDROGUE-FILE ";
		// bytes in a line of output. A multiple of 3, so only the last line can need base64 padding
		private static const OUT_CHUNK:int = 30000;
		private static const B64:String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
		
		// result of the look up in "air", which is done once
		private static var airChecked:Boolean = false;
		private static var airFound:Boolean = false;
		
		/* True when the game runs under Adobe AIR, which can write files itself. The classes are looked
		 * up by name so the same game still builds for and runs in a Flash player, where they do not exist */
		public static function get air():Boolean{
			if(!airChecked){
				airChecked = true;
				try{
					airFound = Boolean(getDefinitionByName("flash.filesystem.File"));
				} catch(e:Error){}
			}
			return airFound;
		}
		
		/* True when files go to a folder without asking where */
		public static function get toFolder():Boolean{
			return sendToLauncher || air;
		}
		
		/* The folder those files go to, for the help text */
		public static function get folderName():String{
			return air ? "documents/red rogue" : "the files folder next to the game";
		}
		
		/* Under AIR: writes the file to "Red Rogue" in the Documents folder. A phone may not let an app
		 * write there, so the app's own storage is tried next */
		private static function writeNative(bytes:ByteArray, fileName:String):Boolean{
			var places:Array = ["documentsDirectory", "applicationStorageDirectory"];
			for(var i:int = 0; i < places.length; i++){
				try{
					var FileClass:Class = getDefinitionByName("flash.filesystem.File") as Class;
					// no types here, as a build for the Flash player does not know these classes
					var StreamClass:Class = getDefinitionByName("flash.filesystem.FileStream") as Class;
					var folder:* = FileClass[places[i]].resolvePath("Red Rogue");
					folder.createDirectory();
					var stream:* = new StreamClass();
					stream.open(folder.resolvePath(fileName), "write");
					stream.writeBytes(bytes);
					stream.close();
					return true;
				} catch(e:Error){}
			}
			return false;
		}
		
		/* Saves a file: to a folder when there is one (see toFolder), otherwise, or if that fails, via
		 * FileReference. "data" is a ByteArray or anything that can be written as a string.
		 * A file that goes to a folder has the date and time added to its name */
		public static function save(data:*, defaultFileName:String):void{
			if(toFolder && send(data, defaultFileName)) return;
fileReference.addEventListener(Event.SELECT, cancelFile);
			fileReference.addEventListener(Event.CANCEL, cancelFile);
			fileReference.save(data, defaultFileName);
		}
		
		/* Writes a file out as lines of text for the launcher to pick up: the name, then the contents
		 * in base64, a piece to a line. Returns false if the player gives no way to write a line.
		 * Under AIR the file is written directly instead, false means that failed */
		private static function send(data:*, defaultFileName:String):Boolean{
			// trace() writes a line to the player's output. It is fetched by name because build.sh compiles
			// with -omit-trace-statements, which leaves out ordinary trace calls
			var out:Function;
			if(!air){
				try{
					out = getDefinitionByName("trace") as Function;
				} catch(e:Error){}
				if(!Boolean(out)) return false;
			}

			var bytes:ByteArray;
			if(data is ByteArray) bytes = data as ByteArray;
			else {
				bytes = new ByteArray();
				bytes.writeUTFBytes(String(data));
			}
			// screenshot.png -> screenshot-20261224-101502.png, so files do not replace each other
			var d:Date = new Date();
			var stamp:String = "" + d.fullYear + two(d.month + 1) + two(d.date) + "-" + two(d.hours) + two(d.minutes) + two(d.seconds);
			var dot:int = defaultFileName.lastIndexOf(".");
			var fileName:String = dot > 0 ? defaultFileName.substr(0, dot) + "-" + stamp + defaultFileName.substr(dot) : defaultFileName + "-" + stamp;
			
			if(air){
				if(!writeNative(bytes, fileName)) return false;
			} else {
				// the launcher appends each line it decodes to the file of that name
				for(var i:int = 0; i < bytes.length; i += OUT_CHUNK){
					out(OUT_MARK + fileName + " " + base64(bytes, i, Math.min(OUT_CHUNK, bytes.length - i)));
				}
			}
if(Boolean(sentCallback)) sentCallback(fileName);
			return true;
		}
		
		/* A number as at least two digits */
		private static function two(n:int):String{
			return n < 10 ? "0" + n : "" + n;
		}
		
		/* Encodes "length" bytes from "start" as base64, with padding if the length is not a multiple of 3 */
		private static function base64(bytes:ByteArray, start:int, length:int):String{
			var parts:Array = [];
			var end:int = start + length;
			var a:int, b:int, c:int;
			for(var i:int = start; i < end; i += 3){
				a = bytes[i];
				b = i + 1 < end ? bytes[i + 1] : 0;
				c = i + 2 < end ? bytes[i + 2] : 0;
				parts.push(
					B64.charAt(a >> 2) + B64.charAt(((a & 3) << 4) | (b >> 4)) +
					(i + 1 < end ? B64.charAt(((b & 15) << 2) | (c >> 6)) : "=") +
					(i + 2 < end ? B64.charAt(c & 63) : "=")
				);
			}
			return parts.join("");
		}
		
		/* Loads a file via FileReference
		 *
		 * The result is put into the "data" property of this class before completionCallBack is called.
		 * selectionCallback is called when a file has been picked and is about to be read, errorCallback
		 * when reading fails. None of them is called if the player cancels */
		public static function load(completionCallBack:Function, selectionCallback:Function = null, fileFilters:Array = null, errorCallback:Function = null):void{
			data = null;
			name = null;
			_selectionCallback = selectionCallback;
			_completionCallback = completionCallBack;
			_errorCallback = errorCallback;
			fileReference.addEventListener(Event.SELECT, fileSelected);
			fileReference.addEventListener(Event.CANCEL, cancelFile);
			fileReference.browse(fileFilters);
		}
		
		/* FileReference events
		 *
		 * a file was picked: read it */
		private static function fileSelected(e:Event):void{
			// fileReference makes the mouse reappear if hidden
			if(mouseHide) Mouse.hide();
			try{
				name = fileReference.name;
			}catch(e:Error){
				name = null;
			}
			if(Boolean(_selectionCallback)) _selectionCallback();
			fileReference.removeEventListener(Event.SELECT, fileSelected);
			fileReference.removeEventListener(Event.CANCEL, cancelFile);
			fileReference.addEventListener(IOErrorEvent.IO_ERROR, ioError);
			fileReference.addEventListener(Event.COMPLETE, loadComplete);
			fileReference.load();
		}
		/* The file window was cancelled, or, for save(), a place was picked */
		private static function cancelFile(e:Event):void{
			// fileReference makes the mouse reappear if hidden
			if(mouseHide) Mouse.hide();
			fileReference.removeEventListener(Event.SELECT, fileSelected);
			fileReference.removeEventListener(Event.CANCEL, cancelFile);
		}
		/* The file has been read */
		private static function loadComplete(e:Event):void{
			fileReference.removeEventListener(Event.COMPLETE, loadComplete);
			data = fileReference.data;
			if(Boolean(_completionCallback)) _completionCallback();
		}
		/* The file could not be read */
		private static function ioError(e:IOErrorEvent):void{
			trace(e.toString());
			fileReference.removeEventListener(Event.COMPLETE, loadComplete);
			fileReference.removeEventListener(IOErrorEvent.IO_ERROR, ioError);
			if(Boolean(_errorCallback)) _errorCallback();
			
		}
		
	}

}