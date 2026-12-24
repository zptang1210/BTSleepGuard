import Foundation

enum AppLanguage: String, CaseIterable {
    case en
    case zh

    /// Add a new language by adding a case here, a prefix rule below, and a
    /// full `Strings` value in `Loc`.
    static func detect(from locale: Locale = .current) -> AppLanguage {
        let code = locale.language.languageCode?.identifier ?? locale.identifier
        if code.lowercased().hasPrefix("zh") { return .zh }
        return .en
    }
}

enum LanguagePreference: String, CaseIterable, Identifiable, Codable {
    case system
    case en
    case zh

    var id: String { rawValue }

    func resolve() -> AppLanguage {
        switch self {
        case .system: return AppLanguage.detect()
        case .en: return .en
        case .zh: return .zh
        }
    }
}

struct Strings {
    let mainToggleLabel: String
    let confirmTitle: String
    let confirmMessage: String
    let confirmEnable: String
    let cancel: String

    let wifiToggleLabel: String
    let wifiConfirmMessage: String

    let setupTitle: String
    let setupDescription: String
    let setupPermissions: String
    let homebrewMissing: String
    let installButton: String
    let stepCheckHomebrew: String
    let stepInstallPackages: String
    let mayTakeMinutes: String
    let stepWriteScripts: String
    let stepStartService: String
    let stepVerify: String
    let failedAtStep: String
    /// Takes the command.
    let brewErrorHint: String

    let dependencyBrokenBanner: String
    let fixDependencies: String
    let serviceSwitchedOff: String
    let bluetoothAccessUndecided: String
    let bluetoothAccessRefused: String
    let openSystemSettings: String
    let legacyScriptNotice: String
    let formerAppNotice: String

    let more: String

    let launchAtLogin: String
    let loginItemNeedsApproval: String

    let language: String
    let languageSystem: String
    let languageEnglish: String
    let languageChinese: String

    let viewLog: String
    let uninstallEverything: String
    let uninstallConfirmTitle: String
    let uninstallConfirmMessage: String
    // These three take a list of Homebrew packages.
    let uninstallAlsoRemoves: String
    let uninstallKeeps: String
    let uninstallKeptHint: String
    let uninstallButton: String
    let uninstallStepDisableToggle: String
    let uninstallStepUnregisterLogin: String
    let uninstallStepStopService: String
    let uninstallStepBrewUninstall: String
    let uninstallStepRemoveFiles: String
    let uninstallStepClearDefaults: String
    let uninstallStepCleanupCache: String
    let uninstallStepRemoveApp: String
    let uninstallComplete: String
    let uninstallAppRemains: String
    let uninstallLoginItemReminder: String

    let logWindowTitle: String
    let clearLog: String
    let clearLogConfirm: String
    let autoCleanup: String
    let autoCleanupOff: String
    let autoCleanup7Days: String
    let autoCleanup30Days: String
    let logEmpty: String

    let quit: String
    let close: String
}

enum Loc {
    static func strings(for language: AppLanguage) -> Strings {
        switch language {
        case .en: return en
        case .zh: return zh
        }
    }

