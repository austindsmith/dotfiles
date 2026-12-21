//@ pragma UseQApplication
import Quickshell
import "config"
import "modules/bar"
import "modules/launcher"
import "modules/notifications"
import "modules/osd"
import "modules/picker"

// Entry point. IPC targets (`qs ipc call <target> <fn>`):
//   launcher toggle · picker toggle · session toggle
//   notifications toggle|dnd|clear · osd brightness|volume
ShellRoot {
    Bar {}
    Launcher {
        id: launcher
    }
    Picker {}
    SessionMenu {}
    NotificationPopups {}
    ControlCenter {}
    Osd {}
}
