package wild.com.Scene.attack
{
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.filters.ColorMatrixFilter;
   import wild.com.Shell.command.CmdAPI;
   
   public class AttackButton extends Sprite
   {
      
      private var _enabled:Boolean = false;
      
      private var cf:ColorMatrixFilter = new ColorMatrixFilter([0.3086,0.6094,0.082,0,0,0.3086,0.6094,0.082,0,0,0.3086,0.6094,0.082,0,0,0,0,0,1,0]);
      
      private var _name:String;
      
      public var tips:String = "";
      
      private var _API:IBeastAPI = CmdAPI.getInstance().api;
      
      public function AttackButton(param1:MovieClip)
      {
         super();
         addChild(param1);
         param1.mouseChildren = false;
         param1.buttonMode = true;
         param1.useHandCursor = true;
         this._name = param1.name;
         this.addEventListener(MouseEvent.ROLL_OVER,this.onRollOver);
         this.addEventListener(MouseEvent.ROLL_OUT,this.onRollOut);
      }
      
      override public function get name() : String
      {
         return this._name;
      }
      
      private function onRollOut(param1:MouseEvent) : void
      {
         this._API.hideTip();
      }
      
      private function onRollOver(param1:MouseEvent) : void
      {
         this._API.showTip("MouseTip",this.tips);
      }
      
      override public function get mouseEnabled() : Boolean
      {
         return this._enabled;
      }
      
      override public function set mouseEnabled(param1:Boolean) : void
      {
         this._enabled = param1;
         if(param1 == false)
         {
            filters = [this.cf];
         }
         else
         {
            filters = null;
         }
      }
   }
}

