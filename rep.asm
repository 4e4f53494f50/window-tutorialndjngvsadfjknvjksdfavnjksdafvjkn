includelib	user32.lib
includelib  gdi32.lib
includelib	kernel32.lib

;This is a tutorial for opening a window in MASM x64. I am not very
;original, and it is a (worse) regurgitation of charles petzolds
;'Programming Windows' 5th edition book's window in chapter 3.
;If you would prefer a much better tutorial, I'd recommend his book.
;The tutorial is mainly for showing how something can be done in
;masm, rather than being the 'correct' way to do it.

;To assemble with debug, you can do 
	;ml64 rep.asm /c /Zi
	;link.exe rep.obj /SUBSYSTEM:WINDOWS /ENTRY:MAIN /DEBUG


;When debugging during/after window creation, there is a 0x578h/
;INVALID_WINDOW_HANDLE error. The window appears to function normally
;so I am leaning towards some type of issue with windows rather than
;my code. In addition, the beep function causes an error(0x6), but I
;ignore it.

;If you want to debug the program or test errors, you can add an int 3
;instruction. It stops execution at the int 3, allowing you to quickly
;skip over stuff using 'g' (in windbg preview).


extern		RegisterClassExA:PROC 
extern		CreateWindowExA:PROC
extern		BeginPaint:PROC
extern		DrawTextA:PROC
extern		GetClientRect:PROC
extern		GetMessageA:PROC
extern		DispatchMessageA:PROC
extern		EndPaint:PROC
extern		Beep:PROC
extern		ShowWindow:PROC
extern		UpdateWindow:PROC
extern		LoadIconA:PROC
extern		LoadCursorA:PROC
extern		GetStockObject:PROC
extern		MessageBoxA:PROC
extern		PostQuitMessage:PROC
extern		DefWindowProcA:PROC

;You can find the constants I use for things like CW_USEDEDAULT in 
;winuser.h, which should be in your Program Files(x86) -> Windows Kits
;-> 10 -> Include. You can search for it once you are in the include subfolder.



