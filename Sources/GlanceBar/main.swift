import AppKit
import SwiftUI

// 入口：用经典 NSApplication 启动，不再走 SwiftUI App 协议。
// 原因：MenuBarExtra 的 label 是单行高度，无法承载双行布局。
// 切换到 NSStatusItem + 自渲染 NSImage（双行像素级布局）。
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // 等价 LSUIElement=YES，无 Dock 图标
app.run()

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var viewModel: StatsViewModel!
    private var cancellable: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.imagePosition = .imageLeft
        statusItem.button?.image = StatusBarRenderer.render(line1: "↓ 0 B", line2: "↑ 0 B")

        statusItem.menu = buildMenu()

        viewModel = StatsViewModel()
        // 订阅 ViewModel 文本变化，重画 statusItem button image
        viewModel.onUpdate = { [weak self] line1, line2 in
            guard let self else { return }
            self.statusItem.button?.image = StatusBarRenderer.render(line1: line1, line2: line2)
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let aboutItem = NSMenuItem(title: "关于 GlanceBar", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出 GlanceBar", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        return menu
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "GlanceBar v0.1.0"
        alert.informativeText = """
        macOS 状态栏资源监控工具（MVP）

        显示 CPU 占用、内存占用、上下行实时网速。

        开源地址：https://github.com/WayneVoyager/GlanceBar
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "好的")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
