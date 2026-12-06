
.intel_syntax noprefix

# this code was written by Felsner Felipe on 2026
# this is a simple IRC application written in pure x86
# it uses linux syscalls

# this file defines functions that interpret inline arguments

.global ReadArgs
.global PrintHelpInfo
.global IpToAdress
.global StrToNumber

.extern temp 

# local variables
.section .data

	StrHelpInfo: .ascii "USAGE: IRCletto [OPTIONS] [SERVER ADDRESS] [SERVER PORT]\n" # 57 bytes long
	PointerToFunction: .quad 0# used by ReadArgs to save its pointer when reading the stack
    ipnumber:     .ascii "000"

	argc:         .quad 0             # number of arguments for executable
	argv:         .quad 0             # char** to argumentas

.section .text

ReadArgs:
# function responsible for read and interpreting the argument list

	# put 0 into rdi
	# rdi is the current index of the argument
	xor rdi,rdi 

    # rsi hold one bit flags used to check
    # if certain arguments where given, 1 if given,
    # 0 infot given
    # P - Port
    # A - address
    # XXXXXXPA
    xor rsi,rsi

	#the pointer to the function calling (DO NOT CHANGE)
	pop r10 
	mov [PointerToFunction], r10

	# get argc
	pop rcx 
	mov [argc], rcx
    dec rcx # to remove file name 
    jz PrintHelpInfo

	pop rax # useless (name of the file)

    #TODO: add multiple arguments

    .LoopArgs:

        #argv[1]
        pop rdx
        mov ax, WORD PTR [rdx]

        #check if it is -h
        cmp ax, 0x682D
        jnz .NoHelp

            jmp PrintHelpInfo
            
        .NoHelp:

        # ifnot then it probably is the address 	
        cmp ax, 0x612D  
        jne .AddressNotFound

        .AddressFound:

            #change Adress flag
            xor rsi, 0x01 

            #get address
            pop rax
            mov [argv], rax
            
            #update rcx to avoid SIGSEGV
            dec rcx

            #save rcx and rsi from getting changed by function call
            push rcx
            push rsi
            call IpToAdress # convert address to not string
            pop rsi
            pop rcx

        .AddressNotFound:
        
        loop .LoopArgs

    #the pointer to the function calling (DO NOT CHANGE)
    mov r10, [PointerToFunction]
    push r10

    # check if address was found
    mov rax, 0x01 
    and rax, rsi
    cmp rax, 0x01
    jne WriteErrorNoAddress

    #check if the port was found
    #cmp rsi, 0X2
    

    ret



PrintHelpInfo:

	# print info
	write 1, StrHelpInfo, 57 
	
	# exit gracefully
	exit 0

PortStrToNumber:
#function that converts the port numbers string to 
# an actual number and

    #TODO: test this

    # pointer to argv
    mov rdx, [argv]

    # zero's out rax for use 
    xor rax, rax

    # 1 get the size of the string in rcx
    
    # get rdx to index -1
    # of string
    dec rdx

    mov rcx, -1
    #maximum number of digits in a port
    .Loop:

        # increment rcx for loop after
        inc rcx

        # increment pointer to string
        # go to next character
        inc rdx

        #compare digit to end of string 
        mov il, [rdx] 
        cmp il, 0
        jne .loop

    # get pointer poiting to last digit
    dec rcx    

    # 2 convert the digits into actual values
    #   and put that into rax
    
    # stores powers of ten
    mov rsi, 1

    .loopConvert:  

        # get and convert from ascii to value
        mov rax, [rdx]            
        sub rax, '0'

        #multiply by power of ten
        imult rax, rsi 
        imult rsi, 10 

        #loop if not at end of string
        loop .loopConvert

    # 3 value is in rax, just put that in sockaddr.

    # put the value of the port in sockaddr struct
    mov WORD PTR [sockaddr + 4], ax
    
    ret


