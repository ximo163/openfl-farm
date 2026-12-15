package
{
   import flash.display.MovieClip;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol336")]
   public dynamic class Grass extends MovieClip
   {
      
      public var movie:MovieClip;
      
      public var bg:MovieClip;
      
      public function Grass()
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

