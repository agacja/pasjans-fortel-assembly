// Ucieczka Fortela. x86-64/SSE2, main thread, one active overlay.
.text
.macro ENTER
 pushq %rbp
 .cfi_def_cfa_offset 16
 .cfi_offset %rbp,-16
 movq %rsp,%rbp
 .cfi_def_cfa_register %rbp
 pushq %rbx
 .cfi_offset %rbx,-24
 pushq %r12
 .cfi_offset %r12,-32
 pushq %r13
 .cfi_offset %r13,-40
 pushq %r14
 .cfi_offset %r14,-48
 pushq %r15
 .cfi_offset %r15,-56
 subq $(8),%rsp
.endm
.macro LEAVE
 .cfi_remember_state
 addq $(8),%rsp
 popq %r15
 .cfi_restore %r15
 popq %r14
 .cfi_restore %r14
 popq %r13
 .cfi_restore %r13
 popq %r12
 .cfi_restore %r12
 popq %rbx
 .cfi_restore %rbx
 popq %rbp
 .cfi_restore %rbp
 .cfi_def_cfa %rsp,8
 ret
 .cfi_restore_state
.endm
.macro MSG selector
 movq S_\selector(%rip),%rsi
 callq _objc_msgSend
.endm
.macro RECT source
 subq $(32),%rsp
 movdqu \source(%rip),%xmm14
 movdqu \source+16(%rip),%xmm15
 movdqu %xmm14,(%rsp)
 movdqu %xmm15,16(%rsp)
.endm
.macro ENDRECT
 addq $(32),%rsp
.endm

// Register classes and cache selectors once.
_pfa_initialize:
.cfi_startproc
 ENTER
 cmpq $0,V_viewClass(%rip)
 jne Linit_done
 leaq selector_table(%rip),%r12
Lsel_loop:
 movq (%r12),%rdi
 testq %rdi,%rdi
 jz Lclasses
 callq _sel_registerName
 movq 8(%r12),%rcx
 movq %rax,(%rcx)
 addq $16,%r12
 jmp Lsel_loop
Lclasses:
 leaq class_table(%rip),%r12
Lclass_loop:
 movq (%r12),%rdi
 testq %rdi,%rdi
 jz Lmake_view
 callq _objc_getClass
 movq 8(%r12),%rcx
 movq %rax,(%rcx)
 addq $16,%r12
 jmp Lclass_loop
Lmake_view:
 movq C_NSView(%rip),%rdi
 leaq name_view(%rip),%rsi
 xorl %edx,%edx
 callq _objc_allocateClassPair
 movq %rax,V_viewClass(%rip)
 movq %rax,%rbx
 movq %rbx,%rdi
 movq S_draw(%rip),%rsi
 leaq _pfa_draw(%rip),%rdx
 leaq type_rect(%rip),%rcx
 callq _class_addMethod
 movq %rbx,%rdi
 movq S_tick(%rip),%rsi
 leaq _pfa_tick(%rip),%rdx
 leaq type_object(%rip),%rcx
 callq _class_addMethod
 movq %rbx,%rdi
 movq S_key(%rip),%rsi
 leaq _pfa_key(%rip),%rdx
 leaq type_object(%rip),%rcx
 callq _class_addMethod
 movq %rbx,%rdi
 movq S_cancel(%rip),%rsi
 leaq _pfa_finish(%rip),%rdx
 leaq type_object(%rip),%rcx
 callq _class_addMethod
 movq %rbx,%rdi
 movq S_firstResponder(%rip),%rsi
 leaq _pfa_yes(%rip),%rdx
 leaq type_bool(%rip),%rcx
 callq _class_addMethod
 movq %rbx,%rdi
 callq _objc_registerClassPair
 movq C_NSWindow(%rip),%rdi
 leaq name_window(%rip),%rsi
 xorl %edx,%edx
 callq _objc_allocateClassPair
 movq %rax,V_windowClass(%rip)
 movq %rax,%rbx
 movq %rbx,%rdi
 movq S_canKey(%rip),%rsi
 leaq _pfa_yes(%rip),%rdx
 leaq type_bool(%rip),%rcx
 callq _class_addMethod
 movq %rbx,%rdi
 callq _objc_registerClassPair
Linit_done:
 LEAVE
.cfi_endproc
_pfa_yes:
.cfi_startproc
 movl $1,%eax
 ret

// C UTF-8 string -> owned CFString (toll-free bridged to NSString).
.cfi_endproc
_pfa_string:
.cfi_startproc
 movq %rdi,%rsi
 xorl %edi,%edi
 movl $0x08000100,%edx
 jmp _CFStringCreateWithCString

// Resource basename -> owned CGImage, or NULL. The decoder is system AppKit.
.cfi_endproc
_pfa_resource:
.cfi_startproc
 ENTER
 xorl %ebx,%ebx
 xorl %r13d,%r13d
 xorl %r14d,%r14d
 callq _pfa_string
 movq %rax,%r12
 testq %rax,%rax
 jz Lresource_release
 leaq ext_png(%rip),%rdi
 callq _pfa_string
 movq %rax,%r13
 testq %rax,%rax
 jz Lresource_release
 movq C_NSBundle(%rip),%rdi
 MSG bundle
 movq %rax,%rdi
 movq %r12,%rdx
 movq %r13,%rcx
 MSG resource
 movq %rax,%r14
 testq %rax,%rax
 jz Lresource_release
 movq C_NSImage(%rip),%rdi
 MSG alloc
 movq %rax,%rdi
 movq %r14,%rdx
 MSG imageFile
 movq %rax,%rbx
 movq %rax,%rdi
 xorl %edx,%edx
 xorl %ecx,%ecx
 xorl %r8d,%r8d
 MSG cgimage
 movq %rax,%r14
 testq %rax,%rax
 jz Lresource_release
 movq %rax,%rdi
 callq _CGImageRetain
Lresource_release:
 movq %rbx,%rdi
 MSG release
 movq %r12,%rdi
 testq %rdi,%rdi
 jz Lresource_extension
 callq _CFRelease
Lresource_extension:
 movq %r13,%rdi
 testq %rdi,%rdi
 jz Lresource_done
 callq _CFRelease
Lresource_done:
 movq %r14,%rax
 LEAVE

