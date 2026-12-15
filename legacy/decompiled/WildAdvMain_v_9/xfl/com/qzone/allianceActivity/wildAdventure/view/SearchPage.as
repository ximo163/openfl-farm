package com.qzone.allianceActivity.wildAdventure.view
{
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.utils.clearTimeout;
   import flash.utils.setTimeout;
   
   public class SearchPage extends Sprite
   {
      
      private var SearchPageClass:Class = SearchPage_SearchPageClass;
      
      private var _holders:Vector.<Sprite>;
      
      private var _flashOK:Boolean = false;
      
      private var _page:Sprite;
      
      private var _timerMark:int;
      
      private var _searchMCs:Vector.<MovieClip>;
      
      private var _data:Array = null;
      
      private var _showMCs:Vector.<MovieClip>;
      
      private var SearchMCClass:Class = SearchPage_SearchMCClass;
      
      public function SearchPage()
      {
         super();
         this._page = new this.SearchPageClass() as Sprite;
         this._holders = new Vector.<Sprite>(3,true);
         this._holders[0] = this._page["item1"];
         this._holders[1] = this._page["item2"];
         this._holders[2] = this._page["item3"];
         addChild(this._page);
      }
      
      private function removeChildren(param1:Sprite) : void
      {
         while(param1.numChildren > 0)
         {
            param1.removeChildAt(0);
         }
      }
      
      private function flashOK() : void
      {
         this._flashOK = true;
         clearTimeout(this._timerMark);
         if(this._data)
         {
            this.showAwards();
         }
      }
      
      public function setRewards(param1:Array) : void
      {
         this._data = param1;
         if(this._flashOK)
         {
            this.showAwards();
         }
      }
      
      private function showAwards() : void
      {
         var _loc1_:MovieClip = null;
         this._flashOK = false;
         this._data = null;
         var _loc2_:int = 0;
         while(_loc2_ < 3)
         {
            _loc1_ = this._searchMCs[_loc2_];
            _loc1_.gotoAndStop(1);
            _loc2_++;
         }
         this.showNextPage();
      }
      
      public function play() : void
      {
         var _loc1_:int = 0;
         var _loc2_:MovieClip = null;
         var _loc3_:Sprite = null;
         this._timerMark = setTimeout(this.flashOK,2000);
         if(!this._searchMCs)
         {
            this._searchMCs = new Vector.<MovieClip>(3,true);
            _loc1_ = 0;
            while(_loc1_ < 3)
            {
               _loc2_ = new this.SearchMCClass();
               _loc2_.gotoAndStop(1);
               this._searchMCs[_loc1_] = _loc2_;
               _loc1_++;
            }
         }
         _loc1_ = 0;
         while(_loc1_ < 3)
         {
            _loc3_ = this._holders[_loc1_];
            this.removeChildren(_loc3_);
            _loc2_ = this._searchMCs[_loc1_];
            _loc2_.gotoAndPlay(1);
            _loc2_.x = -0.5 * _loc2_.width;
            _loc2_.y = -0.5 * _loc2_.height;
            _loc3_.addChild(_loc2_);
            _loc1_++;
         }
      }
      
      private function showNextPage() : void
      {
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_SHOW_NEXT_PAGE));
      }
   }
}

