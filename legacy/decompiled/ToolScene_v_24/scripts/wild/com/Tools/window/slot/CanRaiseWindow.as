package wild.com.Tools.window.slot
{
   import com.minutes.HList;
   import com.minutes.ui.control.LipiButton;
   import com.minutes.ui.core.LipiSkin;
   import comm.WindowCotent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.filters.GlowFilter;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.DataTools;
   import wild.com.comm.MoneyIcon;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class CanRaiseWindow extends WindowCotent
   {
      
      private var infoText:TextField;
      
      private var _materialProxy:WildMaterialLoaderProxy;
      
      private var powerBar:MovieClip;
      
      protected var confirmButton:LipiButton;
      
      private var nameText:TextField;
      
      private var cropPrice:TextField;
      
      private var _fd:Object;
      
      private var giftList:HList;
      
      private var tipText:TextField;
      
      private var line:Sprite;
      
      public var tips:String = "";
      
      private var _API:IBeastAPI;
      
      private var m_data:Object;
      
      private var statusText:TextField = new TextField();
      
      public function CanRaiseWindow()
      {
         super();
         width = 460;
         height = 360;
         this._API = CmdAPI.getInstance().api;
         name = "CanRaiseWindow";
         var _loc1_:TextFormat = new TextFormat("Verdana",12,10027008,null,null,null,null,null,TextFormatAlign.CENTER);
         _loc1_.leading = 8;
         this.nameText = new TextField();
         this.nameText.selectable = false;
         this.nameText.width = width - 200;
         this.nameText.height = 24;
         this.nameText.x = 165;
         this.nameText.y = 50;
         this.nameText.wordWrap = true;
         this.nameText.multiline = true;
         this.nameText.defaultTextFormat = _loc1_;
         addChild(this.nameText);
         var _loc2_:TextFormat = new TextFormat("Verdana",12,10027008,null,null,null,null,null,TextFormatAlign.LEFT);
         _loc2_.leading = 10;
         this.infoText = new TextField();
         this.infoText.selectable = false;
         this.infoText.width = width - 250;
         this.infoText.height = 24;
         this.infoText.x = 190;
         this.infoText.y = 100;
         this.infoText.wordWrap = true;
         this.infoText.multiline = true;
         this.infoText.autoSize = TextFieldAutoSize.LEFT;
         this.infoText.defaultTextFormat = _loc2_;
         addChild(this.infoText);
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
         this._materialProxy = new WildMaterialLoaderProxy();
         addChild(this._materialProxy);
         this._materialProxy.x = 40;
         this._materialProxy.y = 55;
         this.line = this.createDashedLine(16103542,420,2,2,4);
         addChild(this.line);
         this.line.x = (this.width - this.line.width) / 2;
         this.line.y = 270;
         var _loc3_:TextFormat = new TextFormat();
         _loc3_.leading = 4;
         _loc3_.color = 8999699;
         _loc3_.align = TextFormatAlign.CENTER;
         _loc3_.bold = true;
         this.tipText = new TextField();
         this.tipText.width = 420;
         this.tipText.wordWrap = true;
         this.tipText.multiline = true;
         this.tipText.autoSize = TextFieldAutoSize.CENTER;
         this.tipText.x = (this.width - this.tipText.width) / 2;
         this.tipText.selectable = false;
         this.tipText.mouseWheelEnabled = false;
         this.tipText.defaultTextFormat = _loc3_;
         this.tipText.y = this.line.y + 10;
         addChild(this.tipText);
         this.statusText.autoSize = TextFieldAutoSize.LEFT;
         this.statusText.selectable = false;
         addChild(this.statusText);
         this.statusText.x = 120;
         this.statusText.y = 155;
         this.statusText.filters = [new GlowFilter(16777215,1,2,2,10,1,false,false)];
         this.powerBar = this._API.getMaterial("WildPowerBar") as MovieClip;
         addChild(this.powerBar);
         this.powerBar.x = 313;
         this.powerBar.y = 138;
         var _loc4_:MoneyIcon = new MoneyIcon();
         addChild(_loc4_);
         this.cropPrice = new TextField();
         this.cropPrice.selectable = false;
         this.cropPrice.defaultTextFormat = new TextFormat("_sans",12,16737792,true);
         this.cropPrice.width = 120;
         this.cropPrice.height = 22;
         addChild(this.cropPrice);
         _loc4_.x = 65;
         _loc4_.y = 185;
         this.cropPrice.x = 93;
         this.cropPrice.y = 185;
      }
      
      private function checkFriendm_data() : void
      {
         this._fd = this._API.getFriendByFid(this.m_data["friuid"]);
         if(!this._fd)
         {
            this._API.refreshFriendsList(false);
         }
      }
      
      public function set data(param1:Object) : void
      {
         this.m_data = param1;
         this.setData();
      }
      
      private function confirmButtonClick(param1:MouseEvent = null) : void
      {
         if(this.confirmButton.enable == true)
         {
            this._API.close(this);
         }
      }
      
      public function init() : void
      {
         this.setData();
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
      
      private function formatTime(param1:Number) : String
      {
         var _loc2_:String = Math.floor(param1 / 60) > 0 ? Math.floor(param1 / 60) + "小时" : "";
         var _loc3_:String = String(param1 % 60);
         return _loc2_ + _loc3_;
      }
      
      private function setData() : void
      {
         var _loc1_:String = null;
         var _loc2_:int = 0;
         if(this.confirmButton != null && this.m_data != null)
         {
            this.cropPrice.text = this.m_data["price"];
            this._materialProxy.setContent("wild_animal_big",this.m_data["type"]);
            this.nameText.htmlText = "<font size=\'22\' color=\'#339933\' face=\'黑体\'><b>" + DataShell.getAnimalName(this.m_data["type"]) + "<b></font>";
            _loc1_ = "当前价值：" + this.m_data["income"];
            _loc1_ += "<br>动物体力：";
            _loc1_ += "<br>剩余放养：" + this.m_data["leftraise"] + " 次";
            this.infoText.htmlText = _loc1_;
            this.statusText.htmlText = "<font color=\'#814b16\'>" + DataTools.STATUS[this.m_data["status"]] + "</font>";
            _loc2_ = int(100 * this.m_data["curblood"] / this.m_data["totalblood"]);
            this.powerBar.gotoAndStop(_loc2_);
            this.powerBar.powerTxt.text = this.m_data["curblood"] + " / " + this.m_data["totalblood"];
            this.doStatus(int(this.m_data["type"]));
         }
      }
      
      private function doStatus(param1:int) : void
      {
         var _loc2_:String = null;
         var _loc3_:Array = null;
         var _loc4_:XMLList = null;
         var _loc5_:String = null;
         if(this.m_data["status"] == 1)
         {
            this.tips = "温馨提示：动物体力充沛，快去好友家放养吧！";
            _loc2_ = this.infoText.htmlText;
            _loc2_ += "放养有机会得到：";
            this.infoText.htmlText = _loc2_;
            if(!this.giftList)
            {
               this.giftList = new HList(WildGiftItem,10);
               this.giftList.align = "center";
               this.giftList.width = 250;
               this.giftList.height = 90;
               this.giftList.x = this.infoText.x + Math.floor((this.infoText.width - this.giftList.width) / 2);
               this.giftList.y = 200;
               addChild(this.giftList);
            }
            _loc3_ = [];
            _loc4_ = DataShell.InIData.beast.info[param1 - 1 < 0 ? 0 : param1 - 1].droprate;
            for(_loc5_ in _loc4_)
            {
               _loc3_.push({
                  "type":_loc4_[_loc5_].@type,
                  "id":_loc4_[_loc5_].@id
               });
            }
            this.giftList.dataList = _loc3_;
         }
         this.tipText.htmlText = this.tips;
      }
   }
}

