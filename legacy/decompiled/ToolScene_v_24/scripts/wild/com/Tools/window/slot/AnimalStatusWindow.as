package wild.com.Tools.window.slot
{
   import com.minutes.ui.control.LipiButton;
   import com.minutes.ui.core.LipiSkin;
   import comm.WindowCotent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.events.TextEvent;
   import flash.filters.GlowFilter;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class AnimalStatusWindow extends WindowCotent
   {
      
      private var linkText:TextField;
      
      private var _materialProxy:WildMaterialLoaderProxy;
      
      private var _data:Object;
      
      protected var confirmButton:LipiButton;
      
      private var powerBar:MovieClip;
      
      private var nameText:TextField;
      
      private var _api:IBeastAPI = CmdAPI.getInstance().api;
      
      private var _fd:Object;
      
      public var mode:Boolean = true;
      
      private var tipText:TextField;
      
      private var line:Sprite;
      
      public var tips:String = "";
      
      private var infoText:TextField;
      
      private var statusText:TextField = new TextField();
      
      public function AnimalStatusWindow()
      {
         super();
         width = 460;
         height = 340;
         name = "AnimalStatusWindow";
         var _loc1_:TextFormat = new TextFormat("Verdana",12,10027008,null,null,null,null,null,TextFormatAlign.CENTER);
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
         var _loc2_:TextFormat = new TextFormat("Verdana",12,8999699,null,null,null,null,null,TextFormatAlign.LEFT);
         _loc2_.leading = 10;
         this.infoText = new TextField();
         this.infoText.selectable = false;
         this.infoText.width = width - 200;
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
         this.confirmButton.bgSkin = new LipiSkin(this._api.getMaterialClass("ButtonOrange"));
         this.confirmButton.width = 64;
         this.confirmButton.height = 25;
         this.confirmButton.x = width / 2 - this.confirmButton.width / 2;
         this.confirmButton.y = height - 45;
         this.confirmButton.label = "我知道了";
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
         this.line.y = 250;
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
         this.linkText = new TextField();
         this.linkText.width = 100;
         this.linkText.mouseWheelEnabled = false;
         this.linkText.htmlText = "<a href=\'event:link\'><font color=\'#ff6600\'>去看动物</a>";
         this.linkText.addEventListener(TextEvent.LINK,this.onLinkClick);
         this.linkText.y = this.confirmButton.y + 4;
         this.linkText.x = this.confirmButton.x + this.confirmButton.width + 20;
         this.linkText.visible = false;
         addChild(this.linkText);
         this.powerBar = this._api.getMaterial("WildPowerBar") as MovieClip;
         addChild(this.powerBar);
         this.powerBar.x = 313;
         this.powerBar.y = 138;
      }
      
      private function onLinkClick(param1:TextEvent) : void
      {
         var _loc2_:String = null;
         if(param1.text == "link")
         {
            _loc2_ = this.data["isfarm"] ? "农场" : "牧场";
            if(this._api.version == "qzone" && !this.data["isqz"])
            {
               this._api.alertWindow("error","您的动物放养在<font color=\'#339933\'><b>QQ校友</b></font><font color=\'#cc3300\'><b>" + _loc2_ + "</b></font>中，请前往查看。");
               return;
            }
            if(this._api.version == "" && Boolean(this.data["isqz"]))
            {
               this._api.alertWindow("error","您的动物放养在<font color=\'#339933\'><b>QQ空间</b></font><font color=\'#cc3300\'><b>" + _loc2_ + "</b></font>中，请前往查看。");
               return;
            }
            if(!this._fd)
            {
               this._fd = this._api.getFriendByFid(this.data["fid"]);
            }
            if(this._fd)
            {
               if(this.data["isfarm"] == this._api.ISFARM)
               {
                  this._api.setUser(this._fd);
               }
               else
               {
                  this._api.setExpressUser(this._fd);
               }
               this._api.close(this);
            }
         }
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
            this._api.close(this);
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
      
      public function get data() : Object
      {
         return this._data;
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
         if(this.confirmButton != null && this.data != null)
         {
            this._materialProxy.setContent("wild_animal_big",this.data["type"]);
            this.nameText.htmlText = "<font size=\'22\' color=\'#339933\' face=\'黑体\'><b>" + DataShell.getAnimalName(this.data["type"]) + "<b></font>";
            _loc1_ = "当前价值：" + this.data["income"];
            _loc1_ += "<br>动物体力：";
            _loc1_ += "<br>剩余放养：" + this.data["leftraise"] + " 次";
            this.infoText.htmlText = _loc1_;
            this.statusText.htmlText = "<font color=\'#814b16\'>" + DataShell.STATUS[this.data["status"]] + "</font>";
            this.doStatus();
            _loc2_ = int(100 * this.data["curblood"] / this.data["totalblood"]);
            this.powerBar.gotoAndStop(_loc2_);
            this.powerBar.powerTxt.text = this.data["curblood"] + " / " + this.data["totalblood"];
         }
      }
      
      private function checkFriendData() : void
      {
         this._fd = this._api.getFriendByFid(this.data["fid"]);
      }
      
      private function doStatus() : void
      {
         var _loc1_:String = null;
         var _loc2_:String = null;
         this.linkText.visible = false;
         if(this.data["status"] == 2)
         {
            if(Boolean(this._api.version == "qzone") && Boolean(this.data["isqz"]) || this._api.version == "" && !this.data["isqz"])
            {
               this.checkFriendData();
               _loc1_ = this._fd ? this._fd["userName"] : "好友";
               _loc1_ = DataShell.formatString(_loc1_);
               if(this._fd)
               {
                  this.tips = "动物正在 " + _loc1_ + " 家放养，过去看看吧";
                  this.linkText.visible = true;
               }
               else
               {
                  this.tips = "您需要先打开好友列表才可查看动物去处";
                  this.linkText.visible = false;
               }
            }
            else
            {
               this.tips = "动物正在好友家放养，过去看看吧";
               this.linkText.visible = true;
            }
         }
         if(this.data["status"] == 3)
         {
            this.tips = "动物已经返回";
         }
         if(this.data["status"] == 4)
         {
            this.tips = "动物正在休息中，" + this.formatTime(this.data["restleft"]) + "分钟后可以再次放养";
         }
         if(this.data["status"] == 6)
         {
            if(Boolean(this._api.version == "qzone") && Boolean(this.data["isqz"]) || this._api.version == "" && !this.data["isqz"])
            {
               this.checkFriendData();
               _loc2_ = this._fd ? this._fd["userName"] : "好友";
               _loc2_ = DataShell.formatString(_loc2_);
               if(this._fd)
               {
                  this.tips = "动物昏迷在 " + _loc2_ + " 牧场， " + this.formatTime(this.data["returnleft"]) + "分钟后自动返回";
                  this.linkText.visible = true;
               }
               else
               {
                  this.tips = "您需要先打开好友列表才可查看动物去处";
                  this.linkText.visible = false;
               }
            }
            else
            {
               this.tips = "动物昏迷在好友牧场， " + this.formatTime(this.data["returnleft"]) + "分钟后自动返回";
               this.linkText.visible = true;
            }
         }
         this.tipText.htmlText = this.tips;
      }
   }
}