// CGContextDrawImage helper. rdi=context, rsi=image; xmm0..3=x,y,w,h.
.cfi_endproc
_pfa_image_rect:
.cfi_startproc
 subq $40,%rsp
 .cfi_def_cfa_offset 48
 movsd %xmm0,(%rsp)
 movsd %xmm1,8(%rsp)
 movsd %xmm2,16(%rsp)
 movsd %xmm3,24(%rsp)
 callq _CGContextDrawImage
 addq $40,%rsp
 .cfi_def_cfa_offset 8
 ret

// Create a rounded rectangle path from x/y/w/h in xmm0..3, radius xmm4.
.cfi_endproc
_pfa_round_path:
.cfi_startproc
 subq $40,%rsp
 .cfi_def_cfa_offset 48
 movsd %xmm0,(%rsp)
 movsd %xmm1,8(%rsp)
 movsd %xmm2,16(%rsp)
 movsd %xmm3,24(%rsp)
 movapd %xmm4,%xmm0
 movapd %xmm4,%xmm1
 xorl %edi,%edi
 callq _CGPathCreateWithRoundedRect
 addq $40,%rsp
 .cfi_def_cfa_offset 8
 ret

// Setup a fixed 256 x 256 RGBA bitmap context on caller-owned static storage.
.cfi_endproc
_pfa_bitmap:
.cfi_startproc
 ENTER
 movq %rdi,%r12
 callq _CGColorSpaceCreateDeviceRGB
 testq %rax,%rax
 jz Lbitmap_done
 movq %rax,%r13
 subq $16,%rsp
 movq $1,(%rsp) // kCGImageAlphaPremultipliedLast, default byte order
 movq %r12,%rdi
 movl $256,%esi
 movl $256,%edx
 movl $8,%ecx
 movl $1024,%r8d
 movq %r13,%r9
 callq _CGBitmapContextCreate
 movq %rax,%r12
 addq $16,%rsp
 movq %r13,%rdi
 callq _CGColorSpaceRelease
 movq %r12,%rax
Lbitmap_done:
 LEAVE

.cfi_endproc
.globl _PFParadeStart
_PFParadeStart:
.cfi_startproc
 ENTER
 cmpl $0,V_active(%rip)
 jne Lstart_busy
 movq %rdi,%r12 // main window
 movq %rsi,%r13 // dog NSImage
 movl %edx,V_mode(%rip)
 movq %rcx,%r14 // callback owner
 callq _pfa_initialize
 movl $1,V_active(%rip)
 movl $0,V_frame(%rip)
 movq $0,V_t(%rip)
 movl $0,V_block(%rip)
 movq %r14,%rdi
 MSG retain
 movq %rax,V_owner(%rip)
 movq %r12,%rdi
 MSG screen
 testq %rax,%rax
 jnz Lhave_screen
 movq C_NSScreen(%rip),%rdi
 MSG mainScreen
Lhave_screen:
 movq %rax,%rsi
 leaq V_screenRect(%rip),%rdi
 movq S_visibleFrame(%rip),%rdx
 callq _objc_msgSend_stret
 movq %r12,%rsi
 leaq V_gameRect(%rip),%rdi
 movq S_frame(%rip),%rdx
 callq _objc_msgSend_stret
 movsd V_screenRect+16(%rip),%xmm0
 movsd %xmm0,V_width(%rip)
 movsd %xmm0,V_viewRect+16(%rip)
 movsd V_screenRect+24(%rip),%xmm0
 movsd %xmm0,V_height(%rip)
 movsd %xmm0,V_viewRect+24(%rip)
 movsd V_gameRect+16(%rip),%xmm0
 mulsd K_half(%rip),%xmm0
 addsd V_gameRect(%rip),%xmm0
 subsd V_screenRect(%rip),%xmm0
 movsd %xmm0,V_homeX(%rip)
 movsd V_gameRect+24(%rip),%xmm0
 mulsd K_half(%rip),%xmm0
 addsd V_gameRect+8(%rip),%xmm0
 subsd V_screenRect+8(%rip),%xmm0
 movsd %xmm0,V_homeY(%rip)
 // Decode the dog photograph once into the source pixel buffer.
 movq %r13,%rdi
 xorl %edx,%edx
 xorl %ecx,%ecx
 xorl %r8d,%r8d
 MSG cgimage
 testq %rax,%rax
 jz Lstart_fail
 movq %rax,%r15
 leaq V_sourcePixels(%rip),%rdi
 callq _pfa_bitmap
 testq %rax,%rax
 jz Lstart_fail
 movq %rax,%rbx
 movq %rax,%rdi
 movq %r15,%rsi
 xorpd %xmm0,%xmm0
 xorpd %xmm1,%xmm1
 movsd K_256(%rip),%xmm2
 movapd %xmm2,%xmm3
 callq _pfa_image_rect
 movq %rbx,%rdi
 callq _CGContextRelease
 leaq V_pixels(%rip),%rdi
 callq _pfa_bitmap
 movq %rax,V_bitmap(%rip)
 testq %rax,%rax
 jz Lstart_fail
 callq _pfa_mosaic
 cmpq $0,V_photoImage(%rip)
 je Lstart_fail
 callq _pfa_create_paths
 testl %eax,%eax
 jz Lstart_fail
 // Decode the eight sprites once.
 leaq sprite_cards(%rip),%r15
 cmpl $0,V_mode(%rip)
 je Lsprite_kind
 leaq sprite_tiles(%rip),%r15
Lsprite_kind:
 xorl %ebx,%ebx
 leaq V_sprites(%rip),%r14
