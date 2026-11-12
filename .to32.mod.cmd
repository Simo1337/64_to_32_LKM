savedcmd_to32.mod := printf '%s\n'   64_to_32.o tramp.o | awk '!x[$$0]++ { print("./"$$0) }' > to32.mod
