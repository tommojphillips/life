@echo off
fasm -m 1048575 ..\..\src\life_expans.asm bin\life.bin
ros_checksum.exe bin\life.bin