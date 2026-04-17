//
//  DeepCleanView.swift
//  KeyClean
//

import SwiftUI

// MARK: - Key definition

private struct KeyDef {
    let label: String
    let symbolName: String?
    let keyCode: UInt16
    let nxKeyType: Int?   // NX media key type for default (no-fn) press; nil = fn required
    let widthFactor: CGFloat

    /// Standard letter/punctuation key
    init(_ label: String, _ keyCode: UInt16, w: CGFloat = 1.0) {
        self.label = label; self.symbolName = nil
        self.keyCode = keyCode; self.nxKeyType = nil; self.widthFactor = w
    }

    /// Fn-row media key — shown as an SF Symbol, tracked via NX key type
    init(sym: String, _ keyCode: UInt16, nx: Int? = nil, w: CGFloat = 1.0) {
        self.label = ""; self.symbolName = sym
        self.keyCode = keyCode; self.nxKeyType = nx; self.widthFactor = w
    }
}

// MARK: - Layout  (NX key type constants from IOKit / NXEvent.h)
// NX_KEYTYPE_SOUND_UP=0, SOUND_DOWN=1, BRIGHTNESS_UP=2, BRIGHTNESS_DOWN=3,
// MUTE=7, PLAY=16, NEXT=17, PREVIOUS=18, ILLUMINATION_UP=21, ILLUMINATION_DOWN=22

private let fnRowEsc  = KeyDef("esc", 53, w: 1.5)
private let fnGroup1: [KeyDef] = [
    .init(sym: "sun.min",          122, nx: 3),   // brightness ↓
    .init(sym: "sun.max",          120, nx: 2),   // brightness ↑
    .init(sym: "square.grid.2x2",  99),           // Mission Control (system shortcut, fn required)
    .init(sym: "magnifyingglass",  118),          // Spotlight / Launchpad (fn required)
]
private let fnGroup2: [KeyDef] = [
    .init(sym: "mic",              96),            // Dictation (fn required on M-series)
    .init(sym: "moon",             97),            // Do Not Disturb (fn required)
    .init(sym: "backward.fill",    98,  nx: 18),  // previous track
    .init(sym: "playpause.fill",   100, nx: 16),  // play/pause
]
private let fnGroup3: [KeyDef] = [
    .init(sym: "forward.fill",     101, nx: 17),  // next track
    .init(sym: "speaker.slash.fill", 109, nx: 7), // mute
    .init(sym: "speaker.1.fill",   103, nx: 1),   // volume ↓
    .init(sym: "speaker.3.fill",   111, nx: 0),   // volume ↑
]

private let numberRow: [KeyDef] = [
    .init("`", 50), .init("1", 18), .init("2", 19), .init("3", 20),
    .init("4", 21), .init("5", 23), .init("6", 22), .init("7", 26),
    .init("8", 28), .init("9", 25), .init("0", 29), .init("-", 27),
    .init("=", 24), .init("⌫", 51, w: 1.5),
]
private let qwertyRow: [KeyDef] = [
    .init("tab", 48, w: 1.5), .init("Q", 12), .init("W", 13), .init("E", 14),
    .init("R", 15), .init("T", 17), .init("Y", 16), .init("U", 32),
    .init("I", 34), .init("O", 31), .init("P", 35), .init("[", 33),
    .init("]", 30), .init("\\", 42, w: 1.5),
]
private let homeRow: [KeyDef] = [
    .init("caps", 57, w: 1.75), .init("A", 0), .init("S", 1), .init("D", 2),
    .init("F", 3), .init("G", 5), .init("H", 4), .init("J", 38),
    .init("K", 40), .init("L", 37), .init(";", 41), .init("'", 39),
    .init("return", 36, w: 1.75),
]
private let shiftRow: [KeyDef] = [
    .init("⇧", 56, w: 2.25), .init("Z", 6), .init("X", 7), .init("C", 8),
    .init("V", 9), .init("B", 11), .init("N", 45), .init("M", 46),
    .init(",", 43), .init(".", 47), .init("/", 44), .init("⇧", 60, w: 2.25),
]
private let bottomLeft: [KeyDef] = [
    .init("fn", 63), .init("ctrl", 59), .init("⌥", 58), .init("⌘", 55, w: 1.25),
]
private let spaceKey  = KeyDef("space", 49, w: 5.5)
private let bottomRight: [KeyDef] = [
    .init("⌘", 54, w: 1.25), .init("⌥", 61),
]
private let arrowDefs: [KeyDef] = [
    .init("←", 123), .init("↑", 126), .init("↓", 125), .init("→", 124),
]

private let allLayoutKeys: [KeyDef] = {
    var keys: [KeyDef] = [fnRowEsc]
    keys += fnGroup1; keys += fnGroup2; keys += fnGroup3
    keys += numberRow; keys += qwertyRow; keys += homeRow; keys += shiftRow
    keys += bottomLeft; keys.append(spaceKey); keys += bottomRight; keys += arrowDefs
    return keys
}()

// MARK: - Layout constants

private let baseUnit: CGFloat  = 44
private let keyHeight: CGFloat = 38
private let keySpacing: CGFloat = 5
private let rowSpacing: CGFloat = 5

// MARK: - View

struct DeepCleanView: View {
    @ObservedObject var locker: KeyboardLocker

    private func isCleaned(_ def: KeyDef) -> Bool {
        if locker.pressedKeys.contains(def.keyCode) { return true }
        if let nx = def.nxKeyType, locker.pressedNXKeys.contains(nx) { return true }
        return false
    }

