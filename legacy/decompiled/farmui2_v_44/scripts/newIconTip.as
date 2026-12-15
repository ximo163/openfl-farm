package
{
   import flash.display.MovieClip;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol24")]
   public dynamic class newIconTip extends MovieClip
   {
      
      public var tipMc:MovieClip;
      
      public function newIconTip()
      {
         super();
         addFrameScript(299,frame300);
      }
      
      internal function frame300() : *
      {
         stop();
      }
   }
}

