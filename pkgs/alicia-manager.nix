{ appimageTools
, buildFHSEnv
, lib
, requireFile
, writeShellScript

, webkitgtk_4_1
, gtk3
, glib-networking
, openssl
, libsoup_3
, gst_all_1

, mesa
, libgbm
, libdrm
, libxkbcommon
, libGL
, libglvnd
, vulkan-loader
, egl-wayland

, zlib
, fribidi
, gmp
, gnutls
, nettle
, p11-kit
, harfbuzz
, fontconfig
, freetype
, expat
, pango
, cairo
, gdk-pixbuf
, glib
, icu
, libjpeg
, libpng
, libtiff
, libwebp
, libxml2
, libxslt
, sqlite
, brotli
, libgpg-error
, e2fsprogs
, stdenv

, dbus
, nss
, nspr
, at-spi2-atk
, alsa-lib
, cups
, xdg-utils

, libx11
, libxcomposite
, libxdamage
, libxext
, libxfixes
, libxrandr
, libxcb

, wineWow64Packages
, winetricks
, mangohud
}:

let
  pname = "alicia-manager";
  version = "1.0.0";

  src = requireFile {
    name = "${pname}_${version}_amd64.AppImage";
    hash = "sha256-yuvRz7wVix3crCA9IF5wbRYTrrx0mKiLV0knPh76XhU=";
    message = ''
      The alicia-manager AppImage is not yet publicly released.
      DM Chrommd or Sighthound on Discord for a copy, then add it to the nix store:

        nix-store --add-fixed sha256 alicia-manager_${version}_amd64.AppImage
    '';
  };

  appimageContents = appimageTools.extract { inherit pname version src; };

in buildFHSEnv {
  inherit pname version;

  targetPkgs = pkgs: [
    # Tauri / WebKitGTK
    webkitgtk_4_1
    gtk3
    glib-networking
    openssl
    libsoup_3
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good

    # Graphics
    mesa
    libgbm
    libdrm
    libxkbcommon
    libGL
    libglvnd
    vulkan-loader
    egl-wayland

    # Runtime libs (discovered via ldd on the AppImage)
    zlib
    fribidi
    gmp
    gnutls
    nettle
    p11-kit
    harfbuzz
    fontconfig
    freetype
    expat
    pango
    cairo
    gdk-pixbuf
    glib
    icu
    libjpeg
    libpng
    libtiff
    libwebp
    libxml2
    libxslt
    sqlite
    brotli
    libgpg-error
    e2fsprogs
    stdenv.cc.cc.lib

    # System
    dbus
    nss
    nspr
    at-spi2-atk
    alsa-lib
    cups
    xdg-utils

    # X11 / XWayland
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxcb

    # Wine
    wineWow64Packages.staging
    winetricks
    mangohud
  ];

  runScript = writeShellScript "alicia-manager-wrapper" ''
    CACHE_DIR="''${XDG_CACHE_HOME:-$HOME/.cache}"

    # Tauri's WebKitGTK crashes with GBM EGL on some GPU/compositor combos
    export WEBKIT_DISABLE_DMABUF_RENDERER=1

    # Wine's native Wayland driver is still broken, force XWayland
    unset WAYLAND_DISPLAY

    # Wine
    export WINEPREFIX="''${WINEPREFIX:-$HOME/.local/share/alicia/wineprefix}"
    export WINEFSYNC=1
    export WINEESYNC=1
    export WINE_LARGE_ADDRESS_AWARE=1
    export WINEDEBUG=-all
    export STAGING_SHARED_MEMORY=1
    export STAGING_WRITECOPY=1
    export WINEDLLOVERRIDES="d3d9=n,b"

    # DXVK: async shaders, state caching, uncapped framerate
    export DXVK_ASYNC=1
    export DXVK_STATE_CACHE=1
    export DXVK_STATE_CACHE_PATH="$CACHE_DIR/dxvk"
    export DXVK_FRAME_RATE=0

    # GPU-specific optimizations
    if [ -e /proc/driver/nvidia ]; then
      export __GLX_VENDOR_LIBRARY_NAME=nvidia
      export __GL_THREADED_OPTIMIZATIONS=1
      export __GL_SHADER_DISK_CACHE=1
      export __GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1
    else
      # Mesa (AMD/Intel) shader cache
      export MESA_SHADER_CACHE_DIR="$CACHE_DIR/mesa"
    fi

    # MangoHud: hidden by default, toggle with grave key
    export MANGOHUD=1
    export MANGOHUD_CONFIG="fps,frame_timing,gpu_temp,gpu_load,gpu_core_clock,cpu_temp,cpu_load,core_load,ram,position=top-left,font_size=18,background_alpha=0.3,toggle_hud=grave,no_display"
    export XDG_DATA_DIRS="${mangohud}/share:''${XDG_DATA_DIRS:-/usr/share}"
    export MANGOHUD_DLSYM=1

    # DXVK config tuned for Alicia's D3D9/RenderWare engine
    mkdir -p "$CACHE_DIR/dxvk"
    cat > "$CACHE_DIR/dxvk/dxvk.conf" <<DXVKCONF
d3d9.maxFrameLatency = 1
d3d9.numBackBuffers = 3
d3d9.floatEmulation = strict
d3d9.allowDiscard = True
dxvk.enableAsync = true
dxvk.numCompilerThreads = 0
dxvk.presentMode = mailbox
dxvk.submitQueue = 1
DXVKCONF
    export DXVK_CONFIG_FILE="$CACHE_DIR/dxvk/dxvk.conf"

    export PATH="${wineWow64Packages.staging}/bin:${winetricks}/bin:$PATH"

    exec "${appimageContents}/AppRun" "$@"
  '';

  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/alicia-manager.desktop \
      $out/share/applications/alicia-manager.desktop
    substituteInPlace $out/share/applications/alicia-manager.desktop \
      --replace-fail "Exec=alicia-manager" "Exec=${pname}"
    cp -r ${appimageContents}/usr/share/icons $out/share/icons
  '';

  meta = with lib; {
    description = "Story of Alicia game manager and launcher";
    homepage = "https://storyofalicia.com";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alicia-manager";
  };
}
