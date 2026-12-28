#!/usr/bin/env bash
set -e
export PATH="$PATH:/usr/sbin:/sbin"

echo "[1/4] Installing kernel headers & build dependencies..."
sudo apt update || true
sudo apt install -y dkms linux-headers-$(uname -r) build-essential cmake \
  extra-cmake-modules git qt6-base-dev qt6-5compat-dev libkf6coreaddons-dev \
  libkf6dbusaddons-dev libkf6i18n-dev libkf6kio-dev libkf6solid-dev \
  libkf6widgetsaddons-dev libkf6windowsystem-dev libkf6xmlgui-dev \
  libvlc-dev libdvbv5-dev libxss-dev

echo "[2/4] Installing custom RTL-SDR Blog V4L DTV DKMS driver..."
sudo rm -rf /usr/src/rtl-v4l-dvb-1.0
sudo cp -r driver /usr/src/rtl-v4l-dvb-1.0
sudo dkms add -m rtl-v4l-dvb -v 1.0 || true
sudo dkms build -m rtl-v4l-dvb -v 1.0 --force
sudo dkms install -m rtl-v4l-dvb -v 1.0 --force
sudo modprobe -r dvb_usb_rtl28xxu rtl2832 r820t 2>/dev/null || true
sudo modprobe dvb_usb_rtl28xxu

echo "[3/4] Building upstream Qt6 Kaffeine..."
HOST="invent.kde.org"
REPO="multimedia/kaffeine.git"
rm -rf /tmp/kaffeine-src
git clone --depth 1 "https://${HOST}/${REPO}" /tmp/kaffeine-src
cmake -B /tmp/kaffeine-src/build -S /tmp/kaffeine-src -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build /tmp/kaffeine-src/build -j$(nproc)
sudo cmake --install /tmp/kaffeine-src/build
rm -rf /tmp/kaffeine-src

echo "[4/4] Installing updated NZ Freeview scan data & desktop launcher..."
mkdir -p ~/.local/share/kaffeine ~/.local/share/applications
cp kaffeine-data/scanfile.dvb ~/.local/share/kaffeine/scanfile.dvb

cat << 'DESKTOP' > ~/.local/share/applications/org.kde.kaffeine.desktop
[Desktop Entry]
Name=Kaffeine (Freeview TV)
GenericName=Digital TV Player
Comment=Watch live NZ Freeview DTV via custom RTL-SDR V4L driver
Exec=/usr/local/bin/kaffeine --tv 1
Icon=kaffeine
Terminal=false
Type=Application
Categories=Qt;KDE;AudioVideo;Player;TV;
StartupNotify=true
DESKTOP

update-desktop-database ~/.local/share/applications 2>/dev/null || true
echo "Done! Plug in your RTL-SDR Blog V4L and launch 'Kaffeine (Freeview TV)'."
