package
{
   import adobe.utils.*;
   import flash.accessibility.*;
   import flash.display.*;
   import flash.errors.*;
   import flash.events.*;
   import flash.external.*;
   import flash.filters.*;
   import flash.geom.*;
   import flash.media.*;
   import flash.net.*;
   import flash.printing.*;
   import flash.profiler.*;
   import flash.sampler.*;
   import flash.system.*;
   import flash.text.*;
   import flash.ui.*;
   import flash.utils.*;
   import flash.xml.*;
   
   [Embed(source="/_assets/assets.swf", symbol="symbol115")]
   public dynamic class BB extends MovieClip
   {
      
      public var nummc:MovieClip;
      
      public var num:Number;
      
      public function BB()
      {
         super();
         addFrameScript(0,frame1,8,frame9,24,frame25);
      }
      
      internal function frame25() : *
      {
         dispatchEvent(new Event("bbclear"));
         stop();
         if(parent)
         {
            parent.removeChild(this);
         }
      }
      
      internal function frame1() : *
      {
         num = 1;
         stop();
      }
      
      internal function frame9() : *
      {
         nummc.num.text = "X" + num;
      }
   }
}

