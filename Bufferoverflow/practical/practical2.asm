section .text
global _start

_start:
    xor rax, rax        
loop:
    inc rax             
    cmp rax, 5          
    jnz loop            

   
    mov rax, 60         
    xor rdi, rdi        
    syscall