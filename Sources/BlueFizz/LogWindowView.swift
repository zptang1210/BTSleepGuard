import SwiftUI

struct LogWindowView: View {
    @ObservedObject var state: AppState = .shared
    @Environment(\.dismiss) private var dismiss
    @State private var contents: String = ""
    @State private var showClearConfirm = false

    var body: some View {
        let s = state.strings
        VStack(alignment: .leading, spacing: 10) {
            ScrollView {
                Text(contents.isEmpty ? s.logEmpty : contents)
                    .font(.system(.caption, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(8)
            }
            .frame(minWidth: 420, minHeight: 260)
            .background(Color(nsColor: .textBackgroundColor))
            .border(Color.secondary.opacity(0.3))

            HStack {
                Picker(s.autoCleanup, selection: Binding(
                    get: { state.logRetention },
                    set: { state.logRetention = $0 }
                )) {
                    Text(s.autoCleanupOff).tag(LogRetention.off)
                    Text(s.autoCleanup7Days).tag(LogRetention.sevenDays)
                    Text(s.autoCleanup30Days).tag(LogRetention.thirtyDays)
                }
                .pickerStyle(.menu)
                .frame(maxWidth: 220)

                Spacer()

                Button(s.clearLog) { showClearConfirm = true }
                Button(s.close) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .onAppear { contents = HistoryStore.readRawContents() }
        // The window may stay open while the Mac sleeps.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            contents = HistoryStore.readRawContents()
        }
        .confirmationDialog(s.clearLog, isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button(s.clearLog, role: .destructive) {
                HistoryStore.clear()
                contents = ""
            }
            Button(s.cancel, role: .cancel) {}
        } message: {
            Text(s.clearLogConfirm)
        }
    }
}
