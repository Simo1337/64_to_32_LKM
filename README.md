# 64_to_32_LKM

A Linux kernel module (x86-64) that takes the current CPU out of **64-bit long mode** into **legacy 32-bit protected mode with paging disabled**, runs code there, and then returns to the running kernel as if nothing had happened.

```
64-bit mode ──far ret──▶ compatibility mode ──CR0.PG=0──▶ legacy 32-bit (no paging)
     ▲                                                            │
     │                                                       your code
     │                                                            │
64-bit mode ◀──far ret── compatibility mode ◀──CR0.PG=1───────────┘
     │
     └──▶ kernel state restored, back to C
```

> [!WARNING]
> **Test it in a virtual machine only.** The module rewrites CR0, CR3, CR4, EFER, GDTR and IDTR on the running CPU. A mistake causes a triple fault, which resets the machine immediately without syncing disks. Never `insmod` it on a machine you care about.

---

## How it works

### The three CPU states

| State | EFER.LME | CR0.PG | EFER.LMA | CS.L / CS.D | Paging |
|---|:-:|:-:|:-:|:-:|---|
| 64-bit mode | 1 | 1 | 1 | 1 / 0 | 4-level |
| Compatibility mode | 1 | 1 | 1 | 0 / 1 | 4-level |
| Legacy 32-bit protected mode | 0 | 0 | 0 | 0 / 1 | none (linear = physical) |

You cannot go straight from 64-bit mode to legacy mode. Every transition goes through **compatibility mode**:

- **CS door** (far return): changes `CS.L`, i.e. switches between 64-bit and compatibility mode. It only works while LMA = 1.
- **PG door** (write to CR0): with LME = 1, clearing PG drops LMA to 0 (compatibility → legacy), and setting PG raises it again (legacy → compatibility). The instruction right after the write is fetched with the *other* address translation, so the code that does it must be **identity-mapped** (virtual address = physical address).

### Memory block

At load time the module allocates 8 physically contiguous pages below 4 GiB (`GFP_DMA32`, order 3) and lays them out like this:

| Offset | Content |
|---|---|
| `+0x0000` | Trampoline code, copied from the `.rodata` blob in `tramp.S` |
| `+0x1000` | Trampoline GDT (4 entries) + save area used by the assembly (`+0x1800`) |
| `+0x2000` | 32-bit IDT, built at runtime by the trampoline |
| `+0x3000` | PML4 |
| `+0x4000` | PDPT |
| `+0x5000` | PD |
| `+0x6000` | PT |
| `+0x7000` | Low stack (top at `+0x8000`) |

The trampoline PML4 contains:
- **entries 256–511** copied from the kernel's PML4, so the kernel and the module stay mapped;
- an **identity mapping** of the 8 pages of the block, built through PDPT → PD → PT.

### Trampoline GDT

| Selector | Descriptor | Value |
|---|---|---|
| `0x00` | null | `0x0000000000000000` |
| `0x08` | 32-bit code (L=0, D=1) | `0x00CF9A000000FFFF` |
| `0x10` | data | `0x00CF92000000FFFF` |
| `0x18` | 64-bit code (L=1, D=0) | `0x00AF9A000000FFFF` |

### Transition sequence

**Going down** (`to_32` in `.text`, then the copied blob):

| Step | Action | Mode after |
|---|---|---|
| A | Clear CR4.PCIDE and CR4.CET | 64-bit |
| B | Load CR3 with the trampoline PML4 | 64-bit |
| — | Save CR3, CR4, GDTR, IDTR, segment selectors, FS/GS base MSRs, RSP | 64-bit |
| C | Load the trampoline GDT | 64-bit |
| D | Switch RSP to the low stack | 64-bit |
| E | `lretq` to `0x08 : base + entry32` | compatibility |
| F | Load DS, ES, SS with `0x10` | compatibility |
| G | Clear CR0.PG | **legacy 32-bit** |
| H | Clear EFER.LME | legacy 32-bit |
| I | Clear CR4.PAE | legacy 32-bit |
| J | Build and load the 32-bit IDT | legacy 32-bit |

**Going back up:**

| Step | Action | Mode after |
|---|---|---|
| K | Set CR4.PAE | legacy 32-bit |
| L | Load CR3 with the trampoline PML4 | legacy 32-bit |
| M | Set EFER.LME (**before** PG) | legacy 32-bit |
| N | Set CR0.PG | compatibility |
| O | `lret` to `0x18 : base + entry64` | 64-bit |
| P | Restore the kernel RSP, jump to `tramp_return` | 64-bit |
| Q–V | Restore CR4, GDTR, IDTR, CS (via `lretq`), SS/DS/ES, FS/GS base MSRs, CR3, callee-saved registers | 64-bit, back in C |

---

## Repository layout

