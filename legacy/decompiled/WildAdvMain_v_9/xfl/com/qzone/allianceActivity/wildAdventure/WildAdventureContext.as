package com.qzone.allianceActivity.wildAdventure
{
   import com.qzone.allianceActivity.AbstractAllianceActivityContext;
   import com.qzone.allianceActivity.AllianceActivityInfo;
   import com.qzone.allianceActivity.framewrok.manager.ClickReportManager;
   import com.qzone.allianceActivity.wildAdventure.model.WildAdventureModel;
   import flash.display.MovieClip;
   import flash.external.ExternalInterface;
   import flash.system.Security;
   
   [SWF(width="500", height="375", backgroundColor="#869ca7", frameRate="24")]
   public class WildAdventureContext extends AbstractAllianceActivityContext
   {
      
      private var _config:AllianceActivityInfo;
      
      private var _model:WildAdventureModel;
      
      private var _controller:WildAdventureController;
      
      private var IconClass:Class = WildAdventureContext_IconClass;
      
      public function WildAdventureContext()
      {
         super();
         var _loc1_:String = ExternalInterface.call("top.window.location.href.toString");
         if(_loc1_ == null)
         {
            return;
         }
         if(Boolean(_loc1_.match("naozhong=muchang")) || Boolean(_loc1_.match("naozhong%3Dmuchang")))
         {
            ClickReportManager.reportClick("clickFromAgenda");
         }
      }
      
      override public function initialize(param1:AllianceActivityInfo) : void
      {
         this._config = param1;
         Security.allowDomain("*");
         this._controller = new WildAdventureController(this,this._config.source);
      }
      
      override public function execute(param1:String, param2:Object = null) : Object
      {
         var _loc3_:MovieClip = null;
         if(param1 == "openActivityWin")
         {
            this.openMainWindow();
         }
         if(param1 == "getEnterIcon")
         {
            _loc3_ = new this.IconClass() as MovieClip;
            appHelper.execute("addTip",{
               "target":_loc3_,
               "tip":"丛林寻宝"
            });
            this.showNewTip(_loc3_);
            return _loc3_;
         }
         return null;
      }
      
      private function showNewTip(param1:MovieClip) : void
      {
         var _loc2_:Date = new Date(Number(appHelper.execute("getServerTime")) * 1000);
         if(_loc2_.getMonth() == 7 && _loc2_.getDate() <= 27)
         {
            appHelper.execute("showNewTip",{
               "target":param1,
               "tip":"丛林搜寻新幼崽"
            });
         }
      }
      
      private function openMainWindow() : void
      {
         this._controller.openMainWindow();
      }
   }
}

