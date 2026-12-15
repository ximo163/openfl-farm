package qzone.controls
{
   import flash.display.MovieClip;
   import flash.events.Event;
   import flash.events.MouseEvent;
   
   public class Button extends MovieClip
   {
      
      private var _enabled:Boolean = true;
      
      private var _f:Number = 0;
      
      private var _outFileter:Array;
      
      private var _overFilter:Array;
      
      private var _hitFilert:Array;
      
      private var _disableFilter:Array;
      
      private var _selected:Boolean = false;
      
      private var _buttonMode:Boolean = true;
      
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
      
      override public function set enabled(param1:Boolean) : void
      {
         if(param1 != _enabled)
         {
            _enabled = param1;
            super.enabled = param1;
            updateStatus();
         }
      }
      
      override public function get enabled() : Boolean
      {
         return _enabled;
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
      
      public function get selected() : Boolean
      {
         return _selected;
      }
      
      private function addEvent() : *
      {
         this.addEventListener(MouseEvent.ROLL_OVER,onRollOver);
         this.addEventListener(MouseEvent.ROLL_OUT,onRollOut);
         this.addEventListener(MouseEvent.MOUSE_DOWN,onPress);
         this.addEventListener(MouseEvent.MOUSE_UP,onRelease);
      }
      
      private function removeEvent() : *
      {
         this.removeEventListener(MouseEvent.ROLL_OVER,onRollOver);
         this.removeEventListener(MouseEvent.ROLL_OUT,onRollOut);
         this.removeEventListener(MouseEvent.MOUSE_DOWN,onPress);
         this.removeEventListener(MouseEvent.MOUSE_UP,onRelease);
      }
      
      private function onRollOut(param1:Event) : void
      {
         this.filters = this._outFileter;
      }
      
      private function onRollOver(param1:Event) : void
      {
         this.filters = this._overFilter;
      }
      
      private function onPress(param1:Event) : void
      {
         this.filters = this._hitFilert;
      }
      
      private function onRelease(param1:Event) : void
      {
         this.filters = this._overFilter;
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
   }
}

