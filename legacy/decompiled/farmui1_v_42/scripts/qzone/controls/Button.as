package qzone.controls
{
   import flash.display.MovieClip;
   import flash.events.Event;
   import flash.events.MouseEvent;
   
   public class Button extends MovieClip
   {
      
      private var _disableFilter:Array;
      
      private var _enabled:Boolean = true;
      
      private var _overFilter:Array;
      
      private var _buttonMode:Boolean = true;
      
      private var _outFileter:Array;
      
      private var _f:Number = 0;
      
      private var _hitFilert:Array;
      
      private var _selected:Boolean = false;
      
      public function Button()
      {
         super();
         this.stop();
         _outFileter = Style.getRollOutFilter();
         _overFilter = Style.getRollOverFilter();
         _hitFilert = Style.getHitFilter();
         _disableFilter = Style.getDisableFilter();
         this.mouseChildren = false;
         this.buttonMode = _buttonMode;
         updateStatus();
      }
      
      private function addEvent() : *
      {
         this.addEventListener(MouseEvent.ROLL_OVER,onRollOver);
         this.addEventListener(MouseEvent.ROLL_OUT,onRollOut);
         this.addEventListener(MouseEvent.MOUSE_DOWN,onPress);
         this.addEventListener(MouseEvent.MOUSE_UP,onRelease);
      }
      
      override public function get enabled() : Boolean
      {
         return _enabled;
      }
      
      override public function set enabled(param1:Boolean) : void
      {
         if(param1 != _enabled)
         {
            _enabled = param1;
            super.enabled = param1;
            updateStatus();
         }
      }
      
      public function get selected() : Boolean
      {
         return _selected;
      }
      
      private function updateStatus() : void
      {
         if(false == _enabled)
         {
            removeEvent();
            this.filters = this._disableFilter;
            this.mouseEnabled = false;
         }
         else
         {
            addEvent();
            this.filters = this._outFileter;
            this.mouseEnabled = true;
         }
      }
      
      private function onPress(param1:Event) : void
      {
         this.filters = this._hitFilert;
      }
      
      private function onRelease(param1:Event) : void
      {
         this.filters = this._overFilter;
      }
      
      private function onRollOver(param1:Event) : void
      {
         this.filters = this._overFilter;
      }
      
      private function onRollOut(param1:Event) : void
      {
         this.filters = this._outFileter;
      }
      
      public function set selected(param1:Boolean) : void
      {
         if(param1 != selected)
         {
            _selected = param1;
            if(_selected == true)
            {
               this.gotoAndStop(2);
            }
            else
            {
               this.gotoAndStop(1);
            }
            updateStatus();
         }
      }
      
      private function removeEvent() : *
      {
         this.removeEventListener(MouseEvent.ROLL_OVER,onRollOver);
         this.removeEventListener(MouseEvent.ROLL_OUT,onRollOut);
         this.removeEventListener(MouseEvent.MOUSE_DOWN,onPress);
         this.removeEventListener(MouseEvent.MOUSE_UP,onRelease);
      }
   }
}

