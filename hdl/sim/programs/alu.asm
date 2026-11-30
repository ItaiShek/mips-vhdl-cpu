# R-format, addi and forwarding from EX/MEM and MEM/WB
        addi $t0, $zero, 12
        addi $t1, $zero, -5
        add  $t2, $t0, $t1
        sub  $t3, $t0, $t1
        and  $t4, $t0, $t1
        or   $t5, $t0, $t1
        nor  $t6, $t0, $t1
        slt  $t7, $t1, $t0
        slt  $s0, $t0, $t1
        slt  $s1, $t0, $t0
        addi $s2, $zero, 0x7fff
        addi $s3, $s2, 1
        addi $s4, $zero, -32768
        add  $zero, $t0, $t0        # $zero must stay 0 and must not be forwarded
        add  $s5, $zero, $t0

# expect $t0 = 12
# expect $t1 = -5
# expect $t2 = 7
# expect $t3 = 17
# expect $t4 = 8
# expect $t5 = 0xFFFFFFFF
# expect $t7 = 1
# expect $s2 = 32767
# expect $s3 = 32768
# expect $s4 = 0xFFFF8000
# expect $s5 = 12
