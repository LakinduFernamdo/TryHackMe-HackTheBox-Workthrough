# Assembly Beginner Guide: A Simple Counter Program

This guide explains a small x86-64 Linux assembly program, how to run it, and how to watch it work step by step with GDB.

---

## 1. The Program

Save this as `count.asm`:

```nasm
section .text
global _start

_start:
    xor rax, rax        ; Set RAX to 0

loop:
    inc rax             ; RAX = RAX + 1
    cmp rax, 5          ; Compare RAX with 5
    jnz loop            ; Jump to loop if the values are not equal

    ; Exit the program cleanly
    mov rax, 60         ; Linux x86-64 exit system call number
    xor rdi, rdi        ; Exit status = 0
    syscall
```

**What it does:** it counts from 1 up to 5, then exits.

---

## 2. Explanation, Piece by Piece

### The setup

```nasm
section .text
global _start
_start:
```

- `section .text` means "this part holds the program's instructions."
- `global _start` tells the system where the program begins.
- `_start:` is a **label**, a name for a spot in the code. Execution starts here.

### Registers

`rax` and `rdi` are **registers**. Think of them as tiny, super-fast variables built into the CPU.

### Step 1: Set RAX to 0

```nasm
xor rax, rax
```

XOR-ing a value with itself always gives 0, so this sets `rax = 0`. It is a common trick because it is faster than `mov rax, 0`.

### Step 2: The loop

```nasm
loop:
    inc rax
    cmp rax, 5
    jnz loop
```

- `inc rax` adds 1 to `rax`.
- `cmp rax, 5` compares `rax` with 5. The result is remembered in CPU **flags**.
- `jnz loop` means "jump if not zero": if the two values were **not equal**, jump back to `loop`.

How `rax` changes:

| Pass | rax after `inc` | Equal to 5? | Action |
|------|-----------------|-------------|--------|
| 1 | 1 | No | jump back |
| 2 | 2 | No | jump back |
| 3 | 3 | No | jump back |
| 4 | 4 | No | jump back |
| 5 | 5 | **Yes** | continue down |

### Step 3: Exit

```nasm
mov rax, 60
xor rdi, rdi
syscall
```

Without this, the program would run into random memory and crash. Here you ask the operating system to end the program:

- `mov rax, 60` puts 60 in `rax`. On 64-bit Linux, **60 means "exit"**.
- `xor rdi, rdi` sets `rdi = 0`, the exit status (0 means success).
- `syscall` hands control to the operating system, which does what you asked.

### Big picture

```
rax = 0
repeat: add 1, check if it's 5
when it's 5: exit
```

Roughly the same thing in C:

```c
int i = 0;
do {
    i++;
} while (i != 5);
return 0;
```

---

## 3. How to Run It

This program uses Linux system calls, so it runs on **Linux** (not directly on Windows or Mac).

### Step 1: Install NASM and the linker

```bash
sudo apt update
sudo apt install nasm binutils
```

On Fedora: `sudo dnf install nasm binutils`

### Step 2: Save your code

```bash
nano count.asm
```

Paste the code, then press `Ctrl+O`, `Enter` to save, and `Ctrl+X` to exit.

### Step 3: Assemble, link, run

```bash
nasm -f elf64 count.asm -o count.o
ld count.o -o count
./count
```

- `nasm` turns your text into machine code (`count.o`).
- `ld` turns that into a runnable program (`count`).
- `./count` runs it.

### Step 4: Check the result

The program prints nothing, so check the exit status:

```bash
echo $?
```

You should see `0`.

### No Linux?

- **Windows:** run `wsl --install` in PowerShell, then follow the steps above inside Ubuntu.
- **Mac:** this exact code will not run natively. Use a Linux virtual machine or an online Linux environment.

### Common errors

| Error | Meaning / Fix |
|-------|---------------|
| `nasm: command not found` | NASM is not installed. Redo Step 1. |
| `Segmentation fault` | The exit part of the code is missing or mistyped. |

### Experiments

- Change `5` to `10` and rebuild.
- Replace `xor rdi, rdi` with `mov rdi, 7`, rebuild, run, then `echo $?`. You should see `7`.

---

## 4. Debugging with GDB

GDB lets you pause the program and watch `rax` change after each instruction.

### Step 1: Install GDB

```bash
sudo apt install gdb
```

### Step 2: Rebuild with debug info

Add `-g -F dwarf` so GDB can show your source lines:

```bash
nasm -f elf64 -g -F dwarf count.asm -o count.o
ld count.o -o count
```

### Step 3: Start GDB

```bash
gdb ./count
```

You will see a `(gdb)` prompt. Type commands there.

### Step 4: Set a breakpoint and run

```
break _start
run
```

The program stops at the very first instruction, before anything has run.

### Step 5: Step through and watch rax

```
stepi
info registers rax
```

- `stepi` (or `si`) runs **one instruction**.
- `info registers rax` shows the current value of `rax`.
- Pressing **Enter** alone repeats the last command.

### See everything at once

```
layout regs
```

This opens a split screen with registers and code, updating as you step. Press `Ctrl+X` then `A` to leave it.

### What you should see

| After this instruction | rax |
|---|---|
| `xor rax, rax` | 0 |
| `inc rax` (1st time) | 1 |
| `cmp rax, 5` | 1 (unchanged, only flags change) |
| `jnz loop` | jumps back |
| `inc rax` (2nd time) | 2 |
| ... | ... |
| `inc rax` (5th time) | 5 |

On the 5th pass, `jnz` does **not** jump, and the program continues to the exit code.

### Skip past the loop

First list the instructions and their addresses:

```
disassemble
```

Pick the address of the instruction right after `jnz loop` (the `mov rax, 60` line), then:

```
break *ADDRESS
continue
info registers rax
```

Replace `ADDRESS` with the real address shown (for example `0x401000+12`, or the full address from `disassemble`). You should see `rax = 5`.

> Note: with this exact code, that instruction sits 12 bytes after `_start`, so `break *_start+12` also works.

### Check the flags

Right after the final `cmp`, run:

```
p $eflags
```

You will see `ZF` (the zero flag) is set. That is exactly why `jnz` stops jumping.

### Useful GDB commands

| Command | What it does |
|---|---|
| `break _start` | pause at the start |
| `run` | start the program |
| `si` | run one instruction |
| `info registers` | show all registers |
| `info registers rax` | show only rax |
| `p $rax` | print rax |
| `p $eflags` | show the flags |
| `disassemble` | list instructions with addresses |
| `layout regs` | split screen with live registers |
| `continue` | run until next breakpoint or the end |
| `quit` | leave GDB |

---

## 5. Quick Cheat Sheet

| Instruction | Meaning |
|---|---|
| `xor rax, rax` | set rax to 0 |
| `inc rax` | add 1 to rax |
| `cmp a, b` | compare a and b (sets flags) |
| `jnz label` | jump to label if not equal |
| `mov rax, 60` | put 60 in rax (exit syscall number) |
| `syscall` | ask the OS to do the job in rax |

Happy learning!
