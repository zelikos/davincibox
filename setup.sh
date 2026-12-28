#!/bin/bash

davincibox_flavor=""
installer_path=""
nvidia_gpu=false
valid_installer=false
DRIVER="Kernel driver in use:"
davincibox_cache_dir="$HOME/.cache/davincibox"

get_gpu_type () {
    if command -v lspci &> /dev/null; then
        GPU_VENDOR=$(lspci -nnk | grep -i -A3 -E "vga|3d|display")
        if [[ $GPU_VENDOR =~ "$DRIVER nvidia" ]]; then
            echo "Nvidia GPU detected."
            nvidia_gpu=true
            davincibox_flavor="davincibox"
        elif [[ $GPU_VENDOR =~ "$DRIVER amdgpu" ]]; then
            cat /etc/os-release | grep -qi "ID=steamos"
            if [[ $? -eq 0 ]]; then
                echo "SteamOS detected. Falling back to davincibox base image."
                echo "rusticl is currently required for AMD GPUs on SteamOS."
                echo "See the wiki for more information: https://codeberg.org/zelikos/davincibox/wiki/AMD"
                nvidia_gpu=false
                davincibox_flavor="davincibox"
            else
                echo "AMD GPU detected."
                nvidia_gpu=false
                davincibox_flavor="davincibox-opencl"
            fi
        elif [[ $GPU_VENDOR =~ "$DRIVER i915" ]]; then
            echo "Intel GPU detected."
            nvidia_gpu=false
            davincibox_flavor="davincibox-opencl"
        else
            echo "GPU vendor could not be determined."
            echo "Falling back to OpenCL image."
            nvidia_gpu=false
            davincibox_flavor="davincibox-opencl"
        fi
    else
        echo "ERROR: lspci not found. Could not determine GPU vendor."
        echo "Falling back to OpenCL image."
        nvidia_gpu=false
        davincibox_flavor="davincibox-opencl"
    fi
}

check_davinci_installer () {
    installer=$1
    if [[ ! -f "$installer" ]]; then
        echo "$installer is not a valid filename."
        echo "Re-run this script with a valid DaVinci Resolve installer."
        echo "e.g. ./setup.sh DaVinci_Resolve_18.5.1_Linux.run"
        valid_installer=false
    else
        valid_installer=true
    fi
}

run_davinci_setup () {
    installer=$1
    # Extract DaVinci installer
    echo "Extracting $installer ..."
    "$installer" --appimage-extract
    if [[ $? -eq 0 ]]; then
      # Run setup-davinci
      mkdir -p "$davincibox_cache_dir"
      extracted_installer_dir="squashfs-root"
      installer_location="$davincibox_cache_dir/$extracted_installer_dir"
      # Workaround for davincibox/#144
      echo "Moving $extracted_installer_dir to $installer_location"
      mv "$extracted_installer_dir" "$installer_location"
      distrobox enter davincibox -- /usr/bin/setup-davinci "$installer_location/AppRun"
      rm -rf "$installer_location"
    else
        echo "$installer could not be extracted."
        echo "Please double-check that it is a valid DaVinci Resolve installer."
        exit
    fi
}

create_davincibox_container () {
    echo "Setting up $davincibox_flavor..."

    # Do this separately here to ensure the latest image is present
    # before the container is created.
    # See https://github.com/zelikos/davincibox/issues/26#issuecomment-1850642631
    podman image pull "ghcr.io/zelikos/$davincibox_flavor:latest"

    # Manual workaround for new NVIDIA flags because trying to construct
    # the command programmatically with variables caused quotation problems
    if [[ $nvidia_gpu == true ]]; then
      distrobox create -n davincibox --additional-flags "--device nvidia.com/gpu=all" -i ghcr.io/zelikos/davincibox:latest
    else
      distrobox create -n davincibox -i ghcr.io/zelikos/$davincibox_flavor:latest
    fi
    # Ensure packages are up-to-date in case of old container build
    distrobox enter davincibox -- sudo dnf -y update
    distrobox enter davincibox -- echo "davincibox initialized"
}

remove_davincibox_container () {
    podman container stop davincibox
    podman container rm davincibox

    echo "davincibox removed."
}

# Check if distrobox is installed
if ! command -v distrobox &> /dev/null; then
    echo "Distrobox not found."
    echo "To use davincibox's guided setup,"
    echo "please make sure that distrobox is installed."
    exit 1
else
    get_gpu_type
fi

if [[ $1 == "remove" ]]; then
    distrobox enter davincibox -- /usr/bin/add-davinci-launcher remove

    echo "Removing DaVinci Resolve and davincibox..."
    remove_davincibox_container
elif [[ $1 == "upgrade" ]]; then
    echo "Removing davincibox container..."
    remove_davincibox_container

    echo "To complete the upgrade, re-run this setup script"
    echo "as you would for a fresh installation."
    echo "e.g. ./setup.sh DaVinci_Resolve_18.5.1_Linux.run"
else
    # installer_path=$(readlink -e $1)
    installer_path="$1"
    # Create davincibox container on user's system
    create_davincibox_container
    # Check that provided installer path is valid
    check_davinci_installer "$installer_path"
    if [[ $valid_installer == true ]]; then
        run_davinci_setup "$installer_path"
    fi
fi
