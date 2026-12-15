package wild.com.comm
{
   import flash.display.DisplayObject;
   import flash.display.Loader;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.IOErrorEvent;
   import flash.events.SecurityErrorEvent;
   import flash.net.URLRequest;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Shell.command.CmdSetup;
   
   public class MaterialLoaderProxy extends Sprite
   {
      
      private var _cardID:String;
      
      private var childObject:DisplayObject;
      
      protected var _type:String;
      
      protected var _addOn:Object;
      
      private var _bg:Sprite;
      
      private var _h:int = 61;
      
      private var _loader:Loader;
      
      private var _w:int = 61;
      
      protected var _id:int;
      
      public var _API:IBeastAPI;
      
      public function MaterialLoaderProxy()
      {
         super();
         this._w = this._h = 61;
         this._loader = new Loader();
         this._API = CmdAPI.getInstance().api;
         this._bg = this._API.getMaterial("MaterialLoading") as Sprite;
         addChild(this._bg);
      }
      
      private function onLoaderSecError(param1:SecurityErrorEvent = null) : void
      {
         var _loc2_:Sprite = this._API.getMaterial("MaterialLoadError") as Sprite;
         addChild(_loc2_);
         dispatchEvent(new Event("error"));
      }
      
      private function onLoaderError(param1:IOErrorEvent = null) : void
      {
         var _loc2_:Sprite = this._API.getMaterial("MaterialLoadError") as Sprite;
         addChild(_loc2_);
         dispatchEvent(new Event("error"));
      }
      
      private function loadPack() : void
      {
         var _loc1_:String = this._API.getShopIconUrl(this._id);
         this.load(_loc1_);
      }
      
      public function showBg() : void
      {
         this._bg.visible = true;
      }
      
      protected function load(param1:String) : void
      {
         this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE,this.onLoadComplete);
         this._loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR,this.onLoaderError);
         this._loader.contentLoaderInfo.addEventListener(SecurityErrorEvent.SECURITY_ERROR,this.onLoaderSecError);
         this._loader.load(new URLRequest(param1));
      }
      
      public function hideBg() : void
      {
         this._bg.visible = false;
      }
      
      private function loadOk(param1:Event) : void
      {
         addChild(this._loader);
      }
      
      private function laodWild() : void
      {
         var _loc1_:String = CmdSetup.getWildIcon(this._type,this._id,this._addOn["type"]);
         this.load(_loc1_);
      }
      
      public function setContent(param1:String, param2:int, param3:Object = null) : void
      {
         this._type = param1;
         this._id = param2;
         this._addOn = param3;
         if(param1 == "wild_drop")
         {
            this.laodWild();
         }
      }
      
      private function onLoadComplete(param1:Event) : void
      {
         addChild(this._loader);
         dispatchEvent(new Event(Event.COMPLETE));
      }
   }
}

