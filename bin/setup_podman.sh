#!/bin/bash

set -euo pipefail

ssd_path="/Volumes/manoj_ssd"
manoj_dir="$ssd_path/GDrive Sync"
project_dir="$ssd_path/Projects"

### Creating a standard echo function with new line at the start and the end of the echo string
start_echo() {
    echo ""
    echo "###@@@ $1...!!!"
    echo ""
}

###########################################################################

start_echo "Setting up Podman"

podman machine stop
sleep 1
podman machine start
sleep 1
podman login images.paas.redhat.com -u="$USER" --password-stdin < "$manoj_dir/Manoj/System Setting/Keys/imagepaas_key/auth.txt"
sleep 1
podman pull images.paas.redhat.com/$USER/core_mosaic:mosaic_local_setup
sleep 1
podman tag images.paas.redhat.com/msadgar/core_mosaic:mosaic_local_setup mosaic:lab
sleep 1
podman rmi images.paas.redhat.com/msadgar/core_mosaic:mosaic_local_setup
sleep 1

###########################################################################
