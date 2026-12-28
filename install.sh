#!/usr/bin/env bash
set -e
export PATH="$PATH:/usr/sbin:/sbin"

echo "[1/6] Installing kernel headers & build dependencies..."
sudo apt update || true
sudo apt install -y dkms linux-headers-amd64 build-essential cmake \
  extra-cmake-modules git curl libusb-1.0-0-dev pkg-config \
  libfftw3-dev libglfw3-dev libvolk-dev librtaudio-dev libzstd-dev \
  qt6-base-dev qt6-5compat-dev libkf6coreaddons-dev libkf6dbusaddons-dev \
  libkf6i18n-dev libkf6kio-dev libkf6solid-dev libkf6widgetsaddons-dev \
  libkf6windowsystem-dev libkf6xmlgui-dev libvlc-dev libdvbv5-dev libxss-dev

echo "[2/6] Building RTL-SDR Blog V4/V4L userspace librtlsdr (for SDR++)..."
sudo apt remove -y librtlsdr0 librtlsdr-dev 2>/dev/null || true
GH_HOST="github.com"
BLOG_REPO="rtlsdrblog/rtl-sdr-blog.git"
rm -rf /tmp/rtl-sdr-blog
git clone --depth 1 "https://${GH_HOST}/${BLOG_REPO}" /tmp/rtl-sdr-blog
cmake -B /tmp/rtl-sdr-blog/build -S /tmp/rtl-sdr-blog \
  -DCMAKE_INSTALL_PREFIX=/usr/local \
  -DINSTALL_UDEV_RULES=ON \
  -DDETACH_KERNEL_DRIVER=ON
cmake --build /tmp/rtl-sdr-blog/build -j$(nproc)
sudo cmake --install /tmp/rtl-sdr-blog/build
sudo ldconfig
rm -rf /tmp/rtl-sdr-blog

sudo rm -f /etc/modprobe.d/blacklist-rtl*.conf /etc/modprobe.d/rtl-sdr-blacklist.conf
sudo udevadm control --reload-rules && sudo udevadm trigger

echo "[3/6] Installing custom RTL-SDR Blog V4L DTV DKMS kernel driver..."
sudo rm -rf /usr/src/rtl-v4l-dvb-1.0
sudo cp -r driver /usr/src/rtl-v4l-dvb-1.0
sudo dkms add -m rtl-v4l-dvb -v 1.0 || true
sudo dkms build -m rtl-v4l-dvb -v 1.0 --force
sudo dkms install -m rtl-v4l-dvb -v 1.0 --force
sudo modprobe -r dvb_usb_rtl28xxu rtl2832 r820t 2>/dev/null || true
sudo modprobe dvb_usb_rtl28xxu

echo "[4/6] Building SDR++ from source (RTL-SDR enabled)..."
SDRPP_REPO="AlexandreRouma/SDRPlusPlus.git"
rm -rf /tmp/sdrpp-src
git clone --depth 1 "https://${GH_HOST}/${SDRPP_REPO}" /tmp/sdrpp-src
cmake -B /tmp/sdrpp-src/build -S /tmp/sdrpp-src \
  -DCMAKE_INSTALL_PREFIX=/usr/local \
  -DOPT_BUILD_RTL_SDR_SOURCE=ON \
  -DOPT_BUILD_AIRSPY_SOURCE=OFF \
  -DOPT_BUILD_AIRSPYHF_SOURCE=OFF \
  -DOPT_BUILD_BLADERF_SOURCE=OFF \
  -DOPT_BUILD_HACKRF_SOURCE=OFF \
  -DOPT_BUILD_LIMESDR_SOURCE=OFF \
  -DOPT_BUILD_PLUTOSDR_SOURCE=OFF \
  -DOPT_BUILD_SDRPLAY_SOURCE=OFF \
  -DOPT_BUILD_SOAPY_SOURCE=OFF \
  -DOPT_BUILD_NEW_PORTAUDIO_SINK=OFF
cmake --build /tmp/sdrpp-src/build -j$(nproc)
sudo cmake --install /tmp/sdrpp-src/build
sudo ldconfig
rm -rf /tmp/sdrpp-src

echo "[5/6] Building upstream Qt6 Kaffeine..."
KDE_HOST="invent.kde.org"
KDE_REPO="multimedia/kaffeine.git"
rm -rf /tmp/kaffeine-src
git clone --depth 1 "https://${KDE_HOST}/${KDE_REPO}" /tmp/kaffeine-src
cmake -B /tmp/kaffeine-src/build -S /tmp/kaffeine-src -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build /tmp/kaffeine-src/build -j$(nproc)
sudo cmake --install /tmp/kaffeine-src/build
rm -rf /tmp/kaffeine-src

echo "[6/6] Installing updated NZ Freeview scan data & desktop launcher..."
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
echo "All done! V4L librtlsdr, V4L DTV DKMS driver, SDR++, and Kaffeine (Freeview TV) are all installed."
