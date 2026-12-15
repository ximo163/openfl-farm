package wild.com.Scene.fightbar
{
   import flash.display.DisplayObject;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.ToolBase;
   
   public class Tool_Arrow extends ToolBase
   {
      
      public function Tool_Arrow()
      {
         var _loc1_:* = undefined;
         super();
         var _loc2_:IBeastAPI = CmdAPI.getInstance().api;
         _loc1_ = _loc2_.getMaterial("WildToolArrow");
         addChild(_loc1_ as DisplayObject);
      }
   }
}

