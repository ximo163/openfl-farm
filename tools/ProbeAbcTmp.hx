import format.abc.Data;
import haxe.io.BytesInput;
import sys.io.File;
class ProbeAbcTmp {
  public static function main() {
    var bytes = File.getBytes("legacy/deploy/QFarmFlash/source/core/module/Master2_v_142.swf");
    Sys.println("swf bytes: " + bytes.length);
    var swf = new format.swf.Reader(new BytesInput(bytes)).read();
    var abcCount = 0;
    var classHits = 0;
    for (tag in swf.tags) {
      switch (tag) {
        case TActionScript3(data, _):
          abcCount++;
          var abc = new format.abc.Reader(new BytesInput(data)).read();
          for (c in abc.classes) {
            var nm = nameStr(abc, c.name);
            if (nm.indexOf("MainData") >= 0) { classHits++; Sys.println("hit: " + nm); }
          }
        default:
      }
    }
    Sys.println("abc tags: " + abcCount + " classHits: " + classHits);
  }
  static function nameStr(abc:ABCData, idx:Index<Name>):String {
    if (idx == null || idx.asInt() == 0) return "?";
    var n = abc.get(abc.names, idx);
    return switch (n) {
      case NName(s, _): abc.get(abc.strings, s);
      case NMulti(s, _): abc.get(abc.strings, s);
      default: "?";
    }
  }
}