IpToAdress:
#function that takes argv string and puts it in sockaddr struct ip 
# converts a ip from string format to number format

	# notice to any people that need to touch this function!
	# DONT! it is cursed, it is probably horrably unoptimised
	# and i WONT touch it again!
	
	mov rdx, [argv]        #pointer to argv
	lea rsi, [rip + ipnumber]      #pointer to number string
	add rsi, 2
	mov rbx, 0           #number of digit of a certain number
	mov rdi, 0           #index of char

	# FIRST BYTE 
	
	mov rcx,4
	.FirstDotLoop:
		
		mov rdx, [argv]
		add rdx, rdi
		inc rdi

		mov al, BYTE PTR [rdx]
		cmp al, 0x2E       #check if found dot
		je .EndFirstDotLoop

			inc rbx

	loop .FirstDotLoop
	.EndFirstDotLoop:
	mov rcx, rbx
	.CopyToNumber1:

		dec rdx
		mov al , BYTE PTR [rdx]
		mov [rsi], al
		dec rsi
		
	loop .CopyToNumber1
	
	call StrToNumber # convert to integer
	mov BYTE PTR [sockaddr + 4],  al # store in memory


	# SECOND BYTE

	add rdx, rbx  # get rdx back to original value
	mov rbx, 0
	
	lea rsi, [rip + ipnumber]    #pointer to number string
	add rsi, 2

	# gey ipnumber back to 000
	mov al, 0x30 
	mov BYTE PTR [ipnumber], al
	mov BYTE PTR [ipnumber+1], al
	mov BYTE PTR [ipnumber+2], al

	mov rcx,4
	.SecondDotLoop:
		
		mov rdx, [argv]
		add rdx, rdi
		inc rdi

		mov al, BYTE PTR [rdx]
		cmp al, 0x2E          #check if found dot
		je .EndSecondDotLoop

			inc rbx

	loop .SecondDotLoop
	.EndSecondDotLoop:
	mov rcx, rbx
	.CopyToNumber2:

		dec rdx
		mov al , BYTE PTR [rdx]
		mov [rsi], al
		dec rsi
		
	loop .CopyToNumber2

	call StrToNumber # convert to integer
	mov BYTE PTR [sockaddr + 5],  al # store in memory

	# THIRD BYTE

	add rdx, rbx  # get rdx back to original value
	mov rbx, 0
	
	lea rsi, [rip + ipnumber]    #pointer to number string
	add rsi, 2

	# gey ipnumber back to 000
	mov al, 0x30 
	mov BYTE PTR [ipnumber], al
	mov BYTE PTR [ipnumber+1], al
	mov BYTE PTR [ipnumber+2], al

	mov rcx,4
	.ThirdDotLoop:
		
		mov rdx, [argv]
		add rdx, rdi
		inc rdi

		mov al, BYTE PTR [rdx]
		cmp al, 0x2E          #check if found dot
		je .EndThirdDotLoop

			inc rbx

	loop .ThirdDotLoop
	.EndThirdDotLoop:
	mov rcx, rbx
	.CopyToNumber3:

		dec rdx
		mov al , BYTE PTR [rdx]
		mov [rsi], al
		dec rsi
		
	loop .CopyToNumber3
	
	call StrToNumber # convert to integer
	mov BYTE PTR [sockaddr + 6],  al # store in memory

	# FORTH BYTE

	add rdx, rbx  # get rdx back to original value
	mov rbx, 0
	
	lea rsi, [rip + ipnumber]    #pointer to number string
	add rsi, 2

	mov al, 0x30 
	mov BYTE PTR [ipnumber], al
	mov BYTE PTR [ipnumber+1], al
	mov BYTE PTR [ipnumber+2], al

	mov rcx,4
	.ForthDotLoop:
		
		mov rdx, [argv]
		add rdx, rdi
		inc rdi

		mov al, BYTE PTR [rdx]
		cmp al, 0          #check if found end of string
		je .EndForthDotLoop

			inc rbx

	loop .ForthDotLoop
	.EndForthDotLoop:
	mov rcx, rbx
	.CopyToNumber4:

		dec rdx
		mov al , BYTE PTR [rdx]
		mov [rsi], al
		dec rsi
		
	loop .CopyToNumber4

	add rdx, rbx  # get rdx back to original value
	
	lea rsi, [rip + ipnumber]    #pointer to number string
	add rsi, 2
	inc rdi
	
	call StrToNumber # convert to integer
	mov BYTE PTR [sockaddr + 7],  al # store in memory

	ret
	

StrToNumber:
# converts ipnumber to integer and puts value into rax

	lea rsi, [rip + ipnumber]
	xor rax,rax

	#hundred's place
	movzx rdx, BYTE PTR [rsi]
	sub rdx, 0x30 
	imul rdx, 100
	mov rax, rdx
	inc rsi

	#ten's place
	movzx rdx, BYTE PTR [rsi]
	sub rdx, 0x30 
	imul rdx, 10
	add rax, rdx
	inc rsi

	#unit's place
	movzx rdx, BYTE PTR [rsi]
	sub rdx, 0x30 
	add rax, rdx

	#result is in rax ;)
	ret
	
