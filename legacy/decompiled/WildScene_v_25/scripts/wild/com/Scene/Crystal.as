package wild.com.Scene
{
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import gs.TweenLite;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   
   public class Crystal extends Sprite
   {
      
      private var _preCursorName:String;
      
      private var _data:Object;
      
      public var index:int;
      
      private var _mc:MovieClip;
      
      private var _preCursorArgument:*;
      
      private var _API:IBeastAPI = CmdAPI.getInstance().api;
      
      public function Crystal(param1:Object = null)
      {
         super();
         this.data = param1;
         this.useHandCursor = true;
         this.buttonMode = true;
         this.cacheAsBitmap = true;
         this._API = CmdAPI.getInstance().api;
         this.addEventListener(MouseEvent.ROLL_OVER,this.onRollover);
      }
      
      private function onRollout(param1:MouseEvent) : void
      {
         param1.stopImmediatePropagation();
         this.removeEventListener(MouseEvent.ROLL_OUT,this.onRollout);
         this._API.hideTip();
         if(this._preCursorName != null && this._preCursorName != "")
         {
            if(this._preCursorArgument != null)
            {
               this._API.setCursor(this._preCursorName,this._preCursorArgument,this._preCursorArgument["material"]);
               return;
            }
         }
         this._API.useSystemCurosr(false);
      }
      
      public function get data() : Object
      {
         return this._data;
      }
      
      public function clear(param1:Boolean = true) : void
      {
         var _loc2_:MovieClip = null;
         if(param1)
         {
            _loc2_ = this._API.getMaterial("AddCrystal") as MovieClip;
            addChild(_loc2_);
            _loc2_.x = this.width / 2;
            _loc2_.y = this.height / 2;
         }
         TweenLite.goto(this,0.5,{
            "alpha":0,
            "onComplete":this.showComplete
         });
      }
      
      private function onRollover(param1:MouseEvent) : void
      {
         param1.stopImmediatePropagation();
         this._preCursorName = this._API.cursorName;
         this._preCursorArgument = this._API.cursorArgument;
         this._API.useSystemCurosr(true);
         this._API.showTip("MouseTip",DataShell.getDropInfo(this._data["id"]).@name);
         this.addEventListener(MouseEvent.ROLL_OUT,this.onRollout,false,0,true);
      }
      
      public function set data(param1:Object) : void
      {
         this._data = param1;
         if(!this._mc)
         {
            this._mc = this._API.getMaterial("Drop_" + this._data["type"] + "_" + this._data["id"]) as MovieClip;
         }
         addChild(this._mc);
      }
      
      private function showComplete() : void
      {
         if(parent)
         {
            parent.removeChild(this);
         }
      }
   }
}

