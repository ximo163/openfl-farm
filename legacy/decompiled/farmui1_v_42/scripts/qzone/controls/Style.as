package qzone.controls
{
   import flash.filters.ColorMatrixFilter;
   
   public class Style
   {
      
      private static var disableFilter:Array;
      
      private static var rollOverFilter:Array;
      
      private static var hitFilter:Array;
      
      private static var rollOutFilter:Array;
      
      public function Style()
      {
         super();
      }
      
      public static function getDisableFilter() : Array
      {
         if(disableFilter == null)
         {
            creatDisableFilter();
         }
         return disableFilter;
      }
      
      private static function creatRollOutFilter() : void
      {
         rollOutFilter = [];
      }
      
      private static function creatHitFilter() : void
      {
         hitFilter = [new ColorMatrixFilter([1,0,0,0,10,0,1,0,0,10,0,0,1,0,10,0,0,0,1,0])];
      }
      
      public static function getRollOutFilter() : Array
      {
         if(rollOutFilter == null)
         {
            creatRollOutFilter();
         }
         return rollOutFilter;
      }
      
      public static function getHitFilter() : Array
      {
         if(hitFilter == null)
         {
            creatHitFilter();
         }
         return hitFilter;
      }
      
      private static function creatDisableFilter() : void
      {
         disableFilter = [new ColorMatrixFilter([0.3086000084877014,0.6093999743461609,0.0820000022649765,0,0,0.3086000084877014,0.6093999743461609,0.0820000022649765,0,0,0.3086000084877014,0.6093999743461609,0.0820000022649765,0,0,0,0,0,1,0])];
      }
      
      private static function creatRollOverFilter() : void
      {
         rollOverFilter = [new ColorMatrixFilter([1,0,0,0,30,0,1,0,0,30,0,0,1,0,30,0,0,0,1,0])];
      }
      
      public static function getRollOverFilter() : Array
      {
         if(rollOverFilter == null)
         {
            creatRollOverFilter();
         }
         return rollOverFilter;
      }
   }
}

