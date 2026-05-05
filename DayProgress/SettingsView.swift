import SwiftUI
import Combine
import WidgetKit

// MARK: - HSB <-> RGB helpers

private func hsbToRGB(h: Double, s: Double, v: Double) -> (r: Double, g: Double, b: Double) {
    guard s > 0 else { return (v, v, v) }
    let i = Int(h * 6) % 6
    let f = h * 6 - Double(Int(h * 6))
    let p = v * (1 - s)
    let q = v * (1 - f * s)
    let t = v * (1 - (1 - f) * s)
    switch i {
    case 0: return (v, t, p)
    case 1: return (q, v, p)
    case 2: return (p, v, t)
    case 3: return (p, q, v)
    case 4: return (t, p, v)
    default: return (v, p, q)
    }
}

private func rgbToHSB(r: Double, g: Double, b: Double) -> (h: Double, s: Double, v: Double) {
    let maxC = max(r, g, b)
    let minC = min(r, g, b)
    let delta = maxC - minC
    let brightness = maxC
    let saturation = maxC == 0 ? 0.0 : delta / maxC
    var hue = 0.0
    if delta > 0 {
        switch maxC {
        case r: hue = ((g - b) / delta).truncatingRemainder(dividingBy: 6)
        case g: hue = (b - r) / delta + 2
        default: hue = (r - g) / delta + 4
        }
        hue /= 6
        if hue < 0 { hue += 1 }
    }
    return (hue, saturation, brightness)
}

// MARK: - Picker context

private struct ColorPickerContext: Identifiable {
    let id = UUID()
    let editingIndex: Int?
    let red: Double
    let green: Double
    let blue: Double
}

// MARK: - SettingsView

struct SettingsView: View {
    @State private var displayMode: DisplayMode = SharedSettings.shared.displayMode
    @State private var boundaries: DayBoundaries = SharedSettings.shared.dayBoundaries
    @State private var selectedAccent: String = SharedSettings.shared.accentColorName
    @State private var customColors: [CustomColor] = SharedSettings.shared.customColors
    @State private var pickerContext: ColorPickerContext?

