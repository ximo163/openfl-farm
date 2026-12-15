package wild.com.Tools.window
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
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.window.slot.WildGiftItem;
   
   public class RewardWindow extends WindowCotent
   {
      
      public var conFirmFn:Function;
      
      private var _data:Object;
      
      private var alertText:TextField;
      
      protected var confirmButton:LipiButton;
      
      private var errorText:TextField;
      
      private var _API:IBeastAPI;
      
      public function RewardWindow()
      {
         super();
         width = 360;
         height = 250;
         this.name = "RewardWindow";
         this._API = CmdAPI.getInstance().api;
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
         this.confirmButton.bgSkin = new LipiSkin(this._API.getMaterialClass("ButtonOrange"));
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
         var _loc1_:Sprite = null;
         var _loc2_:String = null;
         var _loc3_:HList = null;
         if(this.confirmButton != null && this.data != null)
         {
            _loc1_ = this._API.getMaterial("SuccessIcon") as Sprite;
            addChild(_loc1_);
            _loc1_.x = width / 2 - _loc1_.width / 2;
            _loc1_.y = 50;
            _loc2_ = "您的 <font color=\'#339933\'><b>" + DataShell.getAnimalName(this.data["type"]) + "</b></font> 已经回来了。";
            if(this.data["money"] > 0)
            {
               _loc2_ += "本次共为您赚取<font color=\'#ff6600\'><b>" + this.data["money"] + "</b></font>金币。";
            }
            if(this.data["moralexp"] > 0)
            {
               _loc2_ += "<br>您的人品 <font color=\'#cc3300\'><b> +" + this.data["moralexp"] + "</b></font>";
            }
            if(Boolean(this.data["drop"]) && Boolean(this.data["drop"].length > 0) && this.data["moralexp"] > 0)
            {
               _loc2_ += "，";
            }
            if(Boolean(this.data["drop"]) && this.data["drop"].length > 0)
            {
               _loc2_ += "<br>并获得以下奖励";
               this.alertText.htmlText = _loc2_;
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
            this.alertText.htmlText = _loc2_;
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
            if(this.conFirmFn is Function)
            {
               this.conFirmFn();
            }
            this._API.close(this);
         }
      }
   }
}

