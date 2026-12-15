package wild.com.Tools
{
   import flash.events.EventDispatcher;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.business.analyzer.setup.ParserBeast;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Shell.command.CmdSetup;
   import wild.com.Shell.model.beast.BeastBase;
   import wild.com.Tools.window.RewardWindow;
   import wild.com.Tools.window.slot.DonatetWindow;
   import wild.com.Tools.window.slot.RaiseWindow;
   
   public class CmdTools extends EventDispatcher
   {
      
      private static var instance:CmdTools;
      
      private var _hideFn:Function;
      
      private var getFY:int;
      
      private var _dataTools:DataTools;
      
      private var iniData:XML;
      
      private var _API:IBeastAPI;
      
      public function CmdTools()
      {
         super();
         this._API = CmdAPI.getInstance().api;
         this.iniData = DataShell.InIData;
         DataTools.MaxSlot = this.iniData.slot.@num;
         this._dataTools = DataTools.getInstance();
      }
      
      public static function getInstance() : CmdTools
      {
         if(!instance)
         {
            instance = new CmdTools();
         }
         return instance;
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
      
      public function raise_beast(param1:int, param2:int) : void
      {
         this._API.postRequest("cgi_farm_raise_beast",{
            "type":param2,
            "ownerId":this._API.currentUser["uId"],
            "slotid":param1,
            "isfarm":this._API.ISFARM
         },this.raiseFn,null,"mc");
      }
      
      private function donatetFn(param1:Object) : void
      {
         var _loc2_:DonatetWindow = null;
         if(param1["ecode"] == 0)
         {
            _loc2_ = new DonatetWindow();
            _loc2_.data = {"text":"捐赠成功，获得<font color=\'#ff6600\'><b>" + Math.abs(param1["money"]) + "</b></font>金币"};
            this._API.open(_loc2_,"AlertWindowTitle");
            this._API.addMoney(param1);
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      public function adoptBeast(param1:int) : void
      {
         this._API.postRequest("cgi_farm_adopt_beast",{
            "type":param1,
            "slotid":DataTools.SelectedSlot
         },this.adoptFn,null,"mc");
      }
      
      private function openSlotFn(param1:Object) : void
      {
         if(param1["ecode"] == 0)
         {
            this._API.floatWindow("开启成功，共花费" + Math.abs(param1["money"]) + "金币，开启了1个槽位。");
            this._API.addMoney(param1);
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      private function getBeastFn(param1:Object) : void
      {
         var _loc6_:Object = null;
         var _loc7_:Object = null;
         var _loc8_:XML = null;
         var _loc9_:Object = null;
         var _loc10_:Object = null;
         if(param1["ecode"] != 0)
         {
            if(param1.hasOwnProperty("direction"))
            {
               this._dataTools.slotErr = param1["direction"];
            }
            else if(param1.hasOwnProperty("errorType"))
            {
               if(param1["errorType"] != "validateCode")
               {
                  this._API.alertWindow("error","系统繁忙,请重试。");
               }
            }
            else
            {
               this._API.alertWindow("error","系统繁忙,请重试。");
            }
            return;
         }
         this._dataTools.slotIng = false;
         this._dataTools.maxslotid = param1["maxslotid"];
         var _loc2_:Object = param1.beasts;
         var _loc3_:Array = [];
         var _loc4_:int = 0;
         this.getFY = 0;
         if(_loc2_)
         {
            for(_loc6_ in _loc2_)
            {
               _loc7_ = _loc2_[_loc6_];
               if(_loc7_)
               {
                  _loc8_ = DataShell.getAnimalInfo(_loc7_["type"]);
                  _loc7_["slotstatus"] = 1;
                  _loc7_["index"] = _loc6_;
                  _loc7_["cName"] = _loc8_.@name;
                  _loc7_["saleMoney"] = _loc8_.@saleMoney;
                  if(_loc7_.status == 3)
                  {
                     _loc9_ = {
                        "type":_loc7_.type,
                        "slotid":_loc7_.index
                     };
                     DataTools.RewardList.push(_loc9_);
                  }
                  else if(_loc7_.status == 1)
                  {
                     ++this.getFY;
                  }
               }
               else
               {
                  _loc7_ = {};
                  _loc7_["slotstatus"] = 2;
                  _loc7_["index"] = _loc6_;
               }
               _loc4_++;
               _loc3_.push(_loc7_);
            }
         }
         if(DataTools.RewardList.length > 0 && this._hideFn is Function)
         {
            this._hideFn();
            this._hideFn = null;
         }
         var _loc5_:int = 0 + _loc4_;
         while(_loc5_ < DataTools.MaxSlot)
         {
            if(_loc5_ <= this._dataTools.maxslotid)
            {
               _loc10_ = {
                  "slotstatus":2,
                  "index":_loc5_
               };
               _loc3_.push(_loc10_);
            }
            else
            {
               _loc10_ = {
                  "slotstatus":0,
                  "index":_loc5_
               };
               _loc3_.push(_loc10_);
            }
            _loc5_++;
         }
         if(DataTools.RewardList.length > 0)
         {
            this.doReward();
         }
         else
         {
            this._dataTools.beastSlot = _loc3_;
         }
         this.showWildFLASH();
      }
      
      public function doEnterBeast(param1:BeastBase) : void
      {
         if(!param1)
         {
            return;
         }
         this.showReward(param1);
      }
      
      public function showReward(param1:BeastBase) : void
      {
         var _loc4_:Object = null;
         var _loc2_:Array = param1.bReturn;
         if(!_loc2_ || _loc2_.length == 0)
         {
            return;
         }
         var _loc3_:int = 0;
         while(_loc3_ < _loc2_.length)
         {
            if(_loc2_[_loc3_].status == 3)
            {
               _loc4_ = {
                  "slotid":_loc2_[_loc3_].id,
                  "type":_loc2_[_loc3_].type
               };
               DataTools.RewardList.push(_loc4_);
               this._dataTools.hasReward = "3";
            }
            _loc3_++;
         }
      }
      
      private function raiseFn(param1:Object) : void
      {
         var _loc2_:RaiseWindow = null;
         var _loc3_:BeastBase = null;
         if(param1["ecode"] == 0)
         {
            _loc2_ = new RaiseWindow();
            _loc2_.data = {
               "drop":param1.drop,
               "steal":param1["steal"],
               "moralexp":param1["moralexp"]
            };
            this._API.open(_loc2_,"AlertWindowTitle");
            this._API.addMoralexp(param1["moralexp"]);
            DataShell.getInstance().deleteNick(this._API.currentUser["uId"]);
            _loc3_ = DataShell.analyzerData(param1["beast"]);
            DataShell.getInstance().updateAnimal = _loc3_.info;
            --this.getFY;
            this.showWildFLASH();
            if(Boolean(param1["steal"]) && Boolean(param1["steal"]["cid"]))
            {
               this._API.reloadUserCrop = true;
               this._API.steal(param1["steal"]);
            }
            if(Boolean(param1["drop"]) && param1["drop"].length > 0)
            {
               this._API.reloadCrystal = true;
            }
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      public function getWildAnimals() : void
      {
         this._API.postRequest("cgi_farm_get_moralexp",null,this.moralFn,null,"mc");
      }
      
      private function adoptFn(param1:Object) : void
      {
         if(param1["ecode"] == 0)
         {
            this._API.floatWindow("领养成功，共花费" + Math.abs(param1["money"]) + "金币，领养了1个" + DataShell.getAnimalName(param1["post_data"]["type"]) + "。");
            this._API.addMoney(param1);
            ++this.getFY;
            this.showWildFLASH();
            this._dataTools.hasReward = "1";
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      public function doReward() : void
      {
         var _loc1_:Object = DataTools.RewardList.shift();
         var _loc2_:Array = DataTools.RewardList;
         if(_loc1_)
         {
            this.getReward(_loc1_.slotid,_loc1_.type);
         }
         if(DataTools.RewardList.length == 0)
         {
            this.showWildFLASH();
         }
         else
         {
            this._dataTools.hasReward = "3";
         }
      }
      
      public function getUserBeast(param1:Function = null) : void
      {
         this._hideFn = param1;
         if(DataTools.RewardList.length > 0)
         {
            this.doReward();
            if(this._hideFn is Function)
            {
               this._hideFn();
               this._hideFn = null;
            }
            return;
         }
         this._dataTools.slotIng = true;
         this._API.postRequest("cgi_farm_get_userbeast",{"ownerId":this._API.host["uId"]},this.getBeastFn,null,"mc");
      }
      
      private function moralFn(param1:Object) : void
      {
         var _loc2_:Array = null;
         var _loc3_:XMLList = null;
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         var _loc6_:Object = null;
         var _loc7_:XMLList = null;
         var _loc8_:Array = null;
         var _loc9_:String = null;
         var _loc10_:Object = null;
         if(param1["ecode"] == 0)
         {
            this._dataTools.moralexp = param1["moralexp"];
            _loc2_ = [];
            _loc3_ = this.iniData.beast.info;
            _loc4_ = _loc3_.length();
            _loc5_ = 0;
            while(_loc5_ < _loc4_)
            {
               if(_loc3_[_loc5_].@isDisplay == "1")
               {
                  _loc6_ = {
                     "type":_loc3_[_loc5_].@id,
                     "cName":_loc3_[_loc5_].@name,
                     "saleMoney":_loc3_[_loc5_].@saleMoney,
                     "raiseTimes":_loc3_[_loc5_].@raiseTimes,
                     "blood":_loc3_[_loc5_].@blood,
                     "needExp":_loc3_[_loc5_].@buyNeedExp,
                     "price":_loc3_[_loc5_].@price
                  };
                  _loc7_ = _loc3_[_loc5_].droprate;
                  _loc8_ = [];
                  for(_loc9_ in _loc7_)
                  {
                     _loc10_ = {
                        "type":_loc7_[_loc9_].@type,
                        "id":_loc7_[_loc9_].@id
                     };
                     _loc8_.push(_loc10_);
                  }
                  _loc6_.drop = _loc8_;
                  if(this._dataTools.moralexp < _loc3_[_loc5_].@buyNeedExp)
                  {
                     _loc6_["lock"] = true;
                  }
                  else
                  {
                     _loc6_["lock"] = false;
                  }
                  _loc2_.push(_loc6_);
               }
               _loc5_++;
            }
            this._dataTools.wildAnimals = _loc2_;
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      private function getReward(param1:int, param2:int) : void
      {
         this._API.postRequest("cgi_farm_reward_beast",{
            "slotid":param1,
            "type":param2
         },this.rewadFn,null,"mc");
      }
      
      public function openSlot(param1:int) : void
      {
         this._API.postRequest("cgi_farm_open_slot",{"slotid":param1},this.openSlotFn,null,"mc");
      }
      
      private function showWildFLASH() : void
      {
         this._dataTools.canReleaseNum = this.getFY;
         if(this.getFY > 0)
         {
            this._dataTools.hasReward = "1";
         }
         else
         {
            this._dataTools.hasReward = "";
         }
      }
      
      private function rewadFn(param1:Object) : void
      {
         var _loc2_:RewardWindow = null;
         if(param1["ecode"] == 0)
         {
            param1["type"] = param1["post_data"]["type"];
            _loc2_ = new RewardWindow();
            _loc2_.data = param1;
            _loc2_.conFirmFn = this.doReward;
            this._API.open(_loc2_,"AlertWindowTitle");
            this._API.addMoralexp(param1["moralexp"]);
            if(Boolean(param1["drop"]) && param1["drop"].length > 0)
            {
               this._API.reloadCrystal = true;
            }
         }
         else
         {
            this.showErr(param1);
         }
      }
      
      private function analyzerData(param1:Object) : BeastBase
      {
         var _loc2_:ParserBeast = new ParserBeast();
         var _loc3_:BeastBase = _loc2_.parse(param1) as BeastBase;
         return CmdSetup.getInstance().checkUpdate(_loc3_,true);
      }
      
      public function donateBeast(param1:int, param2:int) : void
      {
         this._API.postRequest("cgi_farm_donate_beast",{
            "slotid":param1,
            "type":param2
         },this.donatetFn,null,"mc");
      }
      
      private function checkSlotMoney(param1:int) : Boolean
      {
         var m:int = 0;
         var index:int = param1;
         m = int(this.iniData.slot.info.(@id == index).@price);
         if(this._API.host.money >= m)
         {
            return true;
         }
         return false;
      }
   }
}

