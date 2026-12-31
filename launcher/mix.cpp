// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 MixShell contributors (https://github.com/spyernet/mixshell)
// Portable single-command launcher for the MixShell graphics stack (Wayland + Hyprland + MixShell).

#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>

#include <unistd.h>

namespace fs = std::filesystem;

namespace {

constexpr const char* kMixVersion = "1.0.0";

fs::path resolveBundleDir() {
    char buf[4096];
    const ssize_t len = ::readlink("/proc/self/exe", buf, sizeof(buf) - 1);
    if (len > 0) {
        buf[len] = '\0';
        return fs::path(buf).parent_path();
    }
    return fs::current_path();
}

void prependEnvPath(const char* name, const fs::path& dir) {
    if (!fs::is_directory(dir))
        return;
    const char* current = std::getenv(name);
    std::string value = dir.string();
    if (current && current[0] != '\0') {
        value.push_back(':');
        value.append(current);
    }
    ::setenv(name, value.c_str(), 1);
}

void setEnvIfUnset(const char* name, const char* value) {
    const char* current = std::getenv(name);
    if (!current || current[0] == '\0')
        ::setenv(name, value, 1);
}

bool fileExistsInPath(const std::string& exe) {
    const char* pathEnv = std::getenv("PATH");
    if (!pathEnv)
        return false;
    std::string_view sv(pathEnv);
    size_t start = 0;
    while (start <= sv.size()) {
        size_t end = sv.find(':', start);
        if (end == std::string_view::npos)
            end = sv.size();
        fs::path candidate = fs::path(sv.substr(start, end - start)) / exe;
        if (::access(candidate.c_str(), X_OK) == 0)
            return true;
        if (end == sv.size())
            break;
        start = end + 1;
    }
    return false;
}

void printHelp() {
    std::cout
        << "mix " << kMixVersion << " - portable MixShell + Wayland + Hyprland launcher\n\n"
        << "Usage:\n"
        << "  mix                    Start Hyprland with MixShell (default)\n"
        << "  mix --shell-only       Start MixShell only inside the current Wayland session\n"
        << "  mix --config <file>    Use a custom Hyprland configuration file\n"
        << "  mix --version          Print version and exit\n"
        << "  mix --help             Show this help message\n";
}

} // namespace

