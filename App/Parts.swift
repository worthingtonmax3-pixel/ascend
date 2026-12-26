import SwiftUI
import UIKit

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content
    init(_ title: String? = nil, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { Text(title).font(.headline) }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// The scrolling page that every tab uses.
struct Page<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(spacing: 14) { content }.padding(.horizontal, 16).padding(.bottom, 28)
        }
        .background(Color.ground)
        .scrollDismissesKeyboard(.interactively)
    }
}

struct BigButton: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.ground)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct SoftButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(Color.raised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// A number box that takes a comma or a point, and does not fight the person while they type.
struct NumberField: View {
    var placeholder = "0"
    @Binding var value: Double
    var decimals = 1
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(decimals == 0 ? .numberPad : .decimalPad)
            .focused($focused)
            .onAppear(perform: show)
            .onChange(of: text) { _, t in if focused { value = max(0, Fmt.parse(t) ?? 0) } }
            .onChange(of: value) { _, _ in if !focused { show() } }
            .onChange(of: focused) { _, f in
                if f {
                    DispatchQueue.main.async { UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil) }
                } else { show() }
            }
    }
    private func show() {
        // No thousands separator: the box has to read its own text back.
        text = value == 0 ? "" : value.formatted(.number.grouping(.never).precision(.fractionLength(0...decimals)))
    }
}

extension View {
    /// Number pads have no return key, so this puts Done above them.
    func doneKey() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
            }
        }
    }
}

extension Binding where Value == Int {
    var double: Binding<Double> { Binding<Double>(get: { Double(wrappedValue) }, set: { wrappedValue = Int(Swift.min($0, 1_000_000)) }) }
}

extension Binding where Value == Double {
    /// Shows kg as the person's unit, and stores kg.
    func shown(in unit: WeightUnit) -> Binding<Double> { Binding<Double>(get: { unit.fromKg(wrappedValue) }, set: { wrappedValue = unit.toKg($0) }) }
}

struct EmptyNote: View {
    var icon: String
    var text: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon).font(.title2).foregroundStyle(Color.dim)
            Text(text).font(.subheadline).foregroundStyle(Color.dim).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
    }
}
