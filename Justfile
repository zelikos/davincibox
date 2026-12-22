default:
    just --list

build:
    podman build --target "davincibox" -t "davincibox:latest" .

build-opencl:
    podman build --target "davincibox-opencl" -t "davincibox-opencl:latest" .

create-davincibox:
    #!/usr/bin/env bash

    podman image list | grep -qi "localhost/davincibox-opencl"
    if [[ $? -eq 0 ]]; then
        distrobox create -i localhost/davincibox-opencl -n davincibox
    else
        podman image list | grep -qi "localhost/davincibox"
        if [[ $? -eq 0 ]]; then
            distrobox create -i localhost/davincibox -n davincibox
        else
            echo "Local davincibox image not found."
            echo "Please run \`just build\` for NVIDIA GPUs,"
            echo "or \`just build-opencl\` for AMD & Intel."
            exit 1
        fi

        distrobox enter davincibox -- sudo dnf update
    fi
    exit 0

check-installer installer:
    #!/usr/bin/env bash

    if [[ ! -f {{installer}} ]]; then
        echo "{{installer}} is not a valid filename."
        exit 1
    else
        echo "Installer found: {{installer}}"
        exit 0
    fi

install-resolve installer:
    #!/usr/bin/env bash

    just check-installer {{installer}}
    if [[ $? -eq 0 ]]; then
        echo "Attempting to install..."
        {{installer}} --appimage-extract
        if [[ $? -eq 1 ]]; then
            echo "Installation failed."
            echo "Check that {{installer}}"
            echo "is a valid DaVinci Resolve installer."
            exit 1
        else
            distrobox enter davincibox -- /usr/bin/setup-davinci squashfs-root/AppRun
            echo "Cleaning up..."
            rm -rf squashfs-root
            exit 0
        fi
    fi

check-gpu:
    #!/usr/bin/env bash

    DRIVER="Kernel driver in use:"
    VGA_ADAPTER=$(lspci -nnk | grep -i -A3 -E "vga|3d|display")

    if [[ $VGA_ADAPTER =~ "$DRIVER nvidia" ]]; then
        echo "NVIDIA found."
    elif [[ $VGA_ADAPTER =~ "$DRIVER amdgpu" ]]; then
        echo "AMD GPU found."
    elif [[ $VGA_ADAPTER =~ "$DRIVER i915" ]]; then
        echo "Intel GPU found."
    elif [[ $VGA_ADAPTER =~ "$DRIVER xe" ]]; then
        echo "Intel GPU found."
    else
        echo "Could not determine GPU vendor."
        exit 1
    fi
    exit 0

full-setup installer:
    #!/usr/bin/env bash

    just check-installer {{installer}}
    if [[ $? -eq 0 ]]; then
        DRIVER="Kernel driver in use:"
        VGA_ADAPTER=$(lspci -nnk | grep -i -A3 -E "vga|3d|display")

        if [[ $VGA_ADAPTER =~ "$DRIVER nvidia" ]]; then
            just build
        elif [[ $VGA_ADAPTER =~ "$DRIVER amdgpu" ]]; then
            cat /etc/os-release | grep -qi "ID=steamos"
            if [[ $? -eq 0 ]]; then
                echo "SteamOS detected."
                echo "For AMD users on SteamOS, rusticl is currently required."
                echo "Using base davincibox image."
                just build
            else
                just build-opencl
            fi
        else
            just build-opencl
        fi

        just create-davincibox
        just install-resolve {{installer}}
    fi
