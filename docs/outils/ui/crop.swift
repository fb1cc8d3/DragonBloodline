// Découpe : crop in.png out.png x y w h (pixels, origine en haut à gauche)
import AppKit
import ImageIO
let a = CommandLine.arguments
let img = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil)!, 0, nil)!
let r = CGRect(x: Int(a[3])!, y: Int(a[4])!, width: Int(a[5])!, height: Int(a[6])!).intersection(CGRect(x: 0, y: 0, width: img.width, height: img.height))
try! NSBitmapImageRep(cgImage: img.cropping(to: r)!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
