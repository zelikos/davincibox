# davincibox

This project aims to provide a ready-to-go container with all of the needed dependencies to install and run DaVinci Resolve on Linux, based on information compiled by bluesabre in his [GitHub Gist](https://gist.github.com/bluesabre/8814afece711b0ca49de34c41e50b296). The davincibox container is primarily intended for users of image-based systems such as Fedora Atomic Desktops, GNOME OS, KDE Linux, and similar, but it can be used on any Linux-based OS that distrobox is available on.

**See the [davincibox wiki](https://codeberg.org/zelikos/davincibox/wiki/Home) for more information about OS support, installation methods, troubleshooting steps and more.**

## NOTICE

**The legacy `setup.sh` script in this repository is being replaced by a new [`davincibox-cli` utility](https://codeberg.org/zelikos/davincibox-cli).** The `setup.sh` script will remain here for backwards compatibility purposes, but development priority is shifting to `davincibox-cli`. Installation and usage information can be found in the [`davincibox-cli` README](https://codeberg.org/zelikos/davincibox-cli/src/branch/main/README.md).

The instructions down below for `setup.sh` will remain for the foreseeable future for archival purposes.


## Disclaimers

This project and its maintainer are **not** affiliated nor associated with BlackMagicDesign.

### DaVinci Resolve Studio

davincibox has had limited testing with DaVinci Resolve Studio. Use at your own risk. See [#26](https://github.com/zelikos/davincibox/issues/26)

### Codecs

DaVinci Resolve on Linux, especially the free version, has [limited codec support](https://documents.blackmagicdesign.com/SupportNotes/DaVinci_Resolve_19_Supported_Codec_List.pdf?_v=1723705210000). Unless you can show that certain codecs are available when using DaVinci Resolve outside of davincibox, but not when using davincibox, **do not** report issues about missing codecs here.

## Requirements

You will need [Podman](https://podman.io/), as well as [`distrobox`](https://github.com/89luca89/distrobox). Also, make sure you have `crun` installed as the container runtime. Some distros, such as Linux Mint, default to `runc` instead, which causes issues.

You will also need the latest release of DaVinci Resolve from [Blackmagic's website](https://www.blackmagicdesign.com/products/davinciresolve).

Your user in the host system may need to be a member of the groups 'render' and 'video'. You can add these with `usermod -aG render,video USERNAME` in the console of the host system.

For GPU-specific information, see the [wiki](https://codeberg.org/zelikos/davincibox/wiki/GPU-Support-%26-Requirements):

- [AMD](https://codeberg.org/zelikos/davincibox/wiki/AMD)
- [Intel](https://codeberg.org/zelikos/davincibox/wiki/Intel)
- [NVIDIA](https://codeberg.org/zelikos/davincibox/wiki/NVIDIA)

## Basic Setup (old)

First, download DaVinci Resolve from Blackmagic's website, as well as the [`setup.sh` script](https://codeberg.org/zelikos/davincibox/raw/branch/main/setup.sh) from this repository. Extract the .zip folder from the DaVinci Resolve download. It is also recommended to move `setup.sh` into the extracted folder to simplify the following installation steps.

Then, open your terminal app to the folder extracted above. On GNOME, the default is Console or Terminal. On KDE Plasma, it is Konsole. GNOME and KDE both provide a "Open in Terminal" or similarly-named option in the context menus of their respective file managers as well.

Or, you can navigate to the folder manually:

```
cd /path/to/DaVinci/installer/folder
```

Then:

```
chmod +x setup.sh
./setup.sh DaVinci_Resolve_versionnumber_Linux.run
```

For more installation methods, see [the wiki](https://codeberg.org/zelikos/davincibox/wiki/Setup-Methods).

## Upgrading (old)

**For new releases of DaVinci Resolve:**

Resolve's download button in the "New update" popup [does not work](https://codeberg.org/zelikos/davincibox/issues/213), so you will have to download the new version from Blackmagic's website if you want to update, then perform the upgrade steps further down this page.

For davincibox itself, you'll usually only need to update the packages in the container (i.e. driver updates), not the container image itself. In this case, simply run `sudo dnf update` in davincibox:

```
distrobox enter davincibox -- sudo dnf update
```

Otherwise, a full upgrade requires re-creating the davincibox container with the newest version of the image. This should only be needed if there has been a new GitHub release for davincibox, as this may include changes to the `setup-davinci` or `add-davinci-launcher` scripts. **When reporting issues, a full upgrade should be performed first**.

### Upgrade with `setup.sh`

Run `setup.sh upgrade`, then follow the initial installation steps.

### Manually upgrade

First, run `podman image pull ghcr.io/zelikos/davincibox:latest`

Then, follow the Uninstallation section below, and, finally, go through manual setup again.

## Uninstallation (old)

Run `./setup.sh remove`, or

```
# If you are upgrading, you can avoid this line
distrobox enter davincibox -- add-davinci-launcher remove

distrobox stop davincibox
distrobox rm davincibox
```

## Troubleshooting

See the [Troubleshooting](https://codeberg.org/zelikos/davincibox/wiki/Troubleshooting) section of the wiki.

Alternatively, for AMD/Intel (Mesa) GPUs, set `DRI_PRIME` to the value from `list-gpus` for the GPU you want (not the `Default: yes` one), and `run-davinci` will exec Resolve directly instead of letting switcherooctl choose. From a shell, `export DRI_PRIME=pci-0000_01_00_0`; in a launcher's `Exec=` line, prefix with `env` (a bare assignment won't work):

`Exec=env DRI_PRIME=pci-0000_01_00_0 distrobox enter -n davincibox -- /usr/bin/run-davinci`

NVIDIA uses switcheroo-control's own offload variables rather than `DRI_PRIME`, so on NVIDIA stick with the `switcherooctl launch -g #` method above.

## Credits

Sean Davis, AKA [bluesabre](https://github.com/bluesabre)
- For putting together [this Gist](https://gist.github.com/bluesabre/8814afece711b0ca49de34c41e50b296); davincibox's Containerfile and setup scripts were heavily based on that information

[Jorge Castro](https://github.com/castrojo) and [Universal Blue](https://github.com/ublue-os)
- Jorge's blog post about [declaring distroboxes](https://www.ypsidanger.com/declaring-your-own-personal-distroboxes/) planted the seed for davincibox to become a thing
- Pretty much everything on the GitHub CI part of this was originally based on [uBlue's Boxkit](https://github.com/ublue-os/boxkit)
