package wild.com.Scene.fightbar
{
   import flash.display.SimpleButton;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.ToolBase;
   
   public class Tool_Dog extends ToolBase
   {
      
      public function Tool_Dog()
      {
         super();
         var _loc1_:SimpleButton = CmdAPI.getInstance().api.getMaterial("Wild_Tool_Dog") as SimpleButton;
         addChild(_loc1_);
      }
   }
}

