#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/mm.h>
#include <linux/io.h>
#include <asm/processor.h>
#include <asm/msr.h>
#include <asm/cpufeature.h>

MODULE_LICENSE("GPL");

struct gdt_entry{
	unsigned short limit_low;
	unsigned short base_low;
	unsigned char base_middle;
	unsigned char access;
	unsigned char granularity;
	unsigned char base_high;
}__attribute((packed));

struct gdt_ptr{
	unsigned short limit;
	unsigned int base;
}__attribute((packed));

struct gdt_entry gdt[4];
struct gdt_ptr *gp;

struct msr_data{
	uint32_t low;
	uint32_t high;
}__attribute((packed));


extern char tramp_start[], tramp_end[];

extern int to_32(unsigned long base_pa, unsigned long pml4_pa);

uint64_t plm4_phys;


static void gdt_set_gate(int num, unsigned int base, unsigned int limit, unsigned char access, unsigned char gran){

	gdt[num].base_low = (base & 0xFFFF);
	gdt[num].base_middle = (base >> 16) & 0xFF;
	gdt[num].base_high = (base >> 24) & 0xFF;

	gdt[num].limit_low = (limit & 0xFFFF);
	gdt[num].granularity = (limit >> 16) & 0x0F;
	gdt[num].granularity |= (gran & 0xF0);

	gdt[num].access = access;
}

static int __init to32(void){

	preempt_disable();
	local_irq_disable();

	unsigned int order = get_order(4096*8);
	struct page *p = alloc_pages(GFP_KERNEL | __GFP_DMA32 | __GFP_ZERO, order);

	if (!p){
		printk(KERN_INFO "Error during alloc_pages()\n");
		return 1;
	}

	void *virt_addr = page_address(p);
	phys_addr_t dma_base = virt_to_phys(virt_addr);

	struct gdt_entry *gdt_32 = (struct gdt_entry *)(virt_addr + 0x1000);

	gdt_set_gate(0, 0, 0, 0, 0);
	gdt_set_gate(1, 0, 0xFFFF, 0x9A, 0xCF);
	gdt_set_gate(2, 0, 0xFFFF, 0x92, 0xCF);
	gdt_set_gate(3, 0, 0xFFFF, 0x9A, 0xAF);

	memcpy(gdt_32, gdt, (sizeof(gdt)));

	unsigned long index_plm4 = (dma_base >> 39) & 0x1FF;
	unsigned long index_pdpt = (dma_base >> 30) & 0x1FF;
	unsigned long index_pd = (dma_base >> 21) & 0x1FF;
	unsigned long index_pt = (dma_base >> 12) & 0x1FF;

	unsigned long* plm4_table = (unsigned long*)(virt_addr + 0x3000);
	phys_addr_t real_plm4_pa = (read_cr3_pa());
	unsigned long*  real_plm4_va = __va(real_plm4_pa);

	for (int i = 256; i < 512; i++){
		plm4_table[i] = real_plm4_va[i];
	}

	unsigned long* pdpt = (unsigned long*)(virt_addr + 0x4000);
	phys_addr_t pdpt_pa = __pa(pdpt);
	plm4_table[index_plm4] = pdpt_pa | 0x3;

	unsigned long* pd = (unsigned long*)(virt_addr + 0x5000);
	phys_addr_t pd_pa = __pa(pd);
	pdpt[index_pdpt] = pd_pa | 0x3;

	unsigned long* pt = (unsigned long*)(virt_addr + 0x6000);
	phys_addr_t pt_pa = __pa(pt);
	pd[index_pd] = pt_pa | 0x3;

	for (int i = 0; i <= 7; i++){
		pt[index_pt + i] = (dma_base + (i*0x1000)) | 0x3;
	}

	/*
	printk(KERN_INFO "Indirizzo PLM4 : %lx\n", plm4_table);
	printk(KERN_INFO "Indirizzo fisico PDPT : %llx\n", pdpt_pa);
	printk(KERN_INFO "Indirizzo fisico PD : %llx\n", pd_pa);
	printk(KERN_INFO "Indirizzo fisico PT : %llx\n", pt_pa);

	printk(KERN_INFO "Entry PLM4 : %llu\n", plm4_table[index_plm4]);
	printk(KERN_INFO "Entry PDPT : %llu\n", pdpt[index_pdpt]);
	printk(KERN_INFO "Entry PD : %llu\n", pd[index_pd]);
	*/

	unsigned long *stackArea_64 = (unsigned long*)(virt_addr + sizeof(gdt) + 0x1400);

	stackArea_64[0] = read_cr0();
	stackArea_64[1] = __read_cr3();
	stackArea_64[2] = __read_cr4();

	struct msr_data msrData;

	asm volatile ("rdmsr" : "=a" (msrData.low), "=d" (msrData.high): "c"(0xC0000080));
	memcpy(&stackArea_64[3], &msrData, sizeof(msrData));

	asm volatile ("rdmsr" : "=a" (msrData.low), "=d" (msrData.high): "c"(0xC0000100));
	memcpy(&stackArea_64[4], &msrData, sizeof(msrData));

	asm volatile ("rdmsr" : "=a" (msrData.low), "=d" (msrData.high): "c"(0xC0000101));
	memcpy(&stackArea_64[5], &msrData, sizeof(msrData));

	asm volatile ("rdmsr" : "=a" (msrData.low), "=d" (msrData.high): "c"(0xC0000102));
	memcpy(&stackArea_64[6], &msrData, sizeof(msrData));

	uint64_t cs, ss, ds, es;

	asm volatile ("mov %%cs, %0" : "=a"(cs));
	asm volatile ("mov %%ss, %0" : "=a"(ss));
	asm volatile ("mov %%ds, %0" : "=a"(ds));
	asm volatile ("mov %%es, %0" : "=a"(es));

	stackArea_64[7] = cs;
	stackArea_64[8] = ss;
	stackArea_64[9] = ds;
	stackArea_64[10] = es;


	unsigned long *newRSP = (unsigned long*)(virt_addr + 0x7000);

	memcpy(virt_addr, tramp_start, tramp_end-tramp_start);
	to_32(dma_base, dma_base + 0x3000);

	__free_pages(p, order);

	local_irq_enable();
	preempt_enable();
	return 0;
}

static void __exit to32_exit(void){

}

module_init(to32);
module_exit(to32_exit);
