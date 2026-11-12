#include <linux/linkage.h>

#define TRAMP_DEBUG 1            
#define DEBUG_PORT  0xE9            


#define GDT_OFF     0x1000
#define IDT_OFF     0x2000
#define STACK_TOP   0x8000

#define DATA        0x1800
#define D_RSP       (DATA + 0x00)   /* rsp del kernel                 (8)  */
#define D_CR3       (DATA + 0x08)   /* CR3 originale                  (8)  */
#define D_CR4       (DATA + 0x10)   /* CR4 originale                  (8)  */
#define D_KGDTR     (DATA + 0x18)   /* GDTR del kernel                (10) */
#define D_TGDTR     (DATA + 0x28)   /* GDTR del trampolino            (10) */
#define D_CS        (DATA + 0x38)   /* selettori originali            (2)  */
#define D_SS        (DATA + 0x40)
#define D_DS        (DATA + 0x48)
#define D_ES        (DATA + 0x50)
#define D_KIDTR     (DATA + 0x58)   /* IDTR del kernel                (10) */
#define D_TIDTR     (DATA + 0x68)   /* IDTR a 32 bit del trampolino   (6)  */
#define D_FSBASE    (DATA + 0x70)   /* MSR FS.base                    (8)  */
#define D_GSBASE    (DATA + 0x78)   /* MSR GS.base (per-CPU di Linux) (8)  */
#define D_KGSBASE   (DATA + 0x80)   /* MSR KernelGSbase               (8)  */

#define SEL_CODE32  0x08
#define SEL_DATA    0x10
#define SEL_CODE64  0x18

#define CR0_PG      31
#define CR4_PAE     5
#define CR4_LA57    12
#define CR4_PCIDE   17
#define CR4_CET     23
#define EFER_LME    8
#define MSR_EFER        0xC0000080
#define MSR_FS_BASE     0xC0000100
#define MSR_GS_BASE     0xC0000101
#define MSR_KGS_BASE    0xC0000102

#if TRAMP_DEBUG
#define MARK(c)  movb $(c), %al ; outb %al, $DEBUG_PORT
#else
#define MARK(c)
#endif

#define SAVE_MSR(idx, mem) \
	movl $(idx), %ecx ; rdmsr ; movl %eax, mem ; movl %edx, 4+mem

#define LOAD_MSR(idx, mem) \
	movl $(idx), %ecx ; movl mem, %eax ; movl 4+mem, %edx ; wrmsr

	.text

SYM_FUNC_START(to_32)
	movq	%cr4, %rax
	btq	$CR4_LA57, %rax
	jc	.Lla57

	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15

	movq	%cr3, %r8
	movq	%cr4, %r9

	movq	%r9, %rax
	btrq	$CR4_CET, %rax
	btrq	$CR4_PCIDE, %rax
	movq	%rax, %cr4

	movq	%rsi, %cr3

	movq	%r8, D_CR3(%rdi)
	movq	%r9, D_CR4(%rdi)
	sgdt	D_KGDTR(%rdi)
	sidt	D_KIDTR(%rdi)
	movw	%cs, D_CS(%rdi)
	movw	%ss, D_SS(%rdi)
	movw	%ds, D_DS(%rdi)
	movw	%es, D_ES(%rdi)
	SAVE_MSR(MSR_FS_BASE,  D_FSBASE(%rdi))
	SAVE_MSR(MSR_GS_BASE,  D_GSBASE(%rdi))
	SAVE_MSR(MSR_KGS_BASE, D_KGSBASE(%rdi))

	movw	$0x1F, D_TGDTR(%rdi)
	leaq	GDT_OFF(%rdi), %rax
	movq	%rax, D_TGDTR+2(%rdi)
	lgdt	D_TGDTR(%rdi)

	movq	%rsp, D_RSP(%rdi)
	leaq	STACK_TOP(%rdi), %rsp

	leaq	(tramp_entry32 - tramp_start)(%rdi), %rax
	pushq	$SEL_CODE32
	pushq	%rax
	lretq

