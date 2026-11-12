savedcmd_tramp.o := gcc -Wp,-MMD,./.tramp.o.d -nostdinc -I/usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include -I/usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/generated -I/usr/src/kernels/7.2.15-300.fc45.x86_64/include -I/usr/src/kernels/7.2.15-300.fc45.x86_64/include -I/usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/uapi -I/usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/generated/uapi -I/usr/src/kernels/7.2.15-300.fc45.x86_64/include/uapi -I/usr/src/kernels/7.2.15-300.fc45.x86_64/include/generated/uapi -include /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/compiler-version.h -include /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/kconfig.h -D__KERNEL__ -D__ASSEMBLY__ -fno-PIE -m64 -DCC_USING_FENTRY -g  -DMODULE  -DKBUILD_MODNAME='"to32"' -D__KBUILD_MODNAME=to32 -c -o tramp.o tramp.S 

source_tramp.o := tramp.S

deps_tramp.o := \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/compiler-version.h \
    $(wildcard include/config/CC_VERSION_TEXT) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/kconfig.h \
    $(wildcard include/config/CPU_BIG_ENDIAN) \
    $(wildcard include/config/BOOGER) \
    $(wildcard include/config/FOO) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/linkage.h \
    $(wildcard include/config/FUNCTION_ALIGNMENT) \
    $(wildcard include/config/ARCH_USE_SYM_ANNOTATIONS) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/compiler_types.h \
    $(wildcard include/config/DEBUG_INFO_BTF) \
    $(wildcard include/config/PAHOLE_HAS_BTF_TAG) \
    $(wildcard include/config/CC_HAS_SANE_FUNCTION_ALIGNMENT) \
    $(wildcard include/config/X86_64) \
    $(wildcard include/config/ARM64) \
    $(wildcard include/config/LD_DEAD_CODE_DATA_ELIMINATION) \
    $(wildcard include/config/LTO_CLANG) \
    $(wildcard include/config/HAVE_ARCH_COMPILER_H) \
    $(wildcard include/config/KCSAN) \
    $(wildcard include/config/CC_HAS_ASSUME) \
    $(wildcard include/config/CC_HAS_COUNTED_BY) \
    $(wildcard include/config/FORTIFY_SOURCE) \
    $(wildcard include/config/UBSAN_BOUNDS) \
    $(wildcard include/config/CC_HAS_COUNTED_BY_PTR) \
    $(wildcard include/config/CC_HAS_MULTIDIMENSIONAL_NONSTRING) \
    $(wildcard include/config/CFI) \
    $(wildcard include/config/ARCH_USES_CFI_GENERIC_LLVM_PASS) \
    $(wildcard include/config/CC_HAS_BROKEN_COUNTED_BY_REF) \
    $(wildcard include/config/CC_HAS_ASM_INLINE) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/stringify.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/export.h \
    $(wildcard include/config/MODVERSIONS) \
    $(wildcard include/config/64BIT) \
    $(wildcard include/config/GENDWARFKSYMS) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/compiler.h \
    $(wildcard include/config/TRACE_BRANCH_PROFILING) \
    $(wildcard include/config/PROFILE_ALL_BRANCHES) \
    $(wildcard include/config/OBJTOOL) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/generated/asm/rwonce.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/asm-generic/rwonce.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/asm/linkage.h \
    $(wildcard include/config/X86_32) \
    $(wildcard include/config/CALL_PADDING) \
    $(wildcard include/config/MITIGATION_RETHUNK) \
    $(wildcard include/config/MITIGATION_RETPOLINE) \
    $(wildcard include/config/MITIGATION_SLS) \
    $(wildcard include/config/FUNCTION_PADDING_BYTES) \
    $(wildcard include/config/UML) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/asm/ibt.h \
    $(wildcard include/config/X86_KERNEL_IBT) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/linux/types.h \
    $(wildcard include/config/HAVE_UID16) \
    $(wildcard include/config/UID16) \
    $(wildcard include/config/ARCH_DMA_ADDR_T_64BIT) \
    $(wildcard include/config/PHYS_ADDR_T_64BIT) \
    $(wildcard include/config/ARCH_32BIT_USTAT_F_TINODE) \
    $(wildcard include/config/KCOV) \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/uapi/linux/types.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/generated/uapi/asm/types.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/uapi/asm-generic/types.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/asm-generic/int-ll64.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/uapi/asm-generic/int-ll64.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/arch/x86/include/uapi/asm/bitsperlong.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/asm-generic/bitsperlong.h \
  /usr/src/kernels/7.2.15-300.fc45.x86_64/include/uapi/asm-generic/bitsperlong.h \

tramp.o: $(deps_tramp.o)

$(deps_tramp.o):
