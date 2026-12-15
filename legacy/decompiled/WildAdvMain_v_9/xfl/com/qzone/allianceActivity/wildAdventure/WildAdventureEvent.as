package com.qzone.allianceActivity.wildAdventure
{
   import flash.events.Event;
   
   public class WildAdventureEvent extends Event
   {
      
      public static const MODEL_INITED:String = "modelInited";
      
      public static const MODEL_SEARCH_OK:String = "modelSearchOk";
      
      public static const MODEL_FREE_GET:String = "modelFreeGet";
      
      public static const MODEL_QB_GET:String = "modelQBGet";
      
      public static const MODEL_ADVANTURE_END:String = "modelAdvantureEnd";
      
      public static const VIEW_SEARCH_CLICKED:String = "viewSearchClicked";
      
      public static const VIEW_SHUT_WIN:String = "viewShutWin";
      
      public static const VIEW_SHOW_NEXT_PAGE:String = "viewShowNextPage";
      
      public static const VIEW_FREE_GET:String = "viewFreeGet";
      
      public static const VIEW_QB_GET:String = "viewQBGet";
      
      public static const VIEW_QUIT:String = "viewQuit";
      
      public static const VIEW_GATE_ON:String = "viewGateOn";
      
      public static const VIEW_LAMP_OK:String = "viewLampOK";
      
      public static const INQUIRE_AGENDA:String = "inquireAgenda";
      
      public static const ADD_AGENDA:String = "addAgenda";
      
      public static const DEL_AGENDA:String = "delAgenda";
      
      public static const SHOW_BUBBLE_MESSAGE:String = "showBubbleMessage";
      
      private var _data:Object;
      
      public function WildAdventureEvent(param1:String, param2:Object = null)
      {
         super(param1);
         this._data = param2;
      }
      
      public function get data() : Object
      {
         return this._data;
      }
   }
}

