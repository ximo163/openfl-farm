package wild.com.Scene.attack
{
   import com.minutes.ViewEvent;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import gs.TweenLite;
   import wild.com.Scene.CmdScene;
   import wild.com.Scene.WildStage;
   import wild.com.Scene.fightbar.WildPack;
   import wild.com.Shell.command.CmdAPI;
   
   public class AttackMenu extends Sprite
   {
      
      private var dogBtn:AttackButton;
      
      public var container:WildStage;
      
      private var hunterBtn:AttackButton;
      
      private var _data:Object;
      
      private var _gunsPack:WildPack;
      
      public var selectedAnimalIndex:int;
      
      private var fightBtn:AttackButton;
      
      private var _API:IBeastAPI;
      
      private var gunBtn:AttackButton;
      
      private var _menu:MovieClip;
      
      public function AttackMenu()
      {
         super();
         this._API = CmdAPI.getInstance().api;
         this._menu = this._API.getMaterial("AttackMenu" + this._API.ISFARM) as MovieClip;
         addChild(this._menu);
         this.cacheAsBitmap = true;
         this.addEventListener(MouseEvent.ROLL_OVER,this.onRollOver);
         this.addEventListener(MouseEvent.ROLL_OUT,this.onRollOut);
         if(!this._API.ISFARM)
         {
            this.hunterBtn = new AttackButton(this._menu.Hunter);
         }
         else
         {
            this.hunterBtn = new AttackButton(this._menu.Dog);
         }
         this.fightBtn = new AttackButton(this._menu.Fight);
         this.gunBtn = new AttackButton(this._menu.Gun);
         addChild(this.fightBtn);
         addChild(this.gunBtn);
         addChild(this.hunterBtn);
         this.fightBtn.addEventListener(MouseEvent.CLICK,this.onMenuClick);
         this.gunBtn.addEventListener(MouseEvent.ROLL_OVER,this.openSubMenu);
         this.gunBtn.addEventListener(MouseEvent.ROLL_OUT,this.clearSubMenu);
         this.hunterBtn.addEventListener(MouseEvent.CLICK,this.onMenuClick);
      }
      
      private function onMenuClick(param1:MouseEvent) : void
      {
         if(param1.currentTarget == this.fightBtn && this.fightBtn.mouseEnabled)
         {
            this.container._playing = true;
            CmdScene.getInstance().acctckBeast(this.selectedAnimalIndex,param1.currentTarget.name);
         }
         if(param1.currentTarget == this.hunterBtn && this.hunterBtn.mouseEnabled)
         {
            this.container._playing = true;
            CmdScene.getInstance().acctckBeast(this.selectedAnimalIndex,param1.currentTarget.name);
         }
      }
      
      private function childClick(param1:ViewEvent) : void
      {
         CmdScene.getInstance().acctckBeast(this.selectedAnimalIndex,"Gun",param1.data.id);
         this.clearSubMenu();
         this.visible = false;
      }
      
      private function openSubMenu(param1:MouseEvent) : void
      {
         if(!this.gunBtn.mouseEnabled)
         {
            return;
         }
         if(!this._gunsPack)
         {
            this._gunsPack = new WildPack();
            this._gunsPack.x = this.gunBtn.width - 5;
            this._gunsPack.y = -25;
            this._gunsPack.childClickFn = this.childClick;
            this._gunsPack.scaleX = 1;
            this._gunsPack.scaleY = 1;
            this._gunsPack.autoHide = false;
         }
         this._gunsPack.getData();
         this._gunsPack.visible = true;
         this.gunBtn.addChild(this._gunsPack);
      }
      
      private function showComplete() : void
      {
         if(Boolean(this.container) && super.visible)
         {
            this.container.addEventListener(MouseEvent.CLICK,this.stageClick);
         }
      }
      
      private function onRollOut(param1:MouseEvent) : void
      {
         this._API.useSystemCurosr(false);
         this._API.setCursor("Cursor_Wild_Arrow",null,"CursorWildArrow");
      }
      
      public function set data(param1:Object) : void
      {
         var _loc4_:Boolean = false;
         var _loc5_:Boolean = false;
         this._data = param1;
         if(this._data["status"] == 6)
         {
            this.hunterBtn.mouseEnabled = false;
            this.hunterBtn.tips = "动物已经昏迷,不能驱赶。";
            this.fightBtn.mouseEnabled = false;
            this.gunBtn.mouseEnabled = false;
            this.fightBtn.tips = "动物已经昏迷,不能驱赶。";
            this.gunBtn.tips = "动物已经昏迷,不能驱赶。";
            return;
         }
         this.fightBtn.tips = "肉搏";
         this.gunBtn.tips = "使用武器";
         this.hunterBtn.tips = "召唤" + this._API.tipString("hunterName");
         if(!this._API.isMe())
         {
            this.hunterBtn.mouseEnabled = false;
            this.hunterBtn.tips = "好友家不能使用" + this._API.tipString("hunterName");
         }
         else if(this._API.canUserHunter)
         {
            this.hunterBtn.mouseEnabled = true;
         }
         else
         {
            this.hunterBtn.mouseEnabled = false;
            this.hunterBtn.tips = this._API.tipString("hunterError");
         }
         this.fightBtn.mouseEnabled = true;
         this.gunBtn.mouseEnabled = true;
         var _loc2_:Array = this._data.attack;
         var _loc3_:int = 0;
         while(_loc3_ < _loc2_.length)
         {
            if(_loc2_[_loc3_].fid == this._API.hostFid)
            {
               _loc4_ = false;
               _loc5_ = false;
               if(_loc2_[_loc3_]["flag"] == 1 || _loc2_[_loc3_]["flag"] == 8)
               {
                  _loc4_ = true;
               }
               if(_loc2_[_loc3_]["flag"] == 2 || _loc2_[_loc3_]["flag"] == 4)
               {
                  _loc5_ = true;
               }
               if(_loc4_)
               {
                  this.fightBtn.mouseEnabled = false;
                  this.gunBtn.mouseEnabled = false;
                  this.fightBtn.tips = "已经肉搏或者已经使用过武器";
                  this.gunBtn.tips = "已经肉搏或者已经使用过武器";
               }
               if(_loc5_)
               {
                  if(this.hunterBtn)
                  {
                     this.hunterBtn.mouseEnabled = false;
                     this.hunterBtn.tips = "已经使用过" + this._API.tipString("hunterName");
                  }
                  if(this.dogBtn)
                  {
                     this.dogBtn.mouseEnabled = false;
                  }
               }
            }
            _loc3_++;
         }
      }
      
      override public function set visible(param1:Boolean) : void
      {
         super.visible = param1;
         if(param1)
         {
            this.alpha = 0;
            TweenLite.goto(this,0.5,{
               "alpha":1,
               "onComplete":this.showComplete
            });
         }
      }
      
      private function stageClick(param1:MouseEvent) : void
      {
         super.visible = false;
         if(this.container)
         {
            this.container.removeEventListener(MouseEvent.CLICK,this.stageClick);
         }
      }
      
      private function onRollOver(param1:MouseEvent) : void
      {
         this._API.useSystemCurosr(true);
      }
      
      private function clearSubMenu(param1:MouseEvent = null) : void
      {
         if(this._gunsPack)
         {
            this._gunsPack.visible = false;
         }
         if(Boolean(this._gunsPack) && Boolean(this._gunsPack.parent))
         {
            this._gunsPack.parent.removeChild(this._gunsPack);
         }
      }
      
      override public function get visible() : Boolean
      {
         return super.visible;
      }
   }
}