    static let en = Strings(
        mainToggleLabel: "Auto-disable Bluetooth",
        confirmTitle: "Before you enable this",
        confirmMessage: "Turning Bluetooth fully off while asleep also disables Find My's offline-finding beacon for this Mac during that time. If it's lost or stolen while the lid is closed, you won't be able to locate it via Find My's offline network until it's reconnected to Wi-Fi or cellular. A Bluetooth keyboard or mouse can't wake it during that time either.",
        confirmEnable: "Enable Anyway",
        cancel: "Cancel",

        wifiToggleLabel: "Auto-disable Wi-Fi",
        wifiConfirmMessage: "Turning Wi-Fi off while asleep takes this Mac offline until it wakes: no background sync (iCloud, Mail, Power Nap), no wake for network access, and Find My can't locate, lock, or erase it over the network. If Bluetooth is being turned off too, a sleeping Mac can't be located at all. Wi-Fi also needs a few seconds to reconnect after waking.",

        setupTitle: "Setup Required",
        setupDescription: "BlueFizz needs two small helper tools from Homebrew: blueutil (toggles Bluetooth power) and sleepwatcher (detects real sleep/wake). Setup installs whichever is missing and adds a background service that acts when your Mac sleeps and wakes.",
        setupPermissions: "At the end, macOS asks whether “sleepwatcher” may use Bluetooth. Please click Allow, or Bluetooth can't be turned off. macOS may also ask whether it may receive keystrokes. BlueFizz doesn't need that, so you can deny it.",
        homebrewMissing: "Homebrew not found. Please install it first from https://brew.sh, then try again.",
        installButton: "Install",
        stepCheckHomebrew: "Checking Homebrew…",
        stepInstallPackages: "Installing missing Homebrew tools…",
        mayTakeMinutes: "This can take a few minutes.",
        stepWriteScripts: "Installing sleep/wake scripts…",
        stepStartService: "Starting background service…",
        stepVerify: "Verifying…",
        failedAtStep: "Failed at step: ",
        brewErrorHint: "To see everything Homebrew says, run this in Terminal: %@",

        dependencyBrokenBanner: "Auto-toggle unavailable — a required dependency is missing or not running.",
        fixDependencies: "Fix Dependencies",
        serviceSwitchedOff: "The background service is switched off. Please turn on “sleepwatcher” in System Settings → General → Login Items & Extensions. If it's there twice, turn on both.",
        bluetoothAccessUndecided: "macOS is asking whether “sleepwatcher” may use Bluetooth. Please click Allow, or BlueFizz can't turn Bluetooth off. If macOS also asks about keystrokes, you can deny that.",
        bluetoothAccessRefused: "BlueFizz can't turn Bluetooth off, because “sleepwatcher” isn't allowed to use it. Please turn it on in System Settings → Privacy & Security → Bluetooth.",
        openSystemSettings: "Open System Settings",
        legacyScriptNotice: "~/.sleep or ~/.wakeup still contains a script from an older version of this app, with changes of yours. That script no longer does anything, and commands after it don't run. Please remove it from the file.",
        formerAppNotice: "This app used to be called BTSleepGuard. The old version is still in the same folder and couldn't be moved to the Trash. Please move it there yourself.",

        more: "More",

        launchAtLogin: "Launch at Login",
        loginItemNeedsApproval: "To launch BlueFizz at login, allow it in System Settings → General → Login Items & Extensions.",

        language: "Language",
        languageSystem: "System",
        languageEnglish: "English",
        languageChinese: "中文",

        viewLog: "View Log",
        uninstallEverything: "Uninstall Everything…",
        uninstallConfirmTitle: "Uninstall BlueFizz?",
        uninstallConfirmMessage: "This removes the app, its background service, settings and history. This cannot be undone.",
        uninstallAlsoRemoves: "Also uninstalls from Homebrew: %@.",
        uninstallKeeps: "Stays installed, as something else may be using it: %@.",
        uninstallKeptHint: "Still installed: %@. If you don't need it, run this in Terminal:",
        uninstallButton: "Uninstall",
        uninstallStepDisableToggle: "Disabling auto-toggle and restoring Bluetooth and Wi-Fi state…",
        uninstallStepUnregisterLogin: "Removing login item…",
        uninstallStepStopService: "Stopping background service…",
        uninstallStepBrewUninstall: "Uninstalling Homebrew tools…",
        uninstallStepRemoveFiles: "Removing sleep/wake scripts and state files…",
        uninstallStepClearDefaults: "Clearing app preferences and history…",
        uninstallStepCleanupCache: "Cleaning up Homebrew download cache…",
        uninstallStepRemoveApp: "Removing the app…",
        uninstallComplete: "Uninstall complete.",
        uninstallAppRemains: "The app itself is still there. Please move BlueFizz to the Trash yourself.",
        uninstallLoginItemReminder: "If \"BlueFizz\" still appears in System Settings → General → Login Items & Extensions, open that page, find \"BlueFizz\" in the list, and turn it off (or select it and click \"–\" to remove it) — this app can no longer do that step for you after uninstalling.",

        logWindowTitle: "BlueFizz — Log",
        clearLog: "Clear Log",
        clearLogConfirm: "Clear all log entries? This cannot be undone.",
        autoCleanup: "Auto-cleanup",
        autoCleanupOff: "Off",
        autoCleanup7Days: "Keep last 7 days",
        autoCleanup30Days: "Keep last 30 days",
        logEmpty: "No history yet.",

        quit: "Quit",
        close: "Close"
    )

