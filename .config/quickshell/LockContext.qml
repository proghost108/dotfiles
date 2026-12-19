pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

Singleton {
    id: root

    property bool locked: false
    property bool authenticating: false
    property string errorText: ""
    property int failCount: 0
    property string _pendingPassword: ""

    signal authFailed()
    signal unlockSuccess()

    function lock() {
        if (locked) return;
        errorText = "";
        failCount = 0;
        authenticating = false;
        _pendingPassword = "";
        if (pam.active) pam.abort();
        locked = true;
    }

    function submitPassword(pw) {
        if (!pw || pw.length === 0 || authenticating) return;
        errorText = "";
        authenticating = true;

        if (pam.active) {
            if (pam.responseRequired) {
                pam.respond(pw);
            } else {
                _pendingPassword = pw;
            }
        } else {
            _pendingPassword = pw;
            if (!pam.start()) {
                authenticating = false;
                _pendingPassword = "";
                errorText = "Unable to start authentication";
                failCount += 1;
                authFailed();
            }
        }
    }

    PamContext {
        id: pam
        config: "login"

        onResponseRequiredChanged: {
            if (pam.responseRequired && root._pendingPassword !== "") {
                const pw = root._pendingPassword;
                root._pendingPassword = "";
                pam.respond(pw);
            }
        }

        onError: err => {
            root.authenticating = false;
            root._pendingPassword = "";
            root.errorText = "Auth error";
            root.failCount += 1;
            root.authFailed();
        }

        onCompleted: result => {
            root.authenticating = false;
            root._pendingPassword = "";
            if (result === PamResult.Success) {
                root.errorText = "";
                root.failCount = 0;
                root.unlockSuccess();
                root.locked = false;
            } else {
                root.errorText = (result === PamResult.MaxTries)
                    ? "Too many attempts"
                    : "Incorrect password";
                root.failCount += 1;
                root.authFailed();
            }
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }

        function isLocked(): bool {
            return root.locked;
        }
    }
}
