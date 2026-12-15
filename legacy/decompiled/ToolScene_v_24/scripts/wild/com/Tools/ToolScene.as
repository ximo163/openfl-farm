package wild.com.Tools
{
   import flash.display.DisplayObjectContainer;
   import flash.display.Sprite;
   import flash.events.Event;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.wildtoolbar.BeastPack;
   
   [SWF(width="500", height="375", backgroundColor="#869ca7", frameRate="24")]
   public class ToolScene extends Sprite
   {
      
      private var _cmdTools:CmdTools;
      
      private var _beastPack:BeastPack;
      
      private var _bt:DisplayObjectContainer;
      
      private var _dataTools:DataTools;
      
      private var _API:IBeastAPI;
      
      public function ToolScene()
      {
         super();
         this._API = CmdAPI.getInstance().api;
         this._cmdTools = CmdTools.getInstance();
         this._API.addEventListener(EvtAPI.HIDE_BEAST_PACK,this.hidePack);
         this._API.addEventListener(EvtAPI.SHOW_BEAST_PACK,this.onShowBeastPack);
         this._dataTools = DataTools.getInstance();
         this._dataTools.addEventListener(DataShell.REWARD_CHANGE,this.onRewardChange);
         this.init();
         DataShell.toolLoaded = 2;
      }
      
      private function hidePack(param1:EvtAPI = null) : void
      {
         if(this._bt.parent.contains(this._beastPack))
         {
            this._bt.parent.removeChild(this._beastPack);
            this._beastPack.visible = false;
         }
      }
      
      private function initBeast() : void
      {
         if(!this._beastPack)
         {
            this._beastPack = new BeastPack();
            this._beastPack.visible = false;
         }
         this._beastPack.x = this._bt.x + this._bt.width - this._beastPack.width;
         this._beastPack.y = this._bt.y - this._beastPack.height - 10;
         this._beastPack.visible = !this._beastPack.visible;
         this._bt.parent.addChild(this._beastPack);
         this._beastPack.visible = true;
      }
      
      private function init() : void
      {
         DataTools.InIData = DataShell.InIData;
         this._cmdTools.doEnterBeast(DataShell.getInstance().data);
         this._bt = this._API.beastPackContainer;
         this.initBeast();
         CmdTools.getInstance().getUserBeast(this.hidePack);
      }
      
      private function onShowBeastPack(param1:Event) : void
      {
         if(this._beastPack.visible)
         {
            this._bt.parent.removeChild(this._beastPack);
            this._beastPack.visible = false;
         }
         else
         {
            this._bt.parent.addChild(this._beastPack);
            this._beastPack.visible = true;
            CmdTools.getInstance().getUserBeast(this.hidePack);
         }
      }
      
      private function onRewardChange(param1:Event) : void
      {
         CmdAPI.getInstance().api.showReward(this._dataTools.hasReward);
      }
   }
}