    @State private var currentProgress: DayProgress = SharedSettings.currentProgress()
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Text("Today's Progress")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ProgressBarView(
                            progress: currentProgress,
                            displayMode: displayMode,
                            color: widgetAccent(for: selectedAccent)
                        )
                        .frame(height: 60)
                    }
                    .padding(.vertical, 4)
                }

                Section("Widget Display") {
                    Picker("Show", selection: $displayMode) {
                        ForEach(DisplayMode.allCases, id: \.self) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: displayMode) {
                        SharedSettings.shared.displayMode = displayMode
                        reloadWidgets()
                    }
                }

                Section("Day Start & End") {
                    HStack {
                        Text("Start")
                        Spacer()
                        TimePicker(hour: $boundaries.startHour, minute: $boundaries.startMinute)
                    }
                    HStack {
                        Text("End")
                        Spacer()
                        TimePicker(hour: $boundaries.endHour, minute: $boundaries.endMinute)
                    }
                    Text("Track progress between these times. Default is midnight to 11:59 PM (full day).")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .onChange(of: boundaries.startHour) { saveBoundaries() }
                .onChange(of: boundaries.startMinute) { saveBoundaries() }
                .onChange(of: boundaries.endHour) { saveBoundaries() }
                .onChange(of: boundaries.endMinute) { saveBoundaries() }

                Section("Accent Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(accentColorOptions) { option in
                            Circle()
                                .fill(option.color)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: selectedAccent == option.id ? 3 : 0)
                                        .padding(-3)
                                )
                                .onTapGesture {
                                    selectedAccent = option.id
                                    SharedSettings.shared.accentColorName = option.id
                                    reloadWidgets()
                                }
                        }

                        ForEach(customColors.indices, id: \.self) { index in
                            let c = customColors[index]
                            ZStack {
                                Circle()
                                    .fill(Color(red: c.red, green: c.green, blue: c.blue))
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary, lineWidth: selectedAccent == "custom_\(index)" ? 3 : 0)
                                            .padding(-3)
                                    )
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .shadow(radius: 1)
                            }
                            .onTapGesture {
                                pickerContext = ColorPickerContext(editingIndex: index, red: c.red, green: c.green, blue: c.blue)
                            }
                        }

                        if customColors.count < 5 {
                            ZStack {
                                Circle()
                                    .strokeBorder(Color.secondary, style: StrokeStyle(lineWidth: 2, dash: [4]))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "plus")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.secondary)
                            }
                            .onTapGesture {
                                pickerContext = ColorPickerContext(editingIndex: nil, red: 0.15, green: 0.69, blue: 0.83)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .sheet(item: $pickerContext) { context in
                    ColorPickerSheet(
                        red: context.red,
                        green: context.green,
                        blue: context.blue,
                        isEditing: context.editingIndex != nil
                    ) { r, g, b in
                        if let idx = context.editingIndex {
                            customColors[idx] = CustomColor(red: r, green: g, blue: b)
                            selectedAccent = "custom_\(idx)"
                        } else {
                            let newIdx = customColors.count
                            customColors.append(CustomColor(red: r, green: g, blue: b))
                            selectedAccent = "custom_\(newIdx)"
                        }
                        SharedSettings.shared.customColors = customColors
                        SharedSettings.shared.accentColorName = selectedAccent
                        reloadWidgets()
                    } onDelete: {
                        guard let idx = context.editingIndex else { return }
                        customColors.remove(at: idx)
                        SharedSettings.shared.customColors = customColors
                        if selectedAccent == "custom_\(idx)" {
                            selectedAccent = "green"
                            SharedSettings.shared.accentColorName = "green"
                        } else if let selIdx = selectedCustomIndex, selIdx > idx {
                            selectedAccent = "custom_\(selIdx - 1)"
                            SharedSettings.shared.accentColorName = "custom_\(selIdx - 1)"
                        }
                        reloadWidgets()
                    }
                    .presentationDetents([.large])
                }

                Section("How to Add Widgets") {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Long-press your home screen", systemImage: "hand.tap")
                        Label("Tap the + button (top left)", systemImage: "plus.circle")
                        Label("Search \"Day Progress\"", systemImage: "magnifyingglass")
                        Label("Choose a widget size", systemImage: "rectangle.grid.2x2")
                        Label("For lock screen: Settings → Wallpaper → Customize", systemImage: "lock")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle("Day Progress")
            .onReceive(timer) { _ in
                currentProgress = SharedSettings.currentProgress()
            }
        }
    }

    private var selectedCustomIndex: Int? {
        guard selectedAccent.hasPrefix("custom_"),
              let idx = Int(selectedAccent.dropFirst("custom_".count)) else { return nil }
        return idx
    }

    private func saveBoundaries() {
        SharedSettings.shared.dayBoundaries = boundaries
        reloadWidgets()
    }

    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// MARK: - Progress Bar View

struct ProgressBarView: View {
    let progress: DayProgress
    let displayMode: DisplayMode
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(progressTrackColor(for: color))
                    Rectangle()
                        .fill(color)
                        .frame(width: geo.size.width * CGFloat(progress.percentage))
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(height: 20)

