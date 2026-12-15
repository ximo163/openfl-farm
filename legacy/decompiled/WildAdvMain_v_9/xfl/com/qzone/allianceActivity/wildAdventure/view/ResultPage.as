package com.qzone.allianceActivity.wildAdventure.view
{
   import com.greensock.TimelineLite;
   import com.greensock.TweenLite;
   import com.qzone.allianceActivity.wildAdventure.WildAdventureController;
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import com.qzone.allianceActivity.wildAdventure.model.WildAdventureModel;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   
   public class ResultPage extends Sprite
   {
      
      private var _items:Vector.<Sprite>;
      
      private var _controller:WildAdventureController;
      
      private var _horseLampRender:HorseLampRender;
      
      private var LampClass:Class = ResultPage_LampClass;
      
      private var ResultPageClass:Class = ResultPage_ResultPageClass;
      
      private var _page:Sprite;
      
      private var _lamp:MovieClip;
      
      private var _isInit:Boolean = false;
      
      private var LampBGClass:Class = ResultPage_LampBGClass;
      
      private var _lampBG:MovieClip;
      
      public function ResultPage(param1:WildAdventureController)
      {
         var _loc2_:Sprite = null;
         super();
         this._controller = param1;
         this._page = new this.ResultPageClass();
         this._items = new Vector.<Sprite>(18,true);
         var _loc3_:int = 1;
         while(_loc3_ <= 18)
         {
            _loc2_ = this._page["item" + _loc3_];
            this._items[_loc3_ - 1] = _loc2_;
            _loc2_.mouseChildren = false;
            _loc3_++;
         }
         this._page["searchNextBtn"].addEventListener(MouseEvent.CLICK,this.__searchNext);
         this._page["freeBtn"].addEventListener(MouseEvent.CLICK,this.__freeGet);
         this._page["buyBtn"].addEventListener(MouseEvent.CLICK,this.__qbGet);
         this._page["quitBtn"].addEventListener(MouseEvent.CLICK,this.__quit);
         addChild(this._page);
      }
      
      private function __onTweenOK(param1:Sprite, param2:TimelineLite) : void
      {
         this._page["searchNextBtn"].mouseEnabled = true;
         TweenLite.killTweensOf(param1,true);
         param2.killTweensOf(param1,true);
      }
      
      private function clear() : void
      {
         var _loc1_:Sprite = null;
         var _loc2_:int = 0;
         while(_loc2_ < 18)
         {
            _loc1_ = this._items[_loc2_];
            this.setItem(_loc1_,null);
            _loc2_++;
         }
         if(this._lampBG)
         {
            this._lampBG.gotoAndStop(1);
            if(this._lampBG.parent)
            {
               this._lampBG.parent.removeChild(this._lampBG);
            }
         }
      }
      
      public function init(param1:Array) : void
      {
         var _loc2_:Sprite = null;
         var _loc3_:Array = null;
         var _loc4_:Object = null;
         var _loc6_:int = 0;
         this._isInit = true;
         this.clear();
         var _loc5_:int = 0;
         while(_loc5_ < 6)
         {
            _loc3_ = param1[_loc5_];
            if(!_loc3_)
            {
               break;
            }
            _loc6_ = 0;
            while(_loc6_ < 3)
            {
               _loc2_ = this._items[_loc5_ * 3 + _loc6_];
               if(_loc3_ != null)
               {
                  _loc4_ = _loc3_[_loc6_];
                  this.setItem(_loc2_,_loc4_);
               }
               _loc6_++;
            }
            _loc5_++;
         }
         this.refreshBtns();
         this._isInit = false;
      }
      
      private function refreshBtns() : void
      {
         var _loc1_:int = this._controller.model.state;
         if(_loc1_ == WildAdventureModel.STATE_SEARCHING)
         {
            this._page["searchNextBtn"].visible = true;
            this._page["freeBtn"].visible = false;
            this._page["buyBtn"].visible = false;
            this._page["quitBtn"].visible = false;
         }
         else if(_loc1_ == WildAdventureModel.STATE_GOT_ONE)
         {
            this._page["searchNextBtn"].visible = false;
            this._page["freeBtn"].visible = true;
            this._page["buyBtn"].visible = false;
            this._page["quitBtn"].visible = false;
         }
         else if(_loc1_ == WildAdventureModel.STATE_GOT_ALL)
         {
            this._page["searchNextBtn"].visible = false;
            this._page["freeBtn"].visible = false;
            this._page["buyBtn"].visible = true;
            this._page["quitBtn"].visible = true;
         }
         var _loc2_:String = "";
         if(_loc1_ == WildAdventureModel.STATE_SEARCHING)
         {
            _loc2_ = "恭喜您，发现";
            _loc2_ += this._controller.model.getRewardsTip(this._controller.model.rewards,"#FFFF22");
            _loc2_ += "。下一站还有更多惊喜哦~";
         }
         else if(_loc1_ == WildAdventureModel.STATE_GOT_ONE)
         {
            _loc2_ = "恭喜您，发现";
            _loc2_ += this._controller.model.getRewardsTip(this._controller.model.rewards,"#FFFF22");
            _loc2_ += "。可以抽奖领走一个啦~";
         }
         else if(_loc1_ == WildAdventureModel.STATE_GOT_ALL)
         {
            _loc2_ = "恭喜您，抽到了";
            _loc2_ += this._controller.model.getItemTip(this._controller.model.freeGift[0],"#FFFF22");
            _loc2_ += "，已放入您的背包。\n其他17件珍稀宝贝仅需200Q点就可以全部买下，或者放回丛林，返回牧场开始下次寻宝。";
         }
         if(Boolean(this._controller.model.freeGift[0]) && !this._isInit)
         {
            this._controller.context.appHelper.showBubbleMessage(this._controller.model.getItemFloatTip(this._controller.model.freeGift[0]));
         }
         this._page["tipTxt"].htmlText = _loc2_;
      }
      
      private function __onLampOK(param1:WildAdventureEvent) : void
      {
         this._page["freeBtn"].mouseEnabled = true;
         this.refreshBtns();
      }
      
      private function setItem(param1:Sprite, param2:Object) : void
      {
         var _loc3_:Class = null;
         var _loc4_:Sprite = null;
         this.removeChildren(param1["holder"]);
         if(param2)
         {
            param1["blankIcon"].visible = false;
            _loc3_ = IconResource["Wild_Icon_" + param2.type + "_" + param2.id];
            if(_loc3_ != null)
            {
               _loc4_ = new _loc3_() as Sprite;
            }
            else
            {
               _loc4_ = new Sprite();
            }
            _loc4_.x = -0.5 * _loc4_.width;
            _loc4_.y = -0.5 * _loc4_.height;
            param1["holder"].addChild(_loc4_);
            param1["numTxt"].text = "" + param2.val;
            this._controller.context.appHelper.execute("addTip",{
               "target":param1,
               "tip":this._controller.model.getName(param2.type,param2.id)
            });
            if(param2.opt == 4)
            {
               if(!this._lampBG)
               {
                  this._lampBG = new this.LampBGClass() as MovieClip;
                  this._lampBG.gotoAndStop(1);
               }
               param1.addChildAt(this._lampBG,1);
            }
         }
         else
         {
            param1["blankIcon"].visible = true;
            param1["numTxt"].text = "";
            this._controller.context.appHelper.execute("removeTip",{"target":param1});
         }
      }
      
      private function __searchNext(param1:MouseEvent) : void
      {
         this._page["searchNextBtn"].mouseEnabled = false;
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_SEARCH_CLICKED));
      }
      
      private function removeChildren(param1:Sprite) : void
      {
         while(param1.numChildren > 0)
         {
            param1.removeChildAt(0);
         }
      }
      
      private function __qbGet(param1:MouseEvent) : void
      {
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_QB_GET));
      }
      
      private function __freeGet(param1:MouseEvent) : void
      {
         this._page["freeBtn"].mouseEnabled = false;
         if(!this._horseLampRender)
         {
            if(!this._lampBG)
            {
               this._lampBG = new this.LampBGClass() as MovieClip;
               this._lampBG.gotoAndStop(1);
            }
            this._horseLampRender = new HorseLampRender(this._items,this._lampBG);
            this._horseLampRender.addEventListener(WildAdventureEvent.VIEW_LAMP_OK,this.__onLampOK);
         }
         this._horseLampRender.startRun();
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_FREE_GET));
      }
      
      public function onFreeGet(param1:Object, param2:int) : void
      {
         this._horseLampRender.setReward(param1,param2);
      }
      
      private function __quit(param1:MouseEvent) : void
      {
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_QUIT));
      }
      
      public function playNewAdd(param1:Array) : void
      {
         var _loc2_:TimelineLite = null;
         var _loc3_:Sprite = null;
         if(param1.length == 1)
         {
            this.clear();
         }
         var _loc4_:Array = param1[param1.length - 1];
         var _loc5_:int = (param1.length - 1) * 3;
         var _loc6_:int = 0;
         while(_loc6_ < 3)
         {
            _loc3_ = this._items[_loc5_ + _loc6_];
            this.setItem(_loc3_,_loc4_[_loc6_]);
            _loc2_ = new TimelineLite();
            _loc2_.append(new TweenLite(_loc3_["holder"],0.3,{
               "scaleX":1.5,
               "scaleY":1.5
            }));
            _loc2_.append(new TweenLite(_loc3_["holder"],0.3,{
               "scaleX":1,
               "scaleY":1,
               "onComplete":this.__onTweenOK,
               "onCompleteParams":[_loc3_["holder"],_loc2_]
            }));
            _loc2_.restart();
            _loc6_++;
         }
         this.refreshBtns();
      }
   }
}

