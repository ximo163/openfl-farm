package wild.com.Scene.fightbar
{
   import flash.display.SimpleButton;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.ToolBase;
   
   public class Tool_Hunter extends ToolBase
   {
      
      public function Tool_Hunter()
      {
         super();
         var _loc1_:SimpleButton = CmdAPI.getInstance().api.getMaterial("Wild_Tool_Hunter") as SimpleButton;
         addChild(_loc1_);
      }
   }
}

