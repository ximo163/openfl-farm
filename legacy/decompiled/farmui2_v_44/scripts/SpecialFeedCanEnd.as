package
{
   import flash.display.MovieClip;
   import flash.text.TextField;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol130")]
   public dynamic class SpecialFeedCanEnd extends MovieClip
   {
      
      public var time:TextField;
      
      public var t:String;
      
      public function SpecialFeedCanEnd()
      {
         super();
         addFrameScript(0,frame1,30,frame31,44,frame45);
      }
      
      internal function frame1() : *
      {
         stop();
         t = "";
      }
      
      internal function frame31() : *
      {
         time.text = t;
      }
      
      internal function frame45() : *
      {
         stop();
         gotoAndStop(1);
         if(parent)
         {
            parent.removeChild(this);
         }
      }
   }
}

