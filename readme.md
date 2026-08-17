# Game of Life 

Conway's Game of Life written in 8086 assembly. in a whoopping 393 bytes! Runs on DOS.

This is an older project i was working on when i was finishing up my IBM PC 
5150 Emulator. I was bored and wanted to write an expansion rom for it, so
i decided it would be an interesting challenge to write Game of Life in 8086
assembly. I then wrapped it up in a .com file so it can also be used on DOS!

## How to use

1. Copy the `life.com` executable to a DOS machine (emulator or real machine)
2. Run `life.com`
 
- Use **arrow keys** to move the cursor to different cells 
- Use **Space** to toggle the selected cell alive or dead
- Use **C** to change modes 'EDIT' or 'SIM'

## Project Structure

### `life.asm` 
Contains **Game of Life** code.

### `life_expans.asm` 
Contains **IBM PC Expansion ROM** wrapper code.

### `life_com.asm` 
Contains **DOS COM** wrapper code.

## Building
Assembled using FASM.

### DOS .COM
`fasm -m 1048575 life_com.asm life.com`

### Expansion ROM
`fasm -m 1048575 life_expans.asm life.bin`

IBM PC BIOS checks expansion ROMS for a checksum before passing execution to it.
I have created a ROS_checksum c program to calculate it. you will need to assemble
the ROM and then run it through the program to generate the checksum:
`ros_checksum.exe life.bin`. This command will read `life.bin`, calculate the
checksum byte, then write the modified ROM back to `life.bin`

 Now you can load the expansion rom in your favorite IBM PC emulator, and experience LIFE.