    static let zh = Strings(
        mainToggleLabel: "自动关闭蓝牙",
        confirmTitle: "开启前请注意",
        confirmMessage: "合盖睡眠期间完全关闭蓝牙，也会让「查找我的Mac」的离线定位信标在这段时间失效。如果电脑在合盖状态下丢失或被盗，在它重新连上Wi-Fi或蜂窝网络之前，无法通过查找我的Mac的离线网络定位到它。另外，这段时间里蓝牙键盘和鼠标也无法唤醒它。",
        confirmEnable: "我知道，仍然开启",
        cancel: "取消",

        wifiToggleLabel: "自动关闭 Wi-Fi",
        wifiConfirmMessage: "合盖睡眠期间关闭Wi-Fi，这台Mac在唤醒前会完全离线：后台同步（iCloud、邮件、Power Nap）和「唤醒以供网络访问」都会停止，「查找我的Mac」也无法通过网络定位、锁定或抹掉它。如果蓝牙也同时被关闭，睡眠中的电脑将完全无法被定位。另外，唤醒后Wi-Fi需要几秒钟才能重新连上。",

        setupTitle: "需要完成设置",
        setupDescription: "BlueFizz 需要两个 Homebrew 小工具：blueutil（负责开关蓝牙）和 sleepwatcher（负责检测真正的睡眠/唤醒）。安装时会补上缺少的工具，并添加一个在睡眠和唤醒时工作的后台服务。",
        setupPermissions: "安装结束时，macOS 会询问是否允许“sleepwatcher”使用蓝牙，请点「允许」，否则无法关闭蓝牙。macOS 可能还会问它能否接收按键，BlueFizz 用不到这个权限，可以拒绝。",
        homebrewMissing: "未检测到 Homebrew，请先从 https://brew.sh 安装，然后重试。",
        installButton: "一键安装",
        stepCheckHomebrew: "正在检查 Homebrew…",
        stepInstallPackages: "正在安装缺少的 Homebrew 工具…",
        mayTakeMinutes: "可能需要几分钟。",
        stepWriteScripts: "正在安装睡眠/唤醒脚本…",
        stepStartService: "正在启动后台服务…",
        stepVerify: "正在验证…",
        failedAtStep: "失败于步骤：",
        brewErrorHint: "想看 Homebrew 的完整信息，可以在终端运行：%@",

        dependencyBrokenBanner: "自动切换当前不可用——缺少必要依赖或服务未运行。",
        fixDependencies: "修复依赖",
        serviceSwitchedOff: "后台服务被关掉了。请在「系统设置 → 通用 → 登录项与扩展」里打开“sleepwatcher”，如果有两个，都要打开。",
        bluetoothAccessUndecided: "macOS 正在询问是否允许“sleepwatcher”使用蓝牙，请点「允许」，否则 BlueFizz 无法关闭蓝牙。如果还问到能否接收按键，可以拒绝。",
        bluetoothAccessRefused: "BlueFizz 无法关闭蓝牙，因为“sleepwatcher”没有使用蓝牙的权限。请在「系统设置 → 隐私与安全性 → 蓝牙」里打开它。",
        openSystemSettings: "打开系统设置",
        legacyScriptNotice: "~/.sleep 或 ~/.wakeup 里还留着本App旧版的脚本，其中有你自己的改动。旧脚本已经不再起作用，写在它后面的命令也不会执行，请把旧脚本从文件里删掉。",
        formerAppNotice: "本App以前叫 BTSleepGuard。旧版还在同一个文件夹里，没能自动移到废纸篓，请手动把它移过去。",

        more: "更多",

        launchAtLogin: "开机自动启动",
        loginItemNeedsApproval: "要让 BlueFizz 开机自动启动，请在「系统设置 → 通用 → 登录项与扩展」里允许它。",

        language: "语言",
        languageSystem: "跟随系统",
        languageEnglish: "English",
        languageChinese: "中文",

        viewLog: "查看日志",
        uninstallEverything: "完全卸载…",
        uninstallConfirmTitle: "确定要完全卸载吗？",
        uninstallConfirmMessage: "这会移除本App、它的后台服务、设置和历史记录，无法撤销。",
        uninstallAlsoRemoves: "同时从 Homebrew 卸载：%@。",
        uninstallKeeps: "以下工具会保留，因为可能有别的程序在用：%@。",
        uninstallKeptHint: "%@ 仍保留着。如果不需要，可以在终端运行：",
        uninstallButton: "卸载",
        uninstallStepDisableToggle: "正在关闭自动切换并恢复蓝牙和Wi-Fi状态…",
        uninstallStepUnregisterLogin: "正在移除开机自启动…",
        uninstallStepStopService: "正在停止后台服务…",
        uninstallStepBrewUninstall: "正在卸载 Homebrew 工具…",
        uninstallStepRemoveFiles: "正在删除睡眠/唤醒脚本与状态文件…",
        uninstallStepClearDefaults: "正在清除App偏好设置与历史记录…",
        uninstallStepCleanupCache: "正在清理 Homebrew 下载缓存…",
        uninstallStepRemoveApp: "正在移除App本体…",
        uninstallComplete: "卸载完成。",
        uninstallAppRemains: "App 本身还在，请手动把 BlueFizz 移到废纸篓。",
        uninstallLoginItemReminder: "如果「系统设置 → 通用 → 登录项与扩展」里仍显示 \"BlueFizz\"，请打开该设置页面，在列表里找到它并关闭（或选中后点\"－\"移除）——App卸载后无法再从内部帮你完成这一步。",

        logWindowTitle: "BlueFizz — 日志",
        clearLog: "清空日志",
        clearLogConfirm: "清空全部日志记录？此操作无法撤销。",
        autoCleanup: "自动清理",
        autoCleanupOff: "关闭",
        autoCleanup7Days: "只保留最近7天",
        autoCleanup30Days: "只保留最近30天",
        logEmpty: "暂无记录。",

        quit: "退出",
        close: "关闭"
    )
}
