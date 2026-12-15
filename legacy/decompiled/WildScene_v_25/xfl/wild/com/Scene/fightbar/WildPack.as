package wild.com.Scene.fightbar
{
   import com.minutes.HList;
   import com.minutes.ViewEvent;
   import com.minutes.ui.collections.SimpleCollection;
   import com.minutes.ui.control.LipiButton;
   import com.minutes.ui.core.LipiSkin;
   import comm.DataLoading;
   import flash.display.SimpleButton;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.filters.ColorMatrixFilter;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import flash.utils.clearTimeout;
   import flash.utils.setTimeout;
   import wild.com.Scene.CmdScene;
   import wild.com.Scene.DataScene;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Shell.model.TipText.StaticTextTip;
   
   public class WildPack extends SimpleCollection
   {
      
      private var _dataScene:DataScene;
      
      private var rButton:SimpleButton;
      
      private var hlist:HList;
      
      private var TipText:TextField;
      
      public var autoHide:Boolean = true;
      
      private var nullText:TextField;
      
      private var childBar:Sprite;
      
      private var hideTimer:uint;
      
      private var dataLoading:DataLoading;
      
      public var childClickFn:Function;
      
      private var gotoButton:LipiButton;
      
      private var _API:IBeastAPI;
      
      private var lButton:SimpleButton;
      
      public function WildPack()
      {
         super();
         this._API = CmdAPI.getInstance().api;
         this._dataScene = DataScene.getInstance();
         bg = this._API.getMaterial("PackBarBg") as Sprite;
         width = 400;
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
         this.hlist = new HList(WildPackItem,6);
         this.hlist.y = 5;
         this.hlist.x = 35;
         this.hlist.width = 330;
         this.hlist.height = 62;
         addChild(this.hlist);
         this.setButtonEnabled();
         this.nullText = new TextField();
         this.nullText.autoSize = TextFieldAutoSize.LEFT;
         this.nullText.visible = false;
         this.nullText.defaultTextFormat = new TextFormat("Verdana",15,null,null,null,null,null,null);
         this.nullText.height = 35;
         this.nullText.htmlText = "<a href=\'event:1\'><font color=\'#FF0000\'>您还没有武器，您可以</font></a>";
         this.nullText.addEventListener(MouseEvent.CLICK,this.nullTextClick);
         addChild(this.nullText);
         this.nullText.x = this.width / 2 - this.nullText.width / 2 - 30;
         this.nullText.y = 24;
         this.gotoButton = new LipiButton();
         this.gotoButton.visible = false;
         this.gotoButton.addEventListener(MouseEvent.CLICK,this.nullTextClick);
         this.gotoButton.bgAlpha = 0;
         this.gotoButton.bgSkin = new LipiSkin(this._API.getMaterialClass("ButtonOrange"));
         this.gotoButton.label = "去购买";
         this.gotoButton.textColor = 16777215;
         this.gotoButton.x = this.nullText.x + this.nullText.width + 5;
         this.gotoButton.y = 24;
         this.gotoButton.width = 60;
         this.gotoButton.height = 24;
         addChild(this.gotoButton);
         this.TipText = new TextField();
         if(this._API.host["yellowstatus"] == 0)
         {
            this.nullText.x = 20;
            this.nullText.y = 10;
            this.gotoButton.y = 10;
            this.gotoButton.x = this.nullText.x + this.nullText.width + 5;
            this.TipText.autoSize = TextFieldAutoSize.LEFT;
            this.TipText.visible = false;
            this.TipText.defaultTextFormat = new TextFormat("Verdana",13,null,null,null,null,null,null,TextFormatAlign.CENTER);
            this.TipText.height = 35;
            this.TipText.htmlText = StaticTextTip.getInstance().WildStageGetYellow;
            this.TipText.selectable = false;
            addChild(this.TipText);
            this.TipText.x = 20;
            this.TipText.y = 40;
         }
         this.dataLoading = new DataLoading();
         this.dataLoading.addEventListener(ViewEvent.LINK_CLICK,this.linkClick);
         this.dataLoading.x = width / 2;
         this.dataLoading.y = height / 2;
         this.dataLoading.visible = false;
         addChild(this.dataLoading);
         this._dataScene.addEventListener(DataScene.WEAPONS_CHANGE,this.weaponsChange,false,0,true);
         this._dataScene.addEventListener(DataScene.WEAPONS_ERROR,this.weaponsErr,false,0,true);
         this._dataScene.addEventListener(DataScene.WEAPONS_LOADING,this.weaponsLoading,false,0,true);
         addEventListener(MouseEvent.ROLL_OVER,this.onOver);
         addEventListener(MouseEvent.ROLL_OUT,this.onOut);
         addEventListener(MouseEvent.CLICK,this.onClick);
         addEventListener(ViewEvent.CHILD_CLICK,this.childClick);
         addEventListener(ViewEvent.CHILD_OVER,this.childOver);
         addEventListener(ViewEvent.CHILD_OUT,this.childOut);
         this.setVisible();
      }
      
      private function hideThis() : void
      {
         this.visible = false;
      }
      
      private function lButtonClick(param1:MouseEvent) : void
      {
         this.hlist.leftMove2();
         this.setButtonEnabled();
      }
      
      private function onOut(param1:MouseEvent) : void
      {
         if(this.autoHide)
         {
            this.hideTimer = setTimeout(this.hideThis,100);
         }
      }
      
      private function weaponsErr(param1:Event) : void
      {
         this.dataLoading.errorText = this._dataScene.weaponsErr;
      }
      
      private function childOut(param1:ViewEvent) : void
      {
         this._API.hideTip();
      }
      
      private function childClick(param1:ViewEvent) : void
      {
         if(this.childClickFn is Function)
         {
            this.childClickFn(param1);
         }
         else
         {
            this._API.setCursor("Cursor_Wild_Gun",param1.data,"Cursor_Weapon_" + param1.data["id"]);
            this.visible = false;
         }
      }
      
      private function onOver(param1:MouseEvent) : void
      {
         this._API.useSystemCurosr(true);
         clearTimeout(this.hideTimer);
      }
      
      private function nullTextClick(param1:Event) : void
      {
         this._API.openShop(2);
      }
      
      private function rButtonClick(param1:MouseEvent) : void
      {
         this.hlist.rightMove2();
         this.setButtonEnabled();
      }
      
      private function childOver(param1:ViewEvent) : void
      {
         this._API.showTip("MouseTip",param1.data["name"] + "\n" + param1.data["desc"]);
      }
      
      public function getData() : void
      {
         CmdScene.getInstance().getWeapons();
         this.dataLoading.visible = true;
      }
      
      private function weaponsLoading(param1:Event) : void
      {
         this.setVisible();
         this.setButtonEnabled();
      }
      
      private function weaponsChange(param1:Event) : void
      {
         if(this._dataScene.weapons != null)
         {
            this.hlist.dataList = this._dataScene.weapons;
         }
         this.setVisible();
         this.setButtonEnabled();
      }
      
      private function onClick(param1:MouseEvent) : void
      {
         param1.stopPropagation();
      }
      
      override public function set visible(param1:Boolean) : void
      {
         if(stage != null)
         {
            stage.addEventListener(MouseEvent.CLICK,this.stageClick);
         }
         super.visible = param1;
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
      
      private function setVisible() : void
      {
         if(this._dataScene.weaponsLoading == true)
         {
            this.lButton.visible = false;
            this.rButton.visible = false;
            this.hlist.visible = false;
            this.dataLoading.visible = true;
            this.gotoButton.visible = this.nullText.visible = false;
            this.TipText.visible = false;
         }
         else if(this._dataScene.weapons != null && this._dataScene.weapons.length > 0)
         {
            this.lButton.visible = true;
            this.rButton.visible = true;
            this.hlist.visible = true;
            this.dataLoading.visible = false;
            this.gotoButton.visible = this.nullText.visible = false;
            this.TipText.visible = false;
         }
         else
         {
            this.lButton.visible = false;
            this.rButton.visible = false;
            this.hlist.visible = false;
            this.dataLoading.visible = false;
            this.gotoButton.visible = this.nullText.visible = true;
            this.TipText.visible = true;
         }
      }
      
      private function stageClick(param1:MouseEvent) : void
      {
         super.visible = false;
         if(stage)
         {
            stage.removeEventListener(MouseEvent.CLICK,this.stageClick);
         }
      }
      
      override public function get visible() : Boolean
      {
         return super.visible;
      }
      
      private function linkClick(param1:ViewEvent) : void
      {
         if(param1.data == "reload")
         {
            CmdScene.getInstance().getWeapons();
            this.dataLoading.visible = true;
         }
      }
   }
}

