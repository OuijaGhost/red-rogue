package com.robotacid.ui {
	import flash.display.Shape;
	import flash.display.Stage;
	import flash.events.Event;
	import flash.events.GameInputEvent;
	import flash.events.KeyboardEvent;
	import flash.system.Capabilities;
	import flash.ui.GameInput;
	import flash.ui.GameInputControl;
	import flash.ui.GameInputDevice;

	/**
	 * Game controller support.
	 *
	 * Controllers are read through flash.ui.GameInput (Flash Player 11.8 / AIR 3.7 and later)
	 * and turned into key presses: each control is bound to an index into Key.custom, and the
	 * key code currently assigned to that index is dispatched on the stage as a KeyboardEvent.
	 * The rest of the game (Key, Menu, Dialog, PlayerBrain) therefore needs no knowledge of
	 * controllers, and a controller always follows the player's own key bindings.
	 *
	 * Control ids differ between platforms and between controller drivers, so the bindings are
	 * a plain Object (control -> custom key index) that is saved with the settings and can be
	 * changed at run time with bind(). A control is a button id (eg: "BUTTON_4") or an axis id
	 * followed by the direction it is pushed in (eg: "AXIS_1+").
	 *
	 * The menu changes bindings by calling startCapture(), waiting for captured to be set to the
	 * next control the player presses, and then calling stopCapture().
	 */
	public class Gamepad {

		public static var initialized:Boolean = false;

		/* control (eg: "BUTTON_4", "AXIS_1+") -> index into Key.custom */
		public static var bindings:Object;

		/* true whilst the next control pressed is being captured instead of sent to the game */
		public static var capturing:Boolean = false;
		/* the control that was captured, null until there is one */
		public static var captured:String;
		/* capturing begins once everything has been let go of */
		private static var captureArmed:Boolean = false;
		/* nothing is sent to the game until everything has been let go of */
		private static var muted:Boolean = false;

		/* true whilst any bound control is held - lets menus tell controller input from typing */
		public static var anyDown:Boolean = false;
		/* id of the control that was pressed most recently, for binding menus and debugging */
		public static var lastControlId:String = "";

		public static const AXIS_THRESHOLD:Number = 0.5;
		public static const BUTTON_THRESHOLD:Number = 0.5;

		// indices into Key.custom - these mirror Game.UP_KEY etc. and Menu.HOT_KEY_OFFSET
		public static const UP:int = 0;
		public static const DOWN:int = 1;
		public static const LEFT:int = 2;
		public static const RIGHT:int = 3;
		public static const MENU:int = 4;
		public static const HOT_KEY:int = 5;

		private static var stage:Stage;
		private static var gameInput:GameInput;
		private static var devices:Vector.<GameInputDevice> = new Vector.<GameInputDevice>();
		private static var ticker:Shape;
		/* custom key index -> key code that was sent as a key down */
		private static var held:Object = {};
		/* control id -> true, controls that were down on the previous poll */
		private static var controlsDown:Object = {};

		public function Gamepad() {
		}

		/* Starts listening for controllers. Safe to call where GameInput is unavailable */
		public static function init(_stage:Stage, savedBindings:Object = null):void{
			if(initialized) return;
			initialized = true;
			stage = _stage;
			setDefaults();
			if(savedBindings){
				// settings saved before axes could be rebound have no axes in them
				var defaults:Object = bindings;
				var hasAxis:Boolean = false;
				var key:String;
				bindings = copy(savedBindings);
				for(key in bindings) if(key.indexOf("AXIS_") == 0) hasAxis = true;
				if(!hasAxis){
					for(key in defaults) if(key.indexOf("AXIS_") == 0) bindings[key] = defaults[key];
				}
			}

			if(!GameInput.isSupported) return;

			gameInput = new GameInput();
			gameInput.addEventListener(GameInputEvent.DEVICE_ADDED, deviceAdded);
			gameInput.addEventListener(GameInputEvent.DEVICE_REMOVED, deviceRemoved);
			gameInput.addEventListener(GameInputEvent.DEVICE_UNUSABLE, deviceRemoved);
			// controllers that were connected before the game started
			for(var i:int = 0; i < GameInput.numDevices; i++){
				addDevice(GameInput.getDeviceAt(i));
			}
			stage.addEventListener(Event.DEACTIVATE, release);
			// a Shape receives ENTER_FRAME without being on the display list
			ticker = new Shape();
			ticker.addEventListener(Event.ENTER_FRAME, poll);
		}

		/* Resets the bindings to the layout of a standard controller on this platform */
		public static function setDefaults():void{
			var platform:String = Capabilities.version.substr(0, 3);
			if(platform == "AND"){
				// Android reports its own key codes and motion axes
				bindings = {
					"AXIS_0-":LEFT, "AXIS_0+":RIGHT, "AXIS_1-":UP, "AXIS_1+":DOWN,
					"AXIS_15-":LEFT, "AXIS_15+":RIGHT, "AXIS_16-":UP, "AXIS_16+":DOWN,
					BUTTON_19:UP, BUTTON_20:DOWN, BUTTON_21:LEFT, BUTTON_22:RIGHT,
					BUTTON_96:MENU, BUTTON_108:MENU,
					BUTTON_97:HOT_KEY, BUTTON_99:HOT_KEY + 1, BUTTON_100:HOT_KEY + 2,
					BUTTON_102:HOT_KEY + 3, BUTTON_103:HOT_KEY + 4,
					BUTTON_104:HOT_KEY + 5, BUTTON_105:HOT_KEY + 6
				};
			} else {
				// desktop: the XInput layout
				bindings = {
					"AXIS_0-":LEFT, "AXIS_0+":RIGHT, "AXIS_1+":UP, "AXIS_1-":DOWN,
					BUTTON_16:UP, BUTTON_17:DOWN, BUTTON_18:LEFT, BUTTON_19:RIGHT,
					BUTTON_4:MENU, BUTTON_13:MENU,
					BUTTON_5:HOT_KEY, BUTTON_6:HOT_KEY + 1, BUTTON_7:HOT_KEY + 2,
					BUTTON_8:HOT_KEY + 3, BUTTON_9:HOT_KEY + 4,
					BUTTON_10:HOT_KEY + 5, BUTTON_11:HOT_KEY + 6
				};
			}
		}

		/* Binds a control to a custom key index, pass -1 to unbind it */
		public static function bind(controlId:String, index:int):void{
			if(index < 0) delete bindings[controlId];
			else bindings[controlId] = index;
		}

		/* True when a controller is connected */
		public static function get connected():Boolean{
			return devices.length > 0;
		}

		/* The controls bound to a custom key index, in a short form for menus: "b4 a1+" */
		public static function describe(index:int):String{
			var names:Array = [];
			for(var key:String in bindings){
				if(bindings[key] == index) names.push(shortName(key));
			}
			if(names.length == 0) return "nothing";
			names.sort();
			return names.join(" ");
		}

		/* "BUTTON_4" -> "b4", "AXIS_1+" -> "a1+" */
		public static function shortName(control:String):String{
			if(control.indexOf("BUTTON_") == 0) return "b" + control.substr(7);
			if(control.indexOf("AXIS_") == 0) return "a" + control.substr(5);
			return control.toLowerCase();
		}

		/* How many controls are bound to a custom key index */
		public static function countBound(index:int):int{
			var n:int = 0;
			for(var key:String in bindings) if(bindings[key] == index) n++;
			return n;
		}

		/* Stops sending controls to the game and waits for the player to press one - it is
		 * left in captured. Whatever is held when this is called has to be let go of first */
		public static function startCapture():void{
			capturing = true;
			captureArmed = false;
			captured = null;
		}

		/* Sends controls to the game again, once everything has been let go of */
		public static function stopCapture():void{
			capturing = false;
			captured = null;
			muted = true;
		}

		/* A copy of the bindings that is safe to store in the settings */
		public static function saveBindings():Object{
			return copy(bindings);
		}

		private static function copy(source:Object):Object{
			var target:Object = {};
			for(var key:String in source) target[key] = int(source[key]);
			return target;
		}

		private static function deviceAdded(e:GameInputEvent):void{
			addDevice(e.device);
		}

		private static function addDevice(device:GameInputDevice):void{
			if(!device || devices.indexOf(device) > -1) return;
			device.enabled = true;
			devices.push(device);
		}

		private static function deviceRemoved(e:GameInputEvent):void{
			var i:int = devices.indexOf(e.device);
			if(i > -1) devices.splice(i, 1);
		}

		/* Reads every controller and sends key events for whatever changed */
		private static function poll(e:Event = null):void{
			if(!Key.custom) return;
			var want:Object = {};
			var nowDown:Object = {};
			var i:int, j:int, control:GameInputControl, id:String, value:Number, device:GameInputDevice;
			var anyControl:Boolean = false, pressed:String = null;

			for(i = devices.length - 1; i > -1; i--){
				device = devices[i];
				try{
					if(!device.enabled) continue;
					for(j = 0; j < device.numControls; j++){
						control = device.getControlAt(j);
						id = control.id;
						value = control.value;
						if(id.indexOf("AXIS_") == 0){
							if(value < -AXIS_THRESHOLD) id += "-";
							else if(value > AXIS_THRESHOLD) id += "+";
							else continue;
						} else if(!(value > BUTTON_THRESHOLD)){
							continue;
						}
						anyControl = true;
						nowDown[id] = true;
						if(!controlsDown[id]){
							lastControlId = id;
							if(!pressed) pressed = id;
						}
						if(bindings[id] !== undefined) want[bindings[id]] = true;
					}
				} catch(error:Error){
					// the controller went away mid-read
					devices.splice(i, 1);
				}
			}
			controlsDown = nowDown;

			if(capturing){
				if(!anyControl) captureArmed = true;
				else if(captureArmed && !captured && pressed) captured = pressed;
				want = {};
			} else if(muted){
				if(anyControl) want = {};
				else muted = false;
			}

			// translate into key events
			var index:String, any:Boolean = false;
			for(index in held){
				if(!want[index]){
					send(KeyboardEvent.KEY_UP, held[index]);
					delete held[index];
				}
			}
			for(index in want){
				any = true;
				if(held[index] === undefined && int(index) < Key.custom.length){
					held[index] = Key.custom[int(index)];
					send(KeyboardEvent.KEY_DOWN, held[index]);
				}
			}
			anyDown = any;
		}

		private static function send(type:String, keyCode:uint):void{
			stage.dispatchEvent(new KeyboardEvent(type, true, false, 0, keyCode));
		}

		/* The Key class forgets its keys when the game loses focus - forget ours too so that
		 * anything still held is sent again when the game returns */
		private static function release(e:Event = null):void{
			held = {};
			controlsDown = {};
			anyDown = false;
			muted = false;
		}

	}

}
