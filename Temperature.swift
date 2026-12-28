import Foundation
import IOKit

#if arch(arm64)
// Apple Silicon HID temperature services are not exposed by the public SDK.
@_silgen_name("IOHIDEventSystemClientCreate") private func makeClient(_ a: CFAllocator?) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOHIDEventSystemClientSetMatching") private func matchHID(_ client: CFTypeRef, _ dict: CFDictionary)
@_silgen_name("IOHIDEventSystemClientCopyServices") private func services(_ client: CFTypeRef) -> Unmanaged<CFArray>?
@_silgen_name("IOHIDServiceClientCopyProperty") private func property(_ service: CFTypeRef,_ key: CFString) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOHIDServiceClientCopyEvent") private func event(_ service: CFTypeRef,_ type: Int64,_ matching: Int64,_ options: Int64) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOHIDEventGetFloatValue") private func value(_ event: CFTypeRef,_ field: Int32) -> Double
final class Sensors {
    private let client = makeClient(nil)?.takeRetainedValue()
    func readings() -> [String: Double] {
        guard let client else { return [:] }
        matchHID(client, ["PrimaryUsagePage":0xff00,"PrimaryUsage":5] as CFDictionary)
        guard let list = services(client)?.takeRetainedValue() else { return [:] }
        var result = [String:Double]()
        for s in list as [AnyObject] {
            guard let name = property(s,"Product" as CFString)?.takeRetainedValue() as? String,
                  let e = event(s,15,0,0)?.takeRetainedValue() else { continue }
            let t = value(e,15 << 16)
            if (1...130).contains(t) { result[name] = t }
        }
        return result
    }
}

#else
// Intel retains the system thermal-state safeguard without the Apple silicon HID probe.
final class Sensors { func readings() -> [String:Double] { [:] } }
#endif
