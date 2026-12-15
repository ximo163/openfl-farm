package
{
   import flash.display.MovieClip;
   import flash.display.SimpleButton;
   import flash.text.TextField;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol227")]
   public dynamic class WarehouseForm2 extends MovieClip
   {
      
      public var initialPrice:TextField;
      
      public var cropName:TextField;
      
      public var unlock_btn:SimpleButton;
      
      public var price:TextField;
      
      public var income:TextField;
      
      public function WarehouseForm2()
      {
         super();
         addFrameScript(0,frame1);
      }
      
      internal function frame1() : *
      {
         stop();
      }
   }
}

