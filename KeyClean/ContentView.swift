//
//  ContentView.swift
//  KeyClean
//

import SwiftUI

enum AppTab { case quickClean, deepClean }

struct ContentView: View {
    @StateObject private var locker = KeyboardLocker()
    @State private var tab: AppTab = .quickClean

    var body: some View {
        Group {
            if locker.hasPermission {
                mainView
            } else {
                permissionView
                    .padding(40)
                    .frame(width: 320, height: 280)
            }
        }
    }

    private var mainView: some View {
        VStack(spacing: 0) {
            Picker("", selection: $tab) {
                Text("Quick Clean").tag(AppTab.quickClean)
                Text("Deep Clean").tag(AppTab.deepClean)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            if tab == .quickClean {
                quickCleanView
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
                    .frame(width: 320, height: 248)
            } else {
                DeepCleanView(locker: locker)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
            }
        }
        .onChange(of: tab) { _, newTab in
            if newTab == .deepClean, locker.isLocked, !locker.isTracking {
                locker.unlock()
            }
            if newTab == .quickClean, locker.isTracking {
                locker.unlock()
            }
        }
    }

    private var quickCleanView: some View {
        VStack(spacing: 24) {
            Image(systemName: locker.isLocked ? "lock.fill" : "lock.open.fill")
                .font(.system(size: 64))
                .foregroundStyle(locker.isLocked ? Color.orange : Color.secondary)
                .animation(.easeInOut(duration: 0.2), value: locker.isLocked)

            Text(locker.isLocked ? "Keyboard Locked" : "Keyboard Unlocked")
                .font(.title2)
                .fontWeight(.semibold)

            Button {
                locker.isLocked ? locker.unlock() : locker.lock()
            } label: {
                Text(locker.isLocked ? "Unlock Keyboard" : "Lock Keyboard")
                    .frame(minWidth: 160)
            }
            .buttonStyle(.borderedProminent)
            .tint(locker.isLocked ? .orange : .accentColor)
            .controlSize(.large)
        }
    }

    private var permissionView: some View {
        VStack(spacing: 20) {
            Image(systemName: "keyboard.badge.exclamationmark")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("Accessibility Access Required")
                .font(.title3)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)

            Text("KeyClean needs permission to intercept keyboard events.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                AXIsProcessTrustedWithOptions(
                    [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true] as CFDictionary
                )
                NSWorkspace.shared.open(
                    URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                )
            } label: {
                Text("Open Privacy Settings")
                    .frame(minWidth: 160)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }
}

#Preview {
    ContentView()
}
