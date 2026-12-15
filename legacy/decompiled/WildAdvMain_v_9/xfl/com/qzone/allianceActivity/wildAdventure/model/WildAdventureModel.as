package com.qzone.allianceActivity.wildAdventure.model
{
   import com.qzone.allianceActivity.framewrok.manager.JSAPI;
   import com.qzone.allianceActivity.wildAdventure.WildAdventureContext;
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import flash.events.EventDispatcher;
   import flash.external.ExternalInterface;
   import flash.utils.Dictionary;
   
   public class WildAdventureModel extends EventDispatcher
   {
      
      public static const STATE_START:int = 1;
      
      public static const STATE_SEARCHING:int = 2;
      
      public static const STATE_GOT_ONE:int = 3;
      
      public static const STATE_GOT_ALL:int = 4;
      
      private var _agendaUrl:String;
      
      private var _sendServerUrl:String;
      
      private var adventureVO:AdventureVO;
      
      private const URL_QZONE:String = "";
      
      private const AGENDA_URL:String = "";
      
      private var _config:XML;
      
      private const AGENDA_PENGYOU_URL:String = "";
      
      private var _context:WildAdventureContext;
      
      private const URL_PENGYOU:String = "http://www.pengyou.com/index.php?mod=appmanager&act=openapp&type=qzone&appid=358&islite=true&via=DLJ&naozhong=muchang";
      
      public function WildAdventureModel(param1:WildAdventureContext, param2:XML)
      {
         super();
         this._context = param1;
         this._config = param2;
         if(JSAPI.isQzone)
         {
            this._agendaUrl = this.AGENDA_URL;
            this._sendServerUrl = this.URL_QZONE;
         }
         else
         {
            this._agendaUrl = this.AGENDA_PENGYOU_URL;
            this._sendServerUrl = this.URL_PENGYOU;
         }
      }
      
      public function get nowGate() : int
      {
         if(this.adventureVO)
         {
            return this.adventureVO.getGate();
         }
         return -1;
      }
      
      private function __onSearchOk(param1:Object) : void
      {
         if(param1.ecode == 0)
         {
            this.adventureVO.update(param1);
            dispatchEvent(new WildAdventureEvent(WildAdventureEvent.MODEL_SEARCH_OK));
         }
      }
      
      private function __onFreeGetOk(param1:Object) : void
      {
         var _loc2_:Object = null;
         if(param1.ecode == 0)
         {
            this.adventureVO.parseVO(param1);
            dispatchEvent(new WildAdventureEvent(WildAdventureEvent.MODEL_FREE_GET));
            _loc2_ = this.adventureVO.getFreeGift()[0];
            _loc2_.cnt = _loc2_.val;
            this._context.appHelper.acceptRewards([_loc2_]);
         }
      }
      
      private function __onInitOK(param1:Object) : void
      {
         if(!this.adventureVO)
         {
            this.adventureVO = new AdventureVO();
         }
         if(param1.ecode == 0)
         {
            this.adventureVO.parseVO(param1);
            dispatchEvent(new WildAdventureEvent(WildAdventureEvent.MODEL_INITED));
         }
      }
      
      public function QBGet() : void
      {
         this._context.appHelper.execute("sendRequest",{
            "url":"cgi_pasture_shop_pay",
            "params":{
               "appid":this._context.appId,
               "payType":1,
               "payitem":"310001-1-丛林寻宝"
            },
            "callBack":this.__onQBBuy
         });
      }
      
      public function quit() : void
      {
         this._context.appHelper.execute("sendRequest",{
            "url":"cgi_risk_cancel_award",
            "params":{"appid":this._context.appId},
            "callBack":this.__onQuit
         });
      }
      
      public function init() : void
      {
         this.adventureVO = null;
         this._context.appHelper.execute("sendRequest",{
            "url":"cgi_risk_get_info",
            "params":{"appid":this._context.appId},
            "callBack":this.__onInitOK
         });
      }
      
      public function freeGet() : void
      {
         this._context.appHelper.execute("sendRequest",{
            "url":"cgi_risk_collect_single_award",
            "params":{"appid":this._context.appId},
            "callBack":this.__onFreeGetOk
         });
      }
      
      public function getRewardsTip(param1:Array, param2:String) : String
      {
         var _loc5_:Array = null;
         var _loc6_:Object = null;
         var _loc7_:String = null;
         var _loc14_:int = 0;
         var _loc3_:String = "";
         var _loc4_:Dictionary = new Dictionary();
         var _loc8_:int = 0;
         while(_loc8_ < param1.length)
         {
            _loc5_ = param1[_loc8_];
            _loc14_ = 0;
            while(_loc14_ < 3)
            {
               _loc6_ = _loc5_[_loc14_];
               if(_loc6_.opt != 4)
               {
                  _loc7_ = _loc6_.type + "_" + _loc6_.id;
                  if(_loc4_[_loc7_] != null)
                  {
                     _loc4_[_loc7_].val += int(_loc6_.val);
                  }
                  else
                  {
                     _loc4_[_loc7_] = {
                        "type":_loc6_.type,
                        "id":_loc6_.id,
                        "val":_loc6_.val
                     };
                  }
               }
               _loc14_++;
            }
            _loc8_++;
         }
         var _loc9_:String = "";
         var _loc10_:String = "";
         var _loc11_:String = "";
         var _loc12_:String = "";
         var _loc13_:String = "";
         for each(_loc6_ in _loc4_)
         {
            if(_loc6_.type == 1)
            {
               _loc9_ += this.getItemTip(_loc6_,param2) + "、";
            }
            else if(_loc6_.type == 6 || _loc6_.type == 20)
            {
               _loc10_ += this.getItemTip(_loc6_,param2) + "、";
            }
            else if(_loc6_.type == 7 || _loc6_.type == 12)
            {
               _loc12_ += this.getItemTip(_loc6_,param2) + "、";
            }
            else if(_loc6_.type == 5)
            {
               if(_loc6_.id == 101)
               {
                  _loc13_ += this.getItemTip(_loc6_,param2) + "、";
               }
               else
               {
                  _loc11_ += this.getItemTip(_loc6_,param2) + "、";
               }
            }
         }
         if(_loc9_.length)
         {
            _loc3_ += _loc9_;
         }
         if(_loc10_.length)
         {
            _loc3_ += _loc10_;
         }
         if(_loc11_.length)
         {
            _loc3_ += _loc11_;
         }
         if(_loc12_.length)
         {
            _loc3_ += _loc12_;
         }
         if(_loc13_.length)
         {
            _loc3_ += _loc13_;
         }
         return _loc3_.slice(0,_loc3_.length - 1);
      }
      
      private function __onQBBuy(param1:Object) : void
      {
         var _loc2_:int = 0;
         if(param1.ecode == 0 && param1.url_params != null)
         {
            this._context.appHelper.execute("addJSCallBack",{
               "funcName":"setBoughtRes",
               "calBack":this.__onQBBuyOK
            });
            _loc2_ = int(this._context.appHelper.execute("sandBox"));
            ExternalInterface.call("SwfAppLib.pay.showBuy",param1["url_params"],_loc2_ == 1 ? true : false);
         }
      }
      
      public function get nowTimes() : int
      {
         if(this.adventureVO)
         {
            return this.adventureVO.getTimes();
         }
         return -1;
      }
      
      public function get state() : int
      {
         if(this.adventureVO)
         {
            return this.adventureVO.getState();
         }
         return -1;
      }
      
      public function getName(param1:String, param2:String) : String
      {
         var _loc4_:XML = null;
         var _loc3_:String = "";
         for each(_loc4_ in this._config.rewards.i)
         {
            if(_loc4_.@type == param1 && _loc4_.@id == param2)
            {
               _loc3_ = _loc4_.@name;
               break;
            }
         }
         return _loc3_;
      }
      
      public function deleteAgenda(param1:Function = null) : void
      {
         var _loc2_:String = this._agendaUrl + "my_calendar_agenda_batch_del";
         var _loc3_:Object = {
            "title":"QQ牧场大寻宝，每天都可以领取宝贝，赶快参加吧~",
            "src":1,
            "scope":8
         };
         _loc3_["uin"] = this._context.appHelper.loginUin;
         this._context.appHelper.execute("sendRequest",{
            "url":_loc2_,
            "params":_loc3_,
            "callBack":param1
         });
      }
      
      public function isNextDay(param1:Number) : Boolean
      {
         return this.adventureVO.getIsNextDay(param1);
      }
      
      public function get rewards() : Array
      {
         if(this.adventureVO)
         {
            return this.adventureVO.getRewards();
         }
         return [];
      }
      
      public function addAgenda(param1:Function = null) : void
      {
         var _loc2_:String = this._agendaUrl + "my_calendar_agenda_batch_add";
         var _loc3_:Object = {
            "src":1,
            "scope":8
         };
         _loc3_["uin"] = this._context.appHelper.loginUin;
         var _loc4_:int = 0;
         while(_loc4_ < 8)
         {
            _loc3_["begin" + _loc4_] = "2012-08-" + (24 + _loc4_) + " 08:30:00";
            _loc3_["end" + _loc4_] = "2012-08-" + (24 + _loc4_) + " 08:30:00";
            _loc3_["title" + _loc4_] = "QQ牧场大寻宝，每天都可以领取宝贝，赶快参加吧~";
            _loc3_["type" + _loc4_] = 1;
            _loc3_["allday" + _loc4_] = 0;
            _loc3_["cycle" + _loc4_] = 0;
            _loc3_["url" + _loc4_] = this._sendServerUrl;
            _loc3_["days" + _loc4_] = 0;
            _loc3_["remind" + _loc4_] = 0;
            _loc3_["notify" + _loc4_] = 16;
            _loc4_++;
         }
         var _loc5_:int = 0;
         while(_loc5_ < 6)
         {
            _loc3_["begin" + (8 + _loc5_)] = "2012-09-" + (1 + _loc5_) + " 08:30:00";
            _loc3_["end" + (8 + _loc5_)] = "2012-09-" + (1 + _loc5_) + " 08:30:00";
            _loc3_["title" + (8 + _loc5_)] = "QQ牧场大寻宝，每天都可以领取宝贝，赶快参加吧~";
            _loc3_["type" + (8 + _loc5_)] = 1;
            _loc3_["allday" + (8 + _loc5_)] = 0;
            _loc3_["cycle" + (8 + _loc5_)] = 0;
            _loc3_["url" + (8 + _loc5_)] = this._sendServerUrl;
            _loc3_["days" + (8 + _loc5_)] = 0;
            _loc3_["remind" + (8 + _loc5_)] = 0;
            _loc3_["notify" + (8 + _loc5_)] = 16;
            _loc5_++;
         }
         this._context.appHelper.execute("sendRequest",{
            "url":_loc2_,
            "params":_loc3_,
            "callBack":param1
         });
      }
      
      public function inquireAgenda(param1:Function = null) : void
      {
         var _loc2_:String = this._agendaUrl + "my_calendar_agenda_batch_get";
         var _loc3_:Object = {
            "title":"QQ牧场大寻宝，每天都可以领取宝贝，赶快参加吧~",
            "src":"0",
            "scope":"8",
            "uin":this._context.appHelper.loginUin
         };
         this._context.appHelper.execute("sendRequest",{
            "url":_loc2_,
            "params":_loc3_,
            "callBack":param1
         });
      }
      
      public function search() : void
      {
         this._context.appHelper.execute("sendRequest",{
            "url":"cgi_risk_break_checkpoint",
            "params":{
               "appid":this._context.appId,
               "level":this.nowGate + 1
            },
            "callBack":this.__onSearchOk
         });
      }
      
      public function getItemFloatTip(param1:Object) : String
      {
         var _loc2_:String = "";
         if(param1.type == 1)
         {
            _loc2_ = "只";
         }
         else if(param1.type == 7 || param1.type == 12)
         {
            _loc2_ = "个";
         }
         else if(param1.type == 5 && param1.id == 101)
         {
            _loc2_ = "天";
         }
         return "恭喜您，抽到了" + this.getName(param1.type,param1.id) + param1.val + _loc2_ + "!\n其他17件宝贝可以200Q点买下哦~";
      }
      
      public function get inited() : Boolean
      {
         return this.adventureVO == null ? false : true;
      }
      
      private function __onQBBuyOK(param1:Object) : void
      {
         var _loc4_:Array = null;
         var _loc5_:Object = null;
         var _loc7_:int = 0;
         var _loc2_:Array = this.adventureVO.awards;
         var _loc3_:Array = [];
         var _loc6_:int = 0;
         while(_loc6_ < _loc2_.length)
         {
            _loc4_ = _loc2_[_loc6_];
            _loc7_ = 0;
            while(_loc7_ < 3)
            {
               _loc5_ = _loc4_[_loc7_];
               if(_loc5_.opt != 4)
               {
                  _loc5_.cnt = _loc5_.val;
                  _loc3_.push(_loc5_);
               }
               _loc7_++;
            }
            _loc6_++;
         }
         this._context.appHelper.acceptRewards(_loc3_);
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.MODEL_QB_GET));
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.MODEL_ADVANTURE_END));
      }
      
      public function getItemTip(param1:Object, param2:String) : String
      {
         var _loc3_:String = "";
         if(param1.type == 1)
         {
            _loc3_ = "只";
         }
         else if(param1.type == 7 || param1.type == 12)
         {
            _loc3_ = "个";
         }
         else if(param1.type == 5 && param1.id == 101)
         {
            _loc3_ = "天";
         }
         return this.getName(param1.type,param1.id) + (param2 == "" ? "" : "<font color=\'" + param2 + "\'>") + param1.val + (param2 == "" ? "" : "</font>") + _loc3_;
      }
      
      private function __onQuit(param1:Object) : void
      {
         if(param1.ecode == 0)
         {
            dispatchEvent(new WildAdventureEvent(WildAdventureEvent.MODEL_ADVANTURE_END));
         }
      }
      
      public function get freeGift() : Array
      {
         return this.adventureVO.getFreeGift();
      }
   }
}