Lsprite_load:
 movq (%r15,%rbx,8),%rdi
 callq _pfa_resource
 movq %rax,(%r14,%rbx,8)
 testq %rax,%rax
 jz Lstart_fail
 incl %ebx
 cmpl $8,%ebx
 jb Lsprite_load
 // Overlay view and borderless window.
 movq V_viewClass(%rip),%rdi
 MSG alloc
 movq %rax,%rdi
 RECT V_viewRect
 MSG initFrame
 ENDRECT
 movq %rax,V_view(%rip)
 testq %rax,%rax
 jz Lstart_fail
 movq V_windowClass(%rip),%rdi
 MSG alloc
 movq %rax,%rdi
 xorl %edx,%edx
 movl $2,%ecx // NSBackingStoreBuffered
 xorl %r8d,%r8d
 RECT V_screenRect
 MSG initWindow
 ENDRECT
 movq %rax,V_window(%rip)
 testq %rax,%rax
 jz Lstart_fail
 movq %rax,%rdi
 xorl %edx,%edx
 MSG releasedClosed
 movq V_window(%rip),%rdi
 xorl %edx,%edx
 MSG opaque
 movq V_window(%rip),%rdi
 xorl %edx,%edx
 MSG shadow
 movq C_NSColor(%rip),%rdi
 MSG clearColor
 movq V_window(%rip),%rdi
 movq %rax,%rdx
 MSG background
 movq V_window(%rip),%rdi
 movl $3,%edx // NSFloatingWindowLevel
 MSG level
 movq V_window(%rip),%rdi
 movq V_view(%rip),%rdx
 MSG content
 // Stop button.
 movq C_NSButton(%rip),%rdi
 MSG alloc
 movq %rax,%rdi
 movsd V_height(%rip),%xmm0
 subsd K_42(%rip),%xmm0
 movsd %xmm0,V_buttonRect+8(%rip)
 RECT V_buttonRect
 MSG initFrame
 ENDRECT
 movq %rax,%rbx
 testq %rax,%rax
 jz Lstart_fail
 leaq text_stop(%rip),%rdi
 callq _pfa_string
 movq %rax,%r12
 testq %rax,%rax
 jz Lstart_button_fail
 movq %rbx,%rdi
 movq %rax,%rdx
 MSG title
 movq %r12,%rdi
 callq _CFRelease
 movq %rbx,%rdi
 movl $1,%edx
 MSG bezel
 movq %rbx,%rdi
 movq V_view(%rip),%rdx
 MSG target
 movq %rbx,%rdi
 movq S_cancel(%rip),%rdx
 MSG action
 movq V_view(%rip),%rdi
 movq %rbx,%rdx
 MSG addSubview
 movq %rbx,%rdi
 MSG release
 // Time is monotonic; late frames are skipped and duration stays ten seconds.
 leaq V_timebase(%rip),%rdi
 callq _mach_timebase_info
 movl V_timebase(%rip),%eax
 cvtsi2sdq %rax,%xmm0
 movl V_timebase+4(%rip),%eax
 cvtsi2sdq %rax,%xmm1
 divsd %xmm1,%xmm0
 divsd K_billion(%rip),%xmm0
 movsd %xmm0,V_secondsPerTick(%rip)
 callq _mach_absolute_time
 movq %rax,V_startTick(%rip)
 callq _pfa_bounds
 movq V_window(%rip),%rdi
 xorl %edx,%edx
 #ifndef PF_PARADE_TESTING
 MSG orderFront
 #endif
 movq V_window(%rip),%rdi
 movq V_view(%rip),%rdx
 MSG makeFirst
 movq C_NSTimer(%rip),%rdi
 movsd K_interval(%rip),%xmm0
 movq V_view(%rip),%rdx
 movq S_tick(%rip),%rcx
 xorl %r8d,%r8d
 movl $1,%r9d
 MSG timer
 testq %rax,%rax
 jz Lstart_fail
 movq %rax,%rdi
 MSG retain
 movq %rax,V_timer(%rip)
 movq %rax,%rdi
 movsd K_tolerance(%rip),%xmm0
 MSG tolerance
 movl $1,%eax
 LEAVE
Lstart_button_fail:
 movq %rbx,%rdi
 MSG release
Lstart_fail:
 callq _PFParadeCancel
Lstart_busy:
 xorl %eax,%eax
 LEAVE

// Smooth movement through five desktop waypoints. xmm0 = progress [0,1].
// Returns x/y in xmm0/xmm1. No allocations or calls; scalar SSE2 arithmetic.
.cfi_endproc
_pfa_position:
.cfi_startproc
 maxsd K_zero(%rip),%xmm0
 minsd K_one(%rip),%xmm0
 comisd K_t22(%rip),%xmm0
 ja Lpos_second
 movsd V_homeX(%rip),%xmm2
 movsd V_homeY(%rip),%xmm3
 movsd K_165(%rip),%xmm4
 movsd V_height(%rip),%xmm5
 mulsd K_y74(%rip),%xmm5
 divsd K_t22(%rip),%xmm0
 jmp Lpos_interpolate
Lpos_second:
 comisd K_t56(%rip),%xmm0
 ja Lpos_third
 movsd K_165(%rip),%xmm2
 movsd V_height(%rip),%xmm3
 mulsd K_y74(%rip),%xmm3
 movsd V_width(%rip),%xmm4
 subsd K_165(%rip),%xmm4
 movsd V_height(%rip),%xmm5
 mulsd K_y57(%rip),%xmm5
 subsd K_t22(%rip),%xmm0
 divsd K_t34(%rip),%xmm0
 jmp Lpos_interpolate
Lpos_third:
 comisd K_t80(%rip),%xmm0
 ja Lpos_last
 movsd V_width(%rip),%xmm2
 subsd K_165(%rip),%xmm2
 movsd V_height(%rip),%xmm3
 mulsd K_y57(%rip),%xmm3
 movsd V_width(%rip),%xmm4
 mulsd K_x66(%rip),%xmm4
 movsd K_155(%rip),%xmm5
 subsd K_t56(%rip),%xmm0
 divsd K_t24(%rip),%xmm0
 jmp Lpos_interpolate
Lpos_last:
 movsd V_width(%rip),%xmm2
 mulsd K_x66(%rip),%xmm2
 movsd K_155(%rip),%xmm3
 movsd V_homeX(%rip),%xmm4
 movsd V_homeY(%rip),%xmm5
 subsd K_t80(%rip),%xmm0
 divsd K_t20(%rip),%xmm0
Lpos_interpolate:
 movapd %xmm0,%xmm6
 mulsd %xmm0,%xmm6
 mulsd K_two(%rip),%xmm0
 movsd K_three(%rip),%xmm7
 subsd %xmm0,%xmm7
 mulsd %xmm7,%xmm6 // smoothstep u*u*(3-2*u)
 subsd %xmm2,%xmm4
 subsd %xmm3,%xmm5
 mulsd %xmm6,%xmm4
 mulsd %xmm6,%xmm5
 addsd %xmm2,%xmm4
 addsd %xmm3,%xmm5
 movapd %xmm4,%xmm0
 movapd %xmm5,%xmm1
 ret
.cfi_endproc
.globl _PFParadePosition
_PFParadePosition:
.cfi_startproc
 ENTER
 movq %rdi,%r12
 callq _pfa_position
 movsd %xmm0,(%r12)
 movsd %xmm1,8(%r12)
 LEAVE