int main(int argc, char* argv[]) {
    bool shellOnly = false;
    std::string configOverride;
    std::vector<std::string> extraArgs;

    for (int i = 1; i < argc; ++i) {
        std::string_view arg(argv[i]);
        if (arg == "--help" || arg == "-h") {
            printHelp();
            return 0;
        }
        if (arg == "--version" || arg == "-v") {
            std::cout << "mix " << kMixVersion << "\n";
            return 0;
        }
        if (arg == "--shell-only") {
            shellOnly = true;
            continue;
        }
        if (arg == "--config" || arg == "-c") {
            if (i + 1 >= argc) {
                std::cerr << "mix: missing argument for " << arg << "\n";
                return 2;
            }
            configOverride = argv[++i];
            continue;
        }
        extraArgs.emplace_back(arg);
    }

    const fs::path bundleDir = resolveBundleDir();

    // Wire bundled libraries, QML plugins, and binaries ahead of system defaults.
    prependEnvPath("LD_LIBRARY_PATH", bundleDir / "lib");
    prependEnvPath("QML2_IMPORT_PATH", bundleDir / "qml");
    prependEnvPath("QML_IMPORT_PATH", bundleDir / "qml");
    prependEnvPath("PATH", bundleDir / "bin");
    prependEnvPath("PATH", bundleDir);

    // Wayland & toolkit defaults tuned for low-latency, high-FPS sessions.
    setEnvIfUnset("XDG_SESSION_TYPE", "wayland");
    setEnvIfUnset("XDG_CURRENT_DESKTOP", "Hyprland");
    setEnvIfUnset("XDG_SESSION_DESKTOP", "Hyprland");
    setEnvIfUnset("QT_QPA_PLATFORM", "wayland;xcb");
    setEnvIfUnset("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
    setEnvIfUnset("GDK_BACKEND", "wayland,x11,*");
    setEnvIfUnset("MOZ_ENABLE_WAYLAND", "1");
    setEnvIfUnset("ELECTRON_OZONE_PLATFORM_HINT", "auto");

    const fs::path shellShareDir = bundleDir / "share" / "mixshell";
    const fs::path shellDir = fs::is_directory(shellShareDir) ? shellShareDir : bundleDir;

    if (shellOnly) {
        std::string hostExe;
        const fs::path bundledHost = bundleDir / "bin" / "mizenhost";
        const char* homeEnv = std::getenv("HOME");
        const fs::path homeHost = homeEnv ? fs::path(homeEnv) / ".local" / "bin" / "mizenhost" : fs::path();
        if (::access(bundledHost.c_str(), X_OK) == 0)
            hostExe = bundledHost.string();
        else if (!homeHost.empty() && ::access(homeHost.c_str(), X_OK) == 0)
            hostExe = homeHost.string();
        else if (fileExistsInPath("mizenhost"))
            hostExe = "mizenhost";

        if (hostExe.empty()) {
            std::cerr << "mix: mizenhost is not bundled, in ~/.local/bin, or in PATH.\n";
            return 1;
        }

        // Ensure mizencore daemon is started before launching mizenhost.
        const fs::path bundledCore = bundleDir / "bin" / "mizencore";
        const fs::path homeCore = homeEnv ? fs::path(homeEnv) / ".local" / "bin" / "mizencore" : fs::path();
        std::string coreExe;
        if (::access(bundledCore.c_str(), X_OK) == 0)
            coreExe = bundledCore.string();
        else if (!homeCore.empty() && ::access(homeCore.c_str(), X_OK) == 0)
            coreExe = homeCore.string();
        else if (fileExistsInPath("mizencore"))
            coreExe = "mizencore";
        if (!coreExe.empty()) {
            ::setenv("MIZENCORE_BIN", coreExe.c_str(), 0);
        }

        std::vector<char*> execArgs;
        execArgs.push_back(const_cast<char*>(hostExe.c_str()));
        execArgs.push_back(const_cast<char*>("-p"));
        execArgs.push_back(const_cast<char*>(shellDir.c_str()));
        for (auto& a : extraArgs)
            execArgs.push_back(a.data());
        execArgs.push_back(nullptr);
        ::execvp(execArgs[0], execArgs.data());
        std::cerr << "mix: failed to exec " << hostExe << ": " << std::strerror(errno) << "\n";
        return 127;
    }

    // Locate bundled Hyprland first, then fall back to PATH.
    std::string hyprExe;
    const fs::path bundledHypr = bundleDir / "bin" / "Hyprland";
    if (::access(bundledHypr.c_str(), X_OK) == 0)
        hyprExe = bundledHypr.string();
    else if (fileExistsInPath("Hyprland"))
        hyprExe = "Hyprland";
    else if (fileExistsInPath("hyprland"))
        hyprExe = "hyprland";

    if (hyprExe.empty()) {
        std::cerr << "mix: Hyprland binary not found in " << (bundleDir / "bin").string()
                  << " or PATH.\n"
                  << "     Install Hyprland (or finish building vendored third_party/hyprland)\n"
                  << "     or run 'mix --shell-only' inside an existing Wayland session.\n";
        return 1;
    }

    std::string configPath = configOverride;
    if (configPath.empty()) {
        const fs::path bundledConfig = bundleDir / "config" / "mix-hyprland.conf";
        if (fs::is_regular_file(bundledConfig))
            configPath = bundledConfig.string();
    }

    // Expose bundle shell path so mix-hyprland.conf can launch MixShell directly.
    ::setenv("MIX_SHELL_DIR", shellDir.c_str(), 1);
    ::setenv("MIX_BUNDLE_DIR", bundleDir.c_str(), 1);

    std::vector<char*> execArgs;
    execArgs.push_back(const_cast<char*>(hyprExe.c_str()));
    if (!configPath.empty()) {
        execArgs.push_back(const_cast<char*>("--config"));
        execArgs.push_back(const_cast<char*>(configPath.c_str()));
    }
    for (auto& a : extraArgs)
        execArgs.push_back(a.data());
    execArgs.push_back(nullptr);

    ::execvp(execArgs[0], execArgs.data());
    std::cerr << "mix: failed to exec " << hyprExe << ": " << std::strerror(errno) << "\n";
    return 127;
}
