# davincibox

This project aims to provide a ready-to-go container with all of the needed dependencies to install and run DaVinci Resolve on Linux, based on information compiled by bluesabre in his [GitHub Gist](https://gist.github.com/bluesabre/8814afece711b0ca49de34c41e50b296). Davincibox is primarily intended for users of image-based systems such as Fedora Atomic Desktops and similar, but it can be used on any Linux distro that distrobox is available on.

For more information about OS support, see the [wiki page](https://codeberg.org/zelikos/davincibox/wiki/OS-Support).

## Disclaimers

This project and its maintainer are **not** affiliated nor associated with BlackMagicDesign.

### DaVinci Resolve Studio

Davincibox has had limited testing with DaVinci Resolve Studio. Use at your own risk. See [#26](https://github.com/zelikos/davincibox/issues/26)

### Codecs

DaVinci Resolve on Linux, especially the free version, has [limited codec support](https://documents.blackmagicdesign.com/SupportNotes/DaVinci_Resolve_19_Supported_Codec_List.pdf?_v=1723705210000). Unless you can show that certain codecs are available when using DaVinci Resolve outside of davincibox, but not when using davincibox, **do not** report issues about missing codecs here.

## Requirements

You will need [Podman](https://podman.io/), as well as [`distrobox`](https://github.com/89luca89/distrobox). You can also use [Toolbx](https://github.com/containers/toolbox) as an alternative to distrobox, but davincibox's guided setup focuses on distrobox to keep things simpler.

You will also need the latest release of DaVinci Resolve from [Blackmagic's website](https://www.blackmagicdesign.com/products/davinciresolve).

Your user in the host system may need to be a member of the groups 'render' and 'video'. You can add these with `usermod -aG render,video USERNAME` in the console of the host system.

If you're less comfortable in the CLI, I recommend using the `setup.sh` script from this repository to help simplify the setup process, but ultimately use of the CLI is a requirement.

For GPU-specific information, see the [wiki](https://codeberg.org/zelikos/davincibox/wiki/GPU-Support-%26-Requirements):

- [AMD](https://codeberg.org/zelikos/davincibox/wiki/AMD)
- [Intel](https://codeberg.org/zelikos/davincibox/wiki/Intel)
- [NVIDIA](https://codeberg.org/zelikos/davincibox/wiki/NVIDIA)

## Basic Setup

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

## Upgrading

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

## Uninstallation

Run `./setup.sh remove`, or

```
# If you are upgrading, you can avoid this line
distrobox enter davincibox -- add-davinci-launcher remove

distrobox stop davincibox
distrobox rm davincibox
```

## Troubleshooting

### Resolve fails to export media (e.g. "Failed to write the video frame")
DaVinci's internal codecs seem to have some issues at times with some types of source media in combination with some output formats.
To fix this you can either:
- Swap to using another output format (Usually uncompressed formats work okay)
- (Resolve Studio ONLY) Install the FFMpeg encoder plugin, found here: https://github.com/EdvinNilsson/ffmpeg_encoder_plugin , and export using an FFMpeg encoder.

Note that `davincibox` does not currently ship one of the dependancies required by the FFMpeg encoder plugin, but this can be fixed by entering the container and running:  `sudo dnf install libva`

### Resolve Studio crashes on "Checking Licences..."
If you're a user of DaVinci Resolve Studio and have a USB Licence key, some Linux distributions may require you to add a udev rule to enable access to communicate with the USB key from within the container.

An example udev rule is as follows:
```
# Place this file in /etc/udev/rules.d/
# Recommended file name: 90-davinci-usb.rules
# Provides access to USB-based Davinci Resolve licence keys to unprivileged users.

SUBSYSTEM=="usb", ATTR{idVendor}=="096e", MODE="0664", GROUP="plugdev", TAG+="uaccess"
```
Note: The above udev rule will work if the USB dongle is plugged into the machine prior to login by default. If you need to plug / unplug the dongle while in a live login session, you may need to add yourself to the `plugdev` group.

You can do so as follows:
```
grep -E '^plugdev:' /usr/lib/group | sudo tee -a /etc/group
sudo usermod -aG plugdev $USER
```

### Speed Editor not detected over USB

If the host detects the DaVinci Resolve Speed Editor (`1edb:da0e` in `lsusb`)
but Resolve or DaVinci Control Panels Setup cannot connect to it, check the host's
device permissions. The Resolve installer installs udev rules inside davincibox,
but the host's udev service manages the USB and HID device nodes shared with the
container. Rules installed only inside the container do not grant access to them.

From a checkout of this repository, run the following **on the host**, outside
distrobox/toolbox:

```sh
sudo install -D -m 0644 host_files/etc/udev/rules.d/70-davincibox-speed-editor.rules /etc/udev/rules.d/70-davincibox-speed-editor.rules
sudo udevadm control --reload-rules
```

Unplug and reconnect the Speed Editor's USB cable, then reopen Resolve or
DaVinci Control Panels Setup if it does not detect the device automatically.
There is no need to rebuild the container or reinstall Resolve.

The rules grant the active local desktop user read/write access to this device's
USB and HID interfaces via `uaccess` on hosts using systemd-logind. The `70-`
filename is intentional: the tag must be set before `73-seat-late.rules` applies
the access control list. No additional group membership is required.

This addresses USB device access. Bluetooth pairing and firmware update failures
after the device is detected require separate troubleshooting.

To remove these rules, run the following on the host, then unplug and reconnect
the Speed Editor:

```sh
sudo rm /etc/udev/rules.d/70-davincibox-speed-editor.rules
sudo udevadm control --reload-rules
```

### Dual GPU Systems

Davincibox ships with switcheroo-control for handling multi-GPU systems, primarily intended for prioritizing the dedicated GPU over the system's integrated GPU (both in laptops and applicable desktops). If you have a system with multiple dedicated GPUs, however, you may need to tell switcheroo-control which one to use by default.

Enter davincibox with:

`distrobox enter davincibox`

Then, to list the GPUs switcheroo-control detects, run `list-gpus`; this is a wrapper for `switcherooctl list` that includes a needed environment variable for it to work in distrobox.

The output should look something like this:

```
Device: 0
  Name:        Intel Corporation Meteor Lake-P [Intel Arc Graphics]
  Default:     yes
  Environment: DRI_PRIME=pci-0000_00_02_0
```

Use the `Device: #` line to determine the index for the GPU you want switcherooctl to use, then,

`sudo sed -i "s,switcherooctl launch,switcherooctl launch -g #," /usr/bin/run-davinci`

replacing # with the appropriate number determined previously.

## Credits

Sean Davis, AKA [bluesabre](https://github.com/bluesabre)
- For putting together [this Gist](https://gist.github.com/bluesabre/8814afece711b0ca49de34c41e50b296); davincibox's Containerfile and setup scripts were heavily based on that information

[Jorge Castro](https://github.com/castrojo) and [Universal Blue](https://github.com/ublue-os)
- Jorge's blog post about [declaring distroboxes](https://www.ypsidanger.com/declaring-your-own-personal-distroboxes/) planted the seed for davincibox to become a thing
- Pretty much everything on the GitHub CI part of this was originally based on [uBlue's Boxkit](https://github.com/ublue-os/boxkit)