// A staggered procession follows the same curve. edi=index, xmm0=progress.
.cfi_endproc
_pfa_tile_position:
.cfi_startproc
 subq $8,%rsp
 .cfi_def_cfa_offset 16
 movl %edi,%r10d
 movapd %xmm0,%xmm13
 cvtsi2sdl %edi,%xmm8
 addsd K_one(%rip),%xmm8
 mulsd K_delay(%rip),%xmm8
 subsd %xmm8,%xmm0
 callq _pfa_position
 divsd K_t12(%rip),%xmm13
 minsd K_one(%rip),%xmm13
 maxsd K_zero(%rip),%xmm13
 cvtsi2sdl %r10d,%xmm8
 mulsd K_five(%rip),%xmm8
 addsd K_42(%rip),%xmm8
 mulsd %xmm13,%xmm8
 testl $1,%r10d
 jz Ltile_plus
 subsd %xmm8,%xmm1
 jmp Ltile_done
Ltile_plus:
 addsd %xmm8,%xmm1
Ltile_done:
 addq $8,%rsp
 .cfi_def_cfa_offset 8
 ret

// Bounds are minX,minY,maxX,maxY, including shadows and all eight sprites.
.cfi_endproc
_pfa_bounds:
.cfi_startproc
 ENTER
 movsd V_t(%rip),%xmm0
 callq _pfa_position
 movapd %xmm0,%xmm2
 movapd %xmm1,%xmm3
 subsd K_115(%rip),%xmm0
 subsd K_145(%rip),%xmm1
 addsd K_115(%rip),%xmm2
 addsd K_145(%rip),%xmm3
 movsd %xmm0,V_bounds(%rip)
 movsd %xmm1,V_bounds+8(%rip)
 movsd %xmm2,V_bounds+16(%rip)
 movsd %xmm3,V_bounds+24(%rip)
 xorl %r12d,%r12d
Lbounds_loop:
 movl %r12d,%edi
 movsd V_t(%rip),%xmm0
 callq _pfa_tile_position
 movapd %xmm0,%xmm2
 movapd %xmm1,%xmm3
 subsd K_40(%rip),%xmm0
 subsd K_45(%rip),%xmm1
 addsd K_40(%rip),%xmm2
 addsd K_45(%rip),%xmm3
 minsd V_bounds(%rip),%xmm0
 minsd V_bounds+8(%rip),%xmm1
 maxsd V_bounds+16(%rip),%xmm2
 maxsd V_bounds+24(%rip),%xmm3
 movsd %xmm0,V_bounds(%rip)
 movsd %xmm1,V_bounds+8(%rip)
 movsd %xmm2,V_bounds+16(%rip)
 movsd %xmm3,V_bounds+24(%rip)
 incl %r12d
 cmpl $8,%r12d
 jb Lbounds_loop
 LEAVE

// Six mosaic stages, ten frames apart.
.cfi_endproc
_pfa_mosaic:
.cfi_startproc
 ENTER
 movl V_frame(%rip),%eax
 xorl %edx,%edx
 movl $10,%ecx
 divl %ecx
 cmpl $5,%eax
 jbe Lblock_stage
 movl $5,%eax
Lblock_stage:
 movl %eax,%ecx
 movl $32,%r12d
 shrl %cl,%r12d
 cmpl V_block(%rip),%r12d
 je Lmosaic_done
 movl %r12d,V_block(%rip)
 movq V_photoImage(%rip),%rdi
 testq %rdi,%rdi
 jz Lmosaic_fill
 callq _CGImageRelease
 movq $0,V_photoImage(%rip)
Lmosaic_fill:
 cmpl $1,%r12d
 jne Lmosaic_blocks
 leaq V_sourcePixels(%rip),%rsi
 leaq V_pixels(%rip),%rdi
 movl $32768,%ecx
 rep movsq
 jmp Lmosaic_image
Lmosaic_blocks:
 xorl %r13d,%r13d // y
Lmosaic_y:
 xorl %r14d,%r14d // x
Lmosaic_x:
 movl %r12d,%eax
 shrl $1,%eax
 movl %eax,%edx
 addl %r13d,%eax
 shll $8,%eax
 addl %r14d,%eax
 addl %edx,%eax
 leaq V_sourcePixels(%rip),%rcx
 movl (%rcx,%rax,4),%ebx
 xorl %r15d,%r15d
Lmosaic_row:
 movl %r13d,%eax
 addl %r15d,%eax
 shll $8,%eax
 addl %r14d,%eax
 leaq V_pixels(%rip),%rdi
 leaq (%rdi,%rax,4),%rdi
 movl %ebx,%esi
 movl %r12d,%edx
 callq _PFFillPixelsAsm
 incl %r15d
 cmpl %r12d,%r15d
 jb Lmosaic_row
 addl %r12d,%r14d
 cmpl $256,%r14d
 jb Lmosaic_x
 addl %r12d,%r13d
 cmpl $256,%r13d
 jb Lmosaic_y
Lmosaic_image:
 movq V_bitmap(%rip),%rdi
 callq _CGBitmapContextCreateImage
 movq %rax,V_photoImage(%rip)
Lmosaic_done:
 LEAVE

.cfi_endproc
_pfa_tick:
.cfi_startproc
 ENTER
 cmpl $0,V_active(%rip)
 je Ltick_done
 callq _mach_absolute_time
 subq V_startTick(%rip),%rax
 cvtsi2sdq %rax,%xmm0
 mulsd V_secondsPerTick(%rip),%xmm0
 mulsd K_24(%rip),%xmm0
 cvttsd2sil %xmm0,%eax
 cmpl $240,%eax
 jae Ltick_finish
 cmpl V_frame(%rip),%eax
 je Ltick_done
 movl %eax,V_frame(%rip)
 cvtsi2sdl %eax,%xmm0
 divsd K_239(%rip),%xmm0
 movsd %xmm0,V_t(%rip)
 movdqu V_bounds(%rip),%xmm0
 movdqu V_bounds+16(%rip),%xmm1
 movdqu %xmm0,V_previousBounds(%rip)
 movdqu %xmm1,V_previousBounds+16(%rip)
 callq _pfa_mosaic
 cmpq $0,V_photoImage(%rip)
 je Ltick_finish
 callq _pfa_bounds
 movsd V_bounds(%rip),%xmm0
 movsd V_bounds+8(%rip),%xmm1
 movsd V_bounds+16(%rip),%xmm2
 movsd V_bounds+24(%rip),%xmm3
 minsd V_previousBounds(%rip),%xmm0
 minsd V_previousBounds+8(%rip),%xmm1
 maxsd V_previousBounds+16(%rip),%xmm2
 maxsd V_previousBounds+24(%rip),%xmm3
 subsd %xmm0,%xmm2
 subsd %xmm1,%xmm3
 movsd %xmm0,V_dirty(%rip)
 movsd %xmm1,V_dirty+8(%rip)
 movsd %xmm2,V_dirty+16(%rip)
 movsd %xmm3,V_dirty+24(%rip)
 movq V_view(%rip),%rdi
 RECT V_dirty
 MSG dirty
 ENDRECT
