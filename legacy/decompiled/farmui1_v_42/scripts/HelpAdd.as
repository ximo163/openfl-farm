package
{
   import flash.display.MovieClip;
   import flash.text.TextField;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol347")]
   public dynamic class HelpAdd extends MovieClip
   {
      
      public var num:TextField;
      
      public function HelpAdd()
      {
         super();
         addFrameScript(21,frame22);
      }
      
      internal function frame22() : *
      {
         if(parent)
         {
            parent.removeChild(this);
         }
         stop();
      }
   }
}

