package com.qzone.allianceActivity.wildAdventure.view
{
   import com.qzone.allianceActivity.framewrok.manager.ClickReportManager;
   import com.qzone.allianceActivity.framewrok.utils.StylesManager;
   import com.qzone.allianceActivity.wildAdventure.WildAdventureEvent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.external.ExternalInterface;
   import flash.utils.Dictionary;
   
   public class MainWindow extends Sprite
   {
      
      private var _haveAgenda:Boolean = false;
      
      private var MainPanelClass:Class = MainWindow_MainPanelClass;
      
      private var _window:Sprite;
      
      private var _gatesDic:Dictionary;
      
      public function MainWindow()
      {
         super();
         this._window = new this.MainPanelClass() as Sprite;
         addChild(this._window);
         this.initGateView();
         this.initListener();
         this._window["agendaBtn"]["tips"].visible = false;
         this._window["agendaBtn"]["agendaMc"].stop();
         (this._window["agendaBtn"]["agendaMc"] as MovieClip).buttonMode = true;
         (this._window["agendaBtn"]["tips"]["appleBtn"] as MovieClip).buttonMode = true;
         (this._window["agendaBtn"]["tips"]["androidBtn"] as MovieClip).buttonMode = true;
      }
      
      private function initGateView() : void
      {
         var _loc1_:Sprite = null;
         this._gatesDic = new Dictionary();
         var _loc2_:int = 1;
         while(_loc2_ <= 6)
         {
            _loc1_ = this._window["gate" + _loc2_] as Sprite;
            this._gatesDic["gate" + _loc2_] = _loc1_;
            _loc1_ = this._window["gate" + _loc2_ + "On"] as Sprite;
            (_loc1_ as MovieClip).gotoAndStop(1);
            _loc1_.visible = false;
            this._gatesDic["gate" + _loc2_ + "On"] = _loc1_;
            _loc2_++;
         }
      }
      
      public function changeAgendaBtnToGrey() : void
      {
         (this._window["agendaBtn"] as MovieClip).mouseChildren = false;
         StylesManager.enableMc(this._window["agendaBtn"] as MovieClip,false);
      }
      
      private function __shut(param1:MouseEvent) : void
      {
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_SHUT_WIN));
      }
      
      private function initListener() : void
      {
         this._window["infoBtn"].buttonMode = true;
         this._window["shutBtn"].buttonMode = true;
         this._window["infoBtn"].addEventListener(MouseEvent.CLICK,this.__gotoInfoPage);
         this._window["shutBtn"].addEventListener(MouseEvent.CLICK,this.__shut);
         this._window["agendaBtn"].addEventListener(MouseEvent.CLICK,this.__agendaHandler);
         this._window["agendaBtn"].addEventListener(MouseEvent.MOUSE_OVER,this.__agendaHandler);
         this._window["agendaBtn"].addEventListener(MouseEvent.MOUSE_OUT,this.__agendaHandler);
      }
      
      private function __agendaHandler(param1:MouseEvent) : void
      {
         var _loc2_:String = null;
         var _loc3_:String = null;
         switch(param1.type)
         {
            case MouseEvent.MOUSE_OVER:
               if(this._haveAgenda)
               {
                  this._window["agendaBtn"]["agendaMc"].gotoAndStop(3);
               }
               else
               {
                  this._window["agendaBtn"]["agendaMc"].gotoAndStop(1);
               }
               this._window["agendaBtn"]["tips"].visible = true;
               break;
            case MouseEvent.MOUSE_OUT:
               if(this._haveAgenda)
               {
                  this._window["agendaBtn"]["agendaMc"].gotoAndStop(2);
               }
               else
               {
                  this._window["agendaBtn"]["agendaMc"].gotoAndStop(1);
               }
               this._window["agendaBtn"]["tips"].visible = false;
               break;
            case MouseEvent.CLICK:
               switch(param1.target.name)
               {
                  case "agendaMc":
                     if(this._haveAgenda)
                     {
                        dispatchEvent(new WildAdventureEvent(WildAdventureEvent.DEL_AGENDA));
                     }
                     else
                     {
                        dispatchEvent(new WildAdventureEvent(WildAdventureEvent.ADD_AGENDA));
                     }
                     break;
                  case "appleBtn":
                     _loc2_ = "";
                     ClickReportManager.reportClick("openAppleDownloadPage");
                     ExternalInterface.call("window.open",_loc2_);
                     break;
                  case "androidBtn":
                     _loc3_ = "";
                     ClickReportManager.reportClick("openAndroidDownloadPage");
                     ExternalInterface.call("window.open",_loc3_);
               }
         }
      }
      
      private function __gotoInfoPage(param1:MouseEvent) : void
      {
         if(ExternalInterface.available)
         {
            ExternalInterface.call("window.open","http://user.qzone.qq.com/1006666001/blog/1341989685");
         }
      }
      
      private function changeAgendaBtnToNormal() : void
      {
         (this._window["agendaBtn"] as MovieClip).mouseChildren = true;
         StylesManager.enableMc(this._window["agendaBtn"] as MovieClip,true);
      }
      
      public function delAgendaSuccess(param1:Object) : void
      {
         if(param1)
         {
            if(param1["code"] == 0)
            {
               this.changeAgendaBtnToNormal();
               this._haveAgenda = false;
               this._window["agendaBtn"]["agendaMc"].gotoAndStop(1);
            }
            else
            {
               trace("错误信息：" + param1["message"]);
            }
         }
      }
      
      public function showNewGate(param1:int) : void
      {
         var _loc2_:Sprite = null;
         _loc2_ = this._gatesDic["gate" + param1] as MovieClip;
         _loc2_.visible = false;
         _loc2_ = this._gatesDic["gate" + param1 + "On"] as MovieClip;
         (_loc2_ as MovieClip).gotoAndPlay(1);
         (_loc2_ as MovieClip).addEventListener(Event.ENTER_FRAME,this.__onEnterFrame);
         _loc2_.visible = true;
      }
      
      private function __onEnterFrame(param1:Event) : void
      {
         var _loc2_:MovieClip = param1.currentTarget as MovieClip;
         if(_loc2_.currentFrame == _loc2_.totalFrames)
         {
            _loc2_.removeEventListener(Event.ENTER_FRAME,this.__onEnterFrame);
            _loc2_.stop();
            dispatchEvent(new WildAdventureEvent(WildAdventureEvent.VIEW_GATE_ON));
         }
      }
      
      public function addAgendaSuccess(param1:Object) : void
      {
         if(param1)
         {
            if(param1["code"] == 0)
            {
               this.changeAgendaBtnToNormal();
               this._haveAgenda = true;
               this._window["agendaBtn"]["agendaMc"].gotoAndStop(3);
               dispatchEvent(new WildAdventureEvent(WildAdventureEvent.SHOW_BUBBLE_MESSAGE));
            }
            else
            {
               trace("错误信息：" + param1["message"]);
            }
         }
      }
      
      public function initGate(param1:int) : void
      {
         var _loc2_:Sprite = null;
         var _loc3_:int = 1;
         while(_loc3_ <= 6)
         {
            _loc2_ = this._gatesDic["gate" + _loc3_] as Sprite;
            _loc2_.visible = _loc3_ > param1;
            _loc2_ = this._gatesDic["gate" + _loc3_ + "On"] as Sprite;
            (_loc2_ as MovieClip).gotoAndStop((_loc2_ as MovieClip).totalFrames);
            _loc2_.visible = _loc3_ <= param1;
            _loc3_++;
         }
      }
      
      public function checkAgendaState(param1:Object) : void
      {
         if(param1)
         {
            if(param1["code"] == 0)
            {
               this.changeAgendaBtnToNormal();
               if(param1["isadd"] == 0)
               {
                  this._haveAgenda = false;
               }
               else
               {
                  this._haveAgenda = true;
               }
               if(this._haveAgenda)
               {
                  this._window["agendaBtn"]["agendaMc"].gotoAndStop(2);
               }
               else
               {
                  this._window["agendaBtn"]["agendaMc"].gotoAndStop(1);
               }
            }
            else
            {
               trace("错误信息：" + param1["message"]);
            }
         }
      }
      
      private function __share(param1:MouseEvent) : void
      {
         var _loc2_:String = "cgi_qzshare_onekey";
         _loc2_ += "url=" + encodeURIComponent("");
         _loc2_ += "&desc=" + encodeURIComponent("QQ牧场丛林寻宝！每天都可以拿宝贝，太给力了！");
         _loc2_ += "&summary=" + encodeURIComponent("快来QQ牧场玩丛林寻宝吧！各种意想不到的惊喜，金币、经验、道具、凶猛的野生动物……超级刺激！");
         _loc2_ += "&title=" + encodeURIComponent("QQ牧场丛林寻宝，神奇宝贝天天拿！");
         _loc2_ += "&site=" + encodeURIComponent("QQ牧场");
         _loc2_ += "&pics=" + encodeURIComponent("http://appimg.qq.com/mc/icon/wildAdvanture2.jpg");
         if(ExternalInterface.available)
         {
            ExternalInterface.call("window.open",_loc2_);
         }
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.INQUIRE_AGENDA));
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.ADD_AGENDA));
         dispatchEvent(new WildAdventureEvent(WildAdventureEvent.DEL_AGENDA));
      }
   }
}

