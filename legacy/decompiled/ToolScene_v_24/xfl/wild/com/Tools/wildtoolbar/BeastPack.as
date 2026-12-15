package wild.com.Tools.wildtoolbar
{
   import com.minutes.HList;
   import com.minutes.ViewEvent;
   import com.minutes.ui.collections.SimpleCollection;
   import comm.DataLoading;
   import flash.display.SimpleButton;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.external.ExternalInterface;
   import flash.filters.ColorMatrixFilter;
   import flash.utils.clearTimeout;
   import flash.utils.setTimeout;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.CmdTools;
   import wild.com.Tools.DataTools;
   import wild.com.Tools.window.buy.AnimalsWindow;
   import wild.com.Tools.window.slot.AnimalStatusWindow;
   import wild.com.Tools.window.slot.CanRaiseWindow;
   
   public class BeastPack extends SimpleCollection
   {
      
      private var rButton:SimpleButton;
      
      private var hlist:HList;
      
      private var childBar:Sprite;
      
      private var _dataTools:DataTools;
      
      private var _animalStatusWIndow:AnimalStatusWindow;
      
      private var hideTimer:uint;
      
      private var _canRaiseWindow:CanRaiseWindow;
      
      private var dataLoading:DataLoading;
      
      private var _API:IBeastAPI;
      
      private var lButton:SimpleButton;
      
      public function BeastPack()
      {
         var h1:SimpleButton;
         var h2:SimpleButton;
         super();
         this._API = CmdAPI.getInstance().api;
         bg = this._API.getMaterial("PackBarBg") as Sprite;
         width = 275;
         height = 70;
         this.lButton = this._API.getMaterial("LeftButton") as SimpleButton;
         this.lButton.addEventListener(MouseEvent.CLICK,this.lButtonClick);
         this.lButton.x = 10;
         this.lButton.y = (70 - this.lButton.height) / 2;
         addChild(this.lButton);
         this.rButton = this._API.getMaterial("RightButton") as SimpleButton;
         this.rButton.addEventListener(MouseEvent.CLICK,this.rButtonClick);
         this.rButton.x = width - this.rButton.width - 10;
         this.rButton.y = (70 - this.rButton.height) / 2;
         addChild(this.rButton);
         this.hlist = new HList(BeastPackItem,6);
         this.hlist.y = 5;
         this.hlist.x = 25;
         this.hlist.width = 200;
         this.hlist.height = 62;
         addChild(this.hlist);
         this.setButtonEnabled();
         this.dataLoading = new DataLoading();
         this.dataLoading.addEventListener(ViewEvent.LINK_CLICK,this.linkClick);
         this.dataLoading.x = width / 2;
         this.dataLoading.y = height / 2;
         this.dataLoading.visible = false;
         addChild(this.dataLoading);
         this._dataTools = DataTools.getInstance();
         this._dataTools.addEventListener(DataTools.GET_SLOT,this.slotChange,false,0,true);
         this._dataTools.addEventListener(DataTools.SLOTING,this.slotLloading,false,0,true);
         this._dataTools.addEventListener(DataTools.SLOT_ERROR,this.slotErr,false,0,true);
         addEventListener(MouseEvent.ROLL_OVER,this.onOver);
         addEventListener(MouseEvent.ROLL_OUT,this.onOut);
         addEventListener(MouseEvent.CLICK,this.onClick);
         addEventListener(ViewEvent.CHILD_CLICK,this.childClick);
         addEventListener(ViewEvent.CHILD_OVER,this.childOver);
         addEventListener(ViewEvent.CHILD_OUT,this.childOut);
         this._animalStatusWIndow = new AnimalStatusWindow();
         h1 = this._API.getMaterial("Wild_Help_Icon_1") as SimpleButton;
         addChild(h1);
         h1.name = "帮助";
         h1.x = 228;
         h1.y = 8;
         h1.addEventListener(MouseEvent.ROLL_OVER,this.onHRollOver);
         h1.addEventListener(MouseEvent.ROLL_OUT,this.onHRollOut);
         h1.addEventListener(MouseEvent.CLICK,function(param1:MouseEvent):void
         {
            ExternalInterface.call("window.open","http://blog.qq.com/qzone/1006666001/1293072967.htm");
         });
         h2 = this._API.getMaterial("Wild_Help_Icon_2") as SimpleButton;
         addChild(h2);
         h2.name = "查看可领养的野生动物";
         h2.x = 228;
         h2.y = 38;
         h2.addEventListener(MouseEvent.ROLL_OVER,this.onHRollOver);
         h2.addEventListener(MouseEvent.ROLL_OUT,this.onHRollOut);
         h2.addEventListener(MouseEvent.CLICK,this.onHClick);
         this.setVisible();
      }
      
      private function hideThis() : void
      {
         this.visible = false;
      }
      
      private function slotErr(param1:Event) : void
      {
         this.dataLoading.errorText = this._dataTools.slotErr;
      }
      
      private function slotChange(param1:Event) : void
      {
         if(this._dataTools.beastSlot != null)
         {
            this.hlist.dataList = this._dataTools.beastSlot;
         }
         this.setVisible();
         this.setButtonEnabled();
      }
      
      private function onHRollOut(param1:MouseEvent) : void
      {
         this._API.hideTip();
      }
      
      private function childOver(param1:ViewEvent) : void
      {
         if(param1.data.slotstatus == "1")
         {
            this._API.showTip("MouseTip",param1.data["cName"]);
         }
         if(param1.data.slotstatus == "2")
         {
            this._API.showTip("MouseTip","领养野生动物");
         }
         if(param1.data.slotstatus == "0")
         {
            this._API.showTip("MouseTip","开启槽位，领养更多野生动物。");
         }
      }
      
      override public function set visible(param1:Boolean) : void
      {
         if(stage != null)
         {
            stage.addEventListener(MouseEvent.CLICK,this.stageClick);
         }
         super.visible = param1;
      }
      
      private function childOut(param1:ViewEvent) : void
      {
         this._API.hideTip();
      }
      
      private function childClick(param1:ViewEvent) : void
      {
         var confirmFn:Function;
         var confirmFn3:Function;
         var confirmFn2:Function;
         var confirmEnable:Boolean = false;
         var confirmData:Object = null;
         var openm:int = 0;
         var ba:AnimalsWindow = null;
         var p:String = null;
         var cdata:Object = null;
         var money:int = 0;
         var e:ViewEvent = param1;
         if(e.data["slotstatus"] == "0")
         {
            confirmFn = function():void
            {
               CmdTools.getInstance().openSlot(e.data["index"]);
            };
            if(e.data["index"] > 1 && this._dataTools.beastSlot[e.data["index"] - 1]["slotstatus"] == 0)
            {
               this._API.alertWindow("error","您需要从左至右逐个开启槽位");
               return;
            }
            openm = int(DataTools.InIData.slot.info.(@id == e.data["index"]).@price);
            if(this._API.host["money"] >= openm)
            {
               confirmData = {"text":"开启新的槽位需要消耗金币" + openm + "<br><font color=\'#ff0000\'>确认开启吗？</font>"};
               confirmEnable = true;
            }
            else
            {
               confirmData = {"text":"开启新的槽位需要消耗金币" + openm + "<br><font color=\'#ff0000\'>您的金币不足</font>"};
               confirmEnable = false;
            }
            this._API.openConfirmWindow(confirmData,confirmFn,null,confirmEnable);
         }
         if(e.data["slotstatus"] == "2")
         {
            DataTools.SelectedSlot = e.data["index"];
            ba = new AnimalsWindow(true);
            this._API.open(ba,"WildBuyTitle","领养野生动物");
         }
         if(e.data["slotstatus"] == "1")
         {
            if(e.data["status"] == 1)
            {
               if(this._API.isMe())
               {
                  if(!this._canRaiseWindow)
                  {
                     this._canRaiseWindow = new CanRaiseWindow();
                  }
                  this._canRaiseWindow.data = e.data;
                  this._API.open(this._canRaiseWindow,"AlertWindowTitle");
               }
               else
               {
                  confirmFn2 = function():void
                  {
                     CmdTools.getInstance().raise_beast(e.data["index"],e.data["type"]);
                  };
                  p = "幼仔";
                  if(this._API.ISFARM)
                  {
                     p = "果实";
                  }
                  cdata = {"text":"放养动物得人品，有一定几率得到水晶和叼走" + p + "，确认放养吗？"};
                  this._API.openConfirmWindow(cdata,confirmFn2,null,true);
               }
            }
            if(e.data["status"] == 2)
            {
               this._animalStatusWIndow.data = e.data;
               this._API.open(this._animalStatusWIndow,"AlertWindowTitle");
            }
            if(e.data["status"] == 3)
            {
               this._animalStatusWIndow.data = e.data;
               this._API.open(this._animalStatusWIndow,"AlertWindowTitle");
            }
            if(e.data["status"] == 4)
            {
               this._animalStatusWIndow.data = e.data;
               this._API.open(this._animalStatusWIndow,"AlertWindowTitle");
            }
            if(e.data["status"] == 5)
            {
               confirmFn3 = function():void
               {
                  CmdTools.getInstance().donateBeast(e.data["index"],e.data["type"]);
               };
               money = int(e.data["saleMoney"]);
               confirmData = {"text":"您的" + e.data["cName"] + "已经到了收获期，捐赠将得到<font color=\'#ff6600\'><b>" + money + "</b></font>金币"};
               this._API.openConfirmWindow(confirmData,confirmFn3,null,true);
            }
            if(e.data["status"] == 6)
            {
               this._animalStatusWIndow.data = e.data;
               this._API.open(this._animalStatusWIndow,"AlertWindowTitle");
            }
         }
         this.visible = false;
      }
      
      private function onHRollOver(param1:MouseEvent) : void
      {
         this._API.showTip("MouseTip",param1.currentTarget.name);
      }
      
      private function onOver(param1:MouseEvent) : void
      {
         this._API.useSystemCurosr(true);
         clearTimeout(this.hideTimer);
      }
      
      private function onClick(param1:MouseEvent) : void
      {
         param1.stopPropagation();
      }
      
      private function stageClick(param1:MouseEvent) : void
      {
         this.visible = false;
         if(stage)
         {
            stage.removeEventListener(MouseEvent.CLICK,this.stageClick);
         }
      }
      
      private function setButtonEnabled() : void
      {
         if(this.hlist.leftEnabled)
         {
            this.lButton.enabled = true;
            this.lButton.filters = [];
         }
         else
         {
            this.lButton.enabled = false;
            this.lButton.filters = [new ColorMatrixFilter([0.2225,0.7169,0.0606,0,0,0.2225,0.7169,0.0606,0,0,0.2225,0.7169,0.0606,0,0,0,0,0,1,0])];
         }
         if(this.hlist.rightEnabled)
         {
            this.rButton.enabled = true;
            this.rButton.filters = [];
         }
         else
         {
            this.rButton.enabled = false;
            this.rButton.filters = [new ColorMatrixFilter([0.2225,0.7169,0.0606,0,0,0.2225,0.7169,0.0606,0,0,0.2225,0.7169,0.0606,0,0,0,0,0,1,0])];
         }
      }
      
      private function onOut(param1:MouseEvent) : void
      {
         this.hideTimer = setTimeout(this.hideThis,100);
      }
      
      private function setVisible() : void
      {
         if(this._dataTools.slotIng == true)
         {
            this.lButton.visible = false;
            this.rButton.visible = false;
            this.hlist.visible = false;
            this.dataLoading.visible = true;
         }
         else if(this._dataTools.beastSlot != null && this._dataTools.beastSlot.length > 0)
         {
            this.lButton.visible = false;
            this.rButton.visible = false;
            this.hlist.visible = true;
            this.dataLoading.visible = false;
         }
         else
         {
            this.lButton.visible = false;
            this.rButton.visible = false;
            this.hlist.visible = false;
            this.dataLoading.visible = false;
         }
      }
      
      private function lButtonClick(param1:MouseEvent) : void
      {
         this.hlist.leftMove2();
         this.setButtonEnabled();
      }
      
      private function linkClick(param1:ViewEvent) : void
      {
         if(param1.data == "reload")
         {
            CmdTools.getInstance().getUserBeast();
            this.dataLoading.visible = true;
         }
      }
      
      private function rButtonClick(param1:MouseEvent) : void
      {
         this.hlist.rightMove2();
         this.setButtonEnabled();
      }
      
      override public function get visible() : Boolean
      {
         return super.visible;
      }
      
      private function slotLloading(param1:Event) : void
      {
         this.setVisible();
         this.setButtonEnabled();
      }
      
      private function onHClick(param1:MouseEvent) : void
      {
         var _loc2_:AnimalsWindow = new AnimalsWindow(false);
         this._API.open(_loc2_,"ViewWildAnimalTitle","查看野生动物属性");
      }
   }
}

