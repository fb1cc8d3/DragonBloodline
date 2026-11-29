import AppKit
import CoreText
let dir = CommandLine.arguments[1]
for f in ["NotoSans-Regular.ttf", "NotoSans-Bold.ttf"] {
    var err: Unmanaged<CFError>?
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: dir + "/" + f) as CFURL, .process, &err)
}
let s = "Suie (Noir de gouffre)  -  endurance 80 %  -  feu 1/3"
for name in ["NotoSans-Regular", "NotoSans-Bold"] {
    for size in [12.5, 13.0, 13.5, 14.0] {
        let f = NSFont(name: name, size: size)!
        let w = (s as NSString).size(withAttributes: [.font: f]).width
        let ct = CTFontCopyVariationAxes(f as CTFont)
        print(name, size, Int(w), "asc", f.ascender, "capH", f.capHeight, "xH", f.xHeight, ct == nil ? "" : "var")
    }
}
