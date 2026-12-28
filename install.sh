#!/usr/bin/env bash
set -e
export PATH="$PATH:/usr/sbin:/sbin"

echo "[1/5] Installing kernel headers & build dependencies..."
sudo apt update || true
sudo apt install -y dkms linux-headers-$(uname -r) build-essential cmake \
  extra-cmake-modules git curl jq librtlsdr0 librtlsdr-dev \
  qt6-base-dev qt6-5compat-dev libkf6coreaddons-dev libkf6dbusaddons-dev \
  libkf6i18n-dev libkf6kio-dev libkf6solid-dev libkf6widgetsaddons-dev \
  libkf6windowsystem-dev libkf6xmlgui-dev libvlc-dev libdvbv5-dev libxss-dev

echo "[2/5] Installing custom RTL-SDR Blog V4L DTV DKMS driver..."
sudo rm -rf /usr/src/rtl-v4l-dvb-1.0
sudo cp -r driver /usr/src/rtl-v4l-dvb-1.0
sudo dkms add -m rtl-v4l-dvb -v 1.0 || true
sudo dkms build -m rtl-v4l-dvb -v 1.0 --force
sudo dkms install -m rtl-v4l-dvb -v 1.0 --force
sudo modprobe -r dvb_usb_rtl28xxu rtl2832 r820t 2>/dev/null || true
sudo modprobe dvb_usb_rtl28xxu

# Ensure udev rule allows SDR++ (libusb) access without blacklisting dvb_usb_rtl28xxu
echo 'SUBSYSTEM=="usb", ATTRS{idVendor}=="0bda", ATTRS{idProduct}=="2838", MODE="0666"' | \
  sudo tee /etc/udev/rules.d/20-rtlsdr-v4l.rules >/dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger

echo "[3/5] Installing latest SDR++ nightly/release .deb..."
API_HOST="https://github.com"
API_PATH="repos/AlexandreRouma/SDRPlusPlus/releases"
DEB_URL=$(curl -s "https://${API_HOST}/${API_PATH}" | \
  jq -r '[.[].assets[] | select(.name | test("debian.*amd64\\.deb$|ubuntu.*amd64\\.deb$"))][0].browser_download_url')
if [ -n "$DEB_URL" ] && [ "$DEB_URL" != "null" ]; then
  curl -L "$DEB_URL" -o /tmp/sdrpp.deb
  sudo apt install -y /tmp/sdrpp.deb || sudo dpkg -i /tmp/sdrpp.deb && sudo apt -f install -y
  rm -f /tmp/sdrpp.deb
else
  echo "Warning: Could not auto-fetch SDR++ .deb; install manually if needed."
fi

echo "[4/5] Building upstream Qt6 Kaffeine..."
KDE_HOST="invent.kde.org"
KDE_REPO="multimedia/kaffeine.git"
rm -rf /tmp/kaffeine-src
git clone --depth 1 "https://${KDE_HOST}/${KDE_REPO}" /tmp/kaffeine-src
cmake -B /tmp/kaffeine-src/build -S /tmp/kaffeine-src -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build /tmp/kaffeine-src/build -j$(nproc)
sudo cmake --install /tmp/kaffeine-src/build
rm -rf /tmp/kaffeine-src

echo "[5/5] Installing updated NZ Freeview scan data & desktop launcher..."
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
echo "All done! Both SDR++ and Kaffeine (Freeview TV) are ready and auto-switch the V4L dongle."
