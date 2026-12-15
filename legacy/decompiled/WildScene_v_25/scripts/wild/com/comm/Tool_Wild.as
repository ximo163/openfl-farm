package wild.com.comm
{
   import flash.display.SimpleButton;
   import wild.com.Shell.command.CmdAPI;
   
   public class Tool_Wild extends ToolBase
   {
      
      private var _t:SimpleButton;
      
      private var _API:IBeastAPI = CmdAPI.getInstance().api;
      
      public function Tool_Wild()
      {
         super();
         this._t = this._API.getMaterial("Wild_Animal_Icon") as SimpleButton;
         addChild(this._t);
      }
      
      public function set actived(param1:Boolean) : void
      {
         removeChild(this._t);
         if(!param1)
         {
            this._t = this._API.getMaterial("Wild_Animal_Icon") as SimpleButton;
            addChildAt(this._t,0);
         }
         else
         {
            this._t = this._API.getMaterial("Wild_Animal_Icon_Active") as SimpleButton;
            addChildAt(this._t,0);
         }
      }
   }
}

