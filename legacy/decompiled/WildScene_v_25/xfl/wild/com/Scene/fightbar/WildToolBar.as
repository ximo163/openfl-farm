package wild.com.Scene.fightbar
{
   import com.minutes.ui.collections.SimpleCollection;
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import wild.com.Scene.CmdScene;
   import wild.com.Scene.DataScene;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.ToolBase;
   import wild.com.comm.Tool_Wild;
   
   public class WildToolBar extends SimpleCollection
   {
      
      private var aTool_Arrow:Tool_Arrow;
      
      private var aTool_Hunter:Tool_Hunter;
      
      private var aTool_Fight:Tool_Fight;
      
      private var aTool_Wild:Tool_Wild;
      
      private var wildOpen:Boolean = false;
      
      private var _showMe:Boolean = true;
      
      private var aTool_Gun:Tool_Gun;
      
      private var _API:IBeastAPI = CmdAPI.getInstance().api;
      
      private var aTool_Dog:Tool_Dog;
      
      public function WildToolBar()
      {
         super();
         bg = this._API.getMaterial("ToolBarBg") as Sprite;
         bg.height = 50;
         this.addTool();
         this.setPosition();
         addEventListener(Event.ADDED_TO_STAGE,this.onAddedToStage,false,0,true);
         this._API.addEventListener(EvtAPI.REWARD_CHANGE,this.onRewardChange);
         this._API.addEventListener(EvtAPI.HOST_CHANGE,this.onHostChange);
         this._API.addEventListener(EvtAPI.HUNTER_CHANGE,this.onHunterChange);
         this._API.addEventListener(EvtAPI.CURRENT_USER_CHANGE,this.showMe);
         this.addEventListener(MouseEvent.ROLL_OVER,this.onRollOver);
         this.addEventListener(MouseEvent.ROLL_OUT,this.onRollOut);
      }
      
      public function onHunterChange(param1:Event = null) : void
      {
         var _loc2_:Boolean = false;
         if(this._API.isMe())
         {
            _loc2_ = Boolean(this._API.canUserHunter);
            if(this._API.ISFARM == 0)
            {
               if(_loc2_)
               {
                  this.aTool_Hunter.enabled = true;
               }
               else
               {
                  this.aTool_Hunter.tipText = "没有看守员或者没有工资";
                  this.aTool_Hunter.enabled = false;
               }
            }
            else if(_loc2_)
            {
               this.aTool_Dog.enabled = true;
            }
            else
            {
               this.aTool_Dog.tipText = "没有狗或者没有狗粮了";
               this.aTool_Dog.enabled = false;
            }
         }
      }
      
      private function toolClick(param1:MouseEvent) : void
      {
         if(!param1.currentTarget.enabled)
         {
            return;
         }
         if(DataScene.loadingMaterial)
         {
            this._API.alertWindow("error","素材加载中请稍后!");
            return;
         }
         if(param1.currentTarget == this.aTool_Arrow)
         {
            this._API.setCursor("Cursor_Wild_Arrow",null,"CursorWildArrow");
         }
         else if(param1.currentTarget == this.aTool_Hunter)
         {
            this._API.setCursor("Cursor_Wild_Tool",{"name":"Hunter"},"Wild_Cursor_Hunter");
         }
         else if(param1.currentTarget == this.aTool_Dog)
         {
            this._API.setCursor("Cursor_Wild_Tool",{"name":"Dog"},"Wild_Cursor_Dog");
         }
         else if(param1.currentTarget == this.aTool_Fight)
         {
            this._API.setCursor("Cursor_Wild_Tool",{"name":"Fight"},"Wild_Cursor_Fight");
         }
         else if(param1.currentTarget == this.aTool_Gun)
         {
            dispatchEvent(new Event("gunClick"));
            CmdScene.getInstance().getWeapons();
         }
         else if(param1.currentTarget == this.aTool_Wild)
         {
            if(this.checkWildOpen() == false)
            {
               return;
            }
            this._API.setCursor("Cursor_Wild_Arrow",null,"CursorWildArrow");
            dispatchEvent(new Event("beast"));
         }
         param1.stopPropagation();
      }
      
      private function toolRollOut(param1:MouseEvent) : void
      {
         this._API.hideTip();
      }
      
      private function checkWildOpen() : Boolean
      {
         var _loc1_:int = int(this._API.getOpenExpLv("wild"));
         var _loc2_:int = int(this._API.getOpenYellowLv("wild"));
         if(this.wildOpen)
         {
            return true;
         }
         if(_loc1_ != 9999)
         {
            this._API.alertWindow("error","野生动物目前仅供农场" + _loc1_ + "级及以上用户优先体验");
         }
         else
         {
            this._API.alertWindow("error","放养野生动物功能正处于内测阶段，暂供黄钻" + _loc2_ + "级及以上用户优先体验，后续逐步开放，敬请期待！ <a href=\'event:wildInfo\'>点击查看详情 >></a>");
         }
         return false;
      }
      
      private function onAddedToStage(param1:Event) : void
      {
         removeEventListener(Event.ADDED_TO_STAGE,this.onAddedToStage);
      }
      
      private function toolRollOver(param1:MouseEvent) : void
      {
         this._API.showTip("MouseTip",(param1.currentTarget as ToolBase).tipText);
      }
      
      private function hideFn() : void
      {
         dispatchEvent(new Event("hidebeast"));
      }
      
      private function setPosition() : void
      {
         var _loc5_:DisplayObject = null;
         var _loc1_:int = 20;
         var _loc2_:int = 7;
         var _loc3_:Array = [this.aTool_Arrow,this.aTool_Hunter,this.aTool_Dog,this.aTool_Gun,this.aTool_Fight,this.aTool_Wild];
         var _loc4_:int = 0;
         while(_loc4_ < _loc3_.length)
         {
            _loc5_ = _loc3_[_loc4_] as DisplayObject;
            if(_loc5_.visible)
            {
               _loc5_.x = Math.floor(_loc1_);
               _loc5_.y = Math.floor(_loc2_);
               _loc1_ += _loc5_.width;
            }
            _loc4_++;
         }
         width = _loc1_ + 20;
         if(stage != null)
         {
            x = Math.floor((stage.stageWidth - width) / 2);
         }
      }
      
      private function onRollOver(param1:MouseEvent) : void
      {
         this._API.useSystemCurosr(true);
      }
      
      private function addTool() : void
      {
         this.aTool_Arrow = new Tool_Arrow();
         this.aTool_Arrow.tipText = "可拖动屏幕";
         this.aTool_Arrow.addEventListener(MouseEvent.CLICK,this.toolClick);
         this.aTool_Arrow.addEventListener(MouseEvent.ROLL_OVER,this.toolRollOver);
         this.aTool_Arrow.addEventListener(MouseEvent.ROLL_OUT,this.toolRollOut);
         addChild(this.aTool_Arrow);
         this.aTool_Hunter = new Tool_Hunter();
         this.aTool_Hunter.tipText = "召唤猎人";
         this.aTool_Hunter.addEventListener(MouseEvent.CLICK,this.toolClick);
         this.aTool_Hunter.addEventListener(MouseEvent.ROLL_OVER,this.toolRollOver);
         this.aTool_Hunter.addEventListener(MouseEvent.ROLL_OUT,this.toolRollOut);
         addChild(this.aTool_Hunter);
         this.aTool_Dog = new Tool_Dog();
         this.aTool_Dog.tipText = "召唤狗";
         this.aTool_Dog.addEventListener(MouseEvent.CLICK,this.toolClick);
         this.aTool_Dog.addEventListener(MouseEvent.ROLL_OVER,this.toolRollOver);
         this.aTool_Dog.addEventListener(MouseEvent.ROLL_OUT,this.toolRollOut);
         addChild(this.aTool_Dog);
         this.aTool_Gun = new Tool_Gun();
         this.aTool_Gun.tipText = "使用武器";
         this.aTool_Gun.addEventListener(MouseEvent.CLICK,this.toolClick);
         this.aTool_Gun.addEventListener(MouseEvent.ROLL_OVER,this.toolRollOver);
         this.aTool_Gun.addEventListener(MouseEvent.ROLL_OUT,this.toolRollOut);
         addChild(this.aTool_Gun);
         this.aTool_Fight = new Tool_Fight();
         this.aTool_Fight.tipText = "肉搏";
         this.aTool_Fight.addEventListener(MouseEvent.CLICK,this.toolClick);
         this.aTool_Fight.addEventListener(MouseEvent.ROLL_OVER,this.toolRollOver);
         this.aTool_Fight.addEventListener(MouseEvent.ROLL_OUT,this.toolRollOut);
         addChild(this.aTool_Fight);
         this.aTool_Wild = new Tool_Wild();
         this.aTool_Wild.tipText = "领养、放养野生动物";
         this.aTool_Wild.addEventListener(MouseEvent.CLICK,this.toolClick);
         this.aTool_Wild.addEventListener(MouseEvent.ROLL_OVER,this.toolRollOver);
         this.aTool_Wild.addEventListener(MouseEvent.ROLL_OUT,this.toolRollOut);
         addChild(this.aTool_Wild);
      }
      
      private function onRollOut(param1:MouseEvent) : void
      {
         this._API.useSystemCurosr(false);
      }
      
      public function showMe(param1:Event = null) : void
      {
         this._showMe = this._API.isMe();
         if(this._API.ISFARM)
         {
            this.aTool_Dog.visible = this._showMe;
            this.aTool_Hunter.visible = false;
         }
         else
         {
            this.aTool_Hunter.visible = this._showMe;
            this.aTool_Dog.visible = false;
         }
         this.setPosition();
      }
      
      public function onHostChange(param1:Event = null) : void
      {
         var _loc2_:Boolean = this._API.host["yellowstatus"] > 0 ? true : false;
         var _loc3_:int = int(this._API.getOpenExpLv("wild"));
         var _loc4_:int = int(this._API.getOpenYellowLv("wild"));
         if(this._API.openControlisOpen("wild"))
         {
            this.wildOpen = true;
         }
         else if(_loc2_ && this._API.host["yellowlevel"] >= _loc4_)
         {
            this.wildOpen = true;
         }
         else if(Boolean(this._API.ISFARM) && this._API.hostLevel >= _loc3_)
         {
            this.wildOpen = true;
         }
         else if(!this._API.ISFARM && this._API.host["flv"] >= _loc3_)
         {
            this.wildOpen = true;
         }
         else
         {
            this.wildOpen = false;
         }
         var _loc5_:MovieClip = this.aTool_Wild.forbidden(true,this._API.getMaterial("Icon_No") as MovieClip) as MovieClip;
         if(this.wildOpen)
         {
            this.aTool_Wild.forbidden(false);
            this.aTool_Wild.tipText = "领养、放养野生动物";
         }
         else if(_loc3_ != 9999)
         {
            this.aTool_Wild.forbidden(true,_loc5_);
            this.aTool_Wild.tipText = "野生动物目前仅供农场" + _loc3_ + "级及以上用户优先体验";
         }
         else
         {
            this.aTool_Wild.forbidden(true,_loc5_);
            this.aTool_Wild.tipText = "野生动物正在内测，暂供黄钻" + this._API.getOpenYellowLv("wild") + "级及以上用户优先体验";
         }
         this.setPosition();
      }
      
      private function onRewardChange(param1:EvtAPI) : void
      {
         this.aTool_Wild.actived = param1.data as Boolean;
      }
   }
}

