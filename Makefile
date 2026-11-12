obj-m := to32.o
to32-objs := 64_to_32.o tramp.o
OBJECT_FILES_NON_STANDARD_tramp.o := y


KDIR := /lib/modules/$(shell uname -r)/build

PWD := $(shell pwd)

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules

clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
