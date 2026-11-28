// Mach-O / System V x86-64 ABI. SSE2 only (baseline on x86-64).
// No CPUID-dependent extensions, privileged instructions or heap allocation.
.text
.p2align 4
.globl _PFCanRemoveAsm
_PFCanRemoveAsm:
    // rdi=above, rsi=left, rdx=right, rcx=present, each three uint64s.
    movdqu (%rcx), %xmm0
    movq 16(%rcx), %rax
    movdqu (%rdi), %xmm1
    pand %xmm0, %xmm1
    movq %xmm1, %r8
    psrldq $8, %xmm1
    movq %xmm1, %r9
    orq %r8, %r9
    movq 16(%rdi), %r8
    andq %rax, %r8
    orq %r8, %r9
    jnz Lblocked
    movdqu (%rsi), %xmm1
    pand %xmm0, %xmm1
    movq %xmm1, %r8
    psrldq $8, %xmm1
    movq %xmm1, %r9
    orq %r8, %r9
    movq 16(%rsi), %r8
    andq %rax, %r8
    orq %r8, %r9
    jz Lfree
    movdqu (%rdx), %xmm1
    pand %xmm0, %xmm1
    movq %xmm1, %r8
    psrldq $8, %xmm1
    movq %xmm1, %r9
    orq %r8, %r9
    movq 16(%rdx), %r8
    andq %rax, %r8
    orq %r8, %r9
    setz %al
    movzbl %al, %eax
    ret
Lblocked:
    xorl %eax, %eax
    ret
Lfree:
    movl $1, %eax
    ret

.p2align 4
.globl _PFFillPixelsAsm
_PFFillPixelsAsm:
    // rdi=destination, esi=RGBA pixel, rdx=pixel count. Unaligned is allowed.
    movd %esi, %xmm0
    pshufd $0, %xmm0, %xmm0
    cmpq $4, %rdx
    jb Ltail
Lfour:
    movdqu %xmm0, (%rdi)
    addq $16, %rdi
    subq $4, %rdx
    cmpq $4, %rdx
    jae Lfour
Ltail:
    testq %rdx, %rdx
    jz Ldone
Lone:
    movl %esi, (%rdi)
    addq $4, %rdi
    decq %rdx
    jnz Lone
Ldone:
    ret

// Microscope trace: output contains the actual RAX, RCX, R8 values below.
.p2align 4
.globl _PFIntersectionAsm
_PFIntersectionAsm:
    movq (%rdi), %rax
    andq (%rsi), %rax
    movq 8(%rdi), %rcx
    andq 8(%rsi), %rcx
    movq 16(%rdi), %r8
    andq 16(%rsi), %r8
    movq %rax, (%rdx)
    movq %rcx, 8(%rdx)
    movq %r8, 16(%rdx)
    ret
