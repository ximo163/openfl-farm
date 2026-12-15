package wild.com.Tools.window.slot
{
   import com.minutes.ui.collections.LipiListChild;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.filters.GlowFilter;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import wild.com.Shell.DataShell;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class WildGiftItem extends LipiListChild
   {
      
      private var box1:Sprite;
      
      private var materialProxy:WildMaterialLoaderProxy;
      
      private var dropNum:TextField;
      
      private var numText:TextField;
      
      private var _api:IBeastAPI = CmdAPI.getInstance().api;
      
      private var box2:Sprite;
      
      public function WildGiftItem()
      {
         super();
         this.box1 = new Sprite();
         this.box2 = new Sprite();
         addChild(this.box2);
         addChild(this.box1);
         this.materialProxy = new WildMaterialLoaderProxy();
         this.box2.addChild(this.materialProxy);
         this.numText = new TextField();
         this.numText.defaultTextFormat = new TextFormat("embedFontA",22,16737792,true,null,null,null,null,TextFormatAlign.CENTER);
         this.numText.embedFonts = true;
         this.numText.width = 60;
         this.numText.height = 22;
         this.numText.y = 65;
         this.numText.selectable = false;
         this.box2.addChild(this.numText);
         this.addEventListener(MouseEvent.ROLL_OVER,this.onRollOver);
         this.addEventListener(MouseEvent.ROLL_OUT,this.onRollOut);
         if(this.dropNum == null)
         {
            this.dropNum = new TextField();
            this.dropNum.selectable = false;
            this.box1.addChild(this.dropNum);
         }
      }
      
      override public function get data() : Object
      {
         return super.data;
      }
      
      private function onRollOver(param1:MouseEvent) : void
      {
         this._api.showTip("MouseTip",DataShell.getDropInfo(this.data["id"]).@name);
      }
      
      private function onRollOut(param1:MouseEvent) : void
      {
         this._api.hideTip();
      }
      
      override public function set data(param1:Object) : void
      {
         super.data = param1;
         this.box2.addChild(this.materialProxy);
         this.materialProxy.setContent("wild_drop",this.data["id"],this.data);
         if(!this.data.hasOwnProperty("num"))
         {
            return;
         }
         if(this.dropNum == null)
         {
            this.dropNum = new TextField();
            this.dropNum.selectable = false;
            this.box1.addChild(this.dropNum);
         }
         this.dropNum.defaultTextFormat = new TextFormat(null,22,16737792,true,null,null,null,null,TextFormatAlign.CENTER);
         this.dropNum.filters = [new GlowFilter(16777215,1,4,4,5)];
         this.dropNum.width = 65;
         this.dropNum.height = 30;
         this.dropNum.y = 35;
         this.dropNum.x = 20;
         this.dropNum.text = "x" + this.data["num"];
      }
      
      override public function get width() : Number
      {
         return 60;
      }
   }
}

