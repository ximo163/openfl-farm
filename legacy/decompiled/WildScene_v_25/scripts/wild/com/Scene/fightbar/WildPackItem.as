package wild.com.Scene.fightbar
{
   import com.minutes.ViewEvent;
   import com.minutes.ui.collections.LipiListChild;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.filters.GlowFilter;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class WildPackItem extends LipiListChild
   {
      
      private var amountText:TextField;
      
      private var _wildmaterproxy:WildMaterialLoaderProxy;
      
      public function WildPackItem()
      {
         super();
         buttonMode = true;
         useHandCursor = true;
         addEventListener(MouseEvent.CLICK,this.childClick);
         addEventListener(MouseEvent.ROLL_OVER,this.childOver);
         addEventListener(MouseEvent.ROLL_OUT,this.childOut);
         this._wildmaterproxy = new WildMaterialLoaderProxy();
         addChild(this._wildmaterproxy);
      }
      
      override public function set data(param1:Object) : void
      {
         super.data = param1;
         this.setAmount(this.data["num"]);
         this._wildmaterproxy.setContent("weapon",this.data["id"],{"type":"Small"});
         this._wildmaterproxy.hideBg();
      }
      
      private function onMaterialLoadOk(param1:Event) : void
      {
         this.mouseChildren = true;
         this.mouseEnabled = true;
      }
      
      private function childClick(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK,true);
         _loc2_.data = this.data;
         dispatchEvent(_loc2_);
      }
      
      private function childOver(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OVER,true);
         _loc2_.data = this.data;
         dispatchEvent(_loc2_);
      }
      
      private function childOut(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OUT,true);
         _loc2_.data = this.data;
         dispatchEvent(_loc2_);
      }
      
      override public function get data() : Object
      {
         return super.data;
      }
      
      private function setAmount(param1:int) : void
      {
         if(this.amountText == null)
         {
            this.amountText = new TextField();
            this.amountText.defaultTextFormat = new TextFormat("embedFontA",12,8999699,null,null,null,null,null,TextFormatAlign.RIGHT);
            this.amountText.embedFonts = true;
            this.amountText.width = 30;
            this.amountText.height = 16;
            this.amountText.autoSize = TextFieldAutoSize.LEFT;
            this.amountText.text = param1.toString();
            this.amountText.selectable = false;
            this.amountText.mouseEnabled = false;
         }
         this.amountText.text = param1.toString();
         this.amountText.x = 61 - this.amountText.textWidth - 5;
         this.amountText.y = 61 - this.amountText.height;
         addChild(this.amountText);
         this.amountText.filters = [new GlowFilter(16777215,1,2,2,10,2)];
      }
      
      private function onMaterialLoadError(param1:Event) : void
      {
         this.mouseChildren = false;
         this.mouseEnabled = false;
      }
   }
}

