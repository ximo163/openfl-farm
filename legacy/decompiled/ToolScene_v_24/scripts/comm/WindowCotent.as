package comm
{
   import flash.display.Sprite;
   import flash.text.TextField;
   
   public class WindowCotent extends Sprite
   {
      
      public var titleName:String;
      
      private var _h:Number;
      
      private var _w:Number;
      
      public var windowName:String;
      
      public var yellowTip:TextField;
      
      public function WindowCotent()
      {
         super();
      }
      
      override public function get width() : Number
      {
         return this._w;
      }
      
      override public function get height() : Number
      {
         return this._h;
      }
      
      override public function set width(param1:Number) : void
      {
         this._w = param1;
      }
      
      override public function set height(param1:Number) : void
      {
         this._h = param1;
      }
   }
}

