package wild.com.Tools.window.slot
{
   import com.minutes.HList;
   import com.minutes.ui.control.LipiButton;
   import com.minutes.ui.core.LipiSkin;
   import comm.WindowCotent;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.command.CmdAPI;
   
   public class RaiseWindow extends WindowCotent
   {
      
      private var _data:Object;
      
      private var alertText:TextField;
      
      protected var confirmButton:LipiButton;
      
      private var errorText:TextField;
      
      private var _api:IBeastAPI = CmdAPI.getInstance().api;
      
      public function RaiseWindow()
      {
         super();
         width = 360;
         height = 250;
         this.name = "RaiseWindow";
         this.alertText = new TextField();
         this.alertText.selectable = false;
         var _loc1_:TextFormat = new TextFormat("Verdana",12,8999699,null,null,null,null,null,TextFormatAlign.CENTER);
         _loc1_.leading = 8;
         this.alertText.defaultTextFormat = _loc1_;
         this.alertText.width = width - 40;
         this.alertText.height = 24;
         this.alertText.x = 20;
         this.alertText.y = 150;
         this.alertText.wordWrap = true;
         this.alertText.multiline = true;
         this.alertText.autoSize = TextFieldAutoSize.CENTER;
         addChild(this.alertText);
         this.confirmButton = new LipiButton();
         this.confirmButton.bgAlpha = 0;
         this.confirmButton.bgSkin = new LipiSkin(this._api.getMaterialClass("ButtonOrange"));
         this.confirmButton.width = 64;
         this.confirmButton.height = 25;
         this.confirmButton.x = width / 2 - this.confirmButton.width / 2;
         this.confirmButton.y = height - 45;
         this.confirmButton.label = "确定";
         this.confirmButton.textColor = 16777215;
         this.confirmButton.addEventListener(MouseEvent.CLICK,this.confirmButtonClick);
         addChild(this.confirmButton);
         this.init();
      }
      
      private function setData() : void
      {
         var _loc1_:String = null;
         var _loc2_:Sprite = null;
         var _loc3_:HList = null;
         if(this.confirmButton != null && this.data != null)
         {
            _loc1_ = "放养成功，人品 <font color=\'#cc3300\'><b> +" + this.data["moralexp"] + "</b></font>";
            _loc2_ = this._api.getMaterial("SuccessIcon") as Sprite;
            addChild(_loc2_);
            _loc2_.x = width / 2 - _loc2_.width / 2;
            _loc2_.y = 50;
            if(Boolean(this.data["steal"]) && Boolean(this.data["steal"]["cid"]))
            {
               _loc1_ += "<br>叼走一个<font color=\'#339933\'><b>" + this._api.getProductName2(this.data["steal"]["cid"]) + "</b></font>";
            }
            if(Boolean(this.data["drop"]) && this.data["drop"].length > 0)
            {
               _loc1_ += "<br>并获得以下奖励";
               this.alertText.htmlText = _loc1_;
               _loc3_ = new HList(WildGiftItem,5);
               _loc3_.align = "center";
               _loc3_.width = 340;
               _loc3_.height = 70;
               _loc3_.x = Math.floor((width - _loc3_.width) / 2);
               _loc3_.y = this.alertText.y + this.alertText.height + 10;
               addChild(_loc3_);
               _loc3_.dataList = this.data["drop"];
               this.height = _loc3_.y + _loc3_.height + 50;
            }
            this.alertText.htmlText = _loc1_;
            this.confirmButton.y = height - 45;
         }
      }
      
      public function get data() : Object
      {
         return this._data;
      }
      
      public function set data(param1:Object) : void
      {
         this._data = param1;
         this.setData();
      }
      
      public function init() : void
      {
         this.setData();
      }
      
      private function confirmButtonClick(param1:MouseEvent = null) : void
      {
         if(this.confirmButton.enable == true)
         {
            this._api.close(this);
         }
      }
   }
}

