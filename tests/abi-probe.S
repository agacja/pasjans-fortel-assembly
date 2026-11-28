// Test-only call wrapper: callee-saved registers, DF and MXCSR control bits.
.text
.globl _PFAuditCall
_PFAuditCall:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40,%rsp
    movq %rdi,0(%rsp)
    stmxcsr 8(%rsp)
    movq %rsi,%r10
    movq 0(%r10),%rdi
    movq 8(%r10),%rsi
    movq 16(%r10),%rdx
    movq 24(%r10),%rcx
    movq 32(%r10),%r8
    movq 40(%r10),%r9
    movl $0x12345671,%ebp
    movl $0x12345672,%ebx
    movl $0x12345673,%r12d
    movl $0x12345674,%r13d
    movl $0x12345675,%r14d
    movl $0x12345676,%r15d
    callq *0(%rsp)
    xorl %eax,%eax
    cmpq $0x12345671,%rbp
    sete %al
    cmpq $0x12345672,%rbx
    sete %cl
    andb %cl,%al
    cmpq $0x12345673,%r12
    sete %cl
    andb %cl,%al
    cmpq $0x12345674,%r13
    sete %cl
    andb %cl,%al
    cmpq $0x12345675,%r14
    sete %cl
    andb %cl,%al
    cmpq $0x12345676,%r15
    sete %cl
    andb %cl,%al
    pushfq
    popq %rdx
    cld
    testl $1024,%edx
    sete %cl
    andb %cl,%al
    stmxcsr 12(%rsp)
    movl 8(%rsp),%edx
    xorl 12(%rsp),%edx
    testl $0xffc0,%edx
    sete %cl
    andb %cl,%al
    ldmxcsr 8(%rsp)
    addq $40,%rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