Ltick_done:
 LEAVE
Ltick_finish:
 callq _pfa_finish
 LEAVE

// Paths are reused across frames.
.cfi_endproc
_pfa_create_paths:
.cfi_startproc
 ENTER
 movsd K_minus95(%rip),%xmm0
 movsd K_minus108(%rip),%xmm1
 movsd K_190(%rip),%xmm2
 movsd K_216(%rip),%xmm3
 movsd K_21(%rip),%xmm4
 callq _pfa_round_path
 movq %rax,V_framePath(%rip)
 testq %rax,%rax
 jz Lpaths_done
 movsd K_minus86(%rip),%xmm0
 movsd K_minus99(%rip),%xmm1
 movsd K_172(%rip),%xmm2
 movsd K_198(%rip),%xmm3
 movsd K_13(%rip),%xmm4
 callq _pfa_round_path
 movq %rax,V_photoPath(%rip)
 testq %rax,%rax
 jz Lpaths_done
 movsd K_minus55(%rip),%xmm0
 movsd K_minus113(%rip),%xmm1
 movsd K_110(%rip),%xmm2
 movsd K_28(%rip),%xmm3
 movsd K_14(%rip),%xmm4
 callq _pfa_round_path
 movq %rax,V_plaquePath(%rip)
 testq %rax,%rax
 setne %al
 movzbl %al,%eax
Lpaths_done:
 LEAVE

.cfi_endproc
_pfa_gold_fill:
.cfi_startproc
 movsd K_goldR(%rip),%xmm0
 movsd K_goldG(%rip),%xmm1
 movsd K_goldB(%rip),%xmm2
 movsd K_one(%rip),%xmm3
 jmp _CGContextSetRGBFillColor
.cfi_endproc
_pfa_gold_stroke:
.cfi_startproc
 movsd K_goldR(%rip),%xmm0
 movsd K_goldG(%rip),%xmm1
 movsd K_goldB(%rip),%xmm2
 movsd K_one(%rip),%xmm3
 jmp _CGContextSetRGBStrokeColor

// NSView drawRect: implementation. Drawing stays within AppKit's dirty clip.
.cfi_endproc
_pfa_draw:
.cfi_startproc
 ENTER
 cmpl $0,V_active(%rip)
 je Ldraw_done
 movq C_NSGraphicsContext(%rip),%rdi
 MSG currentContext
 movq %rax,%rdi
 MSG graphicsPort
 movq %rax,%r15
 movq %rax,%rdi
 subq $32,%rsp
 movdqu 16(%rbp),%xmm0
 movdqu 32(%rbp),%xmm1
 movdqu %xmm0,(%rsp)
 movdqu %xmm1,16(%rsp)
 callq _CGContextClearRect
 addq $32,%rsp
 movq %r15,%rdi
 callq _CGContextSaveGState
 movsd V_t(%rip),%xmm0
 divsd K_fadeIn(%rip),%xmm0
 movsd K_one(%rip),%xmm1
 subsd V_t(%rip),%xmm1
 divsd K_fadeOut(%rip),%xmm1
 minsd %xmm1,%xmm0
 minsd K_one(%rip),%xmm0
 maxsd K_zero(%rip),%xmm0
 movq %r15,%rdi
 callq _CGContextSetAlpha
 movl $7,%r12d
Ldraw_sprites:
 movq %r15,%rdi
 callq _CGContextSaveGState
 movl %r12d,%edi
 movsd V_t(%rip),%xmm0
 callq _pfa_tile_position
 movq %r15,%rdi
 callq _CGContextTranslateCTM
 movsd K_angle(%rip),%xmm0
 testl $1,%r12d
 jz Lsprite_angle
 movsd K_minusAngle(%rip),%xmm0
Lsprite_angle:
 movq %r15,%rdi
 callq _CGContextRotateCTM
 movq %r15,%rdi
 leaq V_sprites(%rip),%rax
 movq (%rax,%r12,8),%rsi
 movsd K_minus19(%rip),%xmm0
 movsd K_minus26_5(%rip),%xmm1
 movsd K_38(%rip),%xmm2
 movsd K_53(%rip),%xmm3
 callq _pfa_image_rect
 movq %r15,%rdi
 callq _CGContextRestoreGState
 decl %r12d
 jns Ldraw_sprites
 movsd V_t(%rip),%xmm0
 callq _pfa_position
 movq %r15,%rdi
 callq _CGContextTranslateCTM
 // Ivory surround with a soft shadow.
 movq %r15,%rdi
 callq _CGContextSaveGState
 movq %r15,%rdi
 xorpd %xmm0,%xmm0
 movsd K_minus4(%rip),%xmm1
 movsd K_12(%rip),%xmm2
 callq _CGContextSetShadow
 movq %r15,%rdi
 movsd K_creamR(%rip),%xmm0
 movsd K_creamG(%rip),%xmm1
 movsd K_creamB(%rip),%xmm2
 movsd K_one(%rip),%xmm3
 callq _CGContextSetRGBFillColor
 movq %r15,%rdi
 movq V_framePath(%rip),%rsi
 callq _CGContextAddPath
 movq %r15,%rdi
 callq _CGContextFillPath
 movq %r15,%rdi
 callq _CGContextRestoreGState
 movq %r15,%rdi
 callq _pfa_gold_stroke
 movq %r15,%rdi
 movsd K_two(%rip),%xmm0
 callq _CGContextSetLineWidth
 movq %r15,%rdi
 movq V_framePath(%rip),%rsi
 callq _CGContextAddPath
 movq %r15,%rdi
 callq _CGContextStrokePath
 // Upright portrait, clipped to its cached rounded path.
 movq %r15,%rdi
 callq _CGContextSaveGState
 movq %r15,%rdi
 movq V_photoPath(%rip),%rsi
 callq _CGContextAddPath
 movq %r15,%rdi
 callq _CGContextClip
 movq %r15,%rdi
 movq V_photoImage(%rip),%rsi
 movsd K_minus86(%rip),%xmm0
 movsd K_minus99(%rip),%xmm1
 movsd K_172(%rip),%xmm2
 movsd K_198(%rip),%xmm3
 callq _pfa_image_rect
 movq %r15,%rdi
 callq _CGContextRestoreGState
 // Gold-rimmed nameplate.
 movq %r15,%rdi
 movsd K_tealR(%rip),%xmm0
 movsd K_tealG(%rip),%xmm1
 movsd K_tealB(%rip),%xmm2
 movsd K_one(%rip),%xmm3
 callq _CGContextSetRGBFillColor
 movq %r15,%rdi
 movq V_plaquePath(%rip),%rsi
 callq _CGContextAddPath
 movq %r15,%rdi
 callq _CGContextFillPath
 movq %r15,%rdi
 movq V_plaquePath(%rip),%rsi
 callq _CGContextAddPath
 movq %r15,%rdi
 movsd K_one(%rip),%xmm0
 callq _CGContextSetLineWidth
 movq %r15,%rdi
 callq _CGContextStrokePath
 movq %r15,%rdi
 callq _pfa_gold_fill
 movq %r15,%rdi
 leaq text_font(%rip),%rsi
 movsd K_13(%rip),%xmm0
 movl $1,%edx // kCGEncodingMacRoman
 callq _CGContextSelectFont
 movq %r15,%rdi
 leaq text_name(%rip),%rsi
 movl $11,%edx
 movsd K_minus42(%rip),%xmm0
 movsd K_minus105(%rip),%xmm1
 callq _CGContextShowTextAtPoint
 movq %r15,%rdi
 callq _CGContextRestoreGState
