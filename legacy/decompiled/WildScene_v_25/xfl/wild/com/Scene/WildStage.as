package wild.com.Scene
{
   import comm.DataLoading;
   import flash.display.Loader;
   import flash.display.LoaderInfo;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.net.URLRequest;
   import flash.system.LoaderContext;
   import wild.com.Scene.attack.AttackMenu;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Shell.stage.WildAnimal;
   
   public class WildStage extends Sprite
   {
      
      private var _dataScene:DataScene;
      
      private var _preCursorName:String;
      
      private var _bglder:Loader;
      
      private var _dataloading:DataLoading;
      
      private var _crystalIndex:int = 1;
      
      private var _useAddDrops:Boolean = false;
      
      private var _preCursorArgument:*;
      
      private var _animalPos:Array = [{
         "x":300,
         "y":450
      },{
         "x":220,
         "y":500
      },{
         "x":180,
         "y":550
      }];
      
      private var _API:IBeastAPI;
      
      private var _actionPos:Array = [{
         "x":670,
         "y":380
      },{
         "x":590,
         "y":430
      },{
         "x":520,
         "y":480
      }];
      
      private var _returnMc:MovieClip;
      
      private var _animals:Array = [];
      
      private var _action:MovieClip;
      
      private var _currentAnimal:WildAnimal;
      
      private var _crystals:Array = [];
      
      private var _attackMenu:AttackMenu;
      
      public var _playing:Boolean = false;
      
      private var _bgloaded:Boolean = false;
      
      public function WildStage()
      {
         super();
         this._bglder = new Loader();
         addChild(this._bglder);
         this._API = CmdAPI.getInstance().api;
         this._API.addEventListener(EvtAPI.CURRENT_USER_CHANGE,this.clearListener);
         this._returnMc = this._API.getMaterial("ReturnMc") as MovieClip;
         this._returnMc.buttonMode = true;
         this._returnMc.useHandCursor = true;
         addChild(this._returnMc);
         this._dataScene = DataScene.getInstance();
         this._dataScene.addEventListener(DataScene.ANIMAL_CHANGE,this.addAnimal);
         this._dataScene.addEventListener(DataScene.ATTACK_ACTION,this.attckResult);
         this._dataScene.addEventListener(DataScene.ATTACK_DROPS_CHANGE,this.onDropChange);
         this._dataScene.addEventListener(DataScene.ATTACK_DROPS_ADD,this.onDropAdd);
         this._dataScene.addEventListener(DataScene.PICK_RETURN,this.pickRetrun);
         addEventListener(Event.ADDED_TO_STAGE,this.init);
         this._dataloading = new DataLoading();
         this._dataloading.x = (1024 - this._dataloading.width) / 2;
         this._dataloading.y = 400;
         addChild(this._dataloading);
         this._dataloading.visible = true;
         trace("new one");
         this.cacheAsBitmap = true;
      }
      
      private function onReturn(param1:MouseEvent) : void
      {
         this._API.showFarmStage();
      }
      
      private function loaded(param1:Event) : void
      {
         this._API.pushToMaterialLib(LoaderInfo(param1.target).applicationDomain);
         DataScene.loadingMaterial = false;
         if(contains(this._dataloading))
         {
            removeChild(this._dataloading);
         }
      }
      
      private function onAnimalClick(param1:MouseEvent) : void
      {
         if(this._playing)
         {
            return;
         }
         var _loc2_:WildAnimal = param1.currentTarget as WildAnimal;
         var _loc3_:Object = this._dataScene.animals[_loc2_.index];
         if(this._API.cursorName == "Cursor_Wild_Arrow")
         {
            if(_loc3_["fid"] == this._API.hostFid)
            {
               return;
            }
            if(!this._attackMenu)
            {
               this._attackMenu = new AttackMenu();
               this._attackMenu.container = this;
            }
            addChild(this._attackMenu);
            this._attackMenu.data = _loc2_.data;
            this._attackMenu.x = _loc2_.parent.mouseX;
            this._attackMenu.y = _loc2_.parent.mouseY;
            this._attackMenu.selectedAnimalIndex = _loc2_.index;
            this._attackMenu.visible = true;
            param1.stopImmediatePropagation();
            this._currentAnimal = _loc2_;
            return;
         }
         if(this._API.cursorName != "Cursor_Wild_Tool" && this._API.cursorName != "Cursor_Wild_Gun")
         {
            return;
         }
         if(_loc3_["fid"] == this._API.hostFid)
         {
            this._API.floatWindow("自己的动物不能驱赶。","Exclamation");
            return;
         }
         var _loc4_:String = this.checkAttack(_loc3_);
         if(_loc4_)
         {
            this._API.floatWindow(_loc4_,"Exclamation");
            return;
         }
         if(_loc3_["status"] == 6)
         {
            this._API.alertWindow("error","动物已经昏迷，不能驱赶了。");
            return;
         }
         this._playing = true;
         this._currentAnimal = _loc2_;
         if(this._API.cursorName == "Cursor_Wild_Tool")
         {
            CmdScene.getInstance().acctckBeast(this._currentAnimal.index,this._API.cursorArgument["name"]);
         }
         if(this._API.cursorName == "Cursor_Wild_Gun")
         {
            CmdScene.getInstance().acctckBeast(this._currentAnimal.index,"Gun",this._API.cursorArgument["id"]);
         }
      }
      
      private function init(param1:Event) : void
      {
         this._returnMc.x = stage.stageWidth - 200;
         this._returnMc.y = 560;
         this._returnMc.addEventListener(MouseEvent.CLICK,this.onReturn,false,0,true);
         this._returnMc.addEventListener(MouseEvent.ROLL_OVER,this.onMouseOver,false,0,true);
         this._returnMc.addEventListener(MouseEvent.ROLL_OUT,this.onMouseOut,false,0,true);
         this.checkMaterial();
      }
      
      private function clearListener(param1:Event) : void
      {
         if(this._action)
         {
            this._action.removeEventListener("hit",this.animalAction);
         }
      }
      
      private function onDropChange(param1:Event) : void
      {
         this.clear(false,true);
         this._useAddDrops = false;
         if(Boolean(this._dataScene.drops) && Boolean(this._dataScene.drops[0]))
         {
            this._API.requestClass("Drop_" + this._dataScene.drops[0]["type"] + "_" + this._dataScene.drops[0]["id"],this.addCrystal,this._API.getURL("drop9"));
         }
      }
      
      private function attckResult(param1:Event = null) : void
      {
         this._currentAnimal.showBlood(false);
         var _loc2_:String = this._dataScene.attackType;
         if(_loc2_)
         {
            this.toolsAnimation(_loc2_,this._dataScene.attackWeapon);
         }
         else
         {
            this._playing = false;
         }
      }
      
      private function pickRetrun(param1:Event) : void
      {
         var _loc2_:int = this._dataScene.pickReturnIndex;
         if(_loc2_ < 0)
         {
            this.clearDrop(Math.abs(_loc2_) - 1,false);
         }
         else
         {
            this.clearDrop(_loc2_,true);
         }
      }
      
      public function clear(param1:Boolean, param2:Boolean) : void
      {
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         if(param1)
         {
            _loc3_ = 0;
            while(_loc3_ < this._animals.length)
            {
               if(this._animals[_loc3_] != null)
               {
                  removeChild(this._animals[_loc3_]);
                  this._animals[_loc3_].removeEventListener(MouseEvent.CLICK,this.onAnimalClick);
                  this._animals[_loc3_] = null;
               }
               _loc3_++;
            }
            this._animals = [];
         }
         if(param2)
         {
            _loc4_ = 0;
            while(_loc4_ < this._crystals.length)
            {
               removeChild(this._crystals[_loc4_]);
               this._crystals[_loc4_].removeEventListener(MouseEvent.CLICK,this.onCrystalClick);
               _loc4_++;
            }
            this._crystals = [];
            this._crystalIndex = 0;
         }
         if(Boolean(this._attackMenu) && contains(this._attackMenu))
         {
            removeChild(this._attackMenu);
         }
      }
      
      private function checkMaterial() : void
      {
         var _loc4_:String = null;
         if(!this._bgloaded)
         {
            _loc4_ = "";
            _loc4_ = this._API.iniData.folder.@url;
            _loc4_ = this._API.addPrefix(_loc4_);
            this._bglder.load(new URLRequest(_loc4_ + "farm/wild/bg.swf"));
            this._bgloaded = true;
            this._bglder.mouseChildren = false;
            this._bglder.mouseEnabled = false;
         }
         addChild(this._dataloading);
         var _loc1_:String = this._API.getURL("wildaction");
         _loc1_ = this._API.addPrefix(_loc1_);
         var _loc2_:Loader = new Loader();
         var _loc3_:LoaderContext = new LoaderContext();
         _loc3_.applicationDomain = this._API.appCurrentDomain;
         _loc2_.contentLoaderInfo.addEventListener(Event.COMPLETE,this.loaded);
         _loc2_.load(new URLRequest(_loc1_),_loc3_);
      }
      
      private function doEnd(param1:Event = null) : void
      {
         this._playing = false;
         CmdScene.getInstance().doAttackReturn();
      }
      
      private function onDropAdd(param1:Event) : void
      {
         this._useAddDrops = true;
         if(Boolean(this._dataScene.addDrops) && Boolean(this._dataScene.addDrops[0]))
         {
            this._API.requestClass("Drop_" + this._dataScene.addDrops[0]["type"] + "_" + this._dataScene.addDrops[0]["id"],this.addCrystal,this._API.getURL("drop9"));
         }
      }
      
      private function animalAction(param1:Event) : void
      {
         if(this._dataScene.attackFail)
         {
            this._currentAnimal.setState("Attack");
            this._currentAnimal.addEventListener("end",this.endPlaying,false,0,true);
         }
         else
         {
            this._currentAnimal.setState(this._dataScene.attackType);
         }
      }
      
      private function endPlaying(param1:Event = null) : void
      {
         if(Boolean(this._action) && contains(this._action))
         {
            removeChild(this._action);
         }
         if(!this._dataScene.attackFail)
         {
            this.doEnd();
         }
         else
         {
            this._action = this._API.getMaterial("Action_" + this._dataScene.attackType + "_2") as MovieClip;
            if(!this._action)
            {
               this.doEnd();
            }
            else
            {
               addChild(this._action);
               this._action.x = this._actionPos[this._currentAnimal.index].x;
               this._action.y = this._actionPos[this._currentAnimal.index].y;
               this._action.addEventListener("end",this.doEnd);
            }
         }
      }
      
      private function clearDrop(param1:int, param2:Boolean) : void
      {
         var _loc4_:Crystal = null;
         var _loc3_:int = 0;
         while(_loc3_ < this._crystals.length)
         {
            _loc4_ = this._crystals[_loc3_];
            if(_loc4_.index == param1)
            {
               if(contains(_loc4_))
               {
                  _loc4_.clear(param2);
               }
               this._crystals.splice(_loc3_,1);
            }
            _loc3_++;
         }
      }
      
      private function addCrystal() : void
      {
         var _loc3_:int = 0;
         var _loc4_:Crystal = null;
         var _loc5_:int = 0;
         var _loc6_:int = 0;
         var _loc1_:Array = this._useAddDrops ? this._dataScene.addDrops : this._dataScene.drops;
         this._useAddDrops;
         var _loc2_:int = 0;
         while(_loc2_ < _loc1_.length)
         {
            _loc3_ = 0;
            while(_loc3_ < int(_loc1_[_loc2_]["num"]))
            {
               if(!this._currentAnimal)
               {
                  return;
               }
               _loc4_ = new Crystal(_loc1_[_loc2_]);
               addChild(_loc4_);
               _loc5_ = int(DataShell.getAnimalInfo(this._currentAnimal.data["type"]).p.@dx) + int(Math.random() * 100);
               _loc6_ = int(DataShell.getAnimalInfo(this._currentAnimal.data["type"]).p.@dy);
               _loc4_.x = this._currentAnimal.x + _loc5_;
               _loc4_.y = this._currentAnimal.y + _loc6_;
               _loc4_.index = this._crystalIndex;
               _loc4_.addEventListener(MouseEvent.CLICK,this.onCrystalClick);
               this._crystals.push(_loc4_);
               ++this._crystalIndex;
               _loc3_++;
            }
            _loc2_++;
         }
      }
      
      private function onMouseOut(param1:MouseEvent) : void
      {
         param1.stopImmediatePropagation();
         this._API.hideTip();
         if(this._preCursorName != null && this._preCursorName != "")
         {
            if(this._preCursorArgument != null)
            {
               this._API.setCursor(this._preCursorName,this._preCursorArgument,this._preCursorArgument["material"]);
               return;
            }
         }
         this._API.useSystemCurosr(false);
      }
      
      private function toolsAnimation(param1:String, param2:int) : void
      {
         if(param1 == "Gun")
         {
            this._action = this._API.getMaterialMC("Action_" + param1 + "_" + param2) as MovieClip;
         }
         else
         {
            this._action = this._API.getMaterialMC("Action_" + param1) as MovieClip;
         }
         addChild(this._action);
         this._action.x = this._actionPos[this._currentAnimal.index].x;
         this._action.y = this._actionPos[this._currentAnimal.index].y;
         this._action.addEventListener("hit",this.animalAction);
         this._action.addEventListener("end",this.endPlaying,false,0,true);
      }
      
      private function checkAttack(param1:Object) : String
      {
         var _loc4_:Boolean = false;
         var _loc5_:Boolean = false;
         var _loc6_:String = null;
         var _loc2_:Array = param1.attack;
         var _loc3_:int = 0;
         while(_loc3_ < _loc2_.length)
         {
            if(_loc2_[_loc3_].fid == this._API.hostFid)
            {
               _loc4_ = false;
               _loc5_ = false;
               if(_loc2_[_loc3_]["flag"] == 1 || _loc2_[_loc3_]["flag"] == 8)
               {
                  _loc4_ = true;
               }
               if(_loc2_[_loc3_]["flag"] == 2 || _loc2_[_loc3_]["flag"] == 4)
               {
                  _loc5_ = true;
               }
               if((this._API.cursorArgument["name"] == "Fight" || this._API.cursorName == "Cursor_Wild_Gun") && _loc4_)
               {
                  return "您已经肉搏或者使用过武器了。";
               }
               if((this._API.cursorArgument["name"] == "Hunter" || this._API.cursorArgument["name"] == "Dog") && _loc5_)
               {
                  _loc6_ = this._API.ISFARM ? "狗" : "猎人";
                  return "您已经使用过" + _loc6_ + "了";
               }
            }
            _loc3_++;
         }
         return null;
      }
      
      private function onCrystalClick(param1:MouseEvent) : void
      {
         param1.currentTarget.mouseEnabled = false;
         param1.currentTarget.mouseChildren = false;
         var _loc2_:Crystal = param1.currentTarget as Crystal;
         CmdScene.getInstance().pickCrystal(_loc2_.data["id"],_loc2_.data["time"],_loc2_.index);
      }
      
      private function onMouseOver(param1:MouseEvent) : void
      {
         param1.stopImmediatePropagation();
         this._preCursorName = this._API.cursorName;
         this._preCursorArgument = this._API.cursorArgument;
         this._API.useSystemCurosr(true);
         if(this._API.ISFARM == 1)
         {
            this._API.showTip("MouseTip","转到农场");
         }
         else
         {
            this._API.showTip("MouseTip","转到牧场");
         }
      }
      
      private function addAnimal(param1:Event) : void
      {
         var _loc4_:WildAnimal = null;
         this.clear(true,false);
         var _loc2_:Array = this._dataScene.animals;
         var _loc3_:int = 0;
         while(_loc3_ < _loc2_.length)
         {
            _loc4_ = new WildAnimal(_loc2_[_loc3_]["type"],true,false,this._API.ISFARM == 0);
            _loc4_.x = this._animalPos[_loc3_].x;
            _loc4_.y = this._animalPos[_loc3_].y;
            this._animals.push(_loc4_);
            addChild(_loc4_);
            _loc4_.index = _loc3_;
            _loc4_.addEventListener(MouseEvent.CLICK,this.onAnimalClick);
            _loc4_.data = _loc2_[_loc3_];
            if(_loc2_[_loc3_]["status"] == 6)
            {
               _loc4_.setState("Faint");
            }
            else
            {
               _loc4_.setState("Stand");
            }
            this._currentAnimal = _loc4_;
            _loc3_++;
         }
         this._playing = false;
      }
   }
}

