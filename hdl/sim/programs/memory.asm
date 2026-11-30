# lw/sw, load-use stalls, store data forwarding, byte addressing and range checks
        addi $t0, $zero, 0x1234
        addi $t1, $zero, 0x5678
        add  $t2, $t0, $t1
        sw   $t2, 0($zero)          # store data forwarded from EX/MEM
        lw   $t3, 0($zero)
        add  $t4, $t3, $t3          # load-use stall
        sw   $t4, 8($zero)
        addi $t5, $zero, 4
        lw   $t6, 4($t5)
        lw   $t7, 2($zero)          # unaligned, words are big-endian
        addi $s0, $zero, -1
        sw   $s0, 252($zero)        # last whole word
        lw   $s1, 252($zero)
        sw   $t0, 253($zero)        # out of range, ignored
        lw   $s2, 253($zero)        # out of range, reads 0
        lw   $s3, -4($zero)         # address 0xFFFFFFFC, reads 0
        lw   $s4, 0($zero)
        sw   $s4, 16($zero)         # store of a value loaded just before
        lw   $s5, 16($zero)
        lw   $s6, 252($zero)

# expect $t0 = 0x1234
# expect $t1 = 0x5678
# expect $t2 = 0x68AC
# expect $t3 = 0x68AC
# expect $t4 = 0xD158
# expect $t5 = 4
# expect $t6 = 0xD158
# expect $t7 = 0x68AC0000
# expect $s0 = 0xFFFFFFFF
# expect $s1 = 0xFFFFFFFF
# expect $s4 = 0x68AC
# expect $s5 = 0x68AC
# expect $s6 = 0xFFFFFFFF
