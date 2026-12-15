package
{
   import flash.display.MovieClip;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol342")]
   public dynamic class FlyDead extends MovieClip
   {
      
      public function FlyDead()
      {
         super();
         addFrameScript(8,frame9);
      }
      
      internal function frame9() : *
      {
         if(parent)
         {
            parent.removeChild(this);
         }
         stop();
      }
   }
}