            HStack {
                if displayMode == .percentageOnly || displayMode == .both {
                    Text(progress.percentageText)
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                }
                Spacer()
                if displayMode == .timeRemaining || displayMode == .both {
                    Text(progress.timeRemainingText)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Time Picker

struct TimePicker: View {
    @Binding var hour: Int
    @Binding var minute: Int

    var body: some View {
        HStack(spacing: 2) {
            Picker("", selection: $hour) {
                ForEach(0..<24, id: \.self) { h in
                    Text(String(format: "%02d", h)).tag(h)
                }
            }
            .pickerStyle(.wheel)
            .frame(width: 60, height: 80)
            .clipped()

            Text(":")

            Picker("", selection: $minute) {
                ForEach(0..<60, id: \.self) { m in
                    Text(String(format: "%02d", m)).tag(m)
                }
            }
            .pickerStyle(.wheel)
            .frame(width: 60, height: 80)
            .clipped()
        }
    }
}

// MARK: - Hue Strip

struct HueStrip: View {
    @Binding var hue: Double

    private let colors: [Color] = (0...12).map {
        Color(hue: Double($0) / 12.0, saturation: 1, brightness: 1)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                let indicatorY: CGFloat = max(0, min(geo.size.height - 4, CGFloat(hue) * geo.size.height - 2))

                Capsule()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.4), radius: 2)
                    .frame(height: 4)
                    .padding(.horizontal, -4)
                    .offset(y: indicatorY)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        hue = max(0, min(1, Double(val.location.y / geo.size.height)))
                    }
            )
        }
    }
}

// MARK: - Saturation/Brightness Canvas

struct SBCanvas: View {
    let hue: Double
    @Binding var saturation: Double
    @Binding var brightness: Double

    var body: some View {
        GeometryReader { geo in
            let cx: CGFloat = max(12, min(geo.size.width  - 12, CGFloat(saturation)     * geo.size.width))
            let cy: CGFloat = max(12, min(geo.size.height - 12, CGFloat(1 - brightness) * geo.size.height))

            ZStack {
                Color(hue: hue, saturation: 1, brightness: 1)
                LinearGradient(colors: [.white, .clear], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)

                Circle()
                    .stroke(.white, lineWidth: 2.5)
                    .shadow(color: .black.opacity(0.5), radius: 2)
                    .frame(width: 24, height: 24)
                    .position(x: cx, y: cy)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        saturation = max(0, min(1, Double(val.location.x / geo.size.width)))
                        brightness = max(0, min(1, Double(1 - val.location.y / geo.size.height)))
                    }
            )
        }
    }
}

// MARK: - Color Picker Sheet

struct ColorPickerSheet: View {
    @State private var hue: Double
    @State private var saturation: Double
    @State private var brightness: Double

    @State private var hexText: String
    @State private var rText: String
    @State private var gText: String
    @State private var bText: String

    @FocusState private var activeField: EditField?
    enum EditField: Hashable { case hex, r, g, b }

    let isEditing: Bool
    let onSave: (Double, Double, Double) -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    init(red: Double, green: Double, blue: Double, isEditing: Bool,
         onSave: @escaping (Double, Double, Double) -> Void,
         onDelete: @escaping () -> Void) {
        let hsb = rgbToHSB(r: red, g: green, b: blue)
        _hue = State(initialValue: hsb.h)
        _saturation = State(initialValue: hsb.s)
        _brightness = State(initialValue: hsb.v)
        let ri = Int(red * 255 + 0.5)
        let gi = Int(green * 255 + 0.5)
        let bi = Int(blue * 255 + 0.5)
        _hexText = State(initialValue: String(format: "%02x%02x%02x", ri, gi, bi))
        _rText = State(initialValue: "\(ri)")
        _gText = State(initialValue: "\(gi)")
        _bText = State(initialValue: "\(bi)")
        self.isEditing = isEditing
        self.onSave = onSave
        self.onDelete = onDelete
    }

    private var currentRGB: (r: Double, g: Double, b: Double) {
        hsbToRGB(h: hue, s: saturation, v: brightness)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    HueStrip(hue: $hue)
                        .frame(width: 26)
                    SBCanvas(hue: hue, saturation: $saturation, brightness: $brightness)
                }
                .padding(16)
                .frame(maxHeight: .infinity)

