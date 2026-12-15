package wild.com.Tools.window.buy
{
   import com.minutes.HList;
   import com.minutes.ui.control.LipiButton;
   import com.minutes.ui.core.LipiSkin;
   import comm.WindowCotent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.CmdTools;
   import wild.com.Tools.DataTools;
   import wild.com.Tools.window.slot.WildGiftItem;
   import wild.com.comm.ErrorText;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class BuyAnimalWindow extends WindowCotent
   {
      
      private var _materialProxy:WildMaterialLoaderProxy;
      
      private var _data:Object;
      
      protected var cancelButton:LipiButton;
      
      private var powerBar:MovieClip;
      
      protected var confirmButton:LipiButton;
      
      private var errorText:ErrorText;
      
      private var infoText2:TextField;
      
      private var _dataTools:DataTools;
      
      private var _api:IBeastAPI = CmdAPI.getInstance().api;
      
      private var nameText:TextField;
      
      private var cropPrice:TextField;
      
      public var mode:Boolean = true;
      
      public var tips:String = "";
      
      private var infoText:TextField;
      
      public function BuyAnimalWindow()
      {
         super();
         width = 480;
         height = 360;
         name = "BuyAnimalWindow";
         titleName = "领养野生动物";
         var _loc1_:TextFormat = new TextFormat("黑体",12,10027008,null,null,null,null,null,TextFormatAlign.CENTER);
         _loc1_.leading = 8;
         this.nameText = new TextField();
         this.nameText.selectable = false;
         this.nameText.width = width - 200;
         this.nameText.height = 40;
         this.nameText.x = 165;
         this.nameText.y = 50;
         this.nameText.wordWrap = true;
         this.nameText.multiline = true;
         this.nameText.defaultTextFormat = _loc1_;
         addChild(this.nameText);
         var _loc2_:TextFormat = new TextFormat("_sans",12,8999699,null,null,null,null,null,TextFormatAlign.LEFT);
         _loc2_.leading = 8;
         this.infoText = new TextField();
         this.infoText.selectable = false;
         this.infoText.width = width - 260;
         this.infoText.height = 24;
         this.infoText.x = 200;
         this.infoText.y = 100;
         this.infoText.wordWrap = true;
         this.infoText.multiline = true;
         this.infoText.autoSize = TextFieldAutoSize.LEFT;
         this.infoText.defaultTextFormat = _loc2_;
         addChild(this.infoText);
         this.infoText2 = new TextField();
         this.infoText2.selectable = false;
         this.infoText2.width = width - 260;
         this.infoText2.height = 24;
         this.infoText2.x = 40;
         this.infoText2.y = 50;
         this.infoText2.autoSize = TextFieldAutoSize.LEFT;
         this.infoText2.defaultTextFormat = _loc2_;
         addChild(this.infoText2);
         this.confirmButton = new LipiButton();
         this.confirmButton.bgAlpha = 0;
         this.confirmButton.bgSkin = new LipiSkin(this._api.getMaterialClass("ButtonOrange"));
         this.confirmButton.width = 64;
         this.confirmButton.height = 25;
         this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
         this.confirmButton.y = height - 45;
         this.confirmButton.label = "领养";
         this.confirmButton.textColor = 16777215;
         this.confirmButton.addEventListener(MouseEvent.CLICK,this.confirmButtonClick);
         addChild(this.confirmButton);
         this.cancelButton = new LipiButton();
         this.cancelButton.bgAlpha = 0;
         this.cancelButton.bgSkin = new LipiSkin(this._api.getMaterialClass("ButtonBlue"));
         this.cancelButton.width = 64;
         this.cancelButton.height = 25;
         this.cancelButton.x = width / 2 + 10;
         this.cancelButton.y = height - 45;
         this.cancelButton.label = "取消";
         this.cancelButton.textColor = 16777215;
         this.cancelButton.addEventListener(MouseEvent.CLICK,this.cancelButtonClick);
         addChild(this.cancelButton);
         this._materialProxy = new WildMaterialLoaderProxy();
         addChild(this._materialProxy);
         this._materialProxy.x = 40;
         this._materialProxy.y = 75;
         this.cropPrice = new TextField();
         this.cropPrice.selectable = false;
         this.cropPrice.width = 100;
         this.cropPrice.height = 22;
         this.cropPrice.autoSize = TextFieldAutoSize.LEFT;
         addChild(this.cropPrice);
         this.cropPrice.y = 205;
         this.errorText = new ErrorText();
         this.errorText.visible = false;
         this.errorText.y = 285;
         addChild(this.errorText);
         this.powerBar = this._api.getMaterial("WildPowerBar") as MovieClip;
         addChild(this.powerBar);
         this.powerBar.x = 325;
         this.powerBar.y = 138;
         this.init();
         this._dataTools = DataTools.getInstance();
      }
      
      public function set data(param1:Object) : void
      {
         this._data = param1;
         this.setData();
      }
      
      private function confirmButtonClick(param1:MouseEvent = null) : void
      {
         if(this.confirmButton.enable == true)
         {
            CmdTools.getInstance().adoptBeast(this.data["type"]);
            this._api.close(this);
            this._api.closeForName("AnimalsWindow");
         }
      }
      
      public function init() : void
      {
         this.setData();
      }
      
      private function setData() : void
      {
         var _loc1_:int = 0;
         var _loc2_:String = null;
         var _loc3_:HList = null;
         if(this.confirmButton != null && this.data != null)
         {
            _loc1_ = this._dataTools.moralexp;
            this.infoText2.htmlText = "您当前的人品值为：<font color=\'#ff6600\'> " + _loc1_ + "</font>";
            this._materialProxy.setContent("wild_animal_big",this.data["type"]);
            this.nameText.htmlText = "<font size=\'22\' color=\'#339933\' face=\'黑体\'><b>" + DataShell.getAnimalName(this.data["type"]) + "<b></font>";
            this.cropPrice.htmlText = "<font color=\'#895313\'>领养需：</font><font color=\'#ff6600\'>" + this.data["price"] + "</font> 金币";
            this.cropPrice.x = this._materialProxy.x + (124 - this.cropPrice.width) / 2;
            _loc2_ = "捐赠奖励：" + this.data["saleMoney"];
            _loc2_ += "<br>动物体力：";
            _loc2_ += "<br>放养次数：" + this.data["raiseTimes"] + " 次";
            _loc2_ += "<br>人品限制：" + this.data["needExp"];
            _loc2_ += "<br><b>放养有机会得到：</b>";
            this.infoText.htmlText = _loc2_;
            this.powerBar.gotoAndStop(100);
            this.powerBar.powerTxt.text = this.data["blood"] + " / " + this.data["blood"];
            _loc3_ = new HList(WildGiftItem,5);
            _loc3_.align = "center";
            _loc3_.width = 320;
            _loc3_.height = 90;
            _loc3_.x = 120;
            _loc3_.y = this.infoText.y + this.infoText.height + 10;
            addChild(_loc3_);
            _loc3_.dataList = this.data["drop"];
            if(this.data["view"])
            {
               this.cancelButton.x = width / 2 - this.cancelButton.width / 2;
               this.cancelButton.label = "关闭";
               this.errorText.text = "请点击已开启的槽位领养野生动物";
               this.errorText.x = Math.floor((this.width - this.errorText.width) / 2);
               this.errorText.visible = true;
               this.confirmButton.visible = false;
               return;
            }
            if(this._api.host["money"] < this.data["price"])
            {
               this.errorText.text = "对不起，您的金币不足。";
               this.errorText.x = Math.floor((this.width - this.errorText.width) / 2);
               this.errorText.visible = true;
               this.confirmButton.enable = false;
            }
            else
            {
               this.errorText.text = "";
               this.errorText.visible = false;
               this.confirmButton.enable = true;
            }
            if(this.data["lock"])
            {
               this.errorText.text = "对不起，您的人品值不足。放养、驱赶野生动物得人品。";
               this.errorText.x = Math.floor((this.width - this.errorText.width) / 2);
               this.errorText.visible = true;
               this.confirmButton.enable = false;
            }
         }
      }
      
      public function get data() : Object
      {
         return this._data;
      }
      
      private function cancelButtonClick(param1:MouseEvent) : void
      {
         this._api.close(this);
      }
      
      private function createDashedLine(param1:Number, param2:Number, param3:Number, param4:Number, param5:Number) : Sprite
      {
         var _loc6_:Sprite = new Sprite();
         var _loc7_:Number = 0;
         var _loc8_:Number = Math.floor(param2 / (param4 + param5));
         var _loc9_:Number = 0;
         while(_loc9_ < _loc8_)
         {
            _loc6_.graphics.lineStyle(param3,param1,1);
            _loc6_.graphics.moveTo(_loc9_ * (param4 + param5),0);
            _loc6_.graphics.lineTo(_loc9_ * (param4 + param5) + param4,0);
            _loc9_++;
         }
         return _loc6_;
      }
   }
}

