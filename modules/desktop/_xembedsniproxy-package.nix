# xembedsniproxy built on its own from the plasma-workspace tarball, so we get
# the one binary without the rest of Plasma (its autostart entries, services).
#
# Pinned on purpose: the source below was reviewed at this exact version and
# hash. It does not follow nixpkgs' plasma-workspace; bump it by hand after
# re-reading xembed-sni-proxy/ (and c_ptr.h) in the new tarball.
{
  lib,
  stdenv,
  fetchurl,
  cmake,
  extra-cmake-modules,
  wrapQtAppsHook,
  qtbase,
  kcoreaddons,
  kcrash,
  kdbusaddons,
  kwindowsystem,
  libx11,
  libxtst,
  libxcb,
  xcbutil,
  xcbutilimage,
  xcbutilwm,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "xembedsniproxy";
  version = "6.8.2";

  src = fetchurl {
    url = "mirror://kde/stable/plasma/${finalAttrs.version}/plasma-workspace-${finalAttrs.version}.tar.xz";
    hash = "sha256-Ur7imtusFdDi+NuY5kQNSuBC/Dg0BCPtc2rCAYl3i2Q=";
  };

  # Replace plasma-workspace's top-level CMakeLists with one that only builds
  # xembed-sni-proxy/, and provide the one generated header it includes.
  #
  # Also register each icon over its own D-Bus connection. Upstream sends the
  # RegisterStatusNotifierItem call from the main connection while naming the
  # per-icon one, and Ryoku's watcher (rightly) refuses a registration whose
  # sender does not own the item: "Access denied".
  postPatch = ''
    substituteInPlace xembed-sni-proxy/sniproxy.cpp --replace-fail \
      'QStringLiteral(SNI_WATCHER_PATH), QDBusConnection::sessionBus(), this);' \
      'QStringLiteral(SNI_WATCHER_PATH), m_dbus, this);'

    cat > CMakeLists.txt <<'EOF'
    cmake_minimum_required(VERSION 3.22)
    project(xembedsniproxy VERSION ${finalAttrs.version} LANGUAGES CXX)
    set(CMAKE_CXX_STANDARD 23)
    set(CMAKE_CXX_STANDARD_REQUIRED ON)

    find_package(ECM REQUIRED NO_MODULE)
    set(CMAKE_MODULE_PATH ''${ECM_MODULE_PATH})
    include(KDEInstallDirs)
    include(KDECMakeSettings)
    include(KDECompilerSettings NO_POLICY_SCOPE)
    include(ECMQtDeclareLoggingCategory)
    include(ECMConfiguredInstall)
    include(FeatureSummary)

    find_package(Qt6 REQUIRED COMPONENTS Core DBus Gui)
    find_package(KF6 REQUIRED COMPONENTS CoreAddons Crash DBusAddons WindowSystem)
    find_package(X11 REQUIRED)

    file(WRITE ''${CMAKE_BINARY_DIR}/config-workspace.h
      "#define WORKSPACE_VERSION_STRING \"''${PROJECT_VERSION}\"\n")
    include_directories(''${CMAKE_BINARY_DIR})

    add_subdirectory(xembed-sni-proxy)
    EOF
  '';

  nativeBuildInputs = [
    cmake
    extra-cmake-modules
    wrapQtAppsHook
  ];

  buildInputs = [
    qtbase
    kcoreaddons
    kcrash
    kdbusaddons
    kwindowsystem
    libx11
    libxtst
    libxcb
    xcbutil
    xcbutilimage
    xcbutilwm
  ];

  # Upstream's autostart entry is KDE-only and its unit waits for
  # plasma-core.target; the NixOS module supplies its own user service.
  postInstall = ''
    rm -rf $out/etc/xdg/autostart $out/lib/systemd $out/share/systemd
  '';

  meta = {
    description = "Proxies legacy XEmbed tray icons to StatusNotifierItem";
    homepage = "https://invent.kde.org/plasma/plasma-workspace/-/tree/master/xembed-sni-proxy";
    license = lib.licenses.lgpl21Plus;
    mainProgram = "xembedsniproxy";
    platforms = lib.platforms.linux;
  };
})
