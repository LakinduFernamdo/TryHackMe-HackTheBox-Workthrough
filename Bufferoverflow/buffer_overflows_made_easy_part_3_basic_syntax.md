# Assembly Practical 1: Registers and GDB (x86-64, NASM)

A beginner-friendly walkthrough of writing a small x86-64 assembly program, building it on Kali Linux, and stepping through it in GDB to watch the registers change.

---

## Table of Contents

1. [The Program](#1-the-program)
2. [Build the Program](#2-build-the-program)
3. [Debug with GDB](#3-debug-with-gdb)
4. [Expected Results](#4-expected-results)
5. [Reading the GDB Output](#5-reading-the-gdb-output)
6. [Why the Segmentation Fault Happens](#6-why-the-segmentation-fault-happens)
7. [Graphical View (TUI Mode)](#7-graphical-view-tui-mode)
8. [Reading the Code Window](#8-reading-the-code-window)
9. [Intel vs AT&T Syntax](#9-intel-vs-att-syntax)
10. [Why `mov rax, 5` Shows as `mov $0x5,%eax`](#10-why-mov-rax-5-shows-as-mov-0x5eax)
11. [Quick Command Cheat Sheet](#11-quick-command-cheat-sheet)
12. [Summary](#12-summary)

---

## 1. The Program

File: `Practical1.asm`

```nasm
global _start

section .text
_start:
    mov rax, 5        ; Put the value 5 into register RAX
    add rax, 10       ; Add 10 to RAX (RAX is now 15)
    mov rbx, rax      ; Copy the value of RAX into RBX (RBX is now 15)
    sub rax, 2        ; Subtract 2 from RAX (RAX is now 13)
```

**What it does:**

| Line | Meaning |
|---|---|
| `global _start` | Makes the entry point `_start` visible to the linker |
| `section .text` | The section that holds the program's code |
| `_start:` | The label where the program begins running |
| `mov rax, 5` | Copy the number 5 into `rax` |
| `add rax, 10` | Add 10 to `rax` (5 + 10 = 15) |
| `mov rbx, rax` | Copy the value of `rax` into `rbx` |
| `sub rax, 2` | Subtract 2 from `rax` (15 - 2 = 13) |

---

## 2. Build the Program

Run these in a terminal on Kali Linux:

```bash
# 1. Write the source file
sudo nano Practical1.asm

# 2. Assemble it into an object file (with debug info)
nasm -f elf64 -g -F dwarf Practical1.asm -o practical1.o

# 3. Link it into an executable (this step is required!)
ld practical1.o -o practical1
```

> **Note:** `nasm` only creates an object file (`.o`). You must run `ld` to link it into a program you can run. Without this step, `gdb ./practical1` will not find the executable.

The flags `-g -F dwarf` add debugging information so GDB can show your source and symbols.

---

## 3. Debug with GDB

Start GDB:

```bash
gdb ./practical1
```

Then run these commands inside GDB:

```
(gdb) break _start              # stop at the first instruction
(gdb) run                       # start the program, it pauses at _start
(gdb) info registers rax rbx    # see values before anything runs
(gdb) stepi                     # run ONE instruction: mov rax, 5
(gdb) info registers rax rbx
(gdb) stepi                     # add rax, 10
(gdb) info registers rax rbx
(gdb) stepi                     # mov rbx, rax
(gdb) info registers rax rbx
(gdb) stepi                     # sub rax, 2
(gdb) info registers rax rbx
```

**Useful shortcuts:**

- `si` is the same as `stepi`
- Pressing **Enter** on an empty line repeats the last command
- `p $rax` prints RAX in decimal, `p/x $rax` prints it in hex

---

## 4. Expected Results

| After this instruction | RAX | RBX |
|---|---|---|
| (before anything runs) | 0 | 0 |
| `mov rax, 5` | 5 | 0 |
| `add rax, 10` | 15 | 0 |
| `mov rbx, rax` | 15 | 15 |
| `sub rax, 2` | **13** | **15** |

The final answer is **RAX = 13** and **RBX = 15**.

---

## 5. Reading the GDB Output

Example output from the practical:

```
Breakpoint 1, 0x0000000000401000 in _start ()
(gdb) info registers rax rbx
rax            0x0                 0
rbx            0x0                 0
(gdb) stepi
0x0000000000401005 in _start ()
(gdb) info registers rax rbx
rax            0x5                 5
rbx            0x0                 0
(gdb) stepi
0x0000000000401009 in _start ()
(gdb) info registers rax rbx
rax            0xf                 15
rbx            0x0                 0
(gdb) stepi
0x000000000040100c in _start ()
(gdb) info registers rax rbx
rax            0xf                 15
rbx            0xf                 15
(gdb) stepi
0x0000000000401010 in ?? ()
(gdb) info registers rax rbx
rax            0xd                 13
rbx            0xf                 15
(gdb) stepi

Program received signal SIGSEGV, Segmentation fault.
```

### Step by step

| Step | RAX | RBX | What the CPU just did |
|---|---|---|---|
| Start | 0 | 0 | Stopped at `_start`, nothing has run yet |
| 1 | **5** | 0 | `mov rax, 5` put 5 into RAX |
| 2 | **15** | 0 | `add rax, 10` added 10 |
| 3 | 15 | **15** | `mov rbx, rax` copied RAX into RBX |
| 4 | **13** | 15 | `sub rax, 2` subtracted 2 |
| 5 | - | - | Crash: Segmentation fault |

### Understanding the numbers

- `0xf` and `15` are the **same value**: hexadecimal and decimal. (`f` in hex = 15.)
- `0xd` and `13` are also the same.
- Addresses like `0x401005` show where the CPU is in memory. They jump forward by 5, 4, 3, and 4 bytes because each instruction has a different size.
- `in _start` means the CPU is still inside your program. `in ??` means it has gone past your code and GDB no longer recognizes where it is.

---

## 6. Why the Segmentation Fault Happens

The program has only 4 instructions and **no exit instruction**. After `sub rax, 2` the CPU keeps going into the memory after your code, which is full of zero bytes.

Zero bytes happen to decode as this instruction:

```
add %al,(%rax)
```

That means "write a value into the memory address stored in RAX". At that moment **RAX = 13**, so the CPU tries to write to address `13`. Your program is not allowed to touch that address, so the operating system stops it with **SIGSEGV (segmentation fault)**.

**This is normal for this exercise.** The registers already held the correct values (RAX = 13, RBX = 15) before the crash.

### Optional: exit cleanly

Add this to the end of `Practical1.asm`:

```nasm
    mov rax, 60       ; syscall number for exit
    xor rdi, rdi      ; exit code 0
    syscall
```

Re-assemble and re-link, and the program ends with `exited normally` instead of crashing.

> If you add this, stop stepping after the `sub` instruction to see the final values. The exit code overwrites RAX with 60.

---

## 7. Graphical View (TUI Mode)

GDB has a split-screen **TUI (text user interface)** that shows the code and registers live.

```
gdb ./practical1
(gdb) layout regs       # code window + registers window
(gdb) break _start
(gdb) run
(gdb) si                # step one instruction, repeat as needed
```

| Command | What it shows |
|---|---|
| `layout asm` | Only the assembly code window |
| `layout regs` | Code window plus registers (best for screenshots) |
| `disassemble` | Instructions in the normal screen, `=>` marks the current one |
| `x/4i $rip` | The next 4 instructions to run |

**Tips:**

- Leave split-screen mode with `Ctrl+X`, then `A`
- If the screen looks messy, press `Ctrl+L` to redraw
- Take your screenshot right after `sub rax, 2` and before the crash, so one image shows RAX = 13 and RBX = 15

---

## 8. Reading the Code Window

Example of the `layout asm` window after the crash:

```
B+ 0x401000 <_start>     mov    $0x5,%eax
   0x401005 <_start+5>   add    $0xa,%rax
   0x401009 <_start+9>   mov    %rax,%rbx
   0x40100c <_start+12>  sub    $0x2,%rax
 > 0x401010              add    %al,(%rax)
   0x401012              add    %al,(%rax)
   ...
```

| Part | Meaning |
|---|---|
| `B+` | The breakpoint set at `_start` |
| First 4 lines | **Your actual program** |
| `>` highlighted line | The instruction the CPU is on right now (`0x401010`) |
| All the `add %al,(%rax)` lines | **Not your code.** Empty bytes after your program, shown by GDB as instructions |

Your 4 instructions side by side:

| In GDB (AT&T style) | In your source (Intel style) |
|---|---|
| `mov $0x5,%eax` | `mov rax, 5` |
| `add $0xa,%rax` | `add rax, 10` (`0xa` = 10) |
| `mov %rax,%rbx` | `mov rbx, rax` |
| `sub $0x2,%rax` | `sub rax, 2` |

---

## 9. Intel vs AT&T Syntax

GDB shows **AT&T** syntax by default. NASM source files use **Intel** syntax. They describe the same instruction:

| | Intel (your file) | AT&T (GDB default) |
|---|---|---|
| Operand order | `mov destination, source` | `mov source, destination` |
| Numbers | `5` | `$0x5` (`$` marks a number, `0x` means hex) |
| Registers | `rax` | `%rax` (`%` marks a register) |

To make GDB show Intel syntax:

```
(gdb) set disassembly-flavor intel
```

To make it permanent:

```bash
echo "set disassembly-flavor intel" > ~/.gdbinit
```

---

## 10. Why `mov rax, 5` Shows as `mov $0x5,%eax`

There are two separate things going on.

### 1. Different writing style

This is just AT&T vs Intel notation (see the table above). `mov $0x5,%eax` reads as "move the number 5 into eax".

### 2. `eax` instead of `rax`

- `rax` is the full 64-bit register.
- `eax` is the lower 32 bits of the same register.

On x86-64, writing to a 32-bit register like `eax` **automatically sets the upper 32 bits of `rax` to zero**. So these give the same result for a small positive number:

```
mov eax, 5     ->  rax = 0x0000000000000005
mov rax, 5     ->  rax = 0x0000000000000005
```

NASM notices this and picks the `eax` form because it is a **shorter instruction**:

| Instruction | Machine code | Size |
|---|---|---|
| `mov eax, 5` | `b8 05 00 00 00` | 5 bytes |
| `mov rax, 5` | `48 c7 c0 05 00 00 00` | 7 bytes |

You can see this in the addresses: the first instruction spans `0x401000` to `0x401005`, which is 5 bytes.

The other instructions (`add rax, 10`, `mov rbx, rax`, `sub rax, 2`) do not get this shortcut, so they still show `%rax` and `%rbx`.

---

## 11. Quick Command Cheat Sheet

| Task | Command |
|---|---|
| Assemble | `nasm -f elf64 -g -F dwarf Practical1.asm -o practical1.o` |
| Link | `ld practical1.o -o practical1` |
| Start GDB | `gdb ./practical1` |
| Stop at the start | `break _start` |
| Run | `run` |
| Step one instruction | `stepi` or `si` |
| Show registers | `info registers rax rbx` |
| Print a register (decimal) | `p $rax` |
| Print a register (hex) | `p/x $rax` |
| Show disassembly | `disassemble` |
| Next 4 instructions | `x/4i $rip` |
| Intel syntax | `set disassembly-flavor intel` |
| Split-screen view | `layout regs` |
| Leave split-screen | `Ctrl+X`, then `A` |
| Redraw screen | `Ctrl+L` |

---

## 12. Summary

- The program puts 5 in `rax`, adds 10, copies the result to `rbx`, then subtracts 2 from `rax`.
- Final values: **RAX = 13**, **RBX = 15**.
- You must **assemble with `nasm`, then link with `ld`** before debugging.
- `stepi` runs one instruction at a time, and `info registers` shows the results.
- `layout regs` gives a graphical split-screen view of code and registers.
- The **segmentation fault** at the end happens because the program has no exit instruction, so the CPU runs into empty memory. It is expected and harmless here.
- GDB shows AT&T syntax by default, while NASM uses Intel syntax. Use `set disassembly-flavor intel` to match your source.
- `mov rax, 5` appears as `mov $0x5,%eax` because NASM picks the shorter 32-bit form, which gives the same result.