.Lla57:
	movl	$-1, %eax
	RET
SYM_FUNC_END(to_32)


	.pushsection .rodata, "a"
	.balign 16
	.globl	tramp_start
	.globl	tramp_end
tramp_start:

	.code32
tramp_entry32:

	movw	$SEL_DATA, %ax
	movw	%ax, %ds
	movw	%ax, %es
	movw	%ax, %ss
	MARK('1')

	movl	%cr0, %eax
	btrl	$CR0_PG, %eax
	movl	%eax, %cr0

	movl	$MSR_EFER, %ecx
	rdmsr
	btrl	$EFER_LME, %eax
	wrmsr

	movl	%cr4, %eax
	btrl	$CR4_PAE, %eax
	movl	%eax, %cr4

	leal	(tramp_exc32 - tramp_start)(%edi), %eax
	movl	%eax, %edx
	andl	$0x0000FFFF, %eax
	orl	$(SEL_CODE32 << 16), %eax
	andl	$0xFFFF0000, %edx
	orl	$0x00008E00, %edx
	leal	IDT_OFF(%edi), %ebx
	movl	$256, %ecx
1:	movl	%eax, (%ebx)
	movl	%edx, 4(%ebx)
	addl	$8, %ebx
	decl	%ecx
	jnz	1b

	leal	(tramp_nmi32 - tramp_start)(%edi), %eax
	movl	%eax, %edx
	andl	$0x0000FFFF, %eax
	orl	$(SEL_CODE32 << 16), %eax
	andl	$0xFFFF0000, %edx
	orl	$0x00008E00, %edx
	movl	%eax, IDT_OFF + 2*8(%edi)
	movl	%edx, IDT_OFF + 2*8 + 4(%edi)

	movw	$(256*8 - 1), D_TIDTR(%edi)
	leal	IDT_OFF(%edi), %eax
	movl	%eax, D_TIDTR+2(%edi)
	lidt	D_TIDTR(%edi)

	MARK('2')

	movl	%cr4, %eax
	btsl	$CR4_PAE, %eax
	movl	%eax, %cr4

	leal	0x3000(%edi), %eax
	movl	%eax, %cr3

	movl	$MSR_EFER, %ecx
	rdmsr
	btsl	$EFER_LME, %eax
	wrmsr

	movl	%cr0, %eax
	btsl	$CR0_PG, %eax
	movl	%eax, %cr0
	MARK('3')

	leal	(tramp_entry64 - tramp_start)(%edi), %eax
	pushl	$SEL_CODE64
	pushl	%eax
	lret				

tramp_exc32:
	movb	$'!', %al
	outb	%al, $DEBUG_PORT
2:	cli
	hlt
	jmp	2b

tramp_nmi32:
	iretl

	.code64
tramp_entry64:
	movl	%edi, %edi
	MARK('4')

	movq	D_RSP(%rdi), %rsp

	movabsq	$tramp_return, %rax
	jmpq	*%rax
tramp_end:

	.code64
	.popsection


SYM_FUNC_START(tramp_return)
	movq	D_CR4(%rdi), %rax
	movq	%rax, %cr4

	lgdt	D_KGDTR(%rdi)
	lidt	D_KIDTR(%rdi)

	movzwq	D_CS(%rdi), %rax
	pushq	%rax
	leaq	1f(%rip), %rax
	pushq	%rax
	lretq
1:
	movw	D_SS(%rdi), %ss
	movw	D_DS(%rdi), %ds
	movw	D_ES(%rdi), %es

	LOAD_MSR(MSR_FS_BASE,  D_FSBASE(%rdi))
	LOAD_MSR(MSR_GS_BASE,  D_GSBASE(%rdi))
	LOAD_MSR(MSR_KGS_BASE, D_KGSBASE(%rdi))

	movq	D_CR3(%rdi), %rax
	movq	%rax, %cr3

	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	xorl	%eax, %eax
	RET
SYM_FUNC_END(tramp_return)