                VStack(spacing: 12) {
                    // Hex field
                    HStack(spacing: 4) {
                        Text("#")
                            .font(.system(.title3, design: .monospaced))
                            .foregroundColor(.secondary)
                        TextField("rrggbb", text: $hexText)
                            .font(.system(.title3, design: .monospaced))
                            .fontWeight(.semibold)
                            .multilineTextAlignment(.center)
                            .focused($activeField, equals: .hex)
                            .keyboardType(.asciiCapable)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .frame(width: 110)
                            .onChange(of: hexText) { _ in
                                guard activeField == .hex else { return }
                                let filtered = String(
                                    hexText.lowercased()
                                        .filter { "0123456789abcdef".contains($0) }
                                        .prefix(6)
                                )
                                if filtered != hexText { hexText = filtered; return }
                                applyHex()
                            }
                    }

                    // RGB fields
                    HStack(spacing: 32) {
                        rgbInput("R", text: $rText, field: .r)
                        rgbInput("G", text: $gText, field: .g)
                        rgbInput("B", text: $bText, field: .b)
                    }
                }
                .padding(.bottom, 32)
            }
            .navigationTitle(isEditing ? "Edit Color" : "Custom Color")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        let c = currentRGB
                        onSave(c.r, c.g, c.b)
                        dismiss()
                    }
                }
                if isEditing {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(role: .destructive) {
                            onDelete()
                            dismiss()
                        } label: {
                            Image(systemName: "trash")
                        }
                        .foregroundColor(.red)
                    }
                }
            }
            // Sync text fields when sliders/canvas change
            .onChange(of: hue)       { syncTexts() }
            .onChange(of: saturation) { syncTexts() }
            .onChange(of: brightness) { syncTexts() }
            // Normalize the previously focused field when focus moves away
            .onChange(of: activeField) { _ in syncTexts() }
        }
    }

    @ViewBuilder
    private func rgbInput(_ label: String, text: Binding<String>, field: EditField) -> some View {
        VStack(spacing: 2) {
            TextField("", text: text)
                .font(.system(.title3, design: .monospaced))
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .focused($activeField, equals: field)
                .keyboardType(.numberPad)
                .frame(width: 50)
                .onChange(of: text.wrappedValue) { _ in
                    guard activeField == field else { return }
                    let filtered = String(text.wrappedValue.filter { $0.isNumber }.prefix(3))
                    if filtered != text.wrappedValue { text.wrappedValue = filtered; return }
                    applyRGB()
                }
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // Sync display text from canonical HSB, skipping whichever field is active
    private func syncTexts() {
        let c = hsbToRGB(h: hue, s: saturation, v: brightness)
        let ri = Int(c.r * 255 + 0.5)
        let gi = Int(c.g * 255 + 0.5)
        let bi = Int(c.b * 255 + 0.5)
        if activeField != .hex { hexText = String(format: "%02x%02x%02x", ri, gi, bi) }
        if activeField != .r   { rText = "\(ri)" }
        if activeField != .g   { gText = "\(gi)" }
        if activeField != .b   { bText = "\(bi)" }
    }

    private func applyHex() {
        guard hexText.count == 6, let v = UInt64(hexText, radix: 16) else { return }
        let r = Double((v >> 16) & 0xFF) / 255
        let g = Double((v >> 8) & 0xFF) / 255
        let b = Double(v & 0xFF) / 255
        let hsb = rgbToHSB(r: r, g: g, b: b)
        hue = hsb.h; saturation = hsb.s; brightness = hsb.v
    }

    private func applyRGB() {
        let c = hsbToRGB(h: hue, s: saturation, v: brightness)
        let r = Double(min(255, max(0, Int(rText) ?? Int(c.r * 255 + 0.5)))) / 255
        let g = Double(min(255, max(0, Int(gText) ?? Int(c.g * 255 + 0.5)))) / 255
        let b = Double(min(255, max(0, Int(bText) ?? Int(c.b * 255 + 0.5)))) / 255
        let hsb = rgbToHSB(r: r, g: g, b: b)
        hue = hsb.h; saturation = hsb.s; brightness = hsb.v
    }
}

#Preview {
    SettingsView()
}
