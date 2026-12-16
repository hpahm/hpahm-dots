import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Scope {
    id: scope

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.dotfilesSyncOpen

        WlrLayershell.namespace: "quickshell:dotfilesSync"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.dotfilesSyncOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors.fill: parent

        Connections {
            target: GlobalStates
            function onDotfilesSyncOpenChanged() {
                if (GlobalStates.dotfilesSyncOpen) {
                    GlobalFocusGrab.addDismissable(panelWindow);
                    DotfilesSync.checkStatus();
                } else {
                    GlobalFocusGrab.dismiss();
                }
            }
        }

        Column {
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: Appearance.sizes.screenRounding + 20
            }
            spacing: 16

            // Header
            Row {
                spacing: 12
                StyledText {
                    text: Translation.tr("Dotfiles Sync")
                    font.pixelSize: Appearance.font.pixelSize.title
                    font.bold: true
                    color: Appearance.m3colors.m3onSurface
                }
                StyledText {
                    text: Translation.tr("Git-based Configuration Management")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3primary
                }
            }

            // Status Card
            ResourceSection {
                id: statusSection
                title: Translation.tr("Repository Status")
                icon: "folder_git"

                Column {
                    spacing: 12

                    // Repo path
                    RowLayout {
                        StyledText { text: Translation.tr("Path:"); font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
                        StyledText { text: DotfilesSync.repoPath; font.pixelSize: Appearance.font.pixelSize.normal; font.family: Appearance.font.family.monospace; color: Appearance.m3colors.m3onSurface; wrapMode: Text.Wrap; Layout.fillWidth: true }
                    }

                    // Method
                    RowLayout {
                        StyledText { text: Translation.tr("Method:"); font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
                        StyledText { text: DotfilesSync.method; font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3primary; Layout.preferredWidth: 100 }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Change"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                // Cycle methods
                                const methods = ["stow", "chezmoi", "git-bare", "symlink"];
                                const idx = methods.indexOf(DotfilesSync.method);
                                DotfilesSync.method = methods[(idx + 1) % methods.length];
                            }
                        }
                    }

                    // Status
                    RowLayout {
                        StyledText { text: Translation.tr("Status:"); font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            color: DotfilesSync.status === "error" ? "#FF5252" :
                                   DotfilesSync.status === "checking" || DotfilesSync.status === "syncing" ? "#FFAB00" :
                                   DotfilesSync.status === "committing" || DotfilesSync.status === "pushing" ? "#2979FF" :
                                   "#00C853"
                        }
                        StyledText { text: DotfilesSync.status; font.pixelSize: Appearance.font.pixelSize.normal; font.bold: true; color: Appearance.m3colors.m3onSurface }
                    }

                    // Ahead/Behind
                    RowLayout {
                        StyledText { text: Translation.tr("Ahead/Behind:"); font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
                        StyledText { text: DotfilesSync.aheadCount + " ↑ / " + DotfilesSync.behindCount + " ↓"; font.pixelSize: Appearance.font.pixelSize.normal; color: DotfilesSync.aheadCount > 0 ? "#2979FF" : DotfilesSync.behindCount > 0 ? "#FFAB00" : "#00C853"; font.bold: true }
                    }

                    // Uncommitted changes
                    RowLayout {
                        StyledText { text: Translation.tr("Uncommitted:"); font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
                        StyledText { text: DotfilesSync.hasUncommittedChanges ? Translation.tr("Yes (" + DotfilesSync.uncommittedFiles.length + " files)") : Translation.tr("No"); font.pixelSize: Appearance.font.pixelSize.normal; color: DotfilesSync.hasUncommittedChanges ? "#FFAB00" : "#00C853" }
                    }

                    // Actions
                    RowLayout {
                        RippleButton {
                            enabled: DotfilesSync.behindCount > 0
                            contentItem: StyledText { text: Translation.tr("Pull (" + DotfilesSync.behindCount + ")"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: DotfilesSync.pull()
                        }
                        RippleButton {
                            enabled: DotfilesSync.hasUncommittedChanges
                            contentItem: StyledText { text: Translation.tr("Commit"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: DotfilesSync.commitAll("Manual commit: " + new Date().toISOString())
                        }
                        RippleButton {
                            enabled: DotfilesSync.aheadCount > 0
                            contentItem: StyledText { text: Translation.tr("Push (" + DotfilesSync.aheadCount + ")"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: DotfilesSync.push()
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Sync All"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: DotfilesSync.sync()
                        }
                    }

                    // Error display
                    Item {
                        visible: DotfilesSync.lastError !== ""
                        StyledText {
                            text: "⚠ " + DotfilesSync.lastError
                            color: "#FF5252"
                            font.pixelSize: Appearance.font.pixelSize.small
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            // Tracked Files
            ResourceSection {
                id: filesSection
                title: Translation.tr("Tracked Files (" + DotfilesSync.trackedFiles.length + ")")
                icon: "description"

                Column {
                    spacing: 4
                    Repeater {
                        model: DotfilesSync.trackedFiles.slice(0, 20)
                        delegate: FileRow {
                            file: modelData
                            onAdd: DotfilesSync.addFile(modelData)
                        }
                    }
                    Item {
                        visible: DotfilesSync.trackedFiles.length > 20
                        StyledText { text: Translation.tr("... and ") + (DotfilesSync.trackedFiles.length - 20) + Translation.tr(" more files"); color: Appearance.m3colors.m3onSurfaceVariant; font.pixelSize: Appearance.font.pixelSize.small }
                    }
                }
            }

            // Uncommitted Files
            ResourceSection {
                id: uncommittedSection
                title: Translation.tr("Uncommitted Changes (" + DotfilesSync.uncommittedFiles.length + ")")
                icon: "edit"
                visible: DotfilesSync.uncommittedFiles.length > 0

                Column {
                    spacing: 4
                    Repeater {
                        model: DotfilesSync.uncommittedFiles
                        delegate: UncommittedRow {
                            file: modelData
                        }
                    }
                }
            }

            // Profiles
            ResourceSection {
                id: profilesSection
                title: Translation.tr("Profiles")
                icon: "account_tree"

                Column {
                    spacing: 8
                    Repeater {
                        model: DotfilesSync.profiles
                        delegate: ProfileRow {
                            profile: modelData
                            onApply: DotfilesSync.applyProfile(modelData.name)
                        }
                    }
                    Item {
                        visible: DotfilesSync.profiles.length === 0
                        StyledText { text: Translation.tr("No profiles found (create branches for different machines)"); color: Appearance.m3colors.m3onSurfaceVariant; font.pixelSize: Appearance.font.pixelSize.small }
                    }
                }
            }

            // Settings
            ResourceSection {
                id: settingsSection
                title: Translation.tr("Settings")
                icon: "settings"

                Column {
                    spacing: 12

                    ConfigSwitch {
                        text: Translation.tr("Auto-commit changes")
                        checked: DotfilesSync.autoCommit
                        onCheckedChanged: DotfilesSync.autoCommit = checked
                    }

                    ConfigSpinBox {
                        text: Translation.tr("Auto-commit interval (seconds)")
                        value: DotfilesSync.autoCommitInterval
                        from: 60
                        to: 3600
                        stepSize: 60
                        onValueChanged: DotfilesSync.autoCommitInterval = value
                    }

                    ConfigSwitch {
                        text: Translation.tr("Auto-push after commit")
                        checked: DotfilesSync.autoPush
                        onCheckedChanged: DotfilesSync.autoPush = checked
                    }

                    ConfigSwitch {
                        text: Translation.tr("Encrypt secrets")
                        checked: DotfilesSync.useSecrets
                        onCheckedChanged: DotfilesSync.useSecrets = checked
                    }

                    MaterialTextField {
                        placeholderText: Translation.tr("Secrets file name")
                        text: DotfilesSync.secretsFile
                        onTextChanged: DotfilesSync.secretsFile = text
                    }
                }
            }

            // Add file button
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                RippleButtonWithIcon {
                    materialIcon: "add"
                    mainText: Translation.tr("Add File to Repo")
                    onClicked: {
                        // Would open file picker
                        console.log("Add file to dotfiles repo");
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "dotfilesSync"

        function toggle() {
            GlobalStates.dotfilesSyncOpen = !GlobalStates.dotfilesSyncOpen;
        }
    }

    GlobalShortcut {
        name: "dotfilesSyncToggle"
        description: "Toggle dotfiles sync"

        onPressed: GlobalStates.dotfilesSyncOpen = !GlobalStates.dotfilesSyncOpen;
    }
}

// Components
Component {
    id: ResourceSection
    property string title: ""
    property string icon: ""
    property bool visible: true

    Column {
        visible: ResourceSection.visible
        spacing: 12
        width: 500

        Rectangle { width: parent.width; height: 1; color: Appearance.m3colors.m3outlineVariant }

        Row {
            spacing: 8
            MaterialSymbol { text: ResourceSection.icon; color: Appearance.m3colors.m3primary }
            StyledText { text: ResourceSection.title; font.pixelSize: Appearance.font.pixelSize.large; font.bold: true; color: Appearance.m3colors.m3onSurface }
        }

        Column {
            Layout.fillWidth: true
            children: ResourceSection.children
        }
    }
}

Component {
    id: FileRow
    property string file: ""
    signal add

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "insert_drive_file"; color: Appearance.m3colors.m3primary }
        StyledText { text: FileRow.file; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurface; Layout.fillWidth: true; wrapMode: Text.Wrap }

        RippleButton {
            buttonRadius: Appearance.rounding.full
            implicitWidth: 32
            implicitHeight: 32
            contentItem: MaterialSymbol { text: "cloud_upload"; iconSize: 18; color: Appearance.m3colors.m3primary }
            onClicked: FileRow.add()
        }
    }
}

Component {
    id: UncommittedRow
    property var file: {}

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Rectangle {
            width: 4
            Layout.fillHeight: true
            color: UncommittedRow.file.code[0] === "?" ? "#FFAB00" :
                   UncommittedRow.file.code[0] === "M" ? "#2979FF" :
                   UncommittedRow.file.code[0] === "A" ? "#00C853" :
                   UncommittedRow.file.code[0] === "D" ? "#FF5252" :
                   Appearance.m3colors.m3primary
            radius: 2
        }

        StyledText {
            text: UncommittedRow.file.file
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3onSurface
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }

        StyledText {
            text: UncommittedRow.file.code
            font.pixelSize: Appearance.font.pixelSize.small
            font.family: Appearance.font.family.monospace
            color: Appearance.m3colors.m3onSurfaceVariant
            Layout.preferredWidth: 40
        }
    }
}

Component {
    id: ProfileRow
    property var profile: {}
    signal apply

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: ProfileRow.profile.type === "branch" ? "code_branches" : "folder"; color: Appearance.m3colors.m3primary }
        StyledText { text: ProfileRow.profile.name; font.pixelSize: Appearance.font.pixelSize.normal; font.bold: true; Layout.fillWidth: true }
        StyledText { text: ProfileRow.profile.type; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }

        RippleButton {
            contentItem: StyledText { text: Translation.tr("Apply"); font.pixelSize: Appearance.font.pixelSize.small }
            onClicked: ProfileRow.apply()
        }
    }
}