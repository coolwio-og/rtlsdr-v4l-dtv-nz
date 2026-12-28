# RTL-SDR Blog V4L Linux DTV Driver + NZ Freeview Setup

Custom hybrid Linux kernel DKMS driver (`dvb-usb-rtl28xxu` + `r820t`) enabling hardware DVB-T reception on the **RTL-SDR Blog V4L** (Rafael Micro R828S tuner), paired with upstream Qt6 Kaffeine and updated Wellington/NZ Freeview multiplex scan tables (`530`, `562`, `578`, `594`, `618` MHz).

## Quick Install (Debian / Ubuntu)
```bash
git clone https://github.com/coolwio-og/rtlsdr-v4l-dtv-nz.git
cd rtlsdr-v4l-dtv-nz
./install.sh
```