Ldraw_done:
 LEAVE

.cfi_endproc
_pfa_key:
.cfi_startproc
 ENTER
 movq %rdx,%rdi
 MSG keyCode
 cmpl $53,%eax
 jne Lkey_done
 callq _pfa_finish
Lkey_done:
 LEAVE

.cfi_endproc
.globl _PFParadeIsActive
_PFParadeIsActive:
.cfi_startproc
 movl V_active(%rip),%eax
 ret

.cfi_endproc
_pfa_finish:
.cfi_startproc
 ENTER
 cmpl $0,V_active(%rip)
 je Lfinish_done
 movq V_owner(%rip),%r12 // keep the existing owning reference until callback ends
 movq $0,V_owner(%rip)
 callq _PFParadeCancel
 testq %r12,%r12
 jz Lfinish_done
 movq %r12,%rdi
 MSG finished
 movq %r12,%rdi
 MSG release
Lfinish_done:
 LEAVE

.cfi_endproc
.globl _PFParadeCancel
_PFParadeCancel:
.cfi_startproc
 ENTER
 cmpl $0,V_active(%rip)
 je Lcancel_done
 movl $0,V_active(%rip) // reentrant window notifications cannot cancel twice
 movq V_timer(%rip),%rdi
 MSG invalidate
 movq V_timer(%rip),%rdi
 MSG release
 movq $0,V_timer(%rip)
 movq V_window(%rip),%rdi
 xorl %edx,%edx
 MSG orderOut
 movq V_window(%rip),%rdi
 MSG close
 movq V_view(%rip),%rdi
 MSG release
 movq $0,V_view(%rip)
 movq V_window(%rip),%rdi
 MSG release
 movq $0,V_window(%rip)
 leaq V_sprites(%rip),%r12
 movl $8,%r13d
Lrelease_sprite:
 movq (%r12),%rdi
 testq %rdi,%rdi
 jz Lrelease_sprite_next
 callq _CGImageRelease
 movq $0,(%r12)
Lrelease_sprite_next:
 addq $8,%r12
 decl %r13d
 jnz Lrelease_sprite
 movq V_photoImage(%rip),%rdi
 testq %rdi,%rdi
 jz Lrelease_bitmap
 callq _CGImageRelease
 movq $0,V_photoImage(%rip)
Lrelease_bitmap:
 movq V_bitmap(%rip),%rdi
 testq %rdi,%rdi
 jz Lrelease_paths
 callq _CGContextRelease
 movq $0,V_bitmap(%rip)
Lrelease_paths:
 leaq V_framePath(%rip),%r12
 movl $3,%r13d
Lrelease_path:
 movq (%r12),%rdi
 testq %rdi,%rdi
 jz Lrelease_path_next
 callq _CGPathRelease
 movq $0,(%r12)
Lrelease_path_next:
 addq $8,%r12
 decl %r13d
 jnz Lrelease_path
 movq V_owner(%rip),%rdi
 movq $0,V_owner(%rip)
 MSG release
Lcancel_done:
 LEAVE

.cfi_endproc
.section __TEXT,__const
.p2align 3
K_zero: .double 0.0
K_one: .double 1.0
K_two: .double 2.0
K_three: .double 3.0
K_half: .double 0.5
K_five: .double 5.0
K_t12: .double 0.12
K_t20: .double 0.2
K_t22: .double 0.22
K_t24: .double 0.24
K_t34: .double 0.34
K_t56: .double 0.56
K_t80: .double 0.8
K_y74: .double 0.74
K_y57: .double 0.57
K_x66: .double 0.66
K_delay: .double 0.018
K_fadeIn: .double 0.035
K_fadeOut: .double 0.045
K_interval: .double 0.041666666666666664
K_tolerance: .double 0.008
K_billion: .double 1000000000.0
K_angle: .double 0.12
K_minusAngle: .double -0.12
K_goldR: .double 0.86
K_goldG: .double 0.73
K_goldB: .double 0.48
K_creamR: .double 0.97
K_creamG: .double 0.94
K_creamB: .double 0.85
K_tealR: .double 0.07
K_tealG: .double 0.24
K_tealB: .double 0.19
K_12: .double 12.0
K_13: .double 13.0
K_14: .double 14.0
K_21: .double 21.0
K_24: .double 24.0
K_28: .double 28.0
K_38: .double 38.0
K_40: .double 40.0
K_42: .double 42.0
K_45: .double 45.0
K_53: .double 53.0
K_110: .double 110.0
K_115: .double 115.0
K_145: .double 145.0
K_155: .double 155.0
K_165: .double 165.0
K_172: .double 172.0
K_190: .double 190.0
K_198: .double 198.0
K_216: .double 216.0
K_239: .double 239.0
K_256: .double 256.0
K_minus4: .double -4.0
K_minus19: .double -19.0
K_minus42: .double -42.0
K_minus55: .double -55.0
K_minus86: .double -86.0
K_minus95: .double -95.0
K_minus99: .double -99.0
K_minus105: .double -105.0
K_minus108: .double -108.0
K_minus113: .double -113.0
K_minus26_5: .double -26.5