| File | Content |
|---|---|
| `64_to_32.c` | Module init/exit: allocates the block, builds the GDT and page tables, copies the blob, calls `to_32()` |
| `tramp.S` | `to_32` (steps A–E), the 32-bit/64-bit blob (steps F–P), `tramp_return` (steps Q–V) |
| `Makefile` | Kbuild makefile, builds `to32.ko` |

Assembly ↔ C interface:

```c
extern const char tramp_start[], tramp_end[];
int to_32(unsigned long base_pa, unsigned long pml4_pa);   /* 0 = ok, -1 = LA57 active */
```

---

## Requirements

- x86-64 Linux, **4-level paging** (if CR4.LA57 is set, `to_32` returns `-1` and does nothing)
- Kernel headers for the running kernel (I used Fedora: `sudo dnf install kernel-devel-$(uname -r)`)
- QEMU for testing

---

## Build

```sh
make
```

This produces `to32.ko`. A module only loads on the kernel it was built for, so build it **inside the VM** you test in.

objtool warnings about `to_32` and `tramp_return` (stack register modification, `lretq`) are expected: the code switches stacks and reloads CS on purpose.

---

## Testing in QEMU

```sh
qemu-system-x86_64 -enable-kvm -cpu host,la57=off -m 2048 -smp 2 \
  -drive file=fedora.qcow2,if=virtio \
  -nic user,model=virtio-net-pci,hostfwd=tcp::2222-:22 \
  -debugcon stdio -no-reboot
```

| Option | Why |
|---|---|
| `-debugcon stdio` | Bytes written to I/O port `0xE9` show up in the host terminal |
| `-no-reboot` | On a triple fault QEMU exits instead of rebooting the guest |
| `-d cpu_reset -D qemu.log` | Dumps CR0/CR3/CR4/EFER/CS/RIP at reset (TCG only) |
| `la57=off` | Keeps the guest kernel on 4-level paging |

### Run

Inside the VM:

```sh
sudo insmod to32.ko
sudo dmesg | tail
```

### Expected output

The trampoline writes markers to port `0xE9`:

| Marker | Meaning |
|---|---|
| `1` | In compatibility mode, on the trampoline GDT |
| `2` | In **legacy 32-bit protected mode**, paging off |
| `3` | Paging back on, compatibility mode |
| `4` | Back in 64-bit mode |
| `!` | Exception caught by the 32-bit IDT (CPU halted) |

A successful run prints **`1234`** in the host terminal, and `insmod` returns normally.

Set `TRAMP_DEBUG` to `0` in `tramp.S` to disable the markers.

### Troubleshooting

| Symptom | Likely cause |
|---|---|
| `Killed` + oops in `dmesg`, `RIP: to_32+…` | Fault before step E. Check `CR2` against the identity mapping (PT entries need `| 0x3`) |
| QEMU exits, nothing printed | Triple fault during steps A–E: GDT, GDTR base (must be physical), page tables |
| Stops after `1` | Problem disabling paging or EFER.LME (steps G–H) |
| Stops after `2` | Problem re-enabling long mode (K–N): CR3, LME before PG |
| Stops after `3` | Far return to `0x18` or the 64-bit entry |
| `1234`, then an oops | Kernel state restore (Q–V) |
| Nothing printed, VM alive | Check the return value of `to_32` (`-1` = LA57) and that QEMU has `-debugcon stdio` |

---

## Writing 32-bit code

Your code goes in `tramp.S`, inside the blob, between `MARK('2')` and the CR4.PAE line that starts the way back.

| Topic | Rule |
|---|---|
| Syntax | AT&T, 32-bit registers only |
| `edi` | Holds the physical base of the block. **Do not clobber it** (push/pop it if needed) |
| Free registers | `eax`, `ebx`, `ecx`, `edx`, `esi`, `ebp` |
| Addresses | Physical, below 4 GiB |
| Data in the block | `offset(%edi)`. Free space: `+0x1888`–`+0x1FFF`, `+0x2800`–`+0x2FFF` |
| Labels in the blob | `jmp`/`call` are relative and work. For an address, use `leal (label - tramp_start)(%edi), %reg`, never `$label` |
| Stack | Usable (page 7, about 4 KiB) |
| Output | Port `0xE9` only. No printk, no kernel functions |
| Interrupts | Disabled. Exceptions print `!` and halt |
| Do not touch | CR0, CR3, CR4, EFER, GDTR, IDTR, CS/DS/ES/SS (or restore them) |
| Size | The whole blob must fit in `0x1000` bytes |

Longer code can live in its own file and be pulled in at that spot with `#include "work32.S"`.

---

## References

- Intel® 64 and IA-32 Architectures Software Developer's Manual, Vol. 3A: *Processor Management and Initialization* (initializing IA-32e mode, switching out of IA-32e mode), *Protected-Mode Memory Management*, *Paging*
- AMD64 Architecture Programmer's Manual, Vol. 2: *Processor Initialization and Long Mode Activation*

---

## License

GPL-2.0. See `LICENSE`.

## Author

Simone Bonaccorso — Università degli Studi di Roma Tor Vergata
