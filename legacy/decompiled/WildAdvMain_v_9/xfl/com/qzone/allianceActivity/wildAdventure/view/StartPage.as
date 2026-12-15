package com.qzone.allianceActivity.wildAdventure.view
{
   import com.qzone.allianceActivity.framewrok.utils.StylesManager;
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.external.ExternalInterface;
   
   public class StartPage extends Sprite
   {
      
      private var _page:Sprite;
      
      private var StartPageClass:Class = StartPage_StartPageClass;
      
      public function StartPage()
      {
         super();
         this._page = new this.StartPageClass() as Sprite;
         this.buildBtn(this._page["startBtn"]);
         addChild(this._page);
      }
      
      private function __startSrearch(param1:MouseEvent) : void
      {
         this._page["startBtn"].mouseEnabled = false;
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_SEARCH_CLICKED));
      }
      
      private function __onOut(param1:MouseEvent) : void
      {
         var _loc2_:Sprite = param1.currentTarget as Sprite;
         _loc2_.scaleX = _loc2_.scaleY = 1;
      }
      
      public function init(param1:int, param2:Boolean) : void
      {
         var _loc3_:int = 0;
         if(param2)
         {
            this._page["isYellowBtn"].visible = this._page["isYellowBtn"].buttonMode = true;
            this._page["notYellowBtn"].visible = false;
         }
         else
         {
            this._page["isYellowBtn"].visible = false;
            this._page["notYellowBtn"].visible = this._page["notYellowBtn"].buttonMode = true;
         }
         this._page["isYellowBtn"].addEventListener(MouseEvent.CLICK,this.__gotoYellow);
         this._page["notYellowBtn"].addEventListener(MouseEvent.CLICK,this.__gotoYellow);
         if(param2 && param1 == 2 || !param2 && param1 == 1)
         {
            this._page["startBtn"].timesTxt.text = "0";
            this._page["startBtn"].startTxt.text = "明天再来";
            this.setBtnOff(this._page["startBtn"] as Sprite);
            return;
         }
         this.setBtnOn(this._page["startBtn"]);
         if(param2)
         {
            _loc3_ = 2 - param1;
         }
         else
         {
            _loc3_ = 1;
         }
         this._page["startBtn"].timesTxt.text = String(_loc3_);
         this._page["startBtn"].startTxt.text = "开始冒险";
      }
      
      private function __onOver(param1:MouseEvent) : void
      {
         var _loc2_:Sprite = param1.currentTarget as Sprite;
         _loc2_.scaleX = _loc2_.scaleY = 1.1;
      }
      
      private function setBtnOff(param1:Sprite) : void
      {
         param1.mouseEnabled = false;
         param1.filters = StylesManager.getGrayFilter();
      }
      
      private function __gotoYellow(param1:MouseEvent) : void
      {
         if(ExternalInterface.available)
         {
            ExternalInterface.call("window.open","");
         }
      }
      
      private function setBtnOn(param1:Sprite) : void
      {
         param1.mouseEnabled = true;
         param1.filters = [];
      }
      
      private function buildBtn(param1:Sprite) : void
      {
         param1.buttonMode = true;
         param1.mouseChildren = false;
         param1.addEventListener(MouseEvent.ROLL_OVER,this.__onOver);
         param1.addEventListener(MouseEvent.ROLL_OUT,this.__onOut);
         param1.addEventListener(MouseEvent.CLICK,this.__startSrearch);
      }
   }
}