.section __TEXT,__cstring,cstring_literals
name_view: .asciz "PFFortelAssemblyParadeView"
name_window: .asciz "PFFortelAssemblyParadeWindow"
type_rect: .asciz "v@:{CGRect={CGPoint=dd}{CGSize=dd}}"
type_object: .asciz "v@:@"
type_bool: .asciz "c@:"
ext_png: .asciz "png"
text_stop: .asciz "Zakończ animację · Esc"
text_font: .asciz "Georgia-Bold"
text_name: .asciz "F O R T E L"
T_draw: .asciz "drawRect:"
T_tick: .asciz "fortelTick:"
T_key: .asciz "keyDown:"
T_cancel: .asciz "fortelCancel:"
T_firstResponder: .asciz "acceptsFirstResponder"
T_canKey: .asciz "canBecomeKeyWindow"
T_bundle: .asciz "mainBundle"
T_resource: .asciz "pathForResource:ofType:"
T_alloc: .asciz "alloc"
T_imageFile: .asciz "initWithContentsOfFile:"
T_cgimage: .asciz "CGImageForProposedRect:context:hints:"
T_release: .asciz "release"
T_retain: .asciz "retain"
T_screen: .asciz "screen"
T_mainScreen: .asciz "mainScreen"
T_visibleFrame: .asciz "visibleFrame"
T_frame: .asciz "frame"
T_initFrame: .asciz "initWithFrame:"
T_initWindow: .asciz "initWithContentRect:styleMask:backing:defer:"
T_releasedClosed: .asciz "setReleasedWhenClosed:"
T_opaque: .asciz "setOpaque:"
T_shadow: .asciz "setHasShadow:"
T_clearColor: .asciz "clearColor"
T_background: .asciz "setBackgroundColor:"
T_level: .asciz "setLevel:"
T_content: .asciz "setContentView:"
T_title: .asciz "setTitle:"
T_bezel: .asciz "setBezelStyle:"
T_target: .asciz "setTarget:"
T_action: .asciz "setAction:"
T_addSubview: .asciz "addSubview:"
T_orderFront: .asciz "makeKeyAndOrderFront:"
T_makeFirst: .asciz "makeFirstResponder:"
T_timer: .asciz "scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:"
T_tolerance: .asciz "setTolerance:"
T_dirty: .asciz "setNeedsDisplayInRect:"
T_currentContext: .asciz "currentContext"
T_graphicsPort: .asciz "graphicsPort"
T_keyCode: .asciz "keyCode"
T_finished: .asciz "assemblyParadeFinished"
T_invalidate: .asciz "invalidate"
T_orderOut: .asciz "orderOut:"
T_close: .asciz "close"
TC_NSView: .asciz "NSView"
TC_NSWindow: .asciz "NSWindow"
TC_NSImage: .asciz "NSImage"
TC_NSBundle: .asciz "NSBundle"
TC_NSScreen: .asciz "NSScreen"
TC_NSButton: .asciz "NSButton"
TC_NSColor: .asciz "NSColor"
TC_NSTimer: .asciz "NSTimer"
TC_NSGraphicsContext: .asciz "NSGraphicsContext"
T_sprite_card_0: .asciz "parade-card-0"
T_sprite_card_1: .asciz "parade-card-1"
T_sprite_card_2: .asciz "parade-card-2"
T_sprite_card_3: .asciz "parade-card-3"
T_sprite_card_4: .asciz "parade-card-4"
T_sprite_card_5: .asciz "parade-card-5"
T_sprite_card_6: .asciz "parade-card-6"
T_sprite_card_7: .asciz "parade-card-7"
T_sprite_tile_0: .asciz "parade-tile-0"
T_sprite_tile_1: .asciz "parade-tile-1"
T_sprite_tile_2: .asciz "parade-tile-2"
T_sprite_tile_3: .asciz "parade-tile-3"
T_sprite_tile_4: .asciz "parade-tile-4"
T_sprite_tile_5: .asciz "parade-tile-5"
T_sprite_tile_6: .asciz "parade-tile-6"
T_sprite_tile_7: .asciz "parade-tile-7"

.data
.p2align 3
selector_table:
 .quad T_draw, S_draw
 .quad T_tick, S_tick
 .quad T_key, S_key
 .quad T_cancel, S_cancel
 .quad T_firstResponder, S_firstResponder
 .quad T_canKey, S_canKey
 .quad T_bundle, S_bundle
 .quad T_resource, S_resource
 .quad T_alloc, S_alloc
 .quad T_imageFile, S_imageFile
 .quad T_cgimage, S_cgimage
 .quad T_release, S_release
 .quad T_retain, S_retain
 .quad T_screen, S_screen
 .quad T_mainScreen, S_mainScreen
 .quad T_visibleFrame, S_visibleFrame
 .quad T_frame, S_frame
 .quad T_initFrame, S_initFrame
 .quad T_initWindow, S_initWindow
 .quad T_releasedClosed, S_releasedClosed
 .quad T_opaque, S_opaque
 .quad T_shadow, S_shadow
 .quad T_clearColor, S_clearColor
 .quad T_background, S_background
 .quad T_level, S_level
 .quad T_content, S_content
 .quad T_title, S_title
 .quad T_bezel, S_bezel
 .quad T_target, S_target
 .quad T_action, S_action
 .quad T_addSubview, S_addSubview
 .quad T_orderFront, S_orderFront
 .quad T_makeFirst, S_makeFirst
 .quad T_timer, S_timer
 .quad T_tolerance, S_tolerance
 .quad T_dirty, S_dirty
 .quad T_currentContext, S_currentContext
 .quad T_graphicsPort, S_graphicsPort
 .quad T_keyCode, S_keyCode
 .quad T_finished, S_finished
 .quad T_invalidate, S_invalidate
 .quad T_orderOut, S_orderOut
 .quad T_close, S_close
 .quad 0,0
class_table:
 .quad TC_NSView, C_NSView
 .quad TC_NSWindow, C_NSWindow
 .quad TC_NSImage, C_NSImage
 .quad TC_NSBundle, C_NSBundle
 .quad TC_NSScreen, C_NSScreen
 .quad TC_NSButton, C_NSButton
 .quad TC_NSColor, C_NSColor
 .quad TC_NSTimer, C_NSTimer
 .quad TC_NSGraphicsContext, C_NSGraphicsContext
 .quad 0,0
