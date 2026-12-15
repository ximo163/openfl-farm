package
{
   import flash.display.MovieClip;
   import flash.text.TextField;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol29")]
   public dynamic class SpecialFeedEnd extends MovieClip
   {
      
      public var time:TextField;
      
      public var t:String;
      
      public function SpecialFeedEnd()
      {
         super();
         addFrameScript(0,frame1,32,frame33,59,frame60);
      }
      
      internal function frame1() : *
      {
         t = "减少5分钟";
      }
      
      internal function frame33() : *
      {
         time.text = t;
      }
      
      internal function frame60() : *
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

