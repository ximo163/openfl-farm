package wild.com.Scene.fightbar
{
   import flash.display.SimpleButton;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.ToolBase;
   
   public class Tool_Gun extends ToolBase
   {
      
      public function Tool_Gun()
      {
         super();
         var _loc1_:SimpleButton = CmdAPI.getInstance().api.getMaterial("Wild_Tool_Gun") as SimpleButton;
         addChild(_loc1_);
      }
   }
}

