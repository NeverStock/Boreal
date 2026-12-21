// SPDX-License-Identifier: GPL-3.0-only
import AppKit
enum LabelAnchor { case leading, center, trailing
    var x:CGFloat {self == .leading ? 0 : self == .center ? 0.5 : 1}
}

extension NSColor {
    func opacity(_ amount:CGFloat)->NSColor {
        withAlphaComponent(alphaComponent * amount)
    }
}

// A plot is about 400 x 110 points. Rasterize just that rectangle at
// display scale. No continuous rendering, additional windows or GPU canvas.
enum ChartSurface {
    static func bitmap(_ size:CGSize,scale:CGFloat,appearance:NSAppearance,overlay:Bool=false,
                       paint:(ChartPainter,CGSize)->Void) -> CGImage? {
        guard size.width >= (overlay ? 14:90), size.width<=1024,
              size.height >= (overlay ? 26:55), size.height<=512,
              (1...4).contains(scale),
              let cg=CGContext(data:nil,width:Int(ceil(size.width*scale)),height:Int(ceil(size.height*scale)),
                     bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),
                     bitmapInfo:CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue) else {return nil}
        cg.translateBy(x:0,y:CGFloat(cg.height))
        cg.scaleBy(x:scale,y:-scale)
        appearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            defer {NSGraphicsContext.restoreGraphicsState()}
            NSGraphicsContext.current=NSGraphicsContext(cgContext:cg,flipped:true)
            paint(ChartPainter(context:cg),size)
        }
        return cg.makeImage()
    }
}
struct ChartPainter {
    let context: CGContext
    private static let space=CGColorSpace(name:CGColorSpace.sRGB)!
    private func resolve(_ color: NSColor) -> CGColor {
        let ns=color
        return (ns.usingColorSpace(.sRGB) ?? ns).cgColor
    }
    func label(_ value:String, at point:CGPoint, tint:NSColor, size:CGFloat=10.5,
               anchor:LabelAnchor = .center) {
        let font=NSFont.systemFont(ofSize:size,weight:.medium)
        let attributes:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:tint]
        let text=value as NSString
        let bounds=text.size(withAttributes:attributes)
        text.draw(at:CGPoint(x:point.x-bounds.width*anchor.x,y:point.y-bounds.height*0.5),
                  withAttributes:attributes)
    }
    func stroke(_ path:CGPath, _ color:NSColor, width:CGFloat=1, dash:[CGFloat]=[]) {
        context.saveGState()
        defer {context.restoreGState()}
        context.setLineWidth(width)
        if dash.isEmpty {
            context.setLineJoin(.round)
            context.setLineCap(.round)
        } else {
            context.setLineDash(phase:0,lengths:dash)
        }
        context.setStrokeColor(resolve(color))
        context.addPath(path)
        context.strokePath()
    }
    func fill(_ path:CGPath, _ color:NSColor) {
        context.setFillColor(resolve(color))
        context.addPath(path)
        context.fillPath()
    }
    func gradient(_ path:CGPath, colors:[NSColor], from a:CGPoint, to b:CGPoint, lineWidth:CGFloat=0) {
        guard let ramp=CGGradient(colorsSpace:Self.space,colors:colors.map(resolve) as CFArray,locations:nil) else {return}
        context.saveGState()
        defer {context.restoreGState()}
        context.addPath(path)
        if lineWidth>0 {
            context.setLineWidth(lineWidth)
            context.setLineJoin(.round)
            context.setLineCap(.round)
            context.replacePathWithStrokedPath()
        }
        context.clip()
        context.drawLinearGradient(ramp,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
}
