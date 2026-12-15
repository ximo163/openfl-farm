package farmui1_fla
{
   import flash.display.MovieClip;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol24")]
   public dynamic class a_151 extends MovieClip
   {
      
      public function a_151()
      {
         super();
         addFrameScript(0,frame1,130,frame131);
      }
      
      internal function frame131() : *
      {
         gotoAndPlay(2);
      }
      
      internal function frame1() : *
      {
         gotoAndPlay(Math.floor(Math.random() * 100));
      }
   }
}

