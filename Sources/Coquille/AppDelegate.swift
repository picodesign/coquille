import AppKit
import Carbon
import Combine
import SwiftUI

// MARK: - App

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    static var shared: AppDelegate!
    var status: NSStatusItem!
    var panel: KeyPanel!
    let session = Session()
    var monitor: Any?
    var settingsWindow: NSWindow?
    var welcomeWindow: NSWindow?
    var trialRun = false                  // la correction en cours est l’essai de l’accueil
    var hostView: NSHostingView<PanelView>!
    var panelTopLeft = NSPoint.zero
    var bag = Set<AnyCancellable>()
    var accessWatch: Task<Void, Never>?
    var triggerItem: NSMenuItem!
    var handlerInstalled = false
    var hotKeyRef: EventHotKeyRef?
    var loginItem: NSMenuItem!
    var copying = false                   // une copie de la sélection est en cours
    var targetApp: NSRunningApplication?

    func applicationDidFinishLaunching(_ n: Notification) {
        AppDelegate.shared = self
        NSApp.setActivationPolicy(.accessory)
        if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.count > i + 1 {
            Snapshot.run(dir: CommandLine.arguments[i + 1]); exit(0)
        }
        setupMenu()
        setupPanel()
        registerHotKey()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self else { return e }
            if let slot = Shortcuts.shared.recording { self.capture(e, slot: slot); return nil }
            if self.panel.isKeyWindow, self.handle(e) { return nil }
            return e
        }
        // Premier lancement : accueil (clé API, raccourcis, autorisation)
        if CommandLine.arguments.contains("--accueil") { openWelcome() }
        else if CommandLine.arguments.contains("--reglages") { openSettings() }
        else if CommandLine.arguments.contains("--demo") { runDemo() }      // aperçu des animations, sans moteur ni autorisation
        else if !UserDefaults.standard.bool(forKey: "onboarded") || !Engine.ready { openWelcome() }
    }

    /// L’app n’a pas d’icône dans le Dock : la rouvrir depuis le Finder ou Spotlight montre ses réglages.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openSettings() }
        return true
    }

    // Menu barre
    func setupMenu() {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = Brand.menuBarImage()
        let m = NSMenu()
        triggerItem = m.addItem(withTitle: "", action: #selector(trigger), keyEquivalent: "")
        m.addItem(.separator())
        m.addItem(withTitle: L("Comment ça marche"), action: #selector(openWelcome), keyEquivalent: "")
        m.addItem(withTitle: L("Réglages…"), action: #selector(openSettings), keyEquivalent: ",")
        loginItem = m.addItem(withTitle: L("Lancer au démarrage"), action: #selector(toggleLogin), keyEquivalent: "")
        m.addItem(.separator())
        m.addItem(withTitle: L("Quitter"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for i in m.items where i.action != #selector(NSApplication.terminate(_:)) { i.target = self }
        m.delegate = self
        status.menu = m
        refreshMenu()
    }

    /// L’état se lit à chaque ouverture : il a pu changer dans les réglages de Coquille ou du Mac.
    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.state = LoginItem.enabled ? .on : .off
    }

    @objc func toggleLogin() {
        SettingsModel.shared.login = LoginItem.set(!LoginItem.enabled)
    }

    func refreshMenu() {
        triggerItem.title = L("Corriger la sélection") + "  (\(Shortcuts.shared[.global].label))"
    }

    // Accueil / réglages
    /// Accueil du premier lancement : quatre écrans au plus, dont un essai réel.
    @objc func openWelcome() {
        WelcomeModel.shared.open()
        if welcomeWindow == nil {
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "Coquille"
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: WelcomeView(onDone: { [weak self] in self?.welcomeWindow?.close() }))
            w.contentView = host
            w.setContentSize(host.fittingSize)
            w.delegate = self
            welcomeWindow = w
        }
        welcomeWindow?.center()
        NSApp.activate(ignoringOtherApps: true)
        welcomeWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = L("Réglages de Coquille")
            w.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: SettingsView())
            w.contentView = host
            w.setContentSize(host.fittingSize)
            w.delegate = self
            w.center()
            settingsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ n: Notification) {
        if (n.object as? NSWindow) === welcomeWindow { WelcomeModel.shared.live = false }
        if Shortcuts.shared.recording != nil { stopRecording() }
        UserDefaults.standard.set(true, forKey: "onboarded")
    }

    // Enregistrement d’un raccourci
    func toggleRecording(_ slot: Slot) {
        let sc = Shortcuts.shared
        if sc.recording != nil { stopRecording(); return }
        sc.error = nil
        unregisterHotKey()            // sinon le raccourci actuel serait avalé avant d’arriver ici
        sc.recording = slot
    }

    func stopRecording() {
        Shortcuts.shared.recording = nil
        registerHotKey()
        refreshMenu()
    }

    func resetShortcuts() {
        Shortcuts.shared.error = nil
        Shortcuts.shared.recording = nil
        Shortcuts.shared.reset()
        registerHotKey()
        refreshMenu()
    }

    func capture(_ e: NSEvent, slot: Slot) {
        let sc = Shortcuts.shared
        let f = e.modifierFlags
        let code = Int(e.keyCode)
        if code == 53 && f.intersection([.command, .control, .option]).isEmpty { stopRecording(); return } // Esc = annuler
        if slot == .global {
            var mods = 0, sym = ""
            if f.contains(.control) { mods |= controlKey; sym += "⌃" }
            if f.contains(.option) { mods |= optionKey; sym += "⌥" }
            if f.contains(.shift) { mods |= shiftKey; sym += "⇧" }
            if f.contains(.command) { mods |= cmdKey; sym += "⌘" }
            guard mods & (controlKey | optionKey | cmdKey) != 0 else {
                sc.error = L("Le raccourci global doit contenir ⌃, ⌥ ou ⌘ (ex. ⌃⌥C)")
                NSSound.beep(); return
            }
            sc.set(.global, Key(code: code, mods: mods, label: sym + keyName(e)))
        } else {
            guard f.intersection([.command, .control, .option]).isEmpty else {
                sc.error = L("Dans la fenêtre, choisis une touche seule (sans ⌃, ⌥ ni ⌘)")
                NSSound.beep(); return
            }
            if code == 36 || code == 76 {
                sc.error = L("↩ est déjà réservée à l’insertion")
                NSSound.beep(); return
            }
            let others: [Slot] = [.insert, .copy, .mode, .compare, .regenerate].filter { $0 != slot }
            if let clash = others.first(where: { sc[$0].code == code }) {
                sc.error = L("Cette touche sert déjà à « %@ »", clash.title)
                NSSound.beep(); return
            }
            sc.set(slot, Key(code: code, label: keyName(e)))
        }
        sc.error = nil
        stopRecording()
    }

    // Raccourci global (Carbon : pas besoin de permission pour l’écoute)
    func unregisterHotKey() {
        if let r = hotKeyRef { UnregisterEventHotKey(r); hotKeyRef = nil }
    }

    func registerHotKey() {
        if !handlerInstalled {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
                DispatchQueue.main.async { AppDelegate.shared.trigger() }
                return noErr
            }, 1, &spec, nil, nil)
            handlerInstalled = true
        }
        unregisterHotKey()
        let k = Shortcuts.shared[.global]
        let id = EventHotKeyID(signature: OSType(0x5445_4143), id: 1)
        let err = RegisterEventHotKey(UInt32(k.code), UInt32(k.mods), id, GetApplicationEventTarget(), 0, &hotKeyRef)
        if err != noErr {
            Shortcuts.shared.error = L("Le raccourci %@ est déjà pris par une autre app. Choisis-en un autre", k.label)
            NSLog("Coquille: raccourci indisponible (\(err))")
        }
    }

    // Fenêtre flottante
    func setupPanel() {
        panel = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: 580, height: 200),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hostView = NSHostingView(rootView: PanelView(s: session))
        hostView.sizingOptions = [.intrinsicContentSize]
        // Le fond est le verre du système (Liquid Glass) ; avant macOS 26, le flou habituel des fenêtres flottantes
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = PanelView.radius
            glass.contentView = hostView
            panel.contentView = glass
        } else {
            let fx = NSVisualEffectView()
            fx.material = .popover; fx.blendingMode = .behindWindow; fx.state = .active
            fx.wantsLayer = true
            fx.layer?.cornerRadius = PanelView.radius; fx.layer?.cornerCurve = .continuous; fx.layer?.masksToBounds = true
            hostView.autoresizingMask = [.width, .height]
            fx.addSubview(hostView)
            panel.contentView = fx
        }
        // La fenêtre suit la taille du contenu (résultat, comparaison, règle), en gardant son bord haut fixe
        session.objectWillChange.receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.resizePanel(animated: true) }.store(in: &bag)
    }

    @objc func trigger() {
        if panel.isVisible && session.shown { close(); return }
        guard !copying else { return }        // un second appui pendant la copie prendrait la sélection pour l’ancien presse-papiers
        guard Engine.ready else { openWelcome(); return }
        // Essai de l’accueil : la phrase d’exemple part au moteur, sans copier ni coller dans une autre app
        let wm = WelcomeModel.shared
        trialRun = welcomeWindow?.isKeyWindow == true && wm.step == .trial && wm.trial == .waiting
        if trialRun {
            targetApp = nil
            session.appName = "Coquille"; session.mode = .corriger
            session.original = WelcomeModel.sample
            session.start(); show()
            return
        }
        guard AXIsProcessTrusted() else {
            // Pas d’autorisation : on l’explique dans la fenêtre flottante et on ouvre le bon écran des réglages
            session.appName = NSWorkspace.shared.frontmostApplication?.localizedName ?? ""
            session.original = ""
            session.phase = .needsAccess
            show()
            watchAccess()
            return
        }
        targetApp = NSWorkspace.shared.frontmostApplication
        let saved = Pasteboard.snapshot()
        let before = Pasteboard.pb.changeCount
        copying = true
        Pasteboard.copy()

        Task { @MainActor in
            defer { copying = false }
            // attend que la copie arrive (max ~0,6 s)
            for _ in 0..<30 where Pasteboard.pb.changeCount == before {
                try? await Task.sleep(nanoseconds: 20_000_000)
            }
            let copied = Pasteboard.pb.changeCount != before
            let text = copied ? (Pasteboard.pb.string(forType: .string) ?? "") : ""
            if copied { Pasteboard.restore(saved) }
            session.appName = targetApp?.localizedName ?? ""
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                session.original = ""         // sinon « Refaire » relirait le texte de la fois d’avant
                session.phase = .empty
            } else {
                session.original = text
                session.start()
            }
            show()
        }
    }

    /// Inscrit Coquille dans la liste Accessibilité (si besoin) et ouvre directement le bon écran des réglages.
    func openAccessibilitySettings() {
        let o = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(o)
        NSWorkspace.shared.open(URL(string:
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    /// Tant que la fenêtre demande l’autorisation, surveille le moment où elle est accordée.
    func watchAccess() {
        accessWatch?.cancel()
        accessWatch = Task { @MainActor in
            while !Task.isCancelled, panel.isVisible, case .needsAccess = session.phase {
                if AXIsProcessTrusted() {
                    withAnimation(Motion.reveal) {
                        session.phase = .notice(L("Sélectionne ton texte, puis rappelle Coquille"))
                    }
                    panel.orderFrontRegardless()
                    return
                }
                try? await Task.sleep(nanoseconds: 700_000_000)
            }
        }
    }

    func resizePanel(animated: Bool) {
        guard panel.isVisible else { return }
        hostView.layoutSubtreeIfNeeded()
        let size = hostView.intrinsicContentSize
        guard size.width > 0, size.height > 0 else { return }
        let frame = NSRect(x: panelTopLeft.x, y: panelTopLeft.y - size.height, width: size.width, height: size.height)
        guard frame != panel.frame else { return }
        if animated {
            NSAnimationContext.runAnimationGroup { c in
                c.duration = 0.28
                c.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().setFrame(frame, display: true)
            }
        } else {
            panel.setFrame(frame, display: true)
        }
    }

    func show() {
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main!
        let f = screen.visibleFrame
        panelTopLeft = NSPoint(x: f.midX - 290, y: f.maxY - f.height * 0.25)
        session.shown = false
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.makeKey()
        resizePanel(animated: false)
        NSAnimationContext.runAnimationGroup { c in
            c.duration = 0.16
            panel.animator().alphaValue = 1
        }
        DispatchQueue.main.async { self.session.shown = true }   // lance la cascade
    }

    func close(animated: Bool = true) {
        session.task?.cancel(); session.whyTask?.cancel()
        session.shown = false
        guard animated else { panel.orderOut(nil); return }
        NSAnimationContext.runAnimationGroup({ c in
            c.duration = 0.12
            panel.animator().alphaValue = 0
        }, completionHandler: {
            Task { @MainActor in
                let me = AppDelegate.shared!
                if !me.session.shown { me.panel.orderOut(nil) }
            }
        })
    }

    func runDemo() {
        session.appName = "Discord"
        session.original = "salut, je voulais savoir si tu a recu mon mesage d'hier, sa serait cool qu'on se voit demain pour en parlé"
        session.phase = .loading
        show()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(Motion.reveal) {
                self.session.phase = .done("salut, je voulais savoir si tu as reçu mon message d'hier, ça serait cool qu'on se voie demain pour en parler")
            }
        }
    }

    func handle(_ e: NSEvent) -> Bool {
        guard panel.isVisible else { return false }
        if e.modifierFlags.contains(.command) { return false } // laisse passer Cmd+C (sélection) etc.
        let sc = Shortcuts.shared
        let code = Int(e.keyCode)
        if code == 53 { close() }                                                   // Esc
        else if case .needsAccess = session.phase {
            guard code == 36 || code == 76 else { return false }
            openAccessibilitySettings()                                             // Entrée
        }
        else if code == 36 || code == 76 || code == sc[.insert].code { insert() }   // Entrée / touche choisie
        else if code == sc[.copy].code { copyResult() }
        else if code == sc[.mode].code {
            session.mode = session.mode == .corriger ? .reformuler : .corriger
            regenerate()
        }
        else if code == sc[.compare].code {
            if session.result != nil, session.mode == .corriger { withAnimation(Motion.reveal) { session.compare.toggle() } }
        }
        else if code == sc[.regenerate].code { regenerate() }
        else { return false }
        return true
    }

    func regenerate() {
        guard !session.original.isEmpty else { return }
        session.start()
    }

    func copyResult() {
        guard let r = session.result else { return }
        Pasteboard.set(r)
        session.copiedFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.session.copiedFlash = false
            self?.close()
        }
    }

    func insert() {
        guard let r = session.result else { return }
        close(animated: false)
        if trialRun {
            trialRun = false
            WelcomeModel.shared.result = r; WelcomeModel.shared.trial = .done
            welcomeWindow?.makeKeyAndOrderFront(nil)
            return
        }
        let saved = Pasteboard.snapshot()
        Pasteboard.set(r)
        targetApp?.activate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            Pasteboard.paste() // remplace la sélection
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { Pasteboard.restore(saved) }
        }
    }
}
