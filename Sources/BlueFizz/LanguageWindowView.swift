import SwiftUI

struct LanguageWindowView: View {
    @ObservedObject var state: AppState = .shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let s = state.strings
        VStack(alignment: .leading, spacing: 12) {
            Picker(s.language, selection: Binding(
                get: { state.languagePreference },
                set: { state.languagePreference = $0 }
            )) {
                Text(s.languageSystem).tag(LanguagePreference.system)
                Text(s.languageEnglish).tag(LanguagePreference.en)
                Text(s.languageChinese).tag(LanguagePreference.zh)
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()

            HStack {
                Spacer()
                Button(s.close) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        // Not a minimum: a window that may be wider opens 900 points wide.
        .frame(width: 220)
        .fixedSize()
    }
}
