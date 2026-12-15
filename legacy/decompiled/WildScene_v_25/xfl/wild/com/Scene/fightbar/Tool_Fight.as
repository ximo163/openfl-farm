package wild.com.Scene.fightbar
{
   import flash.display.SimpleButton;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.ToolBase;
   
   public class Tool_Fight extends ToolBase
   {
      
      public function Tool_Fight()
      {
         super();
         var _loc1_:SimpleButton = CmdAPI.getInstance().api.getMaterial("Wild_Tool_Fight") as SimpleButton;
         addChild(_loc1_);
      }
   }
}