    private var totalKeys: Int   { allLayoutKeys.count }
    private var cleanedCount: Int { allLayoutKeys.filter { isCleaned($0) }.count }
    private var progress: Double  { totalKeys > 0 ? Double(cleanedCount) / Double(totalKeys) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            progressBar
            keyboard
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Deep Clean Mode")
                    .font(.headline)
                Text("\(cleanedCount) of \(totalKeys) keys cleaned")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if locker.isLocked {
                Label("Cleaning…", systemImage: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.green)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.green.opacity(0.12), in: Capsule())
            }
            Button("Reset") { locker.resetPressedKeys() }
                .buttonStyle(.bordered)
                .disabled(locker.pressedKeys.isEmpty && locker.pressedNXKeys.isEmpty)

            Button(locker.isLocked ? "Stop" : "Start Cleaning") {
                locker.isLocked ? locker.unlock() : locker.startDeepClean()
            }
            .buttonStyle(.borderedProminent)
            .tint(locker.isLocked ? .orange : .accentColor)
        }
    }

    // MARK: Progress bar

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.gray.opacity(0.15))
                Capsule()
                    .fill(LinearGradient(
                        colors: [.green.opacity(0.7), .green],
                        startPoint: .leading, endPoint: .trailing
                    ))
                    .frame(width: geo.size.width * progress)
                    .animation(.spring(duration: 0.3), value: progress)
            }
        }
        .frame(height: 6)
    }

    // MARK: Keyboard shell

    private var keyboard: some View {
        VStack(alignment: .leading, spacing: rowSpacing) {
            fnRow
            keyRow(numberRow)
            keyRow(qwertyRow)
            keyRow(homeRow)
            keyRow(shiftRow)
            bottomRow
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(NSColor.windowBackgroundColor).opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            locker.isLocked ? Color.green.opacity(0.4) : Color.gray.opacity(0.2),
                            lineWidth: locker.isLocked ? 1.5 : 1
                        )
                )
        )
        .animation(.easeInOut(duration: 0.3), value: locker.isLocked)
    }

    // MARK: Rows

    private var fnRow: some View {
        HStack(spacing: 10) {
            key(fnRowEsc)
            HStack(spacing: keySpacing) { ForEach(fnGroup1.indices, id: \.self) { key(fnGroup1[$0]) } }
            HStack(spacing: keySpacing) { ForEach(fnGroup2.indices, id: \.self) { key(fnGroup2[$0]) } }
            HStack(spacing: keySpacing) { ForEach(fnGroup3.indices, id: \.self) { key(fnGroup3[$0]) } }
        }
    }

    private func keyRow(_ defs: [KeyDef]) -> some View {
        HStack(spacing: keySpacing) {
            ForEach(defs.indices, id: \.self) { key(defs[$0]) }
        }
    }

    private var bottomRow: some View {
        HStack(spacing: keySpacing) {
            ForEach(bottomLeft.indices, id: \.self) { key(bottomLeft[$0]) }
            key(spaceKey)
            ForEach(bottomRight.indices, id: \.self) { key(bottomRight[$0]) }
            arrowCluster
        }
    }

    private var arrowCluster: some View {
        let h = (keyHeight - keySpacing) / 2
        return VStack(spacing: keySpacing) {
            HStack(spacing: keySpacing) {
                Color.clear.frame(width: baseUnit, height: h)
                arrowKey(arrowDefs[1], height: h)   // ↑
                Color.clear.frame(width: baseUnit, height: h)
            }
            HStack(spacing: keySpacing) {
                arrowKey(arrowDefs[0], height: h)   // ←
                arrowKey(arrowDefs[2], height: h)   // ↓
                arrowKey(arrowDefs[3], height: h)   // →
            }
        }
    }

    // MARK: Individual key cells

    @ViewBuilder
    private func key(_ def: KeyDef) -> some View {
        let cleaned = isCleaned(def)
        RoundedRectangle(cornerRadius: 5)
            .fill(cleaned ? Color.green.opacity(0.22) : Color(NSColor.controlBackgroundColor))
            .overlay(RoundedRectangle(cornerRadius: 5)
                .strokeBorder(cleaned ? Color.green.opacity(0.75) : Color.gray.opacity(0.3), lineWidth: 1))
            .overlay(keyLabel(def, cleaned: cleaned, size: keyHeight))
            .frame(width: baseUnit * def.widthFactor, height: keyHeight)
            .animation(.easeOut(duration: 0.12), value: cleaned)
    }

    @ViewBuilder
    private func arrowKey(_ def: KeyDef, height: CGFloat) -> some View {
        let cleaned = isCleaned(def)
        RoundedRectangle(cornerRadius: 4)
            .fill(cleaned ? Color.green.opacity(0.22) : Color(NSColor.controlBackgroundColor))
            .overlay(RoundedRectangle(cornerRadius: 4)
                .strokeBorder(cleaned ? Color.green.opacity(0.75) : Color.gray.opacity(0.3), lineWidth: 1))
            .overlay(Text(def.label).font(.system(size: 10, weight: .medium))
                .foregroundStyle(cleaned ? Color.green : Color.primary))
            .frame(width: baseUnit, height: height)
            .animation(.easeOut(duration: 0.12), value: cleaned)
    }

    @ViewBuilder
    private func keyLabel(_ def: KeyDef, cleaned: Bool, size: CGFloat) -> some View {
        let color: Color = cleaned ? .green : .primary
        if let sym = def.symbolName {
            Image(systemName: sym)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(color)
        } else {
            Text(def.label)
                .font(.system(size: def.label.count > 3 ? 8 : 10, weight: .medium, design: .rounded))
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.horizontal, 2)
        }
    }
}
