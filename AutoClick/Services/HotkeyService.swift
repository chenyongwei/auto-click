import Cocoa
import Carbon

/// 全局快捷键服务
class HotkeyService: ObservableObject {
    
    // 自定义快捷键：Command + Control + S (Start/Stop)
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    
    var onToggle: (() -> Void)?
    
    init() {
        registerHotkey()
    }
    
    deinit {
        unregisterHotkey()
    }
    
    private func registerHotkey() {
        // 定义快捷键 ID
        let hotKeyID = EventHotKeyID(signature: OSType(0x5357), id: 1) // 'SW', 1
        
        // 注册快捷键: Cmd + Ctrl + S (keycode 1 for 'S')
        // kVK_ANSI_S = 0x01
        let modifiers = cmdKey + controlKey
        
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(kVK_ANSI_S),
            UInt32(modifiers),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        
        if status == noErr {
            hotKeyRef = ref
            installEventHandler()
            print("全局快捷键注册成功: Cmd + Ctrl + S")
        } else {
            print("全局快捷键注册失败: \(status)")
        }
    }
    
    private func unregisterHotkey() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }
    
    private func installEventHandler() {
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        
        let handler: EventHandlerUPP = { _, _, userData in
            let service = Unmanaged<HotkeyService>.fromOpaque(userData!).takeUnretainedValue()
            DispatchQueue.main.async {
                service.onToggle?()
            }
            return noErr
        }
        
        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &spec,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }
}
