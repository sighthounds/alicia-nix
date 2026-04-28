# alicia-nix

Linux packaging for [Story of Alicia](https://storyofalicia.com) using Nix.

Story of Alicia is a private server revival of the horse racing MMO *Alicia* (originally by ntreev). The launcher is alicia-manager, a Tauri-based alternative client made by Chrommd that lets you connect to any server by IP and port. The default server port is `10030`. The Story of Alicia production server is at `5.75.155.237:10030`, but you can point it at any custom server.

The launcher is not yet public. DM Chrommd or Sighthound on Discord for a copy.

## Quick start

This is the fastest way to get Alicia running on any Linux distro. You don't need NixOS or any Nix experience.

### 1. Install Nix

Open a terminal and run:

```bash
sh <(curl -L https://nixos.org/nix/install) --daemon
```

When it finishes, log out and log back in. Then run this to enable flakes:

```bash
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

You can verify it worked by running `nix --version`.

### 2. Install your GPU drivers

The game needs Vulkan and 32-bit graphics support. Pick your distro and GPU:

<details>
<summary>Arch / Manjaro</summary>

```bash
# AMD
sudo pacman -S vulkan-radeon lib32-vulkan-radeon lib32-mesa lib32-pipewire

# NVIDIA
sudo pacman -S nvidia nvidia-utils lib32-nvidia-utils lib32-pipewire

# Intel
sudo pacman -S vulkan-intel lib32-vulkan-intel lib32-mesa lib32-pipewire
```
</details>

<details>
<summary>Ubuntu / Debian</summary>

```bash
sudo dpkg --add-architecture i386 && sudo apt update

# AMD / Intel
sudo apt install mesa-vulkan-drivers mesa-vulkan-drivers:i386 libpipewire-0.3-0:i386

# NVIDIA: install the proprietary driver from your distro's repo first, then:
sudo apt install libnvidia-gl-550:i386  # replace 550 with your driver version
```
</details>

<details>
<summary>Fedora</summary>

```bash
# AMD / Intel
sudo dnf install vulkan-loader vulkan-loader.i686 mesa-dri-drivers.i686 pipewire-libs.i686

# NVIDIA: enable RPM Fusion first, then:
sudo dnf install akmod-nvidia xorg-x11-drv-nvidia-libs.i686
```
</details>

<details>
<summary>NixOS</summary>

Add to your configuration:

```nix
hardware.graphics.enable = true;
hardware.graphics.enable32Bit = true;
services.pipewire.alsa.support32Bit = true;
```
</details>

### 3. Add the launcher

The launcher AppImage can't be redistributed here. Once you get a copy from Chrommd or Sighthound, open a terminal in the folder where you downloaded it and run:

```bash
nix-store --add-fixed sha256 alicia-manager_1.0.0_amd64.AppImage
```

### 4. Play

```bash
nix run github:sighthounds/alicia-nix
```

That's it. Everything else (Wine, DXVK, libraries, etc.) is handled automatically.

If you want it installed permanently so it shows up in your app launcher:

```bash
nix profile install github:sighthounds/alicia-nix
```

## How it works

Alicia is a 32-bit Windows game. Running it on Linux requires Wine (translates Windows API calls), DXVK (translates the game's Direct3D 9 rendering to Vulkan), and a bunch of 32-bit libraries the game and launcher expect at runtime.

Normally you'd set all of this up manually through Bottles or Lutris: Wine prefix, DLL overrides, environment variables, etc. This flake handles that declaratively through Nix.

Under the hood:

- **[buildFHSEnv](https://nixos.org/manual/nixpkgs/stable/#sec-fhs-environments)** creates a fake traditional Linux filesystem. Wine and the Tauri launcher expect libraries in paths like `/usr/lib`, which Nix doesn't have. buildFHSEnv fakes it inside a sandbox.
- **[Wine Staging](https://wiki.winehq.org/Wine-Staging)** (Wow64 build) runs the 32-bit game on 64-bit Linux. fsync and esync are enabled for faster synchronization.
- **[DXVK](https://github.com/doitsujin/dxvk)** translates Direct3D 9 to Vulkan, much faster than Wine's built-in wined3d. Async shader compilation is enabled to prevent stutter on first launch.
- **[MangoHud](https://github.com/flightlessmango/MangoHud)** is an FPS overlay, loaded but hidden by default. Press `` ` `` (grave key) to toggle it.
- **NVIDIA detection**: if `/proc/driver/nvidia` exists at launch, NVIDIA-specific GL variables are set automatically. On AMD/Intel this is skipped.
- **XWayland**: Wine's Wayland driver is still unreliable, so the wrapper forces XWayland. DXVK renders through Vulkan regardless.

The DXVK config is tuned for Alicia's RenderWare engine: low frame latency, triple buffering, strict float emulation, and mailbox present mode.

## FPS patch (optional)

There's an FPS unlock patch that removes the game's frame rate cap. **This is completely optional** and the game works fine without it. You do not need this to play.

If you want it, get the patch binary (Alicia.exe) from Chrommd or Sighthound and add it to the Nix store:

```bash
nix-store --add-fixed sha256 Alicia.exe
```

Then set it in your Home Manager config:

```nix
programs.alicia = {
  enable = true;
  fpsPatch = pkgs.alicia-fps-patch;
};
```

The patch replaces `Alicia-tag10.exe` on every `home-manager switch` and uses `git skip-worktree` to hide the swap from the launcher's integrity check.

## Packages

| Package | Description |
|---------|-------------|
| `alicia-manager` | The launcher, sandboxed with Wine, DXVK, and performance tuning |
| `alicia-runner` | Minimal Wine wrapper for running game executables directly |
| `alicia-fps-patch` | FPS unlock patch (optional, you supply the binary) |

## NixOS / Home Manager integration

If you're already using NixOS with Home Manager or standalone Home Manager, you can integrate this into your flake instead of using `nix run`.

### NixOS with Home Manager

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    alicia-nix = {
      url = "github:sighthounds/alicia-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, alicia-nix, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        { nixpkgs.overlays = [ alicia-nix.overlays.default ]; }
        home-manager.nixosModules.home-manager
        {
          home-manager.users.me = {
            imports = [ alicia-nix.homeManagerModules.default ];
            programs.alicia.enable = true;
          };
        }
      ];
    };
  };
}
```

### Standalone Home Manager (any distro with Nix)

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    alicia-nix = {
      url = "github:sighthounds/alicia-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, alicia-nix, ... }: {
    homeConfigurations.me = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        overlays = [ alicia-nix.overlays.default ];
      };
      modules = [
        alicia-nix.homeManagerModules.default
        { programs.alicia.enable = true; }
      ];
    };
  };
}
```

### Home Manager options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `programs.alicia.enable` | bool | `false` | Install launcher, Wine, and desktop entry |
| `programs.alicia.gamePath` | string | `~/alicia` | Game directory |
| `programs.alicia.fpsPatch` | path \| null | `null` | FPS unlock binary (optional) |

## Updating

Nix pins the version you installed. To get updates after the repo is updated:

```bash
# If you installed with nix profile:
nix profile upgrade --all

# If you use it as a flake input:
nix flake update alicia-nix
# then rebuild as normal
```

If you used `nix run`, just run it again and add `--refresh` to pull the latest:

```bash
nix run github:sighthounds/alicia-nix --refresh
```

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `requireFile` error on build | You haven't added the AppImage to the Nix store yet |
| Launcher crashes on start | Check Vulkan works: run `vulkaninfo` in a terminal |
| Black screen / no rendering | 32-bit GPU drivers are missing |
| No audio | 32-bit PipeWire or ALSA libraries are missing |
| Bad performance | Make sure you have Vulkan drivers, not just OpenGL |
