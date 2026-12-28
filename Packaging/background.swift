import AppKit
let bounds=NSRect(x:0,y:0,width:640,height:390)
let image=NSImage(size:bounds.size)
image.lockFocus()
NSGradient(starting:NSColor(red:0.85,green:0.97,blue:0.93,alpha:1), ending:NSColor(red:1,green:0.97,blue:0.90,alpha:1))!.draw(in:bounds,angle:120)
let ink=NSColor(red:0.09,green:0.20,blue:0.17,alpha:1)
func label(_ text:String,_ y:CGFloat,_ size:CGFloat,_ bold:Bool=false){
 let style=NSMutableParagraphStyle()
 style.alignment = .center
 (text as NSString).draw(in:NSRect(x:0,y:y,width:640,height:size*1.6),withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:bold ? .semibold:.regular),.foregroundColor:ink,.paragraphStyle:style])
}
label("LidBrew",294,34,true)
label("Your agents need coffee. You need sleep.",273,15)
label("Drag LidBrew to Applications",48,17,true)
label("将 LidBrew 拖入「应用程序」",23,14)
let arrow=NSBezierPath()
arrow.lineWidth=4
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.move(to:NSPoint(x:277,y:191))
arrow.line(to:NSPoint(x:363,y:191))
arrow.move(to:NSPoint(x:348,y:206))
arrow.line(to:NSPoint(x:363,y:191))
arrow.line(to:NSPoint(x:348,y:176))
NSColor(red:0.22,green:0.57,blue:0.48,alpha:1).setStroke()
arrow.stroke()
image.unlockFocus()
try image.tiffRepresentation!.write(to:URL(fileURLWithPath:"build/installer.tiff"))
