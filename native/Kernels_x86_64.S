// Mach-O / System V x86-64 ABI. SSE2 only (baseline on x86-64).
.text
.p2align 4
.globl _PFCanRemoveAsm
_PFCanRemoveAsm:
.cfi_startproc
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

.cfi_endproc
.p2align 4
.globl _PFFillPixelsAsm
_PFFillPixelsAsm:
.cfi_startproc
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
.cfi_endproc
.p2align 4
.globl _PFIntersectionAsm
_PFIntersectionAsm:
.cfi_startproc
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

.cfi_endproc
.p2align 4
.globl _PFCardAcceptAsm
_PFCardAcceptAsm:
.cfi_startproc
    // rdi points to PFCardMove (eight bytes). Only caller-saved registers change.
    xorl %eax,%eax
    movzbl 6(%rdi),%ecx
    cmpl $1,%ecx
    je Lcard_foundation
    cmpl $2,%ecx
    je Lcard_cell
    cmpb $0,7(%rdi)
    je Lcard_tableau
    movzbl 4(%rdi),%ecx
    cmpb 5(%rdi),%cl
    ja Lcard_done
Lcard_tableau:
    movzbl 2(%rdi),%ecx
    testl %ecx,%ecx
    jz Lcard_empty
    movzbl (%rdi),%edx
    incl %edx
    cmpl %edx,%ecx
    jne Lcard_done
    // Suit encoding: 0/3 black, 1/2 red. Parity of the low two bits is the color.
    movzbl 1(%rdi),%eax
    movzbl 3(%rdi),%edx
    xorl %edx,%eax
    movl %eax,%edx
    shrl $1,%edx
    xorl %edx,%eax
    andl $1,%eax
    ret
Lcard_empty:
    cmpb $0,7(%rdi)
    jne Lcard_yes
    cmpb $13,(%rdi)
    sete %al
    ret
Lcard_foundation:
    cmpb $1,4(%rdi)
    jne Lcard_done
    movzbl 1(%rdi),%ecx
    cmpb 3(%rdi),%cl
    jne Lcard_done
    movzbl 2(%rdi),%ecx
    incl %ecx
    cmpb (%rdi),%cl
    sete %al
    ret
Lcard_cell:
    cmpb $0,2(%rdi)
    jne Lcard_done
    cmpb $1,4(%rdi)
    sete %al
Lcard_done:
    ret
Lcard_yes:
    movl $1,%eax
    ret

.cfi_endproc
.p2align 4
.globl _PFXorBytesAsm
_PFXorBytesAsm:
.cfi_startproc
    cmpq $16,%rdx
    jb Lxor_tail
Lxor_vector:
    movdqu (%rdi),%xmm0
    movdqu (%rsi),%xmm1
    pxor %xmm1,%xmm0
    movdqu %xmm0,(%rdi)
    addq $16,%rdi
    addq $16,%rsi
    subq $16,%rdx
    cmpq $16,%rdx
    jae Lxor_vector
Lxor_tail:
    testq %rdx,%rdx
    jz Lxor_done
Lxor_byte:
    movb (%rsi),%al
    xorb %al,(%rdi)
    incq %rsi
    incq %rdi
    decq %rdx
    jnz Lxor_byte
Lxor_done:
    ret
.cfi_endproc
