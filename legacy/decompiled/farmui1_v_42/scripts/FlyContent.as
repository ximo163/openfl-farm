package
{
   import flash.display.MovieClip;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol25")]
   public dynamic class FlyContent extends MovieClip
   {
      
      public var a1:MovieClip;
      
      public var a2:MovieClip;
      
      public var a4:MovieClip;
      
      public var a3:MovieClip;
      
      public function FlyContent()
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

