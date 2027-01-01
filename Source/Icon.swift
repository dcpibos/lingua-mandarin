import Foundation
import AppKit
import CoreGraphics
try FileManager.default.createDirectory(atPath:"Lingua.iconset",withIntermediateDirectories:true)
for size in [16,32,128,256,512] {
 for scale in [1,2] {
    let n = size * scale
    let c = CGContext(data:nil, width:n, height:n, bitsPerComponent:8, bytesPerRow:0, space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
    let path=CGPath(roundedRect:CGRect(x:95,y:95,width:834,height:834),cornerWidth:184,cornerHeight:184,transform:nil)
    c.setFillColor(CGColor(red:0.067,green:0.30,blue:0.254,alpha:1))
    c.addPath(path);c.fillPath()
    c.setFillColor(CGColor(red:0.98,green:0.95,blue:0.86,alpha:1))
    c.addPath(CGPath(roundedRect:CGRect(x:222,y:276,width:580,height:519),cornerWidth:104,cornerHeight:104,transform:nil));c.fillPath()
    c.move(to:CGPoint(x:348,y:297));c.addLine(to:CGPoint(x:348,y:198));c.addLine(to:CGPoint(x:485,y:297));c.fillPath()
    let font=CTFontCreateWithName("PingFangSC-Semibold" as CFString,382,nil)
    let line=CTLineCreateWithAttributedString(NSAttributedString(string:"语",attributes:[.font:font,.foregroundColor:NSColor(srgbRed:0.067,green:0.30,blue:0.254,alpha:1)]))
    let box=CTLineGetBoundsWithOptions(line,.useGlyphPathBounds)
    c.textPosition=CGPoint(x:512-box.midX,y:537-box.midY)
    CTLineDraw(line,c)
    let img=NSBitmapImageRep(cgImage:c.makeImage()!)
    let filename="Lingua.iconset/icon_\(size)x\(size)"+(scale==2 ? "@2x":"")+".png"
    try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:filename))
 }
}
func chunk(_ name:String, _ bytes:Data) -> Data {
  var output=Data(name.utf8)
  var len=UInt32(bytes.count+8).bigEndian
  withUnsafeBytes(of:&len){output.append(contentsOf:$0)}
  output.append(bytes)
  return output
}
var file=Data()
for (n,name) in [(16,"icp4"),(32,"icp5"),(64,"icp6"),(128,"ic07"),(256,"ic08"),(512,"ic09"),(1024,"ic10")]{
  let base=n==1024 || n==64 ? n/2:n
  let path="Lingua.iconset/icon_\(base)x\(base)"+(base==n ? "":"@2x")+".png"
  file.append(chunk(name,try Data(contentsOf:URL(fileURLWithPath:path))))
}
try chunk("icns",file).write(to:URL(fileURLWithPath:"Lingua.icns"))
