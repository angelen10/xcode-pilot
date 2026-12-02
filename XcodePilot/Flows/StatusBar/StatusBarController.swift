// Copyright (c) 2026 Evgeniy Ivon. All rights reserved.

import AppKit
import Combine
import SwiftUI

/// The menu bar item: draws the icon, opens the panel as a popover or as a window, shows the menu
@MainActor
final class StatusBarController: NSObject {

    // MARK: - Properties
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusBar.system.thickness)
    private let popover = NSPopover()
    private let viewModel: StatusBarViewModel
    private let coordinator: RootCoordinator
    private let menuBuilder: StatusMenuBuilder
    private let appStateRepository: AppStateRepository
    private let timerScheduler: TimerSchedulerProtocol
    private var window: NSWindow?
    private var popoverPreferredHeight = CommonConstants.panelHeight
    private var animationTimer: Timer?
    private var outsideClickMonitors: [Any] = []
    private var animationPhase: Double = .zero
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Computed properties
    private var isPanelVisible: Bool {
        popover.isShown || window?.isVisible == true
    }

    // MARK: - Init/Deinit
    init(
        viewModel: StatusBarViewModel,
        coordinator: RootCoordinator,
        appStateRepository: AppStateRepository,
        timerScheduler: TimerSchedulerProtocol
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        self.appStateRepository = appStateRepository
        self.timerScheduler = timerScheduler
        menuBuilder = StatusMenuBuilder(viewModel: viewModel)
        super.init()

        configureStatusItem()
        configurePopover()
        bindPublishers()
        bindWindowLevel()
    }

    // MARK: - Private methods
    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }
        button.target = self
        button.action = #selector(handleClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageLeading
        render()
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.delegate = self
        popover.contentSize = NSSize(width: CommonConstants.panelWidth, height: CommonConstants.panelHeight)
        let root = RootCoordinatorView(coordinator: coordinator) { [weak self] height in
            guard let self else {
                return
            }
            popoverPreferredHeight = height
            popover.contentSize.height = fittedHeight(height, in: statusItem.button?.window?.screen)
        }
        popover.contentViewController = NSHostingController(rootView: root)
    }

    private func bindPublishers() {
        viewModel.$indicators
            .receive(on: DispatchQueue.main)
            .sink(receiveValue: { [weak self] _ in
                self?.render()
            })
            .store(in: &cancellables)

        appStateRepository.panelRequests
            .receive(on: DispatchQueue.main)
            .sink(receiveValue: { [weak self] request in
                switch request {
                case .show:
                    self?.showPanel()
                case .toggle:
                    self?.togglePanel()
                }
            })
            .store(in: &cancellables)

        coordinator.$isDetached
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink(receiveValue: { [weak self] isDetached in
                if isDetached {
                    self?.detach()
                } else {
                    self?.window?.close()
                }
            })
            .store(in: &cancellables)
    }

    private func bindWindowLevel() {
        coordinator.$keepsWindowOnTop
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] keepsWindowOnTop in
                self?.window?.level = keepsWindowOnTop ? .floating : .normal
            }
            .store(in: &cancellables)
    }

    @objc private func handleClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            togglePanel()
        }
    }

    private func showMenu() {
        popover.performClose(nil)
        // Attached for the duration of one click only, a permanent menu would swallow left clicks too
        statusItem.menu = menuBuilder.makeMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func togglePanel() {
        if isPanelVisible, window?.isKeyWindow != false {
            popover.performClose(nil)
            window?.close()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        NSApp.activate(ignoringOtherApps: true)
        if let window, coordinator.isDetached {
            coordinator.panelWillAppear()
            window.makeKeyAndOrderFront(nil)
            return
        }
        guard popover.isShown == false, let button = statusItem.button else {
            return
        }
        coordinator.panelWillAppear()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func detach() {
        popover.performClose(nil)
        let window = window ?? makeWindow()
        self.window = window
        window.level = coordinator.keepsWindowOnTop ? .floating : .normal
        resizeWindow(window, to: popoverPreferredHeight)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        appStateRepository.isPanelVisible.send(true)
    }

    private func monitorOutsideClicks() {
        guard outsideClickMonitors.isEmpty else {
            return
        }
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            self?.popover.performClose(nil)
        }) {
            outsideClickMonitors.append(monitor)
        }
        if let monitor = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            guard let self, let clickedWindow = event.window,
                  let popoverWindow = popover.contentViewController?.view.window,
                  clickedWindow !== popoverWindow, clickedWindow !== statusItem.button?.window,
                  clickedWindow.parent !== popoverWindow else {
                return event
            }
            popover.performClose(nil)
            return event
        }) {
            outsideClickMonitors.append(monitor)
        }
    }

    private func fittedHeight(_ height: CGFloat, in screen: NSScreen?) -> CGFloat {
        let available = screen?.visibleFrame.height ?? CommonConstants.panelHeight
        return min(height, max(available - Margin.x(12), 1))
    }

    private func makeWindow() -> NSWindow {
        let root = RootCoordinatorView(coordinator: coordinator) { [weak self] height in
            guard let self, let window, coordinator.isDetached else {
                return
            }
            resizeWindow(window, to: height)
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: root))
        window.title = CommonConstants.appName
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.setContentSize(NSSize(width: CommonConstants.panelWidth, height: CommonConstants.panelHeight))
        window.setFrameAutosaveName(Constants.windowAutosaveName)
        window.delegate = self
        return window
    }

    private func resizeWindow(_ window: NSWindow, to contentHeight: CGFloat) {
        let screen = window.screen ?? statusItem.button?.window?.screen
        let current = window.frame
        let content = window.contentRect(forFrameRect: current)
        let chromeHeight = current.height - content.height
        let height = fittedHeight(contentHeight + chromeHeight, in: screen)
        let resized = NSRect(x: current.minX, y: current.maxY - height, width: current.width, height: height)
        let frame = window.constrainFrameRect(resized, to: screen)
        if frame != current {
            window.setFrame(frame, display: window.isVisible)
        }
    }

    private func render() {
        guard let button = statusItem.button else {
            return
        }
        button.toolTip = viewModel.tooltip
        renderIndicators(on: button)
        updateAnimation(isAnimated: viewModel.indicators.contains { $0.icon.isAnimated })
    }

    private func renderIndicators(on button: NSStatusBarButton) {
        let image = StatusIconRenderer.image(
            for: viewModel.indicators,
            phase: animationPhase
        )
        let length = image.size.width + Constants.statusItemPadding
        if statusItem.length != length {
            statusItem.length = length
        }
        button.image = image
    }

    private func updateAnimation(isAnimated: Bool) {
        guard isAnimated else {
            animationTimer?.invalidate()
            animationTimer = nil
            return
        }
        guard animationTimer == nil else {
            return
        }
        animationTimer = timerScheduler.makeTimer(timeInterval: Constants.frameInterval, repeats: true) { [weak self] in
            guard let self else {
                return
            }
            animationPhase = (animationPhase + Constants.phaseStep).truncatingRemainder(dividingBy: 1)
            if let button = statusItem.button {
                renderIndicators(on: button)
            }
        }
    }

}

// MARK: - NSPopoverDelegate
extension StatusBarController: NSPopoverDelegate {

    func popoverDidShow(_ notification: Notification) {
        monitorOutsideClicks()
        appStateRepository.isPanelVisible.send(true)
    }

    func popoverDidClose(_ notification: Notification) {
        outsideClickMonitors.forEach(NSEvent.removeMonitor)
        outsideClickMonitors.removeAll()
        appStateRepository.isPanelVisible.send(window?.isVisible == true)
    }

}

// MARK: - NSWindowDelegate
extension StatusBarController: NSWindowDelegate {

    func windowWillClose(_ notification: Notification) {
        appStateRepository.isPanelVisible.send(popover.isShown)
        coordinator.windowClosed()
    }

}

private enum Constants {
    static let frameInterval: TimeInterval = 1.0 / 15
    static let phaseStep = 1.0 / 18
    static let statusItemPadding: CGFloat = 12
    static let windowAutosaveName = "PanelWindow"
}
