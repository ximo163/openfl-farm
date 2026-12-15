package wild.com.Tools.window.buy
{
   import com.minutes.ViewEvent;
   import com.minutes.ui.collections.LipiTile2;
   import com.minutes.ui.constant.ScrollPolicy;
   import comm.WindowCotent;
   import flash.events.Event;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.CmdTools;
   import wild.com.Tools.DataTools;
   
   public class AnimalsWindow extends WindowCotent
   {
      
      private var infoText:TextField;
      
      private var lipiTile:LipiTile2;
      
      private var _dataTools:DataTools;
      
      private var _canClick:Boolean = true;
      
      private var _API:IBeastAPI;
      
      public function AnimalsWindow(param1:Boolean)
      {
         super();
         this._API = CmdAPI.getInstance().api;
         width = 500;
         height = 380;
         name = "AnimalsWindow";
         titleName = "查看野生动物属性";
         this._canClick = param1;
         this.init();
      }
      
      private function getAnimals(param1:Event) : void
      {
         this.lipiTile.dataList = this._dataTools.wildAnimals;
      }
      
      private function addLipiTile() : void
      {
         this.lipiTile = new LipiTile2(AnimalItem,5,90,98,23,10);
         this.lipiTile.horizontalScrollPolicy = ScrollPolicy.OFF;
         this.lipiTile.bgAlpha = 0;
         this.lipiTile.x = 10;
         this.lipiTile.y = 80;
         this.lipiTile.width = 480;
         this.lipiTile.height = 270;
         if(this._dataTools.wildAnimals != null)
         {
            this.lipiTile.dataList = this._dataTools.wildAnimals;
         }
         this.lipiTile.addEventListener(ViewEvent.CHILD_OVER,this.childOver);
         this.lipiTile.addEventListener(ViewEvent.CHILD_OUT,this.childOut);
         this.lipiTile.addEventListener(ViewEvent.CHILD_CLICK,this.childClick);
         addChild(this.lipiTile);
      }
      
      private function getExp(param1:Event) : void
      {
         var _loc2_:int = this._dataTools.moralexp;
         this.infoText.htmlText = "您当前的人品值为：<font color=\'#ff6600\'> " + _loc2_ + "</font>";
      }
      
      private function childClick(param1:ViewEvent) : void
      {
         if(!this._canClick)
         {
            param1.data["view"] = true;
         }
         var _loc2_:BuyAnimalWindow = new BuyAnimalWindow();
         _loc2_.data = param1.data;
         if(this._canClick)
         {
            this._API.open(_loc2_,"WildBuyTitle","领养野生动物");
         }
         else
         {
            this._API.open(_loc2_,"ViewWildAnimalTitle","查看野生动物属性");
         }
      }
      
      public function init() : void
      {
         this._dataTools = DataTools.getInstance();
         this._dataTools.addEventListener(DataTools.GET_MORALEXP,this.getExp);
         this._dataTools.addEventListener(DataTools.GET_WILDANIMALS,this.getAnimals);
         this.addLipiTile();
         this.addText();
         var _loc1_:TextFormat = new TextFormat("Verdana",12,8999699,null,null,null,null,null,TextFormatAlign.LEFT);
         _loc1_.leading = 10;
         this.infoText = new TextField();
         this.infoText.selectable = false;
         this.infoText.width = width - 200;
         this.infoText.height = 24;
         this.infoText.x = 32;
         this.infoText.y = 60;
         this.infoText.wordWrap = true;
         this.infoText.multiline = true;
         this.infoText.autoSize = TextFieldAutoSize.LEFT;
         this.infoText.defaultTextFormat = _loc1_;
         addChild(this.infoText);
         CmdTools.getInstance().getWildAnimals();
      }
      
      private function addText() : void
      {
         var _loc1_:TextFormat = new TextFormat("Verdana",12,8999699,null,null,null,null,null,"center");
         var _loc2_:TextField = new TextField();
         _loc2_.backgroundColor = 16777176;
         _loc2_.background = true;
         _loc2_.width = 480;
         _loc2_.height = 18;
         _loc2_.x = 9;
         _loc2_.y = 34;
         _loc2_.selectable = false;
         addChild(_loc2_);
         _loc2_.defaultTextFormat = _loc1_;
         addChild(_loc2_);
         _loc2_.htmlText = "放养野生动物可以赚人品，捡水晶，快领取后去好友家放养吧！";
         this.yellowTip = _loc2_;
      }
      
      private function childOut(param1:ViewEvent) : void
      {
         this._API.hideTip();
      }
      
      private function childOver(param1:ViewEvent) : void
      {
         var _loc2_:String = param1.data["lock"] ? param1.data["cName"] + "(人品不足)" : param1.data["cName"];
         _loc2_ += "\n动物最高价值：" + param1.data["saleMoney"];
         _loc2_ += "\n领养所需人品：" + param1.data["needExp"];
         this._API.showTip("MouseTip",_loc2_);
      }
   }
}

