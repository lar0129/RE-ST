use objc2::MainThreadMarker;
use objc2_app_kit::{
    NSScreen, NSStatusWindowLevel, NSWindow, NSWindowCollectionBehavior as Behavior,
};
use objc2_foundation::NSRect;
use tauri::WebviewWindow;

fn native(window: &WebviewWindow) -> Option<&NSWindow> {
    MainThreadMarker::new()?;
    let ptr = window.ns_window().ok()?.cast::<NSWindow>();
    unsafe { ptr.as_ref() }
}

pub fn ensure_reachable(window: &WebviewWindow) {
    let Some(main) = native(window) else { return };
    let screens = NSScreen::screens(MainThreadMarker::new().unwrap());
    let frame = main.frame();
    let top = frame.origin.y + frame.size.height;
    let reachable = screens.iter().any(|screen| {
        let visible = screen.visibleFrame();
        let left = visible.origin.x.max(frame.origin.x);
        let right = (visible.origin.x + visible.size.width).min(frame.origin.x + frame.size.width);
        right - left >= 96.0
            && top >= visible.origin.y + 32.0
            && top <= visible.origin.y + visible.size.height + 1.0
    });
    if !reachable {
        if let Some(screen) = screens.firstObject() {
            let mut target = screen.visibleFrame();
            let width = frame.size.width.min(target.size.width);
            let height = frame.size.height.min(target.size.height);
            target.origin.x += (target.size.width - width) / 2.0;
            target.origin.y += (target.size.height - height) / 2.0;
            target.size.width = width;
            target.size.height = height;
            main.setFrame_display(target, true);
        }
    }
}

pub fn restore(window: &WebviewWindow) {
    let main = window.clone();
    let _ = window.run_on_main_thread(move || {
        let _ = main.unminimize();
        ensure_reachable(&main);
        let _ = main.show();
        let _ = main.set_focus();
    });
}

pub fn screens() -> Vec<NSRect> {
    let Some(marker) = MainThreadMarker::new() else {
        return Vec::new();
    };
    NSScreen::screens(marker)
        .iter()
        .map(|screen| screen.frame())
        .collect()
}

pub fn place(window: &WebviewWindow, frame: NSRect) -> Result<(), String> {
    let overlay = native(window).ok_or("missing NSWindow")?;
    overlay.setCollectionBehavior(
        Behavior::CanJoinAllSpaces
            | Behavior::Stationary
            | Behavior::IgnoresCycle
            | Behavior::FullScreenAuxiliary,
    );
    overlay.setExcludedFromWindowsMenu(true);
    overlay.setHidesOnDeactivate(false);
    overlay.setLevel(NSStatusWindowLevel + 1);
    if overlay.frame() != frame {
        overlay.setFrame_display(frame, true);
    }
    Ok(())
}