sprite_cards:
 .quad T_sprite_card_0,T_sprite_card_1,T_sprite_card_2,T_sprite_card_3,T_sprite_card_4,T_sprite_card_5,T_sprite_card_6,T_sprite_card_7
sprite_tiles:
 .quad T_sprite_tile_0,T_sprite_tile_1,T_sprite_tile_2,T_sprite_tile_3,T_sprite_tile_4,T_sprite_tile_5,T_sprite_tile_6,T_sprite_tile_7
V_buttonRect: .double 12,0,190,28
V_framePath: .quad 0
V_photoPath: .quad 0
V_plaquePath: .quad 0
S_draw: .quad 0
S_tick: .quad 0
S_key: .quad 0
S_cancel: .quad 0
S_firstResponder: .quad 0
S_canKey: .quad 0
S_bundle: .quad 0
S_resource: .quad 0
S_alloc: .quad 0
S_imageFile: .quad 0
S_cgimage: .quad 0
S_release: .quad 0
S_retain: .quad 0
S_screen: .quad 0
S_mainScreen: .quad 0
S_visibleFrame: .quad 0
S_frame: .quad 0
S_initFrame: .quad 0
S_initWindow: .quad 0
S_releasedClosed: .quad 0
S_opaque: .quad 0
S_shadow: .quad 0
S_clearColor: .quad 0
S_background: .quad 0
S_level: .quad 0
S_content: .quad 0
S_title: .quad 0
S_bezel: .quad 0
S_target: .quad 0
S_action: .quad 0
S_addSubview: .quad 0
S_orderFront: .quad 0
S_makeFirst: .quad 0
S_timer: .quad 0
S_tolerance: .quad 0
S_dirty: .quad 0
S_currentContext: .quad 0
S_graphicsPort: .quad 0
S_keyCode: .quad 0
S_finished: .quad 0
S_invalidate: .quad 0
S_orderOut: .quad 0
S_close: .quad 0
C_NSView: .quad 0
C_NSWindow: .quad 0
C_NSImage: .quad 0
C_NSBundle: .quad 0
C_NSScreen: .quad 0
C_NSButton: .quad 0
C_NSColor: .quad 0
C_NSTimer: .quad 0
C_NSGraphicsContext: .quad 0
V_viewClass: .quad 0
V_windowClass: .quad 0
V_owner: .quad 0
V_window: .quad 0
V_view: .quad 0
V_timer: .quad 0
V_photoImage: .quad 0
V_bitmap: .quad 0
V_width: .quad 0
V_height: .quad 0
V_homeX: .quad 0
V_homeY: .quad 0
V_t: .quad 0
V_startTick: .quad 0
V_secondsPerTick: .quad 0
V_timebase: .quad 0
V_active: .long 0
V_mode: .long 0
V_frame: .long 0
V_block: .long 0
V_screenRect: .quad 0,0,0,0
V_gameRect: .quad 0,0,0,0
V_viewRect: .quad 0,0,0,0
V_bounds: .quad 0,0,0,0
V_previousBounds: .quad 0,0,0,0
V_dirty: .quad 0,0,0,0
V_sprites: .quad 0,0,0,0,0,0,0,0

.zerofill __DATA,__bss,V_sourcePixels,262144,4
.zerofill __DATA,__bss,V_pixels,262144,4

#ifdef PF_PARADE_TESTING
.text
.globl _PFParadeTestResource
_PFParadeTestResource:
.cfi_startproc
 ENTER
 movq %rdi,%r12
 callq _pfa_initialize
 movq %r12,%rdi
 callq _pfa_resource
 LEAVE

.cfi_endproc
.globl _PFParadeTestView
_PFParadeTestView:
.cfi_startproc
 movq V_view(%rip),%rax
 ret

.cfi_endproc
.globl _PFParadeTestResourceCount
_PFParadeTestResourceCount:
.cfi_startproc
 xorl %eax,%eax
 leaq V_sprites(%rip),%rdx
 movl $8,%ecx
Ltest_resources:
 cmpq $0,(%rdx)
 je Ltest_next
 incl %eax
Ltest_next:
 addq $8,%rdx
 decl %ecx
 jnz Ltest_resources
 .irp resource,V_view,V_window,V_timer,V_owner,V_bitmap,V_photoImage,V_framePath,V_photoPath,V_plaquePath
 cmpq $0,\resource(%rip)
 je 1f
 incl %eax
1:
 .endr
 ret

.cfi_endproc
.text
.globl _PFParadeTestConfigure
_PFParadeTestConfigure:
.cfi_startproc
 movsd %xmm0,V_width(%rip)
 movsd %xmm1,V_height(%rip)
 movsd %xmm2,V_homeX(%rip)
 movsd %xmm3,V_homeY(%rip)
 ret
.cfi_endproc
.globl _PFParadeTestBounds
_PFParadeTestBounds:
.cfi_startproc
 ENTER
 movq %rsi,%r12
 cvtsi2sdl %edi,%xmm0
 divsd K_239(%rip),%xmm0
 movsd %xmm0,V_t(%rip)
 callq _pfa_bounds
 movdqu V_bounds(%rip),%xmm0
 movdqu V_bounds+16(%rip),%xmm1
 movdqu %xmm0,(%r12)
 movdqu %xmm1,16(%r12)
 LEAVE
.cfi_endproc
.globl _PFParadeTestMosaic
_PFParadeTestMosaic:
.cfi_startproc
 ENTER
 movq %rdx,%r12
 movl %esi,V_frame(%rip)
 movq %rdi,%rsi
 leaq V_sourcePixels(%rip),%rdi
 movl $32768,%ecx
 rep movsq
 movl $0,V_block(%rip)
 leaq V_pixels(%rip),%rdi
 callq _pfa_bitmap
 movq %rax,V_bitmap(%rip)
 callq _pfa_mosaic
 leaq V_pixels(%rip),%rsi
 movq %r12,%rdi
 movl $32768,%ecx
 rep movsq
 movq V_photoImage(%rip),%rdi
 callq _CGImageRelease
 movq $0,V_photoImage(%rip)
 movq V_bitmap(%rip),%rdi
 callq _CGContextRelease
 movq $0,V_bitmap(%rip)
 LEAVE
.cfi_endproc
#endif
