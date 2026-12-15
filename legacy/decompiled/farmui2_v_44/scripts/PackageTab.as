package
{
   import flash.display.MovieClip;
   import flash.display.SimpleButton;
   import flash.events.Event;
   import flash.events.MouseEvent;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol265")]
   public dynamic class PackageTab extends MovieClip
   {
      
      public var btn:SimpleButton;
      
      public function PackageTab()
      {
         super();
         addFrameScript(0,frame1,1,frame2);
      }
      
      internal function frame1() : *
      {
         btn.addEventListener(MouseEvent.CLICK,function():*
         {
            gotoAndStop(2);
            dispatchEvent(new Event("tool2"));
         });
         stop();
      }
      
      internal function frame2() : *
      {
         btn.addEventListener(MouseEvent.CLICK,function():*
         {
            gotoAndStop(1);
            dispatchEvent(new Event("tool"));
         });
      }
   }
}

