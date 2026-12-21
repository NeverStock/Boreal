// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// Keep the unscaled system controls. Wrap prose and shorten only labels which
// cannot fit in their column, retaining the full string for VoiceOver.
extension NSTextField {
    var wrappedHeight:CGFloat {
        let bounds=NSRect(x:0,y:0,width:preferredMaxLayoutWidth+4,height:5000)
        return ceil(cell?.cellSize(forBounds:bounds).height ?? 16)
    }
    func update(_ text:String) {
        if stringValue != text {stringValue=text}
    }
}
class NativeForm:NSView {
    override var isFlipped:Bool {true}
    var heightChanged:((CGFloat)->Void)?
    func fit(_ height:CGFloat) {
        guard abs(height-frame.height)>0.5 else {return}
        setFrameSize(NSSize(width:frame.width,height:ceil(height)))
        heightChanged?(frame.height)
    }
    func clearRows() {subviews.forEach{$0.removeFromSuperview()}}
    @discardableResult func place<T:NSView>(_ v:T,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat)->T {
        v.frame=NSRect(x:x,y:y,width:max(w,1),height:max(h,1))
        addSubview(v)
        return v
    }
    @discardableResult func card(_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ height:CGFloat)->NSBox {
        let c=NSBox()
        c.boxType = .custom
        c.titlePosition = .noTitle
        c.borderWidth=0
        c.cornerRadius=11
        c.fillColor=NSColor.labelColor.withAlphaComponent(0.032)
        c.setAccessibilityElement(false)
        return place(c,x,y,width,height)
    }
    func divider(_ x:CGFloat,_ y:CGFloat,_ width:CGFloat) {
        let c=NSBox()
        c.boxType = .separator
        place(c,x,y,width,1)
    }
    func measure(_ text:String,_ size:CGFloat=13,_ weight:NSFont.Weight = .regular)->CGFloat {
        ceil((text as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:weight)]).width)
    }
    @discardableResult func label(_ text:String,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,
        _ size:CGFloat=13,_ weight:NSFont.Weight = .regular,_ secondary:Bool=false,
        number:Bool=false,right:Bool=false)->NSTextField {
        let label=NSTextField(labelWithString:text)
        let need=measure(text,size,weight)
        let pointSize=need>width ? max(size*0.82,floor(size*width/need)):size
        label.font=number ? .monospacedDigitSystemFont(ofSize:pointSize,weight:weight):.systemFont(ofSize:pointSize,weight:weight)
        label.textColor=secondary ? dim:.labelColor
        label.maximumNumberOfLines=1
        label.lineBreakMode = .byTruncatingTail
        if right {label.alignment = .right}
        if need>width {label.toolTip=text}
        return place(label,x-2,y+floor((size-pointSize)/2),width+4,ceil(size*1.45))
    }
    @discardableResult func prose(_ text:String,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,
                                  secondary:Bool=true,size:CGFloat=12)->NSTextField {
        let field=NSTextField(wrappingLabelWithString:text)
        field.textColor=secondary ? dim:.labelColor
        field.font = .systemFont(ofSize:size)
        field.preferredMaxLayoutWidth=width
        return place(field,x-2,y,width+4,field.wrappedHeight)
    }
    @discardableResult func symbol(_ name:String,_ x:CGFloat,_ y:CGFloat,_ tint:NSColor)->NSImageView {
        let icon=NSImageView()
        icon.image=NSImage(systemSymbolName:name,accessibilityDescription:nil)
        icon.contentTintColor=tint
        icon.setAccessibilityElement(false)
        return place(icon,x,y,14,14)
    }
    @discardableResult func push(_ text:String,_ action:Selector,_ x:CGFloat,_ y:CGFloat,
                                  _ width:CGFloat,icon:String?=nil)->NSButton {
        let b=NSButton(title:text,target:self,action:action)
        b.bezelStyle = .rounded
        if let icon {
            b.image=NSImage(systemSymbolName:icon,accessibilityDescription:nil)
            b.imagePosition = .imageLeading
            b.controlSize = .small
        }
        b.setAccessibilityLabel(text)
        b.toolTip=text
        return place(b,x,y,width,26)
    }
    @discardableResult func toggle(_ title:String,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ on:Bool,small:Bool=false)->NSSwitch {
        let t=NSSwitch()
        t.target=self
        t.action=action
        t.state=on ? .on:.off
        t.setAccessibilityLabel(title)
        if small {t.controlSize = .small}
        return place(t,x,y,small ? 40:58,small ? 21:26)
    }
    func segments(_ title:String,_ labels:[String],_ selected:Int,_ action:Selector,
                  _ x:CGFloat,_ y:CGFloat,_ width:CGFloat)->NSSegmentedControl {
        let c=NSSegmentedControl(labels:labels,trackingMode:.selectOne,target:self,action:action)
        c.selectedSegment=selected
        c.setAccessibilityLabel(title)
        let desired=labels.map{measure($0)+24}
        let total=desired.reduce(0,+)
        if total>width {c.font = .systemFont(ofSize:max(10.5,13*width/total))}
        for i in labels.indices {
            c.setToolTip(labels[i],forSegment:i)
            c.setWidth(floor((width-8)*desired[i]/total),forSegment:i)
        }
        return place(c,x,y,width,28)
    }
    func stepper(_ title:String,_ value:Int,_ range:ClosedRange<Int>,_ step:Int,
                 _ action:Selector,_ x:CGFloat,_ y:CGFloat)->NSStepper {
        let s=NSStepper()
        s.target=self
        s.action=action
        s.minValue=Double(range.lowerBound)
        s.maxValue=Double(range.upperBound)
        s.increment=Double(step)
        s.valueWraps=false
        s.integerValue=value
        s.setAccessibilityLabel(title)
        return place(s,x,y,23,29)
    }
}

// Install a scroll view only if a translated form exceeds the visible screen.
final class FormViewport:NSView {
    let form:NativeForm
    private var scroll:NSScrollView?
    override var isFlipped:Bool {true}
    init(_ form:NativeForm) {
        self.form=form
        super.init(frame:form.frame)
        addSubview(form)
    }
    required init?(coder:NSCoder) {nil}
    func fitContent(_ height:CGFloat) {
        if height+0.5<form.frame.height {
            if scroll==nil {
                let s=NSScrollView(frame:bounds)
                s.autoresizingMask=[.width,.height]
                s.drawsBackground=false
                s.hasVerticalScroller=true
                s.scrollerStyle = .overlay
                s.autohidesScrollers=true
                form.removeFromSuperview()
                s.documentView=form
                addSubview(s)
                scroll=s
                form.scroll(.zero)
            }
        } else if let s=scroll {
            s.documentView=nil
            s.removeFromSuperview()
            scroll=nil
            form.setFrameOrigin(.zero)
            addSubview(form)
        }
    }
}