.CODE	
MAIN		PROC


		sub		rsp, 500h
		mov		QWORD PTR[rsp], 1
		sub		rsp, 500h
		mov		QWORD PTR[rsp], 1
		;we are making some space on the stack.
		;we move a qword to try and prevent
		;crashing, because below a certain address,
		;you get a page fault. its usually recoverable
		;if space is created in this fashion.
		
		
		sub		rsp, 8 ;the stack pointer (rsp) is always misaligned by exactly 8.
						;you can add or sub 8 after your larger subtractions.
						
						
		vpxor	ymm1, ymm1, ymm1 ;ymm registers are the largest available on my
								;machine. they are designed for paralell processing
								;and floating point. they are 32 bytes large (20h),
								;and use the AVX/AVX2 instruction set. a large difference
								;between SSE(using xmm regs) and AVX is that some AVX instructions
								;try preserving data by storing results of an operation
								;in a 3rd (destination) register, rather than overwriting one
								;of the registers you are doing work on. the sse equivalent of vpxor
								;is pxor dest, src which overwrites the source and destination.
								
		vpxor	ymm0, ymm0, ymm0
		lea		rdx, [rsp + 500h]
		
		;MessageBoxA is expecting null terminated strings, so we are clearing out everything where
		;we are storing error strings that will be printed with MessageBoxA. There needs to be at least
		;1 null terminator between each.
		
		mov		rcx, 10h
			clearOutBuffer:
				vmovups		YMMWORD PTR[rdx + 00h], ymm1
				vmovups		YMMWORD PTR[rdx + 20h], ymm0
				add		rdx, 40h
				sub		rcx, 1
				test	rcx, rcx
				jz		errorStrings
				jmp		clearOutBuffer
				
				
				
		
		
		;In x64, the segment register 'gs' holds a pointer to a structure known as the TEB
		;or Thread Environment Block. The TEB holds all kinds of pointers and information
		;that Windows needs to run programs.
		
		;At gs:[30h] ([gs + 30h]), we get the pointer directly to the TEB, which is not at
		;the offset 0 for some reason.
		
		;The offset [gs + 68h] is the lastError field. We are clearing it and saving the
		;pointer to it at [rsp + 100h] so it is simpler to access later.
		
		;The pros of accessing the TEB and its fields is not needing a few unnecessary
		;instructions the WINAPI uses when you call a WINAPI function. This benefit
		;is insignificant for almost all purposes.
		
		;The cons are Windows can change the structure of the TEB at any time, and those
		;functions guarantee that it will have the intended effect. It also looks suspicio-
		;us because malware may use the TEB to attempt to hide itself a little more.
		
		;The pros are smaller than the cons, and you should probably not do it, but I will
		;do it because I will trade WINAPI overhead for adding fancy AVX2 instructions later.
		 
		fancy:
		
		
		mov		rax, gs:[30h] ;TEB pointer
		mov		DWORD PTR[rax + 68h], 0 ;lastError field of TEB, we are clearing it. It 
										;replicates the function of SetLastError
		
		mov		QWORD PTR[rsp + 100h], rax ;saving the pointer to the TEB for easy access
		
	
		
		
		
		
		
	;put 'Test' on the stack @ [rsp + 150h], referenced by STR_PTR1
	;=====================================================================================
		mov		rdx, 'tseT'                                                             ;=
		mov		QWORD PTR[rsp + 150h], rdx                                              ;=
	;=====================================================================================
		
	;Get handles, pointers, and constants. Fill out WNDCLASSEXA @[rsp + 200h]
	;=====================================================================================
																						;=
		mov		r10, 50h 			;cbSize                                             ;=
		mov		r11, 03h			;Style (CS_HREDRAW | CS_VREDRAW)                    ;=
		lea		r12, WNDPROC		;pointer to WNDPROC                                 ;=
									;you can use lea to get a rip-relative              ;=
									;address to a function or label. it stores          ;=
									;what the instruction pointer will be at the first  ;=
									;instruction, so it is basically a pointer to       ;=
									;the function										;=
		mov		r13, 0                                                                  ;=
		mov		r14, 0                                                                  ;=
																						;=
		mov		r15, gs:[60h]    ;peb                                                   ;=
		mov		r15, [r15 + 18h] ;ldr                                                   ;=
		mov		r15, [r15 + 10h] ;linked list                                           ;=
		mov		r15, [r15 + 30h] ;module handle(hInstance)                              ;=
																						;=
																						;=
		mov		DWORD PTR[rsp + 200h], r10d ;cbSize                                     ;=
		mov		DWORD PTR[rsp + 204h], r11d ;Style                                      ;=
		mov		QWORD PTR[rsp + 208h], r12  ;lpfnWndProc                                ;=
		mov		DWORD PTR[rsp + 210h], r13d ;cbClsExtra                                 ;=
		mov		DWORD PTR[rsp + 214h], r14d ;cbWndExtra                                 ;=
		mov		QWORD PTR[rsp + 218h], r15  ;hInstance                                  ;=
																						;=
		mov		rcx, 0                                                                  ;=
		mov		rdx, 32512 ;windows claims this value needs a MAKEINTRESOURCE           ;=
						   ;macro but that is actually a LIE. 32512 is just             ;=
						   ;a plain default icon.			                            ;=
		call	LoadIconA                                                               ;=
																						;=
		mov		QWORD PTR[rsp + 220h], rax ;hIcon                                       ;=
																					    ;=
		mov		rcx, 0                                                                  ;=
		mov		rdx, 32512                                                              ;=
		call	LoadCursorA   ;default cursor                                           ;=
																						;=
		mov		QWORD PTR[rsp + 228h], rax ;hCursor                                     ;=
																						;=
																						;=
		mov		r15, QWORD PTR[rsp + 100h] ;teb ptr                                     ;=
		lea		r15, [r15 + 68h] ;lastError                                             ;=
		mov		r13, QWORD PTR[r15]                                                     ;=
		mov		r14, 57h                                       						    ;=
		mov		rcx, 1		     ;white brush to paint the window with.                 ;= 
		call	GetStockObject                                                          ;=
		test	rax, rax                                                                ;=
		cmovz	r13, r14                                                                ;=
		mov		DWORD PTR[r15], r13d             ;Windows doesn't have an error code    ;=
												 ;for GetStockObject, so we fake one.   ;=
												 ;57h = incorrect parameter				;=
		mov		QWORD PTR[rsp + 230h], rax ;hbrBackground                               ;=
																						;=
		mov		r10, 0 				;lpszMenuName (no menu)                             ;=
		lea		r11, [rsp + 150h]   ;lpszClassName ('Test')                             ;=
		mov		r12, 0				;hIconSm                                            ;=
																						;=
		mov		QWORD PTR[rsp + 238h], r10 ;lpszMenuName                                ;=
		mov		QWORD PTR[rsp + 240h], r11 ;lpszClassName                               ;=
		mov		QWORD PTR[rsp + 248h], r12 ;hIcon                                       ;=
																						;=
																						;=
	;=====================================================================================

	;Check for errors from LoadIconA, LoadCursorA, and GetStockObject. Error Block 0(EB0)
	;=====================================================================================
		;we will get the lastError value from the teb                                   ;=
																						;=
			lea			rcx, [rsp + 200h]                                               ;=
			mov		rdx, QWORD PTR[rsp + 100h] ;reloading teb pointer                   ;=
			mov		edx, DWORD PTR[rdx + 068h] ;lastError (teb + 68h)                   ;=
			test	edx, edx ;checking for 0 (success) and non-zero (failure)           ;=
			jnz		EB0 ;jump if not 0 (not success[failure])                           ;=
																						;=
																						;=
	;=====================================================================================
	
	;Call RegisterClassExA and check for errors.
	;=====================================================================================
			call		RegisterClassExA ;we can call with                              ;=
										 ;no setup because rcx already has what it needs;=
			lea			rcx, [rsp + 200h]												;=
			mov		rdx, QWORD PTR[rsp + 100h] ;reloading teb pointer                   ;=
			mov		edx, DWORD PTR[rdx + 068h] ;lastError (teb + 68h)                   ;=
			test	edx, edx ;checking for 0 (success) and non-zero (failure)           ;=
			jnz		RCAE ;jump if not 0 (not success[failure])                          ;=
																						;=
			mov		QWORD PTR[rsp + 110h], rax ;aClass (atom)                           ;=
																						;=
	;=====================================================================================
	
	;We will call CreateWindowExA here. Remember first 4 params in rcx, rdx, r8, r9
	;then everything else goes on the stack, starting at [rsp + 20h]
	;=====================================================================================			
																						;=
																						;=
	mov		rcx, 300h		  ;dwExStyle (WS_EX_WINDOWEDGE | WS_EX_CLIENTEDGE)          ;=
	lea		rdx, [rsp + 150h] ;lpClassName  ('Test')                                    ;=
	lea		r8,  [rsp + 150h] ;lpWindowName ('Test')                                    ;=
	mov		r9,  0cf0000h     ;(WS_OVERLAPPEDWINDOW)                                    ;=
	mov		QWORD PTR[rsp + 20h], 80000000h ;x (CW_USEDEFAULT)                          ;=
	mov		QWORD PTR[rsp + 28h], 80000000h ;y (CW_USEDEFAULT)                          ;=
	mov		QWORD PTR[rsp + 30h], 80000000h ;nWidth (CW_USEDEFAULT)                     ;=
	mov		QWORD PTR[rsp + 38h], 80000000h ;nHeight (CW_USEDEFAULT)                    ;=
	mov		QWORD PTR[rsp + 40h], 0 ;hwndParent                                         ;=
	mov		QWORD PTR[rsp + 48h], 0 ;hMenu                                              ;=
																						;=
																						;=
	mov		rax, QWORD PTR[rsp + 218h] ;hInstance                                       ;=
	mov		QWORD PTR[rsp + 50h], rax ;hInstance (in right spot)                        ;=
	mov		QWORD PTR[rsp + 58h], 0                                                     ;=
	call	CreateWindowExA                                                             ;=
																						;=
																						;=
	mov		QWORD PTR[rsp + 118h], rax ;storing hwnd (handle to window)                 ;=
	mov		rdx, QWORD PTR[rsp + 100h]                                                  ;=
	mov		edx, [rdx + 68h]                                                            ;=
																						;=
																						;=
	test	edx, edx                                                                    ;=
	jnz		CWAE                                                                        ;=
																						;=
	;=====================================================================================
	
	;Call ShowWindow to make it pop up and UpdateWindow to get the text 'painted' and 
	;whatnot.
	;=====================================================================================			
																						;=
	mov		r15, 2                                                                      ;=
	mov		rcx, QWORD PTR[rsp + 118h] ;hwnd                                            ;=
	mov		rdx, 1 ;nCmdShow (SW_SHOWNORMAL)                                            ;=
	call	ShowWindow                                                                  ;=
																						;=
	mov		rcx, QWORD PTR[rsp + 118h]                                                  ;=
	call	UpdateWindow                                                                ;=
																						;=
	;=====================================================================================
	
	;message loop. We call GetMessageA. GetMessage is considered 'blocking'. That means
	;windows stops executing everything and waits for a message to appear in the queue.
	;If you would prefer a non-blocking way to get messages, you can use PeekMessage.
	;With peek message you can check for a message whenever you want rather than waiting
	;for one to appear. That way, you can do other things in your code.
	
	;A message is simply windows telling you about an action that occurred in the window
	;(or thread).  It sends that information through various parameters
	;(most importantly the message param)
	;to your WNDPROC, which allows you to choose how you respond to various events. The
	;other parameters like wParam and lParam arent important here, but can provide 
	;additional important information for more complex messages.
	
	;Petzolds window in chapter 3 uses TranslateMessage. TranslateMessage doesn't just send
	;what key was pressed (e.g. WM_KEYDOWN VK_A 'A' vs just WM_KEYDOWN VK_A) but also
	;the character. Since we aren't accepting input, we don't need it.
	;=====================================================================================
																						;=
	messageLoop:                                                                        ;=
		lea		rcx, QWORD PTR[rsp + 300h] ;this will be the messsage struct            ;=
		xor		rdx, rdx                                                                ;=
		xor		 r8, r8                                                                 ;=
		xor		 r9, r9                                                                 ;=
		call	GetMessageA                                                             ;=
																						;=
		cmp		rax, 0 ;0 should mean the WM_QUIT message was sent, so it's             ;=
					   ;standard to stop execution. You don't have to, but              ;=
					   ;people probably expect the X to close the window.               ;=
		jz		exit                                                                    ;=
		cmp		rax, -1 ;-1 is an error. it should return 0 or non zero                 ;=
		je		GME                                                                     ;=
																						;=
																						;=
																						;=
		cmp		rax, 0                                                                  ;=
		jle		exit                                                                    ;=
		lea		rcx, QWORD PTR[rsp + 300h]                                              ;=
		call	DispatchMessageA                                                        ;=
		jmp		messageLoop                                                             ;=
																						;=
																						;=
	;=====================================================================================
	
