import Quickshell
import Quickshell.Wayland

WlSessionLock {
    id: lock
    locked: LockContext.locked

    LockSurface {}
}
