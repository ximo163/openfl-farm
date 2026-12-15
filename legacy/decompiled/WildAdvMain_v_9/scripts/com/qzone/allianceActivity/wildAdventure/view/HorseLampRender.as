package com.qzone.allianceActivity.wildAdventure.view
{
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.EventDispatcher;
   import flash.events.TimerEvent;
   import flash.utils.Timer;
   
   public class HorseLampRender extends EventDispatcher
   {
      
      private var _items:Vector.<Sprite>;
      
      private var _randomTimes:int;
      
      private var _timer:Timer;
      
      private var _gift:Object;
      
      private var _nowTickNum:int;
      
      private var _gearTickNum:int;
      
      private var _speedGears:int;
      
      private var _nowItemIndex:int;
      
      private var _itemIndexStep:int;
      
      private var _targetItemIndex:int;
      
      private var _showOK:Boolean;
      
      private var _lampBG:MovieClip;
      
      public function HorseLampRender(param1:Vector.<Sprite>, param2:MovieClip, param3:int = 80)
      {
         super();
         this._items = param1;
         this._lampBG = param2;
         this._timer = new Timer(param3);
         this._timer.addEventListener(TimerEvent.TIMER,this.__onTick);
         this._timer.stop();
      }
      
      private function __onTick(param1:TimerEvent = null) : void
      {
         if(this._speedGears == 1)
         {
            this.toNextLamp();
            if(!this._showOK && this._nowTickNum == this._randomTimes)
            {
               this._showOK = true;
            }
            if(this._showOK && this._targetItemIndex >= 0)
            {
               this._speedGears = 3;
               this._showOK = false;
               this._randomTimes = int(Math.random() * 4) + 8;
               this._nowTickNum = 0;
               this._gearTickNum = 0;
            }
            ++this._nowTickNum;
         }
         else
         {
            if(!this._showOK && this._nowTickNum == this._randomTimes)
            {
               this._showOK = true;
            }
            if(this._gearTickNum == this._speedGears)
            {
               this.toNextLamp(this._showOK);
               this._gearTickNum = 0;
               ++this._nowTickNum;
            }
            ++this._gearTickNum;
         }
      }
      
      public function startRun() : void
      {
         this._speedGears = 1;
         this._gearTickNum = 0;
         this._nowTickNum = 0;
         this._randomTimes = int(Math.random() * 10) + 18;
         this._showOK = false;
         this._nowItemIndex = 0;
         this._targetItemIndex = -1;
         this._itemIndexStep = 1;
         this._timer.start();
         this.__onTick();
      }
      
      private function toNextLamp(param1:Boolean = false) : void
      {
         var _loc2_:Sprite = this._items[this._nowItemIndex];
         _loc2_.addChildAt(this._lampBG,1);
         if(param1 && this._nowItemIndex == this._targetItemIndex)
         {
            this._timer.stop();
            this._lampBG.gotoAndPlay(1);
            this._lampBG.addEventListener(Event.ENTER_FRAME,this.__onEnterFrame);
            dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_LAMP_OK,this._gift));
         }
         if(this._nowItemIndex == 8)
         {
            this._nowItemIndex = 18;
            this._itemIndexStep = -1;
         }
         if(this._nowItemIndex == 9)
         {
            this._nowItemIndex = -1;
            this._itemIndexStep = 1;
         }
         this._nowItemIndex += this._itemIndexStep;
      }
      
      private function __onEnterFrame(param1:Event) : void
      {
         var _loc2_:MovieClip = param1.currentTarget as MovieClip;
         if(_loc2_.currentFrame == _loc2_.totalFrames)
         {
            _loc2_.removeEventListener(Event.ENTER_FRAME,this.__onEnterFrame);
            _loc2_.gotoAndStop(1);
         }
      }
      
      public function setReward(param1:Object, param2:int) : void
      {
         this._targetItemIndex = param2;
         this._gift = param1;
      }
   }
}

