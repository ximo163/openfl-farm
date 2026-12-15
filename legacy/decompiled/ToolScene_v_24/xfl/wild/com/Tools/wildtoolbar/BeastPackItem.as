package wild.com.Tools.wildtoolbar
{
   import com.minutes.ViewEvent;
   import com.minutes.ui.collections.LipiListChild;
   import flash.display.MovieClip;
   import flash.events.MouseEvent;
   import flash.filters.GlowFilter;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import wild.com.Shell.command.CmdAPI;
   import wild.com.Tools.DataTools;
   import wild.com.comm.WildMaterialLoaderProxy;
   
   public class BeastPackItem extends LipiListChild
   {
      
      private var amountText:TextField;
      
      private var _material:WildMaterialLoaderProxy;
      
      private var icon:MovieClip;
      
      private var _API:IBeastAPI = CmdAPI.getInstance().api;
      
      private var m_data:Object;
      
      private var statusText:TextField = new TextField();
      
      public function BeastPackItem()
      {
         super();
         buttonMode = true;
         useHandCursor = true;
         addEventListener(MouseEvent.CLICK,this.childClick);
         addEventListener(MouseEvent.ROLL_OVER,this.childOver);
         addEventListener(MouseEvent.ROLL_OUT,this.childOut);
         this.statusText.autoSize = TextFieldAutoSize.LEFT;
         this.statusText.selectable = false;
         addChild(this.statusText);
         this.statusText.x = 20;
         this.statusText.y = 40;
         this.statusText.filters = [new GlowFilter(16777215,1,2,2,10,1,false,false)];
      }
      
      private function childOut(param1:MouseEvent) : void
      {
         var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OUT,true);
         _loc2_.data = this.data;
         dispatchEvent(_loc2_);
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
      
      override public function get data() : Object
      {
         return this.m_data;
      }
      
      override public function set data(param1:Object) : void
      {
         var _loc2_:String = null;
         this.m_data = param1;
         if(Boolean(this.icon) && contains(this.icon))
         {
            removeChild(this.icon);
         }
         if(Boolean(this._material) && contains(this._material))
         {
            removeChild(this._material);
         }
         if(this.data["slotstatus"] == 0)
         {
            this.icon = this._API.getMaterial("WeiKaiQi") as MovieClip;
            addChild(this.icon);
         }
         if(this.data["slotstatus"] == 2)
         {
            this.icon = this._API.getMaterial("LingYang") as MovieClip;
            addChild(this.icon);
         }
         if(this.data["slotstatus"] == 1)
         {
            this._material = new WildMaterialLoaderProxy();
            addChild(this._material);
            this._material.setContent("wild_animal",this.data["type"]);
            addChild(this.statusText);
            _loc2_ = DataTools.STATUS[this.data["status"]];
            switch(_loc2_)
            {
               case "可放养":
               case "可捐赠":
                  this.statusText.htmlText = "<font color=\'#ff0000\'>" + _loc2_ + "</font>";
                  break;
               default:
                  this.statusText.htmlText = "<font color=\'#814b16\'>" + _loc2_ + "</font>";
            }
         }
      }
   }
}

