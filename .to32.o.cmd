savedcmd_to32.o := ld -m elf_x86_64 -z noexecstack --no-warn-rwx-segments   -r -o to32.o @to32.mod  ; /usr/src/kernels/7.2.15-300.fc45.x86_64/tools/objtool/objtool --hacks=jump_label --hacks=noinstr --hacks=skylake --ibt --prefix=16 --orc --retpoline --rethunk --sls --static-call --uaccess  --link  --module to32.o

to32.o: $(wildcard /usr/src/kernels/7.2.15-300.fc45.x86_64/tools/objtool/objtool)
