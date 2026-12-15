package wild.com.Scene
{
   import flash.display.DisplayObjectContainer;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.utils.setTimeout;
   import wild.com.Scene.fightbar.WildPack;
   import wild.com.Scene.fightbar.WildToolBar;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.business.analyzer.setup.ParserBeast;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Shell.model.beast.BeastBase;
   
   [SWF(width="500", height="375", backgroundColor="#869ca7", frameRate="24")]
   public class WildScene extends Sprite
   {
      
      private var ct:DisplayObjectContainer;
      
      private var wildPack:WildPack;
      
      private var _dataShell:DataShell;
      
      private var _cmdScene:CmdScene;
      
      private var _wildStage:WildStage;
      
      private var wildToolBar:WildToolBar;
      
      private var _API:IBeastAPI;
      
      private var _parser:ParserBeast;
      
      public function WildScene()
      {
         super();
         this._parser = new ParserBeast();
         this._API = CmdAPI.getInstance().api;
         this._API.addEventListener(EvtAPI.BEAST_DATA_CHANGE,this.onDataChange);
         this._API.addEventListener(EvtAPI.SHOW_WILD_STAGE,this.showStage);
         this._API.addEventListener(EvtAPI.SHOW_FARM_STAGE,this.hideStage);
         this._cmdScene = CmdScene.getInstance();
         this._dataShell = DataShell.getInstance();
         this._dataShell.addEventListener(DataShell.ANIMAL_UPDATE,this.updateAnimals);
         this.init();
         DataShell.sceneLoaded = 2;
      }
      
      private function showStage(param1:Event = null) : void
      {
         var e:Event = param1;
         this.wildToolBar.visible = true;
         setTimeout(function():void
         {
            _API.setCursor("Cursor_Wild_Arrow",null,"CursorWildArrow");
         },200);
      }
      
      private function gunClickHandler(param1:Event) : void
      {
         if(!this.wildPack)
         {
            this.wildPack = new WildPack();
            this.wildPack.visible = false;
         }
         this.wildPack.x = (this.ct.stage.stageWidth - this.wildPack.width) / 2;
         this.wildPack.y = this.wildToolBar.y - this.wildPack.height - 10;
         this.wildPack.visible = !this.wildPack.visible;
         this.ct.addChild(this.wildPack);
         this.wildPack.visible = true;
         this._API.hideBeastPack();
      }
      
      public function setToolBar() : void
      {
         this.wildToolBar = new WildToolBar();
         this.wildToolBar.width = 280;
         this.wildToolBar.height = 52;
         this.wildToolBar.x = (this.ct.stage.stageWidth - this.wildToolBar.width) / 2;
         this.wildToolBar.y = this.ct.stage.stageHeight - this.wildToolBar.height;
         this.wildToolBar.addEventListener("gunClick",this.gunClickHandler,false,0,true);
         this.wildToolBar.addEventListener("beast",this.onBeast,false,0,true);
         this.wildToolBar.showMe();
         this.wildToolBar.onHostChange();
         this.wildToolBar.onHunterChange();
         this.ct.addChild(this.wildToolBar);
         this.wildToolBar.visible = false;
      }
      
      private function hideStage(param1:Event = null) : void
      {
         this.wildToolBar.visible = false;
      }
      
      private function onBeast(param1:Event) : void
      {
         this._API.showBeastPack();
         if(Boolean(this.wildPack) && this.ct.contains(this.wildPack))
         {
            this.ct.removeChild(this.wildPack);
            this.wildPack.visible = false;
         }
      }
      
      private function init() : void
      {
         DataScene.InIData = DataShell.InIData;
         if(!this._wildStage)
         {
            this._wildStage = new WildStage();
         }
         this._API.wildStageContainer.addChild(this._wildStage);
         this.ct = this._API.wildToolBarContainer;
         this._cmdScene.setUp(this._dataShell.data.info,this._dataShell.data.drop);
         this.setToolBar();
         this.showStage();
         this._API.showWildStage();
      }
      
      private function onDataChange(param1:Event) : void
      {
         var _loc2_:BeastBase = DataShell.analyzerData(this._API.beastBase,false);
         this._cmdScene.setUp(_loc2_.info,_loc2_.drop);
      }
      
      private function updateAnimals(param1:Event) : void
      {
         this._cmdScene.setWildAnimal(this._dataShell.updateAnimal);
      }
   }
}

