import ServiceManagement
import SwiftUI

struct MenuBarPopoverView: View {
    @ObservedObject var state: AppState = .shared
    @Environment(\.openWindow) private var openWindow

    @State private var isRunningInstall = false
    @State private var installProgressText = ""
    @State private var installErrorText: String?

    @State private var showFindMyConfirm = false
    @State private var showWiFiConfirm = false
    @State private var showUninstallConfirm = false
    @State private var homebrewPackages: [HelperTool] = []
    @State private var packagesToUninstall: [HelperTool] = []
    @State private var isRunningUninstall = false
    @State private var uninstallProgressText = ""

    // Apple's own menu-bar popovers (e.g. the Wi-Fi menu: a bold title +
    // toggle on the top row, a chevron-disclosure row that expands in
    // place, a plain link-style row at the bottom) use this same mix of a
    // full-width title row plus otherwise-left-hugging rows — modeled here
    // instead of a dropdown Menu for "More".
    @State private var moreExpanded = false

    // Computed synchronously in init() (not just a `= true` default
    // corrected later in .onAppear) — the popover window's initial size is
    // based on whatever renders on the very first frame, and swapping the
    // content a moment later (setup screen -> main screen) after that first
    // layout pass left text clipped instead of resizing properly. Getting
    // the right content on frame one avoids that resize glitch entirely.
    @State private var needsSetup: Bool

    init() {
        _needsSetup = State(initialValue: Self.needsSetup(.shared))
    }

    private static func needsSetup(_ state: AppState) -> Bool {
        !state.dependenciesHealthy && !state.anyAutoToggleEnabled
    }

    var body: some View {
        let s = state.strings
        VStack(alignment: .leading, spacing: 12) {
            if isRunningUninstall || state.isUninstalled {
                uninstallView(s)
            } else if needsSetup {
                setupView(s)
            } else {
                mainView(s)
            }
        }
        .padding(16)
        .frame(width: 260)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { refresh() }
    }

    // MARK: - Inline confirmation panels
    //
    // Deliberately NOT using .confirmationDialog/.alert here: presented from
    // inside a MenuBarExtra(.window)-style popover (a borderless, non-
    // activating panel), system dialog buttons don't reliably receive
    // clicks — confirmed broken when testing this. Plain inline content
    // swapped in via @State avoids the separate-presentation layer
    // entirely and just works, same as every other control in this popover.

