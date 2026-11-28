// Nearest-neighbour cloth/fold renderer. Width and height must fit signed 16-bit values.
.text
.p2align 4
.globl _PFWarpFrameAsm
_PFWarpFrameAsm:
.cfi_startproc
    testl %edx,%edx
    jz Lwarp_return
    testl %ecx,%ecx
    jz Lwarp_return
    pushq %rbp
    .cfi_def_cfa_offset 16
    .cfi_offset %rbp,-16
    pushq %rbx
    .cfi_def_cfa_offset 24
    .cfi_offset %rbx,-24
    pushq %r12
    .cfi_def_cfa_offset 32
    .cfi_offset %r12,-32
    pushq %r13
    .cfi_def_cfa_offset 40
    .cfi_offset %r13,-40
    pushq %r14
    .cfi_def_cfa_offset 48
    .cfi_offset %r14,-48
    pushq %r15
    .cfi_def_cfa_offset 56
    .cfi_offset %r15,-56
    subq $24,%rsp
    .cfi_def_cfa_offset 80
    movq %rdi,%r12
    movq %rsi,%r13
    movl %edx,%r14d
    movl %ecx,%r15d
    movl $240,%eax
    cmpl %eax,%r8d
    cmoval %eax,%r8d
    movl %r8d,%ebx
    movl $80,%eax
    cmpl %eax,%r8d
    cmovbl %r8d,%eax
    shrl $1,%eax
    movl %eax,(%rsp) // amplitude
    movl %r8d,%eax
    subl $80,%eax
    movl $0,%edx
    cmovsl %edx,%eax
    movl $80,%edx
    cmpl %edx,%eax
    cmovgl %edx,%eax
    imull $6,%eax
    addl $256,%eax
    movl %eax,4(%rsp) // inverse scale, Q8
    movl %r14d,%eax
    shrl $1,%eax
    movl %eax,8(%rsp)
    movl %r15d,%eax
    shrl $1,%eax
    movl %eax,12(%rsp)
    xorl %ebp,%ebp
Lwarp_row:
    movl %ebp,%eax
    subl 12(%rsp),%eax
    imull 4(%rsp),%eax
    sarl $8,%eax
    addl 12(%rsp),%eax
    cmpl %r15d,%eax
    jae Lwarp_blank
    imull %r14d,%eax
    leaq (%r12,%rax,4),%r10
    leal (%rbx,%rbx,2),%eax
    addl %ebp,%eax
    andl $127,%eax
    subl $64,%eax
    movl %eax,%edx
    negl %edx
    testl %eax,%eax
    cmovsl %edx,%eax
    subl $32,%eax
    imull (%rsp),%eax
    sarl $5,%eax
    addl 8(%rsp),%eax
    movl %eax,%r11d
    movl 8(%rsp),%edx
    negl %edx
    imull 4(%rsp),%edx
    movl %r14d,%ecx
Lwarp_pixel:
    movl %edx,%eax
    sarl $8,%eax
    addl %r11d,%eax
    movl $0xff203510,%esi
    cmpl %r14d,%eax
    jae Lwarp_store
    movl (%r10,%rax,4),%esi
Lwarp_store:
    movl %esi,(%r13)
    addq $4,%r13
    addl 4(%rsp),%edx
    decl %ecx
    jnz Lwarp_pixel
    jmp Lwarp_next
Lwarp_blank:
    movq %r13,%rdi
    movl %r14d,%ecx
    movl $0xff203510,%eax
    rep stosl
    movq %rdi,%r13
Lwarp_next:
    incl %ebp
    cmpl %r15d,%ebp
    jb Lwarp_row
    addq $24,%rsp
    .cfi_def_cfa_offset 56
    popq %r15
    .cfi_restore %r15
    .cfi_def_cfa_offset 48
    popq %r14
    .cfi_restore %r14
    .cfi_def_cfa_offset 40
    popq %r13
    .cfi_restore %r13
    .cfi_def_cfa_offset 32
    popq %r12
    .cfi_restore %r12
    .cfi_def_cfa_offset 24
    popq %rbx
    .cfi_restore %rbx
    .cfi_def_cfa_offset 16
    popq %rbp
    .cfi_restore %rbp
    .cfi_def_cfa_offset 8
Lwarp_return:
    ret
.cfi_endproc
