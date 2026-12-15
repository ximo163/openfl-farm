package com.qzone.allianceActivity.wildAdventure
{
   import com.qzone.allianceActivity.wildAdventure.model.WildAdventureModel;
   import com.qzone.allianceActivity.wildAdventure.view.MainWindow;
   import com.qzone.allianceActivity.wildAdventure.view.ResultPage;
   import com.qzone.allianceActivity.wildAdventure.view.SearchPage;
   import com.qzone.allianceActivity.wildAdventure.view.ShareWin;
   import com.qzone.allianceActivity.wildAdventure.view.StartPage;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   
   public class WildAdventureController
   {
      
      private static const pageX:int = 66;
      
      private static const pageY:int = 224;
      
      private var _startPage:StartPage;
      
      private var _shareWin:ShareWin;
      
      private var _mainWindow:MainWindow;
      
      private var _model:WildAdventureModel;
      
      private var _contentPage:Sprite;
      
      private var _resultPage:ResultPage;
      
      private var _searchPage:SearchPage;
      
      private var _context:WildAdventureContext;
      
      public function WildAdventureController(param1:WildAdventureContext, param2:XML)
      {
         super();
         this._context = param1;
         this._model = new WildAdventureModel(this._context,param2);
         this.initListener();
      }
      
      private function __shutShareWin(param1:WildAdventureEvent) : void
      {
         this._context.appHelper.removePopup(this._shareWin);
      }
      
      public function openMainWindow() : void
      {
         if(!this._mainWindow)
         {
            this._mainWindow = new MainWindow();
            this._mainWindow.addEventListener(WildAdventureEvent.VIEW_SHUT_WIN,this.__shut);
            this._mainWindow.addEventListener(WildAdventureEvent.VIEW_GATE_ON,this.__gateOn);
            this._mainWindow.addEventListener(MouseEvent.ROLL_OVER,this.__rollOver);
            this._mainWindow.addEventListener(MouseEvent.ROLL_OUT,this.__rollOut);
            this._mainWindow.addEventListener(WildAdventureEvent.INQUIRE_AGENDA,this.inquireAgenda);
            this._mainWindow.addEventListener(WildAdventureEvent.ADD_AGENDA,this.addAgenda);
            this._mainWindow.addEventListener(WildAdventureEvent.DEL_AGENDA,this.delAgenda);
            this._mainWindow.addEventListener(WildAdventureEvent.SHOW_BUBBLE_MESSAGE,this.showBubbleMessage);
            this._contentPage = new Sprite();
            this._contentPage.x = pageX;
            this._contentPage.y = pageY;
            this._mainWindow.addChild(this._contentPage);
         }
         if(!this._model.inited || this._model.isNextDay(Number(this._context.appHelper.execute("getServerTime"))))
         {
            this._model.init();
         }
         this.inquireAgenda(null);
         this._context.appHelper.popupWindow(this._mainWindow);
      }
      
      private function __onAdvantureEnd(param1:WildAdventureEvent) : void
      {
         this.removePage();
         this._model.init();
      }
      
      private function __showResultPage(param1:WildAdventureEvent) : void
      {
         if(!this._resultPage)
         {
            this._resultPage = new ResultPage(this);
            this._resultPage.addEventListener(WildAdventureEvent.VIEW_SEARCH_CLICKED,this.__toSearch);
            this._resultPage.addEventListener(WildAdventureEvent.VIEW_FREE_GET,this.__freeGet);
            this._resultPage.addEventListener(WildAdventureEvent.VIEW_QB_GET,this.__QBGet);
            this._resultPage.addEventListener(WildAdventureEvent.VIEW_QUIT,this.__quit);
         }
         this._resultPage.playNewAdd(this._model.rewards);
         this.addPage(this._resultPage);
      }
      
      private function __onFreeGet(param1:WildAdventureEvent) : void
      {
         var _loc2_:Array = this._model.freeGift;
         this._resultPage.onFreeGet(_loc2_[0],_loc2_[1]);
      }
      
      private function addAgenda(param1:WildAdventureEvent) : void
      {
         this._mainWindow.changeAgendaBtnToGrey();
         this._model.addAgenda(this._mainWindow.addAgendaSuccess);
      }
      
      private function __inited(param1:WildAdventureEvent) : void
      {
         this._mainWindow.initGate(this._model.nowGate);
         if(this._model.state == WildAdventureModel.STATE_START)
         {
            if(!this._startPage)
            {
               this._startPage = new StartPage();
               this._startPage.addEventListener(WildAdventureEvent.VIEW_SEARCH_CLICKED,this.__toSearch);
            }
            this._startPage.init(this._model.nowTimes,this._context.appHelper.execute("isYellow"));
            this.addPage(this._startPage);
         }
         else
         {
            if(!this._resultPage)
            {
               this._resultPage = new ResultPage(this);
               this._resultPage.addEventListener(WildAdventureEvent.VIEW_SEARCH_CLICKED,this.__toSearch);
               this._resultPage.addEventListener(WildAdventureEvent.VIEW_FREE_GET,this.__freeGet);
               this._resultPage.addEventListener(WildAdventureEvent.VIEW_QB_GET,this.__QBGet);
               this._resultPage.addEventListener(WildAdventureEvent.VIEW_QUIT,this.__quit);
            }
            this._resultPage.init(this._model.rewards);
            this.addPage(this._resultPage);
         }
      }
      
      private function __rollOver(param1:MouseEvent) : void
      {
         this._context.appHelper.execute("setCursor",{"useSysCursor":true});
      }
      
      private function __rollOut(param1:MouseEvent) : void
      {
         this._context.appHelper.execute("setCursor",{"useSysCursor":false});
      }
      
      private function removePage() : void
      {
         while(this._contentPage.numChildren)
         {
            this._contentPage.removeChildAt(0);
         }
      }
      
      private function addPage(param1:Sprite) : void
      {
         this.removePage();
         this._contentPage.addChild(param1);
      }
      
      private function __shut(param1:WildAdventureEvent) : void
      {
         this._context.appHelper.removePopup(this._mainWindow);
      }
      
      private function showBubbleMessage(param1:WildAdventureEvent) : void
      {
         this._context.appHelper.showBubbleMessage("添加提醒成功");
      }
      
      private function inquireAgenda(param1:WildAdventureEvent) : void
      {
         this._mainWindow.changeAgendaBtnToGrey();
         this._model.inquireAgenda(this._mainWindow.checkAgendaState);
      }
      
      private function __toSearch(param1:WildAdventureEvent) : void
      {
         this._model.search();
         this._mainWindow.showNewGate(this._model.nowGate + 1);
      }
      
      private function __QBGet(param1:WildAdventureEvent) : void
      {
         this._model.QBGet();
      }
      
      private function __onQBGet(param1:WildAdventureEvent) : void
      {
         if(!this._shareWin)
         {
            this._shareWin = new ShareWin();
            this._shareWin.addEventListener(WildAdventureEvent.VIEW_SHUT_WIN,this.__shutShareWin);
         }
         this._shareWin.setText(this._model.getRewardsTip(this._model.rewards,"#FF6600"),this._model.getRewardsTip(this._model.rewards,""));
         this._context.appHelper.popupWindow(this._shareWin);
      }
      
      public function get model() : WildAdventureModel
      {
         return this._model;
      }
      
      private function initListener() : void
      {
         this._model.addEventListener(WildAdventureEvent.MODEL_INITED,this.__inited);
         this._model.addEventListener(WildAdventureEvent.MODEL_SEARCH_OK,this.__searchOK);
         this._model.addEventListener(WildAdventureEvent.MODEL_FREE_GET,this.__onFreeGet);
         this._model.addEventListener(WildAdventureEvent.MODEL_QB_GET,this.__onQBGet);
         this._model.addEventListener(WildAdventureEvent.MODEL_ADVANTURE_END,this.__onAdvantureEnd);
      }
      
      public function get context() : WildAdventureContext
      {
         return this._context;
      }
      
      private function __gateOn(param1:WildAdventureEvent) : void
      {
         if(!this._searchPage)
         {
            this._searchPage = new SearchPage();
            this._searchPage.addEventListener(WildAdventureEvent.VIEW_SHOW_NEXT_PAGE,this.__showResultPage);
         }
         this.addPage(this._searchPage);
         this._searchPage.play();
      }
      
      private function __searchOK(param1:WildAdventureEvent) : void
      {
         if(!this._searchPage)
         {
            this._searchPage = new SearchPage();
            this._searchPage.addEventListener(WildAdventureEvent.VIEW_SHOW_NEXT_PAGE,this.__showResultPage);
         }
         this._searchPage.setRewards(this._model.rewards[this._model.rewards.length - 1]);
      }
      
      private function __freeGet(param1:WildAdventureEvent) : void
      {
         this._model.freeGet();
      }
      
      private function delAgenda(param1:WildAdventureEvent) : void
      {
         this._mainWindow.changeAgendaBtnToGrey();
         this._model.deleteAgenda(this._mainWindow.delAgendaSuccess);
      }
      
      private function __quit(param1:WildAdventureEvent) : void
      {
         this._model.quit();
      }
   }
}