;wndproc handles messages from windows
;=========================================================================================
																						;=
WNDPROC		PROC                                                                        ;=
																						;=
	;we have to set up a mini stack that we pretend is different from                   ;=
	;the main stack. in reality, rsp is subtracted by 800h+ by windows.                 ;=
	;rsp is unaligned because we havent returned from the call yet.                     ;=
																						;=
	;windows puts hwnd in rcx, message in edx, wparam in r8, and lparam in r9           ;=
																						;=
	sub		rsp, 208h                                                                   ;=
																						;=
	mov		QWORD PTR[rsp + 100h], rcx                                                  ;=
	mov		QWORD PTR[rsp + 108h], rdx                                                  ;=
	mov		QWORD PTR[rsp + 110h], r8                                                   ;=
	mov		QWORD PTR[rsp + 118h], r9  ;I forgot if i need to save these or not         ;=
																						;=
	;paintstruct/ps is a 48h byte struct. we will consider it                           ;=
	;to be at [rsp + 120h]                                                              ;=
																						;=
	;(QWORD)	HDC 		;handle to device context                                   ;=
							;[rsp + 120h] -> [rsp + 127h]                               ;=
																						;=
	;(DWORD) 	fErase		;this param is a suggestion to erase the window             ;=
							;[rsp + 128h] -> [rsp + 12bh]                               ;=
																						;=
	;(XMMWORD) 	rect		;struct of 4 dwords with cords of 2 corners of rect         ;=
							;LEFT[rsp + 12ch -> 12fh] -> TOP[rsp + 130h -> 133h]        ;=
							;RIGHT[rsp + 134h -> 137h] -> BOTTOM[rsp + 138h -> 13ch]    ;=
						;note that the parameters of the rect struct are not very       ;=
						;obvious. LEFT = x cord of upper left, TOP = y of upper left    ;=
						;RIGHT = x cord of bottom right, BOTTOM = y of bottom right     ;=
																						;=
	;(DWORD)	fRestore	;'''reserved, used internally'''                            ;=
	;(DWORD)	fincUpdate	;'''reserved, used internally''                             ;=
	;(YMMWORD)	rgbReserved ;'''reserved, used internally'''                            ;=
																						;=
	mov		QWORD PTR[rsp + 148h], r10                                                  ;=
	mov		r10, 'tset'                                                                 ;=
	mov		QWORD PTR[rsp + 1b8h], r10                                                  ;=
	mov		r10, QWORD PTR[rsp + 148h]                                                  ;=
																						;=
	cmp		edx, 1                                                                      ;=
	je		wmCreate	;this message, along many others, is sent by                    ;=
						;CreateWindowExA. That's why you hear the beep                  ;=
						;while youre still in CreateWindowExA.                          ;=
																						;=
	cmp		edx, 2                                                                      ;=
	je		wmDestroy	;This usually means the user pressed X                          ;=
																						;=
	cmp		edx, 0fh                                                                    ;=
	je		wmPaint		;WM_PAINT is sent by windows to tell you to                     ;=
						;repaint the window                                             ;=
																						;=
	jmp		defaultHandler                                                              ;=
																						;=
		wmCreate:                                                                       ;=
																						;=
			mov		rcx, 777                                                            ;=
			mov		rdx, 777                                                            ;=
			call	Beep                                                                ;=
			xor		rax, rax                                                            ;=
			mov		rcx, gs:[30h]                                                       ;=
			lea		rcx, [rcx + 68h] ;this returns an error but it is not               ;=
								;important. we will ignore it.                          ;=
			mov		DWORD PTR[rcx], 0                                                   ;=
			mov		rcx, QWORD PTR[rsp + 100h]                                          ;=
			mov		rdx, QWORD PTR[rsp + 108h]                                          ;=
			add		rsp, 208h                                                           ;=
			ret 				;ret is necessary in WNDPROC to give control            ;=
							;back to windows.                                           ;=
																						;=
																						;=
		wmDestroy:                                                                      ;=
																						;=
			xor		rcx, rcx                                                            ;=
			call	PostQuitMessage ;this sends the WM_QUIT message into the message	;=
									;queue, so GetMessageA knows its done               ;=
			xor		rax, rax                                                            ;=
			add		rsp, 208h                                                           ;=
			ret                                                                         ;=
																						;=
																						;=
		wmPaint:                                                                        ;=
																						;=
			mov		rcx, QWORD PTR[rsp + 100h]                                          ;=
			lea		rdx, [rsp + 120h] ;paintstruct                                      ;=
			call	BeginPaint                                                          ;=
																						;=
			mov		rcx, QWORD PTR[rsp + 100h] ;hwnd                                    ;=
			lea		rdx, [rsp + 12ch] ;theyre all dwords so they have                   ;=
										;weird offsets. rect member of ps               ;=
																						;=
			call	GetClientRect                                                       ;=
																						;=
			mov		rcx, QWORD PTR[rsp + 120h] ;hdc                                     ;=
			lea		rdx, [rsp + 1b8h] ;'test\0\0\0\0'                                   ;=
			mov		r8,  -1 ;if your string isnt null terminated,                       ;=
							;you will provide strlen here. otherwise                    ;=
							;use -1                                                     ;=
			lea		r9,  [rsp + 12ch] ;rect struct                                      ;=
			mov		QWORD PTR[rsp + 32], 25h ;(DT_VCENTER | DT_CENTER | DT_SINGLELINE)  ;=
			call	DrawTextA                                                           ;=
																						;=
			mov		rcx, QWORD PTR[rsp + 100h]                                          ;=
			lea		rdx, [rsp + 120h]                                                   ;=
			call	EndPaint                                                            ;=
																						;=
			add		rsp, 208h                                                           ;=
			xor		rax, rax                                                            ;=
			ret                                                                         ;=
																						;=
		defaultHandler:                                                                 ;=
																						;=
			mov		rcx, QWORD PTR[rsp + 100h]                                          ;=
			mov		rdx, QWORD PTR[rsp + 108h]                                          ;=
			mov		 r8, QWORD PTR[rsp + 110h]                                          ;=
			mov		 r9, QWORD PTR[rsp + 118h]                                          ;=
																						;=
			call	DefWindowProcA ;this function is very important. it handles         ;=
						;everything you are not explicitly responding to. if you don't  ;=
						;have it, there can be problems.                                ;=
			add		rsp, 208h                                                           ;=
			ret                                                                         ;=
																						;=
WNDPROC		ENDP                                                                        ;=
																						;=
;=====================================================================================================


;======================================================================================================
EB0:                                                                                                 ;=
	;rax = mask of results                                                                           ;=
	;rcx = pointer to wndclassexa, rcx + 18h = handles to check                                      ;=
	;rdi = pointer to jump table                                                                     ;=
	;rsi = what to add to r10 to get a pointer on where to put the error code                        ;=
																									 ;=
																									 ;=
		add		rcx, 18h ;hInstance and 3 values after                                               ;=
																									 ;=
		vmovups			ymm0, YMMWORD PTR[rcx]                                                       ;=
																									 ;=
		;comments are appended to dwords, but i am comparing qwords. ymm regs hold 4 qwords          ;=
		;ymm0		  = ...0000003bh ...00000021h ...00000000h ...74d11161h                          ;=
		;				hbrBackground     hCursor       hIcon   hInstance                            ;=
																									 ;=
		vpxor			ymm1, ymm1, ymm1                                                             ;=
																									 ;=
		;ymm1		  = ...00000000h ...00000000h ...00000000h ...00000000h                          ;=
																									 ;=
		vpcmpeqq		ymm2, ymm1, ymm0 ;if lane is = 0, sets lane to FF....                        ;=
										 ;a lane's size is chosen by you by choosing                 ;=
										 ;a byte, word, dword, qword, xmmword....                    ;=
										 ;sized instruction. lanes are boundaries.                   ;=
																									 ;=
		;ymm1		  	= ...00000000h ...00000000h ...00000000h ...00000000h                        ;=
		;ymm0		  	= ...0000003bh ...00000021h ...00000000h ...74d11161h                        ;=
		;vpcmpeqq(ymm2) = ...00000000h ...00000000h ...ffffffffh ...00000000h                        ;=
																									 ;=
		vpmovmskb		eax, ymm2 ;vpmovmskb takes the most significant (7th) bit                    ;=
								  ;of all 32 bytes of ymm2 and stores it in a 32 bit gpr (eax here)  ;=
																									 ;=
		;ymm2			= ...00000000h ...00000000h ...ffffffffh ...00000000h                        ;=
		;vpmovmskb(eax)	=          00h          00h          ffh          00h                        ;=
		;					hbrBckgrnd      hCursor		   hIcon    hInstance                        ;=
																									 ;=
		;hIcon was 0h = cmp mask = ffh = hIcon failed                                                ;=
																									 ;=
		bsr				eax, eax                                                                     ;=
		;bsr is bit scan reverse. it starts at bit 31 and moves right until it finds the highest     ;=
		;set bit                                                                                     ;=
		;eax		 = 00000000 00000000 11111111 00000000                                           ;=
		;bsr		 = >>>>>>>> >>>>>>>> !                0fh = eax                                  ;=
																									 ;=
		inc				rax ;adding 1 gives us a neat number, in this case it produces 10h           ;=
		sub				rax, 10h ;this is a 'patch' to account for hInstance not being useful to chec;=
								 ;and the first error message being at 0 on the ptr table            ;=
		xor				rsi, rsi ;making sure rsi is 0                                               ;=
		lea				rdi, EB0jumpTable ;we are getting the value of what RIP(instruction pointer) ;=
										  ;will be at the first instruction (nop) of EB0jumpTable    ;=
		add				rdi, rax		  ;we select the location to jump to by adding rax to rdi.   ;=
		lea				rcx, errorLoop	  ;                                                          ;=
										  ;                                                          ;=
										  ;jmp rcx is only 2 bytes but jmp errorLoop is 5 bytes. it  ;=
										  ;saves space for the table this way.                       ;=
		jmp				rdi                                                                          ;=
																									 ;=
		EB0jumpTable:                                                                                ;=
			mov sil, 1eh ;mov sil results is only 3 bytes compared 7 for mov rsi                     ;=
			jmp rcx                                                                                  ;=
			nop                                                                                      ;=
			nop                                                                                      ;=
			nop ;16                                                                                  ;=
			mov	sil, 20h                                                                             ;=
			jmp rcx                                                                                  ;=
			nop                                                                                      ;=
			nop                                                                                      ;=
			nop                                                                                      ;=
			mov sil, 23h                                                                             ;=
			jmp rcx;24                                                                               ;=
																									 ;=
																									 ;=
RCAE:                                                                                                ;=
																									 ;=
			mov			rsi, 25h ;pointer to 8 null bytes                                            ;=
			mov			rax, 18h ;how much to add to str pointer                                     ;=
			jmp			errorLoop                                                                    ;=
																									 ;=
CWAE:                                                                                                ;=
																									 ;=
			mov			rsi, 24h                                                                     ;=
			mov			rax, 20h                                                                     ;=
																									 ;=
			jmp			errorLoop                                                                    ;=
																									 ;=
SWE:	                                                                                             ;=
																									 ;=
			mov			rsi, 1fh                                                                     ;=
			mov			rax, 28h                                                                     ;=
			jmp			errorLoop ;not used, shouldnt end up here                                    ;=
																									 ;=
																									 ;=
GME:	                                                                                             ;=
																									 ;=
			mov			rsi, 30h                                                                     ;=
			mov			rax, 30h                                                                     ;=
			jmp			errorLoop                                                                    ;=
																									 ;=
BPE:                                                                                                 ;=
																									 ;=
			mov			rsi, 30h                                                                     ;=
			mov			rax, 38h                                                                     ;=
			jmp			errorLoop                                                                    ;=
																									 ;=
																									 ;=
																									 ;=
	errorLoop:                                                                                       ;=
																									 ;=
		;rax = Value to add to r10 to get r10 to the right string.                                   ;=
		;rsi = How much to add to r11, which will point to the 8 null bytes to put the error code.   ;=
			   ;Values of rsi should range from 0 to 20h.                                            ;=
		;edx = lastError value                                                                       ;=
																									 ;=
		;r10 = Pointer to the table of string pointers.                                              ;=
		;r11 = Pointer to the location to put the error code.                                        ;=
		;r12 = Scratch register for moving nibble/sub/add/cmp values                                 ;=
																									 ;=
																									 ;=
																									 ;=
		lea		r10, [rsp + 450h] ;pointer to the error string pointer table                         ;=
		add		r10, rax		  ;adds a constant value to get a pointer to the                     ;=
								    ;error string pointer                                            ;=
																									 ;=
																									 ;=
																									 ;=
		mov		r12, [r10]		  ;this unpoints the pointer to the string pointer                   ;=
									;table, so we just get a string pointer                          ;=
																									 ;=
																									 ;=
																									 ;=
		mov		r10, r12		  ;we need to unpoint because we need to go into the string          ;=
																									 ;=
																									 ;=
		add		r10, rsi ;we are now pointing to the null bytes to fill in the error code            ;=
																									 ;=
		;|Pointer to the table of error string pointers| -> |Add rax, which incremements the ptr ptr|;=
		;|Copy the memory located at ptr ptr + rax, which is the actual error code string pointer int;=
		;-o a scratch register| -> |Add rsi, which gives the pointer to the null bytes of the string|;=
																									 ;=
																									 ;=
																									 ;=
					;edx = 00000000 0000000 00000111 00010110                                        ;=
		movd		xmm0, edx                                                                        ;=
		mov			r12d, 0f0f0f0f0h ;high nibble                                                    ;=
		movd		xmm1, r12d                                                                       ;=
		shr			r12,  4                                                                          ;=
		movd		xmm2, r12d                                                                       ;=
		mov			r12d, 30303030h ;ascii 0                                                         ;=
		movd		xmm3, r12d                                                                       ;=
		mov			r12d, 0f8f8f8f8h ;saturated sub value                                            ;=
		movd		xmm4, r12d                                                                       ;=
		mov			r12d, 09090909h	;cmp value                                                       ;=
		movd		xmm5, r12d                                                                       ;=
																									 ;=
																									 ;=
		pand		xmm1, xmm0 ;high nibble                                                          ;=
		;xmm1 		= 11110000 11110000 11110000 11110000                                            ;=
		;xmm0 		= 11011011 10100010 11101111 01001011                                            ;=
		;pand 		= 11010000 10100000 11100000 01000000                                            ;=
																									 ;=
		pand		xmm2, xmm0 ;low nibble                                                           ;=
		;xmm2 		= 00001111 00001111 00001111 00001111                                            ;=
		;xmm0 		= 11011011 10100010 11101111 01001011                                            ;=
		;pand 		= 00001011 00000010 00001111 00001011                                            ;=
																									 ;=
		psrlw		xmm1, 4 ;shift right by 4 to normalize high nibbles                              ;=
		;xmm1 		 = |11010000 10100000 | |11100000 01000000| word sized chunks                    ;=
		;psrlw 		 = |00001101 00001010 | |00001110 00000100|                                      ;=
																									 ;=
		movq		xmm6, xmm1                                                                       ;=
		movq		xmm7, xmm2                                                                       ;=
																									 ;=
		;pcmpgteb here is looking for a value greater than 9                                         ;=
																									 ;=
		pcmpgtb	xmm6, xmm5 ;xmm6 = xmm1 (high nibble)                                                ;=
																									 ;=
		;xmm6     	= 00001101 00001010 00001110 00000100                                            ;=
		;xmm5     	= 00001001 00001001 00001001 00001001                                            ;=
		;pcmpgteb	= 11111111 11111111 11111111 00000000                                            ;=
																									 ;=
		psubusb		xmm6, xmm4                                                                       ;=
																									 ;=
		;psubusb here does 'saturated subtraction'. it means that it wont                            ;=
		;go negative if the thing youre subtracting < subtractor.                                    ;=
		;the result is 7 if all bits 1, meaning we skip symbols from 9 -> A                          ;=
		;but remains 0 if already 0                                                                  ;=
																									 ;=
																									 ;=
		;xmm6       = 11111111 11111111 11111111 00000000                                            ;=
		;xmm4	    = 11111000 11111000 11111000 11111000                                            ;=
		;psubusb	= 00000111 00000111 00000111 00000000                                            ;=
																									 ;=
		paddb		xmm1, xmm6                                                                       ;=
																									 ;=
		;xmm1		= 00001101 00001010 00001110 00000100                                            ;=
		;xmm6		= 00000111 00000111 00000111 00000000                                            ;=
		;paddb		= 00010100 00010001 00010101 00000100                                            ;=
																									 ;=
		paddb		xmm1, xmm3                                                                       ;=
																									 ;=
		;xmm1		= 00010100 00010001 00010101 00000100                                            ;=
		;xmm3		= 00110000 00110000 00110000 00110000                                            ;=
		;paddb		= 01000100 01000001 01000101 00110100                                            ;=
		;xmm1		=      44h      41h      45h      34h                                            ;=
		;xmm1		=      'D'		'A'		 'E'	  '4'                                            ;=
																									 ;=
		pcmpgtb	xmm7, xmm5 ;xmm7 = xmm2                                                              ;=
																									 ;=
		;xmm7		= 00001011 00000010 00001111 00001011                                            ;=
		;xmm5		= 00001001 00001001 00001001 00001001                                            ;=
		;pcmpgteb	= 11111111 00000000 11111111 11111111                                            ;=
																									 ;=
		psubusb		xmm7, xmm4                                                                       ;=
																									 ;=
		;xmm7		= 11111111 00000000 11111111 11111111                                            ;=
		;xmm4		= 11111000 11111000 11111000 11111000                                            ;=
		;psubusb	= 00000111 00000000 00000111 00000111                                            ;=
																									 ;=
		paddb		xmm2, xmm7                                                                       ;=
																									 ;=
		;xmm2		= 00001011 00000010 00001111 00001011                                            ;=
		;xmm7		= 00000111 00000000 00000111 00000111                                            ;=
		;paddb		= 00010010 00000010 00010110 00010010                                            ;=
																									 ;=
		paddb		xmm2, xmm3                                                                       ;=
																									 ;=
		;xmm2		= 00010010 00000010 00010110 00010010                                            ;=
		;xmm3		= 00110000 00110000 00110000 00110000                                            ;=
		;paddb		= 01000010 00110010 01000110 01000010                                            ;=
		;xmm2		= 	   42h	    32h      46h      42h                                            ;=
		;xmm2		= 	   'B'		'2'		 'F'	  'B'                                            ;=
																									 ;=
		;xmm1		= 01000100 01000001 01000101 00110100                                            ;=
		;xmm2		= 01000010 00110010 01000110 01000010                                            ;=
																									 ;=
		;punpcklbw weaves xmm1 into xmm2 (unpack low data [lower qword of xmm])                      ;=
		punpcklbw	xmm2, xmm1                                                                       ;=
																									 ;=
		;xmm1		= 01000100 01000001 01000101 00110100                                            ;=
		;xmm2		= 01000010 00110010 01000110 01000010                                            ;=
		;punpcklbw	= 01000100 01000010 01000001 00110010 01000101 01000110 00110100 01000010        ;=
		;xmm2		=      44h		42h		 41h      32h	   45h		46h      34h      42h        ;=
		;xmm2		=      'D'		'B'		 'A'	  '2'	   'E'		'F'		 '4'	  'B'        ;=
		;xmm2		=  xmm2[3]	xmm1[3]	 xmm2[2]  xmm1[2]  xmm2[1]	xmm1[1]	 xmm2[0]  xmm1[0]        ;=
																									 ;=
		movq		rax, xmm2                                                                        ;=
		bswap		rax  ;this makes it backwards backwards, which cancels out                       ;=
						 ;to make it forwards when printed                                           ;=
		mov			QWORD PTR[r10], rax ;storing error code                                          ;=
																									 ;=
		;We will prepare the messagebox here. It expects null, a pointer to the text, null (no title ;=
		;needed) and null (an ok box alone is fine).                                                 ;=
																									 ;=
		xor			rcx, rcx                                                                         ;=
		mov			rdx, r10                                                                         ;=
		sub			rdx, rsi ;rsi gave us the location of the null bytes, so we should go back.      ;=
		xor			r8,  r8                                                                          ;=
		xor			r9,  r9                                                                          ;=
		call		MessageBoxA                                                                      ;=
		jmp			exit                                                                             ;=
																									 ;=
																									 ;=
		errorStrings:                                                                                ;=
		;We will cheat a little, and jump here at entry to put error messages on stack               ;=
																									 ;=
			;r10 = 00h-07h                                                                           ;=
			;r11 = 08h-0fh                                                                           ;=
			;r12 = 10h-17h                                                                           ;=
			;r13 = 18h-1fh                                                                           ;=
			;r14 = 20h-27h                                                                           ;=
			;r15 = 28h-2fh                                                                           ;=
																									 ;=
			lea		rdx, [rsp + 500h]                                                                ;=
			;'LoadIconA has failed. Error: 0x'                                                       ;=
																									 ;=
			mov		r10, 'nocIdaoL'                                                                  ;=
			mov		r11, 'af sah A'                                                                  ;=
			mov		r12, 'rrE.deli'                                                                  ;=
			mov		r13, 'x0 :ro' ;[r10 + 01eh]                                                      ;=
			xor		r14, r14                                                                         ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
																									 ;=
			mov		QWORD PTR[rsp + 450h], rdx                                                       ;=
			add		rdx, 28h ;[rsp + 528h]                                                           ;=
																									 ;=
																									 ;=
																									 ;=
																									 ;=
			;'LoadCursorA has failed. Error: 0x'                                                     ;=
																									 ;=
			mov		r10, 'sruCdaoL'                                                                  ;=
			mov		r11, ' sah Aro'                                                                  ;=
			mov		r12, 'E.deliaf'                                                                  ;=
			mov		r13, 'x0 :rorr'                                                                  ;=
			xor		r14, r14		;[r10 + 21h]                                                     ;=
			xor		r15, r15                                                                         ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
			mov		QWORD PTR[rdx + 28h], r15                                                        ;=
																									 ;=
			mov		QWORD PTR[rsp + 458h], rdx                                                       ;=
			add		rdx, 30h ;[rsp + 558h]                                                           ;=
																									 ;=
			;'GetStockObject has failed. Error: 0x'                                                  ;=
																									 ;=
			mov		r10, 'kcotSteG'                                                                  ;=
			mov		r11, 'h tcejbO'                                                                  ;=
			mov		r12, 'eliaf sa'                                                                  ;=
			mov		r13, ':rorrE.d'                                                                  ;=
			mov		r14,      'x0 ' ;[r10 + 23h]                                                     ;=
			xor		r15, r15                                                                         ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
			mov		QWORD PTR[rdx + 28h], r15                                                        ;=
																									 ;=
			mov		QWORD PTR[rsp + 460h], rdx                                                       ;=
			add		rdx, 30h ;[rsp + 588h]                                                           ;=
																									 ;=
			;'RegisterClassExA has failed. Error: 0x'                                                ;=
																									 ;=
			mov		r10, 'retsigeR'                                                                  ;=
			mov		r11, 'AxEssalC'                                                                  ;=
			mov		r12, 'iaf sah '                                                                  ;=
			mov		r13, 'orrE.del'                                                                  ;=
			mov		r14,    'x0 :r' ;[r10 + 26h]                                                     ;=
			xor		r15, r15                                                                         ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
			mov		QWORD PTR[rdx + 28h], r15                                                        ;=
																									 ;=
			mov		QWORD PTR[rsp + 468h], rdx                                                       ;=
			add		rdx, 30h ;[rsp + 5b8h]                                                           ;=
																									 ;=
			;'CreateWindowExA has failed.Error: 0x'                                                  ;=
			mov		r10, 'iWetaerC'                                                                  ;=
			mov		r11, ' AxEwodn'                                                                  ;=
			mov		r12, 'liaf sah'                                                                  ;=
			mov		r13, 'rorrE.de'                                                                  ;=
			mov		r14,     'x0: '                                                                  ;=
			xor		r15, r15                                                                         ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
			mov		QWORD PTR[rdx + 28h], r15                                                        ;=
																									 ;=
			mov		QWORD PTR[rsp + 470h], rdx                                                       ;=
			add		rdx, 30h ;[rsp + 5e8h]                                                           ;=
																									 ;=
			;'ShowWindow has failed.Error: 0x'                                                       ;=
																									 ;=
			mov		r10, 'dniWwohS'                                                                  ;=
			mov		r11, 'f sah wo'                                                                  ;=
			mov		r12, 'rE.delia'                                                                  ;=
			mov		r13,  'x0 :ror'                                                                  ;=
			xor		r14, r14                                                                         ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
																									 ;=
																									 ;=
			mov		QWORD PTR[rsp + 478h], rdx                                                       ;=
			add		rdx, 28h ;[rsp + 610h]                                                           ;=
																									 ;=
			;'GetMessage has failed. Unrecoverable error.'                                           ;=
			;I am too lazy to come up with a better string.                                          ;=
			;All failed functions are unrecoverable here.                                            ;=
																									 ;=
																									 ;=
			mov		r10, 'asseMteG'                                                                  ;=
			mov		r11, 'f sah eg'                                                                  ;=
			mov		r12, 'nU delia'                                                                  ;=
			mov		r13, 'arevocer'                                                                  ;=
			mov		r14, 'orre elb'                                                                  ;=
			mov		r15, '.r'                                                                        ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
			mov		QWORD PTR[rdx + 28h], r15 ;n/a                                                   ;=
																									 ;=
			mov		QWORD PTR[rsp + 480h], rdx                                                       ;=
			add		rdx, 30h                                                                         ;=
																									 ;=
																									 ;=
			mov		r10, 'iaPnigeB'                                                                  ;=
			mov		r11, 'f sah tn'                                                                  ;=
			mov		r12, 'oN.delia'                                                                  ;=
			mov		r13, 'dnah CD '                                                                  ;=
			mov		r14, 'iatbo el'                                                                  ;=
			mov		r15,     '.den'                                                                  ;=
																									 ;=
			mov		QWORD PTR[rdx + 00h], r10                                                        ;=
			mov		QWORD PTR[rdx + 08h], r11                                                        ;=
			mov		QWORD PTR[rdx + 10h], r12                                                        ;=
			mov		QWORD PTR[rdx + 18h], r13                                                        ;=
			mov		QWORD PTR[rdx + 20h], r14                                                        ;=
			mov		QWORD PTR[rdx + 28h], r15 ;n/a                                                   ;=
																									 ;=
			mov		QWORD PTR[rsp + 488h], rdx                                                       ;=
			add		rdx, 30h                                                                         ;=
																									 ;=
																									 ;=
			jmp		fancy                                                                            ;=
																									 ;=
;======================================================================================================
;======================================================================================================
																									 ;=
																									 ;=
																									 ;=
																									 ;=
																									 ;=
exit:																								 ;=
;fixing the stack                                                                                  	 ;=
add		rsp, 500h                                                                                    ;=
add		rsp, 500h                                                                                    ;=
add		rsp, 8h                                                                                      ;=
ret                                                                                                  ;=
MAIN	ENDP                                                                                         ;=
END                                                                                                  ;=
;======================================================================================================
