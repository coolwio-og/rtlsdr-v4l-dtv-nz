obj-m += r820t.o
obj-m += dvb-usb-rtl28xxu.o
dvb-usb-rtl28xxu-objs := rtl28xxu.o

ccflags-y += -I$(src) -I$(srctree)/drivers/media/dvb-frontends -I$(srctree)/drivers/media/tuners -I$(srctree)/drivers/media/usb/dvb-usb-v2

KDIR := /lib/modules/$(shell uname -r)/build

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules

clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