    /// Shown the first time each auto-disable toggle is switched on — one
    /// panel per radio, since what you give up differs (Bluetooth: Find My's
    /// offline beacon; Wi-Fi: everything that needs the network).
    @ViewBuilder
    private func tradeoffConfirmView(
        _ s: Strings,
        message: String,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(s.confirmTitle).font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button(s.cancel, action: onCancel)
                Spacer()
                Button(s.confirmEnable, action: onConfirm)
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    // Modeled on the macOS Wi-Fi menu's title row: a bold label on the
    // left, the toggle flush to the right edge, spanning the full popover
    // width — the rows that are deliberately full-width, same as Apple's.
    @ViewBuilder
    private func autoToggleRow(_ label: String, isOn: Bool, onChange: @escaping (Bool) -> Void) -> some View {
        HStack {
            Text(label).font(.headline)
            Spacer()
            Toggle(label, isOn: Binding(get: { isOn }, set: onChange))
                .toggleStyle(.switch)
                .labelsHidden()
                .disabled(!state.dependenciesHealthy)
        }
    }

    @ViewBuilder
    private func uninstallConfirmView(_ s: Strings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(s.uninstallConfirmTitle).font(.headline)
            Group {
                Text(s.uninstallConfirmMessage)
                if !packagesToUninstall.isEmpty {
                    Text(String(format: s.uninstallAlsoRemoves, names(packagesToUninstall)))
                }
                if !remainingPackages.isEmpty {
                    Text(String(format: s.uninstallKeeps, names(remainingPackages)))
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button(s.cancel) { showUninstallConfirm = false }
                Spacer()
                Button(s.uninstallButton, role: .destructive) {
                    showUninstallConfirm = false
                    runUninstall()
                }
            }
        }
    }

    /// The Homebrew packages the uninstall doesn't touch. Also correct once
    /// it is done, when the others are no longer installed.
    private var remainingPackages: [HelperTool] {
        homebrewPackages.filter { $0.isInHomebrew && !packagesToUninstall.contains($0) }
    }

    private func withServiceName(_ text: String) -> String {
        String(format: text, SleepWakeService.nameInSystemSettings)
    }

    private func names(_ packages: [HelperTool]) -> String {
        packages.map(\.rawValue).joined(separator: ", ")
    }

    // MARK: - Setup screen

    @ViewBuilder
    private func setupView(_ s: Strings) -> some View {
        Text(s.setupTitle).font(.headline)
        Group {
            Text(s.setupDescription)
            Text(withServiceName(s.setupPermissions))
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)

        installControls(s, buttonLabel: s.installButton)

        Divider()
        Button(s.quit) { state.quit() }
    }

    /// The button that runs setup, plus how it's going and what went wrong.
    @ViewBuilder
    private func installControls(_ s: Strings, buttonLabel: String) -> some View {
        if let installErrorText {
            Text(s.failedAtStep + installErrorText)
                .font(.caption)
                .foregroundStyle(.red)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        if isRunningInstall {
            progressRow(installProgressText)
        } else {
            Button(buttonLabel) { runInstall() }
                .buttonStyle(.borderedProminent)
        }
    }

    private func progressRow(_ text: String) -> some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(text)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func runInstall() {
        isRunningInstall = true
        installErrorText = nil
        Task {
            let result = await DependencyInstaller.install { step in
                Task { @MainActor in installProgressText = step }
            }
            await MainActor.run {
                isRunningInstall = false
                switch result {
                case .success:
                    refresh()
                    state.checkBluetoothAccess()
                case .failure(let error):
                    installErrorText = "\(error.stepDescription) — \(error.detail)"
                }
            }
        }
    }

    // MARK: - Main screen

    @ViewBuilder
    private func mainView(_ s: Strings) -> some View {
        if state.isServiceSwitchedOff {
            VStack(alignment: .leading, spacing: 8) {
                problemText(withServiceName(s.serviceSwitchedOff))
                Button(s.openSystemSettings) { SMAppService.openSystemSettingsLoginItems() }
            }
            Divider()
        } else if !state.dependenciesHealthy {
            VStack(alignment: .leading, spacing: 8) {
                problemText(s.dependencyBrokenBanner)
                installControls(s, buttonLabel: s.fixDependencies)
            }
            Divider()
        } else if state.bluetoothAccess == .undecided {
            Text(withServiceName(s.bluetoothAccessUndecided))
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
        } else if state.bluetoothAccess == .refused && state.autoToggleEnabled {
            VStack(alignment: .leading, spacing: 8) {
                problemText(withServiceName(s.bluetoothAccessRefused))
                Button(s.openSystemSettings) { openBluetoothPrivacySettings() }
            }
            Divider()
        }

        if showFindMyConfirm {
            tradeoffConfirmView(s, message: s.confirmMessage, onCancel: { showFindMyConfirm = false }) {
                state.findMyTradeoffAcknowledged = true
                state.autoToggleEnabled = true
                showFindMyConfirm = false
            }
        } else if showWiFiConfirm {
            tradeoffConfirmView(s, message: s.wifiConfirmMessage, onCancel: { showWiFiConfirm = false }) {
                state.wifiTradeoffAcknowledged = true
                state.wifiAutoToggleEnabled = true
                showWiFiConfirm = false
            }
        } else {
            autoToggleRow(s.mainToggleLabel, isOn: state.autoToggleEnabled) { handleToggle($0) }
            autoToggleRow(s.wifiToggleLabel, isOn: state.wifiAutoToggleEnabled) { handleWiFiToggle($0) }
        }

        if state.hasEditedLegacyScript {
            Text(s.legacyScriptNotice)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if state.isFormerAppPresent {
            Text(s.formerAppNotice)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }

        if showUninstallConfirm {
            uninstallConfirmView(s)
        } else if LaunchAtLogin.needsApproval {
            Text(s.loginItemNeedsApproval)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }

        if !showUninstallConfirm {
            Divider()

            // "More" as an in-place disclosure row (chevron flips, content
            // expands below) rather than a dropdown Menu — same pattern as
            // the Wi-Fi menu's "Other Networks" row.
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { moreExpanded.toggle() }
            } label: {
                HStack {
                    Text(s.more)
                    Spacer()
                    Image(systemName: moreExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if moreExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(s.launchAtLogin)
                        Spacer()
                        Toggle(s.launchAtLogin, isOn: Binding(
                            get: { state.launchAtLoginEnabled },
                            set: { toggleLaunchAtLogin($0) }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .labelsHidden()
                    }

                    Button(s.language) {
                        NSApp.activate(ignoringOtherApps: true)
                        openWindow(id: "language")
                    }
                    .buttonStyle(.plain)

                    Button(s.viewLog) {
                        NSApp.activate(ignoringOtherApps: true)
                        openWindow(id: "log")
                    }
                    .buttonStyle(.plain)

                    Button(s.uninstallEverything) {
                        homebrewPackages = DependencyInstaller.homebrewPackages
                        packagesToUninstall = DependencyInstaller.packagesToUninstall
                        showUninstallConfirm = true
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .disabled(isRunningInstall)

                    Divider()

                    Button(s.quit) { state.quit() }
                        .buttonStyle(.plain)
                }
                .padding(.leading, 4)
            }
        }
    }

    private func problemText(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.red)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Uninstalling

    /// Replaces everything else, since nothing else applies any more.
    @ViewBuilder
    private func uninstallView(_ s: Strings) -> some View {
        if !state.isUninstalled {
            progressRow(uninstallProgressText)
        } else {
            Text(s.uninstallComplete).font(.headline)
            Group {
                if FileManager.default.fileExists(atPath: Bundle.main.bundlePath) {
                    Text(s.uninstallAppRemains)
                }
                if !remainingPackages.isEmpty {
                    Text(String(format: s.uninstallKeptHint, names(remainingPackages)))
                    Text("brew uninstall " + remainingPackages.map(\.rawValue).joined(separator: " "))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.primary)
                        .textSelection(.enabled)
                }
                Text(s.uninstallLoginItemReminder)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Button(s.quit) { state.quit() }
                .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Actions

    private func handleToggle(_ newValue: Bool) {
        if newValue && !state.findMyTradeoffAcknowledged {
            showFindMyConfirm = true
            return
        }
        state.autoToggleEnabled = newValue
    }

    private func handleWiFiToggle(_ newValue: Bool) {
        if newValue && !state.wifiTradeoffAcknowledged {
            showWiFiConfirm = true
            return
        }
        state.wifiAutoToggleEnabled = newValue
    }

    private func toggleLaunchAtLogin(_ enabled: Bool) {
        do {
            try LaunchAtLogin.setEnabled(enabled)
        } catch {
            // fall through — read back whatever the real status ended up being
        }
        state.launchAtLoginEnabled = LaunchAtLogin.isEnabled
    }

    private func runUninstall() {
        isRunningUninstall = true
        Task {
            await DependencyInstaller.uninstall { step in
                Task { @MainActor in uninstallProgressText = step }
            }
            await MainActor.run {
                // Whatever is still installed by now isn't going away.
                packagesToUninstall = []
                isRunningUninstall = false
            }
        }
    }

    private func openBluetoothPrivacySettings() {
        let page = "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Bluetooth"
        if let url = URL(string: page) { NSWorkspace.shared.open(url) }
    }

    private func refresh() {
        guard !isRunningUninstall else { return }
        state.refresh()
        needsSetup = Self.needsSetup(state)
    }
}
