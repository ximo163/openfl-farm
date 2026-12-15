package wild.com.Tools.window.buy
{
   import com.minutes.ViewEvent;
   import com.minutes.ui.collections.LipiListChild;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.MoneyIcon;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class AnimalItem extends LipiListChild
   {
      
      public static var CHILD_OVER:String = "childOver";
      
      public static var CHILD_OUT:String = "childOut";
      
      public static var CHILD_MOVE:String = "childMove";
      
      private var amountText:TextField;
      
      public var _material:WildMaterialLoaderProxy;
      
      private var _API:IBeastAPI;
      
      private var priceText:TextField;
      
      public function AnimalItem()
      {
         super();
         this._API = CmdAPI.getInstance().api;
         this.buttonMode = true;
         this.useHandCursor = true;
         this._material = new WildMaterialLoaderProxy();
         addChild(this._material);
         addEventListener(MouseEvent.CLICK,this.onClick);
         addEventListener(MouseEvent.ROLL_OVER,this.onOver);
         addEventListener(MouseEvent.ROLL_OUT,this.onOut);
         var _loc1_:MoneyIcon = new MoneyIcon();
         addChild(_loc1_);
         this.priceText = new TextField();
         this.priceText.defaultTextFormat = new TextFormat("Verdana",11,294176,true,null,null,null,null,TextFormatAlign.LEFT);
         this.priceText.selectable = false;
         this.priceText.width = 45;
         this.priceText.height = 23;
         addChild(this.priceText);
         this.priceText.x = 27;
         this.priceText.y = 65;
         _loc1_.x = -5;
         _loc1_.y = 65;
      }
      
      private function onLoadCompete(param1:Event) : void
      {
      }
      
      private function onClick(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK,true);
         _loc2_.data = data;
         dispatchEvent(_loc2_);
      }
      
      private function onOut(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OUT,true);
         _loc2_.data = data;
         dispatchEvent(_loc2_);
      }
      
      private function onOver(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OVER,true);
         _loc2_.data = data;
         dispatchEvent(_loc2_);
      }
      
      override public function set data(param1:Object) : void
      {
         super.data = param1;
         this._material.setContent("wild_animal",data["type"]);
         this.priceText.text = param1["price"];
      }
   }
}

