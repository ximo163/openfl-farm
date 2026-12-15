package wild.com.Scene
{
   import flash.events.EventDispatcher;
   import flash.events.IEventDispatcher;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   
   public class CmdScene extends EventDispatcher
   {
      
      private static var _instance:CmdScene;
      
      private var _API:IBeastAPI;
      
      private var _dataScene:DataScene;
      
      private var actionList:Array = [];
      
      public function CmdScene(param1:IEventDispatcher = null)
      {
         super(param1);
         this._API = CmdAPI.getInstance().api;
         this._dataScene = DataScene.getInstance();
      }
      
      public static function getInstance() : CmdScene
      {
         if(!_instance)
         {
            _instance = new CmdScene();
         }
         return _instance;
      }
      
      public function getWeapons() : void
      {
         this._dataScene.weaponsLoading = true;
         this._API.postRequest("cgi_farm_get_usercrystal&phpye=phpye",{"type":10},this.weaponFn,null,"mc");
      }
      
      public function acctckBeast(param1:int, param2:String, param3:int = 0) : void
      {
         var _loc4_:Object = this._dataScene.animals[param1];
         var _loc5_:int = int(DataScene.ATTACK_TYPE[param2]);
         if(param2 != "Gun")
         {
            param3 = int(this._API.hunterId);
         }
         var _loc6_:int = 0;
         if(this._API.version == "qzone")
         {
            _loc6_ = 1;
         }
         var _loc7_:Object = {
            "index":param1,
            "slotid":_loc4_.id,
            "attackType":param2,
            "flag":_loc5_,
            "ownerId":this._API.currentUser["uId"],
            "isqz":_loc6_,
            "owner":_loc4_.fid,
            "weapon":param3,
            "mode":(this._API.isMe() ? 1 : 0),
            "isfarm":this._API.ISFARM
         };
         this._API.postRequest("cgi_farm_attack_beast",_loc7_,this.attackFn,null,"mc");
      }
      
      public function setWildAnimal(param1:Array) : void
      {
         var _loc2_:Array = param1;
         if(Boolean(_loc2_) && _loc2_.length > 0)
         {
            this._dataScene.animals = _loc2_;
         }
         else
         {
            this._dataScene.animals = [];
         }
      }
      
      private function pickFn(param1:Object) : void
      {
         if(param1["ecode"] == 0)
         {
            this._dataScene.pickReturnIndex = param1["post_data"]["index"];
            this._API.reloadCrystal = true;
         }
         else if(param1["ecode"] == -30315)
         {
            this._dataScene.pickReturnIndex = -(param1["post_data"]["index"] + 1);
            this._API.floatWindow(param1["direction"],"Exclamation");
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      public function doAttackReturn() : void
      {
         var _loc6_:String = null;
         var _loc1_:Object = DataScene.attackReturnList.shift();
         var _loc2_:Object = this._dataScene.animals[_loc1_["post_data"]["index"]];
         if(this._dataScene.attackFail)
         {
            _loc2_["attack"].push({
               "fid":this._API.hostFid,
               "issucc":false,
               "flag":DataScene.ATTACK_TYPE[this._dataScene.attackType]
            });
            this._dataScene.animals = this._dataScene.animals;
            _loc6_ = "驱赶失败，您被反击。";
            if(Boolean(_loc1_["drop"]) && _loc1_["drop"].length > 0)
            {
               _loc6_ += "<br><font color=\'#ff0000\'>有额外的物品掉落，快去看看吧</font>";
               this._dataScene.addDrops = _loc1_["drop"];
               this._API.reloadCrystal = true;
            }
            this._API.floatWindow(_loc6_,"Exclamation");
            return;
         }
         _loc2_["blood"] = _loc1_["leftblood"];
         if(_loc2_["blood"] < 0)
         {
            _loc2_["blood"] = 0;
         }
         var _loc3_:int = int(_loc1_["post_data"]["weapon"]);
         var _loc4_:int = int(_loc1_["post_data"]["flag"]);
         _loc2_["attack"].push({
            "fid":this._API.hostFid,
            "issucc":true,
            "flag":_loc4_,
            "id":_loc3_
         });
         DataShell.getInstance().deleteNick(this._API.currentUser["uId"]);
         if(_loc1_["result"] == 2)
         {
            _loc2_["status"] = 6;
         }
         this._dataScene.animals = this._dataScene.animals;
         var _loc5_:String = "攻击成功，人品 <font color=\'#cc3300\'><b>+" + _loc1_["addmoral"] + "</b></font>，体力 <font color=\'#cc3300\'><b>-" + _loc1_["subblood"] + "</b></font>。 ";
         this._API.addMoralexp(_loc1_["addmoral"]);
         if(Boolean(_loc1_["drop"]) && _loc1_["drop"].length > 0)
         {
            _loc5_ += "有额外的物品掉落，快去看看吧";
            this._dataScene.addDrops = _loc1_["drop"];
            this._API.reloadCrystal = true;
         }
         this._API.floatWindow(_loc5_);
      }
      
      private function weaponFn(param1:Object) : void
      {
         if(param1["ecode"] == 0)
         {
            this._dataScene.weaponsLoading = false;
            this._dataScene.weapons = param1["info"];
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      private function attackFn(param1:Object) : void
      {
         var _loc2_:Array = null;
         var _loc3_:String = null;
         if(param1["ecode"] == 0)
         {
            if(param1["result"] == 3)
            {
               this._dataScene.attackFail = true;
            }
            else
            {
               this._dataScene.attackFail = false;
            }
            DataScene.attackReturnList.push(param1);
            this._dataScene.attackWeapon = param1["post_data"]["weapon"];
            this._dataScene.attackType = param1["post_data"]["attackType"];
            if(param1["post_data"]["attackType"] == "Gun")
            {
               this._API.reloadUserSeed = true;
            }
            this._API.updateWildStatus(param1["t"]);
            _loc2_ = this._dataScene.weapons;
            for(_loc3_ in _loc2_)
            {
               if(_loc2_[_loc3_]["id"] == this._dataScene.attackWeapon)
               {
                  --_loc2_[_loc3_]["num"];
                  if(_loc2_[_loc3_]["num"] == 0)
                  {
                     this._API.setCursor("Cursor_Wild_Arrow",null,"CursorWildArrow");
                  }
                  break;
               }
            }
         }
         else
         {
            this._dataScene.attackType = "";
            this.showErr(param1);
         }
      }
      
      public function pickCrystal(param1:int, param2:Number, param3:int) : void
      {
         var _loc4_:int = this._API.isMe() ? 0 : 1;
         this._API.postRequest("cgi_farm_pickup_crystal",{
            "index":param3,
            "time":param2,
            "ownerId":this._API.currentUser["uId"],
            "id":param1,
            "opt":_loc4_,
            "farm":this._API.ISFARM
         },this.pickFn,null,"mc");
      }
      
      private function showErr(param1:Object) : void
      {
         if(param1.hasOwnProperty("direction"))
         {
            this._API.alertWindow("error",param1["direction"]);
         }
         else
         {
            this._API.alertWindow("error","系统繁忙,请重试。");
         }
      }
      
      public function setCrystal(param1:Array) : void
      {
         var _loc2_:Array = param1;
         this._dataScene.drops = _loc2_ || [];
      }
      
      public function setUp(param1:Array, param2:Array) : void
      {
         this.setWildAnimal(param1);
         this.setCrystal(param2);
      }
   }
}

