package com.robotacid.ui.menu {
	import com.robotacid.gfx.BlitRect;
	import com.robotacid.gfx.CaptureBitmap;
	import com.robotacid.gfx.DebrisFX;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.Gamepad;
	import com.robotacid.ui.Key;
	import com.robotacid.ui.TextBox;
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.DisplayObjectContainer;
	import flash.display.MovieClip;
	import flash.display.Shape;
	import flash.display.Sprite;
	import flash.events.Event;
	import flash.geom.ColorTransform;
	import flash.geom.Matrix;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	import flash.text.TextLineMetrics;
	import flash.ui.Keyboard;
	
	/**
	 * This is a key based menu system, designed to allow the player to maintain
	 * preferences and player inventory / skills from one place. The ability to
	 * modify key inputs and setting up of "hot keys" that activate user defined
	 * menu options has been implemented.
	 *
	 * To use: Define MenuLists and MenuOptions. MenuOptions can be pointers to MenuLists
	 * or when they are not, an attempt to traverse right from them will fire an event.
	 *
	 * There are two methods to override:
	 *
	 * executeSelection: The user has traversed right until they have reached a MenuOption that does
	 * not point to a MenuList. Steping right from that option fires the execute method.
	 * Listening to this event gives the programmer the opportunity to examine the "branch"
	 * property of the Menu and see what the user selected. An appropriate method can then
	 * be called.
	 *
	 * changeSelection: Every time the menu is moved, change is called. The programmer may want to
	 * emit a noise for this, or deactivate/reactivate options based on where the user has
	 * walked to. The "set hot key" options lead back to the trunk so that a path can be recorded;
	 * MenuOption.recordable = false is what keeps such a walk from going round for ever.
	 *
	 * These "events" are plain method calls on the subclass, no flash Event is dispatched.
	 *
	 * The subclasses are GameMenu, TitleMenu, DeathMenu and PlayerConsumedMenu. MenuCarousel puts
	 * one of them on screen at a time and Game calls main() on that one every frame, even while it
	 * is hidden, because hot keys have to work without the menu open.
	 *
	 * Panes: three TextBoxes sit side by side in textHolder. previousTextBox (left) is the list we
	 * came from, currentTextBox (middle) the list we are in, and nextTextBox (right) a preview of
	 * the list the highlighted option leads to. The selection window never moves: each TextBox is
	 * shifted up by its list's selection so that the selected line lies inside the window. When the
	 * next or current list is a MenuInfo, infoTextBox is shown instead.
	 *
	 * Moving: a move changes the lists at once (select, stepRight, stepLeft) and redraws every box
	 * at its final position. The animate methods then put the boxes back where they were, and main()
	 * slides them home over moveReset frames. "capture" holds a picture of the pane that the redraw
	 * replaced, so that it can fade out.
	 *
	 * Every MenuList remembers its own selection, so a list shared by two menus or reached by two
	 * paths also shares its highlighted line.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class Menu extends Sprite{
		
		public static var game:Game;
		
		// gfx
		public var carousel:MenuCarousel; // set by MenuCarousel.addMenu(), activate() adds this menu to it
		public var textHolder:Sprite; // holds the panes, its y is the line the selection sits on
		public var help:TextBox; // strip along the top showing MenuOption.help
		// the fixed frame around the selected line, and the lines that fade out to either side of it
		public var selectionWindow:Bitmap;
		public var selectionWindowTaperPrevious:Bitmap;
		public var selectionWindowTaperNext:Bitmap;
		public var previousTextBox:TextBox;
		public var currentTextBox:TextBox;
		public var nextTextBox:TextBox;
		public var infoTextBox:TextBox;
		// picture of a pane (or of the whole menu, on execution) that is on its way out
		public var capture:CaptureBitmap;
		// picture of the chosen line, held still while the captured menu slides away from around it
		public var selectionCopyBitmap:Bitmap;
		public var selectText:TextBox; // "select" prompt, faded in when a step right would execute the option
		
		public var selection:int; // index in currentMenuList, a copy of currentMenuList.selection
		public var hideChangeSelection:Boolean; // true stops select() from calling changeSelection()
		
		// the lists walked through to get here: [0] is the trunk, the last is currentMenuList. The option
		// taken from each one is its options[selection]
		public var branch:Vector.<MenuList>;
		public var branchStringCurrentOption:String;
		public var branchStringHistory:String;
		public var branchStringSeparator:String = "/";
		
		// one per hot key, null when nothing is bound. Entry i belongs to Key.custom[HOT_KEY_OFFSET + i]
		public var hotKeyMaps:Vector.<HotKeyMap>;
		public var hotKeyMapRecord:HotKeyMap; // not null whilst a hot key is being recorded
		// made by the init...MenuOption() methods, which only GameMenu calls. They are null elsewhere
		public var changeKeysOption:MenuOption;
		public var hotKeyOption:MenuOption;
		public var inputOption:MenuOption; // not used
		
		// contents of the three panes. previous is null at the trunk, next is null on an option that executes
		public var previousMenuList:MenuList;
		public var currentMenuList:MenuList;
		public var nextMenuList:MenuList;
		
		// one line lists that wait for a key / controller button instead of offering a choice. main() watches
		// for them. They are static so that TitleMenu can use the controller list that GameMenu made
		public static var keyChanger:MenuList;
		public static var padChanger:MenuList;
		public var controllerOption:MenuOption;
		public static var padDefaultsOption:MenuOption;
		private var padListening:Boolean; // true whilst Gamepad is capturing a control for padChanger
		
		// display area that the menu takes up
		public var _width:Number;
		public var _height:Number;
		
		public var maskShape:Shape;
		
		// animation and key states - move delay is consistent through all menus
		// keyLock: ignore all input until every key and the mouse have been let go of
		// moveDelay: frames taken by one move, a user setting (1 to 5)
		public var keyLock:Boolean;
		public static var moveDelay:int = 4;
		
		// Direction values are the bit flags UP, RIGHT, DOWN and LEFT.
		// dirStack is a queue of moves waiting for the current animation, dir is the move being animated
		// (0 when at rest), moveCount the frames it has left and moveReset the frames a move takes, which
		// shrinks from moveDelay towards 1 whilst a direction is held down
		private var dirStack:Vector.<int>;
		private var dir:int;
		private var moveCount:int;
		private var moveReset:int;
		// change per frame of the animation: vx, vy in pixels, the rest in alpha
		private var vx:Number;
		private var vy:Number;
		private var previousAlphaStep:Number;
		private var currentAlphaStep:Number;
		private var nextAlphaStep:Number;
		private var captureAlphaStep:Number;
		// change per frame of the opening animation, see activate()
		private var helpVy:Number;
		private var alphaStep:Number;
		private var keysDown:int; // directions held this frame
		private var hotKeyDown:Vector.<Boolean>; // per hot key, stops a held key from firing again
		private var keysLocked:int; // directions that have moved the menu and are still held
		private var keysHeldCount:int; // frames until a held direction starts to repeat
		private var stackCount:int; // not used
		private var movementMovieClips:Vector.<MovieClip>;
		private var movementGuideCount:int; // frames at rest until the movement arrows appear
		private var animatingSelection:Boolean; // first half of the execution animation, see animateRight()
		private var notVistitedColFrame:int; // index into NOT_VISITED_COLS
		private var inputKeyPressed:Boolean; // a key is held in a MenuInputList, so it types once only
		
		// sizes are in pixels, delays in frames
		public static const LIST_WIDTH:Number = 100;
		public static const LINE_SPACING:Number = 11;
		public static const SELECTION_WINDOW_TAPER_WIDTH:Number = 50;
		public static const INFO_TEXT_BOX_WIDTH:Number = 110;
		public static const SIDE_ALPHAS:Number = 0.7;
		public static const SELECTION_WINDOW_COL:uint = 0xFFEEEEEE;
		public static const KEYS_HELD_DELAY:int = 5;
		public static const MOVEMENT_GUIDE_DELAY:int = 30;
		public static const DISABLED_COL:ColorTransform = new ColorTransform(1, 1, 1, 1, -100, -100, -100);
		public static const BACKGROUND_COL:uint = 0x66111111;
		public static const BORDER_COL:uint = 0xFF999999;
		
		// one pulse of brightness, a frame per entry, for options with visited == false
		public static var NOT_VISITED_COLS:Vector.<ColorTransform>;
		
		// game key properties - indices into Key.custom, the same as Game.UP_KEY etc.
		public static const UP_KEY:int = 0;
		public static const DOWN_KEY:int = 1;
		public static const LEFT_KEY:int = 2;
		public static const RIGHT_KEY:int = 3;
		public static const MENU_KEY:int = 4;
		
		// infoTextBox states (not used)
		public static const HIDDEN:int = 0;
		public static const PREVIEW:int = 1;
		public static const EXPANDED:int = 2;
		
		// index in Key.custom of the first hot key
		public static const HOT_KEY_OFFSET:int = 5;
		
		// directions as bit flags. The values match Collider.UP etc. because Game.getMouseSwipe() returns those
		public static const UP:int = 1;
		public static const RIGHT:int = 2;
		public static const DOWN:int = 4;
		public static const LEFT:int = 8;
		
		// indices into movementMovieClips
		public static const UP_MOVE:int = 0;
		public static const RIGHT_MOVE:int = 1;
		public static const DOWN_MOVE:int = 2;
		public static const LEFT_MOVE:int = 3;
		
		/* width and height are the visible area in pixels, the menu is masked to it. Subclasses usually
		 * build their lists after super() and call setTrunk() themselves. Key.hotKeyTotal must be set first */
		public function Menu(width:Number, height:Number, trunk:MenuList = null):void{
			_width = width;
			_height = height;
			
			var i:int;
			dirStack = new Vector.<int>();
			dir = 0;
			vx = vy = 0;
			moveCount = 0;
			moveReset = moveDelay;
			keysHeldCount = KEYS_HELD_DELAY;
			movementGuideCount = MOVEMENT_GUIDE_DELAY;
			hideChangeSelection = false;
			animatingSelection = false;
			
			// initialise NOT_VISITED_COLS
			initNotVisitedCols();
			
			// initialise the branch recorders - these will help examine the history of
			// menu usage
			branch = new Vector.<MenuList>();
			hotKeyMaps = new Vector.<HotKeyMap>();
			hotKeyDown = new Vector.<Boolean>();
			for(i = 0; i < Key.hotKeyTotal; i++){
				hotKeyMaps.push(null);
				hotKeyDown[i] = false;
			}
			
			// create a mask to contain the menu
			maskShape = new Shape();
			addChild(maskShape);
			maskShape.graphics.beginFill(0xFF0000);
			maskShape.graphics.drawRect(0, 0, _width, _height);
			maskShape.graphics.endFill();
			mask = maskShape;
			
			var helpWidth:Number = Game.WIDTH - Game.buttonSpace;
			help = new TextBox(helpWidth, 36, BACKGROUND_COL, BORDER_COL);
			
			// create TextBoxes to render the current state of the menu
			textHolder = new Sprite();
			addChild(textHolder);
			// centre the middle pane. Vertically it is centred in what is left below the help strip,
			// which takes up about three lines
			textHolder.x = (-LIST_WIDTH * 0.5 + _width * 0.5) >> 0;
			textHolder.y = ((LINE_SPACING * 3) + (_height - (LINE_SPACING * 3)) * 0.5 - LINE_SPACING * 0.5) >> 0;
			
			// the heights are placeholders, renderMenu() resizes each box to its list
			previousTextBox = new TextBox(LIST_WIDTH, 1 + LINE_SPACING + TextBox.BORDER_ALLOWANCE * 2, BACKGROUND_COL, BORDER_COL);
			previousTextBox.alpha = 0.7;
			previousTextBox.wordWrap = false;
			previousTextBox.marquee = true;
			currentTextBox = new TextBox(LIST_WIDTH, 1 + LINE_SPACING + TextBox.BORDER_ALLOWANCE * 2, BACKGROUND_COL, BORDER_COL);
			currentTextBox.wordWrap = false;
			currentTextBox.marquee = true;
			nextTextBox = new TextBox(LIST_WIDTH, 1 + LINE_SPACING + TextBox.BORDER_ALLOWANCE * 2, BACKGROUND_COL, BORDER_COL);
			nextTextBox.alpha = 0.7;
			nextTextBox.wordWrap = false;
			nextTextBox.marquee = true;
			infoTextBox = new TextBox(INFO_TEXT_BOX_WIDTH, 169, BACKGROUND_COL, BORDER_COL);
			infoTextBox.wordWrap = false;
			infoTextBox.marquee = true;
			infoTextBox.visible = false;
			capture = new CaptureBitmap();
			capture.visible = false;
			
			previousTextBox.x = -LIST_WIDTH;
			nextTextBox.x = LIST_WIDTH;
			infoTextBox.x = LIST_WIDTH;
			infoTextBox.y = -77;
			
			textHolder.addChild(previousTextBox);
			textHolder.addChild(currentTextBox);
			textHolder.addChild(nextTextBox);
			textHolder.addChild(infoTextBox);
			textHolder.addChild(capture);
			
			previousTextBox.visible = false;
			nextTextBox.visible = false;
			
			// the selection window shows what option we are currently on
			selectionWindow = new Bitmap(new BitmapData(LIST_WIDTH, LINE_SPACING));
			selectionCopyBitmap = new Bitmap(selectionWindow.bitmapData.clone());
			selectionCopyBitmap.visible = false;
			selectionWindow.x = -selectionWindow.width * 0.5 + _width * 0.5;
			selectionWindow.y = 1 + ((LINE_SPACING * 3) + (_height - (LINE_SPACING * 3)) * 0.5 - LINE_SPACING * 0.5 - TextBox.BORDER_ALLOWANCE) >> 0;
			selectionCopyBitmap.x = selectionWindow.x;
			selectionCopyBitmap.y = selectionWindow.y;
			selectionWindowTaperNext = new Bitmap(new BitmapData(SELECTION_WINDOW_TAPER_WIDTH, LINE_SPACING, true, 0x0));
			selectionWindowTaperNext.x = selectionWindow.x + selectionWindow.width;
			selectionWindowTaperNext.y = selectionWindow.y;
			selectionWindowTaperPrevious = new Bitmap(new BitmapData(SELECTION_WINDOW_TAPER_WIDTH, LINE_SPACING, true, 0x0));
			selectionWindowTaperPrevious.x = selectionWindow.x - selectionWindowTaperPrevious.width;
			selectionWindowTaperPrevious.y = selectionWindow.y;
			drawSelectionWindow();
			addChild(selectionCopyBitmap);
			addChild(selectionWindow);
			addChild(selectionWindowTaperNext);
			addChild(selectionWindowTaperPrevious);
			
			// selection prompt
			selectText = new TextBox(LIST_WIDTH, 1 + LINE_SPACING + TextBox.BORDER_ALLOWANCE * 2, 0x0, 0x0);
			selectText.text = "select";
			selectText.x = textHolder.x + nextTextBox.x;
			selectText.y = -(TextBox.BORDER_ALLOWANCE + 1) + textHolder.y + nextTextBox.y;
			selectText.alpha = 0;
			addChild(selectText);
			// movement arrows illustate where we can progress on the menu
			movementMovieClips = new Vector.<MovieClip>(4, true);
			for(i = 0; i < movementMovieClips.length; i++){
				movementMovieClips[i] = new MenuArrowMC();
				addChild(movementMovieClips[i]);
				movementMovieClips[i].visible = false;
			}
			movementMovieClips[UP_MOVE].x = (selectionWindow.x + selectionWindow.width * 0.5) >> 0;
			movementMovieClips[UP_MOVE].y = selectionWindow.y;
			movementMovieClips[RIGHT_MOVE].x = selectionWindow.x + selectionWindow.width;
			movementMovieClips[RIGHT_MOVE].y = (selectionWindow.y + selectionWindow.height * 0.5) >> 0;
			movementMovieClips[RIGHT_MOVE].rotation = 90;
			movementMovieClips[DOWN_MOVE].x = 1 + (selectionWindow.x + selectionWindow.width * 0.5) >> 0;
			movementMovieClips[DOWN_MOVE].y = selectionWindow.y + selectionWindow.height;
			movementMovieClips[DOWN_MOVE].rotation = 180;
			movementMovieClips[LEFT_MOVE].x = selectionWindow.x;
			movementMovieClips[LEFT_MOVE].y = 1 + (selectionWindow.y + selectionWindow.height * 0.5) >> 0;
			movementMovieClips[LEFT_MOVE].rotation = -90;
			
			addChild(help);
			
			if(trunk) setTrunk(trunk);
		}
		
		/* Lays the menu out again for a view of a different width */
		public function setWidth(width:Number):void{
			if(width == _width) return;
			_width = width;
			maskShape.graphics.clear();
			maskShape.graphics.beginFill(0xFF0000);
			maskShape.graphics.drawRect(0, 0, _width, _height);
			maskShape.graphics.endFill();
			help.setSize(Game.WIDTH - Game.buttonSpace, 36);
			textHolder.x = (-LIST_WIDTH * 0.5 + _width * 0.5) >> 0;
			selectionWindow.x = -selectionWindow.width * 0.5 + _width * 0.5;
			selectionCopyBitmap.x = selectionWindow.x;
			selectionWindowTaperNext.x = selectionWindow.x + selectionWindow.width;
			selectionWindowTaperPrevious.x = selectionWindow.x - selectionWindowTaperPrevious.width;
			selectText.x = textHolder.x + nextTextBox.x;
			movementMovieClips[UP_MOVE].x = (selectionWindow.x + selectionWindow.width * 0.5) >> 0;
			movementMovieClips[RIGHT_MOVE].x = selectionWindow.x + selectionWindow.width;
			movementMovieClips[DOWN_MOVE].x = 1 + (selectionWindow.x + selectionWindow.width * 0.5) >> 0;
			movementMovieClips[LEFT_MOVE].x = selectionWindow.x;
		}

		/* Overridden to perform actions the menu selects */
		public function executeSelection():void{
			
		}
		
		/* Overridden to change states of options as selections change */
		public function changeSelection():void{
			if(currentMenuList.options.length == 0) return;
			var option:MenuOption = currentMenuList.options[selection];
			if(parent && option.help){
				help.text = option.help;
			}
		}
		
		/* The trunk is MenuList 0. All options and lists branch outwards like a tree
		 * from this list. Calling this method also moves the menu to the trunk and
		 * renders the current state
		 */
		public function setTrunk(menuList:MenuList):void{
			currentMenuList = menuList;
			previousMenuList = null;
			branch = new Vector.<MenuList>();
			branch.push(menuList);
			branchStringHistory = "";
			moveReset = moveDelay;
			keysHeldCount = KEYS_HELD_DELAY;
			keyLock = true;
			update();
		}
		
		/* Returns a string representation of the current menu history.
		 * Use this to debug the menu and to quickly identify traversed menu paths
		 */
		public function branchString():String{
			return branchStringHistory + (branchStringHistory.length > 0 ? branchStringSeparator : "") + branchStringCurrentOption;
		}
		
		/* Sets the current MenuList selection, re-renders the menu and calls
		 * changeSelection()
		 */
		public function select(n:int):void{
			selection = n;
			currentMenuList.selection = n;
			if(currentMenuList.options.length){
				branchStringCurrentOption = currentMenuList.options[n].name;
				if(currentMenuList.options[n].target){
					nextMenuList = currentMenuList.options[n].target;
				} else {
					nextMenuList = null;
				}
			} else {
				nextMenuList = null;
			}
			if(parent) renderMenu();
			if(!hideChangeSelection) changeSelection();
		}
		
		/* Either walks forward to the MenuList pointed to by the current option
		 * or when there is no MenuList pointed to, fires the executeSelection method and
		 * jumps the menu back to the trunk.
		 */
		public function stepRight():void{
			if(
				!(nextMenuList && !nextMenuList.accessible) && (
					(hotKeyMapRecord && currentMenuList.options[selection].recordable) ||
					(!hotKeyMapRecord && currentMenuList.options[selection].active)
				)
			){
				// walk forward
				if(nextMenuList){
					// recording?
					if(hotKeyMapRecord){
						hotKeyMapRecord.push(currentMenuList.options[currentMenuList.selection], currentMenuList.selection);
					}
					
					// hot key? initialise a HotKeyMap
					if(currentMenuList.options[currentMenuList.selection].hotKeyOption){
						hotKeyMapRecord = new HotKeyMap(currentMenuList.selection, this);
						hotKeyMapRecord.init();
					}
					
					branchStringHistory += (branchStringHistory.length > 0 ? branchStringSeparator : "") + currentMenuList.options[selection].name;
					
					branch.push(nextMenuList);
					
					previousMenuList = currentMenuList;
					currentMenuList = nextMenuList;
					// the key that brought us here is still down and must not be taken as the answer
					if(currentMenuList == keyChanger || currentMenuList == padChanger) keyLock = true;
					if(currentMenuList is MenuInputList) (currentMenuList as MenuInputList).begin();
					update();
					
				// nothing to walk forward to - call the executeSelection
				} else {
					dirStack.length = 0;
					// if the Menu is recording a path for a hot key, then we store that
					// hot key here:
					if(hotKeyMapRecord){
						hotKeyMapRecord.push(currentMenuList.options[currentMenuList.selection], currentMenuList.selection);
						hotKeyMaps[hotKeyMapRecord.key] = hotKeyMapRecord;
						hotKeyMapRecord = null;
						// the recording is over, return to the trunk by foot without calling changeSelection()
						hideChangeSelection = true;
						while(branch.length > 1) stepLeft();
						hideChangeSelection = false;
					} else {
						// handled here because this option is offered by both GameMenu and TitleMenu
						if(currentMenuList.options[currentMenuList.selection] == padDefaultsOption){
							Gamepad.setDefaults();
							if(game.console) game.console.print("controller set to defaults");
							update();
						} else {
							executeSelection();
						}
						
						// the option decides where the menu goes afterwards, see MenuOption.selectionStep
						var selectionStep:int = currentMenuList.options[currentMenuList.selection].selectionStep;
						if(selectionStep == MenuOption.TRUNK) setTrunk(branch[0]);
						else {
							if(selectionStep == MenuOption.EXIT_MENU){
								setTrunk(branch[0]);
								// pauseGame() is a toggle, here it closes the menu and resumes the game
								if(Game.game.state == Game.MENU){
									Game.game.pauseGame();
								}
							} else {
								// inspect the branch list for empty menu lists that will crash the walk back
								// upon finding one we drop out to the root menu
								for(var i:int = branch.length - 1; i > -1; i--){
									if(branch[i].options.length == 0){
										setTrunk(branch[0]);
										return;
									}
								}
								// the step back and forth shakes out select events and updates the labels
								while(selectionStep--){
									stepLeft();
								}
								stepRight();
							}
						}
					}
				}
			}
		}
		
		/* Walk back to the previous MenuList. MenuLists and MenuOptions have no memory
		 * of their forebears, so the branch history and previousMenuList is used
		 */
		public function stepLeft():void{
			// at the trunk there is nowhere to go, and nothing happens
			if(previousMenuList){
				// are we recording?
				if(hotKeyMapRecord){
					hotKeyMapRecord.pop();
					// stepped back out of the list the recording started from: cancel the recording
					if(hotKeyMapRecord.length < 0){
						hotKeyMapRecord = null;
					}
				}
				branch.pop();
				if(branch.length > 1){
					branchStringHistory = branchStringHistory.substr(0, branchStringHistory.lastIndexOf(branchStringSeparator));
				} else {
					branchStringHistory = "";
				}
				nextMenuList = currentMenuList;
				currentMenuList = previousMenuList;
				previousMenuList = branch.length > 1 ? branch[branch.length - 2] : null;
				
				update();
			}
		}
		
		/* This renders the current menu state, though it is better to use select()
		 * as it will also update the branchString property and update
		 * what MenuList leads from the currently selected MenuOption.
		 */
		public function renderMenu():void{
			currentTextBox.visible = true;
			selectionWindow.visible = true;
			if(previousMenuList){
				previousTextBox.setSize(LIST_WIDTH, LINE_SPACING * previousMenuList.options.length + TextBox.BORDER_ALLOWANCE);
				previousTextBox.text = previousMenuList.optionsToString("\n", HotKeyMap.getOptionsHotKeyed(previousMenuList, hotKeyMaps));
				previousTextBox.y = -previousMenuList.selection * LINE_SPACING - TextBox.BORDER_ALLOWANCE;
				setLineCols(previousMenuList, previousTextBox);
				previousTextBox.visible = true;
				selectionWindowTaperPrevious.visible = true;
			} else {
				previousTextBox.visible = false;
				selectionWindowTaperPrevious.visible = false;
			}
			// these lists show a prompt when stepped into, and the present binding when previewed (below)
			if(currentMenuList){
				if(currentMenuList == keyChanger){
					keyChanger.options[0].name = "press a key";
				} else if(currentMenuList == padChanger){
					padChanger.options[0].name = Gamepad.connected ? "press a button" : "no controller";
				}
				currentTextBox.setSize(LIST_WIDTH, LINE_SPACING * currentMenuList.options.length + TextBox.BORDER_ALLOWANCE);
				currentTextBox.text = currentMenuList.optionsToString("\n", HotKeyMap.getOptionsHotKeyed(currentMenuList, hotKeyMaps));
				currentTextBox.y = -currentMenuList.selection * LINE_SPACING - TextBox.BORDER_ALLOWANCE;
				setLineCols(currentMenuList, currentTextBox);
			}
			if(currentMenuList.options.length == 0){
				// assuming this is a MenuInfo being expanded
				if(currentMenuList is MenuInfo){
					(currentMenuList as MenuInfo).renderCallback();
					infoTextBox.visible = true;
					selectionWindowTaperNext.visible = false;
					nextTextBox.visible = false;
					currentTextBox.visible = false;
					selectionWindow.visible = false;
				}
				
			// an inactive option does not get a preview of its list
			} else if(currentMenuList.options[selection].active && nextMenuList){
				if(nextMenuList is MenuInfo){
					(nextMenuList as MenuInfo).renderCallback();
					infoTextBox.visible = true;
					selectionWindowTaperNext.visible = false;
					nextTextBox.visible = false;
				} else {
					if(nextMenuList == keyChanger){
						keyChanger.options[0].name = Key.keyString(Key.custom[selection]);
					} else if(nextMenuList == padChanger){
						padChanger.options[0].name = Gamepad.describe(selection);
					}
					nextTextBox.setSize(LIST_WIDTH, LINE_SPACING * nextMenuList.options.length + TextBox.BORDER_ALLOWANCE);
					nextTextBox.text = nextMenuList.optionsToString("\n", HotKeyMap.getOptionsHotKeyed(nextMenuList, hotKeyMaps));
					nextTextBox.y = -nextMenuList.selection * LINE_SPACING - TextBox.BORDER_ALLOWANCE;
					setLineCols(nextMenuList, nextTextBox);
					nextTextBox.visible = true;
					selectionWindowTaperNext.visible = true;
					infoTextBox.visible = false;
				}
			} else {
				infoTextBox.visible = false;
				nextTextBox.visible = false;
				selectionWindowTaperNext.visible = false;
			}
		}
		
		/* Updates the rendering of coloured MenuOptions (disabled and not-visited) */
		public function setLineCols(menuList:MenuList, textBox:TextBox):void{
			var menuOption:MenuOption;
			for(var i:int = 0; i < menuList.options.length; i++){
				menuOption = menuList.options[i];
				// disabled
				if(
					!(
						(hotKeyMapRecord && menuOption.recordable) ||
						(!hotKeyMapRecord && menuOption.active)
					)
				) textBox.setLineCol(i, DISABLED_COL);
				// not visited
				if(!menuOption.visited){
					textBox.setLineCol(i, NOT_VISITED_COLS[notVistitedColFrame]);
				}
			}
		}
		
		/* Moves the selection up a line and sets up the slide. The preview pane changes to another list,
		 * so the old one is captured and cross-faded with the new. There must be a line above.
		 * This and the other three animate methods are only called from main() */
		private function animateUp():void{
			//if((dir & UP) && moveReset > 2) moveReset--;
			
			// capture the next menu
			capture.capture(nextTextBox);
			capture.visible = nextTextBox.visible;
			capture.alpha = nextTextBox.alpha;
			nextTextBox.alpha = 0;
			infoTextBox.alpha = 0;
			nextAlphaStep = SIDE_ALPHAS / moveReset;
			captureAlphaStep = -SIDE_ALPHAS / moveReset;
			
			// select() draws the list at its destination, so note where it was, work out the speed from the
			// difference and put it back
			var currentY:Number = currentTextBox.y;
			select(selection - 1);
			vy = (currentTextBox.y - currentY) / moveReset;
			currentTextBox.y = currentY;
			
			SoundManager.playSound("step");
			
			dir |= UP;
			dir &= ~DOWN;
		}
		
		/* As animateUp(), but down a line */
		private function animateDown():void{
			//if((dir & DOWN) && moveReset > 2) moveReset--;
			
			// capture the next menu
			capture.capture(nextTextBox);
			capture.visible = nextTextBox.visible;
			capture.alpha = nextTextBox.alpha;
			nextTextBox.alpha = 0;
			infoTextBox.alpha = 0;
			nextAlphaStep = SIDE_ALPHAS / moveReset;
			captureAlphaStep = -SIDE_ALPHAS / moveReset;
			
			var currentY:Number = currentTextBox.y;
			select(selection + 1);
			vy = (currentTextBox.y - currentY) / moveReset;
			currentTextBox.y = currentY;
			
			SoundManager.playSound("step");
			
			dir |= DOWN;
			dir &= ~UP;
		}
		
		/* Steps into the next list, or executes the option when there is no next list.
		 *
		 * Stepping in: the lists move along one pane, the boxes are redrawn and then pushed a pane to the
		 * right, from where main() slides them back.
		 *
		 * Executing: the action is carried out here, before anything is seen to move. The animation then
		 * runs in two halves of moveDelay * 3 frames: the captured menu slides left and fades out around the
		 * chosen line (animatingSelection), and the menu fades in at wherever it ended up */
		private function animateRight():void{
			if(nextMenuList){
				if(nextMenuList.accessible){
					// capture the previous menu
					capture.capture(previousTextBox);
					capture.visible = previousTextBox.visible;
					capture.alpha = previousTextBox.alpha;
					stepRight();
					
					previousTextBox.x += LIST_WIDTH;
					currentTextBox.x += LIST_WIDTH;
					nextTextBox.x += LIST_WIDTH;
					// stepRight() has moved everything along, this is now the list after the one stepped into
					if(nextMenuList){
						infoTextBox.x += LIST_WIDTH;
						infoTextBox.alpha = 0;
					}
					previousTextBox.alpha = 1;
					currentTextBox.alpha = SIDE_ALPHAS;
					nextTextBox.alpha = 0;
					
					previousAlphaStep = (SIDE_ALPHAS - 1.0) / moveReset;
					currentAlphaStep = (1.0 - SIDE_ALPHAS) / moveReset;
					nextAlphaStep = 1.0 / moveReset;
					captureAlphaStep = -SIDE_ALPHAS / moveReset;
					vx = -LIST_WIDTH / moveReset;
			
					SoundManager.playSound("miss", 0.2);
				}
				
			// initialise and launch menu selection animation
			} else {
				// capture an image of the current menu state
				capture.capture(textHolder, new Matrix(1, 0, 0, 1, textHolder.x, textHolder.y), _width, _height);
				capture.x = -textHolder.x;
				capture.y = -textHolder.y;
				capture.alpha = 1;
				capture.visible = true;
				
				// copy, brighten, then erase the text of the selected item
				var selectionWindowRect:Rectangle = new Rectangle(selectionWindow.x, selectionWindow.y, selectionWindow.width, selectionWindow.height);
				selectionCopyBitmap.bitmapData.copyPixels(capture.bitmapData, selectionWindowRect, new Point());
				capture.bitmapData.fillRect(selectionWindowRect, 0x0);
				selectionCopyBitmap.visible = true;
				
				stepRight();
				// hide the advanced menu
				previousTextBox.alpha = 0;
				currentTextBox.alpha = 0;
				nextTextBox.alpha = 0;
			
				// main() copies moveReset to moveCount again, that count is used up by the second half
				moveReset = moveDelay * 3;
				moveCount = moveReset;
				
				previousAlphaStep = SIDE_ALPHAS / moveReset;
				currentAlphaStep = 1.0 / moveReset;
				nextAlphaStep = SIDE_ALPHAS / moveReset;
				captureAlphaStep = -1.0 / moveReset;
				vx = -LIST_WIDTH / moveReset;
				
				animatingSelection = true;
				selectionWindowTaperNext.visible = false;
			
				SoundManager.playSound("click");
			}
			
			dir |= RIGHT;
			dir &= ~LEFT;
		}
		
		/* Steps back a list. The boxes are redrawn, then pushed a pane to the left for main() to slide back */
		private function animateLeft():void{
			// capture the next menu
			if(infoTextBox.visible){
				capture.capture(infoTextBox);
				capture.visible = infoTextBox.visible;
				capture.alpha = 1;
			} else {
				capture.capture(nextTextBox);
				capture.visible = nextTextBox.visible;
				capture.alpha = previousTextBox.alpha;
			}
			stepLeft();
			
			previousTextBox.x -= LIST_WIDTH;
			currentTextBox.x -= LIST_WIDTH;
			nextTextBox.x -= LIST_WIDTH;
			previousTextBox.alpha = 0;
			currentTextBox.alpha = SIDE_ALPHAS;
			nextTextBox.alpha = 1;
			infoTextBox.alpha = 1;
			
			previousAlphaStep = 1.0 / moveReset;
			currentAlphaStep = (1.0 - SIDE_ALPHAS) / moveReset;
			nextAlphaStep = (SIDE_ALPHAS - 1.0) / moveReset;
			captureAlphaStep = -SIDE_ALPHAS / moveReset;
			vx = LIST_WIDTH / moveReset;
			
			SoundManager.playSound("miss", 0.2);
			
			dir |= LEFT;
			dir &= ~RIGHT;
		}
		
		/* We listen for key input here, the keyLock property is used to stop the menu
		 * endlessly firing the same selection
		 *
		 * Called by Game every frame for the current menu, on screen or not. "parent" is null when the menu
		 * is hidden, in which case only hot keys are read. In order: opening animation, text entry,
		 * key and controller rebinding, hot keys, directions, decoration, then the move itself */
		public function main(e:Event = null):void{
			var i:int, j:int, newKey:int, inputList:MenuInputList, menuInfo:MenuInfo
			
			// handle menu opening animation
			if(help.y < 0){
				help.y += helpVy;
				if(help.y >= 0) help.y = 0;
			}
			if(alpha < 1){
				alpha += alphaStep;
				if(alpha >= 1) alpha = 1;
			}
			
			// if we are listening for input:
			if(currentMenuList is MenuInputList){
				inputList = currentMenuList as MenuInputList;
				// a controller sends key presses too, they are not typing
				if(Key.keysPressed && !Gamepad.anyDown){
					if(!inputKeyPressed){
						newKey = Key.keyLog[Key.KEY_LOG_LENGTH - 1];
						if(inputList.newLineFinish && newKey == Keyboard.ENTER) inputList.finish();
						else if(newKey == Keyboard.DELETE || newKey == Keyboard.BACKSPACE) inputList.removeChar();
						else inputList.addChar(Key.keyString(newKey));
						inputKeyPressed = true;
						renderMenu();
					}
				} else {
					inputKeyPressed = false;
				}
				// left is the way out without a keyboard: a swipe, a controller, or a key that is not an answer
				var leave:Boolean = false;
				if(parent && !inputList.done){
					if(game.mousePressed) leave = game.getMouseSwipe() == LEFT;
					else if(Key.isDown(Keyboard.LEFT) || Key.customDown(Game.LEFT_KEY)){
						leave = Gamepad.anyDown || !inputList.accepts(Key.keyString(Key.keyLog[Key.KEY_LOG_LENGTH - 1]));
					}
				}
				// directions are letters here and must not move the menu. After leaving, this makes the menu wait
				// for the control to be let go of
				keyLock = true;
				if(leave) inputList.cancel();
				if(inputList.done || leave) stepLeft();
			}
			// if the keyChanger is active, listen for keys to change the current key set
			if(!keyLock && currentMenuList == keyChanger){
				if(Key.keysPressed && !Gamepad.anyDown){
					// ignore cursor keys - some idiot will try to brick the menu for themselves
					if(!(Key.isDown(Keyboard.UP) || Key.isDown(Keyboard.RIGHT) || Key.isDown(Keyboard.DOWN) || Key.isDown(Keyboard.LEFT))){
						// the newest key is last in the log. The lines of the key list are in Key.custom order
						newKey = Key.keyLog[Key.KEY_LOG_LENGTH - 1];
						Key.custom[previousMenuList.selection] = newKey;
						// change the menu names of the affected keys
						changeKeyName(changeKeysOption.target.options[previousMenuList.selection], newKey);
						// a hot key is also named in the "set hot key" list
						if(previousMenuList.selection >= HOT_KEY_OFFSET){
							changeKeyName(hotKeyOption.target.options[previousMenuList.selection - HOT_KEY_OFFSET], newKey);
						}
						keyLock = true;
						stepLeft();
					} else {
						game.console.print("that would potentially break the menu");
					}
				}
			}
			// if the padChanger is active, the next control pressed on a controller is bound to
			// the selected action, in addition to whatever is bound to it already
			if(parent && currentMenuList == padChanger){
				if(!padListening){
					padListening = true;
					Gamepad.startCapture();
				} else if(Gamepad.captured){
					var padControl:String = Gamepad.captured;
					var padAction:int = previousMenuList.selection;
					var padPrevious:* = Gamepad.bindings[padControl];
					// taking the last control away from a direction or the menu would lock
					// a player with no keyboard out of the menu
					if(padPrevious !== undefined && padPrevious != padAction && padPrevious < HOT_KEY_OFFSET && Gamepad.countBound(padPrevious) < 2){
						if(game.console) game.console.print("that would leave no control for " + PAD_ACTION_NAMES[padPrevious]);
					} else {
						Gamepad.bind(padControl, padAction);
					}
					padListening = false;
					Gamepad.stopCapture();
					keyLock = true;
					stepLeft();
				}
			// left the list, or the menu closed, before anything was pressed
			} else if(padListening){
				padListening = false;
				Gamepad.stopCapture();
			}
			// track hot keys so they can instantly perform menu actions
			// hot keys are accessible only when the keyLock is off or the menu is hidden
			if((parent && !keyLock) || !parent){
				for(i = 0; i < Key.hotKeyTotal; i++){
					if(hotKeyMaps[i]){
						if(Key.customDown(HOT_KEY_OFFSET + i)){
							if(!hotKeyDown[i]){
								hotKeyMaps[i].execute();
								keyLock = true;
								hotKeyDown[i] = true;
								break;
							}
						} else if(hotKeyDown[i]){
							hotKeyDown[i] = false;
						}
					}
				}
			}
			// load key inputs into a single variable
			var lastKeysDown:int = keysDown;
			keysDown = 0;
			// the arrow keys work the menu whatever the player has bound, except in multiplayer where they
			// belong to the minion. Opposite directions cancel out
			if(Key.keysPressed || game.mousePressed){
				// bypass reading keys if the menu is not on the display list
				if(parent){
					if(!keyLock){
						// capture swipe input
						var swipe:int = game.mousePressed ? game.getMouseSwipe() : 0;
						
						if(
							((!game.multiplayer && Key.isDown(Keyboard.UP)) || Key.customDown(Game.UP_KEY) || swipe == UP) &&
							!((!game.multiplayer && Key.isDown(Keyboard.DOWN)) || Key.customDown(Game.DOWN_KEY) || swipe == DOWN)
						){
							keysDown |= UP;
							keysDown &= ~DOWN;
						} else {
							keysLocked &= ~UP;
						}
						if (
							((!game.multiplayer && Key.isDown(Keyboard.DOWN)) || Key.customDown(Game.DOWN_KEY) || swipe == DOWN) &&
							!((!game.multiplayer && Key.isDown(Keyboard.UP)) || Key.customDown(Game.UP_KEY) || swipe == UP)
						){
							keysDown |= DOWN;
							keysDown &= ~UP;
						} else {
							keysLocked &= ~DOWN;
						}
						if(
							((!game.multiplayer && Key.isDown(Keyboard.LEFT)) || Key.customDown(Game.LEFT_KEY) || swipe == LEFT) &&
							!((!game.multiplayer && Key.isDown(Keyboard.RIGHT)) || Key.customDown(Game.RIGHT_KEY) || swipe == RIGHT)
						){
							keysDown |= LEFT;
							keysDown &= ~RIGHT;
						} else {
							keysLocked &= ~LEFT;
						}
						if(
							((!game.multiplayer && Key.isDown(Keyboard.RIGHT)) || Key.customDown(Game.RIGHT_KEY) || swipe == RIGHT) &&
							!((!game.multiplayer && Key.isDown(Keyboard.LEFT)) || Key.customDown(Game.LEFT_KEY) || swipe == LEFT)
						){
							keysDown |= RIGHT;
							keysDown &= ~LEFT;
						} else {
							keysLocked &= ~RIGHT;
						}
					}
				} else {
					// keys held as the menu opens are ignored until they are let go of
					keyLock = true;
				}
				// the same direction is still held, count down to fast browsing
				if(lastKeysDown & keysDown){
					if(keysHeldCount) keysHeldCount--;
				}
			} else {
				keyLock = false;
				keysLocked = 0;
				lastKeysDown = 0;
				moveReset = moveDelay;
				keysHeldCount = KEYS_HELD_DELAY;
			}
			// load directions in - keys are locked out of new input unless held down till
			// keysHeldCount reaches zero - then fast browsing is activated
			if(keysDown){
				if(!(keysDown & keysLocked)){
					dirStack.push(keysDown);
					keysLocked |= keysDown;
				} else if(keysHeldCount == 0 && moveCount == 0){
					dirStack.push(keysDown);
				}
			}
				
			// animate marquees and movement guides
			if(parent){
				if(dir == 0 && dirStack.length == 0){
					if(previousTextBox.visible){
						previousTextBox.updateMarquee();
						setLineCols(previousMenuList, previousTextBox);
					}
					if(currentTextBox.visible){
						currentTextBox.updateMarquee();
						setLineCols(currentMenuList, currentTextBox);
					}
					if(nextTextBox.visible){
						nextTextBox.updateMarquee();
						setLineCols(nextMenuList, nextTextBox);
					}
					if(infoTextBox.visible){
						menuInfo = (nextMenuList as MenuInfo) || (currentMenuList as MenuInfo);
						if(menuInfo.update){
							menuInfo.renderCallback();
						} else {
							infoTextBox.updateMarquee();
						}
					}
					// update the visited glow frame
					notVistitedColFrame++;
					if(notVistitedColFrame >= NOT_VISITED_COLS.length) notVistitedColFrame = 0;
					
					if(movementGuideCount){
						if(currentMenuList != keyChanger && !(currentMenuList is MenuInputList)) movementGuideCount--;
						if(movementGuideCount == 0){
							for(i = 0; i < movementMovieClips.length; i++) movementMovieClips[i].gotoAndPlay(1);
						}
					} else {
						movementMovieClips[UP_MOVE].visible = currentMenuList.selection > 0;
						movementMovieClips[DOWN_MOVE].visible = currentMenuList.selection < currentMenuList.options.length - 1;
						movementMovieClips[RIGHT_MOVE].visible = currentMenuList.options.length && currentMenuList.options[selection].active && !(nextMenuList && !nextMenuList.accessible);
						movementMovieClips[LEFT_MOVE].visible = Boolean(previousMenuList);
					}
					if(
						currentMenuList.options.length &&
						currentMenuList.options[selection].active &&
						!nextMenuList &&
						!(currentMenuList is MenuInputList) &&
						selectText.alpha < 1
					){
						selectText.alpha += 0.1;
					}
				} else {
					movementGuideCount = MOVEMENT_GUIDE_DELAY;
					for(i = 0; i < movementMovieClips.length; i++) movementMovieClips[i].visible = false;
					selectText.alpha = 0;
				}
			}
			// check if there are directions loaded into the dirStack
			if(dir == 0){
				// take the next legal move from the queue, skipping any that lead nowhere
				do{
					if(dirStack.length){
						dir = dirStack.shift();
						// the menu may have moved since this was queued, so check that the move is still possible
						if((dir & UP) && selection > 0) animateUp();
						else if((dir & DOWN) && selection < currentMenuList.options.length - 1) animateDown();
						else if(
							(dir & RIGHT) &&
							(
								currentMenuList.options.length &&
								!(nextMenuList && !nextMenuList.accessible) && (
									(hotKeyMapRecord && currentMenuList.options[selection].recordable) ||
									(!hotKeyMapRecord && currentMenuList.options[selection].active)
								)
							)
						){
							animateRight();
						}
						else if((dir & LEFT) && previousMenuList) animateLeft();
						else {
							// illegal move
							dir = 0;
						}
						// mark option visited
						if(currentMenuList.options.length) currentMenuList.options[currentMenuList.selection].visited = true;
						
					} else break;
				} while(dir == 0);
				if(dir) moveCount = moveReset;
				
			// animate the menu
			} else {
				// selection animation
				if(animatingSelection){
					capture.alpha += captureAlphaStep;
					capture.x += vx;
					if(capture.alpha <= 0){
						selectionCopyBitmap.visible = false;
						animatingSelection = false;
						moveReset = moveDelay;
						vx = 0;
						// flush the direction stack again to avoid leaping off selecting things after the anim
						dirStack.length = 0;
					}
				} else {
					// browsing animation
					if(moveCount){
						if(dir & (UP | DOWN)){
							currentTextBox.y += vy;
							nextTextBox.alpha += nextAlphaStep;
							infoTextBox.alpha += nextAlphaStep;
							capture.alpha += captureAlphaStep;
						}
						if(dir & (RIGHT | LEFT)){
							previousTextBox.x += vx;
							currentTextBox.x += vx;
							nextTextBox.x += vx;
							infoTextBox.x += vx;
							capture.x += vx;
							previousTextBox.alpha += previousAlphaStep;
							currentTextBox.alpha += currentAlphaStep;
							nextTextBox.alpha += nextAlphaStep;
							infoTextBox.alpha += nextAlphaStep;
							capture.alpha += captureAlphaStep;
							
							if(infoTextBox.visible){
								menuInfo = (currentMenuList as MenuInfo) || (nextMenuList as MenuInfo);
								// the info box is LIST_WIDTH wider once it is stepped into, so grow or shrink it on the way
								if(menuInfo == currentMenuList || (menuInfo == nextMenuList && (dir & LEFT))){
									infoTextBox.setSize(infoTextBox.width - vx, infoTextBox.height);
								}
							}
						}
						
						moveCount--;
						// animation over
						if(moveCount == 0){
							// force everything into its right place to flush floating point errors
							currentTextBox.x = 0;
							previousTextBox.x = -LIST_WIDTH;
							nextTextBox.x = LIST_WIDTH;
							infoTextBox.x = (currentMenuList is MenuInfo) ? 0 : LIST_WIDTH;
							currentTextBox.alpha = 1;
							previousTextBox.alpha = nextTextBox.alpha = SIDE_ALPHAS;
							infoTextBox.alpha = 1;
							capture.alpha = 0;
							dir = 0;
							// reduce the animation time when holding down keys for fast browsing
							if(keysDown && keysHeldCount == 0){
								if(moveReset > 1) moveReset--;
							} else {
								moveReset = moveDelay;
							}
							if(menuInfo){
								if(currentMenuList == menuInfo){
									infoTextBox.setSize(INFO_TEXT_BOX_WIDTH + LIST_WIDTH, infoTextBox.height);
								} else if(nextMenuList == menuInfo){
									infoTextBox.setSize(INFO_TEXT_BOX_WIDTH, infoTextBox.height);
								}
							}
							update();
						}
					}
				}
			}
		}
		
		/* Update the bitmapdata for the selection window */
		public function drawSelectionWindow():void{
			// a filled rectangle with its middle cleared leaves a frame a pixel wide
			selectionWindow.bitmapData.fillRect(
				new Rectangle(
					selectionWindow.bitmapData.rect.x,
					selectionWindow.bitmapData.rect.y,
					selectionWindow.bitmapData.rect.width,
					selectionWindow.bitmapData.rect.height
				), SELECTION_WINDOW_COL);
			selectionWindow.bitmapData.fillRect(
				new Rectangle(
					selectionWindow.bitmapData.rect.x + 1,
					selectionWindow.bitmapData.rect.y + 1,
					selectionWindow.bitmapData.rect.width - 2,
					selectionWindow.bitmapData.rect.height- 2
				), 0x0);
				var step:int = 255 / SELECTION_WINDOW_TAPER_WIDTH;
			// each step takes 5 off the alpha byte (the top 8 bits), fading the lines out away from the window
			for(var c:uint = SELECTION_WINDOW_COL, n:int = 0; n < SELECTION_WINDOW_TAPER_WIDTH; c -= 0x01000000 * step, n++){
				selectionWindowTaperNext.bitmapData.setPixel32(n, 0, c);
				selectionWindowTaperNext.bitmapData.setPixel32(n, selectionWindow.height-1, c);
				selectionWindowTaperPrevious.bitmapData.setPixel32(SELECTION_WINDOW_TAPER_WIDTH - n, 0, c);
				selectionWindowTaperPrevious.bitmapData.setPixel32(SELECTION_WINDOW_TAPER_WIDTH - n, selectionWindow.height - 1, c);
			}
		}
		
		/* Short hand for calling select(currentMenuList.selection) - and more obvious */
		public function update():void{
			select(currentMenuList.selection);
		}
		
		/* Called when opening the menu */
		public function activate():void{
			update();
			help.y = -help.height;
			helpVy = help.height / (moveDelay * 2);
			alpha = 0;
			alphaStep = 1.0 / moveDelay;
			renderMenu();
			carousel.addChild(this);
		}
		
		/* Called when closing the menu */
		public function deactivate():void{
			if(parent) parent.removeChild(this);
		}
		
		/* Inits a MenuOption that leads to a MenuList offering the ability to redefine keys. */
		public function initChangeKeysMenuOption():void{
			var keyChangerOption:MenuOption = new MenuOption("no key data");
			var keyChangerOptions:Vector.<MenuOption> = new Vector.<MenuOption>();
			keyChangerOptions.push(keyChangerOption);
			keyChanger = new MenuList(keyChangerOptions);
			
			var changeKeysMenuOptions:Vector.<MenuOption> = new Vector.<MenuOption>();
			changeKeysMenuOptions.push(new MenuOption("up:" + Key.keyString(Key.custom[0]), keyChanger));
			changeKeysMenuOptions.push(new MenuOption("down:" + Key.keyString(Key.custom[1]), keyChanger));
			changeKeysMenuOptions.push(new MenuOption("left:" + Key.keyString(Key.custom[2]), keyChanger));
			changeKeysMenuOptions.push(new MenuOption("right:" + Key.keyString(Key.custom[3]), keyChanger));
			changeKeysMenuOptions.push(new MenuOption("menu:" + Key.keyString(Key.custom[4]), keyChanger));
			
			var changeKeysMenuList:MenuList = new MenuList(changeKeysMenuOptions);
			
			for(var i:int = 0; i < Key.hotKeyTotal; i++){
				changeKeysMenuList.options.push(new MenuOption("hot key:" + Key.keyString(Key.custom[HOT_KEY_OFFSET + i]), keyChanger));
			}
			changeKeysOption = new MenuOption("change keys", changeKeysMenuList);
			changeKeysOption.recordable = false;
		}
		
		// names of the first HOT_KEY_OFFSET entries of Key.custom, in order
		public static const PAD_ACTION_NAMES:Array = ["up", "down", "left", "right", "menu"];
		
		/* Inits a MenuOption that leads to a MenuList offering the ability to choose what the
		 * buttons and sticks of a controller do.
		 * 
		 * The order of the list is the order of Key.custom, with "use defaults" after it */
		public function initControllerMenuOption():void{
			var padChangerOptions:Vector.<MenuOption> = new Vector.<MenuOption>();
			padChangerOptions.push(new MenuOption("no controller"));
			padChanger = new MenuList(padChangerOptions);
			
			var list:MenuList = new MenuList();
			var option:MenuOption;
			var i:int;
			for(i = 0; i < PAD_ACTION_NAMES.length; i++){
				option = new MenuOption(PAD_ACTION_NAMES[i], padChanger);
				option.help = "press right, let go, then press the button or push the stick to use for this. it is added to what is used already. press left on the keyboard to cancel.";
				list.options.push(option);
			}
			for(i = 0; i < Key.hotKeyTotal; i++){
				option = new MenuOption("hot key " + (i + 1), padChanger);
				option.help = "press right, let go, then press the button to use for this hot key. choose what a hot key does with \"set hot key\".";
				list.options.push(option);
			}
			padDefaultsOption = new MenuOption("use defaults");
			padDefaultsOption.help = "put every button and stick back to what it did to begin with.";
			padDefaultsOption.recordable = false;
			list.options.push(padDefaultsOption);
			
			controllerOption = new MenuOption("controller", list);
			controllerOption.help = "choose what the buttons and sticks of a game controller do.";
			controllerOption.recordable = false;
		}
		
		/* Creates hotKeyOption, which leads to a MenuList offering the ability to create "hot keys"
		 *
		 * Recording a hot key involves walking from the trunk out and firing a executeSelection
		 * method. This will not fire the method, but store the selections made and bind
		 * them to that hot key. Pressing the hot key will then walk the menu back to the trunk
		 * and out to the selected option for that hot key.
		 *
		 * Every option in the list points at the trunk, so choosing one starts the walk again from there with
		 * stepRight() recording. hotKeyOption and changeKeysOption are not recordable, which prevents the
		 * user from walking out to the hot key menu again or redefining keys whilst recording.
		 */
		public function initHotKeyMenuOption(trunk:MenuList):void{
			var hotKeyMenuList:MenuList = new MenuList();
			var option:MenuOption;
			hotKeyOption = new MenuOption("set hot key");
			hotKeyOption.recordable = false;
			for(var i:int = 0; i < Key.hotKeyTotal; i++){
				option = new MenuOption("");
				option.name = "hot key:" + Key.keyString(Key.custom[HOT_KEY_OFFSET + i]);
				option.help = "pressing right on the menu will begin recording. execute a menu option to bind it to this key. this will not actually execute the option"
				option.target = trunk;
				option.hotKeyOption = true;
				hotKeyMenuList.options.push(option);
			}
			hotKeyOption.target = hotKeyMenuList
		}
		
		/* Initialise the glow on non visited options */
		private function initNotVisitedCols():void{
			NOT_VISITED_COLS = new Vector.<ColorTransform>();
			var colSteps:Number = 30;
			var step:Number = Math.PI / colSteps;
			var colMax:Number = 100;
			var colTransform:ColorTransform;
			for(var i:int = 0; i < colSteps; i++){
				colTransform = new ColorTransform(1, 1, 1, 1, colMax * Math.sin(step * i), colMax * Math.sin(step * i), colMax * Math.sin(step * i), colMax * Math.sin(step * i));
				NOT_VISITED_COLS.push(colTransform);
			}
		}
		
		/* Changes the name of a menu option associated with a key to a given keyCode. Only the part after
		 * the ":" is replaced */
		private function changeKeyName(option:MenuOption, newKey:int):void{
			var str:String = option.name.substr(0, option.name.indexOf(":") + 1) + Key.keyString(newKey);
			option.name = str;
		}
		
		/* Checks the branch array for the presence of a MenuList */
		public function listInBranch(list:MenuList):Boolean{
			for(var i:int = 0; i < branch.length; i++){
				if(branch[i] == list){
					return true;
				}
			}
			return false;
		}
		
	}

}