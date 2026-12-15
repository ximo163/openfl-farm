package com.qzone.allianceActivity.wildAdventure.model
{
   public class AdventureVO
   {
      
      public var startTime:Number;
      
      public var nowTimes:int;
      
      public var state:int;
      
      public var awards:Array;
      
      public function AdventureVO()
      {
         super();
      }
      
      public function getGate() : int
      {
         if(this.awards != null)
         {
            return this.awards.length;
         }
         return -1;
      }
      
      public function update(param1:Object) : void
      {
         if(param1.award_items)
         {
            this.awards.push(param1.award_items);
         }
         this.state = param1.risk_stat;
         this.nowTimes = param1.risk_time;
         this.startTime = param1.rish_stamp;
      }
      
      public function getState() : int
      {
         return this.state;
      }
      
      public function parseVO(param1:Object) : void
      {
         if(param1.award_pool)
         {
            this.awards = param1.award_pool;
         }
         else
         {
            this.awards = [];
         }
         this.state = param1.risk_stat;
         this.nowTimes = param1.risk_time;
         this.startTime = param1.risk_time_stamp;
      }
      
      public function getRewards() : Array
      {
         return this.awards;
      }
      
      public function getFreeGift() : Array
      {
         var _loc1_:Array = null;
         var _loc2_:Object = null;
         var _loc3_:Object = null;
         var _loc4_:int = 0;
         var _loc6_:int = 0;
         var _loc5_:int = 0;
         while(_loc5_ < this.awards.length)
         {
            _loc1_ = this.awards[_loc5_];
            _loc6_ = 0;
            while(_loc6_ < _loc1_.length)
            {
               _loc3_ = _loc1_[_loc6_];
               if(_loc3_.opt == 4)
               {
                  _loc2_ = _loc3_;
                  _loc4_ = _loc5_ * 3 + _loc6_;
                  break;
               }
               _loc6_++;
            }
            if(_loc2_)
            {
               break;
            }
            _loc5_++;
         }
         return [_loc2_,_loc4_];
      }
      
      public function getTimes() : int
      {
         return this.nowTimes;
      }
      
      public function getIsNextDay(param1:Number) : Boolean
      {
         var _loc2_:Date = new Date(this.startTime * 1000);
         var _loc3_:Date = new Date(param1 * 1000);
         return _loc2_.getMonth() == _loc3_.getMonth() && _loc2_.getDate() == _loc3_.getDate();
      }
   }
}

