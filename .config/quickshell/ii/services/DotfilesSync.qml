pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions as CF

Singleton {
    id: root

    property string repoPath: Config.options.dotfilesSync.repoPath ?? CF.FileUtils.expandPath("~/dotfiles")
    property string method: Config.options.dotfilesSync.method ?? "stow" // "stow", "chezmoi", "git-bare", "symlink"
    property bool autoCommit: Config.options.dotfilesSync.autoCommit ?? false
    property int autoCommitInterval: Config.options.dotfilesSync.autoCommitInterval ?? 300 // seconds
    property bool autoPush: Config.options.dotfilesSync.autoPush ?? false
    property string remoteName: Config.options.dotfilesSync.remoteName ?? "origin"
    property string branchName: Config.options.dotfilesSync.branchName ?? "main"
    property list<string> ignoredPatterns: Config.options.dotfilesSync.ignoredPatterns ?? [".git", "*.swp", "*.tmp", "node_modules", ".DS_Store"]
    property bool useSecrets: Config.options.dotfilesSync.useSecrets ?? false
    property string secretsTool: Config.options.dotfilesSync.secretsTool ?? "age" // "age", "sops", "gpg"
    property string secretsFile: Config.options.dotfilesSync.secretsFile ?? ".secrets.age"

    property string status: "idle" // "idle", "checking", "syncing", "committing", "pushing", "error"
    property string lastError: ""
    property var lastSyncTime: null
    property var lastCommitTime: null
    property int aheadCount: 0
    property int behindCount: 0
    property bool hasUncommittedChanges: false
    property list<var> uncommittedFiles: []
    property list<var> trackedFiles: []
    property list<var> profiles: []

    Timer {
        id: autoCommitTimer
        interval: root.autoCommitInterval * 1000
        running: root.autoCommit
        repeat: true
        onTriggered: {
            if (root.hasUncommittedChanges) {
                root.commitAll("Auto-commit: " + new Date().toISOString());
            }
        }
    }

    Timer {
        id: statusTimer
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.checkStatus()
    }

    function checkStatus() {
        root.status = "checking";
        root.lastError = "";

        const repo = root.repoPath;
        if (!CF.FileUtils.exists(repo)) {
            root.status = "error";
            root.lastError = "Repository not found: " + repo;
            return;
        }

        // Git status
        const status = CF.ProcessUtils.runCommand(["git", "-C", repo, "status", "--porcelain=v1", "--branch"]);
        if (status.exitCode !== 0) {
            root.status = "error";
            root.lastError = "Git status failed: " + status.stderr;
            return;
        }

        const lines = status.stdout.trim().split("\n");
        if (lines.length > 0 && lines[0].startsWith("##")) {
            const branchLine = lines[0];
            const aheadMatch = branchLine.match(/ahead (\d+)/);
            const behindMatch = branchLine.match(/behind (\d+)/);
            root.aheadCount = aheadMatch ? parseInt(aheadMatch[1]) : 0;
            root.behindCount = behindMatch ? parseInt(behindMatch[1]) : 0;
        }

        const files = [];
        for (let i = 1; i < lines.length; i++) {
            const line = lines[i];
            if (!line) continue;
            const code = line.slice(0, 2);
            const file = line.slice(3);
            files.push({ code, file });
        }
        root.uncommittedFiles = files;
        root.hasUncommittedChanges = files.length > 0;

        // List tracked dotfiles
        const ls = CF.ProcessUtils.runCommand(["git", "-C", repo, "ls-files"]);
        if (ls.exitCode === 0) {
            root.trackedFiles = ls.stdout.trim().split("\n").filter(f => f);
        }

        // Check profiles (subdirectories or branches)
        const profiles = [];
        try {
            const branches = CF.ProcessUtils.runCommand(["git", "-C", repo, "branch", "-r"]);
            if (branches.exitCode === 0) {
                for (const b of branches.stdout.trim().split("\n")) {
                    const trimmed = b.trim().replace("origin/", "");
                    if (trimmed && !["main", "master", "HEAD"].includes(trimmed)) {
                        profiles.push({ name: trimmed, type: "branch" });
                    }
                }
            }
        } catch (e) {}

        root.profiles = profiles;
        root.status = "idle";
    }

    function commitAll(message) {
        root.status = "committing";
        root.lastError = "";

        const repo = root.repoPath;
        const add = CF.ProcessUtils.runCommand(["git", "-C", repo, "add", "-A"]);
        if (add.exitCode !== 0) {
            root.status = "error";
            root.lastError = "Git add failed: " + add.stderr;
            return;
        }

        const commit = CF.ProcessUtils.runCommand(["git", "-C", repo, "commit", "-m", message]);
        if (commit.exitCode !== 0) {
            if (commit.stderr.includes("nothing to commit")) {
                root.status = "idle";
                return;
            }
            root.status = "error";
            root.lastError = "Git commit failed: " + commit.stderr;
            return;
        }

        root.lastCommitTime = new Date();
        root.hasUncommittedChanges = false;
        root.uncommittedFiles = [];

        if (root.autoPush) {
            root.push();
        } else {
            root.status = "idle";
            root.checkStatus();
        }
    }

    function push() {
        root.status = "pushing";
        const repo = root.repoPath;
        const push = CF.ProcessUtils.runCommand(["git", "-C", repo, "push", root.remoteName, root.branchName]);
        if (push.exitCode !== 0) {
            root.status = "error";
            root.lastError = "Git push failed: " + push.stderr;
            return;
        }
        root.aheadCount = 0;
        root.status = "idle";
        root.checkStatus();
    }

    function pull() {
        root.status = "syncing";
        root.lastError = "";
        const repo = root.repoPath;
        const pull = CF.ProcessUtils.runCommand(["git", "-C", repo, "pull", root.remoteName, root.branchName]);
        if (pull.exitCode !== 0) {
            root.status = "error";
            root.lastError = "Git pull failed: " + pull.stderr;
            return;
        }
        root.behindCount = 0;
        root.lastSyncTime = new Date();
        root.status = "idle";
        root.checkStatus();
    }

    function sync() {
        if (root.behindCount > 0) {
            root.pull();
        }
        if (root.hasUncommittedChanges) {
            root.commitAll("Sync: " + new Date().toISOString());
        } else if (root.aheadCount > 0) {
            root.push();
        }
    }

    function applyProfile(profileName) {
        const repo = root.repoPath;
        const checkout = CF.ProcessUtils.runCommand(["git", "-C", repo, "checkout", profileName]);
        if (checkout.exitCode !== 0) {
            root.lastError = "Checkout failed: " + checkout.stderr;
            return false;
        }
        root.runInstall();
        return true;
    }

    function runInstall() {
        const repo = root.repoPath;
        let result;

        switch (root.method) {
            case "stow":
                // Find stow packages (directories)
                const dirs = CF.ProcessUtils.runCommand(["find", repo, "-maxdepth", "1", "-type", "d", "!", "-path", repo, "!", "-name", ".*"]);
                if (dirs.exitCode === 0) {
                    for (const dir of dirs.stdout.trim().split("\n")) {
                        const pkg = dir.split("/").pop();
                        if (pkg && !root.ignoredPatterns.some(p => pkg.match(p.replace("*", ".*")))) {
                            result = CF.ProcessUtils.runCommand(["stow", "-d", repo, "-t", CF.FileUtils.expandPath("~"), "-R", pkg]);
                            if (result.exitCode !== 0) {
                                console.warn("Stow failed for " + pkg + ": " + result.stderr);
                            }
                        }
                    }
                }
                break;

            case "chezmoi":
                result = CF.ProcessUtils.runCommand(["chezmoi", "apply", "--source", repo]);
                if (result.exitCode !== 0) {
                    root.lastError = "Chezmoi apply failed: " + result.stderr;
                }
                break;

            case "git-bare":
                result = CF.ProcessUtils.runCommand(["git", "--git-dir=" + repo + "/.git", "--work-tree=" + CF.FileUtils.expandPath("~"), "checkout", "-f"]);
                if (result.exitCode !== 0) {
                    root.lastError = "Git bare checkout failed: " + result.stderr;
                }
                break;

            case "symlink":
                result = CF.ProcessUtils.runCommand([repo + "/install.sh"]);
                if (result.exitCode !== 0) {
                    root.lastError = "Install script failed: " + result.stderr;
                }
                break;
        }
        root.checkStatus();
    }

    function addFile(sourcePath) {
        const repo = root.repoPath;
        const relPath = CF.FileUtils.relativePath(sourcePath, repo);
        if (!relPath) return false;

        const destPath = repo + "/" + relPath;
        const destDir = destPath.substring(0, destPath.lastIndexOf("/"));

        // Create directory
        CF.ProcessUtils.runCommand(["mkdir", "-p", destDir]);

        // Copy file
        const cp = CF.ProcessUtils.runCommand(["cp", "-L", sourcePath, destPath]);
        if (cp.exitCode !== 0) {
            root.lastError = "Copy failed: " + cp.stderr;
            return false;
        }

        // Git add
        const add = CF.ProcessUtils.runCommand(["git", "-C", repo, "add", relPath]);
        if (add.exitCode !== 0) {
            root.lastError = "Git add failed: " + add.stderr;
            return false;
        }

        root.checkStatus();
        return true;
    }

    function encryptSecrets() {
        if (!root.useSecrets) return;
        const repo = root.repoPath;
        const secretsPath = repo + "/" + root.secretsFile;

        switch (root.secretsTool) {
            case "age":
                // age -r <pubkey> -e <input> > output
                break;
            case "sops":
                // sops -e <input> > output
                break;
            case "gpg":
                // gpg -e -r <key> <input>
                break;
        }
    }

    function decryptSecrets() {
        if (!root.useSecrets) return;
        // Implementation depends on tool
    }

    Component.onCompleted: root.checkStatus()
}