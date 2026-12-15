package com.qzone.allianceActivity.wildAdventure.view
{
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.external.ExternalInterface;
   
   public class ShareWin extends Sprite
   {
      
      private var _desText:String;
      
      private var ShareClass:Class = ShareWin_ShareClass;
      
      private var _win:Sprite;
      
      public function ShareWin()
      {
         super();
         this._win = new this.ShareClass();
         this._win["tipTxt"].text = "";
         this._win["shutBtn"].buttonMode = true;
         this._win["shutBtn"].addEventListener(MouseEvent.CLICK,this.__shut);
         this._win["shareBtn"].addEventListener(MouseEvent.CLICK,this.__share);
         addChild(this._win);
      }
      
      private function __shut(param1:MouseEvent = null) : void
      {
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_SHUT_WIN));
      }
      
      private function __share(param1:MouseEvent) : void
      {
         this.__shut();
         var _loc2_:String = "cgi_qzshare_onekey";
         _loc2_ += "url=" + encodeURIComponent("");
         _loc2_ += "&desc=" + encodeURIComponent("不可思议！在牧场丛林冒险中找到了" + this._desText + "，只花了200Q点，就全部拿到，太开心了！");
         _loc2_ += "&summary=" + encodeURIComponent("快来QQ牧场玩丛林寻宝吧~各种意想不到的惊喜，金币、经验、道具、凶猛的野生动物……超级刺激！");
         _loc2_ += "&title=" + encodeURIComponent("牧场丛林寻宝活动！太值了！");
         _loc2_ += "&site=" + encodeURIComponent("QQ牧场");
         _loc2_ += "&pics=" + encodeURIComponent("http://appimg.qq.com/mc/icon/wildAdvanture2.jpg");
         if(ExternalInterface.available)
         {
            ExternalInterface.call("window.open",_loc2_);
         }
      }
      
      public function setText(param1:String, param2:String) : void
      {
         this._desText = param2;
         this._win["tipTxt"].htmlText = "购买成功！获得" + param1 + "，赶快和好友一起分享吧~";
      }
   }
}

