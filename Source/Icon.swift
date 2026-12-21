// SPDX-License-Identifier: GPL-3.0-only
import AppKit
let out = URL(fileURLWithPath:CommandLine.arguments[1])
func color(_ x:Int) -> NSColor {
    NSColor(srgbRed:CGFloat(x>>16)/255,green:CGFloat((x>>8)&255)/255,blue:CGFloat(x&255)/255,alpha:1)
}
func draw(_ n:Int,_ name:String) throws {
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    let gfx=NSGraphicsContext(bitmapImageRep:rep)!
    NSGraphicsContext.current=gfx
    gfx.cgContext.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
    let bounds=NSRect(x:56,y:56,width:912,height:912)
    let box=NSBezierPath(roundedRect:bounds,xRadius:216,yRadius:216)
    NSGradient(starting:color(0x0b172a),ending:color(0x244764))!.draw(in:box,angle:68)
    NSColor.white.withAlphaComponent(0.14).setStroke()
    box.lineWidth=5
    box.stroke()
    for j in 0..<6 {
        gfx.saveGraphicsState()
        gfx.cgContext.translateBy(x:512,y:512)
        gfx.cgContext.rotate(by:CGFloat(j)*CGFloat.pi/3)
        let blade=NSBezierPath()
        blade.move(to:NSPoint(x:19,y:99))
        blade.curve(to:NSPoint(x:-64,y:334),controlPoint1:NSPoint(x:80,y:181),controlPoint2:NSPoint(x:15,y:310))
        blade.curve(to:NSPoint(x:-235,y:207),controlPoint1:NSPoint(x:-133,y:356),controlPoint2:NSPoint(x:-262,y:289))
        blade.curve(to:NSPoint(x:-84,y:89),controlPoint1:NSPoint(x:-210,y:138),controlPoint2:NSPoint(x:-138,y:155))
        blade.curve(to:NSPoint(x:19,y:99),controlPoint1:NSPoint(x:-39,y:112),controlPoint2:NSPoint(x:-13,y:106))
        blade.close()
        NSGradient(starting:color(0x528cf8),ending:color(0x74f5d5))!.draw(in:blade,angle:125)
        gfx.restoreGraphicsState()
    }
    color(0xc1fff1).setFill()
    NSBezierPath(ovalIn:NSRect(x:441,y:441,width:142,height:142)).fill()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using:.png,properties:[:])!.write(to:out.appendingPathComponent(name))
}
for s in [16,32,128,256,512] {
    try draw(s,"icon_\(s)x\(s).png")
    try draw(s*2,"icon_\(s)x\(s)@2x.png")
}
