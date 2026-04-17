//
//  KeyboardLocker.swift
//  KeyClean
//

import Foundation
import Combine
import CoreGraphics
import AppKit

class KeyboardLocker: ObservableObject {
    @Published var isLocked = false
    @Published var hasPermission = false
    @Published var pressedKeys: Set<UInt16> = []     // virtual key codes (keyDown / flagsChanged)
    @Published var pressedNXKeys: Set<Int> = []      // NX key types from NX_SYSDEFINED media events
    @Published var isTracking = false

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var permissionTimer: Timer?

    init() {
        refreshPermission()
    }

    func refreshPermission() {
        hasPermission = AXIsProcessTrusted()
        if hasPermission {
            permissionTimer?.invalidate()
            permissionTimer = nil
        } else if permissionTimer == nil {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard let self else { return }
                if AXIsProcessTrusted() {
                    DispatchQueue.main.async {
                        self.hasPermission = true
                        self.permissionTimer?.invalidate()
                        self.permissionTimer = nil
                    }
                }
            }
        }
    }

    func lock() {
        setupTap(trackKeys: false)
    }

    func startDeepClean() {
        setupTap(trackKeys: true)
    }

    private func setupTap(trackKeys: Bool) {
        guard !isLocked, hasPermission else { return }

        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue) |
                                     (1 << CGEventType.keyUp.rawValue) |
                                     (1 << CGEventType.flagsChanged.rawValue) |
                                     (1 << 14) // NX_SYSDEFINED — media/fn keys

        if trackKeys {
            eventTap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: eventMask,
                callback: { _, type, event, userInfo in
                    guard let userInfo else { return nil }
                    let locker = Unmanaged<KeyboardLocker>.fromOpaque(userInfo).takeUnretainedValue()

                    if type == .keyDown || type == .flagsChanged {
                        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
                        DispatchQueue.main.async { locker.pressedKeys.insert(keyCode) }
                    } else if type.rawValue == 14,         // NX_SYSDEFINED
                              let nsEvent = NSEvent(cgEvent: event),
                              nsEvent.subtype.rawValue == 8 { // media key subtype
                        let nxKeyType = Int((nsEvent.data1 & 0xFFFF0000) >> 16)
                        DispatchQueue.main.async { locker.pressedNXKeys.insert(nxKeyType) }
                    }

                    return nil
                },
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            )
        } else {
            eventTap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: eventMask,
                callback: { _, _, _, _ in nil },
                userInfo: nil
            )
        }

        guard let tap = eventTap else { return }

        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let source = runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
        isLocked = true
        isTracking = trackKeys
    }

    func unlock() {
        guard isLocked, let tap = eventTap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isLocked = false
        isTracking = false
    }

    func resetPressedKeys() {
        pressedKeys.removeAll()
        pressedNXKeys.removeAll()
    }

    deinit {
        permissionTimer?.invalidate()
        unlock()
    }
}
