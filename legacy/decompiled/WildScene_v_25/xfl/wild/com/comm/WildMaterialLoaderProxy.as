package wild.com.comm
{
   import flash.display.MovieClip;
   import wild.com.Shell.command.CmdSetup;
   
   public class WildMaterialLoaderProxy extends MaterialLoaderProxy
   {
      
      public function WildMaterialLoaderProxy()
      {
         super();
      }
      
      private function laodWildAnimal() : void
      {
         var _loc1_:String = CmdSetup.getWildAnimalIcon(_type,_id);
         load(_loc1_);
      }
      
      private function loadWeapon() : void
      {
         _API.requestClass("Weapon_Icon_" + _addOn["type"] + "_" + _id,this.addWeapon,_API.getURL("wildaweapon",{"id":_id}));
      }
      
      private function laodWild() : void
      {
         var _loc1_:String = CmdSetup.getWildIcon(_type,_id,_addOn["type"]);
         load(_loc1_);
      }
      
      private function addWeapon() : void
      {
         var _loc1_:MovieClip = _API.getMaterial("Weapon_Icon_" + _addOn["type"] + "_" + _id) as MovieClip;
         addChild(_loc1_);
      }
      
      override public function setContent(param1:String, param2:int, param3:Object = null) : void
      {
         super.setContent(param1,param2,param3);
         if(param1 == "wild_animal")
         {
            this.laodWildAnimal();
         }
         if(param1 == "wild_animal_big")
         {
            this.laodWildAnimal();
         }
         if(param1 == "wild_drop")
         {
            this.laodWild();
         }
         if(param1 == "weapon")
         {
            this.loadWeapon();
         }
      }
   }
}

