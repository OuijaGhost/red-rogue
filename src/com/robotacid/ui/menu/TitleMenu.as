package com.robotacid.ui.menu {
	import com.robotacid.level.Map;
	import com.robotacid.sound.SoundManager;
	import com.robotacid.ui.Dialog;
	import flash.display.StageScaleMode;
	import flash.system.Capabilities;
	/**
	 * A menu for the title screen
	 *
	 * Many options and lists are borrowed from the GameMenu, so their state and selection are shared with
	 * it. The code that reacts to them is not shared: changeSelection() and executeSelection() below
	 * repeat the relevant branches of GameMenu, and a change to one has to be made in the other.
	 * There may be no level or player yet when this runs.
	 *
	 * @author Aaron Steed, robotacid.com
	 */
	public class TitleMenu extends Menu {
		
		private var gameMenu:GameMenu;
		
		public var newGameList:MenuList;
		public var optionsList:MenuList;
		
		public var newGameOption:MenuOption;
		public var continueOption:MenuOption;
		public var optionsOption:MenuOption;
		
		public var actionRPGOption:MenuOption;
		public var dogmaticOption:MenuOption;
		
		public function TitleMenu(gameMenu:GameMenu) {
			super(Game.WIDTH, Game.MIN_HEIGHT);
			this.gameMenu = gameMenu;
			// a saved player means there is a game to continue
			var continuing:Boolean = Boolean(UserData.gameState.player.xml);
			
			var trunk:MenuList = new MenuList();
			optionsList = new MenuList();
			newGameList = new MenuList();
			
			newGameOption = new MenuOption("new game", newGameList);
			newGameOption.help = "play a new game from the entrance to the dungeons of chaos.";
			continueOption = new MenuOption("continue game", null, continuing);
			continueOption.help = "resume a game you have left. the game will auto-save entering a new area. play resumes only from the entrance to a level.";
			optionsOption = new MenuOption("options", optionsList);
			optionsOption.help = "configure settings.";
			var versionOption:MenuOption = new MenuOption("v " + Game.versionToString(), null, false);
			versionOption.help = "current version.";
			
			actionRPGOption = new MenuOption("action rpg");
			actionRPGOption.help = "standard play mode. preferable to those who like action role playing games.";
			dogmaticOption = new MenuOption("dogmatic");
			dogmaticOption.help = "time will only move forward when you perform an action or hold down a key. preferable to those who like roguelikes.";
			
			trunk.options.push(newGameOption);
			trunk.options.push(continueOption);
			trunk.options.push(optionsOption);
			trunk.options.push(gameMenu.creditsOption);
			// only a player that is its own program can be closed from inside
			if(Game.standAlone) trunk.options.push(gameMenu.closeGameOption);
			trunk.options.push(versionOption);
			
			// link direct to game menu objects - easier to keep consistent
			optionsList.options.push(gameMenu.soundOption);
			optionsList.options.push(gameMenu.fullScreenOption);
			optionsList.options.push(gameMenu.wideViewOption);
			optionsList.options.push(gameMenu.wholeScaleOption);
			optionsList.options.push(gameMenu.smoothScaleOption);
			optionsList.options.push(gameMenu.controllerOption);
			optionsList.options.push(gameMenu.rngSeedOption);
			optionsList.options.push(gameMenu.resetOption);
			
			newGameList.options.push(actionRPGOption);
			newGameList.options.push(dogmaticOption);
			newGameList.selection = UserData.settings.dogmaticMode ? 1 : 0;
			
			setTrunk(trunk);
			
			// is there saved game data? start menu on continue if so
			if(continuing){
				select(1);
			}
			help.text = currentMenuList.options[selection].help;
		}
		
		/* Prepares the shared options for the list about to be entered, see GameMenu.changeSelection() */
		override public function changeSelection():void{
			
			if(currentMenuList.options.length == 0) return;
			
			var option:MenuOption = currentMenuList.options[selection];
			
			if(parent && option.help){
				help.text = option.help;
			}
			
			// onOffOption is shared by every setting: state 0 reads "turn off", 1 reads "turn on"
			if(option.name == "sfx"){
				gameMenu.onOffOption.state = SoundManager.sfx ? 0 : 1;
				renderMenu();
				
			} else if(option.name == "music"){
				gameMenu.onOffOption.state = SoundManager.music ? 0 : 1;
				renderMenu();
				
			} else if(option == gameMenu.wideViewOption){
				gameMenu.onOffOption.state = UserData.settings.wideView ? 0 : 1;
				renderMenu();
				
			} else if(option == gameMenu.smoothScaleOption){
				gameMenu.onOffOption.state = UserData.settings.smoothScale ? 0 : 1;
				renderMenu();
				
			} else if(option == gameMenu.wholeScaleOption){
				gameMenu.onOffOption.state = UserData.settings.wholeScale ? 0 : 1;
				renderMenu();
				
			} else if(option.name == "fullscreen"){
				//gameMenu.onOffOption.state = game.stage.displayState == "normal" ? 1 : 0;
				Game.fullscreenOn = game.stage.displayState != "normal";
				gameMenu.onOffOption.state = Game.fullscreenOn ? 0 : 1;
				renderMenu();
				
			} else if(nextMenuList && nextMenuList == gameMenu.sureList){
				// make sure that visiting the sure list always defaults to NO
				gameMenu.sureList.selection = GameMenu.NO;
				renderMenu();
				
			}
		}
		
		/* Carries out the chosen option, see GameMenu.executeSelection() */
		override public function executeSelection():void {
			var option:MenuOption = currentMenuList.options[selection];
			if(currentMenuList == gameMenu.sureList && currentMenuList.selection == GameMenu.YES){
				// erasing the shared object
				if(previousMenuList.options[previousMenuList.selection] == gameMenu.resetOption){
					if(!Game.dialog){
						Game.dialog = new Dialog(
							"reset",
							"are you sure you want to reset all of your settings? this cannot be undone.",
							function():void{gameMenu.reset(true)},
							Dialog.emptyCallback
						);
					}
				}
			} else if(option == gameMenu.onOffOption){
				// onOffOption is shared, the option chosen in the previous list says which setting is meant.
				// The state is still what the label promised, so 1 is "turn on".
				// turning off sfx
				if(previousMenuList.options[previousMenuList.selection].name == "sfx"){
					SoundManager.sfx = gameMenu.onOffOption.state == 1;
				
				// turning off music
				} else if(previousMenuList.options[previousMenuList.selection].name == "music"){
					if(SoundManager.music){
						SoundManager.turnOffMusic();
						if(SoundManager.soundLoops["underworldMusic2"]) SoundManager.stopSound("underworldMusic2");
					} else {
						SoundManager.turnOnMusic();
						if(game.map && game.map.type == Map.AREA && game.map.level == Map.UNDERWORLD){
							SoundManager.fadeLoopSound("underworldMusic2");
						}
					}
					
				} else if(previousMenuList.options[previousMenuList.selection] == gameMenu.wideViewOption){
					UserData.settings.wideView = gameMenu.onOffOption.state != 0;
					UserData.push(true);
					game.fitStage();

				} else if(previousMenuList.options[previousMenuList.selection] == gameMenu.wholeScaleOption){
					UserData.settings.wholeScale = gameMenu.onOffOption.state != 0;
					if(UserData.settings.wholeScale) UserData.settings.smoothScale = false;
					UserData.push(true);
					game.fitStage();
					
				} else if(previousMenuList.options[previousMenuList.selection] == gameMenu.smoothScaleOption){
					UserData.settings.smoothScale = gameMenu.onOffOption.state != 0;
					if(UserData.settings.smoothScale) UserData.settings.wholeScale = false;
					UserData.push(true);
					game.fitStage();
					
				// toggle fullscreen
				} else if(previousMenuList.options[previousMenuList.selection].name == "fullscreen"){
					if(gameMenu.onOffOption.state == 1){
						Game.fullscreenOn = true;
						if(Game.standAlone){
							gameMenu.fullscreen();
						} else {
							if(!Game.dialog){
								Game.dialog = new Dialog(
									"activate fullscreen",
									"your browser needs you to press the menu key to continue\n\nThese restrictions also limit keyboard input to cursor keys and space. Press Esc to exit fullscreen.",
									gameMenu.fullscreen
								);
							}
						}
					} else {
						Game.fullscreenOn = false;
						stage.displayState = "normal";
					
					}
				}
			} else if(option == gameMenu.closeGameOption){
				gameMenu.quit();
				
			} else if(option == gameMenu.steedOption){
				gameMenu.url = "http://robotacid.com";
				gameMenu.openURL();
				
			} else if(option == gameMenu.nateOption){
				gameMenu.url = "https://www.nategallardo.co";
				gameMenu.openURL();
			
			} else if(option == gameMenu.forkOption){
				gameMenu.url = "https://github.com/OuijaGhost/red-rogue";
				gameMenu.openURL();
			
			} else if(option == gameMenu.claudeOption){
				gameMenu.url = "https://github.com/OuijaGhost/red-rogue/blob/controller-and-resolution/CREDITS.md";
				gameMenu.openURL();
			
			} else if(option == gameMenu.redRogueOption){
				gameMenu.url = "http://redrogue.net";
				gameMenu.openURL();
			
			} else if(option == continueOption){
				launchGame(false, game.dogmaticMode);
				
			} else if(option == actionRPGOption){
				if(UserData.gameState.player.xml){
					if(!Game.dialog){
						Game.dialog = new Dialog(
							"new game",
							"you have a game in progress\nare you sure you want to start from level 1?",
							function():void{launchGame(true, false);},
							Dialog.emptyCallback
						);
					}
				} else launchGame(true, false);
				
			} else if(option == dogmaticOption){
				if(UserData.gameState.player.xml){
					if(!Game.dialog){
						Game.dialog = new Dialog(
							"new game",
							"you have a game in progress\nare you sure you want to start from level 1?",
							function():void{launchGame(true, true);},
							Dialog.emptyCallback
						);
					}
				} else launchGame(true, true);
				
			} else if(option == gameMenu.copySeedOption){
				gameMenu.copyRngSeed();
				
			// choose what music to play
			} else if(currentMenuList == gameMenu.selectMusicList){
				if(currentMenuList.selection == 0){
					if(game.playerSelectedMusic){
						game.playerSelectedMusic = null;
						game.changeMusic();
					}
				} else {
					if(game.playerSelectedMusic != SoundManager.MUSIC_NAMES[currentMenuList.selection - 1]){
						game.playerSelectedMusic = SoundManager.MUSIC_NAMES[currentMenuList.selection - 1];
						game.changeMusic();
					}
				}
				// the last line of the list is an inactive label
				currentMenuList.options[currentMenuList.options.length - 1].name = "playing: " + option.name;
			}
		}
		
		/* Leaves the title screen. newGame false continues the saved game. The state is set before the reset
		 * because the reset builds the screen for it */
		private function launchGame(newGame:Boolean, dogmaticMode:Boolean):void{
			game.state = Game.GAME;
			UserData.settings.dogmaticMode = game.dogmaticMode = dogmaticMode;
			game.reset(newGame);
			game.menuCarousel.deactivate();
		}
	}

}