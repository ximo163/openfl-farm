package wild.com.Tools.window.slot
{
   import com.minutes.ui.control.LipiButton;
   import com.minutes.ui.core.LipiSkin;
   import comm.WindowCotent;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.events.TextEvent;
   import flash.external.ExternalInterface;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.command.CmdAPI;
   
   public class DonatetWindow extends WindowCotent
   {
      
      private var m_data:Object;
      
      private var alertText:TextField;
      
      private var cancelButton:LipiButton = new LipiButton();
      
      private var confirmButton:LipiButton = new LipiButton();
      
      private var _api:IBeastAPI = CmdAPI.getInstance().api;
      
      private var successIcon:Sprite;
      
      public var confirmFun:Function = null;
      
      public function DonatetWindow()
      {
         super();
         width = 320;
         height = 280;
         name = "DonatetWindow";
         this.init();
      }
      
      public function keyEnter() : void
      {
         this.confirmButtonClick();
      }
      
      protected function closeHandler() : void
      {
         this._api.close(this);
      }
      
      private function cancelButtonClick(param1:MouseEvent) : void
      {
         this._api.close(this);
      }
      
      private function setData() : void
      {
         if(this.successIcon != null && this.m_data != null)
         {
            if(this.m_data.hasOwnProperty("text"))
            {
               this.alertText.htmlText = this.m_data["text"];
               this.height = this.alertText.height + this.alertText.y + 70;
               this.confirmButton.y = height - 50;
               this.cancelButton.y = height - 50;
            }
         }
      }
      
      public function init() : void
      {
         this.successIcon = this._api.getMaterial("SuccessIcon") as Sprite;
         this.successIcon.x = (width - this.successIcon.width) / 2;
         this.successIcon.y = 60;
         addChild(this.successIcon);
         this.alertText = new TextField();
         this.alertText.selectable = false;
         var _loc1_:TextFormat = new TextFormat("Verdana",14,8999699,null,null,null,null,null,TextFormatAlign.CENTER);
         _loc1_.leading = 8;
         this.alertText.defaultTextFormat = _loc1_;
         this.alertText.width = width - 60;
         this.alertText.multiline = true;
         this.alertText.wordWrap = true;
         this.alertText.autoSize = TextFieldAutoSize.CENTER;
         this.alertText.x = (width - this.alertText.width) / 2;
         this.alertText.y = 170;
         this.alertText.wordWrap = true;
         this.alertText.multiline = true;
         this.alertText.htmlText = "";
         addChild(this.alertText);
         this.confirmButton = new LipiButton();
         this.confirmButton.bgAlpha = 0;
         this.confirmButton.bgSkin = new LipiSkin(this._api.getMaterialClass("ButtonOrange"));
         this.confirmButton.width = 64;
         this.confirmButton.height = 25;
         this.confirmButton.x = width / 2 - this.confirmButton.width / 2;
         this.confirmButton.y = height - 50;
         this.confirmButton.label = "确定";
         this.confirmButton.textColor = 16777215;
         this.confirmButton.name = "confirm_btn";
         this.confirmButton.addEventListener(MouseEvent.CLICK,this.confirmButtonClick);
         addChild(this.confirmButton);
         this.setData();
      }
      
      public function set data(param1:Object) : void
      {
         this.m_data = param1;
         this.setData();
      }
      
      private function onLinkClicked(param1:TextEvent) : void
      {
         if(this.m_data["url"] != undefined && this.m_data["url"] != "")
         {
            ExternalInterface.call("window.open",this.m_data["url"]);
         }
      }
      
      private function confirmButtonClick(param1:MouseEvent = null) : void
      {
         this._api.close(this);
         if(this.confirmFun != null)
         {
            this.confirmFun();
         }
      }
   }
}

